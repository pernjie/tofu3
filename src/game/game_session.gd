class_name GameSession
extends Node

## Headless controller for one level: setup, card play rules, deferred
## choices and turn driving. No HUD, input or scene switching.
##
## game.gd creates one per level scene and forwards clicks to it; tests and
## tools/sim create one per level directly. The session owns the per-level
## systems (DeckSystem, StatusEffectSystem, AuraSystem, SlotStatusSystem, ImpSystem) and the
## hero's mechanics (HeroMechanic, one node each) as children, wires
## them into the BoardSystem/TurnSystem/TriggerSystem autoloads, and
## unwires them in teardown().
##
## Lifecycle:
##   var session := GameSession.new()
##   add_child(session)                    # must be in the tree (systems use _ready)
##   session.choice_provider = BotChoiceProvider.new()
##   session.setup_level()                 # current level of GameManager.current_run
##   session.start_level()
##   while not session.is_level_over():
##       await session.wait_for_player_action()
##       await session.play_card(card, target)   # 0..n plays (rules permitting)
##       session.end_turn()
##   await session.settle()
##   session.teardown()
##
## Card play rules enforced here (and only here): it must be the
## PLAYER_ACTION phase with no other action resolving, the card must be in
## hand, the target must be valid for the card type, and the turn must have the
## plays that play uses (get_play_cost: DeckSystem's per-turn play limit, 1 by
## default, raised by grant_bonus_play). Most plays use 1; a card stat can make a
## kind of play use none (Pop-up: placed on an empty slot, not Merged), and such a
## play stays legal once every play is spent.

signal level_ended(won: bool)
signal card_resolved(card: CardInstance, target: Variant)

## Frames to wait for TurnSystem to reach PLAYER_ACTION before reporting a
## hang. Each play_batch() yields one frame when animations are skipped.
const DEFAULT_MAX_WAIT_FRAMES: int = 2000

var deck_system: DeckSystem
var status_effect_system: StatusEffectSystem
var aura_system: AuraSystem
var slot_status_system: SlotStatusSystem
var imp_system: ImpSystem
## The current hero's mechanics (HeroMechanic.create_all), started in setup_level.
var hero_mechanics: Array[HeroMechanic] = []
var board_view: BoardView = null  # null when headless
var choice_provider: ChoiceProvider = null
var level_definition: LevelDefinition = null

## "" while the level runs, then "won" or "lost".
var level_result: String = ""
var is_level_active: bool = false
var is_resolving_action: bool = false
var cards_played: int = 0


# =============================================================================
# Setup / teardown
# =============================================================================

func setup_level(view: BoardView = null) -> bool:
	## Build the run's current level: guest queue, board, systems and deck.
	## Pass the scene's BoardView for interactive play, null for headless.
	assert(is_inside_tree(), "GameSession must be in the scene tree before setup_level()")
	var run: GameManager.RunState = GameManager.current_run
	if run == null:
		push_error("GameSession: no current run")
		return false
	level_definition = ContentRegistry.get_definition("levels", run.get_current_level_id())
	if level_definition == null:
		push_error("GameSession: level not found: " + run.get_current_level_id())
		return false

	_create_systems()
	# Detach any view left over from a previous level before the board is
	# rebuilt (restore_relics would otherwise draw into a freed view).
	_set_board_view(null)
	_wire_systems()
	BoardSystem.setup_level(level_definition, RunProgression.build_guest_queue(run), RunProgression.build_board(run))

	if view:
		view.setup(BoardSystem.board, aura_system)
		# Relics persist across levels; recreate their entities on the new board.
		for pos in BoardSystem.relics:
			view.add_relic(BoardSystem.relics[pos], pos)
	_set_board_view(view)
	_start_hero_mechanics(run)

	deck_system.opening_hand_size = GameManager.current_hero.opening_hand_size
	deck_system.setup_from_instances(run.deck)

	if not EventBus.level_won.is_connected(_on_level_won):
		EventBus.level_won.connect(_on_level_won)
	if not EventBus.level_lost.is_connected(_on_level_lost):
		EventBus.level_lost.connect(_on_level_lost)
	return true


func start_level() -> void:
	level_result = ""
	is_level_active = true
	TurnSystem.start_level()


func teardown() -> void:
	## Stop the level and unwire every reference the autoloads hold to this
	## session's systems. Call after settle(); the session can then be freed.
	if EventBus.level_won.is_connected(_on_level_won):
		EventBus.level_won.disconnect(_on_level_won)
	if EventBus.level_lost.is_connected(_on_level_lost):
		EventBus.level_lost.disconnect(_on_level_lost)
	is_level_active = false
	if TurnSystem.is_running:
		TurnSystem.stop_level()
	TurnSystem.waiting_for_player = false
	for mechanic in hero_mechanics:
		mechanic.free()
	hero_mechanics.clear()
	if slot_status_system:
		slot_status_system.clear()
	if imp_system:
		imp_system.clear()
	BoardSystem.clear_level()
	TurnSystem.set_board_system(null)
	_set_board_view(null)
	TurnSystem.set_status_effect_system(null)
	TurnSystem.set_trigger_system(null)
	BoardSystem.set_status_effect_system(null)
	BoardSystem.set_aura_system(null)
	BoardSystem.set_deck_system(null)
	AnimationCoordinator.clear_batch()


func _set_board_view(view: BoardView) -> void:
	## Point every system that renders through the board at `view` (or detach
	## them all with null).
	board_view = view
	BoardSystem.set_board_view(view)
	TurnSystem.set_board_view(view)
	TileOccupancyManager.set_board_view(view)
	if status_effect_system:
		status_effect_system.set_board_view(view)
	if slot_status_system:
		slot_status_system.set_board_view(view)
	if imp_system:
		imp_system.set_board_view(view)


func _create_systems() -> void:
	if deck_system:
		return
	deck_system = DeckSystem.new()
	deck_system.name = "DeckSystem"
	add_child(deck_system)
	status_effect_system = StatusEffectSystem.new()
	status_effect_system.name = "StatusEffectSystem"
	add_child(status_effect_system)
	aura_system = AuraSystem.new()
	aura_system.name = "AuraSystem"
	add_child(aura_system)
	slot_status_system = SlotStatusSystem.new()
	slot_status_system.name = "SlotStatusSystem"
	add_child(slot_status_system)
	imp_system = ImpSystem.new()
	imp_system.name = "ImpSystem"
	add_child(imp_system)


func _start_hero_mechanics(run: GameManager.RunState) -> void:
	## Hook 2 of every mechanic of the run's hero (HeroMechanic.start_night), with the
	## plan prepare_level stored for this Night.
	var plans: Dictionary = RunProgression.get_level_plan(run).get("mechanics", {})
	hero_mechanics = HeroMechanic.create_all(run.hero)
	for mechanic in hero_mechanics:
		mechanic.session = self
		add_child(mechanic)
		mechanic.start_night(plans.get(mechanic.mechanic_id, {}))


func _wire_systems() -> void:
	TurnSystem.set_board_system(BoardSystem)
	TurnSystem.set_status_effect_system(status_effect_system)
	TurnSystem.set_trigger_system(TriggerSystem)
	BoardSystem.set_trigger_system(TriggerSystem)
	BoardSystem.set_status_effect_system(status_effect_system)
	BoardSystem.set_aura_system(aura_system)
	BoardSystem.set_deck_system(deck_system)
	aura_system.set_board_system(BoardSystem)
	aura_system.set_status_effect_system(status_effect_system)
	status_effect_system.set_trigger_system(TriggerSystem)


# =============================================================================
# State queries
# =============================================================================

func is_level_over() -> bool:
	return level_result != ""


func can_act() -> bool:
	## True when the player may play a card or end the turn.
	return is_player_turn() and not is_resolving_action


func is_player_turn() -> bool:
	## True during the PLAYER_ACTION phase of a live level, even while a played card is
	## still resolving (the End gong reads this; can_act() also waits for the card).
	return is_level_active and level_result == "" and TurnSystem.is_running \
		and TurnSystem.waiting_for_player and TurnSystem.current_phase == TurnSystem.Phase.PLAYER_ACTION


func can_play_card(card: CardInstance) -> bool:
	## Turn/limit rules only (not targets): the card's cheapest kind of play fits the plays
	## left (a Pop-up still may once every play is spent). has_any_target() and
	## is_valid_target() say which targets, each at its own play cost.
	return can_act() and _fits_plays_left(card)


func has_playable_card() -> bool:
	## Whether the turn still has a play to make: a card in hand fits the plays left and has
	## a target at its own play cost (get_legal_actions' rule, without can_act's wait for a
	## card still resolving). So a play that uses none (a Pop-up with an empty slot) counts
	## once every play is spent, and a spare play with no card to use it doesn't. The End
	## gong glows "done" only once this is false.
	for card in deck_system.hand:
		if _fits_plays_left(card) and has_any_target(card):
			return true
	return false


func _fits_plays_left(card: CardInstance) -> bool:
	return deck_system.can_play_card(card, card.get_cheapest_play_cost())


func get_play_kind(card: CardInstance, target: Variant) -> String:
	## What playing card on target does (CardInstance.PLAY_*): a stall on its own stall is a
	## Merge, on an empty slot a placement; a relic is placed, a spell cast, an Imp attached.
	var def := card.definition
	if def is StallDefinition:
		var merges := target is Vector2i and BoardSystem.get_stall_at(target) != null
		return CardInstance.PLAY_MERGE if merges else CardInstance.PLAY_PLACE
	if def is RelicDefinition:
		return CardInstance.PLAY_PLACE
	if def is ImpDefinition:
		return CardInstance.PLAY_ATTACH
	return CardInstance.PLAY_CAST


func get_play_cost(card: CardInstance, target: Variant) -> int:
	## Plays of the turn playing card on target uses: the card's cost for that kind of play
	## (CardInstance.get_play_cost). The one rule every play path reads (legal actions, the
	## hand's dimming and highlights, play_card), so a future rule that changes a play's cost
	## belongs here or in the card stat.
	return card.get_play_cost(get_play_kind(card, target))


func get_hand() -> Array[CardInstance]:
	return deck_system.hand


# =============================================================================
# Targets
# =============================================================================

func is_valid_target(card: CardInstance, target: Variant) -> bool:
	## Whether card can be played on target now (Vector2i, or null for untargeted spells):
	## the target suits the card, and the turn has the plays this play uses (get_play_cost),
	## so once every play is spent a Pop-up's empty slots stay valid and its Merges don't.
	return _suits_target(card, target) and get_play_cost(card, target) <= deck_system.get_plays_left()


func _suits_target(card: CardInstance, target: Variant) -> bool:
	## The board rule for card on target, whatever the plays left.
	var def := card.definition
	if def is StallDefinition:
		return target is Vector2i and is_valid_stall_placement(def, target)
	if def is RelicDefinition:
		return target is Vector2i and is_valid_relic_placement(target)
	if def is ImpDefinition:
		return target is Vector2i and imp_system.can_attach(card, BoardSystem.get_stall_at(target))
	if def is SpellDefinition:
		if def.target_type == "none":
			return target == null
		if not target is Vector2i:
			return false
		return validate_spell_target(def, target, get_spell_target_entity(def, target))
	return false


func get_targets(card: CardInstance) -> Array:
	## Every valid target for card on the current board (null = untargeted).
	## Deterministic order: board slot / tile order.
	var targets: Array = []
	var def := card.definition
	if def is SpellDefinition and def.target_type == "none":
		targets.append(null)
		return targets
	for pos in _candidate_positions(def):
		if is_valid_target(card, pos):
			targets.append(pos)
	return targets


func has_any_target(card: CardInstance) -> bool:
	return not get_targets(card).is_empty()


func get_legal_actions() -> Array[Dictionary]:
	## All plays available right now: { "card": CardInstance, "target": Variant }.
	var actions: Array[Dictionary] = []
	if not can_act():
		return actions
	for card in deck_system.hand:
		if not can_play_card(card):
			continue
		for target in get_targets(card):
			actions.append({"card": card, "target": target})
	return actions


func is_valid_stall_placement(stall_def: StallDefinition, pos: Vector2i) -> bool:
	## Empty valid slot, or an upgradeable stall of the same type.
	var existing := BoardSystem.get_stall_at(pos)
	if existing:
		return existing.definition.id == stall_def.id and existing.can_upgrade()
	if BoardSystem.get_relic_at(pos):
		return false
	return BoardSystem.board != null and BoardSystem.board.can_place_at(pos)


func is_valid_relic_placement(pos: Vector2i) -> bool:
	if BoardSystem.get_stall_at(pos) or BoardSystem.get_relic_at(pos):
		return false
	return BoardSystem.board != null and BoardSystem.board.can_place_at(pos)


func get_spell_target_entity(spell_def: SpellDefinition, pos: Vector2i) -> Variant:
	## Resolve the target entity at a position based on the spell's target_type.
	match spell_def.target_type:
		"stall":
			return BoardSystem.get_stall_at(pos)
		"guest":
			var guests = BoardSystem.get_guests_at(pos)
			return guests[0] if not guests.is_empty() else null
		_:
			return null


func validate_spell_target(spell_def: SpellDefinition, pos: Vector2i, target_entity: Variant) -> bool:
	## Check if the target is valid for this spell.
	match spell_def.target_type:
		"stall":
			return target_entity is StallInstance and spell_def.is_valid_stall_target(target_entity)
		"guest":
			return target_entity is GuestInstance and spell_def.is_valid_guest_target(target_entity)
		"tile":
			return spell_def.is_valid_tile_target(pos)
		_:
			return true


func _candidate_positions(def: CardDefinition) -> Array[Vector2i]:
	var positions: Array[Vector2i] = []
	if BoardSystem.board == null:
		return positions
	var spell := def as SpellDefinition
	if spell and spell.target_type == "guest":
		for guest in BoardSystem.active_guests:
			if guest.current_tile and guest.current_tile.position not in positions:
				positions.append(guest.current_tile.position)
		return positions
	if spell and spell.target_type == "tile":
		positions.append_array(BoardSystem.board.get_all_path_positions())
	for pos in BoardSystem.board.get_valid_stall_positions():
		if pos not in positions:
			positions.append(pos)
	return positions


# =============================================================================
# Player actions
# =============================================================================

func play_card(card: CardInstance, target: Variant = null) -> bool:
	## Play a card from hand on target (slot/tile position, or null for
	## untargeted spells). Awaits any choices through choice_provider and the
	## resulting animations/sweeps. Returns false (and changes nothing) if the
	## play breaks a rule.
	if not can_play_card(card) or not is_valid_target(card, target):
		return false
	# Read before the play changes the board (a placed stall would make it a Merge)
	var play_cost := get_play_cost(card, target)
	is_resolving_action = true
	var ok := false
	var def := card.definition
	if def is StallDefinition:
		ok = await _play_stall(card, def, target, play_cost)
	elif def is RelicDefinition:
		ok = await _play_relic(card, def, target, play_cost)
	elif def is SpellDefinition:
		ok = await _cast_spell(card, def, target, play_cost)
	elif def is ImpDefinition:
		ok = await _play_imp(card, target, play_cost)
	is_resolving_action = false
	if ok:
		cards_played += 1
		card_resolved.emit(card, target)
	return ok


func end_turn() -> bool:
	## Finish PLAYER_ACTION (like the End Turn button).
	if not can_act():
		return false
	TurnSystem.player_action_complete()
	return true


func _play_stall(card: CardInstance, stall_def: StallDefinition, pos: Vector2i, play_cost: int) -> bool:
	var stall := BoardSystem.deploy_stall(stall_def, pos, card)
	if stall == null:
		return false
	deck_system.play_card(card, play_cost)
	# Flush animations queued by aura status application/removal
	await AnimationCoordinator.play_batch()
	return true


func _play_relic(card: CardInstance, relic_def: RelicDefinition, pos: Vector2i, play_cost: int) -> bool:
	var relic := BoardSystem.deploy_relic(relic_def, pos)
	if relic == null:
		return false
	# Capture on_place deferred requests (e.g. discover) now: play_card() emits
	# card_played, whose top-level on_play trigger clears the pending list.
	var requests: Array = TriggerSystem.pending_deferred_requests.duplicate()
	TriggerSystem.pending_deferred_requests.clear()

	deck_system.play_card(card, play_cost)
	# Remove from persistent deck (relic is permanent)
	card.location = CardInstance.Location.REMOVED

	# Flush animations queued by aura status application/removal
	await AnimationCoordinator.play_batch()

	for request in requests:
		if request.get("type") == ChoiceProvider.KIND_DISCOVER:
			await _resolve_discover(request, relic)

	# Persist relic to run state (after choices resolve, so persistent_state is populated)
	if GameManager.current_run:
		GameManager.current_run.relics_on_board[pos] = {
			"definition": relic.definition,
			"persistent_state": relic.persistent_state.duplicate(true),
		}

	# Mid-level catch-up: fire on_level_start for this relic since it missed the level's start
	var context := TriggerContext.create(SkillTriggers.ON_LEVEL_START)
	TriggerSystem.trigger_entity_skills(SkillTriggers.ON_LEVEL_START, context, [relic])
	return true


func _play_imp(card: CardInstance, pos: Vector2i, play_cost: int) -> bool:
	## Put the Imp on the stall at pos (ImpSystem; it replaces the stall's oldest Imp if the
	## stall is full), then spend the play: the card stays PLAYED while it is on the street.
	if not imp_system.attach(card, BoardSystem.get_stall_at(pos)):
		return false
	deck_system.play_card(card, play_cost)
	await TurnSystem.flush_and_sweep()
	return true


func _cast_spell(card: CardInstance, spell_def: SpellDefinition, target: Variant, play_cost: int) -> bool:
	## Execute a spell: run effects, consume card, emit signal, flush animations.
	var target_tile: Tile = null
	var target_entity: Variant = null
	if target is Vector2i:
		# Path tile for tile/guest targets; null for off-path (stall) targets
		target_tile = BoardSystem.board.get_tile_at(target)
		target_entity = get_spell_target_entity(spell_def, target)

	var context = TriggerContext.for_spell_cast(spell_def, target_tile, target_entity)

	# Spells have no SkillInstance and bypass TriggerSystem, so collect their
	# deferred requests from the effect results.
	var deferred_requests: Array[Dictionary] = []
	for effect in spell_def.get_effect_objects():
		var result = effect.execute(context, null)
		if not result.deferred_request.is_empty():
			deferred_requests.append(result.deferred_request)

	# Consume card (emits card_played → on_play trigger)
	deck_system.play_card(card, play_cost)

	# Emit spell_cast signal (fires on_cast trigger via TriggerSystem)
	EventBus.spell_cast.emit(spell_def, target_tile.position if target_tile else null, target_entity)

	# Flush animations and sweep for ascensions (spells can fulfill needs)
	await TurnSystem.flush_and_sweep()

	for request in deferred_requests:
		match request.get("type"):
			ChoiceProvider.KIND_DISCOVER:
				push_warning("Discover effect on a spell has no entity to store result — skipping")
			ChoiceProvider.KIND_SUMMON_BEAST:
				await _resolve_summon_beast(request)
	return true


# =============================================================================
# Deferred choices
# =============================================================================

func _resolve_discover(request: Dictionary, relic: RelicInstance) -> void:
	## Ask for a discover choice and store it in the relic's persistent state.
	var chosen = await _choose(ChoiceProvider.KIND_DISCOVER, request, "DISCOVER_DEFAULT_PROMPT")
	if chosen == null:
		return
	var store_key: String = request.get("store_key", "discovered_choice")
	# Store the id string (serializable), not the definition
	relic.persistent_state[store_key] = chosen.id if chosen is BaseDefinition else chosen


func _resolve_summon_beast(request: Dictionary) -> void:
	## Ask which beast to summon, then spawn it at the request's target tile.
	var beast_def = await _choose(ChoiceProvider.KIND_SUMMON_BEAST, request, "DISCOVER_BEAST_PROMPT")
	if not beast_def is GuestDefinition:
		return
	var target_pos: Vector2i = request["target_pos"]
	var spawn_index := -1
	var path_id := ""
	var tile = BoardSystem.board.get_tile_at(target_pos)
	if tile:
		for path in BoardSystem.board.paths:
			var idx = path.get_tile_index(tile)
			if idx >= 0:
				spawn_index = idx
				path_id = path.id
				break
	BoardSystem.summon_guest(beast_def, path_id, spawn_index)
	await TurnSystem.flush_and_sweep()


func _choose(kind: String, request: Dictionary, default_prompt: String) -> Variant:
	var options: Array[Dictionary] = []
	for opt in request.get("options", []):
		var resolved: Dictionary = opt.duplicate()
		var data = opt.get("data")
		if data is String:
			var guest_def = ContentRegistry.get_definition("guests", data)
			if guest_def:
				resolved["data"] = guest_def
		options.append(resolved)
	if options.is_empty():
		return null
	if choice_provider == null:
		push_error("GameSession: '%s' choice requested but no choice_provider is set" % kind)
		return null
	return await choice_provider.choose(kind, request.get("prompt", default_prompt), options)


# =============================================================================
# Turn driving (headless)
# =============================================================================

func wait_for_player_action(max_frames: int = DEFAULT_MAX_WAIT_FRAMES) -> bool:
	## Wait until the player can act or the level ends. Returns false on a hang.
	var frames := 0
	while not can_act():
		if is_level_over() or not is_level_active:
			return true
		if frames >= max_frames:
			return false
		await get_tree().process_frame
		frames += 1
	return true


func settle(max_frames: int = DEFAULT_MAX_WAIT_FRAMES) -> bool:
	## Wait for in-flight turn coroutines to finish (e.g. after the level ended
	## mid-phase). Returns false if they never do.
	var frames := 0
	while TurnSystem.is_busy() or is_resolving_action:
		if frames >= max_frames:
			return false
		await get_tree().process_frame
		frames += 1
	return true


# =============================================================================
# Level end
# =============================================================================

func _on_level_won() -> void:
	_finish(true)


func _on_level_lost() -> void:
	_finish(false)


func _finish(won: bool) -> void:
	if level_result != "" or not is_level_active:
		return
	level_result = "won" if won else "lost"
	level_ended.emit(won)

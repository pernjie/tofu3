# src/autoload/board_system.gd
extends Node

## Runtime state manager for the game board.
## Tracks active entities, tokens, and provides entity queries.

# Board state
var board: Board = null
var level_definition: LevelDefinition = null

# Entity tracking
var active_guests: Array[GuestInstance] = []
var stalls: Dictionary = {}  # Vector2i -> StallInstance
var relics: Dictionary = {}  # Vector2i -> RelicInstance (persists across levels)
var guest_queue: Array = []  # Array of GuestDefinition (remaining to spawn)
var night_lineup: Array = []  # Array of GuestDefinition: the whole Night's queue as set up (never shrinks; UI reads it)
var beast_queue: Array = []  # Array of GuestDefinition (beasts waiting to spawn after midnight)

# Note: Economy (tokens, reputation) is managed by GameManager.
# BoardSystem provides convenience methods that delegate to GameManager.

# References to other systems
var trigger_system: TriggerSystem = null
var status_effect_system: StatusEffectSystem = null
var board_view: BoardView = null  # null when headless
var aura_system = null
var deck_system: DeckSystem = null


func _ready() -> void:
	pass


func set_trigger_system(system: TriggerSystem) -> void:
	trigger_system = system


func set_status_effect_system(system: StatusEffectSystem) -> void:
	status_effect_system = system


func set_board_view(view: BoardView) -> void:
	board_view = view


func set_aura_system(system) -> void:
	aura_system = system


func set_deck_system(system: DeckSystem) -> void:
	deck_system = system


# =============================================================================
# Level Setup
# =============================================================================

func setup_level(level_def: LevelDefinition, initial_queue: Array = [], p_board: Board = null) -> void:
	## Initialize board for a new level. p_board is typically
	## RunProgression.build_board() (the run's street, this act's lanes).
	clear_level()

	level_definition = level_def
	board = p_board

	# Set up guest queue
	guest_queue = initial_queue.duplicate()
	night_lineup = initial_queue.duplicate()

	# Restore persistent relics from previous levels
	restore_relics()


func clear_level() -> void:
	## Clear all level state. Relics persist across levels.
	# Unregister all entity skills
	if trigger_system:
		for guest in active_guests:
			trigger_system.unregister_entity_skills(guest)
		for stall in stalls.values():
			trigger_system.unregister_entity_skills(stall)
		for relic in relics.values():
			trigger_system.unregister_entity_skills(relic)

	# Clear all aura effects
	if aura_system:
		aura_system.clear_all()

	board = null
	level_definition = null
	active_guests.clear()
	stalls.clear()
	guest_queue.clear()
	night_lineup.clear()
	beast_queue.clear()
	# Note: relics dict is NOT cleared — relics persist across levels


# =============================================================================
# Guest Management
# =============================================================================

func spawn_guest(guest_def: GuestDefinition, path_id: String = "", spawn_index: int = -1) -> GuestInstance:
	## Create and spawn a guest on the board.
	## Handles state + entity creation + spawn animation.
	## Does NOT emit guest_spawned or reposition — caller controls timing.
	## Most callers should use summon_guest() instead.
	## If spawn_index >= 0, guest spawns at that path index instead of index 0.
	## The only place a guest is created and put on the street: every arrival (queue,
	## Parade, early pull, summon, copy, clone, Beast Call, debug console) comes through
	## here, so every arrival is marked arrived_this_turn (it can't act until next turn,
	## GuestInstance.can_act). test_arrival_rule.gd fails if another path appears.
	var guest = GuestInstance.new(guest_def)
	guest.arrived_this_turn = true

	# Find path to spawn on
	var path: Path = null
	if path_id.is_empty() and board and board.paths.size() > 0:
		path = board.paths[0]
	elif board:
		path = board.get_path_by_id(path_id)

	if path:
		if spawn_index >= 0:
			guest.path_index = spawn_index
			guest.current_tile = path.get_tile_at_index(spawn_index)
		elif guest_def.spawn_at_exit:
			guest.path_index = path.get_length() - 1
			guest.current_tile = path.get_exit_tile()
		else:
			guest.current_tile = path.get_spawn_tile()
			guest.path_index = 0

	active_guests.append(guest)

	# Register skills with trigger system
	if trigger_system:
		trigger_system.register_entity_skills(guest)

	# Entity creation + animation
	if board_view:
		board_view.add_guest(guest)
		if guest.current_tile:
			board_view.queue_guest_spawn(guest,
					TileOccupancyManager.get_path_slot(guest, guest.current_tile.position))

	return guest


func spawn_next_from_queue(path_id: String = "") -> GuestInstance:
	## Spawn the next guest from the queue.
	if guest_queue.is_empty():
		return null

	var guest_def = guest_queue.pop_front()
	return spawn_guest(guest_def, path_id)


func spawn_next_beast_from_queue(path_id: String = "") -> GuestInstance:
	## Spawn the next beast from the beast queue.
	if beast_queue.is_empty():
		return null

	var beast_def = beast_queue.pop_front()
	return spawn_guest(beast_def, path_id)


func arrive_next_from_queue(path_id: String = "") -> GuestInstance:
	## Pull the next queued guest in now: pop it, spawn it, reposition others and emit
	## guest_spawned. For skill effects that bring a wave guest early (spawn_next_from_queue).
	## It is the queued guest Arriving, not a summon, so it is not marked summoned.
	if guest_queue.is_empty():
		return null
	return _arrive(spawn_guest(guest_queue.pop_front(), path_id))


func summon_guest(guest_def: GuestDefinition, path_id: String = "", spawn_index: int = -1) -> GuestInstance:
	## Summon a guest that is not in the queues (marked summoned), reposition others and
	## emit guest_spawned. For skill effects, spells and the debug console.
	## TurnSystem phases should NOT use this — they control animation timing directly.
	var guest = spawn_guest(guest_def, path_id, spawn_index)
	if not guest:
		return null
	guest.summoned = true
	return _arrive(guest)


func summon_guest_with_overrides(guest_def: GuestDefinition, path_id: String, spawn_index: int,
		needs_override: Dictionary, money_override: int) -> GuestInstance:
	## Summon a fresh guest (marked summoned) from a definition with overridden
	## needs/money, e.g. Lantern Bearer's copies of a queued guest. Creates the instance
	## from the definition (its own skills, no statuses), then overrides stats. Handles
	## entity creation, reposition, and guest_spawned event. A copy of a guest already
	## on the street is a clone: clone_guest.
	return _arrive(_spawn_summoned(guest_def, path_id, spawn_index, needs_override, money_override))


func clone_guest(original: GuestInstance) -> GuestInstance:
	## Clone a guest on the street (Monkey King): a summoned guest of the same
	## definition on the original's tile with its remaining needs, Coins and every
	## status it has, at the same stacks and remaining duration, debuffs included
	## (StatusEffectSystem.copy_statuses: an exact copy, not an application, so no
	## on_pre_status / status_applied and no fresh-application grace). Aura statuses
	## are not copied: they belong to the aura's holds (AuraSystem), which give the
	## clone its own when it Arrives on the same tile. Nor are the stalls the original
	## has entered (GuestInstance.entered_stalls): the clone is a new guest, so every
	## stall takes it once. The clone has its statuses before guest_spawned (its Arrive),
	## and can't act on its arrival turn like any arrival.
	if not original:
		return null
	var clone := _spawn_summoned(original.definition, _path_id_at(original.current_tile),
			original.path_index, original.current_needs, original.current_money)
	if not clone:
		return null
	if status_effect_system:
		var aura_holds: Array[String] = []
		if aura_system:
			aura_holds = aura_system.get_held_status_ids(original)
		var copies := status_effect_system.copy_statuses(original, clone, aura_holds)
		if board_view:
			board_view.refresh(clone)
			for copy in copies:
				board_view.queue_status_applied(clone, copy.definition, copy.stacks)
	return _arrive(clone)


func _spawn_summoned(guest_def: GuestDefinition, path_id: String, spawn_index: int,
		needs: Dictionary, money: int) -> GuestInstance:
	## spawn_guest + mark summoned + override needs/money, without the Arrive (callers
	## finish setting the guest up, then _arrive it).
	var guest = spawn_guest(guest_def, path_id, spawn_index)
	if not guest:
		return null
	guest.summoned = true

	# Override stats on the mutable instance
	guest.current_needs = needs.duplicate()
	guest.initial_needs = needs.duplicate()
	guest.current_money = money

	# Refresh entity display to show overridden stats
	if board_view:
		board_view.refresh(guest)
	return guest


func _path_id_at(tile: Tile) -> String:
	## Id of the first route path through tile ("" when off the board: spawn_guest
	## then uses the route).
	if not tile or not board:
		return ""
	for path in board.paths:
		for path_tile in path.tiles:
			if path_tile.position == tile.position:
				return path.id
	return ""


func _arrive(guest: GuestInstance) -> GuestInstance:
	## Reposition the others around a newly spawned guest and emit guest_spawned (its Arrive).
	if not guest:
		return null
	var skip: Array[GuestInstance] = [guest]
	TileOccupancyManager.queue_all_repositions(skip)
	EventBus.guest_spawned.emit(guest)
	return guest


func remove_guest(guest: GuestInstance) -> void:
	## Remove a guest from the board.
	if trigger_system:
		trigger_system.unregister_entity_skills(guest)

	# Remove from stall if in one
	if guest.is_in_stall and guest.current_stall:
		var stall: StallInstance = guest.current_stall
		stall.remove_occupant(guest)
		if board_view:
			board_view.refresh(stall)

	active_guests.erase(guest)


func banish_guest(guest: GuestInstance) -> bool:
	## Mark a guest for banishment and queue the banish animation.
	## Returns false if the banishment was blocked or the guest is already exiting.
	## Does NOT emit events or play batch — _flush_and_sweep handles the lifecycle.
	## Stall cleanup is NOT done here — remove_guest() handles it when called by the sweep.
	## Fires on_pre_banish trigger — skills can block the banishment.
	if guest.is_exiting:
		return false

	# Fire pre-banish trigger to allow interception
	if trigger_system:
		var pre_context = TriggerContext.for_pre_banish(guest)
		trigger_system.trigger_entity_skills(SkillTriggers.ON_PRE_BANISH, pre_context, [guest])

		if pre_context.banish_result.get(InterceptResult.BLOCKED, false):
			if board_view:
				board_view.queue_banish_blocked(guest)
			return false

	guest.is_exiting = true
	guest.is_banished = true

	if board_view:
		board_view.queue_guest_banish(guest)

	return true


func advance_guest_on_path(guest: GuestInstance, path: Path, steps: int = 1, direction: int = 1) -> bool:
	## Move guest along their path. Returns false if guest reached their end.
	## direction: 1 = forward (spawn->exit), -1 = reverse (exit->spawn).
	## Updates logical state only - no events emitted.
	## Note: Guest moves as far as possible, even if that's fewer steps than requested.
	var reached_end = false

	for i in range(steps):
		var next_index = path.get_next_index(guest.path_index, direction)
		if next_index == -1:
			# Can't move further - guest is at the end of the path
			reached_end = true
			break
		guest.path_index = next_index
		guest.facing = direction

	# Always update current_tile to match path_index
	var new_tile = path.get_tile_at_index(guest.path_index)
	if new_tile:
		guest.current_tile = new_tile

	return not reached_end


# =============================================================================
# Stall Management
# =============================================================================

func place_stall(stall_def: StallDefinition, pos: Vector2i, card: CardInstance = null) -> StallInstance:
	## Place a new stall: state + data display + animation.
	## Does NOT emit events or play batch — caller controls timing.
	## For place-or-upgrade with events, use deploy_stall().
	## If card is provided, enhancements are transferred from card to stall, and the stall is
	## built at the card's placement Tier (CardInstance.get_placement_tier: Flagship), straight
	## at that Tier: its skills, stats and Stock, with stall_placed only (no stall_upgraded:
	## nothing was Merged).
	if stalls.has(pos):
		push_warning("Cannot place stall at %s - position occupied by stall" % pos)
		return null

	if relics.has(pos):
		push_warning("Cannot place stall at %s - position occupied by relic" % pos)
		return null

	if not board or not board.can_place_at(pos):
		push_warning("Cannot place stall at %s" % pos)
		return null

	# The card's enhancements apply as the stall is built, before its starting Stock
	var stall = StallInstance.new(stall_def, card.enhancements if card else [],
			card.get_placement_tier() if card else 1)
	# Create a tile for the stall position (stalls are off-path)
	var stall_tile = Tile.new()
	stall_tile.position = pos
	stall.tile = stall_tile
	stall.board_position = pos

	stalls[pos] = stall

	# Register skills with trigger system
	if trigger_system:
		trigger_system.register_entity_skills(stall)

	# Data display: create entity
	if board_view:
		board_view.add_stall(stall, pos)

	return stall


func upgrade_stall(stall: StallInstance) -> StallInstance:
	## Upgrade a stall to the next tier: state + data display + animation.
	## Does NOT emit events or play batch — caller controls timing.
	if not stall.can_upgrade():
		push_warning("Stall %s already at max tier" % stall.definition.id)
		return null

	stall.upgrade()

	# Data display: refresh entity
	if board_view and stall.tile:
		board_view.refresh(stall)

	return stall


func upgrade_and_notify(stall: StallInstance) -> StallInstance:
	## Convenience: upgrade stall + emit stall_upgraded event.
	## For skill effects and spells. Does NOT play batch.
	var upgraded = upgrade_stall(stall)
	if upgraded:
		EventBus.stall_upgraded.emit(upgraded, upgraded.current_tier)
	return upgraded


func _merge_stall(stall: StallInstance, card: CardInstance = null) -> StallInstance:
	## A Merge: a card of this stall played onto it. The card's enhancements join the
	## stall's (merges stack them: every copy is kept), then the stall goes up a Tier and
	## emits stall_upgraded. Enhancements first, so the upgrade's Stock refill is the
	## enhanced max Stock (Wholesale) and stall_upgraded listeners see the merged stall.
	## Always 1 Tier: the played card's own play rules (its placement Tier, Flagship) are not
	## read, its enhancements just join the stall's. Null (nothing changes) at the top Tier.
	## Does NOT play batch.
	if not stall.can_upgrade():
		push_warning("Stall %s already at max tier" % stall.definition.id)
		return null
	if card:
		stall.add_enhancements(card.enhancements, true)
	return upgrade_and_notify(stall)


func deploy_stall(stall_def: StallDefinition, pos: Vector2i, card: CardInstance = null) -> StallInstance:
	## Convenience: place or upgrade stall + emit appropriate event.
	## For game.gd and skill effects. Does NOT play batch.
	## If card is provided, its enhancements flow to the stall (place_stall / _merge_stall).
	if stalls.has(pos):
		var existing = stalls[pos]
		if existing.definition.id == stall_def.id:
			return _merge_stall(existing, card)
		push_warning("Cannot place %s at %s - different stall type exists" % [stall_def.id, pos])
		return null

	var stall = place_stall(stall_def, pos, card)
	if stall:
		EventBus.stall_placed.emit(stall, stall.tile)
	return stall


# =============================================================================
# Relic Management
# =============================================================================

func place_relic(relic_def: RelicDefinition, pos: Vector2i) -> RelicInstance:
	## Place a new relic: state + visual. Does NOT emit events.
	if stalls.has(pos):
		push_warning("Cannot place relic at %s - position occupied by stall" % pos)
		return null

	if relics.has(pos):
		push_warning("Cannot place relic at %s - position occupied by relic" % pos)
		return null

	if not board or not board.can_place_at(pos):
		push_warning("Cannot place relic at %s" % pos)
		return null

	var relic = RelicInstance.new(relic_def)
	var relic_tile = Tile.new()
	relic_tile.position = pos
	relic.tile = relic_tile
	relic.board_position = pos

	relics[pos] = relic

	# Register skills with trigger system
	if trigger_system:
		trigger_system.register_entity_skills(relic)

	# Create visual entity
	if board_view:
		board_view.add_relic(relic, pos)

	return relic


func deploy_relic(relic_def: RelicDefinition, pos: Vector2i) -> RelicInstance:
	## Place relic + emit relic_placed event.
	var relic = place_relic(relic_def, pos)
	if relic:
		EventBus.relic_placed.emit(relic, relic.tile)
	return relic


func restore_relics() -> void:
	## Re-register skills and recreate visuals for all persistent relics.
	## Called during setup_level() after board is created.
	for pos in relics:
		var relic = relics[pos]
		# Update tile reference to match new board
		var relic_tile = Tile.new()
		relic_tile.position = pos
		relic.tile = relic_tile

		# Restore persistent state from RunState
		if GameManager.current_run and GameManager.current_run.relics_on_board.has(pos):
			var saved = GameManager.current_run.relics_on_board[pos]
			if saved is Dictionary and saved.has("persistent_state"):
				relic.persistent_state = saved["persistent_state"].duplicate(true)

		# Reset skill state so per-level counters start fresh
		for skill in relic.skill_instances:
			skill.reset_state()

		if trigger_system:
			trigger_system.register_entity_skills(relic)
		# relic_placed is not re-emitted on restore, so bring back its auras here
		if aura_system:
			aura_system.register_entity_auras(relic)
		if board_view:
			board_view.add_relic(relic, pos)


func get_relic_at(pos: Vector2i) -> RelicInstance:
	## Get the relic at a position, or null.
	return relics.get(pos, null)


func get_all_relics() -> Array[RelicInstance]:
	## Get all placed relics.
	var result: Array[RelicInstance] = []
	for relic in relics.values():
		result.append(relic)
	return result


# =============================================================================
# Action Methods (state + data display + animation)
# =============================================================================

func reset_guest_service(guest: GuestInstance) -> bool:
	## Reset a guest's service timer to full duration.
	## Does NOT emit events or play batch — caller controls timing.
	if not guest.is_in_stall or not guest.current_stall:
		return false

	var stall = guest.current_stall
	var base_duration = stall.get_service_duration()
	var duration_multiplier = guest.get_stat("service_duration_multiplier", 1)
	guest.service_turns_remaining = int(base_duration * duration_multiplier)

	return true


func fulfill_guest_need(guest: GuestInstance, need_type: String, amount: int, source: BaseInstance = null) -> int:
	## Fulfill a guest's need: state mutation + data display + animation.
	## Fires on_pre_fulfill triggers for universal fulfillment interception.
	## Does NOT emit events or play batch — caller controls timing.
	## Returns the amount actually fulfilled.

	# Fire on_pre_fulfill triggers
	var context = TriggerContext.for_pre_fulfill(guest, need_type, amount, source)

	var entities: Array[BaseInstance] = [guest]
	if source and source != guest:
		entities.append(source)
	TriggerSystem.trigger_entity_skills(SkillTriggers.ON_PRE_FULFILL, context, entities)

	# Check blocked
	if context.fulfillment_result.get(InterceptResult.BLOCKED, false):
		return 0

	# Apply modifiers to amount
	var modified = int(amount * context.fulfillment_result.get(InterceptResult.FULFILLMENT_MULTIPLIER, 1.0))
	modified += context.fulfillment_result.get(InterceptResult.FULFILLMENT_BONUS, 0)
	modified = max(modified, 0)

	var fulfilled = guest.fulfill_need(need_type, modified)
	if fulfilled > 0 and board_view:
		board_view.refresh(guest)
		board_view.queue_need_fulfilled(guest, fulfilled, need_type)
	return fulfilled


func restock_stall(stall: StallInstance) -> bool:
	## Restock a stall: state mutation + data display + animation.
	## Does NOT emit events or play batch — caller controls timing.
	if stall.get_operation_model() != "product":
		return false
	stall.restock()
	stall.restock_cooldown = 0
	if board_view:
		board_view.refresh_stall_labels(stall)
		board_view.queue_stall_restocked(stall)
	return true


func apply_status_effect(target: BaseInstance, status_id: String, stacks: int = 1) -> StatusEffectInstance:
	## Apply a status effect: state + data display + animation.
	## Does NOT emit events or play batch — caller controls timing.
	if not status_effect_system:
		push_warning("BoardSystem: status_effect_system not set")
		return null

	var had_existing = target.has_status(status_id)
	var old_stacks = target.get_status(status_id).stacks if had_existing else 0

	var instance = status_effect_system.apply_status(target, status_id, stacks)
	if not instance:
		return null

	# Visual feedback
	if board_view:
		board_view.refresh(target)
		if had_existing:
			var delta = instance.stacks - old_stacks
			if delta != 0:
				board_view.queue_status_stacks_changed(target, instance.definition, delta)
		else:
			board_view.queue_status_applied(target, instance.definition, instance.stacks)

	return instance


func remove_status_effect(target: BaseInstance, status_id: String) -> void:
	## Remove a status effect: state + data display + animation.
	## Does NOT emit events or play batch — caller controls timing.
	if not status_effect_system:
		push_warning("BoardSystem: status_effect_system not set")
		return

	var existing = target.get_status(status_id)
	if not existing:
		return

	var status_def = existing.definition

	status_effect_system.remove_status(target, status_id)

	# Visual feedback
	if board_view:
		board_view.refresh(target)
		board_view.queue_status_removed(target, status_def)


func consume_status_stacks(target: BaseInstance, instance: StatusEffectInstance, amount: int = 1) -> int:
	## Spend stacks of a status the target has (trigger-consumed charges):
	## state + data display + animation + event. At 0 stacks the status is removed
	## like revoke_status (queue_status_removed + status_removed); otherwise the
	## badge ticks down (queue_status_stacks_changed + status_stack_changed).
	## No-op if the instance is no longer on the target (cleansed or replaced
	## meanwhile). Returns the stacks spent. Does NOT play batch.
	if not status_effect_system:
		push_warning("BoardSystem: status_effect_system not set")
		return 0
	if not instance or instance not in target.status_effects or amount <= 0:
		return 0

	var old_stacks = instance.stacks
	var removed = status_effect_system.remove_stacks(target, instance, amount)
	var spent = old_stacks - instance.stacks

	if board_view:
		board_view.refresh(target)
		if removed:
			board_view.queue_status_removed(target, instance.definition)
		else:
			board_view.queue_status_stacks_changed(target, instance.definition, -spent)

	if removed:
		EventBus.status_removed.emit(target, instance)
	else:
		EventBus.status_stack_changed.emit(instance, old_stacks, instance.stacks)
	return spent


func inflict_status(target: BaseInstance, status_id: String, stacks: int = 1) -> StatusEffectInstance:
	## Convenience: apply_status_effect + emit appropriate event.
	## For skill effects and debug console. Does NOT play batch.
	## Fires on_pre_status trigger — skills can block the application.

	# Fire pre-status trigger to allow interception
	var status_def = ContentRegistry.get_definition("status_effects", status_id)
	if status_def and trigger_system:
		var pre_context = TriggerContext.for_pre_status(target, status_def)
		trigger_system.trigger_entity_skills(SkillTriggers.ON_PRE_STATUS, pre_context, [target])

		if pre_context.status_result.get(InterceptResult.BLOCKED, false):
			if board_view:
				board_view.queue_status_blocked(target, status_def)
			return null

	var existing = target.get_status(status_id)
	var old_stacks = existing.stacks if existing else 0

	var instance = apply_status_effect(target, status_id, stacks)
	if not instance:
		return null

	if existing:
		EventBus.status_stack_changed.emit(instance, old_stacks, instance.stacks)
	else:
		EventBus.status_applied.emit(target, instance)

	return instance


func revoke_status(target: BaseInstance, status_id: String) -> void:
	## Convenience: remove_status_effect + emit event.
	## For skill effects and debug console. Does NOT play batch.
	var existing = target.get_status(status_id)
	if not existing:
		return

	remove_status_effect(target, status_id)
	EventBus.status_removed.emit(target, existing)


func fulfill_and_notify(guest: GuestInstance, need_type: String, amount: int, source) -> int:
	## Convenience: fulfill_guest_need + emit guest_need_fulfilled.
	## For skill effects. Does NOT play batch.
	var fulfilled = fulfill_guest_need(guest, need_type, amount, source)
	if fulfilled > 0:
		EventBus.guest_need_fulfilled.emit(guest, need_type, fulfilled, source)
	return fulfilled


func restock_and_notify(stall: StallInstance) -> bool:
	## Convenience: restock_stall + emit stall_restocked.
	## For skill effects and debug console. Does NOT play batch.
	if not restock_stall(stall):
		return false
	EventBus.stall_restocked.emit(stall)
	return true


# =============================================================================
# Entity Queries
# =============================================================================

func get_guests_at(pos: Vector2i) -> Array[GuestInstance]:
	## Get all guests at a position.
	var result: Array[GuestInstance] = []
	for guest in active_guests:
		if guest.current_tile and guest.current_tile.position == pos:
			result.append(guest)
	return result


func get_stall_at(pos: Vector2i) -> StallInstance:
	## Get the stall at a position, or null.
	return stalls.get(pos, null)


func get_stalls_adjacent_to(pos: Vector2i) -> Array[StallInstance]:
	## Stalls in the slots left/right of `pos` in the same lane (slot index
	## +/- 1): adjacency, not an area (areas use get_stalls_in_range). Never
	## another lane's stalls, nor the stall behind a walkway tile (see
	## get_stalls_behind).
	var result: Array[StallInstance] = []
	if not board:
		return result

	for adj_pos in board.get_adjacent_positions(pos):
		if stalls.has(adj_pos):
			result.append(stalls[adj_pos])

	return result


func get_stalls_behind(tile_pos: Vector2i) -> Array[StallInstance]:
	## The stall a guest on walkway tile `tile_pos` can enter (the slot behind
	## it), if one is placed there.
	var result: Array[StallInstance] = []
	if not board:
		return result

	for slot_pos in board.get_slots_behind(tile_pos):
		if stalls.has(slot_pos):
			result.append(stalls[slot_pos])

	return result


func get_stalls_in_range(center: Vector2i, range_val: int) -> Array[StallInstance]:
	## Stalls within range_val tiles of center (Board.is_in_range: grid radius,
	## across lanes).
	var result: Array[StallInstance] = []
	if not board:
		return result
	for pos in stalls:
		if board.is_in_range(center, pos, range_val):
			result.append(stalls[pos])
	return result


func get_guests_in_range(center: Vector2i, range_val: int) -> Array[GuestInstance]:
	## Guests within range_val tiles of center (Board.is_in_range: grid radius,
	## across lanes).
	var result: Array[GuestInstance] = []
	if not board:
		return result
	for guest in active_guests:
		if guest.current_tile and board.is_in_range(center, guest.current_tile.position, range_val):
			result.append(guest)
	return result


func get_all_stalls() -> Array[StallInstance]:
	## Get all placed stalls.
	var result: Array[StallInstance] = []
	for stall in stalls.values():
		result.append(stall)
	return result


func get_present_guests() -> Array[GuestInstance]:
	## Guests still on the street, in arrival order: active guests that are not
	## exiting. Excludes guests ascending, banished or leaving the route this sweep
	## (all set is_exiting before they are removed from active_guests).
	var result: Array[GuestInstance] = []
	for guest in active_guests:
		if not guest.is_exiting:
			result.append(guest)
	return result


func get_guests_needing(need_type: String) -> Array[GuestInstance]:
	## Get all guests that have the given need unfulfilled.
	var result: Array[GuestInstance] = []
	for guest in active_guests:
		if guest.get_remaining_need(need_type) > 0:
			result.append(guest)
	return result


# =============================================================================
# Economy (delegates to GameManager)
# =============================================================================

func add_tokens(amount: int) -> void:
	## Add tokens. Delegates to GameManager.
	GameManager.add_tokens(amount)


func spend_tokens(amount: int) -> bool:
	## Spend tokens. Delegates to GameManager.
	return GameManager.spend_tokens(amount)


func add_reputation(amount: int) -> void:
	## Change reputation. Delegates to GameManager.
	GameManager.change_reputation(amount)


func grant_bonus_plays(amount: int) -> void:
	## Increase the max plays per turn. Delegates to DeckSystem.
	if deck_system:
		deck_system.max_plays_per_turn += amount
	else:
		push_warning("BoardSystem: deck_system not set")


func draw_cards(amount: int) -> int:
	## Draw cards into the hand. Delegates to DeckSystem.draw_cards (hand limit,
	## empty draw pile). Returns how many cards were drawn.
	if deck_system:
		return deck_system.draw_cards(amount)
	push_warning("BoardSystem: deck_system not set")
	return 0

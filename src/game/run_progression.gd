class_name RunProgression
extends RefCounted

## Run-progression rules, independent of scenes and UI.
##
## Owns everything that happens between levels: the heroes on offer, seeding
## and starting a run, rolling each act's boss up front, choosing each level's
## guest group, building the spawn queue and the act's board,
## level-win token rewards, card resets and level advancement. LevelFlowManager
## calls these and then switches scenes; headless drivers (tests, tools/sim)
## call them directly, so a whole run can execute without a scene tree swap.

const LEVEL_COMPLETION_TOKENS: int = 5
const FLAWLESS_BONUS_TOKENS: int = 1

enum Outcome {
	NEXT_LEVEL,  ## Level won; run advanced to the next level (interlude/shop next)
	VICTORY,  ## Final boss level won
	DEFEAT,  ## Level lost (reputation reached 0)
}


static func start_run(hero_id: String, run_id: String = "standard_run", run_seed: Variant = null) -> bool:
	## Seed RNG, reset run-scoped board state and start a run. Pass run_seed
	## for a reproducible run; null seeds from entropy.
	var actual_seed: int
	if run_seed == null:
		actual_seed = GameRng.seed_from_entropy()
	else:
		actual_seed = int(run_seed)
		GameRng.seed_run(actual_seed)

	# Relics persist across levels, not across runs.
	BoardSystem.clear_level()
	BoardSystem.relics.clear()

	GameManager.start_run(hero_id, run_id)
	var run: GameManager.RunState = GameManager.current_run
	if run == null:
		return false
	run.run_seed = actual_seed
	roll_act_bosses(run)
	prepare_level(run)
	return true


static func get_selectable_heroes() -> Array[HeroDefinition]:
	## Every hero in data/heroes/, in Hero Select order: select_order, then id.
	var heroes: Array[HeroDefinition] = []
	for def in ContentRegistry.get_all_of_type("heroes"):
		heroes.append(def as HeroDefinition)
	heroes.sort_custom(func(a: HeroDefinition, b: HeroDefinition) -> bool:
		if a.select_order != b.select_order:
			return a.select_order < b.select_order
		return a.id < b.id)
	return heroes


static func get_default_hero_id() -> String:
	## The hero Hero Select starts on and runs default to: the first in select order.
	var heroes := get_selectable_heroes()
	return heroes[0].id if not heroes.is_empty() else ""


static func roll_act_bosses(run: GameManager.RunState) -> void:
	## Roll every act's boss once, at run start, so the UI can preview it from the act's
	## first Night and the player can draft around it. Uses the RUN stream, not LEVEL, so
	## the roll never shifts any Night's guest-group pick or spawn order (more acts or
	## bosses later leave Night 1 unchanged for a seed).
	run.act_bosses = {}
	var run_def := run.run_definition
	for act in range(1, run_def.get_total_acts() + 1):
		var level_def := _level_def(run_def.get_level_id(act, 0, true))
		if level_def and not level_def.boss_guests.is_empty():
			run.act_bosses[act] = GameRng.pick_random(GameRng.RUN, level_def.boss_guests)


static func get_act_boss(run: GameManager.RunState, act: int = 0) -> GuestDefinition:
	## The pre-rolled boss of `act` (default: the run's current act); null if it has none.
	if run == null:
		return null
	var boss_id: String = run.act_bosses.get(act if act > 0 else run.current_act, "")
	if boss_id.is_empty():
		return null
	return ContentRegistry.get_definition("guests", boss_id) as GuestDefinition


static func get_act_boss_night(run: GameManager.RunState, act: int = 0) -> int:
	## The "Night N" of `act`'s boss level (default: the current act); 0 if it has none.
	if run == null:
		return 0
	var level_def := _level_def(run.run_definition.get_level_id(act if act > 0 else run.current_act, 0, true))
	return level_def.level_number if level_def else 0


static func prepare_level(run: GameManager.RunState) -> Dictionary:
	## Choose the guest group (weighted) and boss for the run's current level, and let the
	## hero's mechanics plan the Night (HeroMechanic.plan_night, each on its own GameRng
	## stream, so the guest picks never change with the hero).
	## Stored on run.level_plan so the interlude preview and the level agree.
	## The act's boss Night brings the boss rolled at run start (roll_act_bosses).
	var level_id := run.get_current_level_id()
	var plan := {"level_id": level_id, "group_index": -1, "boss_id": "",
		"mechanics": HeroMechanic.plan_all(run, run.level_plan.get("mechanics", {}))}
	var level_def: LevelDefinition = ContentRegistry.get_definition("levels", level_id)
	if level_def:
		if not level_def.guest_groups.is_empty():
			var weights := {}
			for i in level_def.guest_groups.size():
				weights[i] = level_def.guest_groups[i].get("weight", 1)
			plan["group_index"] = int(GameRng.pick_weighted(GameRng.LEVEL, weights))
		if not level_def.boss_guests.is_empty():
			plan["boss_id"] = _pick_boss(run, level_def)
	else:
		push_error("RunProgression: level not found: " + level_id)
	run.level_plan = plan
	return plan


static func get_level_plan(run: GameManager.RunState) -> Dictionary:
	## The plan for the current level, preparing one if missing or stale.
	if run.level_plan.get("level_id", "") != run.get_current_level_id():
		prepare_level(run)
	return run.level_plan


static func get_night_number(run: GameManager.RunState) -> int:
	## The player-facing "Night N" of the run's current level (its level_number; 1 without
	## a run or level definition). The interlude title reads the same number.
	if run == null:
		return 1
	var level_def: LevelDefinition = ContentRegistry.get_definition("levels", run.get_current_level_id())
	return level_def.level_number if level_def else 1


static func get_guest_preview(run: GameManager.RunState) -> Array:
	## Upcoming guests for the interlude: the planned group (listed order),
	## then the boss. Array of GuestDefinition.
	var plan := get_level_plan(run)
	var preview: Array = _resolve_group(plan)
	var boss_def := _resolve_boss(plan)
	if boss_def:
		preview.append(boss_def)
	return preview


static func build_guest_queue(run: GameManager.RunState) -> Array:
	## Spawn queue for the current level: the planned group shuffled, with the
	## boss (if any) spawning first. Array of GuestDefinition.
	var plan := get_level_plan(run)
	var queue: Array = _resolve_group(plan)
	if queue.is_empty():
		push_warning("RunProgression: no guests for level " + plan.get("level_id", ""))
	GameRng.shuffle(GameRng.LEVEL, queue)
	var boss_def := _resolve_boss(plan)
	if boss_def:
		queue.push_front(boss_def)
	return queue


static func build_board(run: GameManager.RunState) -> Board:
	## The run's street with the current act's lanes open.
	var run_def := run.run_definition
	return Board.create(run_def.board, run_def.get_active_lanes(run.current_act))


static func complete_level(won: bool) -> Outcome:
	## Apply the result of the level that just ended and advance the run.
	## Emits run_won / run_lost when the run is over.
	var run: GameManager.RunState = GameManager.current_run
	if not won:
		EventBus.run_lost.emit()
		return Outcome.DEFEAT
	if run == null:
		push_error("RunProgression: level won with no current run")
		return Outcome.DEFEAT

	var bonus := 0 if GameManager.reputation_lost_this_level else FLAWLESS_BONUS_TOKENS
	GameManager.add_tokens(LEVEL_COMPLETION_TOKENS + bonus)

	# Reset temporary state on persistent deck cards for the next level
	for card in run.deck:
		if card.location != CardInstance.Location.REMOVED:
			card.location = CardInstance.Location.DECK
		card.clear_temporary_state()

	if run.is_final_boss():
		EventBus.run_won.emit()
		return Outcome.VICTORY

	run.advance_to_next_level()
	prepare_level(run)
	return Outcome.NEXT_LEVEL


static func outcome_name(outcome: Outcome) -> String:
	return Outcome.keys()[outcome].to_lower()


static func _pick_boss(run: GameManager.RunState, level_def: LevelDefinition) -> String:
	## The act's pre-rolled boss on its boss Night. Any other level with boss_guests (a test
	## or custom level), or a run with no roll for the act, picks fresh from the LEVEL stream.
	if run.is_boss_level and run.act_bosses.has(run.current_act):
		return run.act_bosses[run.current_act]
	return GameRng.pick_random(GameRng.LEVEL, level_def.boss_guests)


static func _level_def(level_id: String) -> LevelDefinition:
	## The level definition, or null (no warning) for an empty id.
	if level_id.is_empty():
		return null
	return ContentRegistry.get_definition("levels", level_id) as LevelDefinition


static func _resolve_group(plan: Dictionary) -> Array:
	var result: Array = []
	var level_def: LevelDefinition = ContentRegistry.get_definition("levels", plan.get("level_id", ""))
	var index: int = plan.get("group_index", -1)
	if level_def == null or index < 0 or index >= level_def.guest_groups.size():
		return result
	var group: Dictionary = level_def.guest_groups[index]
	for guest_id in group.get("guests", []):
		var guest_def = ContentRegistry.get_definition("guests", guest_id)
		if guest_def:
			result.append(guest_def)
		else:
			push_warning("Guest not found in group '%s': %s" % [group.get("id", ""), guest_id])
	return result


static func _resolve_boss(plan: Dictionary) -> GuestDefinition:
	var boss_id: String = plan.get("boss_id", "")
	if boss_id.is_empty():
		return null
	var boss_def = ContentRegistry.get_definition("guests", boss_id)
	if boss_def == null:
		push_warning("Boss guest not found: " + boss_id)
	return boss_def

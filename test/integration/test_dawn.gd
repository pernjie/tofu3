# test/integration/test_dawn.gd
extends "res://test/helpers/test_base.gd"

## Dawn: the Night ends early (TurnSystem._bring_dawn). Every guest still on the street
## drifts back through the normal exit path (the normal Reputation loss), nothing more
## arrives, then the Night resolves as usual (won while Reputation lasts).
##
## The hard turn cap (TurnSystem.MAX_TURNS_PER_NIGHT, lowered here through
## max_turns_per_night) is the last-resort backstop and logs an error.
##
## Turn timing (turn_test_base): the queue's next guest spawns at route index 0 at the
## end of every turn and walks 1 tile a turn; the exit is route index 7.


class DawnTestBase:
	extends "res://test/helpers/turn_test_base.gd"

	var dawns: Array = []  # [{reason, turn, present}]
	## Guests (by spawn order, non-summoned) that stand still: movement speed set to 0.
	var stuck_spawns: Array[int] = []
	var _spawned: int = 0

	func before_each():
		super.before_each()
		dawns.clear()
		stuck_spawns.clear()
		_spawned = 0
		EventBus.dawn_reached.connect(_on_dawn)
		EventBus.guest_spawned.connect(_on_spawned)

	func after_each():
		EventBus.dawn_reached.disconnect(_on_dawn)
		EventBus.guest_spawned.disconnect(_on_spawned)
		await super.after_each()

	func _on_dawn(reason: int) -> void:
		dawns.append({"reason": reason, "turn": TurnSystem.current_turn,
			"present": BoardSystem.get_present_guests().size(),
			"queued": BoardSystem.guest_queue.size() + BoardSystem.beast_queue.size()})

	func _on_spawned(guest) -> void:
		if guest.is_summoned() or guest.is_mythical_beast():
			return
		if _spawned in stuck_spawns:
			make_stuck(guest)
		_spawned += 1

	static func make_stuck(guest: GuestInstance) -> void:
		## The guest never walks again (movement speed 0), so it never reaches the exit.
		guest.modifier_stack.add_modifier(StatModifier.new("movement_speed", StatModifier.Operation.SET, 0))


class TestTurnCap:
	## The Night reaches max_turns_per_night: Dawn at the end of that turn, with an error.
	extends DawnTestBase

	func test_dawn_at_the_cap_drifts_everyone_back_and_logs_an_error():
		## Cap 3, five guests queued: at the end of turn 3 three are on the street (all
		## stuck at the entry) and two are still queued. Dawn: the three drift back (-1
		## Reputation each), the two never arrive, and the Night is won on 7 Reputation.
		TurnSystem.max_turns_per_night = 3
		stuck_spawns = [0, 1, 2, 3, 4]
		setup_custom_queue(["hungry_traveler", "hungry_traveler", "hungry_traveler",
			"hungry_traveler", "hungry_traveler"])
		var rep_before := GameManager.reputation
		await run_level()
		assert_push_error("3-turn cap")
		assert_eq(dawns.size(), 1, "one Dawn")
		assert_eq(dawns[0].reason, TurnSystem.DawnReason.TURN_CAP)
		assert_eq(dawns[0].turn, 3, "at the end of the capped turn")
		assert_eq(dawns[0].present, 3, "three guests on the street")
		assert_eq(turns_played, 3, "no turn 4")
		assert_eq(checker.core_descended_count(), 3, "all three drifted back")
		assert_eq(GameManager.reputation, rep_before - 3, "the normal Reputation loss, once each")
		assert_eq(BoardSystem.guest_queue.size(), 0, "the queued guests never arrive")
		assert_eq(BoardSystem.active_guests.size(), 0, "the street is empty")
		assert_eq(checker.level_won_count, 1, "the Night resolves as usual: won")
		assert_false(TurnSystem.is_running)
		assert_no_violations()

	func test_dawn_frees_seated_guests():
		## A guest seated mid-round at a Service stall (Stone Stacking: Free, 3 turns) when
		## Dawn comes drifts back too, and its seat is freed.
		TurnSystem.max_turns_per_night = 3
		setup_custom_queue(["playful_child", "playful_child", "playful_child", "playful_child"])
		var stall := await place_stall("stone_stacking", slot_behind_path(1))
		var seated: Array = []
		var on_dawn := func(_reason: int) -> void:
			seated.append_array(stall.current_occupants)
		EventBus.dawn_reached.connect(on_dawn)
		await run_level()
		EventBus.dawn_reached.disconnect(on_dawn)
		assert_push_error("turn cap")
		assert_eq(seated.size(), 1, "a guest was mid-round at Dawn")
		assert_eq(stall.current_occupants, [], "its seat is free")
		assert_true(seated[0] in checker.descended, "it drifted back")
		assert_eq(BoardSystem.active_guests.size(), 0)
		assert_eq(checker.level_won_count, 1)
		assert_no_violations()

	func test_beasts_drift_back_at_no_reputation_cost():
		## Cap 3: the stuck guest arrives on turn 1, then Midnight sends the Parade's two
		## Kappas from the exit on turns 1 and 2. At Dawn only the core guest costs
		## Reputation.
		TurnSystem.max_turns_per_night = 3
		stuck_spawns = [0]
		setup_custom_queue(["hungry_traveler"])
		var kappa: GuestDefinition = ContentRegistry.get_definition("guests", "kappa")
		BoardSystem.beast_queue.append(kappa)
		BoardSystem.beast_queue.append(kappa)
		var rep_before := GameManager.reputation
		await run_level()
		assert_push_error("turn cap")
		assert_eq(dawns[0].present, 3, "the guest and two Kappas")
		assert_eq(checker.descended.size(), 3, "all three drifted back")
		assert_eq(checker.core_descended_count(), 1)
		assert_eq(GameManager.reputation, rep_before - 1, "Beasts cost no Reputation")
		assert_eq(checker.level_won_count, 1)
		assert_no_violations()

	func test_high_hopes_adds_its_penalty_at_dawn():
		## Dawn uses the normal drift-back path, so on_descended skills fire: a guest with
		## High Hopes (2 stacks) costs 1 + 2 Reputation.
		TurnSystem.max_turns_per_night = 2
		stuck_spawns = [0]
		setup_custom_queue(["hungry_traveler"])
		var hopes := func(guest) -> void:
			if not guest.is_mythical_beast():
				BoardSystem.inflict_status(guest, "high_hopes", 2)
		EventBus.guest_spawned.connect(hopes)
		checker.strict_reputation = false  # High Hopes costs extra Reputation by design
		var rep_before := GameManager.reputation
		await run_level()
		EventBus.guest_spawned.disconnect(hopes)
		assert_push_error("turn cap")
		assert_eq(checker.core_descended_count(), 1)
		assert_eq(GameManager.reputation, rep_before - 3, "-1 for drifting back, -2 for High Hopes")
		assert_no_violations()

	func test_dawn_can_lose_the_night():
		## 2 Reputation, three guests on the street at Dawn: the losses end the Night lost.
		TurnSystem.max_turns_per_night = 3
		stuck_spawns = [0, 1, 2]
		setup_custom_queue(["hungry_traveler", "hungry_traveler", "hungry_traveler"])
		GameManager.reputation = 2
		await run_level()
		assert_push_error("turn cap")
		assert_eq(GameManager.reputation, 0)
		assert_eq(checker.level_lost_count, 1, "lost")
		assert_eq(checker.level_won_count, 0, "not won as well")
		assert_no_violations()

	func test_a_normal_night_never_sees_dawn():
		## Two guests walk the street and leave: the Night ends on its own, well below the
		## real cap, with no Dawn and no error.
		setup_custom_queue(["hungry_traveler", "playful_child"])
		await run_level()
		assert_eq(dawns, [], "no Dawn")
		assert_eq(checker.level_won_count, 1)
		assert_lt(turns_played, TurnSystem.MAX_TURNS_PER_NIGHT)
		assert_push_error_count(0)
		assert_no_violations()

	func test_the_cap_is_one_engine_wide_constant():
		assert_eq(TurnSystem.MAX_TURNS_PER_NIGHT, 40)
		assert_eq(TurnSystem.max_turns_per_night, TurnSystem.MAX_TURNS_PER_NIGHT,
			"each test starts on the real cap")


class TestTriggerRecursionCap:
	extends "res://test/helpers/test_base.gd"

	func after_each():
		TriggerSystem._trigger_depth = 0
		super.after_each()

	func test_max_depth_is_an_error():
		## A trigger chain MAX_TRIGGER_DEPTH calls deep is a content bug: the call is
		## skipped and logs an error, so the simulator flags the run.
		TriggerSystem._trigger_depth = TriggerSystem.MAX_TRIGGER_DEPTH
		var results := TriggerSystem.trigger_skills("on_turn_start", TriggerContext.create("on_turn_start"))
		var entity_results := TriggerSystem.trigger_entity_skills(
			"on_turn_start", TriggerContext.create("on_turn_start"), [])
		TriggerSystem._trigger_depth = 0
		assert_eq(results.size(), 0, "skipped")
		assert_eq(entity_results.size(), 0, "skipped")
		assert_push_error("max recursion depth (10) reached for 'on_turn_start'", "trigger_skills")
		assert_push_error("max recursion depth (10) reached for 'on_turn_start'", "trigger_entity_skills")

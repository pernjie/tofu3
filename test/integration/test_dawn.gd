# test/integration/test_dawn.gd
extends "res://test/helpers/test_base.gd"

## Dawn: the Night ends early (TurnSystem._bring_dawn). Every guest still on the street
## drifts back through the normal exit path (the normal Reputation loss), nothing more
## arrives, then the Night resolves as usual (won while Reputation lasts).
##
## The hard turn cap after Midnight (DawnCutoff.MAX_TURNS_AFTER_MIDNIGHT, lowered here
## through TurnSystem.dawn_cutoff.max_turns_after_midnight) is the last-resort backstop
## and logs an error.
##
## Turn timing (turn_test_base): the queue's next guest spawns at route index 0 at the
## end of every turn and walks 1 tile a turn; the exit is route index 7.


class DawnTestBase:
	extends "res://test/helpers/turn_test_base.gd"

	var dawns: Array = []  # [{reason, turn, present}]
	## Guests (by spawn order, non-summoned) that stand still: movement speed set to 0.
	var stuck_spawns: Array[int] = []
	## Midnight threshold fraction set at level start (start_level() resets it to 0).
	var midnight_threshold: float = 0.0
	var _spawned: int = 0

	func before_each():
		super.before_each()
		dawns.clear()
		stuck_spawns.clear()
		midnight_threshold = 0.0
		_spawned = 0
		EventBus.dawn_reached.connect(_on_dawn)
		EventBus.guest_spawned.connect(_on_spawned)
		EventBus.level_started.connect(_on_level_started)

	func after_each():
		EventBus.dawn_reached.disconnect(_on_dawn)
		EventBus.guest_spawned.disconnect(_on_spawned)
		EventBus.level_started.disconnect(_on_level_started)
		await super.after_each()

	func _on_level_started() -> void:
		TurnSystem.midnight_threshold_fraction = midnight_threshold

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
	## The Night runs max_turns_after_midnight turns past the turn Midnight struck on: Dawn
	## at the end of that turn, with an error. With the default Midnight threshold (0),
	## Midnight strikes on the turn the last queued guest arrives.
	extends DawnTestBase

	func test_the_cap_counts_turns_from_midnight():
		## Cap 3, nine stuck guests (one arrives each turn), Midnight threshold 0.5 (4):
		## Midnight strikes on turn 5, so Dawn comes at the end of turn 8, not turn 3. A
		## guest is still queued, so the fast-forward never steps in. All nine drift back
		## (-1 each) and the Night is won on 1 Reputation.
		TurnSystem.dawn_cutoff.max_turns_after_midnight = 3
		midnight_threshold = 0.5
		var queue: Array = []
		for i in 9:
			queue.append("hungry_traveler")
			stuck_spawns.append(i)
		setup_custom_queue(queue)
		var rep_before := GameManager.reputation
		await run_level()
		assert_push_error("3 turns past Midnight, the turn cap")
		assert_eq(TurnSystem.dawn_cutoff.midnight_turn, 5, "Midnight with four still queued")
		assert_eq(dawns.size(), 1, "one Dawn")
		assert_eq(dawns[0].reason, TurnSystem.DawnReason.TURN_CAP)
		assert_eq(dawns[0].turn, 8, "3 turns after Midnight's")
		assert_eq(dawns[0].present, 8, "eight guests on the street")
		assert_eq(dawns[0].queued, 1, "one still queued")
		assert_eq(turns_played, 8, "no turn 9")
		assert_eq(GameManager.reputation, rep_before - 9, "the normal Reputation loss, once each")
		assert_eq(BoardSystem.active_guests.size(), 0, "the street is empty")
		assert_eq(checker.level_won_count, 1, "the Night resolves as usual: won")
		assert_false(TurnSystem.is_running)
		assert_no_violations()

	func test_queued_guests_drift_back_at_the_normal_cost():
		## Eight stuck guests, Midnight threshold 0.5 (4): Midnight strikes on turn 4 with
		## four still queued. Cap 2: Dawn at the end of turn 6 with six on the street and
		## two queued. The queued two never arrive but cost 1 Reputation each, like the six
		## on the street: -8, won on 2.
		TurnSystem.dawn_cutoff.max_turns_after_midnight = 2
		midnight_threshold = 0.5
		var queue: Array = []
		for i in 8:
			queue.append("hungry_traveler")
			stuck_spawns.append(i)
		setup_custom_queue(queue)
		var rep_before := GameManager.reputation
		var descended_before: int = GameManager.run_stats.guests_descended
		await run_level()
		assert_push_error("turn cap")
		assert_eq(TurnSystem.dawn_cutoff.midnight_turn, 4)
		assert_eq(dawns[0].reason, TurnSystem.DawnReason.TURN_CAP)
		assert_eq(dawns[0].turn, 6)
		assert_eq(dawns[0].present, 6, "six on the street")
		assert_eq(dawns[0].queued, 2, "two still queued")
		assert_eq(checker.core_descended_count(), 6, "the six on the street drifted back")
		assert_eq(checker.queued_core_drifted_back, 2, "the two queued drifted back too")
		assert_eq(GameManager.run_stats.guests_descended - descended_before, 8, "all eight counted")
		assert_eq(GameManager.reputation, rep_before - 8, "1 Reputation each, queued or not")
		assert_eq(BoardSystem.guest_queue.size(), 0, "the queued guests never arrive")
		assert_eq(checker.level_won_count, 1)
		assert_no_violations()

	func test_dawn_frees_seated_guests():
		## A guest seated mid-round at a Service stall (Stone Stacking: Free, 3 turns) when
		## Dawn comes drifts back too, and its seat is freed. Threshold 0.75 (3 of 4):
		## Midnight on turn 1, so cap 2 brings Dawn at the end of turn 3.
		TurnSystem.dawn_cutoff.max_turns_after_midnight = 2
		midnight_threshold = 0.75
		setup_custom_queue(["playful_child", "playful_child", "playful_child", "playful_child"])
		var stall := await place_stall("stone_stacking", slot_behind_path(1))
		var seated: Array = []
		var on_dawn := func(_reason: int) -> void:
			seated.append_array(stall.current_occupants)
		EventBus.dawn_reached.connect(on_dawn)
		await run_level()
		EventBus.dawn_reached.disconnect(on_dawn)
		assert_push_error("turn cap")
		assert_eq(dawns[0].turn, 3)
		assert_eq(seated.size(), 1, "a guest was mid-round at Dawn")
		assert_eq(stall.current_occupants, [], "its seat is free")
		assert_true(seated[0] in checker.descended, "it drifted back")
		assert_eq(BoardSystem.active_guests.size(), 0)
		assert_eq(checker.level_won_count, 1)
		assert_no_violations()

	func test_beasts_drift_back_at_no_reputation_cost_queued_or_not():
		## Cap 2: the stuck guest arrives on turn 1 and Midnight strikes; the Parade's four
		## Kappas leave the exit on turns 1, 2 and 3, so one is still queued at Dawn (end of
		## turn 3). Only the core guest costs Reputation.
		TurnSystem.dawn_cutoff.max_turns_after_midnight = 2
		stuck_spawns = [0]
		setup_custom_queue(["hungry_traveler"])
		var kappa: GuestDefinition = ContentRegistry.get_definition("guests", "kappa")
		for i in 4:
			BoardSystem.beast_queue.append(kappa)
		var rep_before := GameManager.reputation
		await run_level()
		assert_push_error("turn cap")
		assert_eq(dawns[0].present, 4, "the guest and three Kappas")
		assert_eq(dawns[0].queued, 1, "one Kappa still in the Parade")
		assert_eq(checker.descended.size(), 4, "all four on the street drifted back")
		assert_eq(checker.core_descended_count(), 1)
		assert_eq(GameManager.reputation, rep_before - 1, "Beasts cost no Reputation")
		assert_eq(BoardSystem.beast_queue.size(), 0, "the queued Kappa never arrives")
		assert_eq(checker.level_won_count, 1)
		assert_no_violations()

	func test_high_hopes_adds_its_penalty_at_dawn():
		## Dawn uses the normal drift-back path, so on_descended skills fire: a guest with
		## High Hopes (2 stacks) costs 1 + 2 Reputation. Midnight on turn 1 (its arrival),
		## cap 1: Dawn at the end of turn 2, before the fast-forward could match turn 1.
		TurnSystem.dawn_cutoff.max_turns_after_midnight = 1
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
		assert_eq(dawns[0].turn, 2)
		assert_eq(checker.core_descended_count(), 1)
		assert_eq(GameManager.reputation, rep_before - 3, "-1 for drifting back, -2 for High Hopes")
		assert_no_violations()

	func test_dawn_can_lose_the_night():
		## 2 Reputation, three guests on the street at Dawn: the losses end the Night lost.
		## Threshold 1.0: Midnight on turn 1, so cap 2 brings Dawn at the end of turn 3.
		TurnSystem.dawn_cutoff.max_turns_after_midnight = 2
		midnight_threshold = 1.0
		stuck_spawns = [0, 1, 2]
		setup_custom_queue(["hungry_traveler", "hungry_traveler", "hungry_traveler"])
		GameManager.reputation = 2
		await run_level()
		assert_push_error("turn cap")
		assert_eq(dawns[0].turn, 3)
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
		assert_lt(turns_played, DawnCutoff.MAX_TURNS_AFTER_MIDNIGHT)
		assert_push_error_count(0)
		assert_no_violations()

	func test_the_cap_is_one_engine_wide_constant():
		assert_eq(DawnCutoff.MAX_TURNS_AFTER_MIDNIGHT, 40)
		assert_eq(TurnSystem.dawn_cutoff.max_turns_after_midnight, DawnCutoff.MAX_TURNS_AFTER_MIDNIGHT,
			"each test starts on the real cap")

	func test_no_cap_before_midnight_and_each_night_resets_it():
		var cutoff := DawnCutoff.new()
		cutoff.max_turns_after_midnight = 2
		assert_false(cutoff.is_turn_cap_reached(100), "no cap before Midnight")
		cutoff.record_midnight(5)
		assert_false(cutoff.is_turn_cap_reached(6))
		assert_true(cutoff.is_turn_cap_reached(7), "2 turns after Midnight's")
		cutoff.reset()
		assert_eq(cutoff.midnight_turn, -1, "a new Night: Midnight still to come")
		assert_false(cutoff.is_turn_cap_reached(7))
		assert_eq(cutoff.max_turns_after_midnight, 2, "reset() keeps the cap")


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


class TestFastForward:
	## Once nothing is left to arrive, a repeated end-of-turn state brings Dawn at once:
	## normal play, no error. Guest 0 of each queue is stuck at the entry (route index 0,
	## no stall behind it): it never walks, so it would hold the Night open forever.
	extends DawnTestBase

	func _assert_fast_forwarded(dawn_turn: int, present: int) -> void:
		assert_eq(dawns.size(), 1, "one Dawn: %s" % [dawns])
		if dawns.is_empty():
			return
		assert_eq(dawns[0].reason, TurnSystem.DawnReason.REPEATED_STATE)
		assert_eq(dawns[0].turn, dawn_turn, "Dawn after turn %d" % dawn_turn)
		assert_eq(dawns[0].present, present, "guests on the street at Dawn")
		assert_eq(dawns[0].queued, 0, "nothing left to arrive")
		assert_eq(turns_played, dawn_turn, "no turn after Dawn")
		assert_eq(BoardSystem.active_guests.size(), 0, "the street is empty")
		assert_push_error_count(0, "a fast-forward is normal play, not an error")

	func test_a_stuck_street_fast_forwards_to_dawn():
		## Turn 1: the guest arrives (the queue empties, Midnight strikes). Turn 2 ends in
		## the same state as turn 1, so Dawn comes after turn 2, not at the turn cap.
		stuck_spawns = [0]
		setup_custom_queue(["hungry_traveler"])
		var rep_before := GameManager.reputation
		await run_level()
		_assert_fast_forwarded(2, 1)
		assert_eq(checker.core_descended_count(), 1, "the stuck guest drifted back")
		assert_eq(GameManager.reputation, rep_before - 1, "the normal Reputation loss")
		assert_eq(checker.level_won_count, 1, "the Night resolves as usual: won")
		assert_no_violations()

	func test_reputation_loss_is_the_normal_one_for_each_guest():
		## Three stuck guests (arriving on turns 1-3; turn 4 repeats turn 3): 1 Reputation
		## each.
		stuck_spawns = [0, 1, 2]
		setup_custom_queue(["hungry_traveler", "playful_child", "samurai"])
		var rep_before := GameManager.reputation
		await run_level()
		_assert_fast_forwarded(4, 3)
		assert_eq(checker.core_descended_count(), 3)
		assert_eq(GameManager.reputation, rep_before - 3)
		assert_no_violations()

	func test_no_fast_forward_while_guests_are_still_to_arrive():
		## The stuck guest is first; two more arrive on turns 2 and 3 and walk past it to
		## the exit. Their arrivals and walks change the street, and no snapshot is kept
		## while the queue still has guests, so Dawn waits until both have left.
		stuck_spawns = [0]
		setup_custom_queue(["hungry_traveler", "playful_child", "playful_child"])
		var last_descent_turn: Array = [0]
		var track := func(_guest) -> void:
			last_descent_turn[0] = TurnSystem.current_turn
		EventBus.guest_descended.connect(track)
		await run_level()
		EventBus.guest_descended.disconnect(track)
		assert_eq(dawns.size(), 1)
		assert_eq(dawns[0].reason, TurnSystem.DawnReason.REPEATED_STATE)
		assert_eq(dawns[0].present, 1, "only the stuck guest is left at Dawn")
		assert_eq(dawns[0].queued, 0)
		assert_eq(checker.core_descended_count(), 3, "two at the exit, one at Dawn")
		assert_gt(dawns[0].turn, 3, "after the last arrival")
		assert_push_error_count(0)
		assert_no_violations()

	func test_no_fast_forward_while_the_parade_is_still_to_come():
		## Midnight strikes on turn 1 with three Beasts in the Parade: one arrives a turn
		## from the exit and walks back towards the entry. Dawn waits until the Parade is
		## empty and every Beast has left.
		stuck_spawns = [0]
		setup_custom_queue(["hungry_traveler"])
		var kappa: GuestDefinition = ContentRegistry.get_definition("guests", "kappa")
		for i in 3:
			BoardSystem.beast_queue.append(kappa)
		var parade_left_at_dawn: Array = []
		var on_dawn := func(_reason: int) -> void:
			for guest in BoardSystem.get_present_guests():
				if guest.is_mythical_beast():
					parade_left_at_dawn.append(guest)
		EventBus.dawn_reached.connect(on_dawn)
		checker.strict_guest_money = false  # Kappas steal Coins by design
		await run_level()
		EventBus.dawn_reached.disconnect(on_dawn)
		assert_eq(dawns.size(), 1)
		assert_eq(dawns[0].reason, TurnSystem.DawnReason.REPEATED_STATE)
		assert_gt(dawns[0].turn, 3, "not before the last Beast arrived")
		assert_eq(dawns[0].queued, 0, "the Parade is over")
		assert_eq(parade_left_at_dawn, [], "every Beast had left before Dawn")
		assert_push_error_count(0)
		assert_no_violations()

	func test_each_night_starts_with_no_snapshots():
		## A stuck Night leaves its snapshots behind at Dawn; the next Night starts clean,
		## so it can never match a state from an earlier Night.
		stuck_spawns = [0]
		setup_custom_queue(["hungry_traveler"])
		await run_level()
		assert_gt(TurnSystem.dawn_cutoff.get_snapshot_count(), 0, "snapshots of the stuck Night")
		checker.detach()
		checker = InvariantChecker.new()
		setup_custom_queue(["hungry_traveler"])
		await play_turns(1)
		assert_eq(TurnSystem.dawn_cutoff.get_snapshot_count(), 0, "start_level() reset them")
		assert_no_violations()

	func test_pending_arrivals():
		## has_pending_arrivals: a queued guest, a Beast in the Parade, or Midnight to come.
		setup_custom_queue(["hungry_traveler"])
		TurnSystem._midnight_emitted = true
		assert_true(TurnSystem.has_pending_arrivals(), "a guest is queued")
		BoardSystem.guest_queue.clear()
		assert_false(TurnSystem.has_pending_arrivals(), "nothing left")
		BoardSystem.beast_queue.append(ContentRegistry.get_definition("guests", "kappa"))
		assert_true(TurnSystem.has_pending_arrivals(), "a Beast is still in the Parade")
		BoardSystem.beast_queue.clear()
		TurnSystem._midnight_emitted = false
		assert_true(TurnSystem.has_pending_arrivals(), "Midnight (and the Parade) is still to come")


class TestNearRepeats:
	## States that look alike while something still counts down must not match: Dawn only
	## comes once every timer has run out and the street truly repeats.
	extends DawnTestBase

	const TimeStatus = preload("res://test/helpers/test_time_status.gd")

	func before_each():
		super.before_each()
		TimeStatus.register()

	func after_each():
		await super.after_each()
		TimeStatus.unregister()

	func test_a_decaying_status_holds_off_dawn_until_it_expires():
		## The stuck guest gets 4 stacks of a time status on arrival (turn 1; the fresh
		## application skips that turn's decay). Stacks fall to 3, 2, 1 at the ends of
		## turns 2-4 and the status expires at the end of turn 5. Turn 6 repeats turn 5.
		stuck_spawns = [0]
		setup_custom_queue(["hungry_traveler"])
		var stacks_by_turn: Dictionary = {}
		var tick := func(_turn: int) -> void:
			var guest: GuestInstance = BoardSystem.active_guests[0] if not BoardSystem.active_guests.is_empty() else null
			var status = guest.get_status(TimeStatus.ID) if guest else null
			stacks_by_turn[TurnSystem.current_turn] = status.stacks if status else 0
		var ticking := func(guest) -> void:
			BoardSystem.inflict_status(guest, TimeStatus.ID, 4)
		EventBus.guest_spawned.connect(ticking)
		EventBus.turn_ended.connect(tick)
		await run_level()
		EventBus.guest_spawned.disconnect(ticking)
		EventBus.turn_ended.disconnect(tick)
		assert_eq(dawns.size(), 1)
		assert_eq(dawns[0].reason, TurnSystem.DawnReason.REPEATED_STATE)
		assert_eq(dawns[0].turn, 6, "Dawn only once the status ran out: %s" % [stacks_by_turn])
		assert_push_error_count(0)
		assert_no_violations()

	func test_a_restock_timer_holds_off_dawn_until_it_restocks():
		## A depleted Barley Tea down the street restocks after its cooldown; until it does,
		## its countdown makes every turn different.
		stuck_spawns = [0]
		setup_custom_queue(["hungry_traveler"])
		var tea := await place_stall("barley_tea", slot_behind_path(6))
		tea.current_stock = 0
		tea.restock_cooldown = 5
		await run_level()
		assert_eq(tea.restock_cooldown, 0, "restocked")
		assert_gt(tea.current_stock, 0)
		assert_eq(dawns.size(), 1)
		assert_eq(dawns[0].reason, TurnSystem.DawnReason.REPEATED_STATE)
		assert_eq(dawns[0].turn, 6, "turn 5's restock starts the repeat; turn 6 repeats it")
		assert_push_error_count(0)
		assert_no_violations()

	func test_a_long_service_timer_holds_off_dawn():
		## An Elder (Duration x2) seated at Stone Stacking (3 turns: 6 for him) ticks down
		## every turn; Dawn only comes after he has left the stall and the street.
		stuck_spawns = [0]
		setup_custom_queue(["hungry_traveler", "elder"])
		var stall := await place_stall("stone_stacking", slot_behind_path(1))
		var served_turns: Array = []
		var on_served := func(_guest, served_at, _need_type) -> void:
			if served_at == stall:
				served_turns.append(TurnSystem.current_turn)
		EventBus.guest_served.connect(on_served)
		await run_level()
		EventBus.guest_served.disconnect(on_served)
		assert_eq(served_turns.size(), 1, "the Elder finished his round: %s" % [served_turns])
		assert_eq(dawns.size(), 1)
		assert_eq(dawns[0].present, 1, "only the stuck guest is left at Dawn")
		assert_gt(dawns[0].turn, served_turns[0] if not served_turns.is_empty() else 0)
		assert_push_error_count(0)
		assert_no_violations()

	func test_a_periodic_skill_must_line_up_before_dawn():
		## Fireworks (every 3 turns) bursts over an empty walkway at the far end. The
		## street is otherwise the same from turn 1 on, but a state only repeats in the
		## same phase of its period: turn 4 repeats turn 1 (4 = 1 mod 3), not turn 2.
		stuck_spawns = [0]
		setup_custom_queue(["hungry_traveler"])
		register_relic(create_relic("fireworks"), slot_behind_path(6))
		await run_level()
		assert_eq(dawns.size(), 1)
		assert_eq(dawns[0].reason, TurnSystem.DawnReason.REPEATED_STATE)
		assert_eq(dawns[0].turn, 4, "turn 4 is the first in the same phase as turn 1")
		assert_push_error_count(0)
		assert_no_violations()


class TestCrowdStalls:
	## Crowd (bulk_service) stalls wait and serve on timers: Sumo Ring (Fee 2, Joy 2,
	## Capacity 2, 4 turns, a guest waits 3 turns for company). Neither the wait nor the
	## serve repeats a state, so Dawn never cuts them short.
	extends DawnTestBase

	var ring: StallInstance
	var exits: Dictionary = {}  # GuestInstance -> turn it left the ring
	var serves: Array = []  # [turn, guest]

	func before_each():
		super.before_each()
		exits.clear()
		serves.clear()
		EventBus.guest_exited_stall.connect(_on_exited)
		EventBus.guest_served.connect(_on_served)

	func after_each():
		EventBus.guest_exited_stall.disconnect(_on_exited)
		EventBus.guest_served.disconnect(_on_served)
		await super.after_each()

	func _on_exited(guest, stall) -> void:
		if stall == ring:
			exits[guest] = TurnSystem.current_turn

	func _on_served(guest, stall, _need_type) -> void:
		if stall == ring:
			serves.append([TurnSystem.current_turn, guest])

	func test_a_lone_guest_waits_out_its_timer_and_walks_on():
		## The Playful Child enters the ring alone (turn 4), waits 3 turns and times out
		## (turn 7), then walks to the exit and drifts back. Dawn comes only after that.
		stuck_spawns = [0]
		setup_custom_queue(["hungry_traveler", "playful_child"])
		ring = await place_stall("sumo_ring", slot_behind_path(2))
		var waits: Array = []
		var watch := func(_turn: int) -> void:
			for guest in ring.current_occupants:
				waits.append(guest.wait_turns_remaining)
		EventBus.turn_ended.connect(watch)
		await run_level()
		EventBus.turn_ended.disconnect(watch)
		assert_eq(waits, [3, 2, 1], "the wait timer ticks down every turn")
		assert_eq(exits.values(), [7], "timed out on turn 7")
		assert_eq(serves, [], "no company, no serve")
		assert_eq(dawns.size(), 1)
		assert_eq(dawns[0].reason, TurnSystem.DawnReason.REPEATED_STATE)
		assert_eq(dawns[0].present, 1, "the Child walked on and drifted back at the exit first")
		assert_gt(dawns[0].turn, 7)
		assert_eq(checker.core_descended_count(), 2)
		assert_push_error_count(0)
		assert_no_violations()

	func test_a_full_ring_serves_before_dawn():
		## Two Children fill the ring (turns 4 and 5): it serves both after its 4 turns and
		## banishes the weaker. Nothing repeats meanwhile, so Dawn waits for the serve.
		stuck_spawns = [0]
		setup_custom_queue(["hungry_traveler", "playful_child", "playful_child"])
		ring = await place_stall("sumo_ring", slot_behind_path(2))
		await run_level()
		assert_eq(serves.size(), 2, "both served: %s" % [serves])
		assert_eq(checker.banished.size(), 1, "the ring banished the weaker")
		assert_eq(dawns.size(), 1)
		assert_eq(dawns[0].reason, TurnSystem.DawnReason.REPEATED_STATE)
		if not serves.is_empty():
			assert_gt(dawns[0].turn, serves[0][0], "after the serve")
		assert_eq(dawns[0].present, 1, "only the stuck guest is left at Dawn")
		assert_push_error_count(0)
		assert_no_violations()


class TestNightStateSnapshot:
	## NightStateSnapshot: every piece of state that carries between turns changes the
	## snapshot; the turn number only does through the conditions that read it.
	extends "res://test/helpers/test_base.gd"

	var guest: GuestInstance
	var other: GuestInstance
	var hotpot: StallInstance
	var oden: StallInstance
	var ring: StallInstance
	var relic: RelicInstance

	func before_each():
		super.before_each()
		GameRng.seed_run(7)
		TurnSystem._midnight_emitted = true
		guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(2, 0))
		other = create_guest("playful_child")
		register_guest(other, Vector2i(3, 0))
		hotpot = create_stall("hotpot")
		register_stall(hotpot, Vector2i(2, 1))
		oden = create_stall("oden")
		register_stall(oden, Vector2i(4, 1))
		ring = create_stall("sumo_ring")
		register_stall(ring, Vector2i(5, 1))
		relic = create_relic("money_toad")
		register_relic(relic, Vector2i(6, 1))
		BoardSystem.inflict_status(guest, "numb", 2)
		var card := CardInstance.new(ContentRegistry.get_card_definition("hotpot"))
		deck_system.hand.append(card)
		deck_system.draw_pile.append(CardInstance.new(ContentRegistry.get_card_definition("oden")))

	func after_each():
		TurnSystem._midnight_emitted = false
		super.after_each()

	func _capture(turn: int = 5) -> String:
		return NightStateSnapshot.capture(BoardSystem, turn)

	func test_unchanged_state_gives_the_same_snapshot():
		assert_eq(_capture(), _capture())

	func test_the_turn_number_alone_does_not_count():
		## No skill on this street reads the turn number.
		assert_eq(_capture(3), _capture(8))

	func _mutations() -> Dictionary:
		var numb: StatusEffectInstance = guest.get_status("numb")
		return {
			"guest Coins": func(): guest.current_money += 1,
			"guest need": func(): guest.current_needs["food"] -= 1,
			"guest position": func():
				guest.path_index += 1
				guest.current_tile = BoardSystem.board.paths[0].get_tile_at_index(guest.path_index),
			"guest seated": func():
				guest.is_in_stall = true
				guest.current_stall = hotpot
				hotpot.add_occupant(guest),
			"service timer": func(): guest.service_turns_remaining = 2,
			"crowd wait timer": func(): guest.wait_turns_remaining = 1,
			"crowd phase": func(): ring.bulk_phase = StallInstance.BulkPhase.WAITING,
			"status stacks": func(): numb.stacks = 1,
			"status decay grace": func(): numb.skip_next_decay = not numb.skip_next_decay,
			"new status": func(): BoardSystem.inflict_status(other, "wet", 1),
			"stat modifier": func():
				guest.modifier_stack.add_modifier(StatModifier.new("movement_speed", StatModifier.Operation.SET, 0)),
			"exit metadata": func(): guest.set_meta("exit_type", "descended"),
			"guest order": func():
				BoardSystem.active_guests.reverse(),
			"Stock": func(): oden.current_stock -= 1,
			"restock timer": func(): oden.restock_cooldown = 3,
			"stall tier": func(): hotpot.upgrade(),
			"stall need type": func(): hotpot.need_type_override = "joy",
			"skill state": func(): relic.skill_instances[0].set_state("fired", true),
			"skill registration": func(): TriggerSystem.unregister_skill(hotpot.skill_instances[0]),
			"relic persistent state": func(): relic.persistent_state["choice"] = "kappa",
			"Jade": func(): GameManager.tokens += 1,
			"Reputation": func(): GameManager.reputation -= 1,
			"Reputation lost this Night": func():
				GameManager.reputation_lost_this_level = not GameManager.reputation_lost_this_level,
			"run persistent data": func(): GameManager.persistent_data["growth"] = {"x": 1},
			"guest queue": func(): BoardSystem.guest_queue.append(ContentRegistry.get_definition("guests", "noble")),
			"the Parade": func(): BoardSystem.beast_queue.append(ContentRegistry.get_definition("guests", "kappa")),
			"Midnight": func(): TurnSystem._midnight_emitted = false,
			"Midnight threshold": func(): TurnSystem.midnight_threshold_fraction = 0.5,
			"hand": func(): deck_system.hand.clear(),
			"draw pile": func(): deck_system.hand.append(deck_system.draw_pile.pop_back()),
		}

	func test_every_carried_state_changes_the_snapshot(name = use_parameters([
			"guest Coins", "guest need", "guest position", "guest seated", "service timer",
			"crowd wait timer", "crowd phase", "status stacks", "status decay grace", "new status",
			"stat modifier", "exit metadata", "guest order", "Stock", "restock timer", "stall tier",
			"stall need type", "skill state", "skill registration", "relic persistent state", "Jade",
			"Reputation", "Reputation lost this Night", "run persistent data", "guest queue",
			"the Parade", "Midnight", "Midnight threshold", "hand", "draw pile"])):
		var saved_tokens := GameManager.tokens
		var saved_rep := GameManager.reputation
		var saved_lost := GameManager.reputation_lost_this_level
		var saved_data := GameManager.persistent_data
		GameManager.persistent_data = {}
		var before := _capture()
		_mutations()[name].call()
		assert_ne(_capture(), before, "%s changes the snapshot" % name)
		GameManager.tokens = saved_tokens
		GameManager.reputation = saved_rep
		GameManager.reputation_lost_this_level = saved_lost
		GameManager.persistent_data = saved_data
		TurnSystem.midnight_threshold_fraction = 0.0

	func test_a_periodic_skill_counts_the_turn_modulo_its_period():
		## Fireworks: every 3 turns. Turns 1, 4 and 7 match; 1 and 2 do not.
		register_relic(create_relic("fireworks"), Vector2i(1, 1))
		assert_eq(_capture(1), _capture(4))
		assert_eq(_capture(1), _capture(7))
		assert_ne(_capture(1), _capture(2))
		assert_ne(_capture(3), _capture(5))

	func test_a_turn_number_check_settles_once_its_turn_has_passed():
		## Weaver's Shuttle: "On turn 1 of each Night, you can play +1 card" (turn_number_check
		## eq 1). Before turn 1 each turn is its own; from turn 1 on the check is false on every
		## later turn.
		register_relic(create_relic("weavers_shuttle"), Vector2i(1, 1))
		assert_ne(_capture(0), _capture(1))
		assert_eq(_capture(1), _capture(9))

	func test_turn_signatures_of_conditions():
		var turn_check := TurnNumberCheckCondition.new({"type": "turn_number_check", "operator": "gte", "value": 5})
		assert_eq(turn_check.get_turn_signature(null, 3), 3, "before the threshold: the turn itself")
		assert_eq(turn_check.get_turn_signature(null, 5), "settled")
		assert_eq(turn_check.get_turn_signature(null, 12), "settled")
		var period := EveryNTurnsCondition.new({"type": "every_n_turns", "period": 4})
		assert_eq(period.get_turn_signature(null, 6), 2)
		assert_eq(period.get_turn_signature(null, 10), 2)
		assert_null(HasStatusCondition.new({"type": "has_status"}).get_turn_signature(null, 3),
			"conditions that never read the turn number")

	func test_an_amount_check_reads_the_turn_only_on_turn_triggers():
		var on_turn_end := SkillDefinition.from_dict({"id": "test_turn_amount", "trigger_type": "on_turn_end",
			"conditions": [{"type": "amount_check", "comparison": "greater_than", "value": 6}], "effects": []})
		var on_serve := SkillDefinition.from_dict({"id": "test_serve_amount", "trigger_type": "on_need_fulfilled",
			"conditions": [{"type": "amount_check", "comparison": "greater_than", "value": 6}], "effects": []})
		var turn_skill := SkillInstance.new(on_turn_end, guest)
		var serve_skill := SkillInstance.new(on_serve, guest)
		var condition: SkillCondition = on_turn_end.get_condition_objects()[0]
		assert_eq(condition.get_turn_signature(turn_skill, 4), 4)
		assert_eq(condition.get_turn_signature(turn_skill, 6), "settled")
		assert_null(on_serve.get_condition_objects()[0].get_turn_signature(serve_skill, 4),
			"context.amount is not the turn number there")


class TestNightLoopDetector:
	extends "res://test/helpers/test_base.gd"

	func before_each():
		super.before_each()
		GameRng.seed_run(11)
		TurnSystem._midnight_emitted = true
		register_guest(create_guest("hungry_traveler"), Vector2i(2, 0))

	func after_each():
		TurnSystem._midnight_emitted = false
		super.after_each()

	func test_finds_the_earlier_turn_of_a_repeat():
		var watch := NightLoopDetector.new()
		assert_eq(watch.observe(BoardSystem, 3), -1, "first sight")
		BoardSystem.active_guests[0].current_money -= 1
		assert_eq(watch.observe(BoardSystem, 4), -1, "a different state")
		assert_eq(watch.observe(BoardSystem, 5), 4, "turn 5 repeats turn 4")

	func test_a_dice_roll_discards_earlier_snapshots():
		## A roll could go the other way next time, so states before it prove nothing.
		var watch := NightLoopDetector.new()
		assert_eq(watch.observe(BoardSystem, 3), -1)
		GameRng.randf(GameRng.EFFECTS)
		assert_eq(watch.observe(BoardSystem, 4), -1, "same state, but dice were rolled in between")
		assert_eq(watch.get_snapshot_count(), 1, "only the state after the roll is kept")
		assert_eq(watch.observe(BoardSystem, 5), 4, "no roll since turn 4")

	func test_reset_forgets_every_snapshot():
		var watch := NightLoopDetector.new()
		watch.observe(BoardSystem, 3)
		watch.reset()
		assert_eq(watch.get_snapshot_count(), 0)
		assert_eq(watch.observe(BoardSystem, 4), -1)

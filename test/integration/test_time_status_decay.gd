# test/integration/test_time_status_decay.gd
extends "res://test/helpers/test_base.gd"

## Time statuses (stack_type "time") lose stacks at TURN_END through
## on_turn_end_effects, but a freshly applied one skips its first TURN_END tick
## (StatusEffectInstance.skip_next_decay). Adding stacks to a status the entity
## already has never re-arms the skip.
##
## No shipped status is "time" any more (the five debuffs are trigger-consumed
## charges, see test_charge_statuses.gd), so these tests register a test-only time
## status in ContentRegistry (test/helpers/test_time_status.gd).

const RecordingBoardView = preload("res://test/helpers/recording_board_view.gd")

const TimeStatus = preload("res://test/helpers/test_time_status.gd")


class TestFreshTimeStatusGrace:
	extends "res://test/helpers/test_base.gd"

	const TICKING: String = TimeStatus.ID

	var guest: GuestInstance

	func before_each():
		super.before_each()
		TimeStatus.register()
		guest = create_guest("pilgrim")
		register_guest(guest, Vector2i(2, 0))

	func after_each():
		super.after_each()
		TimeStatus.unregister()

	func _end_turn() -> void:
		status_effect_system._on_turn_ended(1)

	func _stacks(status_id: String = TICKING) -> int:
		var status = guest.get_status(status_id)
		return status.stacks if status else 0

	func _entry_blocked() -> bool:
		var stall = create_stall("barley_tea")
		var context = TriggerContext.create("on_pre_enter_stall") \
			.with_guest(guest).with_stall(stall).with_source(guest) \
			.with_target(guest).with_entry_result()
		fire_for("on_pre_enter_stall", context, [guest, stall])
		return context.entry_result.get("blocked", false)

	func test_fresh_one_stack_survives_its_first_turn_end():
		BoardSystem.inflict_status(guest, TICKING, 1)
		assert_true(guest.get_status(TICKING).skip_next_decay, "fresh time status is armed")
		_end_turn()
		assert_eq(_stacks(), 1, "the turn it was applied: no decay")
		assert_false(guest.get_status(TICKING).skip_next_decay, "the skipped tick clears the grace")
		_end_turn()
		assert_false(guest.has_status(TICKING), "gone at the end of the next turn")

	func test_expiry_revokes_the_granted_skill():
		BoardSystem.inflict_status(guest, TICKING, 1)
		assert_true(_entry_blocked(), "the granted entry block is live")
		_end_turn()
		assert_true(_entry_blocked(), "still live after the grace tick")
		_end_turn()
		assert_false(_entry_blocked(), "expired: granted skill revoked")
		assert_false(TriggerSystem._skills_by_trigger.get("on_pre_enter_stall", []).any(
			func(s): return s.owner == guest), "nothing left registered for the guest")

	func test_firing_its_skill_never_spends_a_time_status():
		BoardSystem.inflict_status(guest, TICKING, 2)
		for i in 3:
			assert_true(_entry_blocked())
		assert_eq(_stacks(), 2, "time statuses only tick at TURN_END")

	func test_multi_stack_holds_then_ticks_down_one_per_turn():
		BoardSystem.inflict_status(guest, TICKING, 3)
		var seen: Array[int] = []
		for i in 4:
			_end_turn()
			seen.append(_stacks())
		assert_eq(seen, [3, 2, 1, 0] as Array[int], "3 after the first turn end, then 3 -> 2 -> 1 -> 0")

	func test_restacking_an_existing_status_does_not_rearm():
		BoardSystem.inflict_status(guest, TICKING, 1)
		_end_turn()  # grace used
		BoardSystem.inflict_status(guest, TICKING, 1)
		assert_eq(_stacks(), 2)
		assert_false(guest.get_status(TICKING).skip_next_decay, "re-applying does not re-arm the skip")
		_end_turn()
		assert_eq(_stacks(), 1, "ticks down by 1 at this turn end")

	func test_restacking_every_turn_cannot_freeze_decay():
		BoardSystem.inflict_status(guest, TICKING, 1)
		_end_turn()  # 1 (grace)
		var seen: Array[int] = []
		for i in 3:
			BoardSystem.inflict_status(guest, TICKING, 1)
			_end_turn()
			seen.append(_stacks())
		assert_eq(seen, [1, 1, 1] as Array[int], "+1 then -1 each turn: it never builds up")

	func test_restacking_before_the_first_tick_keeps_one_grace():
		BoardSystem.inflict_status(guest, TICKING, 2)
		BoardSystem.inflict_status(guest, TICKING, 2)  # same turn, already on the guest
		_end_turn()
		assert_eq(_stacks(), 4, "still the single fresh grace")
		_end_turn()
		assert_eq(_stacks(), 3)

	func test_expired_then_reapplied_is_fresh_again():
		BoardSystem.inflict_status(guest, TICKING, 1)
		_end_turn()
		_end_turn()
		assert_false(guest.has_status(TICKING))
		BoardSystem.inflict_status(guest, TICKING, 1)
		assert_true(guest.get_status(TICKING).skip_next_decay, "a new instance: fresh again")
		_end_turn()
		assert_eq(_stacks(), 1)
		_end_turn()
		assert_false(guest.has_status(TICKING))

	func test_removed_then_reapplied_is_fresh_again():
		BoardSystem.inflict_status(guest, TICKING, 3)
		_end_turn()
		_end_turn()
		assert_eq(_stacks(), 2)
		BoardSystem.revoke_status(guest, TICKING)  # e.g. Baku or Footbath cleansed it
		BoardSystem.inflict_status(guest, TICKING, 3)
		_end_turn()
		assert_eq(_stacks(), 3)

	func test_trigger_and_passive_statuses_are_not_armed():
		for status_id in ["wet", "high_hopes"]:
			var status = BoardSystem.inflict_status(guest, status_id, 1)
			assert_not_null(status)
			assert_false(status.skip_next_decay, "%s never ticks, so no grace" % status_id)
		_end_turn()
		_end_turn()
		assert_eq(_stacks("wet"), 1, "a trigger status ignores TURN_END")
		assert_eq(_stacks("high_hopes"), 1)

	func test_skipped_tick_queues_no_stack_visual():
		var view := RecordingBoardView.new()
		status_effect_system.set_board_view(view)
		BoardSystem.inflict_status(guest, TICKING, 2)
		_end_turn()
		assert_eq(view.calls_to("queue_status_stacks_changed").size(), 0, "nothing changed on the grace tick")
		_end_turn()
		assert_eq(view.calls_to("queue_status_stacks_changed").size(), 1, "2 -> 1 shows")
		_end_turn()
		assert_eq(view.calls_to("queue_status_removed").size(), 1, "1 -> 0 shows the removal")
		status_effect_system.set_board_view(null)
		view.free()


class TestTimeStatusThroughTurnSystem:
	## A time status applied during PLAYER_ACTION lasts through the whole next turn
	## and expires at that turn's end (the grace), through the real TurnSystem.
	extends "res://test/helpers/turn_test_base.gd"

	const TICKING: String = TimeStatus.ID

	var pilgrim: GuestInstance = null
	var after_turn_end: Dictionary = {}  # turn -> stacks after that turn's tick

	func before_each():
		super.before_each()
		TimeStatus.register()
		pilgrim = null
		after_turn_end = {}
		EventBus.turn_ended.connect(_on_turn_ended)

	func after_each():
		EventBus.turn_ended.disconnect(_on_turn_ended)
		await super.after_each()
		TimeStatus.unregister()

	func _on_turn_ended(turn: int) -> void:
		# Connected after StatusEffectSystem, so this sees the post-tick state.
		if pilgrim:
			var status = pilgrim.get_status(TICKING)
			after_turn_end[turn] = status.stacks if status else 0

	func _player_action(turn: int) -> void:
		if turn == 1:
			pilgrim = BoardSystem.active_guests[0]
			BoardSystem.inflict_status(pilgrim, TICKING, 2)

	func test_two_stacks_applied_on_turn_one_last_through_turn_three():
		setup_custom_queue(["pilgrim"])
		await play_turns(5, _player_action)
		assert_eq(after_turn_end[1], 2, "grace: no decay the turn it was applied")
		assert_eq(after_turn_end[2], 1)
		assert_eq(after_turn_end[3], 0, "gone after turn 3's end")
		assert_no_violations()

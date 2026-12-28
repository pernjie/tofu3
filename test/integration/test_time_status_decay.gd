# test/integration/test_time_status_decay.gd
extends "res://test/helpers/test_base.gd"

## Time statuses (stack_type "time": Wet, Lost, Bewitched, Spooked, Tingling) lose
## stacks at TURN_END, but a freshly applied one skips its first TURN_END tick
## (StatusEffectInstance.skip_next_decay). Adding stacks to a status the entity
## already has never re-arms the skip. Unit cases drive StatusEffectSystem's tick
## directly; turn cases run real beast Encounters through TurnSystem.

const RecordingBoardView = preload("res://test/helpers/recording_board_view.gd")


class TestFreshTimeStatusGrace:
	extends "res://test/helpers/test_base.gd"

	var guest: GuestInstance

	func before_each():
		super.before_each()
		guest = create_guest("pilgrim")
		register_guest(guest, Vector2i(2, 0))

	func _end_turn() -> void:
		status_effect_system._on_turn_ended(1)

	func _stacks(status_id: String) -> int:
		var status = guest.get_status(status_id)
		return status.stacks if status else 0

	func test_fresh_one_stack_wet_survives_its_first_turn_end():
		BoardSystem.inflict_status(guest, "wet", 1)
		assert_true(guest.get_status("wet").skip_next_decay, "fresh time status is armed")
		_end_turn()
		assert_eq(_stacks("wet"), 1, "the turn it was applied: no decay")
		assert_false(guest.get_status("wet").skip_next_decay, "the skipped tick clears the grace")
		_end_turn()
		assert_false(guest.has_status("wet"), "gone at the end of the next turn")

	func test_fresh_one_stack_lost_survives_its_first_turn_end():
		BoardSystem.inflict_status(guest, "lost", 1)
		_end_turn()
		assert_eq(_stacks("lost"), 1)
		_end_turn()
		assert_false(guest.has_status("lost"))

	func test_every_time_status_gets_the_grace():
		for status_id in ["wet", "lost", "bewitched", "spooked", "tingling"]:
			BoardSystem.inflict_status(guest, status_id, 1)
		_end_turn()
		for status_id in ["wet", "lost", "bewitched", "spooked", "tingling"]:
			assert_eq(_stacks(status_id), 1, "%s skips its first tick" % status_id)
		_end_turn()
		assert_eq(guest.status_effects.size(), 0, "all expire one turn later")

	func test_multi_stack_holds_then_ticks_down_one_per_turn():
		BoardSystem.inflict_status(guest, "wet", 3)
		var seen: Array[int] = []
		for i in 4:
			_end_turn()
			seen.append(_stacks("wet"))
		assert_eq(seen, [3, 2, 1, 0] as Array[int], "3 after the first turn end, then 3 -> 2 -> 1 -> 0")

	func test_restacking_an_existing_status_does_not_rearm():
		BoardSystem.inflict_status(guest, "wet", 1)
		_end_turn()  # grace used
		BoardSystem.inflict_status(guest, "wet", 1)
		assert_eq(_stacks("wet"), 2)
		assert_false(guest.get_status("wet").skip_next_decay, "re-applying does not re-arm the skip")
		_end_turn()
		assert_eq(_stacks("wet"), 1, "ticks down by 1 at this turn end")

	func test_restacking_every_turn_cannot_freeze_decay():
		BoardSystem.inflict_status(guest, "lost", 1)
		_end_turn()  # 1 (grace)
		var seen: Array[int] = []
		for i in 3:
			BoardSystem.inflict_status(guest, "lost", 1)
			_end_turn()
			seen.append(_stacks("lost"))
		assert_eq(seen, [1, 1, 1] as Array[int], "+1 then -1 each turn: it never builds up")

	func test_restacking_before_the_first_tick_keeps_one_grace():
		BoardSystem.inflict_status(guest, "spooked", 2)
		BoardSystem.inflict_status(guest, "spooked", 2)  # same turn, already on the guest
		_end_turn()
		assert_eq(_stacks("spooked"), 4, "still the single fresh grace")
		_end_turn()
		assert_eq(_stacks("spooked"), 3)

	func test_expired_then_reapplied_is_fresh_again():
		BoardSystem.inflict_status(guest, "wet", 1)
		_end_turn()
		_end_turn()
		assert_false(guest.has_status("wet"))
		BoardSystem.inflict_status(guest, "wet", 1)
		assert_true(guest.get_status("wet").skip_next_decay, "a new instance: fresh again")
		_end_turn()
		assert_eq(_stacks("wet"), 1)
		_end_turn()
		assert_false(guest.has_status("wet"))

	func test_removed_then_reapplied_is_fresh_again():
		BoardSystem.inflict_status(guest, "bewitched", 3)
		_end_turn()
		_end_turn()
		assert_eq(_stacks("bewitched"), 2)
		BoardSystem.revoke_status(guest, "bewitched")  # e.g. Baku or Zen Garden cleansed it
		BoardSystem.inflict_status(guest, "bewitched", 3)
		_end_turn()
		assert_eq(_stacks("bewitched"), 3)

	func test_passive_status_is_not_armed():
		var status = BoardSystem.inflict_status(guest, "high_hopes", 1)
		assert_not_null(status)
		assert_false(status.skip_next_decay, "passive statuses never decay, so no grace")
		_end_turn()
		_end_turn()
		assert_eq(_stacks("high_hopes"), 1)

	func test_skipped_tick_queues_no_stack_visual():
		var view := RecordingBoardView.new()
		status_effect_system.set_board_view(view)
		BoardSystem.inflict_status(guest, "wet", 2)
		_end_turn()
		assert_eq(view.calls_to("queue_status_stacks_changed").size(), 0, "nothing changed on the grace tick")
		_end_turn()
		assert_eq(view.calls_to("queue_status_stacks_changed").size(), 1, "2 -> 1 shows")
		status_effect_system.set_board_view(null)
		view.free()


class TestEncounterStatusesLastIntoTheNextTurn:
	## Real Encounters through TurnSystem. The Pilgrim (F2 J2, 4 needs) spawns on
	## turn 1 at route index 0 and walks 1 tile a turn. On turn 2 a beast is
	## summoned at index 3; on turn 3 it steps to 2, the Pilgrim steps to 2, and
	## they meet in BEAST_INTERACTION (an Encountered guest sits out that turn).
	extends "res://test/helpers/turn_test_base.gd"

	var pilgrim: GuestInstance = null
	var beast: GuestInstance = null
	var beast_id: String = ""
	var watched: String = ""
	var force_lost_reverse: bool = false
	var after_turn_end: Dictionary = {}  # turn -> {stacks, index} after that turn's decay tick
	var at_movement: Dictionary = {}  # turn -> watched stacks when GUEST_MOVEMENT starts
	var entries: Array = []  # [turn, slot] per stall entry

	func before_each():
		super.before_each()
		pilgrim = null
		beast = null
		force_lost_reverse = false
		after_turn_end = {}
		at_movement = {}
		entries = []
		EventBus.turn_ended.connect(_on_turn_ended)
		EventBus.phase_changed.connect(_on_phase)
		EventBus.guest_entered_stall.connect(_on_entered)

	func after_each():
		EventBus.turn_ended.disconnect(_on_turn_ended)
		EventBus.phase_changed.disconnect(_on_phase)
		EventBus.guest_entered_stall.disconnect(_on_entered)
		await super.after_each()

	func _stacks() -> int:
		if not pilgrim:
			return -1
		var status = pilgrim.get_status(watched)
		return status.stacks if status else 0

	func _on_turn_ended(turn: int) -> void:
		# Connected after StatusEffectSystem, so this sees the post-tick state.
		if pilgrim:
			after_turn_end[turn] = {"stacks": _stacks(), "index": pilgrim.path_index}

	func _on_phase(phase: String) -> void:
		if phase == "guest_movement":
			at_movement[TurnSystem.current_turn] = _stacks()

	func _on_entered(guest, stall) -> void:
		if guest == pilgrim:
			entries.append([TurnSystem.current_turn, stall.board_position])

	func _player_action(turn: int) -> void:
		if turn == 1:
			pilgrim = BoardSystem.active_guests[0]
		elif turn == 2:
			assert_eq(pilgrim.path_index, 1)
			beast = BoardSystem.summon_guest(ContentRegistry.get_definition("guests", beast_id), "", 3)
			if beast_id == "baku":
				BoardSystem.inflict_status(pilgrim, "spooked", 1)  # Baku needs a debuff to eat
		elif turn == 3:
			assert_true(pilgrim.interacted_this_turn, "met the beast this turn")
			assert_eq(_stacks(), 1, "1 %s from the Encounter" % watched)
			if force_lost_reverse:
				for skill in pilgrim.skill_instances:
					if skill.definition.id == "lost_reverse_movement":
						skill.parameter_overrides["chance"] = 1.0
				# Off the board, so it can't eat this Lost and re-apply a fresh one
				BoardSystem.remove_guest(beast)

	func _run_wet_case(id: String) -> void:
		beast_id = id
		watched = "wet"
		setup_custom_queue(["pilgrim"])
		await place_stall("barley_tea", slot_behind_path(3))
		await place_stall("barley_tea", slot_behind_path(4))
		await play_turns(6, _player_action)

		assert_eq(after_turn_end[3].stacks, 1, "survives the TURN_END of the turn it was applied")
		assert_eq(after_turn_end[4].index, 3, "turn 4: walked onto the Barley Tea's walkway tile")
		assert_eq(after_turn_end[4].stacks, 0, "expires at the end of turn 4")
		assert_eq(entries, [[5, slot_behind_path(4)]],
			"turn 4's entry (index 3) is blocked; turn 5 enters the next stall")
		assert_no_violations()

	func test_hanzaki_failed_banish_wet_blocks_next_turn_entry():
		await _run_wet_case("hanzaki")

	func test_akashita_wet_blocks_next_turn_entry():
		await _run_wet_case("akashita")

	func test_baku_lost_is_live_during_next_turn_movement():
		beast_id = "baku"
		watched = "lost"
		force_lost_reverse = true
		setup_custom_queue(["pilgrim"])
		await play_turns(6, _player_action)

		assert_false(pilgrim.has_status("spooked"), "Baku ate the Spooked")
		assert_eq(after_turn_end[3].stacks, 1, "survives the TURN_END of the turn it was applied")
		assert_eq(after_turn_end[3].index, 2)
		assert_eq(at_movement[4], 1, "still Lost when turn 4's GUEST_MOVEMENT starts")
		assert_eq(after_turn_end[4].index, 1, "turn 4: walked backwards (2 -> 1)")
		assert_eq(after_turn_end[4].stacks, 0, "expires at the end of turn 4")
		assert_eq(after_turn_end[5].index, 2, "turn 5: forward again")
		assert_no_violations()


class TestServeTimeStatusesGetAnExtraTurn:
	## Serve-applied time statuses from Service stalls land in SERVICE_RESOLUTION,
	## before the guest walks and tries a stall in the same turn. With the grace
	## they also last the whole next turn, so Paper Boats' 1 Wet now blocks two
	## entries in a row (it used to block exactly one).
	extends "res://test/helpers/turn_test_base.gd"

	var entries: Array = []  # [turn, stall id, route index]

	func before_each():
		super.before_each()
		entries = []
		EventBus.guest_entered_stall.connect(_on_entered)

	func after_each():
		EventBus.guest_entered_stall.disconnect(_on_entered)
		await super.after_each()

	func _on_entered(_guest, stall) -> void:
		entries.append([TurnSystem.current_turn, stall.definition.id, stall.board_position.x])

	func test_paper_boats_one_wet_blocks_the_next_two_stalls():
		setup_custom_queue(["pilgrim"])
		await place_stall("paper_boats", slot_behind_path(1))
		for i in [2, 3, 4]:
			await place_stall("barley_tea", slot_behind_path(i))
		await run_level()

		assert_eq(entries.size(), 2, "Paper Boats, then one Barley Tea: %s" % [entries])
		assert_eq(entries[0].slice(1), ["paper_boats", 1])
		assert_eq(entries[1].slice(1), ["barley_tea", 4],
			"Wet on leaving Paper Boats blocks index 2 that turn and index 3 the next")
		assert_no_violations()

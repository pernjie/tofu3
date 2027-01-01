# test/integration/test_pilgrim_first_serve.gd
extends "res://test/helpers/test_base.gd"

## The Pilgrim: "First guest at a new stall: fulfills 1 more." (served_new_stall_bonus:
## on_pre_serve, the stall_unserved condition, modify_fulfillment "once_per_serve"). The
## state lives on the stall (StallInstance.has_served): false when built, set by the
## stall's first unblocked serve, for any guest, a Fulfillment-0 or Bewitched-zeroed one too,
## and never reset (not by an upgrade, Merge or Roof Raising, nor a Restock). The bonus
## pops over the guest (BoardView.queue_serve_bonus). Rulings (Pern Jie, 2027-01-01):
## - Only new stalls count: a stall merged before anyone was served there is still new.
## - Several guests finishing at a multi-seat stall the same turn: only the first in
##   seating order gets it.
## - A multi-piece serve (Sushi) gets +1 per visit, on the first piece, not per piece.
## - Each Hotpot round is its own serve: round 1 uses it up.
## - Clones get their own copy of the skill; the state is the stall's.

const PlainGuest = preload("res://test/helpers/test_plain_guest.gd")
const RecordingBoardView = preload("res://test/helpers/recording_board_view.gd")
const SKILL_ID: String = "served_new_stall_bonus"


class TestData:
	extends "res://test/helpers/test_base.gd"

	func test_card_text_is_the_decided_wording():
		var def := ContentRegistry.get_definition("guests", "pilgrim") as GuestDefinition
		assert_eq(def.get_description(), "First guest at a new stall: fulfills 1 more.")


	func test_a_stall_is_unserved_until_served_and_never_new_again():
		var tea := create_stall("barley_tea")
		assert_true(tea.is_unserved(), "new")
		assert_true(tea.upgrade())
		assert_true(tea.is_unserved(), "upgraded before anyone was served: still new")
		tea.has_served = true
		tea.use_stock(tea.current_stock)
		tea.restock()
		assert_false(tea.is_unserved(), "a Restock doesn't make it new")
		assert_true(tea.upgrade())
		assert_false(tea.is_unserved(), "nor does an upgrade")


	func test_stall_unserved_condition_and_its_invert():
		var tea := create_stall("barley_tea")
		var context := TriggerContext.create("on_pre_serve").with_stall(tea)
		var unserved := StallUnservedCondition.new({"type": "stall_unserved"})
		var served := StallUnservedCondition.new({"type": "stall_unserved", "invert": true})
		assert_true(unserved.evaluate(context, null))
		assert_false(served.evaluate(context, null))
		tea.has_served = true
		assert_false(unserved.evaluate(context, null))
		assert_true(served.evaluate(context, null))
		assert_false(unserved.evaluate(TriggerContext.create("on_pre_serve"), null), "no stall")


	func test_which_guests_have_a_skill_with_the_condition_is_read_from_the_skills():
		## The stall hover's "New" row follows this over the Night's lineup (Street3DView).
		var pilgrim := ContentRegistry.get_definition("guests", "pilgrim") as GuestDefinition
		var traveler := ContentRegistry.get_definition("guests", "hungry_traveler") as GuestDefinition
		assert_true(pilgrim.has_skill_condition(StallUnservedCondition.TYPE))
		assert_false(traveler.has_skill_condition(StallUnservedCondition.TYPE))


	func test_the_night_lineup_is_the_whole_queue_as_set_up():
		var traveler := ContentRegistry.get_definition("guests", "hungry_traveler") as GuestDefinition
		var pilgrim := ContentRegistry.get_definition("guests", "pilgrim") as GuestDefinition
		BoardSystem.setup_level(null, [traveler, pilgrim])
		BoardSystem.guest_queue.clear()
		assert_eq(BoardSystem.night_lineup, [traveler, pilgrim], "not only who is still to arrive")
		BoardSystem.clear_level()
		assert_eq(BoardSystem.night_lineup, [])


class TestFirstServeThroughTurns:
	extends "res://test/helpers/turn_test_base.gd"

	## The Act 1 street: entry (0, 0), walkway (1..6, 0), exit (7, 0); slot (x, 1) sits behind
	## walkway tile (x, 0). register_guest puts guests on the street settled (they can act).

	var fulfilled: Array = []  # [guest, need_type, amount, stall] per Need fulfilled


	func before_each():
		super.before_each()
		PlainGuest.register()
		fulfilled.clear()
		EventBus.guest_need_fulfilled.connect(_on_fulfilled)


	func after_each():
		PlainGuest.unregister()
		EventBus.guest_need_fulfilled.disconnect(_on_fulfilled)
		await super.after_each()


	func _on_fulfilled(guest, need_type, amount, source = null) -> void:
		fulfilled.append([guest, need_type, amount, source])


	func _amounts(guest: GuestInstance) -> Array:
		return fulfilled.filter(func(f: Array) -> bool: return f[0] == guest).map(func(f: Array) -> int: return f[2])


	func _guest(guest_id: String, x: int = 1) -> GuestInstance:
		var guest := create_guest(guest_id)
		register_guest(guest, Vector2i(x, 0))
		return guest


	func _place(stall_id: String, x: int = 1) -> StallInstance:
		return await place_stall(stall_id, Vector2i(x, 1))


	func _stall_entry() -> void:
		await TurnSystem._execute_stall_entry()
		TurnSystem.current_phase = TurnSystem.Phase.IDLE


	func _service() -> void:
		await TurnSystem._execute_service_resolution()
		TurnSystem.current_phase = TurnSystem.Phase.IDLE


	func _finish_all(stall: StallInstance) -> void:
		## Every guest seated at the stall finishes its serve this SERVICE_RESOLUTION.
		for occupant: GuestInstance in stall.current_occupants:
			occupant.service_turns_remaining = 1
		await _service()


	func _roof_raising(stall: StallInstance) -> void:
		var spell := ContentRegistry.get_definition("spells", "roof_raising") as SpellDefinition
		var context := TriggerContext.create("spell_cast").with_stall(stall)
		for effect in SkillEffectFactory.create_all(spell.effects):
			assert_true(effect.execute(context, null).success, "Roof Raising upgrades the stall")
		await AnimationCoordinator.play_batch()


	func _always_bewitch(guest: GuestInstance) -> void:
		BoardSystem.inflict_status(guest, "bewitched", 1)
		for skill in guest.skill_instances:
			if skill.definition.id == "bewitched_block_fulfillment":
				skill.parameter_overrides["chance"] = 1.0


	# --- Stocked, Service ----------------------------------------------------------

	func test_the_first_stocked_serve_at_a_new_stall_gets_plus_one():
		var tea := await _place("barley_tea")
		var pilgrim := _guest("pilgrim")
		await _stall_entry()
		assert_eq(_amounts(pilgrim), [tea.get_fulfillment() + 1], "Fulfillment 1 + 1")
		assert_false(tea.is_unserved(), "used up")


	func test_only_the_first_guest_at_a_stocked_stall_gets_it():
		## Stocked stalls serve one guest at a time, in active_guests order.
		var tea := await _place("barley_tea")
		var first := _guest("pilgrim")
		var second := _guest("pilgrim")
		await _stall_entry()
		assert_true(second.is_in_stall, "Stock 2: both served")
		assert_eq(_amounts(first), [tea.get_fulfillment() + 1])
		assert_eq(_amounts(second), [tea.get_fulfillment()], "the stall already served the first Pilgrim")


	func test_any_guest_served_first_uses_it_up():
		var tea := await _place("barley_tea")
		var plain := _guest(PlainGuest.ID)
		var pilgrim := _guest("pilgrim")
		await _stall_entry()
		assert_eq(_amounts(plain), [tea.get_fulfillment()], "no bonus for a guest without the skill")
		assert_eq(_amounts(pilgrim), [tea.get_fulfillment()], "second at the stall: no bonus")


	func test_the_first_service_serve_gets_plus_one():
		var stone := await _place("stone_stacking")
		var pilgrim := _guest("pilgrim")
		await _stall_entry()
		await _finish_all(stone)
		assert_eq(_amounts(pilgrim), [stone.get_fulfillment() + 1], "Joy 2 + 1 = 3 of 3")
		assert_false(stone.is_unserved())


	func test_a_fulfillment_zero_serve_uses_it_up():
		## Roasted Chestnuts serve 0 Food: still a serve, so the Pilgrim after gets no bonus.
		var chestnuts := await _place("roasted_chestnuts")
		_guest(PlainGuest.ID)
		var pilgrim := _guest("pilgrim")
		await _stall_entry()
		assert_true(pilgrim.is_in_stall and pilgrim.current_stall == chestnuts, "served second")
		assert_eq(chestnuts.get_fulfillment(), 0)
		assert_false(chestnuts.is_unserved(), "a Fulfillment-0 serve is a serve")
		assert_eq(_amounts(pilgrim), [], "Fulfillment 0, no bonus: nothing fulfilled")


	func test_a_bewitched_zeroed_serve_uses_it_up():
		var tea := await _place("barley_tea")
		var plain := _guest(PlainGuest.ID)
		var pilgrim := _guest("pilgrim")
		_always_bewitch(plain)
		await _stall_entry()
		assert_eq(_amounts(plain), [], "Bewitched zeroed the plain guest's serve")
		assert_eq(_amounts(pilgrim), [tea.get_fulfillment()], "but it was the stall's first serve")


	func test_the_pilgrims_own_bewitched_first_serve_is_zeroed_bonus_and_all():
		var tea := await _place("barley_tea")
		var pilgrim := _guest("pilgrim")
		_always_bewitch(pilgrim)
		await _stall_entry()
		assert_eq(_amounts(pilgrim), [], "(Fulfillment + 1) x 0")
		assert_false(tea.is_unserved(), "used up all the same")


	func test_a_blocked_serve_does_not_use_it_up():
		## The Stone is Closed after the Pilgrim sat down: the serve is blocked.
		var stone := await _place("stone_stacking")
		var pilgrim := _guest("pilgrim")
		await _stall_entry()
		assert_true(pilgrim.is_in_stall)
		BoardSystem.inflict_status(stone, "closed", 1)
		await _finish_all(stone)
		assert_eq(_amounts(pilgrim), [], "blocked")
		assert_true(stone.is_unserved(), "a blocked serve is not a serve")


	# --- Rulings -------------------------------------------------------------------

	func test_at_a_multi_seat_stall_only_the_first_in_seating_order_gets_it():
		## Ruling 1: both Pilgrims finish at the Footbath (Cap 2) in the same turn.
		var footbath := await _place("footbath")
		var first := _guest("pilgrim")
		var second := _guest("pilgrim")
		await _stall_entry()
		assert_eq(footbath.current_occupants, [first, second], "seating order")
		await _finish_all(footbath)
		assert_eq(_amounts(first), [footbath.get_fulfillment() + 1])
		assert_eq(_amounts(second), [footbath.get_fulfillment()], "finished the same turn, seated second")


	func test_a_merge_does_not_make_a_served_stall_new_again():
		var tea := await _place("barley_tea")
		_guest(PlainGuest.ID)
		await _stall_entry()
		assert_false(tea.is_unserved())
		var merged := await _place("barley_tea")
		assert_eq(merged, tea, "merged into the same stall")
		assert_eq(tea.current_tier, 2)
		assert_false(tea.is_unserved(), "only new stalls count")
		var pilgrim := _guest("pilgrim")
		await _stall_entry()
		assert_eq(_amounts(pilgrim), [tea.get_fulfillment()], "no bonus at the upgraded stall")


	func test_roof_raising_does_not_make_a_served_stall_new_again():
		var stone := await _place("stone_stacking")
		_guest(PlainGuest.ID)
		await _stall_entry()
		await _finish_all(stone)
		assert_false(stone.is_unserved())
		await _roof_raising(stone)
		assert_eq(stone.current_tier, 2)
		assert_false(stone.is_unserved(), "only new stalls count")


	func test_a_stall_merged_before_anyone_was_served_is_still_new():
		var tea := await _place("barley_tea")
		assert_eq(await _place("barley_tea"), tea, "merged")
		assert_eq(tea.current_tier, 2)
		var pilgrim := _guest("pilgrim")
		await _stall_entry()
		assert_eq(_amounts(pilgrim), [tea.get_fulfillment() + 1], "tier 2 Fulfillment + 1")


	func test_a_multi_piece_serve_gets_it_once_per_visit():
		## Ruling 3: Sushi serves 3 pieces of 1 Fulfillment; the Pilgrim's +1 lands on the first.
		var sushi := await _place("sushi")
		var pilgrim := _guest("pilgrim")
		pilgrim.current_needs["food"] = 10
		await _stall_entry()
		assert_eq(_amounts(pilgrim), [2, 1, 1], "+1 per visit, not per piece")
		assert_eq(pilgrim.get_remaining_need("food"), 6)
		assert_false(sushi.is_unserved())


	func test_each_hotpot_round_is_its_own_serve():
		var hotpot := await _place("hotpot")
		var pilgrim := _guest("pilgrim")
		pilgrim.current_needs["food"] = 10
		pilgrim.current_money = 20
		await _stall_entry()
		await _finish_all(hotpot)
		assert_true(pilgrim.is_in_stall, "another round")
		await _finish_all(hotpot)
		assert_eq(_amounts(pilgrim), [hotpot.get_fulfillment() + 1, hotpot.get_fulfillment()], "round 1 used it up")


	func test_a_clone_has_its_own_copy_and_the_state_is_the_stalls():
		var tea := await _place("barley_tea")
		var pilgrim := _guest("pilgrim")
		var clone := BoardSystem.clone_guest(pilgrim)
		var skills := func(guest: GuestInstance) -> Array:
			return guest.skill_instances.filter(func(s: SkillInstance) -> bool: return s.definition.id == SKILL_ID)
		assert_eq(skills.call(clone).size(), 1, "the clone's own copy")
		assert_ne(skills.call(clone)[0], skills.call(pilgrim)[0])
		TurnSystem._settle_arrivals()
		await _stall_entry()
		assert_eq(_amounts(pilgrim), [tea.get_fulfillment() + 1], "the original is first at the Tea")
		assert_eq(_amounts(clone), [tea.get_fulfillment()], "the clone comes second: no bonus")


	# --- Feedback ------------------------------------------------------------------

	func _record_views() -> RecordingBoardView:
		var view: RecordingBoardView = autofree(RecordingBoardView.new())
		BoardSystem.set_board_view(view)
		TurnSystem.set_board_view(view)
		return view


	func _detach_views() -> void:
		BoardSystem.set_board_view(null)
		TurnSystem.set_board_view(null)


	func test_the_bonus_pops_over_the_guest_before_its_need_fulfilled():
		await _place("barley_tea")
		var pilgrim := _guest("pilgrim")
		var second := _guest("pilgrim")
		var view := _record_views()
		await _stall_entry()
		_detach_views()
		var shown: Array = view.calls_to("queue_serve_bonus").map(func(c): return c.args)
		assert_eq(shown, [[pilgrim, 1]], "one +1 popup, for the first guest only")
		var order: Array = view.calls.map(func(c): return c.method).filter(
				func(m: String) -> bool: return m in ["queue_serve_bonus", "queue_need_fulfilled"])
		assert_eq(order.slice(0, 2), ["queue_serve_bonus", "queue_need_fulfilled"], "the bonus first")
		assert_true(second.is_in_stall, "the second Pilgrim was served too, with no popup")


	func test_no_popup_when_bewitched_zeroes_the_bonus():
		await _place("barley_tea")
		var pilgrim := _guest("pilgrim")
		_always_bewitch(pilgrim)
		var view := _record_views()
		await _stall_entry()
		_detach_views()
		assert_eq(view.calls_to("queue_serve_bonus"), [], "(Fulfillment + 1) x 0 adds nothing")

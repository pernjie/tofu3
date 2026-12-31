# test/integration/test_fulfill_need_effect.gd
extends "res://test/helpers/test_base.gd"

## FulfillNeedEffect: the single-target and area ("adjacent_guests") paths share
## one per-guest routine, so both resolve need_type "random" to one of that
## guest's unfulfilled needs (a GameRng.EFFECTS draw per guest), read "remaining"
## per guest, and scale by the encounter's benefit_multiplier when one is present.

const STALL_SLOT := Vector2i(3, 1)  # walkway tile (3,0) in front; range 1 covers (2..4, 0)


class TestFulfillNeedPaths:
	extends "res://test/helpers/test_base.gd"

	var _stall: StallInstance
	var _skill: SkillInstance

	func before_each():
		super.before_each()
		GameRng.seed_run(1234)
		_stall = create_stall("barley_tea")
		register_stall(_stall, STALL_SLOT)
		# Any skill works as the resolver: every effect field below is a literal.
		_skill = SkillInstance.new(ContentRegistry.get_definition("skills", "fireworks_burst"), _stall)

	func _guest_at(pos: Vector2i, food: int, joy: int) -> GuestInstance:
		var guest := create_guest("hungry_traveler")
		register_guest(guest, pos)
		guest.current_needs = {"food": food, "joy": joy}
		return guest

	func _area(data: Dictionary) -> FulfillNeedEffect:
		data["type"] = "fulfill_need"
		data["target"] = SkillEffect.AREA_TARGET
		data["range"] = 1
		return FulfillNeedEffect.new(data)

	func _total(guest: GuestInstance) -> int:
		return guest.get_total_remaining_needs()

	func test_area_random_fulfils_a_real_need_of_each_guest():
		var a := _guest_at(Vector2i(2, 0), 3, 3)
		var b := _guest_at(Vector2i(4, 0), 0, 2)  # only Joy left: random must pick Joy
		var result := _area({"need_type": "random", "amount": 1}).execute(
			TriggerContext.create("on_turn_end"), _skill)
		assert_true(result.success)
		assert_eq(_total(a), 5, "one of a's needs went down by 1")
		assert_eq(b.get_remaining_need("joy"), 1, "b's only unfulfilled need (Joy) was picked")
		assert_false(a.current_needs.has("random"), "no need literally called 'random' is touched")
		assert_eq(result.modified_targets.size(), 2)

	func test_area_random_skips_a_fully_fulfilled_guest():
		var done := _guest_at(Vector2i(2, 0), 0, 0)
		var result := _area({"need_type": "random", "amount": 1}).execute(
			TriggerContext.create("on_turn_end"), _skill)
		assert_true(result.success, "nothing to fulfil is a no-op, not a failure")
		assert_eq(_total(done), 0)
		assert_eq(result.modified_targets.size(), 0)

	func test_area_applies_encounter_benefit_multiplier():
		var a := _guest_at(Vector2i(2, 0), 0, 5)
		var b := _guest_at(Vector2i(4, 0), 0, 5)
		var context := TriggerContext.create("on_encounter").with_encounter_result()
		context.encounter_result["benefit_multiplier"] = 2.0
		_area({"need_type": "joy", "amount": 1}).execute(context, _skill)
		assert_eq(a.get_remaining_need("joy"), 3, "1 Joy x2")
		assert_eq(b.get_remaining_need("joy"), 3, "1 Joy x2")

	func test_area_remaining_is_per_guest():
		var a := _guest_at(Vector2i(2, 0), 0, 4)
		var b := _guest_at(Vector2i(4, 0), 0, 1)
		_area({"need_type": "joy", "amount": "remaining"}).execute(TriggerContext.create("on_turn_end"), _skill)
		assert_eq(a.get_remaining_need("joy"), 0)
		assert_eq(b.get_remaining_need("joy"), 0)

	func test_single_target_matches_area_semantics():
		var guest := _guest_at(Vector2i(3, 0), 0, 5)
		var context := TriggerContext.create("on_encounter").with_encounter_result().with_guest(guest)
		context.encounter_result["benefit_multiplier"] = 2.0
		var result := FulfillNeedEffect.new({"type": "fulfill_need", "target": "guest", "need_type": "random",
			"amount": 1}).execute(context, _skill)
		assert_true(result.success)
		assert_eq(guest.get_remaining_need("joy"), 3, "random -> Joy (the only need), 1 x2")
		assert_eq(result.values_changed.get("joy"), {"old": 5, "new": 3}, "single target records the change")

	func test_single_target_failures_are_unchanged():
		var context := TriggerContext.create("on_encounter")
		var result := FulfillNeedEffect.new({"type": "fulfill_need", "target": "guest", "need_type": "joy",
			"amount": 1}).execute(context, _skill)
		assert_false(result.success, "no guest in context fails (on_encounter reads result.success)")

	func test_area_without_board_fails():
		BoardSystem.board = null
		var result := _area({"need_type": "joy", "amount": 1}).execute(TriggerContext.create("on_turn_end"), _skill)
		assert_false(result.success)

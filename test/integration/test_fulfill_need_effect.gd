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

	func test_context_need_is_the_triggers_need():
		var guest := _guest_at(Vector2i(3, 0), 3, 3)
		var context := TriggerContext.create("on_serve").with_guest(guest).with_need_type("joy")
		FulfillNeedEffect.new({"type": "fulfill_need", "target": "guest", "need_type": "context",
			"amount": 1}).execute(context, _skill)
		assert_eq(guest.current_needs, {"food": 3, "joy": 2})

	func test_random_except_the_context_need():
		var guest := _guest_at(Vector2i(3, 0), 3, 3)
		var context := TriggerContext.create("on_serve").with_guest(guest).with_need_type("food")
		var effect := FulfillNeedEffect.new({"type": "fulfill_need", "target": "guest", "need_type": "random",
			"exclude_need_type": "context", "amount": 1})
		effect.execute(context, _skill)
		assert_eq(guest.current_needs, {"food": 3, "joy": 2}, "the only other need")
		guest.current_needs["joy"] = 0
		var result := effect.execute(context, _skill)
		assert_true(result.success, "no other need left: a no-op")
		assert_eq(guest.current_needs, {"food": 3, "joy": 0})

	func test_a_guest_leaving_the_sweep_is_skipped():
		var guest := _guest_at(Vector2i(3, 0), 3, 3)
		guest.is_exiting = true
		var context := TriggerContext.create("on_serve").with_guest(guest)
		FulfillNeedEffect.new({"type": "fulfill_need", "target": "guest", "need_type": "joy",
			"amount": 1}).execute(context, _skill)
		assert_eq(guest.get_remaining_need("joy"), 3, "Banished or Ascending: never fulfilled")

	func test_max_targets_picks_the_first_guest_with_the_need():
		var fed := _guest_at(Vector2i(2, 0), 3, 0)
		var a := _guest_at(Vector2i(3, 0), 0, 3)
		var b := _guest_at(Vector2i(4, 0), 0, 3)
		var data := {"need_type": "joy", "amount": 1, "max_targets": 1}
		var result := _area(data).execute(TriggerContext.create("on_serve"), _skill)
		assert_eq(result.modified_targets, [a] as Array[BaseInstance], "a guest without Joy is never the pick")
		assert_eq(fed.get_remaining_need("food"), 3)
		assert_eq(b.get_remaining_need("joy"), 3, "one guest only")

	func test_max_targets_prefers_the_nearest():
		var far := _guest_at(Vector2i(1, 0), 0, 3)  # 2 tiles from the slot, first in route order
		var near := _guest_at(Vector2i(5, 0), 0, 3)  # 2 tiles too
		var nearest := _guest_at(Vector2i(4, 0), 0, 3)  # 1 tile
		var data := {"need_type": "joy", "amount": 1, "max_targets": 2}
		data["type"] = "fulfill_need"
		data["target"] = SkillEffect.AREA_TARGET
		data["range"] = 2
		FulfillNeedEffect.new(data).execute(TriggerContext.create("on_serve"), _skill)
		assert_eq(nearest.get_remaining_need("joy"), 2, "nearest first")
		assert_eq(far.get_remaining_need("joy"), 2, "then route order among equals")
		assert_eq(near.get_remaining_need("joy"), 3)

	func test_area_without_board_fails():
		BoardSystem.board = null
		var result := _area({"need_type": "joy", "amount": 1}).execute(TriggerContext.create("on_turn_end"), _skill)
		assert_false(result.success)

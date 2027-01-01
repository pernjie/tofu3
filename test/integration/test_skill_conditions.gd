# test/integration/test_skill_conditions.gd
#
# Tests for skill conditions in isolation — creates conditions directly
# and evaluates them against crafted contexts and skill instances.
extends "res://test/helpers/test_base.gd"


class TestStallStockCheck:
	extends "res://test/helpers/test_base.gd"

	var _stall: StallInstance
	var _skill: SkillInstance

	func before_each():
		super.before_each()
		_stall = create_stall("barley_tea")
		register_stall(_stall, Vector2i(2, 1))
		# Create a dummy skill for parameter resolution
		var skill_def = ContentRegistry.get_definition("skills", "restock_on_deplete")
		var guest = create_guest("peddler")
		_skill = SkillInstance.new(skill_def, guest)

	func test_equal_zero_passes_when_empty():
		_stall.current_stock = 0
		var condition = StallStockCheckCondition.new({
			"type": "stall_stock_check", "comparison": "equal", "value": 0
		})
		var ctx = TriggerContext.create("on_serve").with_stall(_stall)
		assert_true(condition.evaluate(ctx, _skill),
			"stall_stock_check equal 0 should pass when stock is 0")

	func test_equal_zero_fails_when_stocked():
		_stall.current_stock = 3
		var condition = StallStockCheckCondition.new({
			"type": "stall_stock_check", "comparison": "equal", "value": 0
		})
		var ctx = TriggerContext.create("on_serve").with_stall(_stall)
		assert_false(condition.evaluate(ctx, _skill),
			"stall_stock_check equal 0 should fail when stock is 3")

	func test_greater_than():
		_stall.current_stock = 5
		var condition = StallStockCheckCondition.new({
			"type": "stall_stock_check", "comparison": "greater_than", "value": 2
		})
		var ctx = TriggerContext.create("on_serve").with_stall(_stall)
		assert_true(condition.evaluate(ctx, _skill),
			"stall_stock_check greater_than 2 should pass when stock is 5")


class TestHasDebuff:
	extends "res://test/helpers/test_base.gd"

	func test_passes_with_debuff():
		var guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(2, 0))
		BoardSystem.inflict_status(guest, "bewitched", 1)

		var skill_def = ContentRegistry.get_definition("skills", "zen_garden_debuff_bonus")
		var stall = create_stall("zen_garden")
		var skill = SkillInstance.new(skill_def, stall)

		var condition = HasDebuffCondition.new({
			"type": "has_debuff", "target": "guest"
		})
		var ctx = TriggerContext.create("on_pre_serve").with_guest(guest)
		assert_true(condition.evaluate(ctx, skill),
			"has_debuff should pass when guest has bewitched (debuff)")

	func test_fails_without_debuff():
		var guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(2, 0))
		# No debuff applied

		var skill_def = ContentRegistry.get_definition("skills", "zen_garden_debuff_bonus")
		var stall = create_stall("zen_garden")
		var skill = SkillInstance.new(skill_def, stall)

		var condition = HasDebuffCondition.new({
			"type": "has_debuff", "target": "guest"
		})
		var ctx = TriggerContext.create("on_pre_serve").with_guest(guest)
		assert_false(condition.evaluate(ctx, skill),
			"has_debuff should fail when guest has no debuff")


class TestNeedThreshold:
	extends "res://test/helpers/test_base.gd"

	func test_greater_than_passes():
		var guest = create_guest("playful_child")  # joy: 2
		register_guest(guest, Vector2i(2, 0))
		var skill_def = ContentRegistry.get_definition("skills", "encounter_fulfill_need")
		var fox = create_guest("nine_tailed_fox")
		var skill = SkillInstance.new(skill_def, fox)
		skill.parameter_overrides["need_type"] = "joy"

		var condition = NeedThresholdCondition.new({
			"type": "need_threshold", "target": "target",
			"need_type": "{need_type}", "comparison": "greater_than", "value": 0
		})
		var ctx = TriggerContext.create("on_encounter") \
			.with_guest(guest).with_target(guest)
		assert_true(condition.evaluate(ctx, skill),
			"need_threshold joy > 0 should pass when joy is 2")

	func test_greater_than_fails_when_zero():
		var guest = create_guest("playful_child")
		register_guest(guest, Vector2i(2, 0))
		guest.current_needs["joy"] = 0
		var skill_def = ContentRegistry.get_definition("skills", "encounter_fulfill_need")
		var fox = create_guest("nine_tailed_fox")
		var skill = SkillInstance.new(skill_def, fox)
		skill.parameter_overrides["need_type"] = "joy"

		var condition = NeedThresholdCondition.new({
			"type": "need_threshold", "target": "target",
			"need_type": "{need_type}", "comparison": "greater_than", "value": 0
		})
		var ctx = TriggerContext.create("on_encounter") \
			.with_guest(guest).with_target(guest)
		assert_false(condition.evaluate(ctx, skill),
			"need_threshold joy > 0 should fail when joy is 0")


class TestCompareNeeds:
	extends "res://test/helpers/test_base.gd"

	func test_less_or_equal_passes():
		var hanzaki = create_guest("hanzaki")  # interact: 3
		var target = create_guest("playful_child")  # joy: 2
		register_guest(hanzaki, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))

		var skill_def = ContentRegistry.get_definition("skills", "encounter_banish")
		var skill = SkillInstance.new(skill_def, hanzaki)

		var condition = CompareNeedsCondition.new({
			"type": "compare_needs", "target": "target",
			"compare_to": "source", "comparison": "less_or_equal"
		})
		var ctx = TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(hanzaki).with_target(target)
		# target(2) <= source(3) → true
		assert_true(condition.evaluate(ctx, skill),
			"compare_needs less_or_equal should pass when target(2) <= source(3)")

	func test_less_or_equal_fails():
		var hanzaki = create_guest("hanzaki")  # interact: 3
		var target = create_guest("hungry_traveler")
		register_guest(hanzaki, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		target.current_needs["food"] = 5  # total 5 > 3

		var skill_def = ContentRegistry.get_definition("skills", "encounter_banish")
		var skill = SkillInstance.new(skill_def, hanzaki)

		var condition = CompareNeedsCondition.new({
			"type": "compare_needs", "target": "target",
			"compare_to": "source", "comparison": "less_or_equal"
		})
		var ctx = TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(hanzaki).with_target(target)
		# target(5) <= source(3) → false
		assert_false(condition.evaluate(ctx, skill),
			"compare_needs less_or_equal should fail when target(5) > source(3)")


class TestAmountCheck:
	extends "res://test/helpers/test_base.gd"

	func test_equal_passes():
		var tea_master = create_guest("tea_master")
		var skill_def = ContentRegistry.get_definition("skills", "perfectionist")
		var skill = SkillInstance.new(skill_def, tea_master)
		# Default required_amount is 2

		var condition = AmountCheckCondition.new({
			"type": "amount_check", "comparison": "equal", "value": "{required_amount}"
		})
		var ctx = TriggerContext.create("on_need_fulfilled").with_amount(2)
		assert_true(condition.evaluate(ctx, skill),
			"amount_check equal 2 should pass when amount is 2")

	func test_equal_fails():
		var tea_master = create_guest("tea_master")
		var skill_def = ContentRegistry.get_definition("skills", "perfectionist")
		var skill = SkillInstance.new(skill_def, tea_master)

		var condition = AmountCheckCondition.new({
			"type": "amount_check", "comparison": "equal", "value": "{required_amount}"
		})
		var ctx = TriggerContext.create("on_need_fulfilled").with_amount(1)
		assert_false(condition.evaluate(ctx, skill),
			"amount_check equal 2 should fail when amount is 1")


class TestStateLessThan:
	extends "res://test/helpers/test_base.gd"

	func test_passes_when_below_threshold():
		var relic = create_relic("gourd")
		register_relic(relic, Vector2i(1, 1))
		var skill = relic.skill_instances[0]

		var condition = StateLessThanCondition.new({
			"type": "state_less_than", "state_key": "restock_count", "value": 1
		})
		var ctx = TriggerContext.create("on_restock")
		# state starts at 0, threshold is 1 → 0 < 1 → true
		assert_true(condition.evaluate(ctx, skill),
			"state_less_than should pass when state(0) < threshold(1)")

	func test_fails_when_at_threshold():
		var relic = create_relic("gourd")
		register_relic(relic, Vector2i(1, 1))
		var skill = relic.skill_instances[0]
		skill.set_state("restock_count", 1)

		var condition = StateLessThanCondition.new({
			"type": "state_less_than", "state_key": "restock_count", "value": 1
		})
		var ctx = TriggerContext.create("on_restock")
		# state is 1, threshold is 1 → 1 < 1 → false
		assert_false(condition.evaluate(ctx, skill),
			"state_less_than should fail when state(1) == threshold(1)")

	func test_fails_when_above_threshold():
		var relic = create_relic("gourd")
		register_relic(relic, Vector2i(1, 1))
		var skill = relic.skill_instances[0]
		skill.set_state("restock_count", 3)

		var condition = StateLessThanCondition.new({
			"type": "state_less_than", "state_key": "restock_count", "value": 1
		})
		var ctx = TriggerContext.create("on_restock")
		assert_false(condition.evaluate(ctx, skill),
			"state_less_than should fail when state(3) > threshold(1)")


class TestStallStatCheck:
	extends "res://test/helpers/test_base.gd"

	## Reads the stall's live getters, so modifiers count.

	var _skill: SkillInstance

	func before_each():
		super.before_each()
		var skill_def = ContentRegistry.get_definition("skills", "taster_fulfillment_one_only")
		_skill = SkillInstance.new(skill_def, create_guest("taster"))

	func _check(stall: StallInstance, data: Dictionary) -> bool:
		data["type"] = "stall_stat_check"
		var ctx = TriggerContext.create("on_pre_enter_stall").with_stall(stall)
		return StallStatCheckCondition.new(data).evaluate(ctx, _skill)

	func test_fulfillment_equal_reads_the_stat():
		var tea = create_stall("barley_tea")  # Fulfillment 1
		var stones = create_stall("stone_stacking")  # Fulfillment 2
		assert_true(_check(tea, {"stat": "fulfillment", "comparison": "equal", "value": 1}))
		assert_false(_check(stones, {"stat": "fulfillment", "comparison": "equal", "value": 1}))

	func test_invert_flips_the_result():
		var tea = create_stall("barley_tea")
		var stones = create_stall("stone_stacking")
		var data := {"stat": "fulfillment", "comparison": "equal", "value": 1, "invert": true}
		assert_false(_check(tea, data.duplicate()), "Fulfillment 1 fails the inverted check")
		assert_true(_check(stones, data.duplicate()), "Fulfillment 2 passes the inverted check")

	func test_value_follows_modifiers():
		var tea = create_stall("barley_tea")
		register_stall(tea, Vector2i(2, 1))
		BoardSystem.inflict_status(tea, "moonlit_1", 1)
		assert_eq(tea.get_fulfillment(), 2, "Moonlit (+1 Fulfillment) lifts Fulfillment to 2")
		assert_true(_check(tea, {"stat": "fulfillment", "comparison": "equal", "value": 2}))

	func test_parameter_reference_resolves():
		var tea = create_stall("barley_tea")
		assert_true(_check(tea, {"stat": "fulfillment", "comparison": "equal", "value": "{fulfillment}"}),
			"{fulfillment} resolves to the skill default 1")

	func test_other_stats():
		var footbath = create_stall("footbath")  # Fee 2, Cap 2, Dur 3
		assert_true(_check(footbath, {"stat": "cost_to_guest", "comparison": "equal", "value": 2}))
		assert_true(_check(footbath, {"stat": "capacity", "comparison": "greater_or_equal", "value": 2}))
		assert_true(_check(footbath, {"stat": "service_duration", "comparison": "less_than", "value": 4}))

	func test_fails_without_stall_or_with_unknown_stat():
		var ctx = TriggerContext.create("on_pre_enter_stall")
		var condition = StallStatCheckCondition.new({"type": "stall_stat_check", "value": 1})
		assert_false(condition.evaluate(ctx, _skill), "no stall in context")
		var tea = create_stall("barley_tea")
		assert_false(_check(tea, {"stat": "no_such_stat", "comparison": "equal", "value": 1}))



class TestStallRestocking:
	extends "res://test/helpers/test_base.gd"

	## Restocking (StallInstance.is_restocking): Stocked, 0 Stock, Restock countdown running.

	func _check(stall: StallInstance, invert: bool = false) -> bool:
		var ctx = TriggerContext.create("on_pass_stall").with_stall(stall)
		return StallRestockingCondition.new({"type": "stall_restocking", "invert": invert}).evaluate(ctx, null)

	func test_an_emptied_tea_is_restocking_until_it_restocks():
		var tea = create_stall("barley_tea")
		assert_false(_check(tea), "a full Tea is not restocking")
		tea.use_stock(tea.current_stock)
		assert_eq(tea.restock_cooldown, tea.get_restock_duration(), "running out starts the countdown")
		assert_true(_check(tea))
		assert_false(_check(tea, true), "invert")
		tea.restock()
		tea.restock_cooldown = 0
		assert_false(_check(tea), "restocked")

	func test_service_stalls_and_sold_out_stalls_are_not_restocking():
		assert_false(_check(create_stall("hotpot")), "a Service stall has no Stock")
		var offerings = create_stall("paper_offerings")  # no auto Restock
		offerings.use_stock(offerings.current_stock)
		assert_eq(offerings.restock_cooldown, 0)
		assert_false(_check(offerings), "sold out, never Restocks on its own")

	func test_fails_without_a_stall():
		var ctx = TriggerContext.create("on_pass_stall")
		assert_false(StallRestockingCondition.new({"type": "stall_restocking"}).evaluate(ctx, null))


class TestStallNeedType:
	extends "res://test/helpers/test_base.gd"

	func _check(stall: StallInstance, need_type: String) -> bool:
		var ctx = TriggerContext.create("on_pass_stall").with_stall(stall)
		return StallNeedTypeCondition.new({"type": "stall_need_type", "need_type": need_type}).evaluate(ctx, null)

	func test_matches_the_live_need_type():
		var tea = create_stall("barley_tea")
		assert_true(_check(tea, "food"))
		assert_false(_check(tea, "joy"))
		tea.need_type_override = "joy"
		assert_true(_check(tea, "joy"), "a need change counts (Silk Market)")
		assert_false(_check(tea, "food"))

	func test_an_any_stall_serves_every_need_type():
		var offerings = create_stall("paper_offerings")
		assert_true(_check(offerings, "food"))
		assert_true(_check(offerings, "joy"))

class TestMissingParameterReference:
	extends "res://test/helpers/test_base.gd"

	## A "{param}" a condition reads that the skill does not define is a data bug
	## (usually a typo). It still resolves to 0, as it always has, but loudly:
	## push_error, so GUT, the sim and the editor all flag it. The data validator
	## rejects such references before they ship (tools/validate_data.py).

	var _skill: SkillInstance

	func before_each():
		super.before_each()
		var skill_def = ContentRegistry.get_definition("skills", "taster_fulfillment_one_only")
		_skill = SkillInstance.new(skill_def, create_guest("taster"))

	func test_typo_reference_resolves_to_zero_with_an_error():
		var condition := StallStatCheckCondition.new({
			"type": "stall_stat_check", "stat": "fulfillment", "comparison": "greater_than",
			"value": "{fulfillmnet}"})
		assert_eq(condition.resolve_int_parameter("value", _skill), 0,
			"An unresolved condition reference still reads 0")
		assert_push_error("fulfillmnet", "The typo is reported as an error naming the parameter")

	func test_known_reference_raises_no_error():
		var condition := StallStatCheckCondition.new({
			"type": "stall_stat_check", "stat": "fulfillment", "comparison": "equal", "value": "{fulfillment}"})
		assert_eq(condition.resolve_int_parameter("value", _skill), 1)
		assert_push_error_count(0)

	func test_persistent_state_reference_raises_no_error():
		# A reference may also resolve from the owner's persistent_state (e.g. a
		# discover result); that is not an error.
		_skill.owner.persistent_state["chosen_threshold"] = 3
		var condition := StallStatCheckCondition.new({
			"type": "stall_stat_check", "stat": "fulfillment", "comparison": "equal",
			"value": "{chosen_threshold}"})
		assert_eq(condition.resolve_int_parameter("value", _skill), 3)
		assert_push_error_count(0)

	func test_effect_reference_still_falls_back_to_default():
		# Effects keep their policy: a missing reference warns and uses the default.
		var effect := SkillEffect.new({"type": "test", "amount": "{amuont}"})
		assert_eq(effect.resolve_int_parameter("amount", _skill, 7), 7)
		assert_push_error_count(0)

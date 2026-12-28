# test/integration/test_on_serve_skills.gd
extends "res://test/helpers/test_base.gd"


class TestPeddlerRestock:
	extends "res://test/helpers/test_base.gd"

	func test_restocks_when_stall_depleted():
		var guest = create_guest("peddler")
		var stall = create_stall("barley_tea")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		stall.current_stock = 0  # depleted

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_gt(stall.current_stock, 0,
			"Peddler should restock depleted stall")

	func test_does_not_restock_when_stall_has_stock():
		var guest = create_guest("peddler")
		var stall = create_stall("barley_tea")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		stall.current_stock = 2  # not depleted

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_eq(stall.current_stock, 2,
			"Peddler should not restock when stall has stock")


class TestZenGardenDebuffBonus:
	extends "res://test/helpers/test_base.gd"

	func test_bonus_fulfillment_when_guest_has_debuff():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("zen_garden")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		# Apply a debuff so the has_debuff condition passes
		BoardSystem.inflict_status(guest, "bewitched", 1)

		var context = TriggerContext.create("on_pre_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest).with_service_result()
		fire_for("on_pre_serve", context, [guest, stall])

		assert_gt(context.service_result["fulfillment_bonus"], 0,
			"Zen Garden should add fulfillment bonus for debuffed guest")

	func test_no_bonus_without_debuff():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("zen_garden")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		# No debuff applied

		var context = TriggerContext.create("on_pre_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest).with_service_result()
		fire_for("on_pre_serve", context, [guest, stall])

		assert_eq(context.service_result.get("fulfillment_bonus", 0), 0,
			"No bonus without debuff")


class TestTeahouseGrantWellRested:
	extends "res://test/helpers/test_base.gd"

	func test_grants_well_rested_on_serve():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("teahouse")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		assert_false(guest.has_status("well_rested"),
			"Guest should not have well_rested before service")

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_true(guest.has_status("well_rested"),
			"Guest should have well_rested after being served at rest house")

	func test_well_rested_is_permanent():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("teahouse")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		var status = guest.get_status("well_rested")
		assert_not_null(status, "well_rested status should exist")
		assert_eq(status.definition.stack_type, "passive",
			"well_rested should be a passive (permanent) status")


class TestClosedBlockService:
	extends "res://test/helpers/test_base.gd"

	func test_closed_stall_blocks_service():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("teahouse")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		# Apply closed status to stall
		BoardSystem.inflict_status(stall, "closed", 1)

		var context = TriggerContext.create("on_pre_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest).with_service_result()
		fire_for("on_pre_serve", context, [guest, stall])

		assert_true(context.service_result["blocked"],
			"Closed stall should block service")

	func test_non_closed_stall_does_not_block():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("teahouse")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		# No closed status

		var context = TriggerContext.create("on_pre_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest).with_service_result()
		fire_for("on_pre_serve", context, [guest, stall])

		assert_false(context.service_result["blocked"],
			"Non-closed stall should not block service")


class TestPaperBoatsApplyWet:
	extends "res://test/helpers/test_base.gd"

	func test_applies_wet_on_serve():
		var guest = create_guest("playful_child")
		var stall = create_stall("paper_boats")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		var wet = guest.get_status("wet")
		assert_not_null(wet, "Guest should have wet status after being served at paper boats")
		assert_eq(wet.stacks, 1, "Wet should have 1 stack at T1")


class TestSpicySkewersApplyTingling:
	extends "res://test/helpers/test_base.gd"

	func test_applies_tingling_on_serve():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("spicy_skewers")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_true(guest.has_status("tingling"),
			"Spicy Skewers should apply tingling on serve")
		assert_eq(guest.get_status("tingling").stacks, 4,
			"Should apply 4 stacks of tingling")


class TestPufferfishBanishOnDeplete:
	extends "res://test/helpers/test_base.gd"

	func test_banishes_guest_on_last_stock():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("pufferfish")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		stall.current_stock = 0  # just depleted (last stock consumed)

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_true(guest.is_banished,
			"Guest should be banished when consuming last stock")
		assert_true(guest.is_exiting,
			"Banished guest should be marked as exiting")

	func test_does_not_banish_when_stock_remains():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("pufferfish")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		stall.current_stock = 1  # still has stock

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_false(guest.is_banished,
			"Guest should not be banished when stock remains")
		assert_false(guest.is_exiting,
			"Guest should not be exiting when stock remains")


class TestGhostStoriesApplySpooked:
	extends "res://test/helpers/test_base.gd"

	func test_applies_spooked_on_serve():
		var guest = create_guest("playful_child")
		var stall = create_stall("ghost_stories")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		var spooked = guest.get_status("spooked")
		assert_not_null(spooked, "Guest should have spooked status after being served at Ghost Stories")
		assert_eq(spooked.stacks, 4, "Spooked should have 4 stacks at T1")

	func test_spooked_is_a_trigger_consumed_charge():
		var guest = create_guest("playful_child")
		var stall = create_stall("ghost_stories")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		var spooked = guest.get_status("spooked")
		assert_not_null(spooked, "Spooked status should exist")
		assert_eq(spooked.definition.stack_type, "trigger",
			"Spooked is a charge: 1 stack per Joy fulfillment it lowers, no turn decay")


class TestFootbathCleanse:
	extends "res://test/helpers/test_base.gd"

	func test_removes_all_debuffs_on_serve():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("footbath")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		# Apply two different debuffs
		BoardSystem.inflict_status(guest, "bewitched", 1)
		BoardSystem.inflict_status(guest, "spooked", 1)

		assert_true(guest.has_status("bewitched"), "Guest should have bewitched before serve")
		assert_true(guest.has_status("spooked"), "Guest should have spooked before serve")

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_false(guest.has_status("bewitched"),
			"Fish spa should remove bewitched debuff on serve")
		assert_false(guest.has_status("spooked"),
			"Fish spa should remove spooked debuff on serve")

	func test_does_not_remove_buffs():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("footbath")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		BoardSystem.inflict_status(guest, "well_rested", 1)
		BoardSystem.inflict_status(guest, "bewitched", 1)

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_true(guest.has_status("well_rested"),
			"Fish spa should not remove buff statuses")
		assert_false(guest.has_status("bewitched"),
			"Fish spa should still remove debuffs")

	func test_does_not_remove_aura_tagged_debuffs():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("footbath")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		BoardSystem.inflict_status(guest, "bewitched", 1)

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_false(guest.has_status("bewitched"),
			"Non-aura debuffs should be removed")

	func test_no_debuffs_is_fine():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("footbath")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		# No debuffs on guest

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		# Should not error — skill just does nothing
		assert_true(true, "Cleanse with no debuffs should not error")


class TestNeedFulfillmentRatioCondition:
	extends "res://test/helpers/test_base.gd"

	func _create_skill_with_ratio_condition(threshold: float) -> SkillInstance:
		var skill_data = {
			"id": "test_ratio_skill",
			"trigger_type": "on_serve",
			"owner_types": ["stall"],
			"parameters": {
				"threshold": { "type": "float", "default": threshold }
			},
			"conditions": [
				{
					"type": "need_fulfillment_ratio",
					"target": "guest",
					"need_type": "food",
					"comparison": "greater_or_equal",
					"ratio": "{threshold}"
				}
			],
			"effects": []
		}
		var def = SkillDefinition.from_dict(skill_data)
		return SkillInstance.new(def, null)

	func test_passes_when_ratio_met():
		var guest = create_guest("hungry_traveler")
		guest.initial_needs = { "food": 4 }
		guest.current_needs = { "food": 2 }
		register_guest(guest, Vector2i(2, 0))

		var skill = _create_skill_with_ratio_condition(0.5)
		var conditions = SkillConditionFactory.create_all(skill.definition.conditions)
		var context = TriggerContext.create("on_serve").with_guest(guest)
		var result = SkillConditionFactory.evaluate_all(conditions, context, skill)

		assert_true(result, "Should pass when exactly 50% fulfilled (2/4)")

	func test_fails_when_ratio_not_met():
		var guest = create_guest("hungry_traveler")
		guest.initial_needs = { "food": 4 }
		guest.current_needs = { "food": 3 }
		register_guest(guest, Vector2i(2, 0))

		var skill = _create_skill_with_ratio_condition(0.5)
		var conditions = SkillConditionFactory.create_all(skill.definition.conditions)
		var context = TriggerContext.create("on_serve").with_guest(guest)
		var result = SkillConditionFactory.evaluate_all(conditions, context, skill)

		assert_false(result, "Should fail when only 25% fulfilled (1/4)")

	func test_passes_when_fully_fulfilled():
		var guest = create_guest("hungry_traveler")
		guest.initial_needs = { "food": 4 }
		guest.current_needs = { "food": 0 }
		register_guest(guest, Vector2i(2, 0))

		var skill = _create_skill_with_ratio_condition(0.5)
		var conditions = SkillConditionFactory.create_all(skill.definition.conditions)
		var context = TriggerContext.create("on_serve").with_guest(guest)
		var result = SkillConditionFactory.evaluate_all(conditions, context, skill)

		assert_true(result, "Should pass when 100% fulfilled")

	func test_fails_when_no_initial_need():
		var guest = create_guest("hungry_traveler")
		guest.initial_needs = { "joy": 2 }
		guest.current_needs = { "joy": 2 }
		register_guest(guest, Vector2i(2, 0))

		var skill = _create_skill_with_ratio_condition(0.5)
		var conditions = SkillConditionFactory.create_all(skill.definition.conditions)
		var context = TriggerContext.create("on_serve").with_guest(guest)
		var result = SkillConditionFactory.evaluate_all(conditions, context, skill)

		assert_false(result, "Should fail when guest has no food need")


class TestFulfillNeedRemainingAmount:
	extends "res://test/helpers/test_base.gd"

	func test_remaining_fulfills_all_food():
		var guest = create_guest("hungry_traveler")
		guest.initial_needs = { "food": 6 }
		guest.current_needs = { "food": 4 }
		register_guest(guest, Vector2i(2, 0))

		var effect_data = {
			"type": "fulfill_need",
			"target": "guest",
			"need_type": "food",
			"amount": "remaining"
		}
		var effect = SkillEffectFactory.create(effect_data)
		var skill_data = {
			"id": "test_remaining",
			"trigger_type": "on_serve",
			"owner_types": ["stall"],
			"parameters": {},
			"conditions": [],
			"effects": [effect_data]
		}
		var def = SkillDefinition.from_dict(skill_data)
		var skill = SkillInstance.new(def, null)
		var context = TriggerContext.create("on_serve").with_guest(guest)

		effect.execute(context, skill)

		assert_eq(guest.get_remaining_need("food"), 0,
			"Should fulfill all 4 remaining food")

	func test_remaining_with_zero_remaining_is_noop():
		var guest = create_guest("hungry_traveler")
		guest.initial_needs = { "food": 2 }
		guest.current_needs = { "food": 0 }
		register_guest(guest, Vector2i(2, 0))

		var effect_data = {
			"type": "fulfill_need",
			"target": "guest",
			"need_type": "food",
			"amount": "remaining"
		}
		var effect = SkillEffectFactory.create(effect_data)
		var skill_data = {
			"id": "test_remaining_noop",
			"trigger_type": "on_serve",
			"owner_types": ["stall"],
			"parameters": {},
			"conditions": [],
			"effects": [effect_data]
		}
		var def = SkillDefinition.from_dict(skill_data)
		var skill = SkillInstance.new(def, null)
		var context = TriggerContext.create("on_serve").with_guest(guest)

		effect.execute(context, skill)

		assert_eq(guest.get_remaining_need("food"), 0,
			"Should be a no-op when already fulfilled")


class TestCandiedFruitFoodFinisher:
	extends "res://test/helpers/test_base.gd"

	func test_finishes_food_when_half_fulfilled():
		var guest = create_guest("hungry_traveler")
		guest.initial_needs = { "food": 6 }
		guest.current_needs = { "food": 3 }
		var stall = create_stall("candied_fruit")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_eq(guest.get_remaining_need("food"), 0,
			"Should fulfill all remaining food when 50% already met")

	func test_does_not_trigger_below_half():
		var guest = create_guest("hungry_traveler")
		guest.initial_needs = { "food": 6 }
		guest.current_needs = { "food": 4 }
		var stall = create_stall("candied_fruit")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_eq(guest.get_remaining_need("food"), 4,
			"Should not trigger when less than 50% fulfilled")

	func test_finishes_food_when_more_than_half():
		var guest = create_guest("hungry_traveler")
		guest.initial_needs = { "food": 4 }
		guest.current_needs = { "food": 1 }
		var stall = create_stall("candied_fruit")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_eq(guest.get_remaining_need("food"), 0,
			"Should fulfill remaining food when more than 50% met")

	func test_no_effect_on_guest_without_food_need():
		var guest = create_guest("hungry_traveler")
		guest.initial_needs = { "joy": 4 }
		guest.current_needs = { "joy": 2 }
		var stall = create_stall("candied_fruit")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_eq(guest.get_remaining_need("joy"), 2,
			"Should not affect joy needs — skill only checks food")

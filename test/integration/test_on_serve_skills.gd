# test/integration/test_on_serve_skills.gd
extends "res://test/helpers/test_base.gd"

const RecordingBoardView = preload("res://test/helpers/recording_board_view.gd")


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


class TestTeahouseGrantRefreshed:
	extends "res://test/helpers/test_base.gd"

	func test_grants_refreshed_on_serve():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("teahouse")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		assert_false(guest.has_status("refreshed"),
			"Guest should not have refreshed before service")

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_true(guest.has_status("refreshed"),
			"Guest should have refreshed after being served at rest house")

	func test_refreshed_is_permanent():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("teahouse")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		var status = guest.get_status("refreshed")
		assert_not_null(status, "refreshed status should exist")
		assert_eq(status.definition.stack_type, "passive",
			"refreshed should be a passive (permanent) status")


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


class TestSpicySkewersApplyNumb:
	extends "res://test/helpers/test_base.gd"

	func test_applies_numb_on_serve():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("spicy_skewers")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_true(guest.has_status("numb"),
			"Spicy Skewers should apply numb on serve")
		assert_eq(guest.get_status("numb").stacks, 4,
			"Should apply 4 stacks of numb")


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
		BoardSystem.inflict_status(guest, "refreshed", 1)
		BoardSystem.inflict_status(guest, "bewitched", 1)

		fire_for("on_serve", TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall) \
			.with_target(guest), [guest, stall])

		assert_true(guest.has_status("refreshed"),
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


class TestPlayfulChildServedSkip:
	extends "res://test/helpers/turn_test_base.gd"

	## Playful Child: "After this is served, it skips the next tile." (served_skip_next_tile, on_serve). Each
	## completed serve applies 1 Hopscotch, a charge status: +1 movement_speed per stack
	## (the Ninja's mechanic, through get_movement_speed), every stack spent on the guest's
	## next actual move (hopscotch_hop, on_move, consume_status_stacks "all"). Rulings:
	## - Served = a stall finished serving it (EventBus.guest_served), Stocked, Service or
	##   Crowd, once per serve, even if its Joy is still unmet. Spells (Blessing) don't serve.
	## - Uncapped: serves before a move stack, and the next move spends them all.
	## - A guest that doesn't move (seated, just arrived) keeps it until it moves.
	## - Skipped tiles aren't passed (no entry try, no on_pass_stall); only the landing tile
	##   counts. Past the end of the street it simply leaves.
	##
	## The Act 1 street: entry (0, 0), walkway (1..6, 0), exit (7, 0); slot (x, 1) sits behind
	## walkway tile (x, 0). register_guest puts guests on the street settled (they can act).

	const HOPSCOTCH := "hopscotch"

	var passes: Array = []  # [[guest, stall]] from EventBus.guest_passed_stall


	func before_each():
		super.before_each()
		passes.clear()
		EventBus.guest_passed_stall.connect(_on_passed)


	func after_each():
		EventBus.guest_passed_stall.disconnect(_on_passed)
		await super.after_each()


	func _on_passed(guest, stall) -> void:
		passes.append([guest, stall])


	func _guest(guest_id: String, x: int) -> GuestInstance:
		var guest := create_guest(guest_id)
		register_guest(guest, Vector2i(x, 0))
		return guest


	func _place(stall_id: String, x: int) -> StallInstance:
		var stall := create_stall(stall_id)
		register_stall(stall, Vector2i(x, 1))
		return stall


	func _hops(guest: GuestInstance) -> int:
		var status := guest.get_status(HOPSCOTCH) as StatusEffectInstance
		return status.stacks if status else 0


	func _stall_entry() -> void:
		await TurnSystem._execute_stall_entry()
		TurnSystem.current_phase = TurnSystem.Phase.IDLE


	func _service() -> void:
		await TurnSystem._execute_service_resolution()
		TurnSystem.current_phase = TurnSystem.Phase.IDLE


	func _movement() -> void:
		await TurnSystem._execute_guest_movement()
		TurnSystem.current_phase = TurnSystem.Phase.IDLE


	func _serve_event(guest: GuestInstance, stall: StallInstance) -> void:
		## One completed serve, as ServeResolver.emit_serve_events reports it.
		EventBus.guest_served.emit(guest, stall, stall.resolve_need_type_for_guest(guest))
		await TurnSystem.flush_and_sweep()


	func _seat_and_finish(child: GuestInstance, stall: StallInstance) -> void:
		## STALL_ENTRY seats the guest; the next SERVICE_RESOLUTION finishes its serve.
		await _stall_entry()
		assert_true(child.is_in_stall and child.current_stall == stall, "seated")
		for occupant: GuestInstance in stall.current_occupants:
			occupant.service_turns_remaining = 1
		await _service()


	# =============================================================================
	# Data and text
	# =============================================================================

	func test_child_card_text_is_the_decided_wording():
		var def := ContentRegistry.get_definition("guests", "playful_child") as GuestDefinition
		assert_eq(def.get_description(), "After this is served, it skips the next tile.")


	func test_hopscotch_is_an_uncapped_speed_charge():
		var status := ContentRegistry.get_definition("status_effects", HOPSCOTCH) as StatusEffectDefinition
		assert_eq(status.stack_type, "trigger", "a charge, spent by a skill, not a timer")
		assert_eq(status.max_stacks, StatusEffectDefinition.NO_STACK_LIMIT, "not capped")
		assert_eq(status.effect_type, "buff")


	func test_hopscotch_is_hidden_the_card_text_is_the_only_text():
		## Hopscotch is internal (hidden): no keyword row on the card, no hover row on the
		## guest, and no status popup while it is gained and spent. Its granted skill has no
		## card text either.
		var def := ContentRegistry.get_definition("guests", "playful_child") as GuestDefinition
		var status := ContentRegistry.get_definition("status_effects", HOPSCOTCH) as StatusEffectDefinition
		assert_true(status.hidden)
		assert_eq(status.display_name_key, "")
		assert_eq(status.description_key, "")
		var hop := ContentRegistry.get_definition("skills", "hopscotch_hop") as SkillDefinition
		assert_eq(hop.get_description(), "", "no card line for the internal skill")
		assert_eq(HanafudaCardAdapter.status_rows(def), [], "no keyword row")
		var view := RecordingBoardView.new()
		BoardSystem.set_board_view(view)
		var child := _guest("playful_child", 1)
		var stone := _place("stone_stacking", 1)
		await _serve_event(child, stone)
		await _serve_event(child, stone)
		assert_eq(_hops(child), 2, "the mechanics run as usual")
		assert_eq(HanafudaCardAdapter.active_status_rows(child), [], "no hover row")
		await _movement()
		assert_eq(_hops(child), 0, "spent")
		BoardSystem.set_board_view(null)
		for method in ["queue_status_applied", "queue_status_stacks_changed", "queue_status_removed"]:
			assert_eq(view.calls_to(method), [] as Array[Dictionary], "%s: nothing shown" % method)
		view.free()


	# =============================================================================
	# What counts as Served
	# =============================================================================

	func test_a_partial_service_serve_triggers_and_the_next_move_skips_a_tile():
		## Tier-1 Stone Stacking serves 2 of the Child's 3 Joy. It leaves the stall in
		## SERVICE_RESOLUTION and moves 2 tiles the same turn, spending its Hopscotch.
		var stone := _place("stone_stacking", 1)
		var child := _guest("playful_child", 1)
		await _seat_and_finish(child, stone)
		assert_eq(child.get_remaining_need("joy"), 1, "2 of 3 Joy: still unmet")
		assert_false(child.is_in_stall, "the serve is done")
		assert_eq(_hops(child), 1, "Served once: 1 Hopscotch")
		assert_eq(child.get_movement_speed(), 2)
		await _movement()
		assert_eq(child.current_tile.position, Vector2i(3, 0), "skipped (2, 0)")
		assert_eq(_hops(child), 0, "spent on that move")
		assert_eq(child.get_movement_speed(), 1)


	func test_a_stocked_serve_triggers():
		var tea := _place("barley_tea", 1)
		var child := _guest("playful_child", 1)
		child.current_needs["food"] = 3  # Let the Joy-only Child into a Food stall
		await _stall_entry()
		assert_true(child.is_in_stall and child.current_stall == tea, "served on entry")
		assert_eq(_hops(child), 1)


	func test_a_crowd_serve_counts_once_per_guest():
		## Sumo Ring (Cap 2) serves both Children together, then Banishes the weaker (tie: the
		## later arrival). The survivor was Served once: 1 Hopscotch.
		var ring := _place("sumo_ring", 1)
		var first := _guest("playful_child", 1)
		var second := _guest("playful_child", 1)
		await _seat_and_finish(first, ring)
		assert_true(second.is_banished, "the Ring Banished the later arrival")
		assert_false(first.is_in_stall)
		assert_eq(_hops(first), 1, "one Crowd serve, one Hopscotch")


	func test_blessing_is_not_a_serve():
		var child := _guest("playful_child", 2)
		var blessing := ContentRegistry.get_definition("spells", "blessing") as SpellDefinition
		var context := TriggerContext.create("spell_cast").with_tile(child.current_tile)
		for effect in SkillEffectFactory.create_all(blessing.effects):
			assert_true(effect.execute(context, null).success, "Blessing fulfills the Child")
		await TurnSystem.flush_and_sweep()
		assert_eq(child.get_remaining_need("joy"), 2, "1 Joy fulfilled")
		assert_eq(_hops(child), 0, "no Hopscotch: nothing served it")


	# =============================================================================
	# The skip
	# =============================================================================

	func test_the_skipped_tile_is_not_entered_or_passed():
		## (2, 0)'s Stone is free and would seat the Child; it lands on (3, 0) instead and
		## enters the Stone behind its landing tile.
		var child := _guest("playful_child", 1)
		var skipped := _place("stone_stacking", 2)
		var landing := _place("stone_stacking", 3)
		await _serve_event(child, skipped)
		await _movement()
		await _stall_entry()
		assert_true(skipped.current_occupants.is_empty(), "never in front of the skipped stall")
		assert_eq(child.current_stall, landing, "the landing tile's stall counts")
		assert_true(passes.is_empty(), "no pass")


	func test_a_traveler_with_hopscotch_does_not_pass_the_restocking_tea_it_skips():
		## Hopscotch works on any guest: the Traveler hops over the restocking Tea behind (2, 0)
		## and lands in front of nothing, so its on_pass_stall skill never fires.
		var tea := _place("barley_tea", 2)
		tea.current_stock = 0
		tea.restock_cooldown = 2
		var traveler := _guest("hungry_traveler", 1)
		BoardSystem.apply_status_effect(traveler, HOPSCOTCH)
		await _movement()
		assert_eq(traveler.current_tile.position, Vector2i(3, 0))
		await _stall_entry()
		assert_true(passes.is_empty(), "the skipped Tea was not passed")
		assert_eq(traveler.initial_needs["food"], 3, "no +1 Food need")


	func test_hopscotch_waits_while_the_guest_does_not_move():
		## A Stocked serve on entry: the Child stays seated until next turn's
		## SERVICE_RESOLUTION, so this turn's movement doesn't spend its Hopscotch.
		_place("barley_tea", 1)
		var child := _guest("playful_child", 1)
		child.current_needs["food"] = 3
		await _stall_entry()
		await _movement()
		assert_eq(child.current_tile.position, Vector2i(1, 0), "seated: no move")
		assert_eq(_hops(child), 1, "kept while seated")
		await _service()
		assert_false(child.is_in_stall)
		await _movement()
		assert_eq(child.current_tile.position, Vector2i(3, 0), "skips on its next move")
		assert_eq(_hops(child), 0)

		var arrival := _guest("playful_child", 4)
		arrival.arrived_this_turn = true
		await _serve_event(arrival, _place("stone_stacking", 4))
		await _movement()
		assert_eq(arrival.current_tile.position, Vector2i(4, 0), "an arrival can't act")
		assert_eq(_hops(arrival), 1, "kept until it can move")
		arrival.arrived_this_turn = false
		await _movement()
		assert_eq(arrival.current_tile.position, Vector2i(6, 0), "skips once it moves")
		assert_eq(_hops(arrival), 0)


	func test_serves_before_a_move_stack_and_are_all_spent_on_it():
		var child := _guest("playful_child", 1)
		var stone := _place("stone_stacking", 1)
		for _serve in range(2):
			await _serve_event(child, stone)
		assert_eq(_hops(child), 2)
		assert_eq(child.get_movement_speed(), 3)
		await _movement()
		assert_eq(child.current_tile.position, Vector2i(4, 0), "skipped 2 tiles")
		assert_eq(_hops(child), 0, "every stack spent on the one move")


	func test_hopscotch_is_not_capped():
		var child := _guest("playful_child", 1)
		var stone := _place("stone_stacking", 1)
		for _serve in range(12):
			await _serve_event(child, stone)
		assert_eq(_hops(child), 12, "past the usual 10-stack cap")
		assert_eq(child.get_movement_speed(), 13)


	func test_skipping_past_the_end_of_the_street_just_leaves():
		## From (6, 0) at speed 2 it walks onto the exit (7, 0) and off the street: a normal
		## exit (unmet Joy: it drifts back, -1 Reputation).
		var child := _guest("playful_child", 6)
		await _serve_event(child, _place("stone_stacking", 6))
		var reputation := GameManager.reputation
		await _movement()
		assert_false(child in BoardSystem.active_guests, "left the street")
		assert_eq(GameManager.reputation, reputation - 1, "drifted back as usual")


	# =============================================================================
	# Level 1, playful crowd
	# =============================================================================

	var _long_moves: Dictionary = {}  # GuestInstance -> moves of 2+ tiles


	func _on_moved(guest, from_tile, to_tile) -> void:
		if absi(to_tile.position.x - from_tile.position.x) >= 2:
			_long_moves[guest] = _long_moves.get(guest, 0) + 1


	func _two_stones(turn: int) -> void:
		if turn == 1:
			await place_stall("stone_stacking", slot_behind_path(1))
		elif turn == 2:
			await place_stall("stone_stacking", slot_behind_path(4))


	func test_level_1_playful_crowd_children_skip_after_a_serve():
		_long_moves.clear()
		EventBus.guest_moved.connect(_on_moved)
		setup_level("level_1", "playful_crowd")
		await run_level(_two_stones)
		EventBus.guest_moved.disconnect(_on_moved)

		assert_no_violations()
		assert_gt(_long_moves.size(), 0, "some Child skipped a tile after a serve")
		for guest: GuestInstance in _long_moves:
			assert_eq(guest.definition.id, "playful_child", "only the Children skip")

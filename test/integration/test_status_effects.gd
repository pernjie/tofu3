# test/integration/test_status_effects.gd
extends "res://test/helpers/test_base.gd"


class TestStackLimit:
	## "max_stacks": a positive cap, or "unlimited" (StatusEffectDefinition.NO_STACK_LIMIT).
	extends "res://test/helpers/test_base.gd"

	func _def(max_stacks: Variant) -> StatusEffectDefinition:
		return StatusEffectDefinition.from_dict({"id": "test_stack_limit", "max_stacks": max_stacks})

	func test_a_number_is_a_cap():
		var def := _def(10.0)  # JSON numbers load as floats
		assert_true(def.has_stack_limit())
		assert_eq(def.max_stacks, 10)
		assert_eq(def.clamp_stacks(15), 10)
		assert_eq(def.clamp_stacks(4), 4)
		assert_true(def.can_stack())
		assert_eq(def.get_max_stacks_text(), "10")

	func test_default_is_one():
		var def := StatusEffectDefinition.from_dict({"id": "test_stack_limit"})
		assert_eq(def.max_stacks, 1)
		assert_false(def.can_stack())
		assert_eq(def.clamp_stacks(3), 1)

	func test_unlimited_has_no_cap():
		var def := _def(StatusEffectDefinition.UNLIMITED_STACKS_KEY)
		assert_false(def.has_stack_limit())
		assert_eq(def.max_stacks, StatusEffectDefinition.NO_STACK_LIMIT)
		assert_eq(def.clamp_stacks(1000), 1000)
		assert_true(def.can_stack())
		assert_eq(def.get_max_stacks_text(), "unlimited")

	func test_only_snacking_hopscotch_waiting_and_imp_statuses_are_unlimited():
		## Every other status keeps its numeric cap. An Imp's status holds one stack per Imp
		## on the stall (ImpSystem), so it has none. Waiting holds one stack per turn of an entry
		## wait, which adds up over the stall's Ushers (EntryWait.get_turns): a cap would let
		## the hold run out before the wait.
		var imp_statuses: Array[String] = []
		for imp: ImpDefinition in ContentRegistry.imps.values():
			imp_statuses.append(imp.status)
		for id: String in ContentRegistry.status_effects:
			var def := ContentRegistry.status_effects[id] as StatusEffectDefinition
			var unlimited := id in ["snacking", "hopscotch", "waiting"] or id in imp_statuses
			assert_eq(def.has_stack_limit(), not unlimited, "%s stack limit" % id)
			if def.has_stack_limit():
				assert_gt(def.max_stacks, 0, "%s has a positive cap" % id)


class TestBewitchedStatus:
	extends "res://test/helpers/test_base.gd"

	func test_bewitched_registers_block_service_skill():
		var guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(2, 0))

		BoardSystem.inflict_status(guest, "bewitched", 8)

		var status = guest.get_status("bewitched")
		assert_not_null(status, "Guest should have bewitched status")
		assert_eq(status.stacks, 8)
		# Verify the granted skill exists on the guest
		var has_block_skill = false
		for skill in guest.skill_instances:
			if skill.definition.id == "bewitched_block_fulfillment":
				has_block_skill = true
				break
		assert_true(has_block_skill,
			"Bewitched should grant bewitched_block_fulfillment skill")

	func test_bewitched_stacks_accumulate():
		var guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(2, 0))

		BoardSystem.inflict_status(guest, "bewitched", 2)
		assert_eq(guest.get_status("bewitched").stacks, 2)

		BoardSystem.inflict_status(guest, "bewitched", 3)
		assert_eq(guest.get_status("bewitched").stacks, 5,
			"Bewitched stacks should accumulate")

	func test_bewitched_stacks_capped_at_max():
		var guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(2, 0))

		# Bewitched max_stacks is 10
		BoardSystem.inflict_status(guest, "bewitched", 10)
		BoardSystem.inflict_status(guest, "bewitched", 5)

		assert_true(guest.get_status("bewitched").stacks <= 10,
			"Bewitched stacks should not exceed max_stacks")

	func test_bewitched_removal_revokes_granted_skill():
		var guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(2, 0))

		BoardSystem.inflict_status(guest, "bewitched", 4)
		# Verify skill was granted
		var has_skill_before = false
		for skill in guest.skill_instances:
			if skill.definition.id == "bewitched_block_fulfillment":
				has_skill_before = true
				break
		assert_true(has_skill_before, "Skill should exist before removal")

		BoardSystem.remove_status_effect(guest, "bewitched")

		assert_null(guest.get_status("bewitched"),
			"Bewitched should be removed")
		var has_skill_after = false
		for skill in guest.skill_instances:
			if skill.definition.id == "bewitched_block_fulfillment":
				has_skill_after = true
				break
		assert_false(has_skill_after,
			"Bewitched removal should revoke bewitched_block_fulfillment skill")

	func test_bewitched_does_not_duplicate_skill_on_stack():
		var guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(2, 0))

		BoardSystem.inflict_status(guest, "bewitched", 2)
		var skill_count_first = 0
		for skill in guest.skill_instances:
			if skill.definition.id == "bewitched_block_fulfillment":
				skill_count_first += 1

		BoardSystem.inflict_status(guest, "bewitched", 3)
		var skill_count_second = 0
		for skill in guest.skill_instances:
			if skill.definition.id == "bewitched_block_fulfillment":
				skill_count_second += 1

		assert_eq(skill_count_first, 1,
			"First application should grant exactly one skill")
		assert_eq(skill_count_second, 1,
			"Stacking should not duplicate the granted skill")


class TestLostStatus:
	extends "res://test/helpers/test_base.gd"

	func test_lost_registers_reverse_movement_skill():
		var guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(2, 0))

		BoardSystem.inflict_status(guest, "lost", 5)

		var status = guest.get_status("lost")
		assert_not_null(status, "Guest should have lost status")
		assert_eq(status.stacks, 5)
		var has_reverse_skill = false
		for skill in guest.skill_instances:
			if skill.definition.id == "lost_reverse_movement":
				has_reverse_skill = true
				break
		assert_true(has_reverse_skill,
			"Lost should grant lost_reverse_movement skill")

	func test_lost_removal_revokes_granted_skill():
		var guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(2, 0))

		BoardSystem.inflict_status(guest, "lost", 3)
		BoardSystem.remove_status_effect(guest, "lost")

		assert_null(guest.get_status("lost"),
			"Lost should be removed")
		var has_skill_after = false
		for skill in guest.skill_instances:
			if skill.definition.id == "lost_reverse_movement":
				has_skill_after = true
				break
		assert_false(has_skill_after,
			"Lost removal should revoke lost_reverse_movement skill")

	func test_on_pre_move_reverses_direction_when_lost():
		var guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(2, 0))

		# Apply lost with chance override of 1.0 to make deterministic
		BoardSystem.inflict_status(guest, "lost", 5)
		# Override the granted skill's chance to 1.0
		for skill in guest.skill_instances:
			if skill.definition.id == "lost_reverse_movement":
				skill.parameter_overrides["chance"] = 1.0

		var context = TriggerContext.create("on_pre_move") \
			.with_guest(guest).with_source(guest).with_target(guest) \
			.with_movement_result()
		fire_for("on_pre_move", context, [guest])

		assert_eq(context.movement_result["direction"], -1,
			"Lost skill should reverse movement direction")

	func test_on_pre_move_no_effect_without_lost():
		var guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(2, 0))
		# No lost status applied

		var context = TriggerContext.create("on_pre_move") \
			.with_guest(guest).with_source(guest).with_target(guest) \
			.with_movement_result()
		fire_for("on_pre_move", context, [guest])

		assert_eq(context.movement_result["direction"], 1,
			"Without lost status, direction should remain forward")

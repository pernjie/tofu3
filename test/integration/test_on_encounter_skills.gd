# test/integration/test_on_encounter_skills.gd
extends "res://test/helpers/test_base.gd"


# --- on_encounter triggers (beast skills that fire when encountering regular guests) ---

class TestNineTailedFoxEncounter:
	extends "res://test/helpers/test_base.gd"

	func test_fulfills_joy_on_encounter():
		var fox = create_guest("nine_tailed_fox")
		var target = create_guest("playful_child")  # needs: joy 2
		register_guest(fox, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))  # same tile
		var joy_before = target.current_needs.get("joy", 0)
		assert_gt(joy_before, 0, "Target should have joy need")

		# on_encounter: beast=source, regular guest=target
		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(fox).with_target(target), [fox])

		assert_eq(target.current_needs.get("joy", 0), joy_before - 2,
			"Fox should fulfill 2 joy on encounter")

	func test_no_fulfillment_when_need_already_met():
		var fox = create_guest("nine_tailed_fox")
		var target = create_guest("playful_child")
		register_guest(fox, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		target.current_needs["joy"] = 0  # already fulfilled

		var results = fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(fox).with_target(target), [fox])

		# The need_threshold condition (joy > 0) should fail
		var any_succeeded = false
		for result in results:
			if result.success:
				any_succeeded = true
		assert_false(any_succeeded,
			"Fox encounter_fulfill_need should not fire when joy is already 0")


class TestTanukiEncounter:
	extends "res://test/helpers/test_base.gd"

	func test_fulfills_food_on_encounter():
		var tanuki = create_guest("tanuki")
		var target = create_guest("hungry_traveler")  # needs: food 2
		register_guest(tanuki, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		var food_before = target.current_needs.get("food", 0)
		assert_gt(food_before, 0, "Target should have food need")

		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(tanuki).with_target(target), [tanuki])

		assert_eq(target.current_needs.get("food", 0), food_before - 2,
			"Tanuki should fulfill 2 food on encounter")

	func test_applies_lost_status_on_encounter():
		var tanuki = create_guest("tanuki")
		var target = create_guest("hungry_traveler")
		register_guest(tanuki, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))

		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(tanuki).with_target(target), [tanuki])

		var status = target.get_status("lost")
		assert_not_null(status, "Tanuki should apply lost status on encounter")
		assert_eq(status.stacks, 5, "Lost should have 5 stacks")


class TestBakuEncounter:
	extends "res://test/helpers/test_base.gd"

	func _encounter(baku: GuestInstance, target: GuestInstance) -> Array[SkillEffectResult]:
		return fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(baku).with_target(target), [baku])

	func test_removes_debuff_fulfills_need_and_applies_lost():
		var baku = create_guest("baku")
		var target = create_guest("hungry_traveler")
		register_guest(baku, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		# Apply a debuff to the target
		BoardSystem.inflict_status(target, "bewitched", 3)
		assert_not_null(target.get_status("bewitched"), "Target should have bewitched debuff")
		var total_needs_before = target.get_total_remaining_needs()

		_encounter(baku, target)

		# Debuff should be removed
		assert_null(target.get_status("bewitched"),
			"Baku should remove bewitched debuff")
		# A random need should be fulfilled by 1
		assert_eq(target.get_total_remaining_needs(), total_needs_before - 1,
			"Baku should fulfill 1 random need after consuming debuff")
		var lost = target.get_status("lost")
		assert_not_null(lost, "Baku applies Lost after eating the debuff")
		assert_eq(lost.stacks, 1, "1 Lost")

	func test_does_not_cleanse_its_own_lost():
		# Lost is the only debuff: Baku removes it first, then applies a fresh 1 Lost.
		var baku = create_guest("baku")
		var target = create_guest("hungry_traveler")
		register_guest(baku, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		BoardSystem.inflict_status(target, "lost", 3)

		_encounter(baku, target)

		var lost = target.get_status("lost")
		assert_not_null(lost, "The guest is left with Baku's Lost")
		assert_eq(lost.stacks, 1, "The old 3 Lost was eaten; Baku's 1 Lost remains")

	func test_removes_only_one_debuff_and_keeps_the_rest():
		var baku = create_guest("baku")
		var target = create_guest("hungry_traveler")
		register_guest(baku, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		BoardSystem.inflict_status(target, "bewitched", 2)
		BoardSystem.inflict_status(target, "tingling", 2)

		_encounter(baku, target)

		var remaining := 0
		for status_id in ["bewitched", "tingling"]:
			if target.has_status(status_id):
				remaining += 1
		assert_eq(remaining, 1, "Exactly 1 existing debuff removed")
		assert_eq(target.get_status("lost").stacks, 1, "Plus 1 Lost")

	func test_no_effect_without_debuff():
		var baku = create_guest("baku")
		var target = create_guest("hungry_traveler")
		register_guest(baku, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		# No debuff on target
		var total_needs_before = target.get_total_remaining_needs()

		var results = _encounter(baku, target)

		# has_debuff condition should fail — no effects fire
		assert_eq(results.size(), 0, "No effects run without a debuff")
		assert_eq(target.get_total_remaining_needs(), total_needs_before,
			"Baku should not fulfill needs without debuff on target")
		assert_false(target.has_status("lost"), "No Lost without a debuff to eat")


class TestHanzakiEncounter:
	extends "res://test/helpers/test_base.gd"

	func _encounter(hanzaki: GuestInstance, target: GuestInstance) -> Array[SkillEffectResult]:
		return fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(hanzaki).with_target(target), [hanzaki])

	func _succeeded(results: Array[SkillEffectResult]) -> bool:
		for result in results:
			if result.success:
				return true
		return false

	func test_banishes_weaker_guest():
		var hanzaki = create_guest("hanzaki")  # needs: interact 3
		var target = create_guest("playful_child")  # needs: joy 2
		register_guest(hanzaki, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		# target total needs (2) <= hanzaki total needs (3) → Banish

		var results = _encounter(hanzaki, target)

		assert_true(_succeeded(results), "A Banish counts as an Encounter")
		assert_true(target.is_banished,
			"Hanzaki should banish guest with fewer or equal total needs")
		assert_true(target.is_exiting,
			"Banished guest should be marked as exiting")
		assert_false(target.has_status("wet"), "A successful Banish applies no Wet")

	func test_banishes_at_exactly_equal_needs():
		var hanzaki = create_guest("hanzaki")  # interact 3
		var target = create_guest("hungry_traveler")
		register_guest(hanzaki, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		target.current_needs = {"food": 3}

		_encounter(hanzaki, target)

		assert_true(target.is_banished, "Needs equal to Encounters left: Banished")
		assert_false(target.has_status("wet"))

	func test_stronger_guest_gets_wet_instead():
		var hanzaki = create_guest("hanzaki")  # needs: interact 3
		var target = create_guest("hungry_traveler")  # needs: food 2
		register_guest(hanzaki, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		# Increase target needs so they exceed hanzaki's
		target.current_needs["food"] = 5  # total 5 > hanzaki's 3

		var results = _encounter(hanzaki, target)

		assert_false(target.is_banished,
			"Hanzaki should not banish guest with more total needs")
		assert_false(target.is_exiting)
		var wet = target.get_status("wet")
		assert_not_null(wet, "A failed Banish applies Wet")
		assert_eq(wet.stacks, 1, "1 Wet")
		assert_true(_succeeded(results), "A failed Banish still counts as an Encounter")

	func test_threshold_shrinks_with_spent_encounters():
		var hanzaki = create_guest("hanzaki")
		var target = create_guest("playful_child")  # joy 2
		register_guest(hanzaki, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		hanzaki.fulfill_need("interact", 2)  # 1 Encounter left

		_encounter(hanzaki, target)

		assert_false(target.is_banished, "2 needs > 1 Encounter left")
		assert_true(target.has_status("wet"))

	func test_samurai_ignores_wet_but_encounter_still_counts():
		var hanzaki = create_guest("hanzaki")
		var samurai = create_guest("samurai")  # F4 J2: 6 > 3
		register_guest(hanzaki, Vector2i(2, 0))
		register_guest(samurai, Vector2i(2, 0))

		var results = _encounter(hanzaki, samurai)

		assert_false(samurai.is_banished)
		assert_false(samurai.has_status("wet"), "Samurai ignores all statuses")
		assert_true(_succeeded(results), "Hanzaki still spends the Encounter")

	func test_samurai_below_threshold_blocks_banish_and_wet():
		var hanzaki = create_guest("hanzaki")
		var samurai = create_guest("samurai")
		register_guest(hanzaki, Vector2i(2, 0))
		register_guest(samurai, Vector2i(2, 0))
		samurai.current_needs = {"food": 1, "joy": 0}  # 1 <= 3, but can't be Banished

		var results = _encounter(hanzaki, samurai)

		assert_false(samurai.is_banished, "Samurai blocks Banish")
		assert_false(samurai.is_exiting)
		assert_true(samurai in BoardSystem.active_guests)
		assert_false(samurai.has_status("wet"), "...and ignores the fallback Wet")
		assert_true(_succeeded(results), "Hanzaki still spends the Encounter")

	func test_unbanishable_guest_gets_wet():
		# A guest that blocks Banish but takes statuses (Samurai's Banish
		# immunity without its status immunity) gets the fallback Wet.
		var hanzaki = create_guest("hanzaki")
		var target = create_guest("playful_child")  # joy 2 <= 3
		var immunity_def = ContentRegistry.get_definition("skills", "samurai_banish_immunity")
		target.skill_instances.append(SkillInstance.new(immunity_def, target))
		register_guest(hanzaki, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))

		var results = _encounter(hanzaki, target)

		assert_false(target.is_banished, "Banish blocked")
		assert_eq(target.get_status("wet").stacks, 1, "Blocked Banish falls back to 1 Wet")
		assert_true(_succeeded(results))

	func test_exiting_guest_is_left_alone():
		var hanzaki = create_guest("hanzaki")
		var target = create_guest("hungry_traveler")
		register_guest(hanzaki, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		target.current_needs["food"] = 5
		target.is_exiting = true

		var results = _encounter(hanzaki, target)

		assert_false(_succeeded(results), "Nothing happens to a guest already leaving")
		assert_false(target.has_status("wet"))


class TestBanishEffectFallback:
	## The banish effect's optional conditions / fallback_effects (used by Hanzaki).
	## Without them it behaves as before (Pufferfish).
	extends "res://test/helpers/test_base.gd"

	func _ctx(guest: GuestInstance, source: GuestInstance = null) -> TriggerContext:
		var ctx := TriggerContext.create("on_encounter").with_guest(guest).with_target(guest)
		if source:
			ctx.with_source(source)
		return ctx

	func test_plain_banish_unchanged():
		var guest = create_guest("playful_child")
		register_guest(guest, Vector2i(2, 0))
		var result = BanishEffect.new({"type": "banish"}).execute(_ctx(guest), null)
		assert_true(result.success)
		assert_true(guest.is_banished)

	func test_plain_banish_blocked_fails_without_fallback():
		var samurai = create_guest("samurai")
		register_guest(samurai, Vector2i(2, 0))
		var result = BanishEffect.new({"type": "banish"}).execute(_ctx(samurai), null)
		assert_false(result.success, "No fallback: a blocked Banish fails as before")

	func test_failed_condition_without_fallback_fails():
		var hanzaki = create_guest("hanzaki")
		var guest = create_guest("hungry_traveler")
		register_guest(hanzaki, Vector2i(2, 0))
		register_guest(guest, Vector2i(2, 0))
		guest.current_needs["food"] = 9
		var result = BanishEffect.new({
			"type": "banish",
			"conditions": [{"type": "compare_needs", "target": "target",
				"compare_to": "source", "comparison": "less_or_equal"}],
		}).execute(_ctx(guest, hanzaki), null)
		assert_false(result.success)
		assert_false(guest.is_banished)


class TestKappaEncounter:
	extends "res://test/helpers/test_base.gd"

	func test_steals_money_on_encounter():
		var kappa = create_guest("kappa")
		var target = create_guest("hungry_traveler")
		register_guest(kappa, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		var money_before = target.current_money
		assert_gt(money_before, 0, "Target should have money")

		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(kappa).with_target(target), [kappa])

		assert_eq(target.current_money, money_before - 1,
			"Kappa should steal 1 money from target")
		assert_eq(kappa.current_money, 1,
			"Kappa should receive the stolen money")

	func test_no_steal_when_target_has_no_money():
		var kappa = create_guest("kappa")
		var target = create_guest("hungry_traveler")
		register_guest(kappa, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		target.current_money = 0  # no money

		var results = fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(kappa).with_target(target), [kappa])

		var any_succeeded = false
		for result in results:
			if result.success:
				any_succeeded = true
		assert_false(any_succeeded,
			"Kappa should not interact with guest that has no money")
		assert_eq(kappa.current_money, 0,
			"Kappa should not gain money from failed encounter")


# --- on_interact triggers (fire after encounter succeeds, via beast_interacted event) ---

class TestNineTailedFoxInteract:
	extends "res://test/helpers/test_base.gd"

	func test_applies_bewitched_on_interact():
		var fox = create_guest("nine_tailed_fox")
		var target = create_guest("hungry_traveler")
		register_guest(fox, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))

		fire_for("on_interact", TriggerContext.create("on_interact") \
			.with_guest(target).with_source(fox).with_target(target),
			[fox, target])

		var status = target.get_status("bewitched")
		assert_not_null(status, "Fox should apply bewitched on interact")
		assert_eq(status.stacks, 8, "Bewitched should have 8 stacks")


class TestTanukiEncounterApplyStatus:
	extends "res://test/helpers/test_base.gd"

	func test_lost_stacks_accumulate_on_repeated_encounters():
		var tanuki = create_guest("tanuki")
		var target = create_guest("hungry_traveler")
		register_guest(tanuki, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))

		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(tanuki).with_target(target), [tanuki])

		assert_eq(target.get_status("lost").stacks, 5, "First encounter: 5 stacks")

		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(tanuki).with_target(target), [tanuki])

		assert_eq(target.get_status("lost").stacks, 10,
			"Second encounter should accumulate to max stacks (10)")


class TestAkashitaEncounter:
	extends "res://test/helpers/test_base.gd"

	func test_applies_wet_on_encounter():
		var akashita = create_guest("akashita")
		var target = create_guest("hungry_traveler")
		register_guest(akashita, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))

		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(akashita).with_target(target), [akashita])

		var status = target.get_status("wet")
		assert_not_null(status, "Akashita should apply wet on encounter")
		assert_eq(status.stacks, 1, "Wet should have 1 stack")

	func test_wet_stacks_accumulate():
		var akashita = create_guest("akashita")
		var target = create_guest("hungry_traveler")
		register_guest(akashita, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))

		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(akashita).with_target(target), [akashita])
		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(akashita).with_target(target), [akashita])

		var status = target.get_status("wet")
		assert_eq(status.stacks, 2, "Wet should accumulate to 2 stacks")


class TestQilinEncounter:
	extends "res://test/helpers/test_base.gd"

	func test_gives_money_on_encounter():
		var qilin = create_guest("qilin")
		var target = create_guest("hungry_traveler")
		register_guest(qilin, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		var money_before = target.current_money

		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(qilin).with_target(target), [qilin])

		assert_eq(target.current_money, money_before + 3,
			"Qilin should give 3 money on encounter")

	func test_applies_high_hopes_on_encounter():
		var qilin = create_guest("qilin")
		var target = create_guest("hungry_traveler")
		register_guest(qilin, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))

		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(qilin).with_target(target), [qilin])

		var status = target.get_status("high_hopes")
		assert_not_null(status, "Qilin should apply high_hopes on encounter")
		assert_eq(status.stacks, 1, "High Hopes should have 1 stack")

	func test_high_hopes_stacks_accumulate():
		var qilin = create_guest("qilin")
		var target = create_guest("hungry_traveler")
		register_guest(qilin, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))

		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(qilin).with_target(target), [qilin])
		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(qilin).with_target(target), [qilin])

		var status = target.get_status("high_hopes")
		assert_eq(status.stacks, 2, "High Hopes should stack to 2")



class TestQilinTranceInteraction:
	extends "res://test/helpers/test_base.gd"

	func test_benefit_multiplier_doubles_money():
		var qilin = create_guest("qilin")
		var target = create_guest("hungry_traveler")
		register_guest(qilin, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		var money_before = target.current_money

		var context = TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(qilin).with_target(target)
		context.encounter_result = { "benefit_multiplier": 2.0, "blocked": false }

		fire_for("on_encounter", context, [qilin])

		assert_eq(target.current_money, money_before + 6,
			"Benefit multiplier 2.0 should double money from 3 to 6")

	func test_trance_full_flow():
		# Full integration: apply trance, fire on_pre_encounter, then on_encounter
		var qilin = create_guest("qilin")
		var target = create_guest("hungry_traveler")
		register_guest(qilin, Vector2i(2, 0))
		register_guest(target, Vector2i(2, 0))
		var money_before = target.current_money

		# Apply trance (grants double encounter skill)
		BoardSystem.inflict_status(target, "trance", 1)
		assert_not_null(target.get_status("trance"), "Should have trance")

		# Fire on_pre_encounter on the target (trance_double_encounter fires)
		var pre_context = TriggerContext.create("on_pre_encounter") \
			.with_guest(target).with_source(qilin).with_target(target) \
			.with_encounter_result()
		fire_for("on_pre_encounter", pre_context, [target])

		assert_eq(pre_context.encounter_result.get("benefit_multiplier"), 2.0,
			"Trance should set benefit_multiplier to 2.0")

		# Fire on_encounter with the modified encounter_result
		var context = TriggerContext.create("on_encounter") \
			.with_guest(target).with_source(qilin).with_target(target)
		context.encounter_result = pre_context.encounter_result
		fire_for("on_encounter", context, [qilin])

		assert_eq(target.current_money, money_before + 6,
			"Trance guest should receive 6 money (3 x 2.0)")
		assert_not_null(target.get_status("high_hopes"),
			"High Hopes should still apply (not scaled by benefit_multiplier)")
		assert_eq(target.get_status("high_hopes").stacks, 1,
			"High Hopes stacks should not be scaled")


class TestHighHopesDescentPenalty:
	extends "res://test/helpers/test_base.gd"

	func test_extra_penalty_on_descent():
		var target = create_guest("hungry_traveler")
		register_guest(target, Vector2i(2, 0))
		BoardSystem.inflict_status(target, "high_hopes", 1)
		var rep_before = GameManager.reputation

		fire_for("on_descended", TriggerContext.create("on_descended") \
			.with_guest(target).with_source(target), [target])

		# 1 stack = -1 extra reputation
		assert_eq(GameManager.reputation, rep_before - 1,
			"1 stack of high_hopes should cost 1 extra reputation on descent")

	func test_stacks_multiply_penalty():
		var target = create_guest("hungry_traveler")
		register_guest(target, Vector2i(2, 0))
		BoardSystem.inflict_status(target, "high_hopes", 3)
		var rep_before = GameManager.reputation

		fire_for("on_descended", TriggerContext.create("on_descended") \
			.with_guest(target).with_source(target), [target])

		# 3 stacks = -3 extra reputation
		assert_eq(GameManager.reputation, rep_before - 3,
			"3 stacks of high_hopes should cost 3 extra reputation on descent")

	func test_no_penalty_without_status():
		var target = create_guest("hungry_traveler")
		register_guest(target, Vector2i(2, 0))
		var rep_before = GameManager.reputation

		fire_for("on_descended", TriggerContext.create("on_descended") \
			.with_guest(target).with_source(target), [target])

		assert_eq(GameManager.reputation, rep_before,
			"No high_hopes should mean no extra penalty")


class TestBeastEncounterSpending:
	## Through TurnSystem._resolve_beast_interactions: an Encounter is spent
	## (the beast's interact need drops by 1) only when an on_encounter effect
	## succeeds. Hanzaki's failed Banish now always succeeds via its Wet fallback.
	extends "res://test/helpers/test_base.gd"

	func before_each():
		super.before_each()
		TurnSystem.set_board_system(BoardSystem)
		TurnSystem.set_trigger_system(TriggerSystem)
		TurnSystem.set_board_view(null)

	func after_each():
		TurnSystem.set_board_system(null)
		TurnSystem.set_trigger_system(null)
		super.after_each()

	func _meet(beast_id: String, guest_id: String) -> Dictionary:
		var beast = create_guest(beast_id)
		var guest = create_guest(guest_id)
		register_guest(beast, Vector2i(2, 0))
		register_guest(guest, Vector2i(2, 0))
		return {"beast": beast, "guest": guest}

	func test_hanzaki_banish_spends_one_encounter_no_wet():
		var pair = _meet("hanzaki", "playful_child")
		var events = TurnSystem._resolve_beast_interactions(pair.beast)
		assert_eq(events.size(), 1)
		assert_eq(pair.beast.get_remaining_need("interact"), 2, "1 Encounter spent")
		assert_true(pair.guest.is_banished)
		assert_false(pair.guest.has_status("wet"))

	func test_hanzaki_failed_banish_spends_one_encounter_and_wets():
		var pair = _meet("hanzaki", "hungry_traveler")
		pair.guest.current_needs["food"] = 5
		var events = TurnSystem._resolve_beast_interactions(pair.beast)
		assert_eq(events.size(), 1, "The failed Banish is still an Encounter")
		assert_eq(pair.beast.get_remaining_need("interact"), 2, "1 Encounter spent")
		assert_false(pair.guest.is_banished)
		assert_eq(pair.guest.get_status("wet").stacks, 1, "1 Wet")
		assert_true(pair.guest.interacted_this_turn)

	func test_hanzaki_vs_samurai_spends_one_encounter():
		var pair = _meet("hanzaki", "samurai")
		var events = TurnSystem._resolve_beast_interactions(pair.beast)
		assert_eq(events.size(), 1)
		assert_eq(pair.beast.get_remaining_need("interact"), 2,
			"Hanzaki spends 1 Encounter on the Samurai")
		assert_false(pair.guest.is_banished)
		assert_false(pair.guest.has_status("wet"), "Samurai ignores the Wet")

	func test_hanzaki_vs_weakened_samurai_spends_one_encounter():
		var pair = _meet("hanzaki", "samurai")
		pair.guest.current_needs = {"food": 1, "joy": 0}
		TurnSystem._resolve_beast_interactions(pair.beast)
		assert_eq(pair.beast.get_remaining_need("interact"), 2)
		assert_false(pair.guest.is_banished, "Samurai can't be Banished")
		assert_false(pair.guest.has_status("wet"))

	func test_baku_spends_one_encounter_and_leaves_lost():
		var pair = _meet("baku", "hungry_traveler")
		BoardSystem.inflict_status(pair.guest, "bewitched", 2)
		var needs_before: int = pair.guest.get_total_remaining_needs()
		var events = TurnSystem._resolve_beast_interactions(pair.beast)
		assert_eq(events.size(), 1)
		assert_eq(pair.beast.get_remaining_need("interact"), 2, "1 Encounter spent")
		assert_false(pair.guest.has_status("bewitched"))
		assert_eq(pair.guest.get_total_remaining_needs(), needs_before - 1)
		assert_eq(pair.guest.get_status("lost").stacks, 1)

	func test_baku_skips_guest_without_debuff():
		var pair = _meet("baku", "hungry_traveler")
		var events = TurnSystem._resolve_beast_interactions(pair.beast)
		assert_eq(events.size(), 0, "No debuff: no Encounter")
		assert_eq(pair.beast.get_remaining_need("interact"), 3)
		assert_false(pair.guest.has_status("lost"))

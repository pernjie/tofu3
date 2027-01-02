# test/integration/test_enhancements.gd
extends "res://test/helpers/enhancement_test_base.gd"

## Stall enhancements (the 2027-01-02 set: pass 1 the five Commons, pass 2 the three Rares,
## pass 3 the two Epics, then the Rares Fragrant and Family). Pure upside (Premium and Lively
## are the Rare trade-offs), neutral, one per application, stacked by Merges. See
## docs/content-catalog.md "Enhancements". The Rares' serving behaviour is in
## test_rare_enhancements.gd and test_fragrant_family.gd, the Epics' play rules in
## test_epic_enhancements.gd.


class TestShippedSet:
	extends "res://test/helpers/enhancement_test_base.gd"

	const RARITIES: Dictionary = {
		"bargain": "common", "cozy": "common", "express": "common", "grand": "common", "wholesale": "common",
		"family": "rare", "fragrant": "rare", "fusion": "rare", "lively": "rare", "premium": "rare",
		"flagship": "epic", "pop_up": "epic",
	}

	func test_the_set_ships_neutral_and_shopable():
		var ids: Array = []
		for def in ContentRegistry.get_all_of_type("enhancements"):
			ids.append(def.id)
		ids.sort()
		var expected: Array = RARITIES.keys()
		expected.sort()
		assert_eq(ids, expected, "the whole set: five Commons, five Rares, two Epics")
		for id: String in RARITIES:
			var def := ContentRegistry.get_definition("enhancements", id) as EnhancementDefinition
			assert_eq(def.rarity, RARITIES[id], "%s is %s" % [id, RARITIES[id]])
			assert_eq(def.hero_id, "", "%s is neutral" % id)
			assert_true(def.shopable, "%s is in the shop" % id)
			assert_eq(def.get_price(), BaseDefinition.RARITY_PRICES[RARITIES[id]])

	func test_card_text():
		var expected := {
			"bargain": "-1 Fee.",
			"express": "Serves 1 turn faster.",
			"grand": "+1 seat.",
			"wholesale": "+1 Stock.",
			"cozy": "Serve: Apply 1 Warm.",
			"premium": "+2 Fulfillment. +1 Fee.",
			"lively": "-1 Fulfillment. Serve: Fulfill 1 of the same need for another guest within 1 tile.",
			"fusion": "Serve: Fulfill 1 of the guest's other needs at random.",
			"fragrant": "Guests 1 tile away can enter this stall too.",
			"family": "Serve: If the guest isn't alone here, fulfill 1 more.",
			"pop_up": "You can place this without using your play.",
			"flagship": "Placed 1 Tier higher.",
		}
		var names := {"pop_up": "Pop-up"}
		for id: String in expected:
			var def := ContentRegistry.get_definition("enhancements", id) as EnhancementDefinition
			assert_eq(def.get_description(), expected[id])
			assert_eq(def.get_display_name(), names.get(id, id.capitalize()), "%s has its locale name" % id)

	func test_warm_status_text():
		var warm := ContentRegistry.get_definition("status_effects", "warm") as StatusEffectDefinition
		assert_not_null(warm)
		assert_eq(warm.get_display_name(), "Warm")
		assert_eq(warm.get_description(),
				"Whenever this has a need fulfilled, add 1 to the amount. Spends 1 stack each time.")
		assert_eq(warm.effect_type, "buff")


class TestEligibility:
	extends "res://test/helpers/enhancement_test_base.gd"

	func _fits(enhancement_id: String, stall_id: String) -> bool:
		return ContentRegistry.get_definition("enhancements", enhancement_id).can_apply_to(
				ContentRegistry.get_definition("stalls", stall_id))

	func test_bargain_needs_a_fee_at_every_tier_on_any_stall_type():
		for id in ["spicy_skewers", "candied_fruit", "portraits", "footbath", "sumo_ring"]:
			assert_true(_fits("bargain", id), "%s has a Fee at every tier" % id)
		for id in ["barley_tea", "stone_stacking", "paper_offerings", "pickles", "moon_terrace"]:
			assert_false(_fits("bargain", id), "%s is Free: -1 Fee would do nothing" % id)

	func test_express_fits_service_stalls_and_crowds_only():
		for id in ["stone_stacking", "teahouse", "sumo_ring"]:
			assert_true(_fits("express", id), id)
		for id in ["barley_tea", "paper_offerings"]:
			assert_false(_fits("express", id), "%s is Stocked" % id)

	func test_grand_fits_service_stalls_but_not_crowds():
		for id in ["stone_stacking", "teahouse", "hotpot"]:
			assert_true(_fits("grand", id), id)
		assert_false(_fits("grand", "sumo_ring"), "a bigger Crowd fills more slowly: not a Grand target")
		assert_false(_fits("grand", "barley_tea"), "Stocked")

	func test_wholesale_fits_stocked_stalls_only():
		for id in ["barley_tea", "paper_offerings", "oden", "unagi"]:
			assert_true(_fits("wholesale", id), id)
		for id in ["stone_stacking", "sumo_ring"]:
			assert_false(_fits("wholesale", id), "%s has no Stock" % id)

	func test_cozy_fits_every_stall_type():
		for id in ["barley_tea", "stone_stacking", "sumo_ring", "paper_offerings", "shadow_puppets"]:
			assert_true(_fits("cozy", id), id)

	func test_premium_and_fusion_fit_every_stall_type():
		for id in ["barley_tea", "stone_stacking", "sumo_ring", "paper_offerings", "shadow_puppets", "sushi"]:
			assert_true(_fits("premium", id), id)
			assert_true(_fits("fusion", id), id)

	func test_lively_needs_2_fulfillment_at_every_tier_on_any_stall_type():
		## -1 Fulfillment never takes one copy's stall to 0 (min_stats fulfillment 2).
		for id in ["oden", "smelly_tofu", "paper_offerings", "stone_stacking", "ghost_stories", "hotpot", "sumo_ring"]:
			assert_true(_fits("lively", id), "%s has 2+ Fulfillment at every tier" % id)
		for id in ["barley_tea", "spirit_medium"]:
			assert_false(_fits("lively", id), "%s has Fulfillment 1 at T1" % id)
		for id in ["sushi", "teahouse", "festival_drum", "shadow_puppets", "roasted_chestnuts", "parade_deck"]:
			assert_false(_fits("lively", id), "%s has less than 2 Fulfillment" % id)

	func test_fragrant_fits_food_stalls_only_of_any_stall_type():
		for id in ["barley_tea", "oden", "sushi", "hotpot", "mooncakes", "pufferfish"]:
			assert_true(_fits("fragrant", id), "%s serves Food" % id)
		for id in ["stone_stacking", "teahouse", "sumo_ring"]:
			assert_false(_fits("fragrant", id), "%s serves Joy" % id)
		assert_false(_fits("fragrant", "paper_offerings"), "an Any stall is not a Food stall")
		assert_false(_fits("fragrant", "silk_market"), "printed Joy: its Midnight shift to Food doesn't count")

	func test_family_fits_joy_stalls_only():
		for id in ["stone_stacking", "teahouse", "footbath", "silk_market", "sumo_ring", "portraits"]:
			assert_true(_fits("family", id), "%s serves Joy" % id)
		for id in ["barley_tea", "hotpot", "sushi", "paper_offerings"]:
			assert_false(_fits("family", id), "%s doesn't serve Joy" % id)

	func test_need_types_and_operation_models_both_apply():
		## A mod's "Joy Service Stalls only" enhancement: both lists must allow the stall.
		var def := EnhancementDefinition.from_dict({"id": "test_joy_service", "description": "x",
				"applicable_to": {"operation_models": ["service"], "need_types": ["joy"]}})
		assert_true(def.can_apply_to(ContentRegistry.get_definition("stalls", "stone_stacking")))
		assert_false(def.can_apply_to(ContentRegistry.get_definition("stalls", "sumo_ring")), "a Crowd")
		assert_false(def.can_apply_to(ContentRegistry.get_definition("stalls", "hotpot")), "Food")

	func test_reject_enhancement_on_non_stall():
		var card = CardInstance.new(ContentRegistry.get_definition("spells", "delivery"))
		assert_false(card.apply_enhancement(enhancement("cozy")))
		assert_eq(card.enhancements.size(), 0)


class TestCardLimit:
	extends "res://test/helpers/enhancement_test_base.gd"

	func test_one_enhancement_per_card():
		var card := enhanced_card("spicy_skewers", "bargain")
		assert_eq(card.get_enhancement_limit(), CardInstance.DEFAULT_ENHANCEMENT_LIMIT)
		assert_eq(card.enhancements.size(), 1)
		assert_false(card.apply_enhancement(enhancement("cozy")), "a second enhancement is over the limit")
		assert_eq(card.enhancements.size(), 1)

	func test_the_limit_stat_is_the_hook_that_raises_it():
		var card := enhanced_card("spicy_skewers", "bargain")
		card.modifier_stack.add_modifier(StatModifier.new("enhancement_limit", StatModifier.Operation.ADD, 1, null))
		assert_eq(card.get_enhancement_limit(), 2)
		assert_true(card.apply_enhancement(enhancement("cozy")), "a raised limit takes a second")
		assert_false(card.apply_enhancement(enhancement("wholesale")), "and stops at the new limit")

	func test_serialization_round_trip():
		var card := enhanced_card("spicy_skewers", "wholesale")
		var ids := card.get_enhancement_ids()
		assert_eq(ids, ["wholesale"] as Array[String])
		var copy := CardInstance.new(stall_def("spicy_skewers"))
		copy.load_enhancements_from_ids(ids)
		assert_eq(copy.enhancements, [enhancement("wholesale")])

	func test_enhanced_stat_preview():
		var card := enhanced_card("spicy_skewers", "bargain")
		var tier: StallTierData = stall_def("spicy_skewers").tiers[0]
		assert_eq(card.get_enhanced_stat_preview("cost_to_guest", tier.cost_to_guest), tier.cost_to_guest - 1)
		assert_eq(card.get_enhanced_stat_preview("fulfillment", tier.fulfillment), tier.fulfillment)
		var premium := enhanced_card("spicy_skewers", "premium")
		assert_eq(premium.get_enhanced_stat_preview("fulfillment", tier.fulfillment), tier.fulfillment + 2)
		assert_eq(premium.get_enhanced_stat_preview("cost_to_guest", tier.cost_to_guest), tier.cost_to_guest + 1)
		var lively := enhanced_card("spicy_skewers", "lively")
		assert_eq(lively.get_enhanced_stat_preview("fulfillment", tier.fulfillment), tier.fulfillment - 1)


class TestPlacementAndMerge:
	extends "res://test/helpers/enhancement_test_base.gd"

	const POS := Vector2i(2, 1)

	func test_placed_stall_takes_the_card_enhancements():
		var stall := BoardSystem.place_stall(stall_def("smelly_tofu"), POS, enhanced_card("smelly_tofu", "bargain"))
		assert_eq(stall.enhancements, [enhancement("bargain")])
		assert_eq(stall.get_cost_to_guest(), 1, "Fee 2 - 1")
		assert_eq(stall.get_fulfillment(), 3, "pure upside: Fulfillment unchanged")

	func test_stall_without_card_has_no_enhancements():
		var stall := BoardSystem.place_stall(stall_def("barley_tea"), POS)
		assert_eq(stall.enhancements.size(), 0)

	func test_merge_stacks_both_cards_enhancements():
		var def := stall_def("spicy_skewers")
		BoardSystem.deploy_stall(def, POS, enhanced_card("spicy_skewers", "cozy"))
		var merged := BoardSystem.deploy_stall(def, POS, enhanced_card("spicy_skewers", "bargain"))
		assert_eq(merged.current_tier, 2)
		assert_eq(merged.enhancements, [enhancement("cozy"), enhancement("bargain")], "both sets kept")
		assert_eq(merged.get_cost_to_guest(), 0, "Bargain applies")
		assert_eq(_cozy_skills(merged), 1, "Cozy's skill is kept through the upgrade")

	func test_duplicate_enhancements_stack_and_the_fee_stops_at_free():
		var def := stall_def("smelly_tofu")  # Fee 2 at every tier
		BoardSystem.deploy_stall(def, POS, enhanced_card("smelly_tofu", "bargain"))
		BoardSystem.deploy_stall(def, POS, enhanced_card("smelly_tofu", "bargain"))
		var merged := BoardSystem.deploy_stall(def, POS, enhanced_card("smelly_tofu", "bargain"))
		assert_eq(merged.enhancements.size(), 3, "a T3 holds one set per card merged in")
		assert_eq(merged.get_cost_to_guest(), 0, "Fee 2 - 3 is Free, never below 0")

	func test_merged_cozy_skill_registers_and_copies_each_fire():
		var def := stall_def("barley_tea")
		var stall := BoardSystem.deploy_stall(def, POS, enhanced_card("barley_tea", "cozy"))
		BoardSystem.deploy_stall(def, POS, enhanced_card("barley_tea", "cozy"))
		assert_eq(_cozy_skills(stall), 2)
		var guest := create_guest("matchmaker")
		register_guest(guest, Vector2i(2, 0))
		fire_for("on_serve", TriggerContext.create("on_serve").with_guest(guest).with_stall(stall) \
				.with_source(stall).with_target(guest), [guest, stall])
		assert_eq(status_stacks(guest, "warm"), 2, "each Cozy copy applies 1 Warm")

	func test_merge_keeps_the_original_and_a_plain_card_adds_nothing():
		var def := stall_def("spicy_skewers")
		BoardSystem.deploy_stall(def, POS, enhanced_card("spicy_skewers", "bargain"))
		var merged := BoardSystem.deploy_stall(def, POS, enhanced_card("spicy_skewers", ""))
		assert_eq(merged.enhancements, [enhancement("bargain")])
		BoardSystem.deploy_stall(stall_def("barley_tea"), Vector2i(4, 1))
		var no_card := BoardSystem.deploy_stall(stall_def("barley_tea"), Vector2i(4, 1))
		assert_eq(no_card.enhancements.size(), 0, "a Merge without a card adds none")

	func test_merge_at_the_top_tier_adds_nothing():
		var def := stall_def("barley_tea")
		for i in 3:
			BoardSystem.deploy_stall(def, POS)
		assert_null(BoardSystem.deploy_stall(def, POS, enhanced_card("barley_tea", "wholesale")))
		assert_eq(BoardSystem.get_stall_at(POS).enhancements.size(), 0, "a refused Merge changes nothing")
		assert_eq(BoardSystem.get_stall_at(POS).current_stock, 2)

	func _cozy_skills(stall: StallInstance) -> int:
		return stall.skill_instances.filter(
				func(s: SkillInstance) -> bool: return s.definition.id == "cozy_apply_warm").size()


class TestWholesaleStock:
	## Wholesale's +1 Stock is part of the max Stock on every path: the starting Stock, the
	## Merge refill (the merged card's Wholesale too), Restocks and other upgrades.
	extends "res://test/helpers/enhancement_test_base.gd"

	const POS := Vector2i(2, 1)

	var _stock_at_upgrade: Array = []

	func _on_upgraded(stall: StallInstance, _tier: int) -> void:
		_stock_at_upgrade.append(stall.current_stock)

	func test_placed_with_the_enhanced_stock():
		var stall := BoardSystem.place_stall(stall_def("barley_tea"), POS, enhanced_card("barley_tea", "wholesale"))
		assert_eq(stall.get_restock_amount(), 3, "Stock 2 + 1")
		assert_eq(stall.current_stock, 3, "starts full at the enhanced max Stock")

	func test_restocks_to_the_enhanced_stock():
		var stall := BoardSystem.place_stall(stall_def("barley_tea"), POS, enhanced_card("barley_tea", "wholesale"))
		stall.use_stock(3)
		assert_true(BoardSystem.restock_stall(stall))
		assert_eq(stall.current_stock, 3)

	func test_a_wholesale_card_merged_in_refills_to_the_new_max():
		EventBus.stall_upgraded.connect(_on_upgraded)
		var def := stall_def("pickles")  # Stock 2/3/4
		var stall := BoardSystem.deploy_stall(def, POS)
		stall.use_stock(1)
		BoardSystem.deploy_stall(def, POS, enhanced_card("pickles", "wholesale"))
		EventBus.stall_upgraded.disconnect(_on_upgraded)
		assert_eq(stall.current_stock, 4, "T2 Stock 3 + the merged card's 1")
		assert_eq(_stock_at_upgrade, [4], "stall_upgraded already sees the merged enhancement")

	func test_a_plain_merge_onto_wholesale_keeps_the_bonus():
		var def := stall_def("pickles")
		BoardSystem.deploy_stall(def, POS, enhanced_card("pickles", "wholesale"))
		var stall := BoardSystem.deploy_stall(def, POS, enhanced_card("pickles", ""))
		assert_eq(stall.current_stock, 4)
		BoardSystem.upgrade_and_notify(stall)  # Roof Raising's path
		assert_eq(stall.current_stock, 5, "T3 Stock 4 + 1")

	func test_two_wholesales_stack():
		var def := stall_def("red_bean")  # Stock 2/3/4
		BoardSystem.deploy_stall(def, POS, enhanced_card("red_bean", "wholesale"))
		var stall := BoardSystem.deploy_stall(def, POS, enhanced_card("red_bean", "wholesale"))
		assert_eq(stall.current_stock, 5, "T2 Stock 3 + 2")


class TestExpress:
	extends "res://test/helpers/enhancement_test_base.gd"

	func _express(stall_id: String, copies: int = 1) -> StallInstance:
		var list: Array = []
		for i in copies:
			list.append(enhancement("express"))
		return StallInstance.new(stall_def(stall_id), list)

	func test_serves_one_turn_faster():
		var stall := _express("stone_stacking")  # Duration 3/2/1
		assert_eq(stall.get_service_duration(), 2)
		stall.upgrade()
		assert_eq(stall.get_service_duration(), 1)

	func test_never_below_one_turn():
		var stall := _express("stone_stacking", 2)
		assert_eq(stall.get_service_duration(), 1, "Duration 3 - 2")
		stall.upgrade()
		stall.upgrade()
		assert_eq(stall.get_service_duration(), 1, "Duration 1 stays 1")

	func test_the_floor_holds_before_a_guest_multiplier():
		var stall := _express("stone_stacking", 3)
		var guest := create_guest("matchmaker")
		guest.modifier_stack.add_modifier(
				StatModifier.new("service_duration_multiplier", StatModifier.Operation.MULTIPLY, 2.0, null))
		guest.is_in_stall = true
		guest.current_stall = stall
		assert_true(BoardSystem.reset_guest_service(guest))
		assert_eq(guest.service_turns_remaining, 2, "a twice-as-slow guest takes 1 x 2, never 0")

	func test_a_crowd_serves_one_turn_faster():
		assert_eq(_express("sumo_ring").get_service_duration(), 3, "Crowd Duration 4 - 1")

	func test_a_stocked_stall_keeps_its_printed_zero():
		var stall := StallInstance.new(stall_def("barley_tea"))
		stall.modifier_stack.add_modifier(StatModifier.new("service_duration", StatModifier.Operation.ADD, -1, null))
		assert_eq(stall.get_service_duration(), 0, "the floor only stops modifiers lowering a real duration")


class TestGrand:
	extends "res://test/helpers/enhancement_test_base.gd"

	func test_one_more_seat():
		var stall := StallInstance.new(stall_def("teahouse"), [enhancement("grand")])  # Cap 2/3/4
		assert_eq(stall.get_capacity(), 3)
		for i in 3:
			var guest := create_guest("matchmaker")
			assert_true(stall.has_seat_for(guest), "seat %d" % (i + 1))
			stall.add_occupant(guest)
		assert_false(stall.has_seat_for(create_guest("matchmaker")), "full at 3")


class TestStatClamping:
	extends "res://test/helpers/enhancement_test_base.gd"

	func test_all_stats_clamp_to_zero():
		var stall := StallInstance.new(stall_def("barley_tea"))
		var stats: Array[String] = [
			"fulfillment", "cost_to_guest", "capacity", "service_duration", "restock_amount", "restock_duration",
		]
		for stat_name in stats:
			stall.modifier_stack.add_modifier(StatModifier.new(stat_name, StatModifier.Operation.ADD, -999, stall))
		assert_eq(stall.get_fulfillment(), 0)
		assert_eq(stall.get_cost_to_guest(), 0)
		assert_eq(stall.get_capacity(), 0)
		assert_eq(stall.get_service_duration(), 0)
		assert_eq(stall.get_restock_amount(), 0)
		assert_eq(stall.get_restock_duration(), 0)


class TestWarm:
	## Warm (Cozy): a buff charge. The next fulfillment of any need gets +1, then 1 stack is
	## spent; like Numb / Spooked, nothing is spent when there is nothing to add to.
	extends "res://test/helpers/enhancement_test_base.gd"

	var guest: GuestInstance

	func before_each():
		super.before_each()
		guest = create_guest("matchmaker")  # Food 2, Joy 2, no skills
		register_guest(guest, Vector2i(2, 0))

	func _stacks() -> int:
		return status_stacks(guest, "warm")

	func test_adds_one_to_the_next_fulfillment_then_is_spent():
		BoardSystem.inflict_status(guest, "warm", 1)
		assert_eq(BoardSystem.fulfill_guest_need(guest, "joy", 1), 2, "1 + 1")
		assert_false(guest.has_status("warm"), "its only stack is spent")
		assert_eq(BoardSystem.fulfill_guest_need(guest, "food", 1), 1, "the next one is plain")

	func test_any_need():
		BoardSystem.inflict_status(guest, "warm", 2)
		assert_eq(BoardSystem.fulfill_guest_need(guest, "food", 1), 2)
		assert_eq(BoardSystem.fulfill_guest_need(guest, "joy", 1), 2)
		assert_eq(_stacks(), 0)

	func test_each_stack_is_one_fulfillment():
		BoardSystem.inflict_status(guest, "warm", 3)
		BoardSystem.fulfill_guest_need(guest, "food", 1)
		assert_eq(_stacks(), 2, "one fulfillment spends one stack, never more")

	func test_not_spent_on_a_zero_fulfillment_or_a_met_need():
		BoardSystem.inflict_status(guest, "warm", 1)
		assert_eq(BoardSystem.fulfill_guest_need(guest, "food", 0), 0, "nothing to add to")
		guest.fulfill_need("joy", base_need("matchmaker", "joy"))
		assert_eq(BoardSystem.fulfill_guest_need(guest, "joy", 1), 0, "Joy already met")
		assert_eq(_stacks(), 1, "kept for a real fulfillment")

	func test_added_after_refreshed_doubles():
		BoardSystem.inflict_status(guest, "refreshed", 1)
		BoardSystem.inflict_status(guest, "warm", 1)
		guest.current_needs["food"] = 9
		assert_eq(BoardSystem.fulfill_guest_need(guest, "food", 2), 5, "2 x 2 + 1")

	func test_cancels_numb_and_both_are_spent():
		BoardSystem.inflict_status(guest, "numb", 1)
		BoardSystem.inflict_status(guest, "warm", 1)
		assert_eq(BoardSystem.fulfill_guest_need(guest, "food", 1), 1, "1 - 1 + 1")
		assert_false(guest.has_status("numb"))
		assert_false(guest.has_status("warm"))


class TestCozyOnTheStreet:
	## A full Night: the Warm a Cozy stall applies with its serve lands on the guest's next
	## fulfillment, at the next stall.
	extends "res://test/helpers/turn_test_base.gd"

	var fulfilled: Array = []

	func before_each():
		super.before_each()
		fulfilled = []
		EventBus.guest_need_fulfilled.connect(_on_fulfilled)

	func after_each():
		EventBus.guest_need_fulfilled.disconnect(_on_fulfilled)
		super.after_each()

	func _on_fulfilled(_guest, need_type, amount, source) -> void:
		fulfilled.append([source.definition.id if source else "", need_type, amount])

	func test_warm_from_a_cozy_tea_adds_to_the_next_stall():
		setup_custom_queue(["matchmaker"])  # Food 2, Joy 2
		var tea_card := CardInstance.new(ContentRegistry.get_definition("stalls", "barley_tea"))
		assert_true(tea_card.apply_enhancement(ContentRegistry.get_definition("enhancements", "cozy")))
		BoardSystem.deploy_stall(tea_card.definition, slot_behind_path(1), tea_card)
		await AnimationCoordinator.play_batch()
		await place_stall("moon_terrace", slot_behind_path(3))  # Free Joy, Fulfillment 1
		await run_level()

		assert_eq(fulfilled.slice(0, 2), [["barley_tea", "food", 1], ["moon_terrace", "joy", 2]],
				"Tea serves 1 Food, then Moon Terrace's 1 Joy gets the Warm's +1")
		assert_no_violations()

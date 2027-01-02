# test/integration/test_epic_enhancements.gd
extends "res://test/helpers/enhancement_test_base.gd"

## The 2027-01-02 set's Epics (pass 3), both card rules (EnhancementDefinition.card_modifiers,
## read through CardInstance.get_card_stat), so they act when the card is played and do
## nothing on the stall afterwards:
##   Pop-up    "You can place this without using your play." place_play_cost 0: a placement
##             on an empty slot uses none of the turn's plays, a Merge uses one as usual
##             (GameSession.get_play_cost, the one rule every play path reads).
##   Flagship  "Placed 1 Tier higher." place_tier +1: the stall is built straight at Tier 2
##             (skills, stats, Stock, stall_placed only), capped at the top Tier; a Merge
##             always goes up 1 Tier, whichever card it is.
## Their text, set and shop odds are in test_enhancements.gd / test_shop_enhancements.gd.

const BotPolicy = preload("res://tools/sim/bot_policy.gd")
const EnhancementTestBase = preload("res://test/helpers/enhancement_test_base.gd")


class TestFit:
	extends "res://test/helpers/enhancement_test_base.gd"

	func test_pop_up_fits_every_stall():
		for def: StallDefinition in ContentRegistry.get_all_of_type("stalls"):
			assert_true(enhancement("pop_up").can_apply_to(def), def.id)

	func test_flagship_fits_every_stall_with_a_tier_above_the_first():
		for def: StallDefinition in ContentRegistry.get_all_of_type("stalls"):
			assert_true(enhancement("flagship").can_apply_to(def), "%s has %d Tiers" % [def.id, def.tiers.size()])
		var one_tier := stall_def("barley_tea").duplicate() as StallDefinition
		one_tier.tiers = stall_def("barley_tea").tiers.slice(0, 1)
		assert_false(enhancement("flagship").can_apply_to(one_tier), "a 1-Tier stall: Placed 1 Tier higher would do nothing")
		assert_true(enhancement("pop_up").can_apply_to(one_tier), "Pop-up needs no Tier")

	func test_both_are_card_rules_not_stall_stats():
		for id: String in ["pop_up", "flagship"]:
			assert_true(enhancement(id).stat_modifiers.is_empty(), "%s changes no stall stat" % id)
			assert_true(enhancement(id).added_skills.is_empty(), "%s grants no skill" % id)
			assert_eq(enhancement(id).card_modifiers.size(), 1, "%s is one card rule" % id)


class TestPlayCost:
	extends "res://test/helpers/enhancement_test_base.gd"

	func test_a_plain_card_uses_one_play_for_every_kind():
		for card_id: String in ["barley_tea", "gourd", "delivery", "barker"]:
			var card := CardInstance.new(ContentRegistry.get_card_definition(card_id))
			for kind: String in card.get_play_kinds():
				assert_eq(card.get_play_cost(kind), 1, "%s %s" % [card_id, kind])
			assert_eq(card.get_cheapest_play_cost(), 1, card_id)

	func test_pop_up_places_for_no_play_and_merges_for_one():
		var card := enhanced_card("barley_tea", "pop_up")
		assert_eq(card.get_play_cost(CardInstance.PLAY_PLACE), 0)
		assert_eq(card.get_play_cost(CardInstance.PLAY_MERGE), 1)
		assert_eq(card.get_cheapest_play_cost(), 0)

	func test_a_card_stat_modifier_is_the_same_hook():
		## A future relic adds a StatModifier to the card's stack; it stacks with the card's
		## enhancements in the usual order (the SET wins over an ADD) and never goes below 0.
		var card := enhanced_card("barley_tea", "")
		card.modifier_stack.add_modifier(StatModifier.new("merge_play_cost", StatModifier.Operation.ADD, -3))
		assert_eq(card.get_play_cost(CardInstance.PLAY_MERGE), 0, "floored at 0")
		card = enhanced_card("barley_tea", "pop_up")
		card.modifier_stack.add_modifier(StatModifier.new("place_play_cost", StatModifier.Operation.ADD, 2))
		assert_eq(card.get_play_cost(CardInstance.PLAY_PLACE), 0, "Pop-up's set to 0 comes after an add")


class TestPopUpPlays:
	## Through a real GameSession: the per-turn play limit, legal actions and every play path.
	extends "res://test/helpers/session_test_base.gd"

	func pop_up(stall_id: String = "barley_tea") -> CardInstance:
		return EnhancementTestBase.enhance(give_card(stall_id), ["pop_up"])

	func slots() -> Array[Vector2i]:
		return BoardSystem.board.get_valid_stall_positions()

	func test_placing_a_pop_up_uses_no_play_and_the_play_is_still_there():
		await start_session()
		var card := pop_up()
		assert_eq(session.get_play_cost(card, free_slot()), 0)
		assert_true(await session.play_card(card, free_slot()))
		assert_eq(session.deck_system.plays_used_this_turn, 0, "no play used")
		assert_eq(session.deck_system.get_plays_left(), 1)
		assert_true(await session.play_card(give_card("stone_stacking"), free_slot()), "the turn's play")
		assert_eq(session.deck_system.get_plays_left(), 0)
		assert_false(await session.play_card(give_card("stone_stacking"), free_slot()), "then the limit holds")

	func test_a_pop_up_can_still_be_placed_once_the_play_is_spent():
		await start_session()
		var first := slots()[0]
		assert_true(await session.play_card(give_card("stone_stacking"), first))
		var card := pop_up("stone_stacking")
		assert_true(session.can_play_card(card), "its placement uses no play")
		assert_false(session.can_play_card(give_card("barley_tea")), "a plain card can't")
		assert_false(session.is_valid_target(card, first), "but its Merge would use the spent play")
		var targets := session.get_targets(card)
		assert_false(first in targets)
		assert_eq(targets.size(), slots().size() - 1, "every empty slot")
		for action: Dictionary in session.get_legal_actions():
			assert_eq(action.card, card, "only the Pop-up is legal now")
			assert_eq(session.get_play_cost(action.card, action.target), 0)
		assert_false(await session.play_card(card, first), "the Merge is rejected")
		assert_has(session.get_hand(), card, "and the card stays in hand")
		assert_true(await session.play_card(card, free_slot()), "placed on an empty slot")
		assert_eq(session.deck_system.plays_used_this_turn, 1, "still only the one play used")

	func test_a_pop_up_keeps_the_turn_playable_once_the_play_is_spent():
		## The End gong's rule (GameSession.has_playable_card): not done while it can be placed.
		await start_session()
		session.deck_system.hand.clear()
		var card := pop_up()
		assert_true(await session.play_card(give_card("stone_stacking"), slots()[0]))
		assert_eq(session.deck_system.get_plays_left(), 0)
		assert_true(session.has_playable_card(), "its placement uses no play")
		assert_true(await session.play_card(card, free_slot()))
		assert_false(session.has_playable_card(), "then nothing is left to play")

	func test_a_pop_up_with_only_merges_left_does_not_keep_the_turn_playable():
		await start_session()
		session.deck_system.hand.clear()
		assert_true(await session.play_card(give_card("barley_tea"), slots()[0]), "the turn's play")
		while session.has_any_target(pop_up()):
			assert_true(await session.play_card(session.get_hand()[0], free_slot()), "filling the street")
		assert_eq(session.get_hand().size(), 1, "a Pop-up whose only targets are Merges")
		assert_false(session.has_playable_card(), "a Merge would use the spent play")

	func test_merging_a_pop_up_uses_the_play():
		await start_session()
		var pos := slots()[0]
		assert_true(await session.play_card(give_card("barley_tea"), pos))
		await next_turn()
		var card := pop_up()
		assert_eq(session.get_play_cost(card, pos), 1, "onto its own stall: a Merge")
		assert_eq(session.get_play_cost(card, free_slot()), 0, "an empty slot: a placement")
		assert_true(await session.play_card(card, pos))
		assert_eq(BoardSystem.get_stall_at(pos).current_tier, 2)
		assert_eq(session.deck_system.get_plays_left(), 0, "the Merge used the play")
		assert_false(session.can_play_card(give_card("stone_stacking")))

	func test_several_pop_ups_in_one_turn():
		await start_session()
		for stall_id: String in ["barley_tea", "stone_stacking", "pickles"]:
			assert_true(await session.play_card(pop_up(stall_id), free_slot()), stall_id)
		assert_true(await session.play_card(give_card("red_bean"), free_slot()), "and the turn's play")
		assert_eq(BoardSystem.stalls.size(), 4)
		assert_eq(session.cards_played, 4, "four cards played")
		assert_eq(session.deck_system.plays_used_this_turn, 1, "one play used")

	func test_bonus_plays_are_unchanged():
		await start_session()
		BoardSystem.grant_bonus_plays(1)
		assert_true(await session.play_card(pop_up(), free_slot()))
		assert_eq(session.deck_system.get_plays_left(), 2)

	func test_a_free_placement_is_still_a_card_played():
		await start_session()
		var played: Array = []
		var on_played := func(c: CardInstance) -> void: played.append(c)
		EventBus.card_played.connect(on_played)
		var card := pop_up()
		assert_true(await session.play_card(card, free_slot()))
		EventBus.card_played.disconnect(on_played)
		assert_eq(played, [card], "card_played (on_play skills) fires as for any play")
		assert_eq(card.location, CardInstance.Location.PLAYED)

	func test_the_stall_carries_pop_up_and_it_does_nothing_there():
		await start_session()
		var pos := slots()[0]
		assert_true(await session.play_card(pop_up(), pos))
		var stall := BoardSystem.get_stall_at(pos)
		var plain := StallInstance.new(ContentRegistry.get_definition("stalls", "barley_tea"))
		for stat: String in ["fulfillment", "cost_to_guest", "restock_amount", "restock_duration"]:
			assert_eq(stall.get_stat(stat, 0), plain.get_stat(stat, 0), "no stall stat: %s" % stat)
		assert_eq(stall.current_stock, plain.current_stock)
		await next_turn()
		assert_true(await session.play_card(give_card("barley_tea"), pos), "a plain Merge")
		assert_eq(session.deck_system.get_plays_left(), 0, "uses the play: the stall's Pop-up is not read")
		assert_eq(stall.enhancements.map(func(e): return e.id), ["pop_up"], "the enhancement stays on the stall")

	func test_the_greedy_bot_takes_the_free_placement_first_then_its_play():
		await start_session()
		var card := pop_up()
		var bot = BotPolicy.new("greedy", RUN_SEED)
		var first: Dictionary = bot.choose_action(session, session.get_legal_actions())
		assert_eq(first.card, card, "the play that uses none goes first")
		assert_true(await session.play_card(first.card, first.target))
		var second: Dictionary = bot.choose_action(session, session.get_legal_actions())
		assert_false(second.is_empty(), "then the turn's play")
		assert_true(await session.play_card(second.card, second.target))
		assert_eq(bot.choose_action(session, session.get_legal_actions()), {}, "nothing left")

	func test_the_greedy_bot_places_a_pop_up_after_its_play():
		await start_session()
		assert_true(await session.play_card(give_card("stone_stacking"), free_slot()))
		var card := pop_up()
		var bot = BotPolicy.new("greedy", RUN_SEED)
		var action: Dictionary = bot.choose_action(session, session.get_legal_actions())
		assert_eq(action.card, card)
		assert_true(await session.play_card(action.card, action.target))


class TestFlagshipPlacement:
	extends "res://test/helpers/enhancement_test_base.gd"

	const POS := Vector2i(3, 1)

	var placed: Array = []
	var upgraded: Array = []

	func before_each():
		super.before_each()
		placed.clear()
		upgraded.clear()
		EventBus.stall_placed.connect(_on_placed)
		EventBus.stall_upgraded.connect(_on_upgraded)

	func after_each():
		EventBus.stall_placed.disconnect(_on_placed)
		EventBus.stall_upgraded.disconnect(_on_upgraded)
		super.after_each()

	func _on_placed(stall, _tile) -> void:
		placed.append([stall, stall.current_tier])

	func _on_upgraded(stall, tier) -> void:
		upgraded.append([stall, tier])

	func flagship(stall_id: String, extra: Array = [], pos: Vector2i = POS) -> StallInstance:
		var card := enhance(CardInstance.new(stall_def(stall_id)), ["flagship"] + extra)
		return BoardSystem.deploy_stall(stall_def(stall_id), pos, card)

	func test_placed_at_tier_2_with_a_single_stall_placed():
		var stall := flagship("barley_tea")
		assert_eq(stall.current_tier, 2)
		assert_eq(placed, [[stall, 2]], "stall_placed, already at Tier 2")
		assert_eq(upgraded, [], "no stall_upgraded: nothing was Merged")

	func test_the_tier_2_stats():
		assert_eq(flagship("barley_tea", [], Vector2i(1, 1)).get_fulfillment(), 2, "Barley Tea T2 Fulfillment")
		assert_eq(flagship("candied_fruit", [], Vector2i(2, 1)).get_cost_to_guest(), 2, "Candied Fruit T2 Fee")
		assert_eq(flagship("hotpot", [], Vector2i(3, 1)).get_capacity(), 2, "Hotpot T2 seats")
		assert_eq(flagship("stone_stacking", [], Vector2i(4, 1)).get_service_duration(), 2, "Stone Stacking T2 time")
		assert_eq(flagship("unagi", [], Vector2i(5, 1)).get_restock_duration(), 3, "Unagi T2 Restock time")

	func test_the_starting_stock_is_the_tier_2_max_with_enhancements():
		assert_eq(flagship("pickles", [], Vector2i(1, 1)).current_stock, 3, "Pickles T2 Stock")
		var stall := flagship("pickles", ["wholesale"], Vector2i(2, 1))
		assert_eq(stall.get_restock_amount(), 4)
		assert_eq(stall.current_stock, 4, "T2 Stock 3 + Wholesale")

	func test_the_tier_2_skills_with_their_parameters():
		var sushi := flagship("sushi", [], Vector2i(1, 1))
		assert_eq(sushi.skill_instances.size(), 1)
		assert_eq(sushi.skill_instances[0].get_parameter("pieces"), 4, "Sushi T2: 4 pieces")
		var terrace := flagship("moon_terrace", [], Vector2i(3, 1))
		assert_eq(terrace.skill_instances[0].get_parameter("status_effect_id"), "moonlit_2", "Moon Terrace T2 aura")
		assert_true(TriggerSystem.is_registered(sushi.skill_instances[0]), "registered (auras go to AuraSystem)")

	func test_a_merge_onto_a_flagship_stall_goes_up_one_tier():
		var stall := flagship("barley_tea")
		var merged := BoardSystem.deploy_stall(stall_def("barley_tea"), POS, enhanced_card("barley_tea", ""))
		assert_same(merged, stall)
		assert_eq(stall.current_tier, 3)
		assert_eq(upgraded, [[stall, 3]])
		assert_false(stall.can_upgrade(), "a Flagship stall takes one Merge to the top")
		assert_eq(stall.enhancements.map(func(e): return e.id), ["flagship"])

	func test_a_flagship_card_merged_goes_up_one_tier_and_its_enhancement_carries_over():
		var stall := BoardSystem.deploy_stall(stall_def("barley_tea"), POS, enhanced_card("barley_tea", "cozy"))
		var card := enhanced_card("barley_tea", "flagship")
		BoardSystem.deploy_stall(stall_def("barley_tea"), POS, card)
		assert_eq(stall.current_tier, 2, "a Merge is 1 Tier: Flagship is not read")
		assert_eq(upgraded, [[stall, 2]], "one stall_upgraded")
		assert_eq(stall.enhancements.map(func(e): return e.id), ["cozy", "flagship"], "stacked like any other")
		assert_eq(stall.get_fulfillment(), 2, "T2, no stall stat from Flagship")
		BoardSystem.deploy_stall(stall_def("barley_tea"), POS, enhanced_card("barley_tea", ""))
		assert_eq(stall.current_tier, 3, "the next Merge: 1 Tier again")

	func test_nothing_past_the_top_tier():
		var card := enhance(CardInstance.new(stall_def("barley_tea")), ["flagship", "flagship"])
		assert_eq(card.get_placement_tier(), 3, "two copies: Tier 3")
		card = enhance(CardInstance.new(stall_def("barley_tea")), ["flagship", "flagship", "flagship"])
		assert_eq(card.get_placement_tier(), 3, "capped at the top Tier")
		var stall := BoardSystem.deploy_stall(stall_def("barley_tea"), POS, card)
		assert_eq(stall.current_tier, 3)
		assert_false(stall.can_upgrade())
		var one_tier := stall_def("barley_tea").duplicate() as StallDefinition
		one_tier.tiers = stall_def("barley_tea").tiers.slice(0, 1)
		var one_tier_card := CardInstance.new(one_tier)
		one_tier_card.modifier_stack.add_modifier(StatModifier.new("place_tier", StatModifier.Operation.ADD, 1))
		assert_eq(one_tier_card.get_placement_tier(), 1, "a 1-Tier stall stays at Tier 1")

	func test_the_card_shows_the_tier_it_is_placed_at():
		var card := enhanced_card("zen_garden", "flagship")
		var spec := HanafudaCardAdapter.spec_for(card)
		var tier_2: StallTierData = stall_def("zen_garden").tiers[1]
		assert_eq(spec.text, stall_def("zen_garden").get_tier_description(tier_2).replace("\n", " "), "T2 text")
		assert_ne(spec.text, HanafudaCardAdapter.spec_for(enhanced_card("zen_garden", "")).text)
		assert_eq(HanafudaCardAdapter.spec_for(enhanced_card("barley_tea", "flagship")).fulfillment, "2")
		assert_eq(HanafudaCardAdapter.spec_for(enhanced_card("pickles", "flagship")).amount, "3")


class TestBothEpicsOnOneCard:
	extends "res://test/helpers/session_test_base.gd"

	func test_placed_at_tier_2_for_no_play():
		await start_session()
		var card := EnhancementTestBase.enhance(give_card("barley_tea"), ["pop_up", "flagship"])
		var pos := free_slot()
		assert_true(await session.play_card(card, pos))
		assert_eq(BoardSystem.get_stall_at(pos).current_tier, 2)
		assert_eq(session.deck_system.get_plays_left(), 1)


class TestEpicsOnTheStreet:
	## Full Nights: a Flagship Stocked and Service stall serve from Tier 2 with no invariant
	## broken, and a Pop-up placed mid-Night leaves the turn's play.
	extends "res://test/helpers/turn_test_base.gd"

	func _place(stall_id: String, enhancement_id: String) -> StallInstance:
		var card := CardInstance.new(ContentRegistry.get_definition("stalls", stall_id))
		assert_true(card.apply_enhancement(ContentRegistry.get_definition("enhancements", enhancement_id)))
		var stall := BoardSystem.deploy_stall(card.definition, slot_behind_path(3), card)
		await AnimationCoordinator.play_batch()
		return stall

	func test_flagship_stocked_stall_night():
		setup_custom_queue(["matchmaker", "matchmaker", "matchmaker"])
		var stall := await _place("pickles", "flagship")
		assert_eq(stall.current_tier, 2)
		await run_level()
		assert_no_violations()

	func test_flagship_service_stall_night():
		setup_custom_queue(["matchmaker", "matchmaker", "matchmaker"])
		var stall := await _place("paper_boats", "flagship")
		assert_eq(stall.get_capacity(), 2)
		await run_level()
		assert_no_violations()

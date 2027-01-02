# test/integration/test_shop_enhancements.gd
extends "res://test/helpers/test_base.gd"

# Shop enhancement tests require GameManager.current_run with a deck.

var _saved_run


func _setup_run() -> void:
	var hero_def = ContentRegistry.get_definition("heroes", "hustler")
	var run_def = ContentRegistry.get_definition("runs", "standard_run")
	_saved_run = GameManager.current_run
	GameManager.current_run = GameManager.RunState.new(run_def, hero_def)
	GameManager.current_run.deck = []


func _teardown_run() -> void:
	GameManager.current_run = _saved_run


func _create_enhancement(id: String) -> EnhancementDefinition:
	return ContentRegistry.get_definition("enhancements", id)


func _add_card_to_deck(card_id: String) -> CardInstance:
	var def = ContentRegistry.get_definition("stalls", card_id)
	if not def:
		def = ContentRegistry.get_definition("spells", card_id)
	var card = CardInstance.new(def)
	card.location = CardInstance.Location.DECK
	GameManager.current_run.deck.append(card)
	return card


class TestShopOffering:
	extends "res://test/helpers/test_base.gd"

	func test_from_card():
		var stall_def = ContentRegistry.get_definition("stalls", "barley_tea")
		var card = CardInstance.new(stall_def)
		card.price_offset = -1
		var offering = ShopOffering.from_card(card)
		assert_false(offering.is_enhancement(), "Card offering should not be enhancement")
		assert_eq(offering.card, card)
		assert_eq(offering.get_price(), card.get_effective_price())

	func test_from_enhancement():
		var enh = ContentRegistry.get_definition("enhancements", "bargain")
		var offering = ShopOffering.from_enhancement(enh)
		assert_true(offering.is_enhancement(), "Enhancement offering should be enhancement")
		assert_null(offering.card)
		assert_eq(offering.get_price(), enh.get_price())


class TestShopEnhancementPool:
	extends "res://test/helpers/test_base.gd"

	var _saved_run

	func before_each():
		super.before_each()
		var hero_def = ContentRegistry.get_definition("heroes", "hustler")
		var run_def = ContentRegistry.get_definition("runs", "standard_run")
		_saved_run = GameManager.current_run
		GameManager.current_run = GameManager.RunState.new(run_def, hero_def)
		GameManager.current_run.deck = []

	func after_each():
		GameManager.current_run = _saved_run
		super.after_each()

	func test_enhancement_pool_built():
		var shop = ShopSystem.new()
		shop.setup("hustler")
		# _other_pool should contain enhancements (merged in)
		# Verify by checking that offerings can include enhancements
		# Since we can't inspect _other_pool directly, check _enhancement_defs via offerings
		var offerings = shop.get_offerings()
		assert_true(offerings.size() > 0, "Shop should have offerings")

	func test_offerings_use_shop_offering_wrapper():
		var shop = ShopSystem.new()
		shop.setup("hustler")
		var offerings = shop.get_offerings()
		for i in offerings.size():
			var offering = offerings[i]
			if offering != null:
				assert_true(offering is ShopOffering,
					"Offering at index %d should be ShopOffering" % i)


class TestEnhancementPurchaseFlow:
	extends "res://test/helpers/test_base.gd"

	var _saved_run

	func before_each():
		super.before_each()
		var hero_def = ContentRegistry.get_definition("heroes", "hustler")
		var run_def = ContentRegistry.get_definition("runs", "standard_run")
		_saved_run = GameManager.current_run
		GameManager.current_run = GameManager.RunState.new(run_def, hero_def)
		GameManager.current_run.deck = []
		GameManager.tokens = 100

	func after_each():
		GameManager.current_run = _saved_run
		super.after_each()

	func _add_card_to_deck(card_id: String) -> CardInstance:
		var def = ContentRegistry.get_definition("stalls", card_id)
		var card = CardInstance.new(def)
		card.location = CardInstance.Location.DECK
		GameManager.current_run.deck.append(card)
		return card

	func _create_shop_with_enhancement() -> ShopSystem:
		# Create a shop and manually inject an enhancement offering
		var shop = ShopSystem.new()
		shop.setup("hustler")
		# Replace the extra slot with a known enhancement
		var enh = ContentRegistry.get_definition("enhancements", "bargain")
		var enh_offering = ShopOffering.from_enhancement(enh)
		var offerings = shop.get_offerings()
		# Add or replace the last offering slot with enhancement
		if offerings.size() > ShopSystem.NUM_STALL_OFFERINGS:
			offerings[ShopSystem.NUM_STALL_OFFERINGS] = enh_offering
		else:
			offerings.append(enh_offering)
		return shop

	func test_begin_enhancement_purchase():
		var shop = _create_shop_with_enhancement()
		var enh_slot = ShopSystem.NUM_STALL_OFFERINGS
		var enhancement = shop.begin_enhancement_purchase(enh_slot)
		assert_not_null(enhancement, "Should return enhancement definition")
		assert_true(shop.is_slot_pending(enh_slot), "Slot should be pending")

	func test_begin_purchase_rejects_card_slot():
		var shop = _create_shop_with_enhancement()
		# Slot 0 is a card, not enhancement
		var result = shop.begin_enhancement_purchase(0)
		if shop.get_offering(0) != null and not shop.get_offering(0).is_enhancement():
			assert_null(result, "Should not begin enhancement purchase on card slot")

	func test_complete_enhancement_purchase():
		var shop = _create_shop_with_enhancement()
		var enh_slot = ShopSystem.NUM_STALL_OFFERINGS
		var card = _add_card_to_deck("spicy_skewers")  # Fee 1: a valid Bargain target
		var tokens_before = GameManager.tokens

		shop.begin_enhancement_purchase(enh_slot)
		var success = shop.complete_enhancement_purchase(card)
		assert_true(success, "Should complete purchase")
		assert_eq(card.enhancements.size(), 1, "Card should have enhancement applied")
		assert_true(shop.is_slot_sold(enh_slot), "Slot should be sold")
		assert_false(shop.is_slot_pending(enh_slot), "Slot should not be pending after completion")
		assert_lt(GameManager.tokens, tokens_before, "Tokens should be deducted")

	func test_cancel_enhancement_purchase():
		var shop = _create_shop_with_enhancement()
		var enh_slot = ShopSystem.NUM_STALL_OFFERINGS
		var tokens_before = GameManager.tokens

		shop.begin_enhancement_purchase(enh_slot)
		assert_true(shop.is_slot_pending(enh_slot))

		shop.cancel_enhancement_purchase()
		assert_false(shop.is_slot_pending(enh_slot), "Pending should be cleared")
		assert_false(shop.is_slot_sold(enh_slot), "Slot should not be sold")
		assert_eq(GameManager.tokens, tokens_before, "Tokens should not change on cancel")

	func test_cannot_begin_two_purchases():
		var shop = _create_shop_with_enhancement()
		var enh_slot = ShopSystem.NUM_STALL_OFFERINGS

		shop.begin_enhancement_purchase(enh_slot)
		# Try beginning another (even same slot)
		var result = shop.begin_enhancement_purchase(enh_slot)
		assert_null(result, "Should not allow second pending purchase")

	func test_cannot_purchase_card_on_pending_slot():
		var shop = _create_shop_with_enhancement()
		var enh_slot = ShopSystem.NUM_STALL_OFFERINGS
		shop.begin_enhancement_purchase(enh_slot)
		var success = shop.purchase_card(enh_slot)
		assert_false(success, "Should not purchase card on pending slot")


class TestEligibleCards:
	extends "res://test/helpers/test_base.gd"

	var _saved_run

	func before_each():
		super.before_each()
		var hero_def = ContentRegistry.get_definition("heroes", "hustler")
		var run_def = ContentRegistry.get_definition("runs", "standard_run")
		_saved_run = GameManager.current_run
		GameManager.current_run = GameManager.RunState.new(run_def, hero_def)
		GameManager.current_run.deck = []

	func after_each():
		GameManager.current_run = _saved_run
		super.after_each()

	func _add_card_to_deck(card_id: String) -> CardInstance:
		var def = ContentRegistry.get_definition("stalls", card_id)
		var card = CardInstance.new(def)
		card.location = CardInstance.Location.DECK
		GameManager.current_run.deck.append(card)
		return card

	func test_eligible_cards_for_a_stocked_only_enhancement():
		var product_card = _add_card_to_deck("spicy_skewers")
		var service_card = _add_card_to_deck("stone_stacking")
		var shop = ShopSystem.new()
		shop.setup("hustler")

		var eligible = shop.get_eligible_cards(ContentRegistry.get_definition("enhancements", "wholesale"))
		assert_true(product_card in eligible, "Wholesale fits a Stocked stall")
		assert_false(service_card in eligible, "Wholesale has no Stock to add on a Service stall")

	func test_bargain_excludes_free_stalls_of_every_type():
		var free_stocked = _add_card_to_deck("paper_offerings")
		var free_service = _add_card_to_deck("stone_stacking")
		var fee_stocked = _add_card_to_deck("spicy_skewers")
		var fee_service = _add_card_to_deck("portraits")
		var shop = ShopSystem.new()
		shop.setup("hustler")

		var eligible = shop.get_eligible_cards(ContentRegistry.get_definition("enhancements", "bargain"))
		assert_false(free_stocked in eligible, "Free Stocked stall: -1 Fee does nothing")
		assert_false(free_service in eligible, "Free Service stall: -1 Fee does nothing")
		assert_true(fee_stocked in eligible)
		assert_true(fee_service in eligible)

	func test_grand_excludes_crowds():
		var service_card = _add_card_to_deck("teahouse")
		var crowd_card = _add_card_to_deck("sumo_ring")
		var shop = ShopSystem.new()
		shop.setup("tamer")

		var eligible = shop.get_eligible_cards(ContentRegistry.get_definition("enhancements", "grand"))
		assert_true(service_card in eligible)
		assert_false(crowd_card in eligible, "a bigger Crowd fills more slowly")

	func test_eligible_cards_for_universal_enhancement():
		_add_card_to_deck("barley_tea")
		_add_card_to_deck("stone_stacking")

		# No shipped enhancement is universal yet, so build one: empty
		# operation_models = applies to all operation models.
		var universal := EnhancementDefinition.from_dict({
			"id": "test_universal",
			"display_name_key": "test_universal",
			"description": "test",
			"applicable_to": {"operation_models": []},
		})
		var shop = ShopSystem.new()
		shop.setup("hustler")

		var eligible = shop.get_eligible_cards(universal)
		assert_eq(eligible.size(), 2,
			"Universal enhancement should be eligible for all stall cards")

	func test_eligible_cards_respects_enhancement_limit():
		var card = _add_card_to_deck("spicy_skewers")
		var bargain = ContentRegistry.get_definition("enhancements", "bargain")
		assert_true(card.apply_enhancement(bargain), "Spicy Skewers is a valid Bargain target")

		var shop = ShopSystem.new()
		shop.setup("hustler")
		var eligible = shop.get_eligible_cards(ContentRegistry.get_definition("enhancements", "cozy"))
		assert_false(card in eligible, "Card at enhancement limit should not be eligible")

	func test_eligible_cards_empty_deck():
		var shop = ShopSystem.new()
		shop.setup("hustler")

		var eligible = shop.get_eligible_cards(ContentRegistry.get_definition("enhancements", "cozy"))
		assert_eq(eligible.size(), 0, "Empty deck should have no eligible cards")


class TestShopOffersEnhancements:
	## The extra slot offers enhancements (equal odds with spells and relics, then by rarity;
	## every rarity but Legendary ships, so a Legendary roll falls back to the Epics).
	extends "res://test/helpers/test_base.gd"

	var _saved_run

	func before_each():
		super.before_each()
		_saved_run = GameManager.current_run

	func after_each():
		GameManager.current_run = _saved_run
		super.after_each()

	func test_every_enhancement_is_offered_to_both_heroes():
		for hero_id: String in ["hustler", "tamer"]:
			GameManager.current_run = GameManager.RunState.new(
				ContentRegistry.get_definition("runs", "standard_run"), ContentRegistry.get_definition("heroes", hero_id))
			GameManager.current_run.deck = []
			var offered := {}
			for _i in 1000:
				var shop = ShopSystem.new()
				shop.setup(hero_id)
				var extra: ShopOffering = shop.get_offering(ShopSystem.NUM_STALL_OFFERINGS)
				if extra and extra.is_enhancement():
					offered[extra.enhancement.id] = true
					assert_eq(extra.get_price(), extra.enhancement.get_price(), "enhancements have no price offset")
			var ids: Array = offered.keys()
			ids.sort()
			assert_eq(ids, ["bargain", "cozy", "express", "family", "flagship", "fragrant", "fusion", "grand",
					"lively", "pop_up", "premium", "wholesale"], "%s's shop offers all twelve" % hero_id)


class TestPreEnhancedStalls:
	## A stall offer can come pre-enhanced (ShopSystem.PRE_ENHANCED_CHANCE): one enhancement
	## of the hero's shop pool that fits it, picked by rarity, for PRE_ENHANCED_SURCHARGE more.
	extends "res://test/helpers/test_base.gd"

	## Fresh stall cards rolled through _try_pre_enhance (about 5% come enhanced).
	const ROLLS: int = 6000

	var _saved_run
	var _fakes: Array[String] = []

	func before_each():
		super.before_each()
		var hero_def = ContentRegistry.get_definition("heroes", "hustler")
		var run_def = ContentRegistry.get_definition("runs", "standard_run")
		_saved_run = GameManager.current_run
		GameManager.current_run = GameManager.RunState.new(run_def, hero_def)
		GameManager.current_run.deck = []
		GameRng.seed_run(31)

	func after_each():
		for id in _fakes:
			ContentRegistry._type_to_dict["enhancements"].erase(id)
		_fakes.clear()
		GameManager.current_run = _saved_run
		super.after_each()

	func _stall_card(enhancement_id: String = "") -> CardInstance:
		var card := CardInstance.new(ContentRegistry.get_card_definition("barley_tea"))
		card.location = CardInstance.Location.SHOP
		if not enhancement_id.is_empty():
			assert_true(card.apply_enhancement(ContentRegistry.get_definition("enhancements", enhancement_id)))
		return card

	func _pre_enhanced_picks(shop: ShopSystem) -> Array[String]:
		## The enhancement ids _try_pre_enhance put on ROLLS fresh Barley Tea cards.
		var picks: Array[String] = []
		for _i in ROLLS:
			var card := _stall_card()
			shop._try_pre_enhance(card)
			for enh: EnhancementDefinition in card.enhancements:
				picks.append(enh.id)
		return picks

	func _register_fake(id: String, hero_id: String, shopable: bool) -> void:
		var def := EnhancementDefinition.from_dict({
			"id": id, "rarity": "common", "shopable": shopable, "hero_id": hero_id,
			"applicable_to": {"operation_models": []}, "stat_modifiers": [], "added_skills": [],
		})
		ContentRegistry._type_to_dict["enhancements"][id] = def
		_fakes.append(id)

	func test_pre_enhanced_stall_has_enhancement_on_card():
		# Run many iterations to catch at least one pre-enhanced stall
		# With 5% chance and 3 stalls per roll, expected ~0.15 per shop.
		# After 100 rolls, probability of at least one is very high.
		var found_enhanced := false
		for _i in 100:
			var shop = ShopSystem.new()
			shop.setup("hustler")
			for j in ShopSystem.NUM_STALL_OFFERINGS:
				var offering: ShopOffering = shop.get_offering(j)
				if offering and not offering.is_enhancement() and offering.card:
					if not offering.card.enhancements.is_empty():
						found_enhanced = true
						assert_true(offering.is_pre_enhanced())
						assert_eq(offering.get_price(),
								offering.card.get_effective_price() + ShopSystem.PRE_ENHANCED_SURCHARGE,
								"the shop's own pre-enhanced offers carry the surcharge")
						break
			if found_enhanced:
				break
		assert_true(found_enhanced,
			"After 100 shop rolls, should find at least one pre-enhanced stall (5% chance each)")

	func test_pre_enhanced_rolls_respect_enhancement_targets():
		# Pre-enhanced shop stalls go through the same rule as bought enhancements
		var checked := 0
		for _i in 300:
			var shop = ShopSystem.new()
			shop.setup("hustler")
			for j in ShopSystem.NUM_STALL_OFFERINGS:
				var offering: ShopOffering = shop.get_offering(j)
				if offering == null or offering.is_enhancement() or offering.card == null:
					continue
				for enh in offering.card.enhancements:
					checked += 1
					assert_true(enh.can_apply_to(offering.card.definition as StallDefinition),
						"%s pre-enhanced with invalid %s" % [offering.card.definition.id, enh.id])
		assert_gt(checked, 0, "Some pre-enhanced stalls were rolled")

	func test_pre_enhanced_price_adds_the_surcharge():
		var plain := ShopOffering.from_card(_stall_card())
		assert_false(plain.is_pre_enhanced())
		assert_eq(plain.get_price(), plain.card.get_effective_price(), "a plain stall costs its Price")
		var enhanced := ShopOffering.from_card(_stall_card("cozy"))
		assert_true(enhanced.is_pre_enhanced())
		assert_eq(enhanced.get_price(), enhanced.card.get_effective_price() + ShopSystem.PRE_ENHANCED_SURCHARGE)

	func test_surcharge_is_added_after_the_price_floor():
		# The random offset can't push a Price below 1; the surcharge lands on top of that floor.
		var card := _stall_card("cozy")
		card.price_offset = -100
		assert_eq(ShopOffering.from_card(card).get_price(), 1 + ShopSystem.PRE_ENHANCED_SURCHARGE)

	func test_purchase_and_affordability_use_the_surcharged_price():
		var shop := ShopSystem.new()
		shop.setup("hustler")
		var card := _stall_card("cozy")
		var offering := ShopOffering.from_card(card)
		shop.get_offerings()[0] = offering
		var price := offering.get_price()
		GameManager.tokens = price - 1
		assert_false(shop.can_afford_offering(0), "the base Price alone is not enough")
		assert_false(shop.purchase_card(0))
		assert_eq(GameManager.tokens, price - 1, "nothing spent")
		GameManager.tokens = price
		assert_true(shop.can_afford_offering(0))
		assert_true(shop.purchase_card(0))
		assert_eq(GameManager.tokens, 0, "spent base Price + surcharge")
		assert_has(GameManager.current_run.deck, card, "bought with its enhancement")
		assert_eq(card.enhancements.size(), 1)

	func test_pick_is_rarity_weighted():
		# With one Common and one Epic that fit, a uniform pick would be 50/50; the rarity
		# weights give the Common 90% (60 + the Rare roll's fallback 30) and the Epic 10%.
		var stall_def := ContentRegistry.get_card_definition("barley_tea") as StallDefinition
		var common := ContentRegistry.get_definition("enhancements", "cozy") as EnhancementDefinition
		var epic := ContentRegistry.get_definition("enhancements", "pop_up") as EnhancementDefinition
		assert_eq(common.rarity, "common")
		assert_eq(epic.rarity, "epic")
		assert_true(common.can_apply_to(stall_def) and epic.can_apply_to(stall_def))
		var shop := ShopSystem.new()
		shop.setup("hustler")
		shop._shopable_enhancements.assign([common, epic])
		var picks := _pre_enhanced_picks(shop)
		assert_gt(picks.size(), 100, "enough pre-enhanced rolls to compare")
		var epic_share := float(picks.count(epic.id)) / picks.size()
		assert_between(epic_share, 0.03, 0.2, "the Epic is picked by its rarity weight, not 1 in 2")

	func test_pick_draws_from_the_heros_shop_pool():
		# Another hero's enhancement and a non-shopable one fit every stall but are never used.
		_register_fake("test_tamer_only", "tamer", true)
		_register_fake("test_not_shopable", "", false)
		var shop := ShopSystem.new()
		shop.setup("hustler")
		var pool: Array[String] = []
		for enh in shop._shopable_enhancements:
			pool.append(enh.id)
		assert_does_not_have(pool, "test_tamer_only")
		assert_does_not_have(pool, "test_not_shopable")
		var picks := _pre_enhanced_picks(shop)
		assert_gt(picks.size(), 100)
		for id in picks:
			assert_has(pool, id, "pre-enhanced with %s from the hero's shop pool" % id)

	func test_no_fitting_enhancement_leaves_the_stall_plain():
		var shop := ShopSystem.new()
		shop.setup("hustler")
		shop._shopable_enhancements.clear()
		assert_eq(_pre_enhanced_picks(shop).size(), 0)


class TestEnhancementTileAppliesText:
	## The tile's "which stalls" line uses the glossary's stall types (a Crowd is a Service
	## Stall with the Crowd keyword).
	extends "res://test/helpers/test_base.gd"

	const Tile = preload("res://src/ui/components/shop_enhancement_tile.gd")

	func _applies(id: String) -> String:
		return Tile.applies_text(ContentRegistry.get_definition("enhancements", id))

	func test_applies_lines():
		assert_eq(_applies("wholesale"), "(Stocked Stalls only)")
		assert_eq(_applies("express"), "(Service Stalls only)", "Crowds are Service Stalls too")
		assert_eq(_applies("grand"), "(Service Stalls only, not Crowds)")
		assert_eq(_applies("bargain"), "", "any stall type (its Fee floor is checked on the target)")
		assert_eq(_applies("cozy"), "")
		assert_eq(_applies("fragrant"), "(Food stalls only)", "a need type alone")
		assert_eq(_applies("family"), "(Joy stalls only)")

	func test_need_types_lead_the_stall_types():
		var def := EnhancementDefinition.from_dict({"id": "test_joy_service", "description": "x",
				"applicable_to": {"operation_models": ["service"], "need_types": ["joy"]}})
		assert_eq(Tile.applies_text(def), "(Joy Service Stalls only, not Crowds)")

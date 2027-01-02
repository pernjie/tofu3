# test/integration/test_hanafuda_card_adapter.gd
extends "res://test/helpers/test_base.gd"

## HanafudaCardAdapter: live CardInstances -> Tall Hanafuda card specs and hover rows,
## straight from the definition data (no look-dev dummy cards).


func _card(card_id: String) -> CardInstance:
	return CardInstance.new(ContentRegistry.get_card_definition(card_id))


func test_product_stall_stat_row_comes_from_tier_one_data():
	var card := _card("barley_tea")
	var def := card.definition as StallDefinition
	var tier: StallTierData = def.tiers[0]
	var spec := HanafudaCardAdapter.spec_for(card)
	assert_eq(spec["kind"], "product")
	assert_eq(spec["need"], def.need_type)
	assert_eq(spec["fulfillment"], str(tier.fulfillment))
	assert_eq(spec["price"], str(tier.cost_to_guest))
	assert_eq(spec["amount"], str(tier.restock_amount))
	assert_eq(spec["turns"], str(tier.restock_duration))
	assert_eq(spec["bold"], "")
	assert_true(spec["targeted"])


func test_service_stall_uses_capacity_and_service_duration():
	var card := _card("stone_stacking")
	var tier: StallTierData = (card.definition as StallDefinition).tiers[0]
	var spec := HanafudaCardAdapter.spec_for(card)
	assert_eq(spec["kind"], "service")
	assert_eq(spec["amount"], str(tier.capacity))
	assert_eq(spec["turns"], str(tier.service_duration))
	assert_eq(HanafudaCardAdapter.tooltip_rows(card)[0][0], "Service Stall")


func test_dynamic_zero_fulfillment_shows_star():
	var spec := HanafudaCardAdapter.spec_for(_card("shadow_puppets"))
	assert_eq(spec["fulfillment"], HanafudaCardAdapter.DYNAMIC_FULFILLMENT)
	var headers := _headers(HanafudaCardAdapter.tooltip_rows(_card("shadow_puppets")))
	assert_has(headers, "Dynamic  *")


func test_no_auto_restock_shows_dash():
	var card := _card("paper_offerings")
	assert_eq(HanafudaCardAdapter.spec_for(card)["turns"], HanafudaCardAdapter.NO_RESTOCK)
	assert_has(_headers(HanafudaCardAdapter.tooltip_rows(card)), "No Restock")


func test_bulk_service_gets_bold_keyword_and_row():
	var card := _card("sumo_ring")
	assert_eq(HanafudaCardAdapter.spec_for(card)["bold"], "Crowd.")
	var headers := _headers(HanafudaCardAdapter.tooltip_rows(card))
	assert_eq(headers[0], "Service Stall")
	assert_has(headers, "Crowd")


func test_spells_and_relics():
	var forge := HanafudaCardAdapter.spec_for(_card("roof_raising"))
	assert_eq(forge["kind"], "spell")
	assert_true(forge["targeted"])
	var relic_card := _card("money_toad")
	assert_eq(HanafudaCardAdapter.spec_for(relic_card)["kind"], "relic")
	assert_eq(HanafudaCardAdapter.tooltip_rows(relic_card)[0][0], "Relic")


func test_enhancements_become_charms_and_rows():
	var card := _card("barley_tea")
	var cozy := ContentRegistry.get_definition("enhancements", "cozy") as EnhancementDefinition
	assert_true(card.apply_enhancement(cozy))
	var spec := HanafudaCardAdapter.spec_for(card)
	assert_eq(spec["charms"], ["fresh"])
	var headers := _headers(HanafudaCardAdapter.tooltip_rows(card))
	assert_has(headers, "Cozy")
	assert_has(headers, "Warm", "Cozy's text names Warm, so its row explains it")


func test_charms_alternate_the_designed_emblems_in_hook_order():
	var card := _card("barley_tea")
	for id: String in ["wholesale", "cozy", "bargain"]:
		card.enhancements.append(ContentRegistry.get_definition("enhancements", id))
	assert_eq(HanafudaCardAdapter.spec_for(card)["charms"], ["fresh", "exotic", "fresh"],
			"one charm per enhancement, whatever its id (like the 3D eave lanterns)")


func test_stacked_enhancement_rows_fold_copies():
	var wholesale := ContentRegistry.get_definition("enhancements", "wholesale") as EnhancementDefinition
	var cozy := ContentRegistry.get_definition("enhancements", "cozy") as EnhancementDefinition
	var rows := HanafudaCardAdapter.enhancement_rows([wholesale, cozy, wholesale])
	assert_eq(_headers(rows), ["Wholesale ×2", "Cozy", "Warm"],
			"first-gained order, copies folded, then the statuses they name")
	assert_eq(rows[0][1], "+1 Stock.")


func test_merge_preview_names_the_next_tier():
	var card := _card("barley_tea")
	var stall := StallInstance.new(card.definition)
	var rows := HanafudaCardAdapter.tooltip_rows(card, [stall])
	assert_has(_headers(rows), "Merge → Tier 2")
	assert_false(_headers(HanafudaCardAdapter.tooltip_rows(_card("stone_stacking"), [stall])).has("Merge → Tier 2"),
			"no merge preview for a different stall")


func _headers(rows: Array) -> Array:
	var out: Array = []
	for row: Array in rows:
		out.append(row[0])
	return out

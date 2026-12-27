# test/integration/test_status_text_and_tooltips.gd
extends "res://test/helpers/test_base.gd"

## Status descriptions (locales/en.csv via description_key) and the status keyword rows in
## the Hanafuda hover stack and the street hover info.


func _card(card_id: String) -> CardInstance:
	return CardInstance.new(ContentRegistry.get_card_definition(card_id))


func _headers(rows: Array) -> Array:
	var out: Array = []
	for row: Array in rows:
		out.append(row[0])
	return out


func _row(rows: Array, header: String) -> Array:
	for row: Array in rows:
		if row[0] == header:
			return row
	return []


func test_every_status_has_a_description():
	var statuses: Dictionary = ContentRegistry.status_effects
	assert_eq(statuses.size(), 14, "14 status files")
	for id: String in statuses:
		var status := statuses[id] as StatusEffectDefinition
		assert_false(status.get_description().is_empty(), "%s has a description" % id)
		assert_ne(status.get_description(), status.description_key, "%s description is translated" % id)


func test_closed_description_keeps_its_comma():
	var status := ContentRegistry.get_definition("status_effects", "closed") as StatusEffectDefinition
	assert_eq(status.get_description(), "Guests can't enter, and it serves no one.", "Closed description loads intact")


func test_status_descriptions_explain_their_mechanics():
	var expected := {
		"spirit_attuned": "Can't enter stalls. Encounter boons x2.",
		"well_rested": "Fulfillment x2.",
		"gilded_burden": "Drifted back: -1 Reputation per stack.",
		"lucky_frog_buff": "+1 Serving.",
		"moonlit_1": "+1/+2/+3 Serving, by Moon Terrace tier.",
		"moonlit_3": "+1/+2/+3 Serving, by Moon Terrace tier.",
	}
	for id: String in expected:
		var status := ContentRegistry.get_definition("status_effects", id) as StatusEffectDefinition
		assert_eq(status.get_description(), expected[id], "%s description" % id)


func test_cards_that_apply_a_status_show_its_tooltip_row():
	var cases := {
		"spirit_hall": "Trance",
		"rest_house": "Well Rested",
		"paper_boats": "Wet",
		"red_bean_stand": "Bewitched",
		"moon_shrine": "Moonlit",
		"smelly_tofu_stand": "Smelly",
		"ancient_theatre": "Spooked",
		"spicy_skewer_stand": "Tingling",
		"lucky_frog": "Lucky Frog",
	}
	for card_id: String in cases:
		var rows := HanafudaCardAdapter.tooltip_rows(_card(card_id))
		var status_name: String = cases[card_id]
		var row := _row(rows, status_name)
		assert_false(row.is_empty(), "%s hover shows %s" % [card_id, status_name])
		if not row.is_empty():
			assert_false(str(row[1]).is_empty(), "%s row has the description" % status_name)
		assert_eq(_headers(rows).count(status_name), 1, "%s shows %s once" % [card_id, status_name])


func test_teahouse_shows_well_rested_and_closed():
	var headers := _headers(HanafudaCardAdapter.tooltip_rows(_card("rest_house")))
	assert_has(headers, "Well Rested")
	assert_has(headers, "Closed")


func test_cards_without_statuses_add_no_status_rows():
	assert_eq(HanafudaCardAdapter.status_rows(_card("stone_stacking").definition), [])
	assert_eq(HanafudaCardAdapter.status_rows(_card("forge_ahead").definition), [])


func test_guest_text_naming_a_status_shows_its_row():
	var qilin := ContentRegistry.get_definition("guests", "qilin") as GuestDefinition
	assert_has(_headers(HanafudaCardAdapter.status_rows(qilin)), "High Hopes")
	var fox := ContentRegistry.get_definition("guests", "nine_tailed_fox") as GuestDefinition
	assert_eq(_headers(HanafudaCardAdapter.status_rows(fox)).count("Bewitched"), 1)


func test_active_status_rows_show_stacks_and_description():
	var guest = create_guest("hungry_ghost")
	register_guest(guest, Vector2i(2, 0))
	BoardSystem.inflict_status(guest, "charmed", 3)
	BoardSystem.inflict_status(guest, "well_rested", 1)
	var rows := HanafudaCardAdapter.active_status_rows(guest)
	assert_eq(rows.size(), 2)
	assert_eq(rows[0][0], "Bewitched 3")
	assert_eq(rows[1][0], "Well Rested")
	assert_eq(rows[1][1], "Fulfillment x2.")


func test_high_hopes_is_a_plain_debuff_that_cleanses_still_remove():
	var status := ContentRegistry.get_definition("status_effects", "gilded_burden") as StatusEffectDefinition
	assert_eq(status.effect_type, "debuff")
	assert_false(status.tags.has("curse"), "the unused curse tag is gone")

	var guest = create_guest("hungry_ghost")
	var spa = create_stall("fish_spa")
	register_guest(guest, Vector2i(2, 0))
	register_stall(spa, Vector2i(2, 1))
	BoardSystem.inflict_status(guest, "gilded_burden", 1)
	fire_for("on_serve", TriggerContext.create("on_serve") \
		.with_guest(guest).with_stall(spa).with_source(spa) \
		.with_target(guest), [guest, spa])
	assert_false(guest.has_status("gilded_burden"), "Footbath cleanse removes High Hopes")

	var target = create_guest("hungry_ghost")
	var baku = create_guest("baku")
	register_guest(target, Vector2i(3, 0))
	register_guest(baku, Vector2i(3, 0))
	BoardSystem.inflict_status(target, "gilded_burden", 1)
	fire_for("on_encounter", TriggerContext.create("on_encounter") \
		.with_guest(target).with_source(baku).with_target(target), [baku])
	assert_false(target.has_status("gilded_burden"), "Baku removes High Hopes")

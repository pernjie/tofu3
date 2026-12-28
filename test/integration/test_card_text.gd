# test/integration/test_card_text.gd
extends "res://test/helpers/test_base.gd"

## Card text is filled from skill parameters (SkillDefinition.format_description),
## so the numbers on a card always match the data that runs it.


class TestFormatDescription:
	extends "res://test/helpers/test_base.gd"

	func _skill(data: Dictionary) -> SkillDefinition:
		var base := {"id": "test_text", "trigger_type": "on_serve"}
		base.merge(data, true)
		return SkillDefinition.from_dict(base)

	func test_override_beats_default():
		var skill := _skill({
			"description": "Serve: Apply {stacks} Wet.",
			"parameters": {"stacks": {"type": "int", "default": 2}},
		})
		assert_eq(skill.format_description({"stacks": 1}), "Serve: Apply 1 Wet.")
		assert_eq(skill.format_description(), "Serve: Apply 2 Wet.", "Falls back to the default")

	func test_float_numbers_print_as_integers():
		# JSON numbers load as floats
		var skill := _skill({"description": "+{bonus}", "parameters": {"bonus": {"default": 1}}})
		assert_eq(skill.format_description({"bonus": 3.0}), "+3")

	func test_unknown_tokens_left_alone():
		var skill := _skill({"description": "Aura ({range}): {nope}", "parameters": {}})
		assert_eq(skill.format_description(), "Aura ({range}): {nope}")


class TestShippedCardText:
	extends "res://test/helpers/test_base.gd"

	func _stall(stall_id: String) -> StallDefinition:
		return ContentRegistry.get_definition("stalls", stall_id)

	func _guest(guest_id: String) -> GuestDefinition:
		return ContentRegistry.get_definition("guests", guest_id)

	func test_paper_boats_says_one_wet():
		assert_eq(_stall("paper_boats").get_description(), "Serve: Apply 1 Wet.")

	func test_spicy_skewers_says_four_tingling():
		assert_eq(_stall("spicy_skewers").get_description(), "Serve: Apply 4 Tingling.")

	func test_zen_garden_bonus_by_tier():
		var zen_garden := _stall("zen_garden")
		for i in zen_garden.tiers.size():
			assert_eq(zen_garden.get_tier_description(zen_garden.tiers[i]),
				"Serve: +%d fulfillment. If guest has a debuff." % (i + 1),
				"Zen Garden T%d text matches its bonus" % (i + 1))
		assert_eq(zen_garden.get_description(), "Serve: +1 fulfillment. If guest has a debuff.",
			"The deck card shows the printed tier")

	func test_parade_deck_counts_parade_and_street():
		assert_eq(_stall("parade_deck").get_description(),
			"Each turn: +1 Serving per beast in the Parade or on the street.")

	func test_beast_text_names_real_numbers():
		assert_eq(_guest("nine_tailed_fox").get_description(),
			"Encounter (guest needs Joy): Fulfill 2 Joy, then apply 8 Bewitched.")
		assert_eq(_guest("tanuki").get_description(),
			"Encounter: Fulfill 2 Food if the guest needs Food.\nEncounter: Apply 5 Lost.")
		assert_eq(_guest("akashita").get_description(),
			"Arrive: Restock every Stocked Stall that isn't full.\nEncounter: Apply 1 Wet.")

	func test_noble_and_taster_text():
		assert_eq(_guest("noble").get_description(), "Never enters Free stalls.")
		assert_eq(_guest("taster").get_description(), "Enters only stalls with Serving 1.")

	func test_noble_card_renders_its_text():
		# The guest card (interlude preview, card preview overlay) shows the skill line.
		var card = load("res://src/ui/components/card_display.tscn").instantiate()
		add_child_autofree(card)
		card.setup_unit(_guest("noble"))
		assert_eq(card.get_node("Panel/VBox/NameLabel").text, "Noble")
		assert_eq(card.get_node("Panel/VBox/DescriptionLabel").text, "Never enters Free stalls.")

	func test_beast_text_matches_their_parameters():
		# Guard against the numbers in the text drifting from the skill entries
		var expected := {
			"nine_tailed_fox": [["encounter_fulfill_need", "amount", 2], ["apply_status_on_interact", "stacks", 8]],
			"tanuki": [["encounter_fulfill_need", "amount", 2], ["encounter_apply_status", "stacks", 5]],
			"akashita": [["encounter_apply_status", "stacks", 1]],
		}
		for guest_id in expected:
			var def := _guest(guest_id)
			for check in expected[guest_id]:
				var found := false
				for entry in def.skill_data:
					if entry.get("skill_id") == check[0]:
						found = true
						assert_eq(int(entry.get("parameters", {}).get(check[1], -1)), check[2],
							"%s %s.%s" % [guest_id, check[0], check[1]])
				assert_true(found, "%s has %s" % [guest_id, check[0]])

# test/integration/test_hero_select.gd
extends "res://test/helpers/test_base.gd"

## Heroes: Hero Select order and default (data-driven select_order), a Hustler run vs a
## Tamer run (starting deck, stats, opening hand, the hero carried into the run and its
## shop), and the Hero Select screen's list and details.

const HeroSelectScene = preload("res://src/ui/screens/hero_select/hero_select_screen.tscn")
const HeroSelectScreen = preload("res://src/ui/screens/hero_select/hero_select_screen.gd")


func _deck_counts() -> Dictionary:
	var counts := {}
	for card in GameManager.current_run.deck:
		counts[card.definition.id] = counts.get(card.definition.id, 0) + 1
	return counts


func after_each():
	GameManager.current_run = null
	super.after_each()


func test_heroes_list_in_select_order_with_hustler_first():
	var ids: Array = RunProgression.get_selectable_heroes().map(func(h: HeroDefinition) -> String: return h.id)
	assert_eq(ids, ["hustler", "tamer"], "Hustler first (Slice 1), then Tamer")
	assert_eq(RunProgression.get_default_hero_id(), "hustler", "the first hero is the default")
	for hero in RunProgression.get_selectable_heroes():
		assert_gt(hero.select_order, 0, "%s has a select_order" % hero.id)


func test_hustler_run_starts_with_its_deck_and_stats():
	assert_true(RunProgression.start_run("hustler", "standard_run", 11))
	var run: GameManager.RunState = GameManager.current_run
	assert_eq(run.hero.id, "hustler")
	assert_eq(GameManager.current_hero.id, "hustler")
	assert_eq(GameManager.reputation, 10)
	assert_eq(GameManager.tokens, 10)
	assert_eq(run.hero.opening_hand_size, 3)
	assert_eq(_deck_counts(), {"barley_tea": 3, "stone_stacking": 3, "barker": 1})


func test_tamer_run_starts_with_its_deck_and_stats():
	assert_true(RunProgression.start_run("tamer", "standard_run", 11))
	var run: GameManager.RunState = GameManager.current_run
	assert_eq(run.hero.id, "tamer")
	assert_eq(GameManager.current_hero.id, "tamer")
	assert_eq(GameManager.reputation, 10)
	assert_eq(GameManager.tokens, 8)
	assert_eq(run.hero.opening_hand_size, 3)
	assert_eq(_deck_counts(), {"barley_tea": 3, "stone_stacking": 3, "roof_raising": 1, "beast_call": 1})


func test_starting_decks_hold_only_neutral_or_own_cards():
	for hero in RunProgression.get_selectable_heroes():
		for entry in hero.starting_deck:
			var card := ContentRegistry.get_card_definition(entry.card_id)
			assert_true(ShopSystem.is_in_hero_pool(card.hero_id, hero.id),
				"%s starts with %s (hero_id '%s')" % [hero.id, card.id, card.hero_id])


func test_the_runs_hero_sets_the_shop_pool():
	# The interlude builds its shop from run.hero.id (LevelFlowManager._show_interlude).
	for hero_id: String in ["hustler", "tamer"]:
		RunProgression.start_run(hero_id, "standard_run", 5)
		var shop := ShopSystem.new()
		shop.setup(GameManager.current_run.hero.id)
		for offering: ShopOffering in shop.get_offerings():
			if offering and not offering.is_enhancement():
				assert_true(ShopSystem.is_in_hero_pool(offering.card.definition.hero_id, hero_id),
					"%s shop offers %s" % [hero_id, offering.card.definition.id])


class TestHeroSelectScreen:
	extends "res://test/helpers/test_base.gd"

	var screen: Control

	func before_each():
		super.before_each()
		screen = HeroSelectScene.instantiate()
		add_child_autofree(screen)

	func test_lists_every_hero_in_order_and_selects_the_first():
		var names: Array = screen.hero_list.get_children().map(func(b: Button) -> String: return b.text)
		assert_eq(names, ["Hustler", "Tamer"])
		assert_eq(screen.selected_hero_id, "hustler")
		assert_true((screen.hero_buttons["hustler"] as Button).button_pressed)
		assert_false((screen.hero_buttons["tamer"] as Button).button_pressed)
		assert_eq(screen.title_label.text, "Choose a Hero")
		assert_eq(screen.begin_button.text, "Begin Run")
		assert_false(screen.begin_button.disabled)

	func test_details_show_name_stats_and_starting_deck():
		assert_eq(screen.name_label.text, "Hustler")
		assert_eq(screen.stats_label.text, "Reputation 10 · Jade 10 · Opening hand 3")
		assert_eq(screen.deck_label.text, "Starting deck (7 cards)\nBarley Tea ×3\nStone Stacking ×3\nBarker ×1")
		assert_false(screen.description_label.text.is_empty(), "the hero description is localized")

	func test_picking_tamer_updates_the_details():
		(screen.hero_buttons["tamer"] as Button).button_pressed = true
		assert_eq(screen.selected_hero_id, "tamer")
		assert_false((screen.hero_buttons["hustler"] as Button).button_pressed, "one hero at a time")
		assert_eq(screen.name_label.text, "Tamer")
		assert_eq(screen.stats_label.text, "Reputation 10 · Jade 8 · Opening hand 3")
		assert_eq(screen.deck_label.text,
			"Starting deck (8 cards)\nBarley Tea ×3\nStone Stacking ×3\nRoof Raising ×1\nBeast Call ×1")
		assert_true(screen.hero_cards_label.text.contains("Beast Call"), "lists the Tamer's shop cards")

	func test_summary_helpers_read_the_hero_data():
		var tamer: HeroDefinition = ContentRegistry.get_definition("heroes", "tamer")
		assert_eq(HeroSelectScreen.deck_size(tamer), 8)
		assert_eq(HeroSelectScreen.hero_card_names("hustler"), [
			"Festival Drum", "Hotpot", "Oden", "Portraits", "Sushi", "Unagi",
			"Beckoning Cat", "Fireworks", "Red Envelope", "Vine Basket",
		] as Array[String])
		assert_true(HeroSelectScreen.hero_card_names("").is_empty())

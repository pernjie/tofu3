# test/integration/test_shop_hero_pools.gd
extends "res://test/helpers/test_base.gd"

## Hero shop pools (ShopSystem.is_in_hero_pool): a hero's shop offers neutral cards
## (hero_id "") and its own, never another hero's. Also pins the Slice 1 tags
## (docs/archetypes-and-themes.md, draft pool mapping) and checks each pool can fill a shop.

const HUSTLER_CARDS: Array[String] = [
	"festival_drum", "hotpot", "oden", "portraits", "sushi", "unagi",
	"beckoning_cat", "fireworks", "red_envelope", "vine_basket",
]
const TAMER_CARDS: Array[String] = [
	"footbath", "mooncakes", "paper_boats", "pickles", "red_bean", "smelly_tofu", "spicy_skewers",
	"teahouse", "zen_garden", "blacksmith", "ghost_stories", "paper_offerings", "parade_deck",
	"pufferfish", "silk_market", "sumo_ring", "candied_fruit", "mochi", "moon_terrace",
	"shadow_puppets", "spirit_medium",
	"midnight_bell", "parade_offering", "parade_scroll", "weavers_shuttle", "beast_call",
]
## Rerolls per hero when sampling offerings (each reroll draws 3 stalls + 1 extra).
const SAMPLE_REROLLS: int = 150

var _saved_run


func before_each():
	super.before_each()
	_saved_run = GameManager.current_run
	GameRng.seed_run(2024)


func after_each():
	GameManager.current_run = _saved_run
	super.after_each()


func _start(hero_id: String) -> void:
	GameManager.current_run = GameManager.RunState.new(
		ContentRegistry.get_definition("runs", "standard_run"), ContentRegistry.get_definition("heroes", hero_id))
	GameManager.current_run.deck = []


func _sample_offered_ids(hero_id: String) -> Dictionary:
	## Card ids seen across many rerolls of one shop (ids -> true).
	_start(hero_id)
	var shop := ShopSystem.new()
	shop.setup(hero_id)
	var seen := {}
	for i in SAMPLE_REROLLS:
		for offering: ShopOffering in shop.get_offerings():
			if offering and not offering.is_enhancement():
				seen[offering.card.definition.id] = true
		shop._reroll_count = 0  # keep rerolls at 1 Jade
		GameManager.tokens = 100
		assert_true(shop.reroll(), "reroll %d" % i)
	return seen


func _shopable_cards() -> Array[CardDefinition]:
	var cards: Array[CardDefinition] = []
	for type in ["stalls", "spells", "relics"]:
		for def in ContentRegistry.get_all_of_type(type):
			if (def as CardDefinition).shopable:
				cards.append(def as CardDefinition)
	return cards


func test_pool_rule():
	assert_true(ShopSystem.is_in_hero_pool("", "hustler"), "neutral is shared")
	assert_true(ShopSystem.is_in_hero_pool("hustler", "hustler"), "own cards")
	assert_false(ShopSystem.is_in_hero_pool("tamer", "hustler"), "never another hero's")
	assert_false(ShopSystem.is_in_hero_pool("hustler", "tamer"))


func test_slice_1_hero_tags():
	for card_def in _shopable_cards():
		var expected := "hustler" if card_def.id in HUSTLER_CARDS else ("tamer" if card_def.id in TAMER_CARDS else "")
		assert_eq(card_def.hero_id, expected, "%s hero_id" % card_def.id)
	for id: String in ["barley_tea", "stone_stacking", "roof_raising"]:
		assert_eq(ContentRegistry.get_card_definition(id).hero_id, "", "starter %s stays neutral" % id)


func test_get_hero_cards_lists_only_that_heros_cards():
	var hustler: Array = ShopSystem.get_hero_cards("hustler").map(func(d: CardDefinition) -> String: return d.id)
	var tamer: Array = ShopSystem.get_hero_cards("tamer").map(func(d: CardDefinition) -> String: return d.id)
	hustler.sort()
	tamer.sort()
	var expected_hustler: Array = HUSTLER_CARDS.duplicate()
	var expected_tamer: Array = TAMER_CARDS.duplicate()
	expected_hustler.sort()
	expected_tamer.sort()
	assert_eq(hustler, expected_hustler)
	assert_eq(tamer, expected_tamer)


func test_built_pools_hold_neutral_and_own_cards_only():
	for hero_id: String in ["hustler", "tamer"]:
		var shop := ShopSystem.new()
		_start(hero_id)
		shop.setup(hero_id)
		var pool: Array = shop._stall_pool + shop._spell_pool + shop._relic_pool
		var ids: Array = pool.map(func(d: CardDefinition) -> String: return d.id)
		for card_def in _shopable_cards():
			var expected := ShopSystem.is_in_hero_pool(card_def.hero_id, hero_id)
			assert_eq(card_def.id in ids, expected, "%s pool has %s (hero_id '%s')" % [hero_id, card_def.id, card_def.hero_id])


func test_tamer_cards_never_appear_in_the_hustler_shop():
	var seen := _sample_offered_ids("hustler")
	for id: String in TAMER_CARDS:
		assert_false(seen.has(id), "Hustler shop offered Tamer card %s" % id)
	assert_true(seen.has("unagi") or seen.has("vine_basket"), "Hustler cards do appear")


func test_hustler_cards_never_appear_in_the_tamer_shop():
	var seen := _sample_offered_ids("tamer")
	for id: String in HUSTLER_CARDS:
		assert_false(seen.has(id), "Tamer shop offered Hustler card %s" % id)
	assert_true(TAMER_CARDS.any(func(id: String) -> bool: return seen.has(id)), "Tamer cards do appear")


func test_neutral_cards_appear_in_both_shops():
	var hustler := _sample_offered_ids("hustler")
	var tamer := _sample_offered_ids("tamer")
	var neutral := _shopable_cards().filter(func(d: CardDefinition) -> bool: return d.hero_id.is_empty())
	assert_false(neutral.is_empty(), "there are neutral shop cards")
	for card_def: CardDefinition in neutral:
		assert_true(hustler.has(card_def.id), "neutral %s in the Hustler shop" % card_def.id)
		assert_true(tamer.has(card_def.id), "neutral %s in the Tamer shop" % card_def.id)


func test_every_hero_pool_can_fill_a_shop():
	## Pool health (the errors of tools/validate_data.py "pools"; a missing common Food or Joy
	## stall is only its warning): 3 stall offers, a Food and a Joy stall
	## (ShopSystem._ensure_need_coverage swaps one in), every stall rarity stocked, spells and
	## relics to offer.
	for hero in RunProgression.get_selectable_heroes():
		var shop := ShopSystem.new()
		_start(hero.id)
		shop.setup(hero.id)
		assert_gte(shop._stall_pool.size(), ShopSystem.NUM_STALL_OFFERINGS, "%s stalls" % hero.id)
		for rarity: String in ["common", "rare", "epic"]:
			assert_true(shop._stall_pool.any(func(d: CardDefinition) -> bool: return d.rarity == rarity),
				"%s has %s stalls" % [hero.id, rarity])
		for need: String in ["food", "joy"]:
			assert_true(shop._stall_pool.any(func(d: CardDefinition) -> bool:
				return (d as StallDefinition).need_type == need),
				"%s has a %s stall" % [hero.id, need])
		assert_false(shop._spell_pool.is_empty(), "%s spells" % hero.id)
		assert_false(shop._relic_pool.is_empty(), "%s relics" % hero.id)
		for offering in shop.get_offerings().slice(0, ShopSystem.NUM_STALL_OFFERINGS):
			assert_not_null(offering, "%s fills every stall slot" % hero.id)

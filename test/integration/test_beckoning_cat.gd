# test/integration/test_beckoning_cat.gd
extends "res://test/helpers/test_base.gd"

## Beckoning Cat (Hustler Rare relic): "Guests arrive with +1 Coin (not Summons)." One global on_spawn
## skill (beckoning_cat_arrive_coins) on generic blocks, no engine code naming the relic:
##   - trigger: on_spawn ("When ... arrives"), fired by TriggerSystem on EventBus.guest_spawned
##     for every guest that enters the street, global so the relic sees all of them
##   - condition: guest_flag_check is_mythical_beast, invert (Beasts do not count as
##     guests, as for Red Envelope; Beasts carry 0 Coins and never pay Fees)
##   - condition: guest_flag_check is_summoned, invert (summons don't count; Pern Jie,
##     2026-12-28). GuestInstance.summoned is set by BoardSystem.summon_guest and
##     summon_guest_with_overrides: Lantern copies, Cat Lady's Cat, Monkey King clones,
##     Beast Call and debug spawns
##   - effect: give_money {coins} (default 1) to the arriving guest
## Who gets the Coin: guests Arriving from the night's queue, i.e. wave guests (TurnSystem
## GUEST_SPAWN), bosses, and a queued guest Red Bean pulls in early
## (spawn_next_from_queue -> BoardSystem.arrive_next_from_queue, not a summon).
## Not retroactive: guests already on the street when the relic is placed keep their Coins.
## Two Beckoning Cats stack (+1 each): the shop never filters relics already owned.

const RELIC_ID: String = "beckoning_cat"
const SKILL_ID: String = "beckoning_cat_arrive_coins"
const TEXT: String = "Guests arrive with +1 Coin (not Summons)."
const HeroSelectScreen = preload("res://src/ui/screens/hero_select/hero_select_screen.gd")


class TestBeckoningCatData:
	extends "res://test/helpers/test_base.gd"

	var _saved_run

	func before_each():
		super.before_each()
		_saved_run = GameManager.current_run

	func after_each():
		GameManager.current_run = _saved_run
		super.after_each()

	func test_relic_definition():
		var def := ContentRegistry.get_definition("relics", RELIC_ID) as RelicDefinition
		assert_not_null(def, "beckoning_cat is loaded")
		assert_eq(def.card_type, "relic")
		assert_eq(def.hero_id, "hustler")
		assert_eq(def.rarity, "rare", "moved to Rare (Pern Jie, 2026-12-28)")
		assert_eq(def.get_price(), BaseDefinition.RARITY_PRICES["rare"], "Rare price")
		assert_true(def.shopable)
		assert_eq(def.get_display_name(), "Beckoning Cat")
		assert_eq(def.skill_data.map(func(e: Dictionary) -> String: return e.skill_id), [SKILL_ID])

	func test_card_text():
		var def := ContentRegistry.get_definition("relics", RELIC_ID) as RelicDefinition
		assert_eq(def.get_description(), TEXT)

	func test_skill_is_a_global_on_spawn_relic_skill():
		var skill := ContentRegistry.get_definition("skills", SKILL_ID) as SkillDefinition
		assert_eq(skill.trigger_type, "on_spawn", "Arrive")
		assert_true(skill.global, "fires for any guest's Arrive, not only the relic's own")
		assert_has(skill.owner_types, "relic")
		assert_eq(int(skill.get_parameter_default("coins")), 1, "+1 Coin (Pern Jie, 2026-12-28)")
		assert_eq(skill.conditions.size(), 2)
		var flags: Array = []
		for condition: Dictionary in skill.conditions:
			assert_eq(condition.get("type"), "guest_flag_check")
			assert_eq(condition.get("target"), "guest")
			assert_true(condition.get("invert"), "%s excluded" % condition.get("flag"))
			flags.append(condition.get("flag"))
		assert_eq(flags, ["is_mythical_beast", "is_summoned"], "not a Beast, not summoned")
		assert_eq(skill.effects.size(), 1)
		var effect: Dictionary = skill.effects[0]
		assert_eq(effect.get("type"), "give_money")
		assert_eq(effect.get("target"), "guest")
		assert_eq(effect.get("amount"), "{coins}")

	func test_in_the_hustler_rare_relic_pool_only():
		for hero_id: String in ["hustler", "tamer"]:
			GameManager.current_run = GameManager.RunState.new(
				ContentRegistry.get_definition("runs", "standard_run"),
				ContentRegistry.get_definition("heroes", hero_id))
			GameManager.current_run.deck = []
			var shop := ShopSystem.new()
			shop.setup(hero_id)
			var relic_ids: Array = shop._relic_pool.map(func(d: CardDefinition) -> String: return d.id)
			var stall_and_spell_ids: Array = (shop._stall_pool + shop._spell_pool).map(
				func(d: CardDefinition) -> String: return d.id)
			assert_eq(RELIC_ID in relic_ids, hero_id == "hustler",
				"%s relic pool has Beckoning Cat: %s" % [hero_id, hero_id == "hustler"])
			assert_false(RELIC_ID in stall_and_spell_ids, "only in the relic pool")
			var rare_relics: Array = shop._relic_pool.filter(
				func(d: CardDefinition) -> bool: return d.rarity == "rare") \
				.map(func(d: CardDefinition) -> String: return d.id)
			assert_eq(RELIC_ID in rare_relics, hero_id == "hustler", "%s Rare relics" % hero_id)
			var common_relics: Array = shop._relic_pool.filter(
				func(d: CardDefinition) -> bool: return d.rarity == "common") \
				.map(func(d: CardDefinition) -> String: return d.id)
			assert_false(RELIC_ID in common_relics, "not Common")

	func test_listed_as_a_hustler_card():
		var ids: Array = ShopSystem.get_hero_cards("hustler").map(func(d: CardDefinition) -> String: return d.id)
		assert_has(ids, RELIC_ID)
		var tamer_ids: Array = ShopSystem.get_hero_cards("tamer").map(func(d: CardDefinition) -> String: return d.id)
		assert_does_not_have(tamer_ids, RELIC_ID)
		assert_has(HeroSelectScreen.hero_card_names("hustler"), "Beckoning Cat")
		assert_does_not_have(HeroSelectScreen.hero_card_names("tamer"), "Beckoning Cat")


class TestArriveCoins:
	## The relic on a hand-built street. Queued guests Arrive through
	## BoardSystem.arrive_next_from_queue (the early-arrival path Red Bean uses; the wave
	## path is in TestBeckoningCatTurns), summons through summon_guest /
	## summon_guest_with_overrides. All emit EventBus.guest_spawned, so on_spawn reaches the
	## relic through TriggerSystem's real signal handler.
	extends "res://test/helpers/test_base.gd"

	var relic: RelicInstance

	func base_coins(guest_id: String) -> int:
		return (ContentRegistry.get_definition("guests", guest_id) as GuestDefinition).base_money

	func before_each():
		super.before_each()
		BoardSystem.guest_queue.clear()
		relic = create_relic(RELIC_ID)
		register_relic(relic, Vector2i(6, 1))

	func after_each():
		BoardSystem.guest_queue.clear()
		super.after_each()

	func _queue(guest_id: String) -> void:
		BoardSystem.guest_queue.append(ContentRegistry.get_definition("guests", guest_id))

	func _arrive(guest_id: String) -> GuestInstance:
		## A queued guest Arrives (pushed to the front so it is the next one out).
		BoardSystem.guest_queue.push_front(ContentRegistry.get_definition("guests", guest_id))
		return BoardSystem.arrive_next_from_queue()

	func _summon(guest_id: String) -> GuestInstance:
		return BoardSystem.summon_guest(ContentRegistry.get_definition("guests", guest_id))

	func _arrivals_since(before: Array) -> Array:
		return BoardSystem.active_guests.filter(func(g: GuestInstance) -> bool: return g not in before)

	func _remove_relic() -> void:
		BoardSystem.relics.clear()
		TriggerSystem.unregister_entity_skills(relic)

	# --- Queued guests -------------------------------------------------------------

	func test_a_guest_arrives_with_one_coin_more():
		for guest_id: String in ["hungry_traveler", "peddler", "noble", "pilgrim"]:
			var guest := _arrive(guest_id)
			assert_false(guest.is_summoned())
			assert_eq(guest.current_money, base_coins(guest_id) + 1, "%s Arrives with +1 Coin" % guest_id)

	func test_a_zero_coin_queued_cat_arrives_with_one_coin():
		var cat := _arrive("cat")
		assert_eq(base_coins("cat"), 0)
		assert_eq(cat.current_money, 1, "a Cat from the queue is a guest Arriving")

	func test_a_boss_from_the_queue_is_a_guest_and_gets_the_coin():
		var boss := _arrive("monkey_king")
		assert_true(boss.is_boss())
		assert_eq(boss.current_money, base_coins("monkey_king") + 1)

	func test_no_bonus_without_the_relic():
		_remove_relic()
		var guest := _arrive("hungry_traveler")
		assert_eq(guest.current_money, base_coins("hungry_traveler"))

	func test_not_retroactive_for_guests_already_on_the_street():
		_remove_relic()
		var early := _arrive("hungry_traveler")
		register_relic(create_relic(RELIC_ID), Vector2i(5, 1))
		var late := _arrive("hungry_traveler")
		assert_eq(early.current_money, base_coins("hungry_traveler"), "arrived before the relic")
		assert_eq(late.current_money, base_coins("hungry_traveler") + 1)

	func test_only_the_arriving_guest_gets_the_coin():
		var first := _arrive("hungry_traveler")
		var second := _arrive("peddler")
		assert_eq(first.current_money, base_coins("hungry_traveler") + 1, "unchanged by the next Arrive")
		assert_eq(second.current_money, base_coins("peddler") + 1)

	func test_the_definition_is_untouched():
		var guest := _arrive("hungry_traveler")
		assert_eq((guest.definition as GuestDefinition).base_money, base_coins("hungry_traveler"),
			"only the instance's Coins grow")
		assert_eq(guest.current_money, guest.definition.base_money + 1)

	# --- Red Bean: a queued guest pulled in early ------------------------------------

	func test_red_bean_early_arrival_gets_the_coin():
		# Red Bean's Restock (spawn_next_from_queue) pops the next queued guest: that is the
		# wave guest Arriving early, not a summon, so it counts.
		var red_bean := BoardSystem.deploy_stall(
			ContentRegistry.get_definition("stalls", "red_bean"), Vector2i(2, 1))
		_queue("hungry_traveler")
		_queue("peddler")
		EventBus.stall_restocked.emit(red_bean)

		assert_eq(BoardSystem.active_guests.size(), 1, "Red Bean pulled one queued guest")
		var pulled: GuestInstance = BoardSystem.active_guests[0]
		assert_eq(pulled.definition.id, "hungry_traveler", "the next in the queue")
		assert_false(pulled.is_summoned(), "a queued guest, not a summon")
		assert_true(pulled.has_status("bewitched"), "still Arrives Bewitched")
		assert_eq(pulled.current_money, base_coins("hungry_traveler") + 1)
		assert_eq(BoardSystem.guest_queue.size(), 1, "popped from the queue")

	# --- Beasts --------------------------------------------------------------------

	func test_beasts_get_nothing():
		for beast_id: String in ["kappa", "tanuki", "baku", "qilin"]:
			var queued := _arrive(beast_id)
			assert_true(queued.is_mythical_beast())
			assert_eq(queued.current_money, base_coins(beast_id), "%s is a Beast, not a guest" % beast_id)
			var called := _summon(beast_id)  # Beast Call / summon_beast_choice path
			assert_eq(called.current_money, base_coins(beast_id), "a summoned %s neither" % beast_id)

	func test_a_beast_and_parade_offering_still_get_their_encounters():
		register_relic(create_relic("parade_offering"), Vector2i(5, 1))
		var beast := _arrive("baku")
		var base_interact: int = (beast.definition as GuestDefinition).base_needs.get("interact", 0)
		assert_eq(int(beast.current_needs.get("interact", 0)), base_interact + 2, "Parade Offering still fires")
		assert_eq(beast.current_money, 0, "Beckoning Cat skips the Beast")

	# --- Summoned and copied guests don't count ------------------------------------------

	func test_a_summoned_guest_gets_nothing():
		for guest_id: String in ["hungry_traveler", "cat", "monkey_king"]:
			var guest := _summon(guest_id)
			assert_true(guest.is_summoned())
			assert_eq(guest.current_money, base_coins(guest_id), "summoned %s: no Coin" % guest_id)

	func test_lantern_copies_keep_one_coin():
		_queue("hungry_traveler")
		var before: Array = BoardSystem.active_guests.duplicate()
		var bearer := _arrive("lantern_bearer")
		var copies: Array = _arrivals_since(before).filter(func(g: GuestInstance) -> bool: return g != bearer)
		assert_eq(copies.size(), 2, "Lantern Bearer summons 2 copies")
		assert_eq(bearer.current_money, base_coins("lantern_bearer") + 1, "the Bearer is a queued guest")
		for copy: GuestInstance in copies:
			assert_eq(copy.definition.id, "hungry_traveler")
			assert_true(copy.is_summoned())
			assert_eq(copy.current_money, 1, "a 1-Coin copy stays at 1")

	func test_cat_ladys_cat_gets_nothing():
		var before: Array = BoardSystem.active_guests.duplicate()
		var lady := _arrive("cat_lady")
		var arrivals := _arrivals_since(before)
		assert_eq(arrivals.size(), 2, "Cat Lady and her Cat")
		var cat: GuestInstance = arrivals.filter(func(g: GuestInstance) -> bool: return g != lady)[0]
		assert_eq(cat.definition.id, "cat")
		assert_true(cat.is_summoned())
		assert_eq(lady.current_money, base_coins("cat_lady") + 1)
		assert_eq(cat.current_money, base_coins("cat"), "the summoned Cat keeps 0 Coins")

	func test_monkey_king_clone_copies_current_coins_only():
		# clone_self copies the original's current Coins (its own +1 included, minus what
		# it spent); the clone is a summon, so it gets nothing more on its Arrive.
		var king := _arrive("monkey_king")
		assert_eq(king.current_money, base_coins("monkey_king") + 1)
		king.current_money = 5  # e.g. after paying some Fees
		var before: Array = BoardSystem.active_guests.duplicate()
		fire_for("on_need_fulfilled", TriggerContext.create("on_need_fulfilled") \
			.with_guest(king).with_source(king), [king])
		var clones := _arrivals_since(before)
		assert_eq(clones.size(), 1, "one clone")
		assert_true(clones[0].is_summoned())
		assert_eq(clones[0].current_money, 5, "5 copied, no Coin for the clone")
		assert_eq(king.current_money, 5, "the original is not paid again")

	# --- Stacking --------------------------------------------------------------------

	func test_two_beckoning_cats_stack():
		register_relic(create_relic(RELIC_ID), Vector2i(5, 1))
		var guest := _arrive("hungry_traveler")
		assert_eq(guest.current_money, base_coins("hungry_traveler") + 2, "+1 per Beckoning Cat")
		var beast := _arrive("kappa")
		assert_eq(beast.current_money, 0, "still nothing for Beasts")
		var summoned := _summon("hungry_traveler")
		assert_eq(summoned.current_money, base_coins("hungry_traveler"), "still nothing for summons")

	func test_two_beckoning_cats_on_lantern_copies():
		register_relic(create_relic(RELIC_ID), Vector2i(5, 1))
		_queue("hungry_traveler")
		var before: Array = BoardSystem.active_guests.duplicate()
		var bearer := _arrive("lantern_bearer")
		assert_eq(bearer.current_money, base_coins("lantern_bearer") + 2)
		for copy: GuestInstance in _arrivals_since(before).filter(func(g: GuestInstance) -> bool: return g != bearer):
			assert_eq(copy.current_money, 1, "copies stay at 1 with any number of Beckoning Cats")

	func test_coins_parameter_override():
		relic.skill_instances[0].parameter_overrides["coins"] = 3
		var guest := _arrive("hungry_traveler")
		assert_eq(guest.current_money, base_coins("hungry_traveler") + 3)


class TestBeckoningCatTurns:
	## Through the real TurnSystem: guests spawn in GUEST_SPAWN at the end of each turn.
	extends "res://test/helpers/turn_test_base.gd"

	var spawned: Array = []  # [guest, Coins right after Arrive]

	func base_coins(guest_id: String) -> int:
		return (ContentRegistry.get_definition("guests", guest_id) as GuestDefinition).base_money

	func before_each():
		super.before_each()
		spawned.clear()
		# Connected after TriggerSystem, so the relic has already run.
		EventBus.guest_spawned.connect(_on_guest_spawned)

	func after_each():
		EventBus.guest_spawned.disconnect(_on_guest_spawned)
		await super.after_each()

	func _on_guest_spawned(guest) -> void:
		spawned.append([guest, guest.current_money])

	func _coins_of(guest_id: String) -> Array:
		return spawned.filter(func(e: Array) -> bool: return e[0].definition.id == guest_id) \
			.map(func(e: Array) -> int: return e[1])

	func test_wave_guests_arrive_with_one_coin_more():
		setup_custom_queue(["hungry_traveler", "peddler"])
		register_relic(create_relic(RELIC_ID), slot_behind_path(6))
		await run_level()

		assert_eq(_coins_of("hungry_traveler"), [base_coins("hungry_traveler") + 1])
		assert_eq(_coins_of("peddler"), [base_coins("peddler") + 1])
		# The checker snapshots Coins on guest_spawned after the relic ran, so strict
		# money stays on: Beckoning Cat gives Coins at Arrive, never later.
		assert_no_violations()

	func test_wave_guests_without_the_relic():
		setup_custom_queue(["hungry_traveler", "peddler"])
		await run_level()

		assert_eq(_coins_of("hungry_traveler"), [base_coins("hungry_traveler")])
		assert_eq(_coins_of("peddler"), [base_coins("peddler")])
		assert_no_violations()

	func test_wave_boss_arrives_with_one_coin_more():
		setup_custom_queue(["hungry_traveler", "monkey_king"])
		register_relic(create_relic(RELIC_ID), slot_behind_path(6))
		await play_turns(2)

		assert_eq(_coins_of("monkey_king").slice(0, 1), [base_coins("monkey_king") + 1],
			"the wave boss is a guest: %s" % [spawned])
		assert_false(spawned.filter(func(e: Array) -> bool: return e[0].definition.id == "monkey_king")[0][0] \
			.is_summoned())
		assert_no_violations()

	func test_wave_lantern_bearer_gets_the_coin_its_copies_do_not():
		setup_custom_queue(["lantern_bearer", "hungry_traveler"])
		register_relic(create_relic(RELIC_ID), slot_behind_path(6))
		await play_turns(2)

		assert_eq(_coins_of("lantern_bearer"), [base_coins("lantern_bearer") + 1])
		var copies: Array = spawned.filter(func(e: Array) -> bool: return e[0].is_summoned())
		assert_eq(copies.size(), 2, "two Lantern copies: %s" % [spawned])
		for entry: Array in copies:
			assert_eq(entry[0].definition.id, "hungry_traveler")
			assert_eq(entry[1], 1, "a 1-Coin Lantern copy stays at 1")
		var wave: Array = spawned.filter(func(e: Array) -> bool:
			return e[0].definition.id == "hungry_traveler" and not e[0].is_summoned())
		assert_eq(wave.size(), 1, "the queued Hungry Traveler Arrives on turn 2")
		assert_eq(wave[0][1], base_coins("hungry_traveler") + 1)
		assert_no_violations()

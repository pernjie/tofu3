# test/integration/test_festival_drum.gd
extends "res://test/helpers/test_base.gd"

## Festival Drum (Hustler Rare Service Joy stall): Free · Fulfillment 1 · Capacity 1 · 2 turns.
## "Serve: Other guests within 1 tile gain +1/+2/+3 Coins." (festival_drum_area_coins:
## on_serve, give_money with the shared area target "adjacent_guests"; no engine code
## names the stall). Replaced the backlog Lion Dance (Pern Jie, 2026-12-28).
##
## The area (SkillEffect.resolve_area_guests, the shared AreaOfEffect rule): every board
## cell within grid radius "range" of the drum's own slot (Board.is_in_range), so range 1
## is the 3 walkway tiles in front of it (the guests at the drum and in front of its
## neighbouring stalls) and, on a multi-lane street, the 3 walkway tiles of the next lane
## behind it. Guests inside a stall stand on its walkway tile, so they count. Skipped: the served guest (by identity,
## exclude_guest), Beasts (include_beasts false), guests leaving this sweep. Summoned
## guests (Lantern copies, Cat Lady's Cat) do count.

const STALL_ID: String = "festival_drum"
const SKILL_ID: String = "festival_drum_area_coins"
const HeroSelectScreen = preload("res://src/ui/screens/hero_select/hero_select_screen.gd")


class TestFestivalDrumData:
	extends "res://test/helpers/test_base.gd"

	var _saved_run

	func before_each():
		super.before_each()
		_saved_run = GameManager.current_run

	func after_each():
		GameManager.current_run = _saved_run
		super.after_each()

	func _def() -> StallDefinition:
		return ContentRegistry.get_definition("stalls", STALL_ID) as StallDefinition

	func test_tier_stats():
		var def := _def()
		assert_not_null(def, "festival_drum is loaded")
		assert_eq(def.card_type, "stall")
		assert_eq(def.hero_id, "hustler")
		assert_eq(def.rarity, "rare")
		assert_eq(def.get_price(), BaseDefinition.RARITY_PRICES["rare"], "Rare price")
		assert_true(def.shopable)
		assert_eq(def.operation_model, "service")
		assert_eq(def.need_type, "joy")
		assert_eq(def.tiers.size(), 3)
		for i in 3:
			var tier: StallTierData = def.tiers[i]
			assert_eq(tier.tier, i + 1)
			assert_eq(tier.cost_to_guest, 0, "T%d Free" % (i + 1))
			assert_eq(tier.fulfillment, 1, "T%d Fulfillment 1" % (i + 1))
			assert_eq(tier.capacity, 1, "T%d Capacity 1" % (i + 1))
			assert_eq(tier.service_duration, 2, "T%d 2 turns" % (i + 1))
			assert_eq(tier.skill_data.size(), 1)
			assert_eq(tier.skill_data[0].skill_id, SKILL_ID)
			assert_eq(int(tier.skill_data[0].parameters.coins), i + 1, "T%d +%d Coins" % [i + 1, i + 1])
			assert_false(tier.skill_data[0].parameters.has("range"), "range comes from the skill")

	func test_card_text():
		var def := _def()
		assert_eq(def.get_display_name(), "Festival Drum")
		assert_eq(def.get_tier_description(def.tiers[0]), "Serve: Give other guests within 1 tile +1 Coin.")
		assert_eq(def.get_tier_description(def.tiers[1]), "Serve: Give other guests within 1 tile +2 Coins.")
		assert_eq(def.get_tier_description(def.tiers[2]), "Serve: Give other guests within 1 tile +3 Coins.")
		assert_eq(def.get_description(), "Serve: Give other guests within 1 tile +1 Coin.", "the printed tier")

	func test_card_text_follows_a_bigger_range():
		var skill := ContentRegistry.get_definition("skills", SKILL_ID) as SkillDefinition
		assert_eq(skill.format_description({"coins": 2, "range": 2}),
			"Serve: Give other guests within 2 tiles +2 Coins.")

	func test_skill_is_a_generic_area_give_money():
		var skill := ContentRegistry.get_definition("skills", SKILL_ID) as SkillDefinition
		assert_eq(skill.trigger_type, "on_serve", "Serve")
		assert_false(skill.global, "only its own serves")
		assert_eq(skill.owner_types, ["stall"] as Array[String])
		assert_eq(int(skill.get_parameter_default("coins")), 1)
		assert_eq(int(skill.get_parameter_default("range")), 1,
			"range is a skill parameter, read through SkillEffect.resolve_area_range")
		assert_eq(skill.conditions.size(), 0)
		assert_eq(skill.effects.size(), 1)
		var effect: Dictionary = skill.effects[0]
		assert_eq(effect.get("type"), "give_money")
		assert_eq(effect.get("target"), SkillEffect.AREA_TARGET)
		assert_eq(effect.get("amount"), "{coins}")
		assert_eq(effect.get("range"), "{range}")
		assert_true(effect.get("exclude_guest"), "other guests")
		assert_false(effect.get("include_beasts"), "Beasts are not guests")

	func test_upgrades_keep_fulfillment_1_and_raise_the_coins():
		var stall := create_stall(STALL_ID)
		register_stall(stall, Vector2i(3, 1))
		var skill: SkillInstance = stall.skill_instances[0]
		assert_eq(int(skill.get_parameter("coins")), 1)
		assert_eq(int(skill.get_parameter("range")), 1)
		for expected_coins in [2, 3]:
			assert_true(stall.upgrade())
			assert_eq(stall.get_fulfillment(), 1, "Fulfillment stays 1")
			assert_eq(stall.get_cost_to_guest(), 0, "still Free")
			assert_eq(stall.get_capacity(), 1)
			assert_eq(stall.skill_instances.size(), 1)
			assert_eq(int(stall.skill_instances[0].get_parameter("coins")), expected_coins)
			assert_eq(int(stall.skill_instances[0].get_parameter("range")), 1)

	func test_in_the_hustler_rare_stall_pool_only():
		for hero_id: String in ["hustler", "tamer"]:
			GameManager.current_run = GameManager.RunState.new(
				ContentRegistry.get_definition("runs", "standard_run"),
				ContentRegistry.get_definition("heroes", hero_id))
			GameManager.current_run.deck = []
			var shop := ShopSystem.new()
			shop.setup(hero_id)
			var stall_ids: Array = shop._stall_pool.map(func(d: CardDefinition) -> String: return d.id)
			assert_eq(STALL_ID in stall_ids, hero_id == "hustler",
				"%s stall pool has Festival Drum: %s" % [hero_id, hero_id == "hustler"])
			var other_ids: Array = (shop._spell_pool + shop._relic_pool).map(
				func(d: CardDefinition) -> String: return d.id)
			assert_false(STALL_ID in other_ids, "only in the stall pool")

	func test_listed_as_a_hustler_card():
		var ids: Array = ShopSystem.get_hero_cards("hustler").map(func(d: CardDefinition) -> String: return d.id)
		assert_has(ids, STALL_ID)
		var tamer_ids: Array = ShopSystem.get_hero_cards("tamer").map(func(d: CardDefinition) -> String: return d.id)
		assert_does_not_have(tamer_ids, STALL_ID)
		assert_has(HeroSelectScreen.hero_card_names("hustler"), "Festival Drum")
		assert_does_not_have(HeroSelectScreen.hero_card_names("tamer"), "Festival Drum")


class TestAreaCoins:
	## The drum's Serve on a hand-built 2-lane street (lanes 1 and 2 open), fired through
	## TriggerSystem like TurnSystem's guest_served. Drum at slot (3, 1), so range 1 covers
	## walkway tiles (2..4, 0) in front of it and Lane 2's walkway tiles (2..4, 2) behind it
	## (row y = 2, right behind the drum's row on the hillside).
	extends "res://test/helpers/test_base.gd"

	const DRUM_SLOT := Vector2i(3, 1)

	var drum: StallInstance
	var served: GuestInstance

	func _setup_default_board() -> void:
		BoardSystem.board = Board.create(BoardDefinition.create(3), 2)

	func before_each():
		super.before_each()
		drum = create_stall(STALL_ID)
		register_stall(drum, DRUM_SLOT)
		served = _guest_at("playful_child", Vector2i(3, 0))
		served.is_in_stall = true
		served.current_stall = drum

	func _guest_at(guest_id: String, pos: Vector2i) -> GuestInstance:
		var guest := create_guest(guest_id)
		register_guest(guest, pos)
		return guest

	func _path_index(pos: Vector2i) -> int:
		return BoardSystem.board.paths[0].get_tile_index(BoardSystem.board.get_tile_at(pos))

	func _serve(stall: StallInstance = drum, guest: GuestInstance = served) -> void:
		var context = TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall).with_target(guest)
		fire_for("on_serve", context, [guest, stall])

	func _coins(guest_id: String) -> int:
		return (ContentRegistry.get_definition("guests", guest_id) as GuestDefinition).base_money

	func test_guests_within_1_tile_gain_1_coin():
		var left := _guest_at("hungry_traveler", Vector2i(2, 0))
		var right := _guest_at("pilgrim", Vector2i(4, 0))
		var same_tile := _guest_at("peddler", Vector2i(3, 0))
		_serve()
		assert_eq(left.current_money, _coins("hungry_traveler") + 1, "left neighbour tile")
		assert_eq(right.current_money, _coins("pilgrim") + 1, "right neighbour tile")
		assert_eq(same_tile.current_money, _coins("peddler") + 1, "another guest in front of the drum")

	func test_the_served_guest_gets_nothing():
		_guest_at("hungry_traveler", Vector2i(2, 0))
		_serve()
		assert_eq(served.current_money, _coins("playful_child"), "other guests only")

	func test_coins_by_tier():
		var neighbour := _guest_at("hungry_traveler", Vector2i(4, 0))
		var expected := _coins("hungry_traveler")
		for tier in [1, 2, 3]:
			if tier > 1:
				assert_true(drum.upgrade())
			_serve()
			expected += tier
			assert_eq(neighbour.current_money, expected, "T%d gives +%d" % [tier, tier])
		assert_eq(served.current_money, _coins("playful_child"))

	func test_guests_2_or_more_tiles_away_get_nothing():
		var far_left := _guest_at("hungry_traveler", Vector2i(1, 0))
		var far_right := _guest_at("hungry_traveler", Vector2i(5, 0))
		var farther := _guest_at("hungry_traveler", Vector2i(6, 0))
		var entry := _guest_at("hungry_traveler", Vector2i(0, 0))
		_serve()
		for guest in [far_left, far_right, farther, entry]:
			assert_eq(guest.current_money, _coins("hungry_traveler"), "%s is out of range" % guest.current_tile.position)

	func test_guests_on_the_walkway_behind_gain_coins():
		# Lane 2's walkway is one row up the hillside from the drum's slot row: within 1 tile.
		var behind := _guest_at("hungry_traveler", Vector2i(3, 2))
		var behind_left := _guest_at("hungry_traveler", Vector2i(2, 2))
		var behind_right := _guest_at("hungry_traveler", Vector2i(4, 2))
		var behind_far := _guest_at("hungry_traveler", Vector2i(5, 2))
		_serve()
		for guest in [behind, behind_left, behind_right]:
			assert_eq(guest.current_money, _coins("hungry_traveler") + 1, "lane 2 %s" % guest.current_tile.position)
		assert_eq(behind_far.current_money, _coins("hungry_traveler"), "(5, 2) is 2 tiles away")

	func test_a_drum_on_the_last_lane_pays_only_the_walkway_in_front():
		var drum_2 := create_stall(STALL_ID)
		register_stall(drum_2, Vector2i(3, 3))  # lane 2 (the last open lane) slot
		var lane_2_served := _guest_at("playful_child", Vector2i(3, 2))
		var lane_2_neighbour := _guest_at("hungry_traveler", Vector2i(2, 2))
		var lane_1_guest := _guest_at("hungry_traveler", Vector2i(2, 0))
		_serve(drum_2, lane_2_served)
		assert_eq(lane_2_neighbour.current_money, _coins("hungry_traveler") + 1)
		assert_eq(lane_1_guest.current_money, _coins("hungry_traveler"), "lane 1's walkway is 3 rows down")
		assert_eq(lane_2_served.current_money, _coins("playful_child"))

	func test_guests_inside_neighbouring_stalls_count():
		# Guests inside a stall stand on its walkway tile, so a guest being served next door
		# is within 1 tile of the drum like any passer-by.
		var footbath := create_stall("footbath")
		register_stall(footbath, Vector2i(4, 1))
		var bather := _guest_at("pilgrim", Vector2i(4, 0))
		bather.is_in_stall = true
		bather.current_stall = footbath
		_serve()
		assert_eq(bather.current_money, _coins("pilgrim") + 1)

	func test_beasts_get_nothing():
		var beasts: Array[GuestInstance] = []
		for beast_id: String in ["kappa", "tanuki", "baku"]:
			var beast := _guest_at(beast_id, Vector2i(2, 0))
			assert_true(beast.is_mythical_beast())
			beasts.append(beast)
		var guest := _guest_at("hungry_traveler", Vector2i(2, 0))
		_serve()
		for beast in beasts:
			assert_eq(beast.current_money, _coins(beast.definition.id), "%s is a Beast" % beast.definition.id)
		assert_eq(guest.current_money, _coins("hungry_traveler") + 1, "the guest beside them is paid")

	func test_summoned_guests_get_coins():
		var cat := BoardSystem.summon_guest(ContentRegistry.get_definition("guests", "cat"), "",
			_path_index(Vector2i(2, 0)))
		var copy := BoardSystem.summon_guest_with_overrides(
			ContentRegistry.get_definition("guests", "hungry_traveler"), "", _path_index(Vector2i(4, 0)),
			{"food": 1}, 1)  # a Lantern copy: 1 Need, 1 Coin
		assert_true(cat.is_summoned())
		assert_true(copy.is_summoned())
		assert_eq(cat.current_tile.position, Vector2i(2, 0))
		assert_eq(copy.current_tile.position, Vector2i(4, 0))
		_serve()
		assert_eq(cat.current_money, 1, "Cat Lady's Cat: 0 -> 1")
		assert_eq(copy.current_money, 2, "Lantern copy: 1 -> 2")

	func test_cat_ladys_cat_through_her_arrive():
		var lady := create_guest("cat_lady")
		var before: Array = BoardSystem.active_guests.duplicate()
		BoardSystem.spawn_guest(lady.definition, "", _path_index(Vector2i(4, 0)))
		var arrived: Array = BoardSystem.active_guests.filter(func(g: GuestInstance) -> bool: return g not in before)
		assert_eq(arrived.size(), 1)
		var cat_lady: GuestInstance = arrived[0]
		EventBus.guest_spawned.emit(cat_lady)  # Arrive: Summon a Cat
		var cats: Array = BoardSystem.active_guests.filter(
			func(g: GuestInstance) -> bool: return g.definition.id == "cat")
		assert_eq(cats.size(), 1, "Cat Lady summoned her Cat")
		var cat: GuestInstance = cats[0]
		assert_true(cat.is_summoned())
		var in_range: bool = BoardSystem.board.is_in_range(DRUM_SLOT, cat.current_tile.position, 1)
		_serve()
		assert_eq(cat_lady.current_money, _coins("cat_lady") + 1)
		assert_eq(cat.current_money, 1 if in_range else 0, "the summoned Cat at %s" % cat.current_tile.position)

	func test_guests_leaving_this_sweep_get_nothing():
		var ascending := _guest_at("hungry_traveler", Vector2i(2, 0))
		ascending.is_exiting = true
		_serve()
		assert_eq(ascending.current_money, _coins("hungry_traveler"))

	func test_a_range_override_reaches_further():
		## Range is a plain skill parameter, so anything that raises it (an override here;
		## Conch's range bonus through AreaOfEffect.get_range, test_conch.gd) widens the area
		## with no special case.
		var two_away := _guest_at("hungry_traveler", Vector2i(1, 0))
		var three_away := _guest_at("hungry_traveler", Vector2i(6, 0))
		drum.skill_instances[0].parameter_overrides["range"] = 2
		_serve()
		assert_eq(two_away.current_money, _coins("hungry_traveler") + 1, "range 2 reaches (1, 0)")
		assert_eq(three_away.current_money, _coins("hungry_traveler"), "still not (6, 0)")

	func test_no_other_guests_is_harmless():
		_serve()
		assert_eq(served.current_money, _coins("playful_child"))


class TestFestivalDrumTurns:
	## Through the real TurnSystem on the Act 1 street (1 lane). Guests spawn at route
	## index 0 one a turn and walk 1 tile a turn. A Coin ledger checks every Festival Drum
	## serve: each other non-Beast guest within 1 tile of the drum's slot gains
	## exactly the tier's Coins, everyone else (the served guest included) gains nothing.
	## Only Free stalls are placed and no Beasts walk, so Coins move only on drum serves.
	extends "res://test/helpers/turn_test_base.gd"

	var drum: StallInstance = null
	var served: Array = []  # [{guest, stall, money_after}] per serve
	var drum_serves: int = 0
	var paid: Array = []  # [guest id, Coins gained] per paid guest, per drum serve
	var ledger_errors: Array[String] = []
	var fulfilled: Dictionary = {}  # need_type -> total fulfilled at the drum
	var spawn_money: Array = []  # Coins to give each spawned guest, in spawn order
	var _last_money: Dictionary = {}  # GuestInstance -> Coins at the last check

	func before_each():
		super.before_each()
		drum = null
		served.clear()
		paid.clear()
		ledger_errors.clear()
		fulfilled.clear()
		spawn_money.clear()
		_last_money.clear()
		drum_serves = 0
		checker.strict_guest_money = false  # the drum grows other guests' Coins by design
		EventBus.guest_spawned.connect(_on_spawned)
		EventBus.guest_served.connect(_on_served)
		EventBus.guest_need_fulfilled.connect(_on_need_fulfilled)

	func after_each():
		EventBus.guest_spawned.disconnect(_on_spawned)
		EventBus.guest_served.disconnect(_on_served)
		EventBus.guest_need_fulfilled.disconnect(_on_need_fulfilled)
		await super.after_each()

	func _on_spawned(guest) -> void:
		if not spawn_money.is_empty():
			guest.current_money = spawn_money.pop_front()
		_last_money[guest] = guest.current_money

	func _on_need_fulfilled(_guest, need_type, amount, source = null) -> void:
		if drum and source == drum:
			fulfilled[need_type] = fulfilled.get(need_type, 0) + amount

	func _on_served(guest, stall, _need_type) -> void:
		# Connected after TriggerSystem, so the drum's Serve skill has already run.
		served.append({"guest": guest.definition.id, "stall": stall.definition.id, "money_after": guest.current_money})
		if stall != drum:
			return
		drum_serves += 1
		var coins := int(drum.skill_instances[0].get_parameter("coins"))
		var centre: Vector2i = drum.board_position  # areas are measured from the stall's own slot
		for other: GuestInstance in BoardSystem.active_guests:
			var gained: int = other.current_money - int(_last_money.get(other, other.current_money))
			var in_range := other.current_tile != null \
				and BoardSystem.board.is_in_range(centre, other.current_tile.position, 1)
			var expected := coins if (other != guest and in_range and not other.is_mythical_beast()
				and not other.is_exiting) else 0
			if gained != expected:
				ledger_errors.append("serve %d: %s at %s gained %d, expected %d" % [
					drum_serves, other.instance_id, other.current_tile.position if other.current_tile else null,
					gained, expected])
			if gained > 0:
				paid.append([other.definition.id, gained])
			_last_money[other] = other.current_money

	func _drum_serves_of(guest_id: String) -> Array:
		return served.filter(func(s): return s.stall == STALL_ID and s.guest == guest_id)

	func test_a_line_of_guests_pays_the_ones_beside_the_drum():
		setup_custom_queue(["playful_child", "pilgrim", "playful_child", "pilgrim", "playful_child"])
		drum = await place_stall(STALL_ID, slot_behind_path(3))
		await run_level()

		assert_gt(drum_serves, 1, "the drum serves several guests: %s" % [served])
		assert_eq(ledger_errors, [] as Array[String])
		assert_gt(paid.size(), 0, "guests walking past get Coins: %s" % [paid])
		for entry: Array in paid:
			assert_eq(entry[1], 1, "T1: +1 Coin each")
		assert_no_violations()

	func test_t3_pays_3_and_still_serves_1():
		setup_custom_queue(["playful_child", "pilgrim", "playful_child", "pilgrim"])
		drum = await place_stall(STALL_ID, slot_behind_path(3))
		await place_stall(STALL_ID, slot_behind_path(3))
		await place_stall(STALL_ID, slot_behind_path(3))
		assert_eq(drum.current_tier, 3)
		await run_level()

		assert_gt(drum_serves, 0)
		assert_eq(fulfilled.get("joy", 0), drum_serves, "Fulfillment 1 per serve at T3")
		assert_eq(ledger_errors, [] as Array[String])
		assert_gt(paid.size(), 0, "someone was within 1 tile: %s" % [served])
		for entry: Array in paid:
			assert_eq(entry[1], 3, "T3: +3 Coins each")
		assert_no_violations()

	func test_t2_pays_2():
		setup_custom_queue(["playful_child", "pilgrim", "playful_child", "pilgrim"])
		drum = await place_stall(STALL_ID, slot_behind_path(3))
		await place_stall(STALL_ID, slot_behind_path(3))
		assert_eq(drum.current_tier, 2)
		await run_level()

		assert_eq(ledger_errors, [] as Array[String])
		assert_gt(paid.size(), 0)
		for entry: Array in paid:
			assert_eq(entry[1], 2, "T2: +2 Coins each")
		assert_no_violations()

	func test_noble_refuses_the_free_drum():
		setup_custom_queue(["noble"])  # F3 J3, 10 Coins, never enters Free stalls
		drum = await place_stall(STALL_ID, slot_behind_path(1))
		await run_level()

		assert_eq(_drum_serves_of("noble"), [], "Fee 0 is Free: the Noble walks past")
		assert_eq(drum_serves, 0)
		assert_no_violations()

	func test_a_0_coin_guest_enters_and_triggers_the_drum():
		spawn_money = [0, 0]
		setup_custom_queue(["playful_child", "playful_child"])  # J3, given 0 Coins
		drum = await place_stall(STALL_ID, slot_behind_path(3))
		await run_level()

		var at_drum := served.filter(func(s): return s.stall == STALL_ID)
		assert_gt(at_drum.size(), 0, "a 0-Coin guest can enter a Free stall")
		assert_eq(at_drum[0].money_after, 0, "Free: pays nothing")
		assert_eq(ledger_errors, [] as Array[String])
		assert_gt(paid.size(), 0, "its serve paid the other 0-Coin guest nearby: %s" % [served])
		assert_no_violations()

	func test_the_taster_enters_the_fulfillment_1_drum():
		setup_custom_queue(["taster"])  # F2 J1, enters only Fulfillment-1 stalls
		drum = await place_stall(STALL_ID, slot_behind_path(1))
		await run_level()

		assert_eq(_drum_serves_of("taster").size(), 1, "Fulfillment 1: the Taster enters")
		assert_eq(fulfilled.get("joy", 0), 1)
		assert_no_violations()

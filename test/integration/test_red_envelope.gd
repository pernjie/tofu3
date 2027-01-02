# test/integration/test_red_envelope.gd
extends "res://test/helpers/test_base.gd"

## Red Envelope (Hustler Rare relic): "When a guest Ascends, hand out its leftover Coins
## to other guests, 1 at a time, poorest first." One global on_ascend skill
## (red_envelope_spread_coins) running the generic spread_money effect:
##   - a transfer: every Coin given leaves the ascending guest
##   - recipients: BoardSystem.get_present_guests() minus the ascending guest and Beasts,
##     so guests ascending in the same sweep, banished or leaving are never paid
##   - each Coin goes to the poorest recipient at that moment; ties go to the guest
##     furthest along the route (highest path_index), then to arrival order
##   - a Beast ascending triggers nothing (guest_flag_check is_mythical_beast = false)
##
## Default board (test_base): route entry (0,0) = index 0, walkway (x,0) = index x
## (1..6), exit (7,0) = index 7.

const RELIC_ID: String = "red_envelope"
const SKILL_ID: String = "red_envelope_spread_coins"
const TEXT: String = "When a guest Ascends, hand out its leftover Coins to other guests, 1 at a time, poorest first."


class TestRedEnvelopeData:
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
		assert_not_null(def, "red_envelope is loaded")
		assert_eq(def.card_type, "relic")
		assert_eq(def.hero_id, "hustler")
		assert_eq(def.rarity, "rare")
		assert_eq(def.get_price(), BaseDefinition.RARITY_PRICES["rare"], "Rare price")
		assert_true(def.shopable)
		assert_eq(def.get_display_name(), "Red Envelope")
		assert_eq(def.skill_data.map(func(e: Dictionary) -> String: return e.skill_id), [SKILL_ID])

	func test_card_text():
		var def := ContentRegistry.get_definition("relics", RELIC_ID) as RelicDefinition
		assert_eq(def.get_description(), TEXT)

	func test_skill_is_a_global_on_ascend_relic_skill():
		var skill := ContentRegistry.get_definition("skills", SKILL_ID) as SkillDefinition
		assert_eq(skill.trigger_type, "on_ascend")
		assert_true(skill.global, "fires for any guest's Ascend, not only the relic's own")
		assert_has(skill.owner_types, "relic")
		assert_eq(skill.effects.size(), 1)
		var effect: Dictionary = skill.effects[0]
		assert_eq(effect.get("type"), "spread_money")
		assert_eq(effect.get("order"), "poorest_first")
		assert_eq(effect.get("tiebreak"), "furthest_along")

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
				"%s relic pool has Red Envelope: %s" % [hero_id, hero_id == "hustler"])
			assert_false(RELIC_ID in stall_and_spell_ids, "only in the relic pool")
			var rare_relics: Array = shop._relic_pool.filter(func(d: CardDefinition) -> bool: return d.rarity == "rare") \
				.map(func(d: CardDefinition) -> String: return d.id)
			assert_eq(RELIC_ID in rare_relics, hero_id == "hustler", "%s Rare relics" % hero_id)

	func test_listed_as_a_hustler_card():
		var ids: Array = ShopSystem.get_hero_cards("hustler").map(func(d: CardDefinition) -> String: return d.id)
		assert_has(ids, RELIC_ID)
		var tamer_ids: Array = ShopSystem.get_hero_cards("tamer").map(func(d: CardDefinition) -> String: return d.id)
		assert_does_not_have(tamer_ids, RELIC_ID)


class TestSpreadCoins:
	## The relic's skill on a hand-built street, fired the way TurnSystem fires it:
	## the ascending guest is marked is_exiting, still in active_guests, then on_ascend.
	extends "res://test/helpers/test_base.gd"

	var relic: RelicInstance

	func before_each():
		super.before_each()
		relic = create_relic(RELIC_ID)
		register_relic(relic, Vector2i(6, 1))

	func _guest(index: int, coins: int, guest_id: String = "hungry_traveler") -> GuestInstance:
		var guest := create_guest(guest_id)
		register_guest(guest, BoardSystem.board.paths[0].get_tile_at_index(index).position)
		guest.current_money = coins
		return guest

	func _ascend(guest: GuestInstance) -> Array[SkillEffectResult]:
		guest.is_exiting = true  # TurnSystem.flush_and_sweep marks it before on_ascend
		return fire_for("on_ascend", TriggerContext.create("on_ascend").with_guest(guest).with_source(guest), [guest])

	func _coins(guests: Array) -> Array:
		return guests.map(func(g: GuestInstance) -> int: return g.current_money)

	# --- Poorest first ----------------------------------------------------------

	func test_poorest_catches_up_then_they_alternate():
		# 0 / 2 Coins; the 2-Coin guest is further along, so it wins every tie.
		# Coin by Coin: (1,2) (2,2) (2,3) (3,3) (3,4).
		var expected := [[1, 2], [2, 2], [2, 3], [3, 3], [3, 4]]
		for coins in range(1, 6):
			BoardSystem.active_guests.clear()
			var poor := _guest(2, 0)
			var rich := _guest(4, 2)
			var ascender := _guest(5, coins)
			_ascend(ascender)
			assert_eq(_coins([poor, rich]), expected[coins - 1], "after spreading %d Coins" % coins)
			assert_eq(ascender.current_money, 0, "all %d Coins leave the ascending guest" % coins)
			for guest in [poor, rich, ascender]:
				TriggerSystem.unregister_entity_skills(guest)

	func test_spreads_across_many_guests_poorest_first():
		var a := _guest(1, 3)
		var b := _guest(2, 0)
		var c := _guest(3, 1)
		var d := _guest(4, 5)
		var ascender := _guest(6, 6)
		var results := _ascend(ascender)

		# Coin by Coin: b 0->1; b,c tie at 1, c is further: c 2; b 2; b,c tie: c 3; b 3;
		# a,b,c tie at 3, c is furthest: c 4. The 5-Coin guest never catches up.
		assert_eq(_coins([a, b, c, d]), [3, 3, 4, 5])
		assert_eq(ascender.current_money, 0)
		var total := 0
		for g in [a, b, c, d]:
			total += g.current_money
		assert_eq(total, 3 + 0 + 1 + 5 + 6, "Coins are moved, never created")
		assert_eq(results.size(), 1)
		assert_true(results[0].success)
		assert_eq(results[0].values_changed.get("money"), {"old": 6, "new": 0})
		for g in [b, c, ascender]:
			assert_has(results[0].modified_targets, g)
		assert_does_not_have(results[0].modified_targets, d, "the richest guest got nothing")

	func test_the_richest_guest_only_gets_coins_once_everyone_has_caught_up():
		var poor := _guest(1, 0)
		var rich := _guest(2, 4)
		var ascender := _guest(3, 3)
		_ascend(ascender)
		assert_eq(_coins([poor, rich]), [3, 4], "all 3 go to the poorer guest")

	# --- Tie-breaker ------------------------------------------------------------

	func test_ties_go_to_the_guest_furthest_along_the_lane():
		var back := _guest(1, 0)
		var middle := _guest(3, 0)
		var front := _guest(5, 0)
		var ascender := _guest(6, 2)
		_ascend(ascender)
		assert_eq(_coins([back, middle, front]), [0, 1, 1], "front first, then middle")

	func test_furthest_along_beats_arrival_order():
		var front := _guest(5, 0)  # arrived first
		var back := _guest(2, 0)
		var ascender := _guest(6, 1)
		_ascend(ascender)
		assert_eq(_coins([front, back]), [1, 0])

		var back2 := _guest(1, 0)
		var front2 := _guest(4, 0)  # arrived after back2 and is not first in active_guests
		var ascender2 := _guest(6, 1)
		_ascend(ascender2)
		assert_eq(_coins([back2, front2]), [0, 1], "path progress, not arrival order")

	func test_same_tile_ties_fall_back_to_arrival_order():
		var first := _guest(3, 0)
		var second := _guest(3, 0)
		var ascender := _guest(5, 3)
		_ascend(ascender)
		assert_eq(_coins([first, second]), [2, 1], "first arrival, then they alternate")

	func test_progress_counts_along_the_whole_route_not_x_position():
		# On a multi-lane street Lane 2 walks right to left, so x is not progress.
		BoardSystem.board = Board.create(BoardDefinition.create(3), 2)
		var route: Path = BoardSystem.board.paths[0]
		var lane1_end := create_guest("hungry_traveler")
		var lane2_start := create_guest("hungry_traveler")
		register_guest(lane1_end, route.get_tile_at_index(6).position)
		register_guest(lane2_start, route.get_tile_at_index(8).position)
		lane1_end.current_money = 0
		lane2_start.current_money = 0
		assert_gt(lane1_end.current_tile.position.x, lane2_start.current_tile.position.x,
			"Lane 1's end sits right of Lane 2's start")
		var ascender := create_guest("hungry_traveler")
		register_guest(ascender, route.get_tile_at_index(9).position)
		ascender.current_money = 1
		_ascend(ascender)
		assert_eq(_coins([lane1_end, lane2_start]), [0, 1], "the Lane 2 guest is further along")

	# --- No-ops ------------------------------------------------------------------

	func test_ascending_with_0_coins_does_nothing():
		var other := _guest(2, 1)
		var ascender := _guest(4, 0)
		var results := _ascend(ascender)
		assert_eq(other.current_money, 1)
		assert_eq(ascender.current_money, 0)
		assert_eq(results.size(), 1, "the skill fires")
		assert_false(results[0].success, "but has nothing to spread")

	func test_ascending_alone_does_nothing_and_the_coins_fizzle():
		var ascender := _guest(4, 5)
		var results := _ascend(ascender)
		assert_eq(ascender.current_money, 5, "nobody to receive them: no Coin moves")
		assert_false(results[0].success)

	func test_no_effect_without_the_relic():
		BoardSystem.relics.clear()
		TriggerSystem.unregister_entity_skills(relic)
		var other := _guest(2, 0)
		var ascender := _guest(4, 3)
		var results := _ascend(ascender)
		assert_eq(results.size(), 0)
		assert_eq(other.current_money, 0)
		assert_eq(ascender.current_money, 3)

	# --- Who never receives -------------------------------------------------------

	func test_never_pays_the_ascending_guest_itself():
		# Even when the ascending guest is the poorest and not yet marked exiting.
		var rich := _guest(2, 9)
		var ascender := _guest(4, 1)
		var skill: SkillInstance = relic.skill_instances[0]
		var effect := SpreadMoneyEffect.new({"type": "spread_money", "target": "guest"})
		var result := effect.execute(TriggerContext.create("on_ascend").with_guest(ascender), skill)
		assert_true(result.success)
		assert_eq(_coins([rich, ascender]), [10, 0])

	func test_skips_guests_ascending_in_the_same_sweep():
		var also_ascending := _guest(2, 0)
		also_ascending.is_exiting = true
		var staying := _guest(3, 4)
		var ascender := _guest(5, 2)
		_ascend(ascender)
		assert_eq(_coins([also_ascending, staying]), [0, 6], "only the guest who stays is paid")

	func test_skips_banished_guests():
		var banished := _guest(2, 0)
		assert_true(BoardSystem.banish_guest(banished))
		var staying := _guest(3, 4)
		var ascender := _guest(5, 2)
		_ascend(ascender)
		assert_eq(_coins([banished, staying]), [0, 6])

	func test_skips_guests_leaving_the_route():
		var leaving := _guest(7, 0)  # on the exit tile, walking off this turn
		leaving.is_exiting = true
		var staying := _guest(3, 4)
		var ascender := _guest(5, 1)
		_ascend(ascender)
		assert_eq(_coins([leaving, staying]), [0, 5])

	func test_skips_guests_already_gone():
		var gone := _guest(2, 0)
		BoardSystem.remove_guest(gone)
		var staying := _guest(3, 4)
		var ascender := _guest(5, 1)
		_ascend(ascender)
		assert_eq(_coins([gone, staying]), [0, 5])

	func test_skips_beasts():
		var beast := _guest(2, 0, "kappa")
		assert_true(beast.is_mythical_beast())
		var staying := _guest(3, 4)
		var ascender := _guest(5, 2)
		_ascend(ascender)
		assert_eq(_coins([beast, staying]), [0, 6], "Beasts are not guests for Red Envelope")

	func test_only_beasts_left_means_the_coins_fizzle():
		var beast := _guest(2, 0, "kappa")
		var ascender := _guest(5, 2)
		_ascend(ascender)
		assert_eq(_coins([beast, ascender]), [0, 2])

	func test_a_beast_ascending_spreads_nothing():
		var beast := _guest(4, 3, "kappa")  # e.g. Coins it stole
		var guest := _guest(2, 0)
		var results := _ascend(beast)
		assert_eq(results.size(), 0, "the skill's condition rejects Beasts")
		assert_eq(_coins([beast, guest]), [3, 0])

	# --- Transfer ------------------------------------------------------------------

	func test_two_red_envelopes_do_not_double_the_coins():
		register_relic(create_relic(RELIC_ID), Vector2i(5, 1))
		var other := _guest(2, 0)
		var ascender := _guest(4, 3)
		var results := _ascend(ascender)
		assert_eq(results.size(), 2)
		assert_true(results[0].success)
		assert_false(results[1].success, "the second finds no Coins left")
		assert_eq(other.current_money, 3)

	func test_coins_per_step_override():
		var skill: SkillInstance = relic.skill_instances[0]
		skill.parameter_overrides["coins_per_step"] = 2
		var back := _guest(1, 0)
		var front := _guest(3, 0)
		var ascender := _guest(5, 5)
		_ascend(ascender)
		# front 2, back 2 (front 2 vs back 0), then tie 2/2 -> front gets the last 1.
		assert_eq(_coins([back, front]), [2, 3])
		assert_eq(ascender.current_money, 0)
		assert_eq(ContentRegistry.get_definition("skills", SKILL_ID).format_description({"coins_per_step": 2}),
			TEXT.replace("1 at a time", "2 at a time"))


class TestRedEnvelopeTurns:
	## Through the real TurnSystem: a T2 Oden (Fee 1 + 1 extra Coin, Fulfillment 3) fills a
	## Hungry Traveler (F3, 3 Coins), who Ascends with 1 Coin left.
	extends "res://test/helpers/turn_test_base.gd"

	var served: Array = []  # [{money_before_fee, money_after}] per serve
	var ascended: Array = []  # [[id, Coins when on_ascend ran, every present guest's Coins]]

	func before_each():
		super.before_each()
		served.clear()
		ascended.clear()
		EventBus.guest_served.connect(_on_guest_served)
		EventBus.guest_ascended.connect(_on_guest_ascended)

	func after_each():
		EventBus.guest_served.disconnect(_on_guest_served)
		EventBus.guest_ascended.disconnect(_on_guest_ascended)
		await super.after_each()

	func _on_guest_served(guest, _stall, _need_type) -> void:
		served.append({"guest": guest.instance_id, "money_after": guest.current_money})

	func _on_guest_ascended(guest) -> void:
		# Connected after TriggerSystem, so the relic has already run.
		var others: Array = BoardSystem.get_present_guests().map(func(g: GuestInstance) -> int: return g.current_money)
		ascended.append([guest.instance_id, guest.current_money, others, guest in BoardSystem.active_guests])

	func _setup(with_relic: bool) -> void:
		setup_custom_queue(["hungry_traveler", "hungry_traveler"])
		if with_relic:
			register_relic(create_relic(RELIC_ID), slot_behind_path(6))
			checker.strict_guest_money = false  # Red Envelope grows other guests' Coins by design
		# Guests spawn at the end of a turn, one a turn, and walk 1 tile a turn: the first
		# reaches route tile 2 on turn 3, when the second is on tile 1 behind it.
		await place_stall("oden", slot_behind_path(2))
		await place_stall("oden", slot_behind_path(2))  # T2: Fulfillment 3

	func test_the_ascending_guests_last_coin_goes_to_the_guest_behind():
		await _setup(true)
		await run_level()

		assert_eq(ascended.size(), 2, "both guests Ascend: %s" % [ascended])
		assert_eq(served[0].money_after, 1, "first guest: 3 - Fee 1 - extra Coin 1")
		assert_eq(ascended[0][1], 0, "its last Coin was spread")
		assert_true(ascended[0][3], "on_ascend runs before the guest leaves active_guests")
		assert_eq(ascended[0][2], [4], "the second guest received it (3 -> 4)")
		assert_eq(served[1].money_after, 2, "second guest: 4 - 1 - 1")
		assert_eq(ascended[1][1], 2, "nobody left to receive: its 2 Coins fizzle")
		assert_no_violations()

	func test_without_the_relic_nothing_moves():
		await _setup(false)
		await run_level()

		assert_eq(ascended.size(), 2)
		assert_eq(ascended[0][1], 1, "the first guest leaves with its Coin")
		assert_eq(ascended[0][2], [3])
		assert_eq(served[1].money_after, 1)
		assert_no_violations()

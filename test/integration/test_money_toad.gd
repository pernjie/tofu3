# test/integration/test_money_toad.gd
extends "res://test/helpers/test_base.gd"

## Money Toad (Neutral Common relic): "Guests within 1 tile who are 1 Coin short of a Fee
## get 1 Coin." (Pern Jie, 2026-12-31: replaces Lucky Frog). The Jin Chan, the
## three-legged money toad that sits by a shop's till with a coin in its mouth.
##
## One global skill, money_toad_top_up, on generic blocks (no engine code names the relic):
##   - trigger on_pre_fee_check: TurnSystem._resolve_pre_fee_check, the one Fee hook, fired
##     right before a guest's Coins are checked against a stall's Fee (context.amount):
##       "entry"         stall entry (_execute_stall_entry), only for a stall that could
##                       serve the guest apart from the Fee
##                       (StallInstance.can_serve_guest_ignoring_fee)
##       "another_round" repeat_service (Hotpot: TurnSystem._starts_another_round)
##     Fees only (Pern Jie, 2026-12-31): Oden's extra Coin
##     (ServeResolver._pay_coins_instead_of_stock) is not a Fee and never fires it. Never for
##     a Free stall, never from StallInstance.can_serve_guest (read-only)
##   - condition fee_shortfall {shortfall} = 1: exactly 1 Coin short, read live (a second
##     toad sees the guest is no longer short)
##   - condition guest_in_area {range} = 1: the shared area rule around the relic's slot
##     (AreaOfEffect: grid radius across lanes, Conch widens it, Beasts excluded; a guest
##     seated in a stall stands on its walkway tile)
##   - effect give_money {coins} = 1 to the guest; the check then reads the new Coins
## No per-turn or per-guest limit (broken builds welcome): next to Hotpot a broke guest
## eats until Food is full. Summons count. Only while placed.

const RELIC_ID: String = "money_toad"
const SKILL_ID: String = "money_toad_top_up"
const TEXT: String = "If a guest within 1 tile is 1 Coin short of a Fee, give it 1 Coin."
const HeroSelectScreen = preload("res://src/ui/screens/hero_select/hero_select_screen.gd")


class TestMoneyToadData:
	extends "res://test/helpers/test_base.gd"

	var _saved_run

	func before_each():
		super.before_each()
		_saved_run = GameManager.current_run

	func after_each():
		GameManager.current_run = _saved_run
		super.after_each()

	func _def() -> RelicDefinition:
		return ContentRegistry.get_definition("relics", RELIC_ID) as RelicDefinition

	func _skill() -> SkillDefinition:
		return ContentRegistry.get_definition("skills", SKILL_ID) as SkillDefinition

	func test_relic_definition():
		var def := _def()
		assert_not_null(def, "money_toad is loaded")
		assert_eq(def.card_type, "relic")
		assert_eq(def.hero_id, "", "Neutral")
		assert_eq(def.rarity, "common")
		assert_eq(def.get_price(), BaseDefinition.RARITY_PRICES["common"], "Common price")
		assert_true(def.shopable)
		assert_true(def.is_unique(), "relics are unique")
		assert_eq(def.get_display_name(), "Money Toad")
		assert_eq(def.skill_data.map(func(e: Dictionary) -> String: return e.skill_id), [SKILL_ID])

	func test_card_text():
		assert_eq(_def().get_description(), TEXT)

	func test_card_text_follows_the_parameters():
		assert_eq(_skill().format_description({"range": 2, "shortfall": 2, "coins": 2}),
			"If a guest within 2 tiles is 2 Coin short of a Fee, give it 2 Coin.",
			"shipped data fixes shortfall and coins at 1, so they keep the plain word")

	func test_skill_is_built_from_generic_blocks():
		var skill := _skill()
		assert_eq(skill.trigger_type, SkillTriggers.ON_PRE_FEE_CHECK)
		assert_has(SkillTriggers.ALL, SkillTriggers.ON_PRE_FEE_CHECK)
		assert_eq(skill.owner_types, ["relic"] as Array[String])
		assert_true(skill.global, "global: the relic is never a participant of the Fee check")
		assert_eq(int(skill.get_parameter_default("range")), 1)
		assert_eq(int(skill.get_parameter_default("shortfall")), 1)
		assert_eq(int(skill.get_parameter_default("coins")), 1)
		assert_eq(skill.conditions.map(func(c: Dictionary) -> String: return c.type),
			[FeeShortfallCondition.TYPE, GuestInAreaCondition.TYPE])
		assert_true(SkillConditionFactory.create(skill.conditions[0]) is FeeShortfallCondition)
		assert_true(SkillConditionFactory.create(skill.conditions[1]) is GuestInAreaCondition)
		assert_eq(skill.effects, [{"type": "give_money", "target": "guest", "amount": "{coins}"}] as Array[Dictionary])
		assert_eq(skill.get_area_range_parameters(), ["range"] as Array[String],
			"the area condition's range is a live reach")
		assert_eq(skill.state_template, {}, "no counter: no per-turn or per-guest limit")

	func test_lucky_frog_and_prosperous_are_gone():
		assert_false(ContentRegistry.relics.has("lucky_frog"), "Money Toad replaced Lucky Frog")
		assert_false(ContentRegistry.skills.has("lucky_frog_upgrade_bonus"))
		assert_false(ContentRegistry.status_effects.has("prosperous"))

	func test_in_both_heroes_common_relic_pools():
		for hero_id: String in ["hustler", "tamer"]:
			GameManager.current_run = GameManager.RunState.new(
				ContentRegistry.get_definition("runs", "standard_run"),
				ContentRegistry.get_definition("heroes", hero_id))
			GameManager.current_run.deck = []
			var shop := ShopSystem.new()
			shop.setup(hero_id)
			var common_relics: Array = shop._relic_pool.filter(
				func(d: CardDefinition) -> bool: return d.rarity == "common").map(
				func(d: CardDefinition) -> String: return d.id)
			assert_has(common_relics, RELIC_ID, "%s Common relic pool" % hero_id)
			assert_does_not_have(common_relics, "lucky_frog")

	func test_not_listed_as_a_hero_card():
		for hero_id: String in ["hustler", "tamer"]:
			var ids: Array = ShopSystem.get_hero_cards(hero_id).map(func(d: CardDefinition) -> String: return d.id)
			assert_does_not_have(ids, RELIC_ID, "Neutral: not one of %s's own cards" % hero_id)
			assert_does_not_have(HeroSelectScreen.hero_card_names(hero_id), "Money Toad")


class TestMoneyToadConditions:
	## The two generic conditions on their own.
	extends "res://test/helpers/test_base.gd"

	var toad: RelicInstance

	func before_each():
		super.before_each()
		toad = create_relic(RELIC_ID)
		register_relic(toad, Vector2i(3, 1))

	func _shortfall(guest: GuestInstance, charge: int, amount: int = 1) -> bool:
		var context := TriggerContext.create(SkillTriggers.ON_PRE_FEE_CHECK).with_guest(guest).with_amount(charge)
		return FeeShortfallCondition.new({"type": "fee_shortfall", "amount": amount}).evaluate(
			context, toad.skill_instances[0])

	func _in_area(guest: GuestInstance, data: Dictionary = {}) -> bool:
		var condition_data := {"type": "guest_in_area", "range": 1}
		condition_data.merge(data, true)
		var context := TriggerContext.create(SkillTriggers.ON_PRE_FEE_CHECK).with_guest(guest)
		return GuestInAreaCondition.new(condition_data).evaluate(context, toad.skill_instances[0])

	func _guest(money: int, pos: Vector2i = Vector2i(2, 0), guest_id: String = "hungry_traveler") -> GuestInstance:
		var guest := create_guest(guest_id)
		guest.current_money = money
		register_guest(guest, pos)
		return guest

	func test_fee_shortfall_is_exact():
		assert_true(_shortfall(_guest(0), 1), "0 Coins, Fee 1: 1 short")
		assert_true(_shortfall(_guest(1), 2), "1 Coin, Fee 2: 1 short")
		assert_false(_shortfall(_guest(0), 2), "2 short")
		assert_false(_shortfall(_guest(1), 1), "can afford it")
		assert_false(_shortfall(_guest(5), 1), "rich")
		assert_true(_shortfall(_guest(0), 2, 2), "amount 2: exactly 2 short")

	func test_fee_shortfall_reads_the_money_stat():
		var guest := _guest(1)
		guest.modifier_stack.add_modifier(StatModifier.new("money", StatModifier.Operation.ADD, -1))
		assert_true(_shortfall(guest, 1), "effective Coins 0, as can_afford reads them")

	func test_guest_in_area_covers_radius_1_around_the_slot():
		for x in [2, 3, 4]:
			assert_true(_in_area(_guest(0, Vector2i(x, 0))), "walkway (%d, 0) is within 1 of (3, 1)" % x)
		for x in [1, 5, 6]:
			assert_false(_in_area(_guest(0, Vector2i(x, 0))), "walkway (%d, 0) is out of reach" % x)

	func test_guest_in_area_range_widens():
		assert_true(_in_area(_guest(0, Vector2i(5, 0)), {"range": 2}))
		assert_false(_in_area(_guest(0, Vector2i(6, 0)), {"range": 2}))

	func test_beasts_are_not_guests_unless_included():
		var kappa := _guest(0, Vector2i(2, 0), "kappa")
		assert_false(_in_area(kappa))
		assert_true(_in_area(kappa, {"include_beasts": true}))

	func test_leaving_or_off_board_guests_never_pass():
		var leaving := _guest(0)
		leaving.is_exiting = true
		assert_false(_in_area(leaving), "is_exiting: leaving this sweep")
		var nowhere := create_guest("hungry_traveler")
		assert_false(_in_area(nowhere), "not on the route")

	func test_an_unplaced_owner_has_no_area():
		var loose := create_relic(RELIC_ID)
		var context := TriggerContext.create(SkillTriggers.ON_PRE_FEE_CHECK).with_guest(_guest(0))
		var condition := GuestInAreaCondition.new({"type": "guest_in_area", "range": 1})
		assert_false(condition.evaluate(context, loose.skill_instances[0]), "a relic in hand is nowhere")


## Shared helpers for the hook classes below (inner classes cannot see outer functions).
class ToadHookBase:
	## The Fee hook through TurnSystem's own helpers (_passes_fee_check,
	## _starts_another_round, _resolve_pre_fee_check) on hand-built boards.
	extends "res://test/helpers/test_base.gd"

	var _saved_trigger_system = null

	func before_each():
		super.before_each()
		_saved_trigger_system = TurnSystem.trigger_system
		TurnSystem.set_trigger_system(TriggerSystem)

	func after_each():
		TurnSystem.set_trigger_system(_saved_trigger_system)
		super.after_each()

	func place_toad(pos: Vector2i) -> RelicInstance:
		var toad := create_relic(RELIC_ID)
		register_relic(toad, pos)
		return toad

	func place(stall_id: String, pos: Vector2i) -> StallInstance:
		var stall := create_stall(stall_id)
		register_stall(stall, pos)
		return stall

	func guest_at(pos: Vector2i, money: int, guest_id: String = "hungry_traveler") -> GuestInstance:
		var guest := create_guest(guest_id)
		guest.current_money = money
		register_guest(guest, pos)
		return guest

	func seat(guest: GuestInstance, stall: StallInstance) -> void:
		## A guest seated in a stall stands on the walkway tile in front of it.
		guest.current_tile = BoardSystem.board.get_tile_in_front_of(stall.board_position)
		guest.is_in_stall = true
		guest.current_stall = stall
		stall.add_occupant(guest)

	func enters(guest: GuestInstance, stall: StallInstance) -> bool:
		return TurnSystem._passes_fee_check(guest, stall, "entry")


class TestMoneyToadEntry:
	## Act 1 street: walkway (1..6, 0), slots (1..6, 1). The toad sits at (3, 1).
	extends ToadHookBase

	func before_each():
		super.before_each()
		place_toad(Vector2i(3, 1))

	func test_a_0_coin_guest_at_a_fee_1_stall_gets_1_coin_and_enters():
		var skewers := place("spicy_skewers", Vector2i(2, 1))
		var guest := guest_at(Vector2i(2, 0), 0)
		assert_true(enters(guest, skewers), "1 Coin from the toad pays the Fee 1")
		assert_eq(guest.current_money, 1, "got exactly 1 Coin, paid later by the serve")

	func test_both_neighbours_are_in_reach():
		var left := place("spicy_skewers", Vector2i(2, 1))
		var right := place("spicy_skewers", Vector2i(4, 1))
		var a := guest_at(Vector2i(2, 0), 0)
		var b := guest_at(Vector2i(4, 0), 0)
		assert_true(enters(a, left))
		assert_true(enters(b, right))
		assert_eq([a.current_money, b.current_money], [1, 1])

	func test_two_tiles_away_is_out_of_reach():
		var skewers := place("spicy_skewers", Vector2i(5, 1))
		var guest := guest_at(Vector2i(5, 0), 0)
		assert_false(enters(guest, skewers))
		assert_eq(guest.current_money, 0)

	func test_a_guest_2_short_gets_nothing():
		var sushi := place("sushi", Vector2i(2, 1))
		var guest := guest_at(Vector2i(2, 0), 0)
		assert_false(enters(guest, sushi), "Fee 2, 0 Coins: 2 short")
		assert_eq(guest.current_money, 0, "nothing given")

	func test_a_guest_1_short_of_a_fee_2_gets_1_coin():
		var sushi := place("sushi", Vector2i(2, 1))
		var guest := guest_at(Vector2i(2, 0), 1)
		assert_true(enters(guest, sushi))
		assert_eq(guest.current_money, 2)

	func test_a_guest_who_can_pay_gets_nothing():
		var skewers := place("spicy_skewers", Vector2i(2, 1))
		var guest := guest_at(Vector2i(2, 0), 1)
		assert_true(enters(guest, skewers))
		assert_eq(guest.current_money, 1, "not short: no Coin")

	func test_a_free_stall_is_no_fee():
		var tea := place("barley_tea", Vector2i(2, 1))
		var guest := guest_at(Vector2i(2, 0), 0)
		assert_true(enters(guest, tea))
		assert_eq(guest.current_money, 0)

	func test_no_coin_unless_the_stall_could_serve_them():
		var hotpot := place("hotpot", Vector2i(2, 1))
		var child := guest_at(Vector2i(2, 0), 0, "playful_child")
		assert_false(enters(child, hotpot), "Hotpot serves Food; the Child needs only Joy")
		assert_eq(child.current_money, 0, "not about to pay: no Coin")
		var seated := guest_at(Vector2i(2, 0), 5)
		seat(seated, hotpot)
		var waiting := guest_at(Vector2i(2, 0), 0)
		assert_false(enters(waiting, hotpot), "T1 Hotpot seats 1: full")
		assert_eq(waiting.current_money, 0, "no seat: no Coin")
		var skewers := place("spicy_skewers", Vector2i(4, 1))
		skewers.current_stock = 0
		var hungry := guest_at(Vector2i(4, 0), 0)
		assert_false(enters(hungry, skewers), "out of Stock")
		assert_eq(hungry.current_money, 0)

	func test_can_serve_guest_is_read_only():
		## UI, previews and tests may ask can_serve_guest; it never fires the hook.
		var skewers := place("spicy_skewers", Vector2i(2, 1))
		var guest := guest_at(Vector2i(2, 0), 0)
		assert_true(skewers.can_serve_guest_ignoring_fee(guest))
		assert_false(skewers.can_serve_guest(guest))
		assert_false(skewers.can_serve_guest(guest), "asked twice")
		assert_eq(guest.current_money, 0, "no Coin from a read-only check")

	func test_two_toads_give_only_1_coin():
		place_toad(Vector2i(1, 1))
		var skewers := place("spicy_skewers", Vector2i(2, 1))
		var guest := guest_at(Vector2i(2, 0), 0)
		assert_eq(TriggerSystem.get_active_skills(SkillTriggers.ON_PRE_FEE_CHECK).size(), 2, "both toads listen")
		assert_true(enters(guest, skewers))
		assert_eq(guest.current_money, 1, "the second toad sees the guest is no longer short")

	func test_beasts_get_nothing():
		## Beasts never reach the Fee step (stall entry skips them); fired directly anyway.
		var skewers := place("spicy_skewers", Vector2i(2, 1))
		for beast_id: String in ["kappa", "qilin"]:
			var beast := guest_at(Vector2i(2, 0), 0, beast_id)
			TurnSystem._resolve_pre_fee_check(beast, skewers, 1, "entry")
			assert_eq(beast.current_money, 0, "%s is a Beast" % beast_id)

	func test_summons_get_the_coin():
		var skewers := place("spicy_skewers", Vector2i(2, 1))
		var spawn_index: int = BoardSystem.board.paths[0].get_tile_index(BoardSystem.board.get_tile_at(Vector2i(2, 0)))
		var cat := BoardSystem.summon_guest(ContentRegistry.get_definition("guests", "cat"), "", spawn_index)
		assert_true(cat.is_summoned(), "Cat Lady's Cat is a summon")
		assert_eq(cat.current_money, 0)
		assert_true(enters(cat, skewers))
		assert_eq(cat.current_money, 1, "summons count")
		for guest_id: String in ["monkey_king", "hungry_traveler"]:
			var copy := BoardSystem.summon_guest_with_overrides(ContentRegistry.get_definition("guests", guest_id),
				"", spawn_index, {"food": 2}, 0)
			assert_true(copy.is_summoned(), "%s clone / Lantern copy" % guest_id)
			assert_true(enters(copy, skewers))
			assert_eq(copy.current_money, 1)

	func test_parameters_scale():
		var toad: RelicInstance = BoardSystem.relics[Vector2i(3, 1)]
		toad.skill_instances[0].parameter_overrides = {"shortfall": 2, "coins": 2}
		var sushi := place("sushi", Vector2i(2, 1))
		var guest := guest_at(Vector2i(2, 0), 0)
		assert_true(enters(guest, sushi), "a 2-short toad would pay a Fee 2 in full")
		assert_eq(guest.current_money, 2)

	func test_the_hook_carries_the_charge_and_skips_free_stalls():
		## A spy skill counts on_pre_fee_check calls whose context.amount is the Fee 2.
		var spy := SkillDefinition.from_dict({
			"id": "test_fee_check_spy", "trigger_type": SkillTriggers.ON_PRE_FEE_CHECK,
			"owner_types": ["relic"], "global": true,
			"conditions": [{"type": "amount_check", "comparison": "equal", "value": 2}],
			"effects": [{"type": "increment_state", "state_key": "fee_2"}],
		})
		var spy_skill := SkillInstance.new(spy, create_relic(RELIC_ID))
		TriggerSystem.register_skill(spy_skill)
		var sushi := place("sushi", Vector2i(2, 1))
		var tea := place("barley_tea", Vector2i(4, 1))
		assert_true(enters(guest_at(Vector2i(2, 0), 1), sushi))
		assert_true(enters(guest_at(Vector2i(4, 0), 0), tea))
		assert_eq(spy_skill.get_state("fee_2", 0), 1, "fired once, with the Fee 2; never for the Free stall")

	func test_odens_extra_coin_is_not_a_fee():
		## Settling Oden's extra Coin fires no on_pre_fee_check, so the toad gives nothing
		## to a guest 1 short of it and the stall uses its Stock (Pern Jie, 2026-12-31).
		## A spy skill counts every on_pre_fee_check call.
		assert_eq(TriggerSystem.get_active_skills(SkillTriggers.ON_PRE_FEE_CHECK).size(), 1, "the toad listens")
		var spy := SkillDefinition.from_dict({
			"id": "test_fee_check_spy", "trigger_type": SkillTriggers.ON_PRE_FEE_CHECK,
			"owner_types": ["relic"], "global": true,
			"effects": [{"type": "increment_state", "state_key": "fee_checks"}],
		})
		var spy_skill := SkillInstance.new(spy, create_relic(RELIC_ID))
		TriggerSystem.register_skill(spy_skill)
		var guest := guest_at(Vector2i(2, 0), 0)
		assert_false(TurnSystem.serve_resolver._pay_coins_instead_of_stock(guest, {"coins_instead_of_stock": 1}),
			"0 Coins: the extra Coin is not paid")
		assert_eq(spy_skill.get_state("fee_checks", 0), 0, "no on_pre_fee_check for the extra Coin")
		assert_eq(guest.current_money, 0, "no Coin from the toad for a charge that is not a Fee")


class TestMoneyToadAcrossLanes:
	## A 3-lane street: Lane l has walkway row 2l and slot row 2l + 1. The toad sits in
	## Lane 1 at (3, 1).
	extends ToadHookBase

	func before_each():
		super.before_each()
		BoardSystem.board = Board.create(BoardDefinition.create(3), 3)
		place_toad(Vector2i(3, 1))

	func test_radius_1_reaches_the_next_lane_walkway():
		var skewers := place("spicy_skewers", Vector2i(4, 3))
		var guest := guest_at(Vector2i(4, 2), 0)
		assert_true(enters(guest, skewers), "(4, 2) is within 1 of (3, 1), across lanes")
		assert_eq(guest.current_money, 1)

	func test_conch_reaches_2_tiles_across_lanes():
		var skewers := place("spicy_skewers", Vector2i(5, 3))
		var guest := guest_at(Vector2i(5, 2), 0)
		assert_false(enters(guest, skewers), "(5, 2) is 2 from (3, 1)")
		assert_eq(guest.current_money, 0)
		register_relic(create_relic("conch"), Vector2i(6, 5))
		assert_true(enters(guest, skewers), "Conch: within 2 tiles")
		assert_eq(guest.current_money, 1)

	func test_conch_does_not_reach_3_tiles():
		register_relic(create_relic("conch"), Vector2i(6, 5))
		var skewers := place("spicy_skewers", Vector2i(3, 5))
		var guest := guest_at(Vector2i(3, 4), 0)
		assert_false(enters(guest, skewers), "Lane 3's walkway is 3 from (3, 1)")
		assert_eq(guest.current_money, 0)


class TestMoneyToadInHand:
	extends ToadHookBase

	func test_a_toad_in_hand_or_deck_does_nothing():
		var in_hand := CardInstance.new(ContentRegistry.get_card_definition(RELIC_ID))
		in_hand.location = CardInstance.Location.HAND
		deck_system.hand.append(in_hand)
		var in_deck := CardInstance.new(ContentRegistry.get_card_definition(RELIC_ID))
		in_deck.location = CardInstance.Location.DECK
		deck_system.draw_pile.append(in_deck)
		var skewers := place("spicy_skewers", Vector2i(2, 1))
		var guest := guest_at(Vector2i(2, 0), 0)
		assert_eq(TriggerSystem.get_active_skills(SkillTriggers.ON_PRE_FEE_CHECK), [] as Array[SkillInstance])
		assert_false(enters(guest, skewers), "relics act only once placed")
		assert_eq(guest.current_money, 0)


class TestMoneyToadAnotherRound:
	## Hotpot's another round: the guest is seated, so it stands on the Hotpot's walkway tile.
	extends ToadHookBase

	var hotpot: StallInstance

	func before_each():
		super.before_each()
		place_toad(Vector2i(3, 1))
		hotpot = place("hotpot", Vector2i(2, 1))

	## The round that just finished fed the guest (Fulfillment 2), unless a test says otherwise.
	const FED: int = 2

	func test_a_broke_seated_guest_gets_1_coin_for_another_round():
		var guest := guest_at(Vector2i(2, 0), 0)
		seat(guest, hotpot)
		assert_true(TurnSystem._starts_another_round(guest, hotpot, FED))
		assert_eq(guest.current_money, 1)

	func test_no_coin_after_a_round_that_fed_nothing():
		## A round that fulfilled nothing never repeats, and the Fee step is never reached,
		## so the toad gives nothing for a round that will not start.
		var guest := guest_at(Vector2i(2, 0), 0)
		seat(guest, hotpot)
		assert_false(TurnSystem._starts_another_round(guest, hotpot, 0))
		assert_eq(guest.current_money, 0)

	func test_no_coin_once_food_is_full():
		var guest := guest_at(Vector2i(2, 0), 0, "samurai")
		guest.current_needs["food"] = 0
		seat(guest, hotpot)
		assert_false(TurnSystem._starts_another_round(guest, hotpot, FED), "Joy remains, but Hotpot serves Food")
		assert_eq(guest.current_money, 0)

	func test_no_coin_at_a_closed_hotpot():
		var guest := guest_at(Vector2i(2, 0), 0)
		seat(guest, hotpot)
		BoardSystem.inflict_status(hotpot, "closed", 1)
		assert_false(TurnSystem._starts_another_round(guest, hotpot, FED))
		assert_eq(guest.current_money, 0)


class TestMoneyToadTurns:
	## Through the real TurnSystem on the Act 1 street. A guest spawns at route index 0 at
	## the end of turn 1 and walks 1 tile a turn, entering the stall behind index 1 on turn 2.
	## The toad grows guests' Coins by design, so the strict money invariant is off.
	extends "res://test/helpers/turn_test_base.gd"

	var spawn_setups: Array = []  # per spawned non-summoned guest: {money, needs, status}
	var serves: Array = []  # [{id, stall, turn, coins_before, coins_after, food_after}]
	var entries: Array = []  # [{id, stall, turn, coins}]
	var ascended: Array[String] = []
	var _coins_at_entry: Dictionary = {}

	func before_each():
		super.before_each()
		checker.strict_guest_money = false
		spawn_setups.clear()
		serves.clear()
		entries.clear()
		ascended.clear()
		_coins_at_entry.clear()
		EventBus.guest_spawned.connect(_on_spawned)
		EventBus.guest_entered_stall.connect(_on_entered)
		EventBus.guest_served.connect(_on_served)
		EventBus.guest_ascended.connect(_on_ascended)

	func after_each():
		EventBus.guest_spawned.disconnect(_on_spawned)
		EventBus.guest_entered_stall.disconnect(_on_entered)
		EventBus.guest_served.disconnect(_on_served)
		EventBus.guest_ascended.disconnect(_on_ascended)
		await super.after_each()

	func _on_spawned(guest) -> void:
		if guest.is_summoned() or spawn_setups.is_empty():
			return
		var setup: Dictionary = spawn_setups.pop_front()
		if setup.has("money"):
			guest.current_money = setup.money
		if setup.has("needs"):
			guest.current_needs = setup.needs.duplicate()
			guest.initial_needs = setup.needs.duplicate()
		if setup.has("status"):
			BoardSystem.inflict_status(guest, setup.status, 1)

	func _on_entered(guest, stall) -> void:
		entries.append({"id": guest.definition.id, "stall": stall, "turn": TurnSystem.current_turn,
			"coins": guest.current_money})
		_coins_at_entry[guest] = guest.current_money

	func _on_served(guest, stall, _need_type) -> void:
		serves.append({"id": guest.definition.id, "stall": stall, "turn": TurnSystem.current_turn,
			"coins_before": _coins_at_entry.get(guest, -1), "coins_after": guest.current_money,
			"food_after": guest.get_remaining_need("food")})

	func _on_ascended(guest) -> void:
		ascended.append(guest.definition.id)

	func _toad_at(path_index: int) -> RelicInstance:
		var toad := create_relic(RELIC_ID)
		register_relic(toad, slot_behind_path(path_index))
		return toad

	func _serves_of(guest_id: String) -> Array:
		return serves.filter(func(s): return s.id == guest_id)

	# --- Hotpot: all you can eat -----------------------------------------------

	func test_hotpot_all_you_can_eat_ends_when_food_is_full():
		## A broke guest (0 Coins, Food 8) next to Hotpot (Fee 1, Fulfillment 2, 2 turns): the
		## toad pays the Fee at entry and before every round. Four rounds fill Food and the
		## guest Ascends; the loop ends on its own, well within the turn cap.
		spawn_setups = [{"money": 0, "needs": {"food": 8}}]
		setup_custom_queue(["hungry_traveler"])
		var hotpot: StallInstance = await place_stall("hotpot", slot_behind_path(1))
		_toad_at(2)
		await run_level(Callable(), 20)
		var rounds := _serves_of("hungry_traveler")
		assert_eq(rounds.map(func(s): return s.turn), [4, 6, 8, 10], "a round every 2 turns")
		assert_eq(rounds.map(func(s): return s.food_after), [6, 4, 2, 0], "eats until Food is full")
		assert_eq(rounds.map(func(s): return s.coins_after), [0, 0, 0, 0], "each round paid its Fee 1")
		assert_lte(rounds.size(), 4, "round cap: Food 8 / Fulfillment 2")
		assert_eq(entries.size(), 1, "one entry; the rest are rounds")
		assert_eq(entries[0].coins, 1, "entered with the toad's Coin")
		assert_has(ascended, "hungry_traveler")
		assert_eq(hotpot.current_occupants, [], "seat released")
		assert_eq(checker.level_won_count, 1, "the level ends")
		assert_lte(turns_played, 12, "turn cap: no endless rounds")
		assert_no_violations()

	func test_hotpot_without_a_toad_a_broke_guest_walks_past():
		spawn_setups = [{"money": 0, "needs": {"food": 8}}]
		setup_custom_queue(["hungry_traveler"])
		await place_stall("hotpot", slot_behind_path(1))
		await run_level(Callable(), 20)
		assert_eq(serves, [], "can't pay, no toad")
		assert_no_violations()

	func test_hotpot_rounds_stop_when_food_is_full_but_joy_remains():
		## Samurai F4 J2, 0 Coins: two rounds fill Food; Hotpot serves no Joy, so he leaves.
		spawn_setups = [{"money": 0}]
		setup_custom_queue(["samurai"])
		await place_stall("hotpot", slot_behind_path(1))
		_toad_at(2)
		await run_level(Callable(), 20)
		var rounds := _serves_of("samurai")
		assert_eq(rounds.map(func(s): return s.turn), [4, 6])
		assert_eq(rounds.back().coins_after, 0, "no Coin for a round he doesn't need")
		assert_no_violations()

	# --- Entry path ------------------------------------------------------------

	func test_a_0_coin_guest_eats_at_a_fee_1_stall():
		spawn_setups = [{"money": 0}]
		setup_custom_queue(["hungry_traveler"])
		await place_stall("spicy_skewers", slot_behind_path(1))
		_toad_at(2)
		await run_level()
		var served := _serves_of("hungry_traveler")
		assert_eq(served.size(), 1)
		assert_eq(served[0].turn, 2)
		assert_eq(served[0].coins_before, 1, "the toad's Coin")
		assert_eq(served[0].coins_after, 0, "paid the Fee 1")
		assert_eq(served[0].food_after, 1, "Fulfillment 2 of Food 3")
		assert_no_violations()

	func test_a_guest_2_short_walks_past():
		spawn_setups = [{"money": 0}]
		setup_custom_queue(["hungry_traveler"])
		await place_stall("sushi", slot_behind_path(1))
		_toad_at(2)
		await run_level()
		assert_eq(serves, [], "Fee 2, 0 Coins: 2 short")
		assert_no_violations()

	func test_two_toads_give_one_coin():
		spawn_setups = [{"money": 0}]
		setup_custom_queue(["hungry_traveler"])
		await place_stall("spicy_skewers", slot_behind_path(2))
		_toad_at(1)
		_toad_at(3)
		await run_level()
		assert_eq(entries.size(), 1)
		assert_eq(entries[0].coins, 1, "1 Coin, not 2")
		assert_eq(_serves_of("hungry_traveler")[0].coins_after, 0)
		assert_no_violations()

	func test_a_toad_in_hand_does_nothing():
		spawn_setups = [{"money": 0}]
		setup_custom_queue(["hungry_traveler"])
		await place_stall("spicy_skewers", slot_behind_path(1))
		var card := CardInstance.new(ContentRegistry.get_card_definition(RELIC_ID))
		card.location = CardInstance.Location.HAND
		deck_system.hand.append(card)
		await run_level()
		assert_eq(serves, [], "only while placed")
		assert_no_violations()

	func test_the_fee_step_runs_before_entry_refusals():
		## A Wet guest 1 short gets the Coin (the Fee is checked first), then Wet turns it
		## away and spends its stack; the guest keeps the Coin.
		spawn_setups = [{"money": 0, "status": "wet"}]
		setup_custom_queue(["hungry_traveler"])
		await place_stall("spicy_skewers", slot_behind_path(1))
		_toad_at(2)
		await play_turns(2)
		var guest: GuestInstance = BoardSystem.active_guests.filter(
			func(g: GuestInstance) -> bool: return g.definition.id == "hungry_traveler")[0]
		assert_eq(entries, [], "Wet: skipped the stall")
		assert_false(guest.has_status("wet"), "Wet spent on the stall it would have entered")
		assert_eq(guest.current_money, 1, "kept the toad's Coin")
		assert_no_violations()

	# --- Sushi, Oden -----------------------------------------------------------

	func test_sushi_charges_its_fee_once():
		## 1 Coin at Sushi (Fee 2, 3 pieces of 1 Fulfillment): the toad tops up to 2, the guest
		## pays once and eats every piece.
		spawn_setups = [{"money": 1}]
		setup_custom_queue(["hungry_traveler"])
		await place_stall("sushi", slot_behind_path(1))
		_toad_at(2)
		await run_level()
		var served := _serves_of("hungry_traveler")
		assert_eq(served.size(), 1, "one visit")
		assert_eq(served[0].coins_before, 2)
		assert_eq(served[0].coins_after, 0, "Fee 2 once per visit")
		assert_eq(served[0].food_after, 0, "3 pieces for Food 3")
		assert_has(ascended, "hungry_traveler")
		assert_no_violations()

	func test_oden_uses_its_stock_next_to_a_toad():
		## 1 Coin at Oden (Fee 1, then 1 extra Coin instead of Stock, if able): the Fee leaves
		## 0, so the guest is 1 short of the extra Coin. Only Fees count (Pern Jie,
		## 2026-12-31): the toad gives nothing and Oden uses its Stock, as with no toad.
		spawn_setups = [{"money": 1}]
		setup_custom_queue(["hungry_traveler"])
		var oden: StallInstance = await place_stall("oden", slot_behind_path(1))
		_toad_at(2)
		await play_turns(2)
		assert_eq(_serves_of("hungry_traveler").size(), 1)
		assert_eq(_serves_of("hungry_traveler")[0].coins_after, 0, "Fee 1, no extra Coin")
		assert_eq(oden.current_stock, 0, "no Coin left for the extra: Stock used")
		assert_no_violations()

	func test_the_toad_covers_odens_fee_only():
		## 0 Coins at Oden: the toad covers the Fee 1 on entry, nothing is left for the
		## extra Coin, so Oden uses its Stock.
		spawn_setups = [{"money": 0}]
		setup_custom_queue(["hungry_traveler"])
		var oden: StallInstance = await place_stall("oden", slot_behind_path(1))
		_toad_at(2)
		await play_turns(2)
		assert_eq(_serves_of("hungry_traveler").size(), 1, "the toad's Coin paid the Fee")
		assert_eq(_serves_of("hungry_traveler")[0].coins_before, 1)
		assert_eq(_serves_of("hungry_traveler")[0].coins_after, 0)
		assert_eq(oden.current_stock, 0, "Stock used")
		assert_no_violations()

	func test_oden_without_a_toad_uses_stock():
		spawn_setups = [{"money": 1}]
		setup_custom_queue(["hungry_traveler"])
		var oden: StallInstance = await place_stall("oden", slot_behind_path(1))
		await play_turns(2)
		assert_eq(_serves_of("hungry_traveler")[0].coins_after, 0)
		assert_eq(oden.current_stock, 0, "no Coin left for the extra: Stock used")
		assert_no_violations()

	# --- Summons ---------------------------------------------------------------

	func test_cat_ladys_cat_eats_with_the_toads_coin():
		## Cat Lady Arrives with her Cat (a summon: 0 Coins, Food 1).
		setup_custom_queue(["cat_lady"])
		await place_stall("spicy_skewers", slot_behind_path(1))
		_toad_at(2)
		await run_level()
		var cat := _serves_of("cat")
		assert_eq(cat.size(), 1, "the summoned Cat ate")
		assert_eq(cat[0].coins_before, 1, "with the toad's Coin")
		assert_eq(cat[0].coins_after, 0)
		assert_has(ascended, "cat")
		assert_no_violations()

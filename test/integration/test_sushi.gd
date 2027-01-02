# test/integration/test_sushi.gd
extends "res://test/helpers/test_base.gd"

## Sushi (Hustler Common Stocked Food stall): Fee 2 · Fulfillment 1 · Stock 2 · Restock 3.
## "Serves 3 / 4 / 5 pieces of 1 Fulfillment each." (sushi_course: on_pre_serve, the generic
## multi_hit_serve effect with hits = the tier's pieces; no engine code names the stall.)
##
## A visit is one serve and one course. Once per visit: on_pre_serve (Closed, Bewitched,
## Fulfillment bonuses), the Fee 2, 1 Stock, the need type, and the Serve: and Depleted triggers
## after the last piece. Per piece: a separate fulfillment through
## BoardSystem.fulfill_guest_need (on_pre_fulfill: Refreshed doubles each piece, Numb
## lowers each piece and spends a stack while Food remains) and, if it fulfilled anything,
## its own Need fulfilled (the Monkey King clones, Tengu flips, the Tea Master Ascends on
## exactly 2) before the next piece. The first piece lands with the Fee in STALL_ENTRY's
## service pass; the follow-up pieces land when the serve's events are emitted
## (ServeResolver.emit_serve_events / _serve_follow_up_hits). The course is forced: a piece
## on a full Food need fulfills nothing and the guest keeps eating while other needs
## remain. It stops when the guest is Banished, Ascending, exiting, off the street or out
## of the stall (ServeResolver._can_take_next_hit).
##
## Turn timing (turn_test_base): a guest spawns at route index 0 and walks 1 tile a turn,
## so the first guest enters the stall behind index 1 on turn 2. A Stock 2 stall emptied on
## turn T restocks at the start of turn T + 3.

const STALL_ID: String = "sushi"
const SKILL_ID: String = "sushi_course"
const PIECES: Array[int] = [3, 4, 5]
const CARD_TEXT: String = "Serves %d pieces of 1 Fulfillment each."
const HeroSelectScreen = preload("res://src/ui/screens/hero_select/hero_select_screen.gd")
const PlainGuest = preload("res://test/helpers/test_plain_guest.gd")


class TestSushiData:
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
		assert_not_null(def, "sushi is loaded")
		assert_eq(def.card_type, "stall")
		assert_eq(def.hero_id, "hustler")
		assert_eq(def.rarity, "common")
		assert_eq(def.get_price(), BaseDefinition.RARITY_PRICES["common"], "Common price")
		assert_true(def.shopable)
		assert_eq(def.operation_model, "product", "Stocked")
		assert_eq(def.need_type, "food")
		assert_eq(def.tiers.size(), 3)
		for i in 3:
			var tier: StallTierData = def.tiers[i]
			assert_eq(tier.tier, i + 1)
			assert_eq(tier.cost_to_guest, 2, "T%d Fee 2" % (i + 1))
			assert_eq(tier.fulfillment, 1, "T%d Fulfillment 1 per piece" % (i + 1))
			assert_eq(tier.restock_amount, 2, "T%d Stock 2" % (i + 1))
			assert_eq(tier.restock_duration, 3, "T%d Restock 3" % (i + 1))
			assert_eq(tier.skill_data.map(func(e: Dictionary) -> String: return e.skill_id), [SKILL_ID],
				"T%d keeps the skill" % (i + 1))
			assert_eq(int(tier.skill_data[0].parameters.get("pieces")), PIECES[i], "T%d pieces" % (i + 1))

	func test_card_text():
		var def := _def()
		assert_eq(def.get_display_name(), "Sushi")
		for i in 3:
			assert_eq(def.get_tier_description(def.tiers[i]), CARD_TEXT % PIECES[i])
		assert_eq(def.get_description(), CARD_TEXT % 3, "the printed tier")

	func test_skill_is_the_generic_multi_hit_serve_effect():
		var skill := ContentRegistry.get_definition("skills", SKILL_ID) as SkillDefinition
		assert_eq(skill.trigger_type, "on_pre_serve", "the course is decided once, when the serve starts")
		assert_false(skill.global, "only its own serves")
		assert_eq(skill.owner_types, ["stall"] as Array[String])
		assert_eq(skill.conditions.size(), 0)
		assert_eq(skill.effects.size(), 1)
		assert_eq(skill.effects[0].get("type"), "multi_hit_serve")
		assert_eq(skill.effects[0].get("hits"), "{pieces}")
		assert_true(SkillEffectFactory.create(skill.effects[0]) is MultiHitServeEffect)

	func test_upgrades_raise_only_the_piece_count():
		var stall := create_stall(STALL_ID)
		register_stall(stall, Vector2i(1, 1))
		var guest := create_guest("samurai")
		register_guest(guest, Vector2i(1, 0))
		var skill: SkillInstance = stall.skill_instances[0]
		for i in 3:
			if i > 0:
				assert_true(stall.upgrade())
			assert_eq(stall.get_fulfillment(), 1, "Fulfillment stays 1")
			assert_eq(stall.get_cost_to_guest(), 2, "Fee stays 2")
			assert_eq(stall.current_stock, 2)
			assert_eq(stall.get_restock_duration(), 3)
			assert_eq(stall.skill_instances.size(), 1)
			assert_same(stall.skill_instances[0], skill, "the same skill instance carries over")
			var context = TriggerContext.create("on_pre_serve") \
				.with_guest(guest).with_stall(stall).with_source(guest).with_target(guest).with_service_result()
			fire_for("on_pre_serve", context, [guest, stall])
			assert_eq(context.service_result.hits, PIECES[i], "T%d serves %d pieces" % [i + 1, PIECES[i]])
			assert_eq(guest.current_money, 6, "nothing charged before the serve settles")

	func test_in_the_hustler_common_stall_pool_only():
		for hero_id: String in ["hustler", "tamer"]:
			GameManager.current_run = GameManager.RunState.new(
				ContentRegistry.get_definition("runs", "standard_run"),
				ContentRegistry.get_definition("heroes", hero_id))
			GameManager.current_run.deck = []
			var shop := ShopSystem.new()
			shop.setup(hero_id)
			var stall_ids: Array = shop._stall_pool.map(func(d: CardDefinition) -> String: return d.id)
			assert_eq(STALL_ID in stall_ids, hero_id == "hustler",
				"%s stall pool has Sushi: %s" % [hero_id, hero_id == "hustler"])

	func test_listed_as_a_hustler_card():
		var ids: Array = ShopSystem.get_hero_cards("hustler").map(func(d: CardDefinition) -> String: return d.id)
		assert_has(ids, STALL_ID)
		var tamer_ids: Array = ShopSystem.get_hero_cards("tamer").map(func(d: CardDefinition) -> String: return d.id)
		assert_does_not_have(tamer_ids, STALL_ID)
		assert_has(HeroSelectScreen.hero_card_names("hustler"), "Sushi")
		assert_does_not_have(HeroSelectScreen.hero_card_names("tamer"), "Sushi")


class TestMultiHitServeEffect:
	## The effect only records the hit count; TurnSystem lands the hits.
	extends "res://test/helpers/test_base.gd"

	func _context(stall: StallInstance, with_result: bool = true) -> TriggerContext:
		var context := TriggerContext.create("on_pre_serve").with_stall(stall).with_guest(create_guest("samurai"))
		if with_result:
			context.with_service_result()
		return context

	func _effect(hits: Variant) -> SkillEffect:
		return SkillEffectFactory.create({"type": "multi_hit_serve", "hits": hits})

	func test_a_serve_is_one_hit_by_default():
		var context := TriggerContext.create("on_pre_serve").with_service_result()
		assert_eq(context.service_result.hits, 1)

	func test_records_the_hit_count_without_changing_fulfillment():
		var context := _context(create_stall(STALL_ID))
		var result := _effect(4).execute(context, null)
		assert_true(result.success)
		assert_eq(context.service_result.hits, 4)
		assert_false(context.service_result.blocked, "an offer, not a block")
		assert_eq(context.service_result.fulfillment_bonus, 0, "Fulfillment unchanged")
		assert_eq(context.service_result.fulfillment_multiplier, 1.0)

	func test_works_on_every_operation_model():
		for stall_id: String in ["sushi", "footbath", "sumo_ring"]:
			var context := _context(create_stall(stall_id))
			assert_true(_effect(2).execute(context, null).success, "%s takes a course" % stall_id)
			assert_eq(context.service_result.hits, 2)

	func test_fails_outside_on_pre_serve():
		var result := _effect(3).execute(_context(create_stall(STALL_ID), false), null)
		assert_false(result.success)

	func test_needs_at_least_one_hit():
		var context := _context(create_stall(STALL_ID))
		assert_false(_effect(0).execute(context, null).success)
		assert_eq(context.service_result.hits, 1, "nothing recorded")

	func test_offers_do_not_stack():
		var context := _context(create_stall(STALL_ID))
		_effect(3).execute(context, null)
		_effect(5).execute(context, null)
		_effect(2).execute(context, null)
		assert_eq(context.service_result.hits, 5, "the longest course is kept")


class TestSushiTurns:
	## Through the real TurnSystem on the Act 1 street (1 lane). A ledger records every
	## Sushi visit: the Food each piece fulfilled (one Need fulfilled per piece, in order),
	## the Coins before and after, the Stock after, and checks that each visit charges
	## exactly the Fee 2 and fires Served once.
	extends "res://test/helpers/turn_test_base.gd"

	var sushi: StallInstance = null
	var visits: Array = []  # [{guest, id, turn, pieces, coins_before, coins_after, stock_after, food_after}]
	var ledger_errors: Array[String] = []
	var spawn_setups: Array = []  # per spawned non-summoned guest: {money, needs, statuses}
	var ascended: Array[GuestInstance] = []
	var clones: Array[GuestInstance] = []
	var clones_at_piece: Array[int] = []  # MK clones on the street after each of his pieces
	var depleted: int = 0
	var restocked: Array[int] = []
	var on_piece: Callable = Callable()  # (guest, piece index) after each piece's triggers
	var _pieces: Dictionary = {}  # GuestInstance -> [Food per piece] for the visit in progress
	var _coins_before: Dictionary = {}

	func before_each():
		super.before_each()
		PlainGuest.register()
		sushi = null
		visits.clear()
		ledger_errors.clear()
		spawn_setups.clear()
		ascended.clear()
		clones.clear()
		clones_at_piece.clear()
		depleted = 0
		restocked.clear()
		on_piece = Callable()
		_pieces.clear()
		_coins_before.clear()
		EventBus.guest_spawned.connect(_on_spawned)
		EventBus.guest_entered_stall.connect(_on_entered)
		EventBus.guest_need_fulfilled.connect(_on_need_fulfilled)
		EventBus.guest_served.connect(_on_served)
		EventBus.guest_ascended.connect(_on_ascended)
		EventBus.stall_depleted.connect(_on_depleted)
		EventBus.stall_restocked.connect(_on_restocked)

	func after_each():
		PlainGuest.unregister()
		EventBus.guest_spawned.disconnect(_on_spawned)
		EventBus.guest_entered_stall.disconnect(_on_entered)
		EventBus.guest_need_fulfilled.disconnect(_on_need_fulfilled)
		EventBus.guest_served.disconnect(_on_served)
		EventBus.guest_ascended.disconnect(_on_ascended)
		EventBus.stall_depleted.disconnect(_on_depleted)
		EventBus.stall_restocked.disconnect(_on_restocked)
		await super.after_each()

	# --- Ledger -------------------------------------------------------------

	func _on_spawned(guest) -> void:
		if guest.is_summoned():
			if guest.definition.id == "monkey_king":
				clones.append(guest)
			return
		if spawn_setups.is_empty():
			return
		var setup: Dictionary = spawn_setups.pop_front()
		if setup.has("money"):
			guest.current_money = setup.money
		if setup.has("needs"):
			guest.current_needs = setup.needs.duplicate()
			guest.initial_needs = setup.needs.duplicate()
		for status_id: String in setup.get("statuses", {}):
			BoardSystem.inflict_status(guest, status_id, setup.statuses[status_id])

	func _on_entered(guest, stall) -> void:
		if stall == sushi:
			_coins_before[guest] = guest.current_money
			_pieces[guest] = []

	func _on_need_fulfilled(guest, need_type, amount, source = null) -> void:
		# Connected after TriggerSystem, so the piece's Need fulfilled: skills have run.
		if sushi == null or source != sushi:
			return
		if need_type != "food":
			ledger_errors.append("Sushi fulfilled %s for %s" % [need_type, guest.instance_id])
		if not _pieces.has(guest):
			ledger_errors.append("%s fulfilled outside a visit" % guest.instance_id)
			return
		_pieces[guest].append(amount)
		if guest.definition.id == "monkey_king" and not guest.is_summoned():
			clones_at_piece.append(clones.size())
		if on_piece.is_valid():
			on_piece.call(guest, _pieces[guest].size())

	func _on_served(guest, stall, _need_type) -> void:
		if stall != sushi:
			return
		if not _pieces.has(guest):
			ledger_errors.append("%s served twice in one visit" % guest.instance_id)
			return
		var before: int = _coins_before.get(guest, -1)
		visits.append({"guest": guest, "id": guest.definition.id, "turn": TurnSystem.current_turn,
			"pieces": _pieces[guest], "coins_before": before, "coins_after": guest.current_money,
			"stock_after": stall.current_stock, "food_after": guest.get_remaining_need("food")})
		_pieces.erase(guest)
		if before - guest.current_money != 2:
			ledger_errors.append("%s paid %d on turn %d, expected the Fee 2 once" % [
				guest.instance_id, before - guest.current_money, TurnSystem.current_turn])

	func _on_ascended(guest) -> void:
		ascended.append(guest)

	func _on_depleted(stall) -> void:
		if stall == sushi:
			depleted += 1

	func _on_restocked(stall) -> void:
		if stall == sushi:
			restocked.append(TurnSystem.current_turn)

	# --- Helpers ------------------------------------------------------------

	func _place_at_tier(tier: int, path_index: int = 1) -> void:
		for i in tier:
			sushi = await place_stall(STALL_ID, slot_behind_path(path_index))
		assert_eq(sushi.current_tier, tier)

	func _visits_of(guest_id: String) -> Array:
		return visits.filter(func(v): return v.id == guest_id and not v.guest.is_summoned())

	func _visit(guest_id: String) -> Dictionary:
		var found := _visits_of(guest_id)
		assert_eq(found.size(), 1, "one %s visit: %s" % [guest_id, visits])
		return found[0] if not found.is_empty() else {"pieces": [], "guest": null}

	func _assert_clean() -> void:
		assert_eq(ledger_errors, [] as Array[String], "every visit pays the Fee 2 once: %s" % [visits])
		assert_eq(_pieces, {}, "every course ended in Served")
		assert_no_violations()

	# --- The course -----------------------------------------------------------

	func test_a_full_course():
		## Samurai F4 J2, 6 Coins at T1: 3 pieces of 1 Food, Fee 2 once, 1 Stock.
		setup_custom_queue(["samurai"])
		await _place_at_tier(1)
		await run_level()
		var visit := _visit("samurai")
		assert_eq(visit.turn, 2)
		assert_eq(visit.pieces, [1, 1, 1], "three separate hits of 1")
		assert_eq(visit.food_after, 1)
		assert_eq(visit.coins_after, 4, "Fee 2 once (6 -> 4)")
		assert_eq(visit.stock_after, 1, "Stock 2 -> 1")
		assert_eq(depleted, 0)
		_assert_clean()

	func test_tier_piece_counts(tier = use_parameters([1, 2, 3])):
		## A guest with Food 9 (and Joy left, so it never Ascends) eats 3 / 4 / 5 pieces.
		spawn_setups = [{"needs": {"food": 9, "joy": 2}, "money": 5}]
		setup_custom_queue(["samurai"])
		await _place_at_tier(tier)
		await run_level()
		var visit := _visit("samurai")
		var pieces: int = PIECES[tier - 1]
		var expected: Array = []
		expected.resize(pieces)
		expected.fill(1)
		assert_eq(visit.pieces, expected, "T%d: %d pieces" % [tier, pieces])
		assert_eq(visit.food_after, 9 - pieces)
		assert_eq(visit.coins_after, 3, "Fee 2 once, whatever the tier")
		assert_eq(visit.stock_after, 1, "1 Stock per visit")
		_assert_clean()

	func test_the_fee_is_charged_once_per_visit():
		## A 2-Coin guest can pay for a T3 course of 5 pieces: the Fee is per visit.
		spawn_setups = [{"needs": {"food": 6, "joy": 1}, "money": 2}]
		setup_custom_queue(["samurai"])
		await _place_at_tier(3)
		await run_level()
		var visit := _visit("samurai")
		assert_eq(visit.pieces, [1, 1, 1, 1, 1])
		assert_eq(visit.coins_after, 0, "2 -> 0: one Fee for five pieces")
		_assert_clean()

	func test_a_guest_who_cant_pay_the_fee_walks_past():
		spawn_setups = [{"money": 1}]
		setup_custom_queue(["samurai"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(visits, [], "Fee 2 is out of reach")
		assert_eq(sushi.current_stock, 2)
		_assert_clean()

	func test_stock_drops_by_one_per_visit_and_restocks_in_3_turns():
		## Three F3 guests one turn apart: two courses empty the Stock 2 on turns 2 and 3;
		## the third guest walks past on turn 4 while it restocks (start of turn 6).
		setup_custom_queue(["hungry_traveler", "hungry_traveler", "hungry_traveler"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(visits.map(func(v): return v.stock_after), [1, 0], "1 Stock per course: %s" % [visits])
		assert_eq(visits.map(func(v): return v.pieces), [[1, 1, 1], [1, 1, 1]])
		assert_eq(depleted, 1, "Depleted once, after the second course")
		assert_eq(sushi.restock_cooldown, 0)
		assert_eq(restocked, [6], "emptied on turn 3, restocked at the start of turn 6")
		_assert_clean()

	func test_serve_triggers_fire_once_after_the_last_piece():
		## Spicy Skewers' Serve: Apply 4 Numb, attached to Sushi: it fires once, after
		## the course, so no piece of this visit is lowered.
		## (The Samurai is status-immune, so the status tests use a plain guest, F3 J3, 5 Coins.)
		spawn_setups = [{"needs": {"food": 5, "joy": 2}}]
		setup_custom_queue([PlainGuest.ID])
		await _place_at_tier(1)
		var skill := SkillInstance.new(ContentRegistry.get_definition("skills", "spicy_skewers_apply_numb"), sushi)
		skill.parameter_overrides["stacks"] = 4
		sushi.skill_instances.append(skill)
		TriggerSystem.register_skill(skill)
		var served_at: Array = []
		var count_serves := func(guest, stall, _need_type) -> void:
			if stall == sushi:
				served_at.append(guest.get_status("numb").stacks if guest.has_status("numb") else 0)
		EventBus.guest_served.connect(count_serves)
		await play_turns(3)
		EventBus.guest_served.disconnect(count_serves)
		var visit := _visit(PlainGuest.ID)
		assert_eq(visit.pieces, [1, 1, 1], "no piece lowered: Numb lands after the course")
		assert_eq(served_at, [4], "Served once; its Numb lands then")
		_assert_clean()

	# --- Forced course ----------------------------------------------------------

	func test_a_one_food_guest_still_pays_for_and_eats_the_whole_course():
		## The trap: Food 1 and Joy 3 left at T3. The first piece fills Food; the other
		## four are still eaten (they fulfill nothing), and the Fee and the Stock are spent.
		spawn_setups = [{"needs": {"food": 1, "joy": 3}, "money": 3}]
		setup_custom_queue(["samurai"])
		await _place_at_tier(3)
		await run_level()
		var visit := _visit("samurai")
		assert_eq(visit.pieces, [1], "one Need fulfilled; pieces on a full need fulfill nothing")
		assert_eq(visit.food_after, 0)
		assert_eq(visit.coins_after, 1, "the full Fee 2")
		assert_eq(visit.stock_after, 1, "a whole Stock for one Food")
		_assert_clean()

	func test_refreshed_doubles_every_piece_and_overfulfills():
		## Refreshed (x2 per fulfillment), Food 3 and Joy 2 left at T1: 2, then 2 more on
		## Food 1 (not clamped: -1); the third piece finds Food full and fulfills nothing.
		spawn_setups = [{"needs": {"food": 3, "joy": 2}, "statuses": {"refreshed": 1}}]
		setup_custom_queue([PlainGuest.ID])
		await _place_at_tier(1)
		await run_level()
		var visit := _visit(PlainGuest.ID)
		assert_eq(visit.pieces, [2, 2], "every piece doubled")
		assert_eq(visit.food_after, -1, "needs are not clamped")
		_assert_clean()

	func test_refreshed_doubles_a_long_course():
		spawn_setups = [{"needs": {"food": 12, "joy": 2}, "statuses": {"refreshed": 1}}]
		setup_custom_queue([PlainGuest.ID])
		await _place_at_tier(3)
		await run_level()
		var visit := _visit(PlainGuest.ID)
		assert_eq(visit.pieces, [2, 2, 2, 2, 2], "five pieces of 2")
		assert_eq(visit.food_after, 2)
		_assert_clean()

	func test_numb_lowers_each_piece_and_spends_a_stack_per_piece():
		## 2 Numb, Food 6 at T1: pieces 1 and 2 are lowered to 0 (2 stacks spent), the
		## third fulfills 1.
		spawn_setups = [{"needs": {"food": 6, "joy": 1}, "statuses": {"numb": 2}}]
		setup_custom_queue([PlainGuest.ID])
		await _place_at_tier(1)
		await run_level()
		var visit := _visit(PlainGuest.ID)
		assert_eq(visit.pieces, [1], "two pieces lowered to 0, one fulfills 1")
		assert_eq(visit.food_after, 5)
		assert_false(visit.guest.has_status("numb"), "both stacks spent")
		_assert_clean()

	func test_numb_spends_one_stack_per_piece_not_per_visit():
		spawn_setups = [{"needs": {"food": 6, "joy": 1}, "statuses": {"numb": 4}}]
		setup_custom_queue([PlainGuest.ID])
		await _place_at_tier(1)
		await play_turns(3)
		var visit := _visit(PlainGuest.ID)
		assert_eq(visit.pieces, [], "all three pieces lowered to 0")
		assert_eq(visit.food_after, 6)
		assert_eq(visit.guest.get_status("numb").stacks, 1, "4 - 3: one stack per piece")
		_assert_clean()

	func test_bewitched_is_checked_once_and_zeroes_every_piece():
		## Bewitched is an on_pre_serve check: one stack per serve, and a blocked
		## fulfillment zeroes the whole course; the Fee and Stock are still spent.
		setup_custom_queue([PlainGuest.ID])
		var bewitch := func(turn: int) -> void:
			if turn != 1:
				return
			var plain: GuestInstance = BoardSystem.active_guests[0]
			BoardSystem.inflict_status(plain, "bewitched", 2)
			for skill in plain.skill_instances:
				if skill.definition.id == "bewitched_block_fulfillment":
					skill.parameter_overrides["chance"] = 1.0
		await _place_at_tier(1)
		await play_turns(3, bewitch)
		var visit := _visit(PlainGuest.ID)
		assert_eq(visit.pieces, [], "no piece fulfills anything")
		assert_eq(visit.food_after, base_need(PlainGuest.ID, "food"))
		assert_eq(visit.coins_after, 3, "the Fee 2 is paid (5 -> 3)")
		assert_eq(visit.stock_after, 1)
		assert_eq(visit.guest.get_status("bewitched").stacks, 1, "one stack spent for the whole course")
		_assert_clean()

	# --- Stopping mid-course ---------------------------------------------------

	func test_stops_when_the_guest_ascends_mid_course():
		## Tea Master F3 J3, 3 Coins, Refreshed at T1: the first piece fulfills exactly 2,
		## so Perfectionist Ascends him (force_ascend) and no further piece lands.
		spawn_setups = [{"statuses": {"refreshed": 1}}]
		setup_custom_queue(["tea_master"])
		await _place_at_tier(1)
		await run_level()
		var visit := _visit("tea_master")
		assert_eq(visit.pieces, [2], "one piece, then he Ascends")
		assert_eq(visit.food_after, 1)
		assert_eq(visit.coins_after, 1, "the Fee 2 once")
		assert_true(visit.guest in ascended)
		_assert_clean()

	func test_a_guest_whose_needs_are_all_met_ascends_after_paying_once():
		## Hungry Traveler F3, 3 Coins at T3: three pieces fill his only need, so he is
		## Ascending and the course ends there (_can_take_next_hit); pieces 4 and 5 would
		## land on a full need and fulfill nothing anyway. He still paid the whole Fee 2.
		setup_custom_queue(["hungry_traveler"])
		await _place_at_tier(3)
		await run_level()
		var visit := _visit("hungry_traveler")
		assert_eq(visit.pieces, [1, 1, 1])
		assert_eq(visit.coins_after, 1)
		assert_true(visit.guest in ascended)
		_assert_clean()

	func test_stops_when_the_guest_is_banished_mid_course():
		## A Need fulfilled: reaction that Banishes the guest after the first piece: the
		## course stops there and the guest is swept as Banished, not Ascended.
		spawn_setups = [{"needs": {"food": 9, "joy": 2}}]
		on_piece = func(guest, piece: int) -> void:
			if piece == 1:
				BoardSystem.banish_guest(guest)
		var banished: Array = []
		var record_banish := func(guest) -> void: banished.append(guest)
		EventBus.guest_banished.connect(record_banish)
		setup_custom_queue([PlainGuest.ID])
		await _place_at_tier(3)
		await run_level()
		EventBus.guest_banished.disconnect(record_banish)
		var visit := _visit(PlainGuest.ID)
		assert_eq(visit.pieces, [1], "no piece after the Banish")
		assert_eq(visit.food_after, 8)
		assert_eq(banished, [visit.guest])
		assert_false(visit.guest in ascended)
		assert_eq(sushi.current_occupants, [], "no seat leaks")
		_assert_clean()

	# --- Entry rules -----------------------------------------------------------

	func test_the_taster_enters_fulfillment_1_sushi():
		## Taster F2 J1, 3 Coins: enters only Fulfillment-1 stalls. Two pieces fill Food, the
		## third is eaten for nothing (Joy remains).
		setup_custom_queue(["taster"])
		await _place_at_tier(1)
		await run_level()
		var visit := _visit("taster")
		assert_eq(visit.pieces, [1, 1])
		assert_eq(visit.food_after, 0)
		assert_eq(visit.coins_after, 1, "Fee 2 (3 -> 1)")
		_assert_clean()

	func test_a_closed_sushi_blocks_the_whole_course():
		setup_custom_queue(["samurai"])
		await _place_at_tier(1)
		var close_on_entry := func(_guest, stall) -> void:
			if stall == sushi:
				BoardSystem.inflict_status(sushi, "closed", 1)
		EventBus.guest_entered_stall.connect(close_on_entry)
		await play_turns(3)
		EventBus.guest_entered_stall.disconnect(close_on_entry)
		assert_eq(visits, [], "blocked: no piece, no Served")
		assert_eq(sushi.current_stock, 2, "no Stock spent")
		var samurai: GuestInstance = BoardSystem.active_guests[0]
		assert_eq(samurai.current_money, 6, "no Fee")
		assert_eq(samurai.get_remaining_need("food"), 4)
		_pieces.clear()  # the blocked visit never reaches Served
		_assert_clean()

	# --- Bosses ----------------------------------------------------------------

	func test_monkey_king_clones_on_every_piece():
		## Monkey King F3 J3, 8 Coins at T1: each piece fulfills 1 with needs remaining, so
		## each clones him, before the next piece lands.
		setup_custom_queue(["monkey_king"])
		await _place_at_tier(1)
		await play_turns(3)
		var visit := _visit("monkey_king")
		assert_eq(visit.pieces, [1, 1, 1])
		assert_eq(clones_at_piece, [1, 2, 3] as Array[int], "one clone per piece, in order")
		assert_eq(visit.food_after, 0)
		_assert_clean()

	func test_tengu_flips_after_the_first_piece():
		## Tengu (Food 6): the first piece's Need fulfilled flips the rest of its Food (5)
		## into Joy, so the other two pieces find no Food.
		spawn_setups = [{"needs": {"food": 6}}]
		setup_custom_queue(["tengu"])
		await _place_at_tier(1)
		await play_turns(3)
		var visit := _visit("tengu")
		assert_eq(visit.pieces, [1], "one piece fulfills Food")
		assert_eq(visit.food_after, 0, "Food flipped")
		assert_eq(visit.guest.get_remaining_need("joy"), 5, "into Joy")
		assert_eq(visit.coins_after, 6, "one Fee (8 -> 6)")
		_assert_clean()

	# --- Other operation models -------------------------------------------------

	func test_a_course_on_a_service_stall():
		## The generic effect on a Service stall: Footbath (Joy 2, Fee 2, 3 turns at T1)
		## given sushi_course (3 hits) serves 2 + 2 + 2 Joy at the end of the round, for one Fee.
		spawn_setups = [{"needs": {"joy": 7, "food": 1}, "money": 5}]
		setup_custom_queue([PlainGuest.ID])
		var footbath := await place_stall("footbath", slot_behind_path(1))
		var skill := SkillInstance.new(ContentRegistry.get_definition("skills", SKILL_ID), footbath)
		footbath.skill_instances.append(skill)
		TriggerSystem.register_skill(skill)
		var hits: Array = []
		var coins_at_serve: Array = []
		var record_hit := func(_guest, need_type, amount, source = null) -> void:
			if source == footbath:
				hits.append([need_type, amount])
		var record_serve := func(guest, stall, _need_type) -> void:
			if stall == footbath:
				coins_at_serve.append(guest.current_money)
		EventBus.guest_need_fulfilled.connect(record_hit)
		EventBus.guest_served.connect(record_serve)
		await run_level()
		EventBus.guest_need_fulfilled.disconnect(record_hit)
		EventBus.guest_served.disconnect(record_serve)
		assert_eq(hits, [["joy", 2], ["joy", 2], ["joy", 2]], "three hits of Fulfillment 2")
		assert_eq(coins_at_serve, [3], "Served once, Fee 2 once (5 -> 3)")
		assert_eq(footbath.current_occupants, [])
		assert_no_violations()

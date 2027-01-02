# test/integration/test_oden.gd
extends "res://test/helpers/turn_test_base.gd"

## Oden (Hustler Common Stocked Food stall): Fee 1 · Fulfillment 2/3/4 · Stock 1 · Restock 3.
## "Serve: If the guest can, it pays +1 Coin instead of using Stock." (oden_coins_instead_of_stock,
## the generic pay_coins_instead_of_stock effect: on_pre_serve records the offer in
## service_result, ServeResolver._use_stock_for_serve settles it after the Fee.)
##
## Turn timing (turn_test_base): a guest spawns at route index 0 and walks 1 tile a
## turn, so the first guest enters the stall behind index 1 on turn 2. A Stock 1 stall
## emptied on turn T restocks at the start of turn T + 3.

const SKILL_ID: String = "oden_coins_instead_of_stock"


class TestOdenData:
	extends "res://test/helpers/test_base.gd"

	func test_tier_stats():
		var def := ContentRegistry.get_definition("stalls", "oden") as StallDefinition
		assert_not_null(def, "oden is loaded")
		assert_eq(def.hero_id, "hustler")
		assert_eq(def.rarity, "common")
		assert_eq(def.operation_model, "product", "Stocked")
		assert_eq(def.need_type, "food")
		assert_eq(def.tiers.size(), 3)
		var fulfillments := [2, 3, 4]
		for i in 3:
			var tier: StallTierData = def.tiers[i]
			assert_eq(tier.tier, i + 1)
			assert_eq(tier.cost_to_guest, 1, "T%d Fee 1" % (i + 1))
			assert_eq(tier.fulfillment, fulfillments[i], "T%d Fulfillment" % (i + 1))
			assert_eq(tier.restock_amount, 1, "T%d Stock 1" % (i + 1))
			assert_eq(tier.restock_duration, 3, "T%d Restock 3" % (i + 1))
			assert_eq(tier.skill_data.map(func(e: Dictionary) -> String: return e.skill_id), [SKILL_ID],
				"T%d keeps the skill" % (i + 1))

	func test_card_text():
		var def := ContentRegistry.get_definition("stalls", "oden") as StallDefinition
		assert_eq(def.get_display_name(), "Oden")
		for tier in def.tiers:
			assert_eq(def.get_tier_description(tier), "Serve: If the guest can, it pays +1 Coin instead of using Stock.")

	func test_upgrades_keep_the_skill_and_change_only_fulfillment():
		var stall := create_stall("oden")
		register_stall(stall, Vector2i(1, 1))
		var skill: SkillInstance = stall.skill_instances[0]
		for expected_value in [3, 4]:
			assert_true(stall.upgrade())
			assert_eq(stall.get_fulfillment(), expected_value)
			assert_eq(stall.get_cost_to_guest(), 1)
			assert_eq(stall.current_stock, 1)
			assert_eq(stall.get_restock_duration(), 3)
			assert_eq(stall.skill_instances.size(), 1)
			assert_same(stall.skill_instances[0], skill, "the same skill instance carries over")

	func test_shop_pools():
		var saved_run = GameManager.current_run
		for hero_id: String in ["hustler", "tamer"]:
			GameManager.current_run = GameManager.RunState.new(
				ContentRegistry.get_definition("runs", "standard_run"),
				ContentRegistry.get_definition("heroes", hero_id))
			GameManager.current_run.deck = []
			var shop := ShopSystem.new()
			shop.setup(hero_id)
			var ids: Array = shop._stall_pool.map(func(d: CardDefinition) -> String: return d.id)
			assert_eq("oden" in ids, hero_id == "hustler", "%s stall pool has Oden: %s" % [hero_id, hero_id == "hustler"])
		GameManager.current_run = saved_run


class TestPreServeOffer:
	## on_pre_serve only records the offer: nothing is charged and no Stock moves until
	## TurnSystem settles the serve, so a skill that blocks the serve costs the guest nothing.
	extends "res://test/helpers/test_base.gd"

	var guest: GuestInstance
	var oden: StallInstance

	func before_each():
		super.before_each()
		guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(1, 0))
		oden = create_stall("oden")
		register_stall(oden, Vector2i(1, 1))

	func _pre_serve(stall: StallInstance) -> Dictionary:
		var context = TriggerContext.create("on_pre_serve") \
			.with_guest(guest).with_stall(stall).with_source(guest).with_target(guest).with_service_result()
		fire_for("on_pre_serve", context, [guest, stall])
		return context.service_result

	func test_records_the_offer_without_charging():
		var result := _pre_serve(oden)
		assert_eq(result.coins_instead_of_stock, 1)
		assert_false(result.blocked)
		assert_eq(guest.current_money, 3, "no Coin charged before the serve settles")
		assert_eq(oden.current_stock, 1)

	func test_a_closed_stall_blocks_the_serve_and_still_charges_nothing():
		BoardSystem.inflict_status(oden, "closed", 1)
		var result := _pre_serve(oden)
		assert_true(result.blocked, "Closed blocks the serve")
		assert_eq(guest.current_money, 3)
		assert_eq(oden.current_stock, 1)

	func test_no_offer_without_the_skill():
		var result := _pre_serve(create_stall("spicy_skewers"))
		assert_eq(result.coins_instead_of_stock, 0)

	func test_the_effect_needs_a_stocked_stall():
		var effect := SkillEffectFactory.create({"type": "pay_coins_instead_of_stock", "amount": 1})
		assert_true(effect is PayCoinsInsteadOfStockEffect)
		var context = TriggerContext.create("on_pre_serve") \
			.with_guest(guest).with_stall(create_stall("footbath")).with_service_result()
		var result := effect.execute(context, null)
		assert_false(result.success, "a Service stall has no Stock to waive")
		assert_eq(context.service_result.coins_instead_of_stock, 0)

	func test_offers_do_not_stack():
		var effect := SkillEffectFactory.create({"type": "pay_coins_instead_of_stock", "amount": 1})
		var dearer := SkillEffectFactory.create({"type": "pay_coins_instead_of_stock", "amount": 2})
		var context = TriggerContext.create("on_pre_serve") \
			.with_guest(guest).with_stall(oden).with_service_result()
		effect.execute(context, null)
		dearer.execute(context, null)
		effect.execute(context, null)
		assert_eq(context.service_result.coins_instead_of_stock, 2, "the dearest offer is kept")


class TestOdenTurns:
	extends "res://test/helpers/turn_test_base.gd"

	var served: Array = []  # [{guest, money_after, stock_after, cooldown_after}] per serve
	var fulfilled: Dictionary = {}  # need_type -> total fulfilled
	var depleted: int = 0
	var restocked: Array = []  # turn numbers of Oden restocks
	var brush_draws: int = 0
	var spawn_money: Array = []  # Coins to give each spawned guest, in spawn order (empty: base)
	var oden: StallInstance = null
	var _restock_window: bool = false

	func before_each():
		super.before_each()
		served.clear()
		fulfilled.clear()
		restocked.clear()
		spawn_money.clear()
		depleted = 0
		brush_draws = 0
		oden = null
		_restock_window = false
		EventBus.guest_served.connect(_on_guest_served)
		EventBus.guest_need_fulfilled.connect(_on_need_fulfilled)
		EventBus.stall_depleted.connect(_on_depleted)
		EventBus.stall_restocked.connect(_on_restocked)
		EventBus.guest_spawned.connect(_on_spawned)
		EventBus.turn_started.connect(_on_turn_started)
		EventBus.phase_changed.connect(_on_phase)
		EventBus.card_drawn.connect(_on_card_drawn)

	func after_each():
		EventBus.guest_served.disconnect(_on_guest_served)
		EventBus.guest_need_fulfilled.disconnect(_on_need_fulfilled)
		EventBus.stall_depleted.disconnect(_on_depleted)
		EventBus.stall_restocked.disconnect(_on_restocked)
		EventBus.guest_spawned.disconnect(_on_spawned)
		EventBus.turn_started.disconnect(_on_turn_started)
		EventBus.phase_changed.disconnect(_on_phase)
		EventBus.card_drawn.disconnect(_on_card_drawn)
		await super.after_each()

	func _on_guest_served(guest, stall, _need_type) -> void:
		served.append({"guest": guest.definition.id, "stall": stall.definition.id,
			"money_after": guest.current_money, "stock_after": stall.current_stock,
			"cooldown_after": stall.restock_cooldown})

	func _on_need_fulfilled(_guest, need_type, amount, _source = null) -> void:
		fulfilled[need_type] = fulfilled.get(need_type, 0) + amount

	func _on_depleted(stall) -> void:
		if stall == oden:
			depleted += 1

	func _on_restocked(stall) -> void:
		if stall == oden:
			restocked.append(TurnSystem.current_turn)

	func _on_spawned(guest) -> void:
		if not spawn_money.is_empty():
			guest.current_money = spawn_money.pop_front()

	# Magic Brush draws inside stall_restocked, which TURN_START emits right after
	# turn_started (and after the turn's own draw); count draws in that window.
	func _on_turn_started(_turn: int) -> void:
		_restock_window = true

	func _on_phase(_phase: String) -> void:
		_restock_window = false

	func _on_card_drawn(_card) -> void:
		if _restock_window:
			brush_draws += 1

	func _with_magic_brush() -> void:
		register_relic(create_relic("magic_brush"), slot_behind_path(6))
		var card_def = ContentRegistry.get_card_definition("barley_tea")
		for i in 40:
			var card := CardInstance.new(card_def)
			card.location = CardInstance.Location.DECK
			deck_system.draw_pile.append(card)

	func _empty_hand(_turn: int) -> void:
		deck_system.hand.clear()  # stay under the hand limit

	func _enhance(stall: StallInstance, enhancement_id: String) -> void:
		var enhancement: EnhancementDefinition = ContentRegistry.get_definition("enhancements", enhancement_id)
		stall.add_enhancements([enhancement], true)

	func _raise_fee(stall: StallInstance, amount: int) -> void:
		stall.modifier_stack.add_modifier(StatModifier.new("cost_to_guest", StatModifier.Operation.ADD, amount, null))

	# --- Rich and poor guests ------------------------------------------------

	func test_rich_guest_pays_the_extra_coin_and_oden_keeps_its_stock():
		_with_magic_brush()
		setup_custom_queue(["hungry_traveler"])  # F3, 3 Coins
		oden = await place_stall("oden", slot_behind_path(1))
		await run_level(_empty_hand)

		assert_eq(served.size(), 1)
		assert_eq(served[0].money_after, 1, "Fee 1 + 1 extra Coin (3 -> 1)")
		assert_eq(served[0].stock_after, 1, "no Stock spent")
		assert_eq(served[0].cooldown_after, 0, "no Restock started")
		assert_eq(fulfilled.get("food", 0), 2, "T1 Fulfillment 2; the extra Coin buys no Fulfillment")
		assert_eq(depleted, 0)
		assert_eq(restocked, [], "never Restocks")
		assert_eq(brush_draws, 0, "so Magic Brush never draws")
		assert_eq(oden.current_stock, 1)
		assert_no_violations()

	func test_poor_guest_spends_the_stock_and_oden_restocks_in_3_turns():
		_with_magic_brush()
		spawn_money = [1]
		setup_custom_queue(["hungry_traveler"])  # F3, given 1 Coin
		oden = await place_stall("oden", slot_behind_path(1))
		await run_level(_empty_hand)

		assert_eq(served.size(), 1)
		assert_eq(served[0].money_after, 0, "pays the Fee only (1 -> 0)")
		assert_eq(served[0].stock_after, 0, "Stock 1 -> 0")
		assert_eq(served[0].cooldown_after, 3, "3-turn Restock")
		assert_eq(fulfilled.get("food", 0), 2, "Fulfillment 2 all the same")
		assert_eq(depleted, 1)
		assert_eq(restocked, [5], "served on turn 2, restocked at the start of turn 5")
		assert_eq(brush_draws, 1, "Magic Brush draws on that Restock")
		assert_eq(oden.current_stock, 1)
		assert_no_violations()

	func test_rich_guests_in_a_row_keep_oden_open_nonstop():
		setup_custom_queue(["hungry_traveler", "hungry_traveler", "hungry_traveler", "hungry_traveler"])
		oden = await place_stall("oden", slot_behind_path(1))
		await run_level()

		assert_eq(served.size(), 4, "every guest is served: %s" % [served])
		for s in served:
			assert_eq(s.stall, "oden")
			assert_eq(s.money_after, 1)
			assert_eq(s.stock_after, 1)
			assert_eq(s.cooldown_after, 0)
		assert_eq(depleted, 0, "zero Restock all Night")
		assert_eq(restocked, [])
		assert_no_violations()

	func test_a_poor_guest_closes_oden_for_the_rich_guest_behind():
		spawn_money = [1, 3]
		setup_custom_queue(["hungry_traveler", "hungry_traveler"])
		oden = await place_stall("oden", slot_behind_path(1))
		await place_stall("red_bean", slot_behind_path(3))  # Food 1, Fee 1
		await run_level()

		var stalls: Array = served.map(func(s): return s.stall)
		assert_eq(stalls, ["oden", "red_bean"],
			"the first guest is out of Coins; the second walks past the restocking Oden: %s" % [served])
		assert_eq(served[1].money_after, 2, "the rich guest pays Red Bean's Fee 1 (3 -> 2)")
		assert_eq(depleted, 1)
		assert_no_violations()

	func test_t2_serves_3_and_still_waives_the_stock():
		setup_custom_queue(["hungry_traveler"])
		oden = await place_stall("oden", slot_behind_path(1))
		await place_stall("oden", slot_behind_path(1))  # upgrade to T2
		assert_eq(oden.current_tier, 2)
		await run_level()

		assert_eq(fulfilled.get("food", 0), 3, "T2 Fulfillment 3")
		assert_eq(served[0].money_after, 1)
		assert_eq(served[0].stock_after, 1)
		assert_eq(GameManager.reputation, 10, "F3 fulfilled: Ascends")
		assert_no_violations()

	# --- Entry rules -----------------------------------------------------------

	func test_noble_enters_oden_and_pays_the_extra_coin():
		setup_custom_queue(["noble"])  # F3 J3, 10 Coins, refuses Free stalls
		oden = await place_stall("oden", slot_behind_path(1))
		await run_level()

		assert_eq(served.map(func(s): return s.stall), ["oden"], "Fee 1: not Free, so he enters")
		assert_eq(served[0].money_after, 8, "Fee 1 + 1 extra (10 -> 8)")
		assert_eq(served[0].stock_after, 1)
		assert_no_violations()

	func test_taster_skips_oden():
		setup_custom_queue(["taster"])  # enters only Fulfillment-1 stalls
		oden = await place_stall("oden", slot_behind_path(1))
		await place_stall("barley_tea", slot_behind_path(2))
		await run_level()

		assert_eq(served.map(func(s): return s.stall), ["barley_tea"], "Fulfillment 2: the Taster walks past")
		assert_eq(oden.current_stock, 1)
		assert_no_violations()

	# --- Enhancements ----------------------------------------------------------

	func test_bargain_free_oden_spends_stock_on_a_0_coin_guest():
		spawn_money = [0]
		setup_custom_queue(["hungry_traveler"])  # F3, given 0 Coins
		oden = await place_stall("oden", slot_behind_path(1))
		_enhance(oden, "bargain")
		assert_eq(oden.get_cost_to_guest(), 0, "Bargain: Fee 1 - 1 = Free")
		assert_eq(oden.get_fulfillment(), 2, "Bargain leaves Fulfillment alone")
		await run_level()

		assert_eq(served.size(), 1, "a 0-Coin guest can enter a Free Oden")
		assert_eq(served[0].money_after, 0)
		assert_eq(served[0].stock_after, 0, "nothing left to pay with: Stock spent")
		assert_eq(served[0].cooldown_after, 3)
		assert_no_violations()

	func test_bargain_free_oden_keeps_stock_for_a_1_coin_guest():
		spawn_money = [1]
		setup_custom_queue(["hungry_traveler"])
		oden = await place_stall("oden", slot_behind_path(1))
		_enhance(oden, "bargain")
		await run_level()

		assert_eq(served[0].money_after, 0, "Fee 0 + 1 extra (1 -> 0)")
		assert_eq(served[0].stock_after, 1)
		assert_eq(fulfilled.get("food", 0), 2)
		assert_no_violations()

	func test_a_raised_fee_checks_coins_left_after_it():
		spawn_money = [2, 3]
		setup_custom_queue(["hungry_traveler", "hungry_traveler"])
		oden = await place_stall("oden", slot_behind_path(1))
		_raise_fee(oden, 1)
		assert_eq(oden.get_cost_to_guest(), 2, "a live Fee 2")
		await run_level()

		assert_eq(served.size(), 1, "the second guest finds Oden restocking: %s" % [served])
		assert_eq(served[0].money_after, 0, "2 Coins pay the Fee 2 and nothing more")
		assert_eq(served[0].stock_after, 0, "so the Stock is spent")
		assert_no_violations()

	func test_a_rich_guest_pays_a_raised_fee_2_plus_1():
		spawn_money = [3]
		setup_custom_queue(["hungry_traveler"])
		oden = await place_stall("oden", slot_behind_path(1))
		_raise_fee(oden, 1)
		await run_level()

		assert_eq(served[0].money_after, 0, "Fee 2 + 1 extra (3 -> 0)")
		assert_eq(served[0].stock_after, 1)
		assert_no_violations()

	# --- Blocked and zeroed serves ---------------------------------------------

	func test_a_blocked_serve_charges_nothing_and_keeps_the_stock():
		## Closed lands between entry and service (on_enter_stall timing), so
		## on_pre_serve blocks the serve and it never settles (no Fee, no Stock use).
		setup_custom_queue(["hungry_traveler"])
		oden = await place_stall("oden", slot_behind_path(1))
		var guest_ref: Array = []
		var close_on_entry := func(guest, stall) -> void:
			if stall == oden:
				guest_ref.append(guest)
				BoardSystem.inflict_status(oden, "closed", 1)
		EventBus.guest_entered_stall.connect(close_on_entry)
		await play_turns(3)
		EventBus.guest_entered_stall.disconnect(close_on_entry)

		assert_eq(guest_ref.size(), 1, "the guest entered Oden")
		assert_eq(served.size(), 0, "the serve was blocked")
		assert_eq(guest_ref[0].current_money, 3, "no Fee and no extra Coin")
		assert_eq(guest_ref[0].get_remaining_need("food"), 3)
		assert_eq(oden.current_stock, 1, "no Stock spent")
		assert_eq(depleted, 0)
		assert_no_violations()

	func test_bewitched_zeroes_fulfillment_but_the_serve_still_settles():
		## Bewitched is not a block: it zeroes fulfillment and the guest still pays and
		## is served (chance_block_fulfillment), so Oden's deal settles like the Fee does.
		setup_custom_queue(["pilgrim"])  # F2 J2, 5 Coins
		oden = await place_stall("oden", slot_behind_path(1))
		var guest_ref: Array = []
		var bewitch := func(turn: int) -> void:
			if turn != 1:
				return
			var pilgrim: GuestInstance = BoardSystem.active_guests[0]
			guest_ref.append(pilgrim)
			BoardSystem.inflict_status(pilgrim, "bewitched", 1)
			for skill in pilgrim.skill_instances:
				if skill.definition.id == "bewitched_block_fulfillment":
					skill.parameter_overrides["chance"] = 1.0
		await play_turns(3, bewitch)

		assert_eq(served.size(), 1)
		assert_eq(fulfilled.get("food", 0), 0, "Bewitched zeroed the serve")
		assert_eq(served[0].money_after, 3, "Fee 1 + 1 extra (5 -> 3), as for any serve")
		assert_eq(served[0].stock_after, 1, "Stock kept")
		assert_false(guest_ref[0].has_status("bewitched"), "the Bewitched stack is spent")
		assert_no_violations()

	func test_numb_lowers_food_as_usual():
		setup_custom_queue(["hungry_traveler"])
		oden = await place_stall("oden", slot_behind_path(1))
		var apply_numb := func(turn: int) -> void:
			if turn == 1:
				BoardSystem.inflict_status(BoardSystem.active_guests[0], "numb", 1)
		await play_turns(3, apply_numb)

		assert_eq(fulfilled.get("food", 0), 1, "Fulfillment 2 - 1 Numb")
		assert_eq(served[0].money_after, 1)
		assert_eq(served[0].stock_after, 1)
		assert_no_violations()

	# --- Non-Stocked stalls ----------------------------------------------------

	func test_on_a_service_stall_the_guest_pays_only_the_fee():
		## The skill attached to a Service stall: no Stock exists, so no deal is struck.
		setup_custom_queue(["pilgrim"])  # J2, 5 Coins
		var footbath := await place_stall("footbath", slot_behind_path(1))  # Joy 2, Fee 2
		var skill := SkillInstance.new(ContentRegistry.get_definition("skills", SKILL_ID), footbath)
		footbath.skill_instances.append(skill)
		TriggerSystem.register_skill(skill)
		await run_level()

		var at_footbath: Array = served.filter(func(s): return s.stall == "footbath")
		assert_eq(at_footbath.size(), 1)
		assert_eq(at_footbath[0].money_after, 3, "Fee 2 only (5 -> 3)")
		assert_no_violations()

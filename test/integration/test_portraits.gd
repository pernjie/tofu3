# test/integration/test_portraits.gd
extends "res://test/helpers/test_base.gd"

## Portraits (Hustler Epic Service Joy stall): Fee 1 · Fulfillment 1 · Capacity 1 · 2 turns.
## "Serve: +1 Fulfillment per 3 / 2 / 1 remaining Coins." (portraits_coin_scaling: on_pre_serve,
## the generic scale_fulfillment_by_guest_coins effect; no engine code names the stall).
## Locked by Pern Jie 2026-12-29: Fulfillment = 1 + floor(remaining Coins / 3 / 2 / 1), where
## remaining Coins are the guest's Coins after paying this stall's live Fee.
##
## Fee timing: no stall charges its Fee on entry. ServeResolver.resolve_service_for_guest
## fires on_pre_serve, fulfills the need, then charges stall.get_cost_to_guest(). The effect
## reads guest.get_money_after_spending(live Fee) in on_pre_serve, so the Fee is subtracted
## once, before the bonus is computed, and the guest then pays it once.

const STALL_ID: String = "portraits"
const SKILL_ID: String = "portraits_coin_scaling"
const COINS_PER_BONUS: Array[int] = [3, 2, 1]
const HeroSelectScreen = preload("res://src/ui/screens/hero_select/hero_select_screen.gd")


class Formula:
	## The locked formula: Fulfillment 1 + floor(remaining Coins / divisor), where remaining =
	## Coins after the Fee (or all of them if the guest can't pay it: nothing is charged).
	static func fulfillment(coins: int, fee: int, tier: int) -> int:
		var remaining: int = coins - fee if coins >= fee else coins
		@warning_ignore("integer_division")
		return 1 + maxi(remaining, 0) / COINS_PER_BONUS[tier - 1]


class TestPortraitsData:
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
		assert_not_null(def, "portraits is loaded")
		assert_eq(def.card_type, "stall")
		assert_eq(def.hero_id, "hustler")
		assert_eq(def.rarity, "epic")
		assert_eq(def.get_price(), BaseDefinition.RARITY_PRICES["epic"], "Epic price")
		assert_true(def.shopable)
		assert_eq(def.operation_model, "service")
		assert_eq(def.need_type, "joy")
		assert_eq(def.tiers.size(), 3)
		for i in 3:
			var tier: StallTierData = def.tiers[i]
			assert_eq(tier.tier, i + 1)
			assert_eq(tier.cost_to_guest, 1, "T%d Fee 1" % (i + 1))
			assert_eq(tier.fulfillment, 1, "T%d Fulfillment 1" % (i + 1))
			assert_eq(tier.capacity, 1, "T%d Capacity 1" % (i + 1))
			assert_eq(tier.service_duration, 2, "T%d 2 turns" % (i + 1))
			assert_eq(tier.skill_data.size(), 1)
			assert_eq(tier.skill_data[0].skill_id, SKILL_ID)
			assert_eq(int(tier.skill_data[0].parameters.coins_per_bonus), COINS_PER_BONUS[i],
				"T%d per %d Coins" % [i + 1, COINS_PER_BONUS[i]])
			assert_false(tier.skill_data[0].parameters.has("bonus"), "+1 comes from the skill")

	func test_card_text():
		var def := _def()
		assert_eq(def.get_display_name(), "Portraits")
		assert_eq(def.get_tier_description(def.tiers[0]), "Serve: +1 Fulfillment per 3 remaining Coins.")
		assert_eq(def.get_tier_description(def.tiers[1]), "Serve: +1 Fulfillment per 2 remaining Coins.")
		assert_eq(def.get_tier_description(def.tiers[2]), "Serve: +1 Fulfillment per 1 remaining Coin.")
		assert_eq(def.get_description(), "Serve: +1 Fulfillment per 3 remaining Coins.", "the printed tier")

	func test_skill_is_the_generic_coin_scaling_effect():
		var skill := ContentRegistry.get_definition("skills", SKILL_ID) as SkillDefinition
		assert_eq(skill.trigger_type, "on_pre_serve", "reads Coins before the Fee is charged")
		assert_false(skill.global, "only its own serves")
		assert_eq(skill.owner_types, ["stall"] as Array[String])
		assert_eq(int(skill.get_parameter_default("coins_per_bonus")), 3)
		assert_eq(int(skill.get_parameter_default("bonus")), 1)
		assert_eq(skill.conditions.size(), 0)
		assert_eq(skill.effects.size(), 1)
		var effect: Dictionary = skill.effects[0]
		assert_eq(effect.get("type"), "scale_fulfillment_by_guest_coins")
		assert_eq(effect.get("coins_per_bonus"), "{coins_per_bonus}")
		assert_eq(effect.get("bonus"), "{bonus}")
		assert_true(effect.get("after_fee"), "remaining Coins = after the live Fee")
		assert_true(SkillEffectFactory.create(effect) is ScaleFulfillmentByGuestCoinsEffect)

	func test_upgrades_keep_fee_1_and_fulfillment_1_and_lower_the_divisor():
		var stall := create_stall(STALL_ID)
		register_stall(stall, Vector2i(3, 1))
		var skill: SkillInstance = stall.skill_instances[0]
		assert_eq(int(skill.get_parameter("coins_per_bonus")), 3)
		for expected_divisor in [2, 1]:
			assert_true(stall.upgrade())
			assert_eq(stall.get_fulfillment(), 1, "base Fulfillment stays 1")
			assert_eq(stall.get_cost_to_guest(), 1, "Fee stays 1")
			assert_eq(stall.get_capacity(), 1)
			assert_eq(stall.get_service_duration(), 2)
			assert_eq(stall.skill_instances.size(), 1)
			assert_same(stall.skill_instances[0], skill, "the same skill instance carries over")
			assert_eq(int(skill.get_parameter("coins_per_bonus")), expected_divisor)
			assert_eq(int(skill.get_parameter("bonus")), 1)

	func test_in_the_hustler_epic_stall_pool_only():
		for hero_id: String in ["hustler", "tamer"]:
			GameManager.current_run = GameManager.RunState.new(
				ContentRegistry.get_definition("runs", "standard_run"),
				ContentRegistry.get_definition("heroes", hero_id))
			GameManager.current_run.deck = []
			var shop := ShopSystem.new()
			shop.setup(hero_id)
			var stall_ids: Array = shop._stall_pool.map(func(d: CardDefinition) -> String: return d.id)
			assert_eq(STALL_ID in stall_ids, hero_id == "hustler",
				"%s stall pool has Portraits: %s" % [hero_id, hero_id == "hustler"])
			var other_ids: Array = (shop._spell_pool + shop._relic_pool).map(
				func(d: CardDefinition) -> String: return d.id)
			assert_false(STALL_ID in other_ids, "only in the stall pool")

	func test_listed_as_a_hustler_card():
		var ids: Array = ShopSystem.get_hero_cards("hustler").map(func(d: CardDefinition) -> String: return d.id)
		assert_has(ids, STALL_ID)
		var tamer_ids: Array = ShopSystem.get_hero_cards("tamer").map(func(d: CardDefinition) -> String: return d.id)
		assert_does_not_have(tamer_ids, STALL_ID)
		assert_has(HeroSelectScreen.hero_card_names("hustler"), "Portraits")
		assert_does_not_have(HeroSelectScreen.hero_card_names("tamer"), "Portraits")


class TestFulfillmentFromCoins:
	## One Portraits serve through the real service path (ServeResolver.resolve_service_for_guest:
	## on_pre_serve, fulfill, then charge the Fee). The guest sits in Portraits at slot (3, 1)
	## with plenty of Joy left, so the Joy fulfilled is the serve's whole Fulfillment.
	extends "res://test/helpers/test_base.gd"

	const SLOT := Vector2i(3, 1)
	const JOY_NEED: int = 50

	var portraits: StallInstance
	var guest: GuestInstance

	func before_each():
		super.before_each()
		TurnSystem.set_board_system(BoardSystem)
		TurnSystem.set_trigger_system(TriggerSystem)
		TurnSystem.set_board_view(null)
		portraits = create_stall(STALL_ID)
		register_stall(portraits, SLOT)
		guest = _seat("playful_child", 0)

	func _seat(guest_id: String, coins: int, stall: StallInstance = null) -> GuestInstance:
		var target: StallInstance = stall if stall else portraits
		var seated := create_guest(guest_id)
		register_guest(seated, BoardSystem.board.get_tile_in_front_of(target.board_position).position)
		seated.current_money = coins
		seated.current_needs["joy"] = JOY_NEED
		seated.is_in_stall = true
		seated.current_stall = target
		target.add_occupant(seated)
		return seated

	func _at_tier(tier: int) -> void:
		while portraits.current_tier < tier:
			assert_true(portraits.upgrade())

	func _serve(served: GuestInstance = guest, stall: StallInstance = null) -> int:
		## Resolve one serve; returns the Joy fulfilled.
		var before: int = served.get_remaining_need("joy")
		var event: Dictionary = TurnSystem.serve_resolver.resolve_service_for_guest(served, stall if stall else portraits)
		assert_eq(before - served.get_remaining_need("joy"), event.fulfilled, "event matches the guest")
		return event.fulfilled

	func _set_fee(fee: int) -> void:
		portraits.modifier_stack.remove_modifiers_from_source(self)
		portraits.modifier_stack.add_modifier(StatModifier.new(
			"cost_to_guest", StatModifier.Operation.SET, fee, self))
		assert_eq(portraits.get_cost_to_guest(), fee)

	func _bewitch(chance: float) -> void:
		BoardSystem.inflict_status(guest, "bewitched", 1)
		for skill in guest.skill_instances:
			if skill.definition.id == "bewitched_block_fulfillment":
				skill.parameter_overrides["chance"] = chance

	# --- The locked table (Fee 1) --------------------------------------------

	func test_fulfillment_by_tier_and_coins():
		## Coins -> Fulfillment at T1 / T2 / T3 with Fee 1: floor((Coins - 1) / 3 / 2 / 1) + 1.
		var table: Dictionary = {
			0: [1, 1, 1],  # can't afford the Fee (never enters in play): no bonus
			1: [1, 1, 1],  # 0 left
			2: [1, 1, 2],  # 1 left
			4: [2, 2, 4],  # 3 left
			5: [2, 3, 5],  # 4 left
			6: [2, 3, 6],  # 5 left
			7: [3, 4, 7],  # 6 left
			8: [3, 4, 8],  # 7 left
			10: [4, 5, 10],  # 9 left
		}
		for tier in [1, 2, 3]:
			_at_tier(tier)
			for coins: int in table:
				guest.current_money = coins
				guest.current_needs["joy"] = JOY_NEED
				var fulfillment := _serve()
				assert_eq(fulfillment, table[coins][tier - 1], "T%d, %d Coins" % [tier, coins])
				assert_eq(fulfillment, Formula.fulfillment(coins, 1, tier), "matches the formula")
				assert_eq(guest.current_money, coins - 1 if coins >= 1 else coins, "pays the Fee once")

	func test_the_fee_is_deducted_before_coins_are_read():
		## 4 Coins at T3: before the Fee it would be 1 + 4 = 5; after the Fee 1 + 3 = 4.
		_at_tier(3)
		guest.current_money = 4
		assert_eq(_serve(), 4, "reads the 3 Coins left after the Fee")
		assert_eq(guest.current_money, 3, "and the Fee is charged once, after the serve")

	func test_nothing_is_charged_in_pre_serve():
		_at_tier(3)
		guest.current_money = 6
		var context = TriggerContext.create("on_pre_serve") \
			.with_guest(guest).with_stall(portraits).with_source(guest).with_target(guest).with_service_result()
		fire_for("on_pre_serve", context, [guest, portraits])
		assert_eq(context.service_result.fulfillment_bonus, 5, "6 Coins - Fee 1 = 5")
		assert_eq(guest.current_money, 6, "on_pre_serve only reads the Coins")

	# --- Live Fee ---------------------------------------------------------------

	func test_a_live_fee_0_leaves_every_coin():
		## No shop enhancement changes a Service stall's Fee (Economical and Healthy are
		## Stocked-only), so the live Fee is set with a modifier on the stall itself.
		_set_fee(0)
		for tier in [1, 2, 3]:
			_at_tier(tier)
			guest.current_money = 6
			assert_eq(portraits.get_cost_to_guest(), 0, "the live Fee survives upgrades")
			assert_eq(_serve(), [3, 4, 7][tier - 1], "T%d, 6 Coins, Fee 0: 1 + 6 / divisor" % tier)
			assert_eq(guest.current_money, 6, "Free: pays nothing")

	func test_a_live_fee_2_leaves_two_fewer():
		_set_fee(2)
		var expected: Array = [2, 3, 5]  # 6 Coins - Fee 2 = 4 left: 1 + 1, 1 + 2, 1 + 4
		for tier in [1, 2, 3]:
			_at_tier(tier)
			guest.current_money = 6
			assert_eq(portraits.get_cost_to_guest(), 2)
			assert_eq(_serve(), expected[tier - 1], "T%d, 6 Coins, Fee 2" % tier)
			assert_eq(guest.current_money, 4, "pays the live Fee 2")

	func test_a_guest_who_can_no_longer_pay_keeps_their_coins():
		## spend_money charges nothing when the guest can't afford the Fee, so the
		## remaining Coins are the ones they have (they can't drop below the Fee mid-service
		## today: Beasts skip guests in stalls, so this is the defensive path).
		_set_fee(2)
		_at_tier(3)
		guest.current_money = 1
		assert_eq(_serve(), 2, "1 Coin kept, per 1 at T3: 1 + 1")
		assert_eq(guest.current_money, 1, "nothing was charged")

	func test_money_after_spending_mirrors_spend_money():
		guest.current_money = 3
		guest.modifier_stack.add_modifier(StatModifier.new("money", StatModifier.Operation.ADD, 2, self))
		assert_eq(guest.get_effective_money(), 5)
		assert_eq(guest.get_money_after_spending(1), 4)
		assert_eq(guest.get_money_after_spending(5), 0)
		assert_eq(guest.get_money_after_spending(6), 5, "can't afford: charges nothing")
		assert_eq(guest.current_money, 3, "reading spends nothing")
		assert_true(guest.spend_money(1))
		assert_eq(guest.get_effective_money(), 4, "the same Coins spend_money leaves")

	func test_coins_gained_during_service_count():
		## A Festival Drum next door pays the guest sitting in Portraits mid-service; the
		## bonus reads the Coins at serve time.
		_at_tier(3)
		guest.current_money = 2
		var drum := create_stall("festival_drum")
		register_stall(drum, Vector2i(4, 1))
		var drummer := _seat("pilgrim", 0, drum)
		var context = TriggerContext.create("on_serve") \
			.with_guest(drummer).with_stall(drum).with_source(drum).with_target(drummer)
		fire_for("on_serve", context, [drummer, drum])
		assert_eq(guest.current_money, 3, "+1 Coin from the drum")
		assert_eq(_serve(), 3, "3 Coins - Fee 1 = 2 left: 1 + 2")

	# --- Static Fulfillment buffs ---------------------------------------------------

	func test_moonlit_adds_on_top():
		BoardSystem.inflict_status(portraits, "moonlit_2", 1)
		assert_eq(portraits.get_fulfillment(), 3, "Moonlit (T2 Moon Terrace) +2 Fulfillment")
		for tier in [1, 2, 3]:
			_at_tier(tier)
			assert_eq(portraits.get_fulfillment(), 3, "Moonlit survives upgrades")
			guest.current_money = 7
			assert_eq(_serve(), [3, 4, 7][tier - 1] + 2, "T%d: 1 + 6 / divisor, +2 Moonlit" % tier)

	func test_a_plus_1_fulfillment_status_adds_on_top():
		BoardSystem.inflict_status(portraits, "moonlit_1", 1)
		assert_eq(portraits.get_fulfillment(), 2)
		guest.current_money = 7
		assert_eq(_serve(), 1 + 2 + 1, "T1, 6 left: 1 + 2, +1 Moonlit (T1 Moon Terrace)")

	func test_smelly_lowers_only_the_base():
		_at_tier(3)
		BoardSystem.inflict_status(portraits, "smelly", 1)
		assert_eq(portraits.get_fulfillment(), 0, "Fulfillment 1 - 1")
		guest.current_money = 4
		assert_eq(_serve(), 3, "base 0 + 3 Coins left")

	func test_stacks_with_other_pre_serve_bonuses():
		guest.current_money = 7
		var context = TriggerContext.create("on_pre_serve") \
			.with_guest(guest).with_stall(portraits).with_service_result()
		var extra := SkillEffectFactory.create({"type": "modify_fulfillment", "bonus": 1})
		extra.execute(context, null)
		fire_for("on_pre_serve", context, [guest, portraits])
		extra.execute(context, null)
		assert_eq(context.service_result.fulfillment_bonus, 1 + 2 + 1, "adds, in any order")

	# --- Guest statuses ---------------------------------------------------------

	func test_spooked_takes_1_off_the_total():
		_at_tier(3)
		guest.current_money = 5
		BoardSystem.inflict_status(guest, "spooked", 2)
		assert_eq(_serve(), 5 - 1, "1 + 4 Coins, Spooked -1")
		assert_eq(guest.get_status("spooked").stacks, 1, "spends 1 Spooked")

	func test_bewitched_block_fulfills_nothing_bonus_included():
		_at_tier(3)
		guest.current_money = 8
		_bewitch(1.0)
		assert_eq(_serve(), 0, "Bewitched blocks the base and the Coin bonus")
		assert_eq(guest.current_money, 7, "the serve still settles: Fee 1 paid")
		assert_false(guest.has_status("bewitched"), "the stack is spent")

	func test_bewitched_that_misses_changes_nothing():
		_at_tier(3)
		guest.current_money = 8
		_bewitch(0.0)
		assert_eq(_serve(), 8, "1 + 7")
		assert_false(guest.has_status("bewitched"), "spent per serve checked")

	func test_a_closed_stall_charges_nothing():
		guest.current_money = 8
		BoardSystem.inflict_status(portraits, "closed", 1)
		var event: Dictionary = TurnSystem.serve_resolver.resolve_service_for_guest(guest, portraits)
		assert_true(event.blocked)
		assert_eq(guest.current_money, 8)
		assert_eq(guest.get_remaining_need("joy"), JOY_NEED)

	func test_refreshed_doubles_base_and_bonus():
		_at_tier(2)
		guest.current_money = 5
		BoardSystem.inflict_status(guest, "refreshed", 1)
		assert_eq(_serve(), (1 + 2) * 2, "(1 + 4 / 2) x 2")

	func test_refreshed_then_spooked():
		_at_tier(2)
		guest.current_money = 5
		BoardSystem.inflict_status(guest, "refreshed", 1)
		BoardSystem.inflict_status(guest, "spooked", 1)
		assert_eq(_serve(), (1 + 2) * 2 - 1, "doubles first, Spooked -1 after")

	# --- The effect on its own ----------------------------------------------------

	func _run_effect(data: Dictionary) -> Dictionary:
		var context = TriggerContext.create("on_pre_serve") \
			.with_guest(guest).with_stall(portraits).with_service_result()
		var result := SkillEffectFactory.create(data).execute(context, null)
		return {"success": result.success, "bonus": context.service_result.fulfillment_bonus}

	func test_effect_parameters():
		guest.current_money = 7
		var base := {"type": "scale_fulfillment_by_guest_coins"}
		assert_eq(_run_effect(base).bonus, 6, "defaults: per 1 Coin, +1, after the Fee")
		assert_eq(_run_effect(base.merged({"coins_per_bonus": 4})).bonus, 1, "6 / 4")
		assert_eq(_run_effect(base.merged({"bonus": 2, "coins_per_bonus": 3})).bonus, 4, "2 x (6 / 3)")
		assert_eq(_run_effect(base.merged({"after_fee": false, "coins_per_bonus": 7})).bonus, 1,
			"before the Fee: 7 / 7")
		assert_eq(guest.current_money, 7, "never charges")

	func test_effect_rejects_bad_input():
		assert_false(_run_effect({"type": "scale_fulfillment_by_guest_coins", "coins_per_bonus": 0}).success)
		var no_result = TriggerContext.create("on_serve").with_guest(guest).with_stall(portraits)
		var effect := SkillEffectFactory.create({"type": "scale_fulfillment_by_guest_coins"})
		assert_false(effect.execute(no_result, null).success, "needs on_pre_serve's service_result")


class TestPortraitsTurns:
	## Through the real TurnSystem on the Act 1 street (1 lane). A guest spawns at route
	## index 0 and walks 1 tile a turn. A ledger checks every Portraits serve: the guest
	## pays exactly the Fee 1, and the Joy fulfilled is 1 + floor((Coins - 1) / divisor).
	extends "res://test/helpers/turn_test_base.gd"

	var portraits: StallInstance = null
	var serves: Array = []  # [{guest, coins_before, coins_after, fulfilled}]
	var ledger_errors: Array[String] = []
	var spawn_money: Array = []
	var ascended: Array = []
	var _coins_at_entry: Dictionary = {}
	var _fulfilled: Dictionary = {}

	func before_each():
		super.before_each()
		portraits = null
		serves.clear()
		ledger_errors.clear()
		spawn_money.clear()
		ascended.clear()
		_coins_at_entry.clear()
		_fulfilled.clear()
		EventBus.guest_spawned.connect(_on_spawned)
		EventBus.guest_entered_stall.connect(_on_entered)
		EventBus.guest_need_fulfilled.connect(_on_need_fulfilled)
		EventBus.guest_served.connect(_on_served)
		EventBus.guest_ascended.connect(_on_ascended)

	func after_each():
		EventBus.guest_spawned.disconnect(_on_spawned)
		EventBus.guest_entered_stall.disconnect(_on_entered)
		EventBus.guest_need_fulfilled.disconnect(_on_need_fulfilled)
		EventBus.guest_served.disconnect(_on_served)
		EventBus.guest_ascended.disconnect(_on_ascended)
		await super.after_each()

	func _on_spawned(guest) -> void:
		if not spawn_money.is_empty():
			guest.current_money = spawn_money.pop_front()

	func _on_entered(guest, stall) -> void:
		if stall == portraits:
			_coins_at_entry[guest] = guest.current_money

	func _on_need_fulfilled(guest, _need_type, amount, source = null) -> void:
		if portraits and source == portraits:
			_fulfilled[guest] = amount

	func _on_ascended(guest) -> void:
		ascended.append(guest.definition.id)

	func _on_served(guest, stall) -> void:
		if stall != portraits:
			return
		var before: int = _coins_at_entry.get(guest, -1)
		var got: int = _fulfilled.get(guest, 0)
		var tier: int = portraits.current_tier
		var want: int = Formula.fulfillment(before, 1, tier)
		serves.append({"guest": guest.definition.id, "coins_before": before,
			"coins_after": guest.current_money, "fulfilled": got})
		if got != want:
			ledger_errors.append("%s T%d with %d Coins got %d, expected %d" % [
				guest.instance_id, tier, before, got, want])
		if guest.current_money != before - 1:
			ledger_errors.append("%s paid %d, expected the Fee 1" % [guest.instance_id, before - guest.current_money])

	func _place_at_tier(tier: int, path_index: int = 1) -> void:
		for i in tier:
			portraits = await place_stall(STALL_ID, slot_behind_path(path_index))
		assert_eq(portraits.current_tier, tier)

	func _serves_of(guest_id: String) -> Array:
		return serves.filter(func(s): return s.guest == guest_id)

	func test_a_line_of_guests(tier = use_parameters([1, 2, 3])):
		spawn_money = [2, 4, 6, 8, 10]
		setup_custom_queue(["playful_child", "playful_child", "playful_child", "playful_child", "playful_child"])
		await _place_at_tier(tier)
		await run_level()
		assert_gt(serves.size(), 1, "T%d serves several guests: %s" % [tier, serves])
		assert_eq(ledger_errors, [] as Array[String], "T%d: %s" % [tier, serves])
		assert_no_violations()

	func test_a_rich_noble_at_t3():
		setup_custom_queue(["noble"])  # F3 J3, 10 Coins, never enters Free stalls (Fee 1 is not Free)
		await _place_at_tier(3)
		await run_level()
		var noble := _serves_of("noble")
		assert_eq(noble.size(), 1, "Fee 1: the Noble enters")
		assert_eq(noble[0].fulfilled, 10, "1 + 9 Coins left")
		assert_eq(noble[0].coins_after, 9)
		assert_eq(ledger_errors, [] as Array[String])
		assert_no_violations()

	func test_a_0_coin_guest_cannot_enter():
		spawn_money = [0]
		setup_custom_queue(["playful_child"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(serves, [], "Fee 1: a 0-Coin guest walks past")
		assert_no_violations()

	func test_the_taster_enters_at_fulfillment_1_and_gets_the_bonus(tier = use_parameters([1, 2, 3])):
		## The Taster checks the stall's Fulfillment stat (1) at entry; the Coin bonus is only
		## added at serve time, so the Taster enters and then gets 1 + bonus.
		setup_custom_queue(["taster"])  # F2 J1, 3 Coins: 2 left after the Fee
		await _place_at_tier(tier)
		await run_level()
		var taster := _serves_of("taster")
		assert_eq(taster.size(), 1, "T%d: Fulfillment 1, the Taster enters" % tier)
		if taster.size() == 1:
			assert_eq(taster[0].fulfilled, [1, 2, 3][tier - 1], "T%d: 1 + 2 / divisor" % tier)
		assert_eq(ledger_errors, [] as Array[String])
		assert_no_violations()

	func test_the_taster_refuses_a_moonlit_portraits():
		setup_custom_queue(["taster"])
		await _place_at_tier(1)
		BoardSystem.inflict_status(portraits, "moonlit_1", 1)
		await run_level()
		assert_eq(_serves_of("taster"), [], "Fulfillment 2: the Taster walks past")
		assert_no_violations()

	func test_the_tea_master_ascends_only_at_t2(tier = use_parameters([1, 2, 3])):
		## Tea Master: F3 J3, 3 Coins (2 left after the Fee 1); Ascends on exactly 2.
		## T1: 1 + 0 = 1, T2: 1 + 1 = 2 (Ascends), T3: 1 + 2 = 3.
		setup_custom_queue(["tea_master"])
		await _place_at_tier(tier)
		await run_level()
		var tea := _serves_of("tea_master")
		assert_eq(tea.size(), 1, "T%d: one serve" % tier)
		if tea.size() == 1:
			assert_eq(tea[0].fulfilled, tier, "T%d Fulfillment" % tier)
		assert_eq("tea_master" in ascended, tier == 2, "T%d: Ascends only on exactly 2" % tier)
		assert_eq(ledger_errors, [] as Array[String])
		assert_no_violations()

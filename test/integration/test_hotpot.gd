# test/integration/test_hotpot.gd
extends "res://test/helpers/test_base.gd"

## Hotpot (Hustler Rare Service Food stall): Fee 1 · Fulfillment 2 · 2 turns · Capacity 1 / 2 / 3.
## "Serve: If the guest still needs Food, can pay the Fee, and this round fed them, they start another round."
## (hotpot_another_round: on_pre_serve, the generic repeat_service effect; no engine code
## names the stall.)
##
## Lifecycle (TurnSystem._execute_service_resolution): the round's timer reaches 0, the
## serve fulfills Food and charges the live Fee, its Serve: / Need fulfilled: triggers fire
## (Monkey King clones, Tengu flips), then Phase 3 settles the offer: the guest stays seated
## for a full new round only if they are not Ascending or Banished, the stall can still
## serve them and it is not Closed (TurnSystem._starts_another_round: can_serve_guest,
## keeping their own seat). Entry refusals (on_pre_enter_stall: Wet, Trance, a Noble at a
## Free stall, the Taster) are not re-run. A new round is not a new entry: no Enter:
## triggers, and it first ticks next turn.
##
## Turn timing (turn_test_base): a guest spawns at route index 0 at the end of turn 1 and
## walks 1 tile a turn, so the first guest enters the stall behind index 1 on turn 2. A
## Duration-2 round started on turn T completes on turn T + 2: turns 4, 6, 8, ...

const STALL_ID: String = "hotpot"
const SKILL_ID: String = "hotpot_another_round"
const CARD_TEXT: String = \
		"Serve: If the guest still needs Food, can pay the Fee, and this round fed them, they start another round."
const HeroSelectScreen = preload("res://src/ui/screens/hero_select/hero_select_screen.gd")


class TestHotpotData:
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
		assert_not_null(def, "hotpot is loaded")
		assert_eq(def.card_type, "stall")
		assert_eq(def.hero_id, "hustler")
		assert_eq(def.rarity, "rare")
		assert_eq(def.get_price(), BaseDefinition.RARITY_PRICES["rare"], "Rare price")
		assert_true(def.shopable)
		assert_eq(def.operation_model, "service")
		assert_eq(def.need_type, "food")
		assert_eq(def.tiers.size(), 3)
		for i in 3:
			var tier: StallTierData = def.tiers[i]
			assert_eq(tier.tier, i + 1)
			assert_eq(tier.cost_to_guest, 1, "T%d Fee 1" % (i + 1))
			assert_eq(tier.fulfillment, 2, "T%d Fulfillment 2" % (i + 1))
			assert_eq(tier.service_duration, 2, "T%d 2 turns" % (i + 1))
			assert_eq(tier.capacity, i + 1, "T%d Capacity %d" % [i + 1, i + 1])
			assert_eq(tier.skill_data.map(func(e: Dictionary) -> String: return e.skill_id), [SKILL_ID],
				"T%d keeps the skill" % (i + 1))

	func test_card_text():
		var def := _def()
		assert_eq(def.get_display_name(), "Hotpot")
		for tier in def.tiers:
			assert_eq(def.get_tier_description(tier), CARD_TEXT)
		assert_eq(def.get_description(), CARD_TEXT, "the printed tier")

	func test_skill_is_the_generic_repeat_service_effect():
		var skill := ContentRegistry.get_definition("skills", SKILL_ID) as SkillDefinition
		assert_eq(skill.trigger_type, "on_pre_serve", "a Serve: offer, settled after the serve")
		assert_false(skill.global, "only its own serves")
		assert_eq(skill.owner_types, ["stall"] as Array[String])
		assert_eq(skill.conditions.size(), 0, "the round's rules live in TurnSystem, not in conditions")
		assert_eq(skill.effects.size(), 1)
		assert_eq(skill.effects[0].get("type"), "repeat_service")
		assert_true(SkillEffectFactory.create(skill.effects[0]) is RepeatServiceEffect)

	func test_upgrades_keep_the_skill_and_raise_only_capacity():
		var stall := create_stall(STALL_ID)
		register_stall(stall, Vector2i(3, 1))
		var skill: SkillInstance = stall.skill_instances[0]
		for expected_capacity in [2, 3]:
			assert_true(stall.upgrade())
			assert_eq(stall.get_capacity(), expected_capacity)
			assert_eq(stall.get_fulfillment(), 2, "Fulfillment stays 2")
			assert_eq(stall.get_cost_to_guest(), 1, "Fee stays 1")
			assert_eq(stall.get_service_duration(), 2, "2 turns a round")
			assert_eq(stall.skill_instances.size(), 1)
			assert_same(stall.skill_instances[0], skill, "the same skill instance carries over")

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
				"%s stall pool has Hotpot: %s" % [hero_id, hero_id == "hustler"])
			var other_ids: Array = (shop._spell_pool + shop._relic_pool).map(
				func(d: CardDefinition) -> String: return d.id)
			assert_false(STALL_ID in other_ids, "only in the stall pool")

	func test_listed_as_a_hustler_card():
		var ids: Array = ShopSystem.get_hero_cards("hustler").map(func(d: CardDefinition) -> String: return d.id)
		assert_has(ids, STALL_ID)
		var tamer_ids: Array = ShopSystem.get_hero_cards("tamer").map(func(d: CardDefinition) -> String: return d.id)
		assert_does_not_have(tamer_ids, STALL_ID)
		assert_has(HeroSelectScreen.hero_card_names("hustler"), "Hotpot")
		assert_does_not_have(HeroSelectScreen.hero_card_names("tamer"), "Hotpot")


class TestRepeatServiceEffect:
	## The effect only records the offer; StallInstance keeps a seated guest's own seat.
	extends "res://test/helpers/test_base.gd"

	func _context(stall: StallInstance, guest: GuestInstance, with_result: bool = true) -> TriggerContext:
		var context := TriggerContext.create("on_pre_serve").with_stall(stall).with_guest(guest)
		if with_result:
			context.with_service_result()
		return context

	func _skill(stall: StallInstance) -> SkillInstance:
		return SkillInstance.new(ContentRegistry.get_definition("skills", SKILL_ID), stall)

	func test_no_offer_by_default():
		var context := TriggerContext.create("on_pre_serve").with_service_result()
		assert_false(context.service_result.repeat_service)

	func test_records_the_offer_on_a_service_stall():
		var stall := create_stall(STALL_ID)
		var context := _context(stall, create_guest("samurai"))
		var result := RepeatServiceEffect.new({"type": "repeat_service"}).execute(context, _skill(stall))
		assert_true(result.success)
		assert_true(context.service_result.repeat_service)
		assert_false(context.service_result.blocked, "an offer, not a block")
		assert_eq(context.service_result.fulfillment_bonus, 0, "Fulfillment unchanged")

	func test_fails_outside_on_pre_serve():
		var stall := create_stall(STALL_ID)
		var result := RepeatServiceEffect.new({"type": "repeat_service"}).execute(
			_context(stall, create_guest("samurai"), false), _skill(stall))
		assert_false(result.success)

	func test_fails_on_stocked_and_crowd_stalls():
		for stall_id: String in ["oden", "sumo_ring"]:
			var stall := create_stall(stall_id)
			assert_ne(stall.get_operation_model(), "service")
			var context := _context(stall, create_guest("samurai"))
			var result := RepeatServiceEffect.new({"type": "repeat_service"}).execute(context, _skill(stall))
			assert_false(result.success, "%s has no timed rounds" % stall_id)
			assert_false(context.service_result.repeat_service, "%s: nothing recorded" % stall_id)

	func test_a_seated_guest_keeps_their_own_seat():
		var stall := create_stall(STALL_ID)  # T1: Capacity 1
		register_stall(stall, Vector2i(1, 1))
		var seated := create_guest("samurai")
		var outside := create_guest("samurai")
		stall.add_occupant(seated)
		assert_true(stall.has_seat_for(seated), "their own seat")
		assert_true(stall.can_serve_guest(seated), "Food 4, 6 Coins, own seat")
		assert_false(stall.has_seat_for(outside), "Capacity 1 is taken")
		assert_false(stall.can_serve_guest(outside))
		seated.current_needs["food"] = 0
		assert_false(stall.can_serve_guest(seated), "no Food left")
		seated.current_needs["food"] = 4
		seated.current_money = 0
		assert_false(stall.can_serve_guest(seated), "can't pay the Fee")


class TestHotpotTurns:
	## Through the real TurnSystem on the Act 1 street (1 lane). A ledger records every
	## Hotpot serve (turn, Coins before and after, Food fulfilled) and checks that each
	## serve charges exactly the Fee 1.
	extends "res://test/helpers/turn_test_base.gd"

	var hotpot: StallInstance = null
	var serves: Array = []  # [{guest, id, turn, coins_before, coins_after, fulfilled, food_after}]
	var ledger_errors: Array[String] = []
	var spawn_setups: Array = []  # per spawned non-summoned guest: {} or {money, needs}
	var entries: Dictionary = {}  # GuestInstance -> times entered the Hotpot
	var exits: Dictionary = {}  # GuestInstance -> turn they left the Hotpot
	var ascended: Array[GuestInstance] = []
	var clones: Array[GuestInstance] = []
	var max_occupants: int = 0
	var coins_of_others_at_ascend: Dictionary = {}  # ascending guest id -> {other guest id: Coins}
	var on_hotpot_serve: Callable = Callable()  # (guest, round) run after each Hotpot serve
	var _coins_before_serve: Dictionary = {}
	var _fulfilled: Dictionary = {}

	func before_each():
		super.before_each()
		hotpot = null
		serves.clear()
		ledger_errors.clear()
		spawn_setups.clear()
		entries.clear()
		exits.clear()
		ascended.clear()
		clones.clear()
		max_occupants = 0
		coins_of_others_at_ascend.clear()
		_coins_before_serve.clear()
		_fulfilled.clear()
		EventBus.guest_spawned.connect(_on_spawned)
		EventBus.guest_entered_stall.connect(_on_entered)
		EventBus.guest_exited_stall.connect(_on_exited)
		EventBus.guest_need_fulfilled.connect(_on_need_fulfilled)
		EventBus.guest_served.connect(_on_served)
		EventBus.guest_ascended.connect(_on_ascended)
		EventBus.phase_changed.connect(_on_phase)

	func after_each():
		EventBus.guest_spawned.disconnect(_on_spawned)
		EventBus.guest_entered_stall.disconnect(_on_entered)
		EventBus.guest_exited_stall.disconnect(_on_exited)
		EventBus.guest_need_fulfilled.disconnect(_on_need_fulfilled)
		EventBus.guest_served.disconnect(_on_served)
		EventBus.guest_ascended.disconnect(_on_ascended)
		EventBus.phase_changed.disconnect(_on_phase)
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

	func _on_entered(guest, stall) -> void:
		if stall == hotpot:
			entries[guest] = entries.get(guest, 0) + 1
			_coins_before_serve[guest] = guest.current_money

	func _on_exited(guest, stall) -> void:
		if stall == hotpot:
			exits[guest] = TurnSystem.current_turn

	func _on_need_fulfilled(guest, _need_type, amount, source = null) -> void:
		if hotpot and source == hotpot:
			_fulfilled[guest] = amount

	func _on_ascended(guest) -> void:
		# Connected after TriggerSystem, so on_ascend skills (Red Envelope) have run.
		ascended.append(guest)
		var others: Dictionary = {}
		for other in BoardSystem.get_present_guests():
			if other != guest:
				others[other.definition.id] = other.current_money
		coins_of_others_at_ascend[guest.definition.id] = others

	func _on_phase(_phase: String) -> void:
		if hotpot:
			max_occupants = maxi(max_occupants, hotpot.current_occupants.size())

	func _on_served(guest, stall) -> void:
		if stall != hotpot:
			return
		var before: int = _coins_before_serve.get(guest, -1)
		serves.append({"guest": guest, "id": guest.definition.id, "turn": TurnSystem.current_turn,
			"coins_before": before, "coins_after": guest.current_money,
			"fulfilled": _fulfilled.get(guest, 0), "food_after": guest.get_remaining_need("food")})
		_fulfilled.erase(guest)
		if before - guest.current_money != 1:
			ledger_errors.append("%s paid %d on turn %d, expected the Fee 1" % [
				guest.instance_id, before - guest.current_money, TurnSystem.current_turn])
		_coins_before_serve[guest] = guest.current_money
		if on_hotpot_serve.is_valid():
			on_hotpot_serve.call(guest, _serves_of_guest(guest).size())

	# --- Helpers ------------------------------------------------------------

	func _place_at_tier(tier: int, path_index: int = 1) -> void:
		for i in tier:
			hotpot = await place_stall(STALL_ID, slot_behind_path(path_index))
		assert_eq(hotpot.current_tier, tier)

	func _serves_of_guest(guest: GuestInstance) -> Array:
		return serves.filter(func(s): return s.guest == guest)

	func _serves_of(guest_id: String) -> Array:
		return serves.filter(func(s): return s.id == guest_id and not s.guest.is_summoned())

	func _turns_of(guest_id: String) -> Array:
		return _serves_of(guest_id).map(func(s): return s.turn)

	func _guest(guest_id: String) -> GuestInstance:
		var found: Array = _serves_of(guest_id)
		return found[0].guest if not found.is_empty() else null

	func _assert_left_cleanly(guest: GuestInstance) -> void:
		assert_not_null(guest)
		if guest == null:
			return
		assert_false(guest in hotpot.current_occupants, "%s holds no Hotpot seat" % guest.instance_id)
		if guest in BoardSystem.active_guests:
			assert_false(guest.is_in_stall and guest.current_stall == hotpot,
				"%s is out of the Hotpot" % guest.instance_id)

	func _assert_clean() -> void:
		assert_eq(ledger_errors, [] as Array[String], "every round charges the Fee 1: %s" % [serves])
		assert_eq(hotpot.current_occupants, [], "no seat leaks at the end")
		assert_no_violations()

	# --- Multiple rounds ----------------------------------------------------

	func test_a_rich_samurai_eats_until_full():
		## Samurai F4 J2, 6 Coins: two rounds of Fulfillment 2, Fee 1 each, 2 turns each.
		setup_custom_queue(["samurai"])
		await _place_at_tier(1)
		await run_level()
		var samurai := _serves_of("samurai")
		assert_eq(_turns_of("samurai"), [4, 6], "rounds end on turns 4 and 6: %s" % [samurai])
		assert_eq(samurai.map(func(s): return s.fulfilled), [2, 2])
		assert_eq(samurai.map(func(s): return s.coins_after), [5, 4], "Fee 1 a round")
		assert_eq(samurai.map(func(s): return s.food_after), [2, 0])
		var guest := _guest("samurai")
		assert_eq(entries.get(guest, 0), 1, "one entry: a new round is not a new Enter")
		assert_eq(exits.get(guest, -1), 6, "leaves once Food is full")
		_assert_left_cleanly(guest)
		_assert_clean()

	func test_spider_lady_after_midnight_eats_four_rounds():
		## Spider Lady after Midnight: F8, 8 Coins. Four rounds, 4 Coins left.
		spawn_setups = [{"needs": {"food": 8}}]
		setup_custom_queue(["spider_lady"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(_turns_of("spider_lady"), [4, 6, 8, 10])
		assert_eq(_serves_of("spider_lady").map(func(s): return s.coins_after), [7, 6, 5, 4])
		assert_eq(_serves_of("spider_lady").map(func(s): return s.food_after), [6, 4, 2, 0])
		assert_true(_guest("spider_lady") in ascended, "Food was her only need: she Ascends")
		_assert_clean()

	func test_every_round_fires_serve_triggers():
		## Each round is a serve: guest_served (Serve:) and guest_need_fulfilled fire per round.
		spawn_setups = [{"needs": {"food": 6}, "money": 5}]
		setup_custom_queue(["hungry_traveler"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(_serves_of("hungry_traveler").size(), 3, "3 serves for F6")
		assert_eq(_serves_of("hungry_traveler").map(func(s): return s.fulfilled), [2, 2, 2])
		assert_eq(entries.get(_guest("hungry_traveler"), 0), 1)
		_assert_clean()

	# --- Stop conditions ----------------------------------------------------

	func test_stops_when_the_next_fee_is_unaffordable():
		## F8 but 3 Coins: three rounds use every Coin; Food 2 is left and the guest leaves.
		spawn_setups = [{"needs": {"food": 8}, "money": 3}]
		setup_custom_queue(["hungry_traveler"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(_turns_of("hungry_traveler"), [4, 6, 8])
		assert_eq(_serves_of("hungry_traveler").map(func(s): return s.coins_after), [2, 1, 0])
		assert_eq(_serves_of("hungry_traveler").back().food_after, 2, "still hungry, but broke")
		var guest := _guest("hungry_traveler")
		assert_eq(exits.get(guest, -1), 8, "leaves after the round that spent the last Coin")
		_assert_left_cleanly(guest)
		_assert_clean()

	func test_a_one_coin_guest_eats_one_round():
		spawn_setups = [{"needs": {"food": 8}, "money": 1}]
		setup_custom_queue(["hungry_traveler"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(_turns_of("hungry_traveler"), [4])
		assert_eq(exits.get(_guest("hungry_traveler"), -1), 4)
		_assert_clean()

	# --- A round that fed nothing (Pern Jie, 2026-12-31) ----------------------

	func _set_fulfillment(fulfillment: int) -> void:
		## Pin the Hotpot's Fulfillment with a modifier (Fulfillment 2 + delta).
		hotpot.modifier_stack.add_modifier(
			StatModifier.new("fulfillment", StatModifier.Operation.ADD, fulfillment - hotpot.get_fulfillment()))
		assert_eq(hotpot.get_fulfillment(), fulfillment)

	func test_a_fulfillment_0_guest_leaves_after_one_round():
		## Fulfillment 0: the round fulfills nothing, so it never repeats, even though the
		## Samurai still needs Food 4 and could pay five more Fees.
		setup_custom_queue(["samurai"])
		await _place_at_tier(1)
		_set_fulfillment(0)
		await run_level()
		assert_eq(_turns_of("samurai"), [4], "one empty round, no other")
		assert_eq(_serves_of("samurai")[0].fulfilled, 0)
		assert_eq(_serves_of("samurai")[0].coins_after, 5, "the round still paid its Fee")
		var samurai := _guest("samurai")
		assert_eq(entries.get(samurai, 0), 1)
		assert_eq(exits.get(samurai, -1), 4, "leaves when the empty round ends")
		assert_eq(samurai.get_remaining_need("food"), 4, "still hungry")
		_assert_left_cleanly(samurai)
		_assert_clean()

	func test_a_free_fulfillment_0_hotpot_no_longer_holds_a_guest_forever():
		## The soft-lock: a Free, Fulfillment-0 Hotpot. Every empty round was affordable, so the
		## guest used to sit in it forever and the Night never ended. Now the guest leaves
		## after one round, walks on and drifts back at the exit: the Night ends normally.
		setup_custom_queue(["samurai"])
		await _place_at_tier(1)
		_set_fulfillment(0)
		hotpot.modifier_stack.add_modifier(StatModifier.new("cost_to_guest", StatModifier.Operation.SET, 0))
		var rep_before := GameManager.reputation
		await run_level()
		var samurai := _guest("samurai")
		assert_eq(serves.size(), 1, "one round: %s" % [serves])
		assert_eq(samurai.current_money, 6, "Free")
		assert_eq(exits.get(samurai, -1), 4)
		assert_true(checker.is_level_ended(), "the Night ended")
		assert_eq(checker.core_descended_count(), 1, "the Samurai drifted back at the exit")
		assert_eq(GameManager.reputation, rep_before - 1, "the normal Reputation loss")
		assert_lt(turns_played, 15, "a normal-length Night, not a turn cap")
		assert_eq(hotpot.current_occupants, [], "no seat leaks at the end")
		assert_no_violations()

	func test_the_round_counts_what_it_actually_fulfilled():
		## Fulfillment 1 on a Numb guest: Numb lowers the fulfillment to 0 (on_pre_fulfill), so
		## the round fed nothing and does not repeat, though the stall's Fulfillment is above 0.
		## (Hungry Traveler given F4 and 5 Coins: the Samurai would block the debuff.)
		spawn_setups = [{"needs": {"food": 4}, "money": 5}]
		setup_custom_queue(["hungry_traveler"])
		await _place_at_tier(1)
		_set_fulfillment(1)
		var numb_on_entry := func(guest, stall) -> void:
			if stall == hotpot:
				BoardSystem.inflict_status(guest, "numb", 3)
		EventBus.guest_entered_stall.connect(numb_on_entry)
		await run_level()
		EventBus.guest_entered_stall.disconnect(numb_on_entry)
		assert_eq(_turns_of("hungry_traveler"), [4], "the Numb round fed nothing: no other round")
		assert_eq(_serves_of("hungry_traveler")[0].fulfilled, 0)
		var traveler := _guest("hungry_traveler")
		assert_eq(traveler.get_remaining_need("food"), 4)
		assert_eq(exits.get(traveler, -1), 4)
		_assert_clean()

	func test_a_round_that_fed_starts_another_one_at_fulfillment_1():
		## Control: Fulfillment 1 with nothing lowering it feeds 1 a round, so the rounds go on
		## until Food 4 is full (four rounds, Fee 1 each).
		setup_custom_queue(["samurai"])
		await _place_at_tier(1)
		_set_fulfillment(1)
		await run_level()
		assert_eq(_turns_of("samurai"), [4, 6, 8, 10])
		assert_eq(_serves_of("samurai").map(func(s): return s.fulfilled), [1, 1, 1, 1])
		_assert_clean()

	func test_stops_when_food_is_full_but_joy_remains():
		## Noble F3 J3, 10 Coins: round 2 fills Food (1 of 2 Fulfillment used), then he leaves
		## with Joy 3 and 8 Coins: the Hotpot only serves Food.
		setup_custom_queue(["noble"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(_turns_of("noble"), [4, 6])
		assert_eq(_serves_of("noble").map(func(s): return s.fulfilled), [2, 2],
			"Fulfillment 2 each round; needs are not clamped, so Food ends at -1")
		assert_eq(_serves_of("noble").back().coins_after, 8)
		assert_eq(exits.get(_guest("noble"), -1), 6)
		_assert_clean()

	func test_stops_when_the_guest_ascends_mid_meal():
		## Tea Master F3 J3, 3 Coins: Fulfillment 2 is exactly 2, so the first round Ascends
		## him (force_ascend) with Food 1 and Coins left. No second round.
		setup_custom_queue(["tea_master"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(_turns_of("tea_master"), [4], "one round")
		var tea := _guest("tea_master")
		assert_true(tea in ascended, "Ascends on exactly 2")
		assert_eq(_serves_of("tea_master")[0].coins_after, 2, "paid this round's Fee only")
		assert_false(exits.has(tea), "Ascends from the seat; never walks out")
		_assert_left_cleanly(tea)
		_assert_clean()

	func test_red_envelope_spreads_the_coins_left_after_the_last_round():
		## Hungry Traveler F3, 3 Coins: rounds end on turns 4 and 6 (Food 1 -> 0) and he
		## Ascends with 1 Coin, which Red Envelope passes to the Playful Child.
		setup_custom_queue(["hungry_traveler", "playful_child"])
		register_relic(create_relic("red_envelope"), slot_behind_path(6))
		checker.strict_guest_money = false  # Red Envelope grows other guests' Coins by design
		await _place_at_tier(1)
		await run_level()
		assert_eq(_turns_of("hungry_traveler"), [4, 6])
		assert_eq(_serves_of("hungry_traveler").back().coins_after, 1)
		assert_true(_guest("hungry_traveler") in ascended)
		assert_eq(coins_of_others_at_ascend.get("hungry_traveler", {}).get("playful_child", -1), 4,
			"3 + the Traveler's last Coin")
		_assert_clean()

	func test_a_closed_hotpot_starts_no_round():
		## Closed during the first round's serve (after its Fee): the round counted, but
		## entering is blocked, so no second round starts.
		on_hotpot_serve = func(_guest, round_number: int) -> void:
			if round_number == 1:
				BoardSystem.inflict_status(hotpot, "closed", 1)
		setup_custom_queue(["samurai"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(_turns_of("samurai"), [4], "Closed: no round after the first")
		assert_eq(_serves_of("samurai")[0].coins_after, 5, "the finished round paid its Fee")
		assert_eq(exits.get(_guest("samurai"), -1), 4)
		_assert_left_cleanly(_guest("samurai"))
		_assert_clean()

	func test_closed_mid_round_blocks_that_serve():
		## Closed before the round ends: the serve is blocked (no Food, no Fee) and a blocked
		## serve offers no round, so the guest leaves, as at any Service stall.
		setup_custom_queue(["samurai"])
		await _place_at_tier(1)
		await play_turns(3)  # parked in turn 3: the Samurai is mid-round
		assert_eq(hotpot.current_occupants.size(), 1)
		var samurai: GuestInstance = hotpot.current_occupants[0]
		BoardSystem.inflict_status(hotpot, "closed", 1)
		await continue_turns(2)
		assert_eq(serves, [], "a blocked serve emits no Serve")
		assert_eq(samurai.current_money, 6, "nothing charged")
		assert_eq(samurai.get_remaining_need("food"), 4, "nothing fulfilled")
		assert_eq(exits.get(samurai, -1), 4, "leaves when the round ends")
		assert_false(samurai in hotpot.current_occupants)
		assert_no_violations()

	func test_a_noble_keeps_eating_once_the_hotpot_is_free():
		## The Fee drops to 0 during his first serve (after he paid it). A Noble never enters
		## Free stalls, but starting another round is not an entry, so entry refusals are not
		## re-run (Pern Jie, 2026-12-29): he stays for a second, Free round.
		on_hotpot_serve = func(_guest, round_number: int) -> void:
			if round_number == 1:
				hotpot.modifier_stack.add_modifier(StatModifier.new("cost_to_guest", StatModifier.Operation.ADD, -1))
		setup_custom_queue(["noble"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(_turns_of("noble"), [4, 6], "Free: the Noble still starts another round")
		assert_eq(_serves_of("noble").map(func(s): return s.coins_after), [9, 9], "the second round is Free")
		assert_eq(entries.get(_guest("noble"), 0), 1, "one entry")
		assert_eq(ledger_errors.size(), 1, "only the Free round differs from Fee 1: %s" % [ledger_errors])
		assert_eq(hotpot.current_occupants, [], "no seat leaks at the end")
		assert_no_violations()

	func test_a_wet_guest_keeps_its_wet_when_starting_another_round():
		## Hungry Traveler (given F6, 5 Coins), made Wet (2 stacks) during its first serve.
		## Starting another round is not an entry, so Wet's entry refusal is not re-run: the
		## Traveler stays for rounds 2 and 3 and keeps both Wet stacks for later stalls.
		var wet_after_round: Array = []
		on_hotpot_serve = func(guest: GuestInstance, round_number: int) -> void:
			if round_number == 1:
				BoardSystem.inflict_status(guest, "wet", 2)
			wet_after_round.append(_wet_stacks(guest))
		spawn_setups = [{"needs": {"food": 6}, "money": 5}]
		setup_custom_queue(["hungry_traveler"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(_turns_of("hungry_traveler"), [4, 6, 8], "Wet does not stop another round")
		assert_eq(wet_after_round, [2, 2, 2], "no Wet stack spent on the new rounds")
		assert_eq(entries.get(_guest("hungry_traveler"), 0), 1, "one entry")
		_assert_clean()

	func _wet_stacks(guest: GuestInstance) -> int:
		var status = guest.get_status("wet")
		return status.stacks if status else 0

	func test_the_taster_walks_past():
		## The Taster enters only Fulfillment-1 stalls; Hotpot serves 2.
		setup_custom_queue(["taster"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(serves, [])
		assert_no_violations()

	# --- Bosses -------------------------------------------------------------

	func test_tengu_leaves_after_one_round():
		## Tengu (crow form, F6): the first round's Food fulfillment flips the rest (Food 4)
		## into Joy, so it no longer needs Food and walks out.
		spawn_setups = [{"needs": {"food": 6}}]
		setup_custom_queue(["tengu"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(_turns_of("tengu"), [4], "one round")
		var tengu := _guest("tengu")
		assert_eq(_serves_of("tengu")[0].food_after, 0, "Food flipped")
		assert_eq(tengu.get_remaining_need("joy"), 4, "into Joy")
		assert_eq(tengu.current_money, 7, "one Fee")
		assert_eq(exits.get(tengu, -1), 4)
		_assert_left_cleanly(tengu)
		_assert_clean()

	func test_monkey_king_clones_every_round_while_needs_remain():
		## Monkey King F3 J3, 8 Coins: round 1 (Food 1 left) and round 2 (Food full, Joy 3
		## left) both fulfill with needs remaining, so each clones him. Then Food is full.
		setup_custom_queue(["monkey_king"])
		await _place_at_tier(1)
		await run_level()
		assert_eq(_turns_of("monkey_king"), [4, 6])
		assert_eq(_serves_of("monkey_king").map(func(s): return s.food_after), [1, -1],
			"Fulfillment 2 on Food 1 overfulfills to -1 (needs are not clamped)")
		var clone_serves: Array = serves.filter(func(s): return s.guest.is_summoned())
		assert_eq(clones.size(), 2 + clone_serves.size(),
			"one clone per Hotpot round with needs left: %d rounds by clones" % clone_serves.size())
		assert_eq(exits.get(_guest("monkey_king"), -1), 6)
		_assert_clean()

	# --- Guests that change durations ----------------------------------------

	func test_the_elder_doubles_every_round():
		## Elder (Duration x2), given F5 with 3 Coins: rounds of 4 turns end on turns 6, 10, 14.
		spawn_setups = [{"needs": {"food": 5, "joy": 4}}]
		setup_custom_queue(["elder"])
		await _place_at_tier(1)
		await play_turns(6)  # parked in turn 6: round 1 just ended, round 2 started
		var elder: GuestInstance = hotpot.current_occupants[0] if hotpot.current_occupants.size() == 1 else null
		assert_not_null(elder, "the Elder is still seated")
		if elder:
			assert_eq(elder.service_turns_remaining, 4, "a fresh, doubled round that has not ticked yet")
		TurnSystem.player_action_complete()
		await run_level_rest()
		assert_eq(_turns_of("elder"), [6, 10, 14])
		assert_eq(_serves_of("elder").map(func(s): return s.fulfilled), [2, 2, 2],
			"Fulfillment 2 on Food 1 still records 2 (needs are not clamped)")
		assert_eq(_serves_of("elder").map(func(s): return s.coins_after), [2, 1, 0])
		_assert_clean()

	func test_a_drunkard_entering_restarts_the_round_in_progress():
		## T2. The Samurai enters on turn 2; the Drunkard (given F4) enters on turn 3 and
		## resets the Samurai's round (1 turn left -> 2). Both finish on turn 5, then both
		## start another round together, finishing on turn 7.
		spawn_setups = [{}, {"needs": {"food": 4, "joy": 4}}]
		setup_custom_queue(["samurai", "drunkard"])
		await _place_at_tier(2)
		await run_level()
		assert_eq(_turns_of("samurai"), [5, 7], "reset once by the Drunkard's entry")
		assert_eq(_turns_of("drunkard"), [5, 7])
		assert_eq(entries.get(_guest("drunkard"), 0), 1)
		_assert_clean()

	func test_a_drunkards_new_round_is_not_an_entry():
		## T2. The Drunkard (given F6) enters on turn 2 and eats rounds ending on turns 4, 6
		## and 8. The Samurai enters on turn 3; the Drunkard's new rounds (turns 4 and 6)
		## don't reset it, so its rounds end on turns 5 and 7.
		spawn_setups = [{"needs": {"food": 6, "joy": 4}}, {}]
		setup_custom_queue(["drunkard", "samurai"])
		await _place_at_tier(2)
		await run_level()
		assert_eq(_turns_of("drunkard"), [4, 6, 8])
		assert_eq(_turns_of("samurai"), [5, 7], "no Enter: reset from the Drunkard's new rounds")
		_assert_clean()

	# --- Capacity -----------------------------------------------------------

	func test_clogging_by_capacity(tier = use_parameters([1, 2, 3])):
		## Three Samurai arrive on turns 2, 3 and 4. At T1 the first eats two rounds and the
		## third arrives on turn 4, just as the first round ends: the first Samurai starts
		## another round, so the seat stays taken and both others walk past. Each tier seats
		## one more Samurai at once.
		setup_custom_queue(["samurai", "samurai", "samurai"])
		await _place_at_tier(tier)
		await run_level()
		var eaters: Dictionary = {}
		for s in serves:
			eaters[s.guest] = eaters.get(s.guest, 0) + 1
		assert_eq(eaters.size(), tier, "T%d serves %d Samurai: %s" % [tier, tier, serves])
		for guest in eaters:
			assert_eq(eaters[guest], 2, "each eats two rounds")
		assert_eq(max_occupants, tier, "T%d seats %d at once" % [tier, tier])
		_assert_clean()

	func run_level_rest() -> void:
		## Finish a level started by play_turns: play until it ends.
		while not checker.is_level_ended():
			if not await _wait_for_player_action():
				break
			if checker.is_level_ended() or turns_played >= 40:
				break
			checker.check("player_action")
			turns_played += 1
			TurnSystem.player_action_complete()
		if TurnSystem.is_running:
			TurnSystem.stop_level()
		await _settle()
		checker.check_final()

# test/integration/test_on_spawn_skills.gd
extends "res://test/helpers/test_base.gd"

class TestElderSlowService:
	extends "res://test/helpers/test_base.gd"

	func test_slow_service_applies_modifier_on_spawn():
		var guest = create_guest("elder")
		register_guest(guest, Vector2i(1, 0))

		fire_for("on_spawn", TriggerContext.create("on_spawn") \
			.with_guest(guest).with_source(guest), [guest])

		var multiplier = guest.get_stat("service_duration_multiplier", 1)
		assert_gt(multiplier, 1, "Old man should have increased service duration")


class TestCatLadySummon:
	extends "res://test/helpers/test_base.gd"

	func test_summons_cat_on_spawn():
		var cat_lady = create_guest("cat_lady")
		register_guest(cat_lady, Vector2i(1, 0))
		var count_before = BoardSystem.active_guests.size()

		fire_for("on_spawn", TriggerContext.create("on_spawn") \
			.with_guest(cat_lady).with_source(cat_lady), [cat_lady])

		assert_eq(BoardSystem.active_guests.size(), count_before + 1,
			"Cat lady should summon one guest")
		var spawned = BoardSystem.active_guests.back()
		assert_eq(spawned.definition.id, "cat",
			"Summoned guest should be a cat")


class TestLanternBearerSummon:
	extends "res://test/helpers/test_base.gd"

	func test_summons_guests_from_queue_on_spawn():
		var bearer = create_guest("lantern_bearer")
		register_guest(bearer, Vector2i(1, 0))
		# Populate the guest queue with eligible guests
		var spirit_def = ContentRegistry.get_definition("guests", "playful_child")
		var ghost_def = ContentRegistry.get_definition("guests", "hungry_traveler")
		BoardSystem.guest_queue.append(spirit_def)
		BoardSystem.guest_queue.append(ghost_def)
		var count_before = BoardSystem.active_guests.size()

		fire_for("on_spawn", TriggerContext.create("on_spawn") \
			.with_guest(bearer).with_source(bearer), [bearer])

		# lantern_summon summons 2 mini guests by default
		assert_eq(BoardSystem.active_guests.size(), count_before + 2,
			"Lantern bearer should summon 2 guests from queue")

	func test_no_summon_with_empty_queue():
		var bearer = create_guest("lantern_bearer")
		register_guest(bearer, Vector2i(1, 0))
		# Leave guest_queue empty
		var count_before = BoardSystem.active_guests.size()

		fire_for("on_spawn", TriggerContext.create("on_spawn") \
			.with_guest(bearer).with_source(bearer), [bearer])

		assert_eq(BoardSystem.active_guests.size(), count_before,
			"Lantern bearer should not summon with empty queue")


class TestParadeOfferingBoostInteract:
	extends "res://test/helpers/test_base.gd"

	func test_beast_gains_bonus_interact_need():
		var relic = create_relic("parade_offering")
		register_relic(relic, Vector2i(1, 1))

		var beast = create_guest("baku")
		register_guest(beast, Vector2i(4, 0))
		var base_interact = beast.definition.base_needs.get("interact", 0)

		fire_for("on_spawn", TriggerContext.create("on_spawn") \
			.with_guest(beast).with_source(beast), [beast])

		assert_eq(beast.current_needs["interact"], base_interact + 2,
			"Beast should gain +2 interact need from Moonlit Offering")
		assert_eq(beast.initial_needs["interact"], base_interact + 2,
			"Initial needs should also be updated for UI denominator")

	func test_non_beast_does_not_gain_bonus_interact():
		var relic = create_relic("parade_offering")
		register_relic(relic, Vector2i(1, 1))

		var guest = create_guest("hungry_traveler")
		register_guest(guest, Vector2i(1, 0))
		var needs_before = guest.current_needs.duplicate()

		fire_for("on_spawn", TriggerContext.create("on_spawn") \
			.with_guest(guest).with_source(guest), [guest])

		assert_eq(guest.current_needs, needs_before,
			"Non-beast guest should not have needs modified")

	func test_does_not_modify_without_relic():
		var beast = create_guest("baku")
		register_guest(beast, Vector2i(4, 0))
		var base_interact = beast.definition.base_needs.get("interact", 0)

		fire_for("on_spawn", TriggerContext.create("on_spawn") \
			.with_guest(beast).with_source(beast), [beast])

		assert_eq(beast.current_needs["interact"], base_interact,
			"Beast interact need should be unchanged without relic")


class TestAkashitaRestockAll:
	extends "res://test/helpers/test_base.gd"

	func test_restocks_all_product_stalls_on_spawn():
		var akashita = create_guest("akashita")
		register_guest(akashita, Vector2i(4, 0))

		# Place two product stalls and deplete them
		var stall_a = create_stall("barley_tea")
		register_stall(stall_a, Vector2i(1, 1))
		stall_a.current_stock = 0

		var stall_b = create_stall("red_bean")
		register_stall(stall_b, Vector2i(3, 1))
		stall_b.current_stock = 0

		fire_for("on_spawn", TriggerContext.create("on_spawn") \
			.with_guest(akashita).with_source(akashita), [akashita])

		assert_gt(stall_a.current_stock, 0,
			"Akashita should restock first product stall on spawn")
		assert_gt(stall_b.current_stock, 0,
			"Akashita should restock second product stall on spawn")

	func test_no_effect_when_all_stalls_already_full():
		var akashita = create_guest("akashita")
		register_guest(akashita, Vector2i(4, 0))

		# Place a product stall that is already full
		var stall = create_stall("barley_tea")
		register_stall(stall, Vector2i(1, 1))
		var stock_before = stall.current_stock

		var results = fire_for("on_spawn", TriggerContext.create("on_spawn") \
			.with_guest(akashita).with_source(akashita), [akashita])

		assert_eq(stall.current_stock, stock_before,
			"Already-full stall should not change")
		# The restock effect should report failure (nothing to restock)
		var any_succeeded = false
		for result in results:
			if result.success:
				any_succeeded = true
		assert_false(any_succeeded,
			"Effect should fail when no stalls need restocking")

	func test_does_not_restock_service_stalls():
		var akashita = create_guest("akashita")
		register_guest(akashita, Vector2i(4, 0))

		# Place a service stall (not product)
		var service_stall = create_stall("footbath")
		register_stall(service_stall, Vector2i(1, 1))

		# Place a depleted product stall
		var product_stall = create_stall("barley_tea")
		register_stall(product_stall, Vector2i(3, 1))
		product_stall.current_stock = 0

		fire_for("on_spawn", TriggerContext.create("on_spawn") \
			.with_guest(akashita).with_source(akashita), [akashita])

		assert_gt(product_stall.current_stock, 0,
			"Product stall should be restocked")


class TestMerchantDoubleFee:
	extends "res://test/helpers/test_base.gd"

	## Arrive: the Merchant's fee_multiplier becomes 2, and StallInstance.get_fee_for_guest
	## (the one Fee read for entry checks and Coin charges) doubles every Fee he pays.

	func _arrive(guest_id: String) -> GuestInstance:
		var guest = create_guest(guest_id)
		register_guest(guest, Vector2i(1, 0))
		fire_for("on_spawn", TriggerContext.create("on_spawn") \
			.with_guest(guest).with_source(guest), [guest])
		return guest

	func test_arrive_doubles_his_fee_multiplier():
		var merchant = _arrive("merchant")
		assert_eq(float(merchant.get_stat("fee_multiplier", 1.0)), 2.0)

	func test_fees_double_and_free_stays_free():
		var merchant = _arrive("merchant")
		assert_eq(create_stall("spicy_skewers").get_fee_for_guest(merchant), 2, "Fee 1 -> 2")
		assert_eq(create_stall("footbath").get_fee_for_guest(merchant), 4, "Fee 2 -> 4")
		assert_eq(create_stall("candied_fruit").get_fee_for_guest(merchant), 6, "Fee 3 -> 6")
		assert_eq(create_stall("barley_tea").get_fee_for_guest(merchant), 0, "Free x2 is Free")

	func test_other_guests_pay_the_printed_fee():
		var pilgrim = _arrive("pilgrim")
		var footbath = create_stall("footbath")
		assert_eq(footbath.get_fee_for_guest(pilgrim), 2)
		assert_eq(footbath.get_fee_for_guest(null), footbath.get_cost_to_guest(), "no guest: printed Fee")

	func test_entry_check_uses_the_doubled_fee():
		var merchant = _arrive("merchant")
		var pilgrim = _arrive("pilgrim")
		var footbath = create_stall("footbath")  # Joy, Fee 2
		merchant.current_money = 3
		pilgrim.current_money = 3
		assert_false(footbath.can_serve_guest(merchant), "3 Coins can't pay a doubled Fee of 4")
		assert_true(footbath.can_serve_guest(pilgrim), "3 Coins pay the printed Fee of 2")
		merchant.current_money = 4
		assert_true(footbath.can_serve_guest(merchant), "4 Coins pay the doubled Fee")

	func test_zero_coin_merchant_still_enters_free_stalls():
		var merchant = _arrive("merchant")
		merchant.current_money = 0
		assert_true(create_stall("barley_tea").can_serve_guest(merchant), "Free x2 is still Free")
		assert_false(create_stall("spicy_skewers").can_serve_guest(merchant))

	func test_fee_changes_apply_before_doubling():
		# Mooncakes at Midnight become Free: still Free for him. Economical's -1 Fee is doubled too.
		var merchant = _arrive("merchant")
		var mooncakes = create_stall("mooncakes")
		register_stall(mooncakes, Vector2i(2, 1))
		assert_eq(mooncakes.get_fee_for_guest(merchant), 2, "Mooncakes Fee 1 -> 2 before Midnight")
		fire_for("on_midnight", TriggerContext.create("on_midnight").with_source(mooncakes), [mooncakes])
		assert_eq(mooncakes.get_cost_to_guest(), 0, "Midnight makes Mooncakes Free")
		assert_eq(mooncakes.get_fee_for_guest(merchant), 0, "Free stays Free for the Merchant")
		var footbath = create_stall("footbath")
		footbath.modifier_stack.add_modifier(StatModifier.new("cost_to_guest", StatModifier.Operation.ADD, -1, null))
		assert_eq(footbath.get_fee_for_guest(merchant), 2, "Fee 2 - 1 = 1, doubled to 2")

	func test_lantern_bearer_mini_merchant_keeps_double_fees():
		# A Lantern Bearer copy of a queued Merchant arrives with 1 Coin and its own Arrive skill.
		var bearer = create_guest("lantern_bearer")
		register_guest(bearer, Vector2i(1, 0))
		BoardSystem.guest_queue.append(ContentRegistry.get_definition("guests", "merchant"))
		fire_for("on_spawn", TriggerContext.create("on_spawn") \
			.with_guest(bearer).with_source(bearer), [bearer])
		var minis: Array = BoardSystem.active_guests.filter(
			func(g): return g.definition.id == "merchant")
		assert_eq(minis.size(), 2, "two Merchant copies arrive")
		for mini in minis:
			assert_eq(mini.get_effective_money(), 1, "each copy has 1 Coin")
			assert_eq(float(mini.get_stat("fee_multiplier", 1.0)), 2.0, "and still pays double")
			assert_gt(create_stall("spicy_skewers").get_fee_for_guest(mini), mini.get_effective_money(),
				"1 Coin can't pay a doubled Fee of 2: only Free stalls serve the copies")

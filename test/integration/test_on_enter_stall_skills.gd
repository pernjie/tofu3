# test/integration/test_on_enter_stall_skills.gd
extends "res://test/helpers/test_base.gd"


class TestDrunkardDisruptiveEntrance:
	extends "res://test/helpers/test_base.gd"

	func test_resets_service_durations_for_other_guests():
		var drunkard = create_guest("drunkard")
		var other = create_guest("playful_child")
		var stall = create_stall("stone_stacking")
		register_guest(drunkard, Vector2i(2, 0))
		register_guest(other, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		# Simulate other guest mid-service
		other.is_in_stall = true
		other.current_stall = stall
		stall.add_occupant(other)
		other.service_turns_remaining = 1  # almost done

		fire_for("on_enter_stall", TriggerContext.create("on_enter_stall") \
			.with_guest(drunkard).with_stall(stall).with_source(drunkard),
			[drunkard, stall])

		# Service timer should be reset to full duration (base * multiplier)
		var base_duration = stall.get_service_duration()
		var multiplier = other.get_stat("service_duration_multiplier", 1)
		var expected = int(base_duration * multiplier)
		assert_eq(other.service_turns_remaining, expected,
			"Drunkard should reset other guests' service timers")

	func test_does_not_reset_guests_in_other_stalls():
		var drunkard = create_guest("drunkard")
		var same_stall_guest = create_guest("playful_child")
		var other_stall_guest = create_guest("playful_child")
		var stall = create_stall("footbath")
		var other_stall = create_stall("stone_stacking")
		register_guest(drunkard, Vector2i(2, 0))
		register_guest(same_stall_guest, Vector2i(2, 0))
		register_guest(other_stall_guest, Vector2i(4, 0))
		register_stall(stall, Vector2i(2, 1))
		register_stall(other_stall, Vector2i(4, 1))
		same_stall_guest.is_in_stall = true
		same_stall_guest.current_stall = stall
		stall.add_occupant(same_stall_guest)
		same_stall_guest.service_turns_remaining = 1
		other_stall_guest.is_in_stall = true
		other_stall_guest.current_stall = other_stall
		other_stall.add_occupant(other_stall_guest)
		other_stall_guest.service_turns_remaining = 1

		fire_for("on_enter_stall", TriggerContext.create("on_enter_stall") \
			.with_guest(drunkard).with_stall(stall).with_source(drunkard),
			[drunkard, stall])

		assert_eq(same_stall_guest.service_turns_remaining,
			int(stall.get_service_duration() * same_stall_guest.get_stat("service_duration_multiplier", 1)),
			"Guest in the Drunkard's stall should be reset")
		assert_eq(other_stall_guest.service_turns_remaining, 1,
			"Guest in another stall on the street should be untouched")

	func test_does_not_reset_triggering_guest():
		var drunkard = create_guest("drunkard")
		var stall = create_stall("stone_stacking")
		register_guest(drunkard, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		# Drunkard is the one entering — should not be affected
		drunkard.is_in_stall = true
		drunkard.current_stall = stall
		stall.add_occupant(drunkard)
		drunkard.service_turns_remaining = 1

		fire_for("on_enter_stall", TriggerContext.create("on_enter_stall") \
			.with_guest(drunkard).with_stall(stall).with_source(drunkard),
			[drunkard, stall])

		# Drunkard's timer should NOT be reset (the effect skips context.guest)
		assert_eq(drunkard.service_turns_remaining, 1,
			"Drunkard should not reset own service timer")


class TestBlockEntry:
	extends "res://test/helpers/test_base.gd"

	func test_block_entry_effect_sets_blocked():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("barley_tea")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		# Apply wet status to guest (grants wet_block_entry skill)
		BoardSystem.inflict_status(guest, "wet", 1)

		var context = TriggerContext.create("on_pre_enter_stall") \
			.with_guest(guest).with_stall(stall).with_source(guest) \
			.with_target(guest).with_entry_result()
		fire_for("on_pre_enter_stall", context, [guest, stall])

		assert_true(context.entry_result["blocked"],
			"Wet guest should have entry blocked")

	func test_non_wet_guest_not_blocked():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("barley_tea")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		# No wet status

		var context = TriggerContext.create("on_pre_enter_stall") \
			.with_guest(guest).with_stall(stall).with_source(guest) \
			.with_target(guest).with_entry_result()
		fire_for("on_pre_enter_stall", context, [guest, stall])

		assert_false(context.entry_result["blocked"],
			"Non-wet guest should not have entry blocked")

	func test_wet_guest_can_enter_after_its_stack_is_spent():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("barley_tea")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		# Apply wet with 1 stack
		BoardSystem.inflict_status(guest, "wet", 1)

		# The first entry attempt is blocked and spends the only stack
		var first = TriggerContext.create("on_pre_enter_stall") \
			.with_guest(guest).with_stall(stall).with_source(guest) \
			.with_target(guest).with_entry_result()
		fire_for("on_pre_enter_stall", first, [guest, stall])
		assert_true(first.entry_result["blocked"], "1 Wet blocks one entry")
		assert_false(guest.has_status("wet"), "and is spent doing it")

		# The next attempt enters
		var context = TriggerContext.create("on_pre_enter_stall") \
			.with_guest(guest).with_stall(stall).with_source(guest) \
			.with_target(guest).with_entry_result()
		fire_for("on_pre_enter_stall", context, [guest, stall])

		assert_false(context.entry_result.get("blocked", false),
			"Guest should enter stall once its Wet is spent")


class TestNobleRefusesFree:
	extends "res://test/helpers/test_base.gd"

	## The Noble's on_pre_enter_stall skill blocks entry when the stall's live Fee
	## (get_cost_to_guest, every modifier counted) is Free at the moment he tries to enter.

	func after_each():
		TurnSystem._midnight_emitted = false
		super.after_each()

	func _blocked(guest: GuestInstance, stall: StallInstance) -> bool:
		var context = TriggerContext.create("on_pre_enter_stall") \
			.with_guest(guest).with_stall(stall).with_source(guest) \
			.with_target(guest).with_entry_result()
		fire_for("on_pre_enter_stall", context, [guest, stall])
		return context.entry_result.get("blocked", false)

	func _noble(x: int = 2) -> GuestInstance:
		var noble = create_guest("noble")
		register_guest(noble, Vector2i(x, 0))
		return noble

	func _economical(stall: StallInstance) -> StallInstance:
		var economical: EnhancementDefinition = ContentRegistry.get_definition("enhancements", "economical")
		stall.enhancements = [economical]
		stall.apply_enhancements([economical])
		return stall

	func test_enters_stalls_with_a_fee():
		var noble = _noble()
		for id in ["red_bean", "spicy_skewers", "teahouse", "footbath", "smelly_tofu", "candied_fruit"]:
			var stall = create_stall(id)
			assert_gte(stall.get_cost_to_guest(), 1, "%s has a Fee" % id)
			assert_false(_blocked(noble, stall), "the Noble enters %s" % id)

	func test_blocked_from_free_stalls():
		var noble = _noble()
		for id in ["barley_tea", "stone_stacking", "pickles", "paper_boats", "moon_terrace", "paper_offerings"]:
			var stall = create_stall(id)
			assert_eq(stall.get_cost_to_guest(), 0, "%s is Free" % id)
			assert_true(_blocked(noble, stall), "the Noble won't enter %s" % id)

	func test_economical_locks_him_out_of_a_fee_1_stall():
		var noble = _noble()
		var skewers = _economical(create_stall("spicy_skewers"))
		assert_eq(skewers.get_cost_to_guest(), 0, "Economical: Fee 1 - 1 = Free")
		assert_true(_blocked(noble, skewers), "a Free Spicy Skewers turns him away")
		var tofu = _economical(create_stall("smelly_tofu"))
		assert_eq(tofu.get_cost_to_guest(), 1, "Economical: Fee 2 - 1 = 1")
		assert_false(_blocked(noble, tofu), "Fee 1 is still a Fee")

	func test_checked_live_against_fee_modifiers():
		var noble = _noble()
		var red_bean = create_stall("red_bean")
		var discount := StatModifier.new("cost_to_guest", StatModifier.Operation.ADD, -1, null)
		red_bean.modifier_stack.add_modifier(discount)
		assert_eq(red_bean.get_cost_to_guest(), 0)
		assert_true(_blocked(noble, red_bean), "Fee 1 dropped to Free: blocked")
		red_bean.modifier_stack.remove_modifier(discount)
		assert_false(_blocked(noble, red_bean), "back to Fee 1: the Noble enters again")

	func test_mooncakes_lock_him_out_at_midnight():
		var noble = _noble(1)
		var mooncakes = BoardSystem.deploy_stall(ContentRegistry.get_definition("stalls", "mooncakes"), Vector2i(1, 1))
		assert_false(_blocked(noble, mooncakes), "Fee 1 before Midnight")
		TurnSystem._midnight_emitted = true
		EventBus.midnight_reached.emit()
		assert_eq(mooncakes.get_cost_to_guest(), 0, "Midnight makes Mooncakes Free")
		assert_true(_blocked(noble, mooncakes), "Free after Midnight")

	func test_pays_the_printed_fee():
		# No Fee change: he can enter whatever his Coins cover, like any guest.
		var noble = _noble()
		var footbath = create_stall("footbath")  # Joy, Fee 2
		assert_eq(noble.get_effective_money(), 10, "the Noble Arrives with 10 Coins")
		noble.current_money = 2
		assert_true(footbath.can_serve_guest(noble), "2 Coins pay the printed Fee 2")
		noble.current_money = 1
		assert_false(footbath.can_serve_guest(noble), "1 Coin does not")

	func test_other_guests_are_unaffected():
		var pilgrim = create_guest("pilgrim")
		register_guest(pilgrim, Vector2i(2, 0))
		assert_false(_blocked(pilgrim, create_stall("barley_tea")), "a Pilgrim still enters Free stalls")

	func test_lantern_bearer_copies_keep_the_refusal():
		# A Lantern Bearer copy of a queued Noble arrives with 1 Need, 1 Coin and his skill.
		var bearer = create_guest("lantern_bearer")
		register_guest(bearer, Vector2i(1, 0))
		BoardSystem.guest_queue.append(ContentRegistry.get_definition("guests", "noble"))
		fire_for("on_spawn", TriggerContext.create("on_spawn") \
			.with_guest(bearer).with_source(bearer), [bearer])
		var copies: Array = BoardSystem.active_guests.filter(func(g): return g.definition.id == "noble")
		assert_eq(copies.size(), 2, "two Noble copies arrive")
		for copy in copies:
			assert_eq(copy.get_effective_money(), 1, "each copy has 1 Coin")
			assert_true(_blocked(copy, create_stall("barley_tea")), "and still refuses Free stalls")
			assert_false(_blocked(copy, create_stall("red_bean")), "a Fee-1 stall is his only way in")


class TestTasterFulfillmentOneOnly:
	extends "res://test/helpers/test_base.gd"

	## The Taster's on_pre_enter_stall skill blocks entry unless the stall's effective
	## Fulfillment is exactly 1 at the moment it tries to enter.

	var aura_system: AuraSystem

	func before_each():
		super.before_each()
		aura_system = AuraSystem.new()
		add_child(aura_system)
		aura_system.set_board_system(BoardSystem)
		aura_system.set_status_effect_system(status_effect_system)
		BoardSystem.set_aura_system(aura_system)

	func after_each():
		BoardSystem.set_aura_system(null)
		if aura_system:
			aura_system.clear_all()
			remove_child(aura_system)
			aura_system.free()
			aura_system = null
		TurnSystem._midnight_emitted = false
		super.after_each()

	func _place(stall_id: String, slot_x: int) -> StallInstance:
		return BoardSystem.deploy_stall(ContentRegistry.get_definition("stalls", stall_id), Vector2i(slot_x, 1))

	func _blocked(guest: GuestInstance, stall: StallInstance) -> bool:
		var context = TriggerContext.create("on_pre_enter_stall") \
			.with_guest(guest).with_stall(stall).with_source(guest) \
			.with_target(guest).with_entry_result()
		fire_for("on_pre_enter_stall", context, [guest, stall])
		return context.entry_result.get("blocked", false)

	func _taster(x: int = 2) -> GuestInstance:
		var taster = create_guest("taster")
		register_guest(taster, Vector2i(x, 0))
		return taster

	func test_enters_fulfillment_1_stalls():
		var taster = _taster()
		for id in ["barley_tea", "red_bean", "teahouse", "zen_garden", "mooncakes", "moon_terrace"]:
			var stall = create_stall(id)
			assert_eq(stall.get_fulfillment(), 1, "%s is Fulfillment 1" % id)
			assert_false(_blocked(taster, stall), "Taster enters %s" % id)

	func test_blocked_from_fulfillment_2_plus_stalls():
		var taster = _taster()
		for id in ["stone_stacking", "spicy_skewers", "smelly_tofu", "ghost_stories", "footbath"]:
			var stall = create_stall(id)
			assert_ne(stall.get_fulfillment(), 1, "%s is not Fulfillment 1" % id)
			assert_true(_blocked(taster, stall), "Taster won't enter %s" % id)

	func test_blocked_from_fulfillment_0():
		var taster = _taster()
		var tea = create_stall("barley_tea")
		register_stall(tea, Vector2i(2, 1))
		BoardSystem.inflict_status(tea, "smelly", 1)
		assert_eq(tea.get_fulfillment(), 0, "Smelly drops Barley Tea to 0")
		assert_true(_blocked(taster, tea), "Fulfillment 0 is not Fulfillment 1")

	func test_other_guests_are_unaffected():
		var pilgrim = create_guest("pilgrim")
		register_guest(pilgrim, Vector2i(2, 0))
		assert_false(_blocked(pilgrim, create_stall("stone_stacking")))

	func test_smelly_tofu_opens_a_fulfillment_2_neighbour():
		var taster = _taster(1)
		var stones = _place("stone_stacking", 1)
		assert_true(_blocked(taster, stones), "Stone Stacking is Fulfillment 2")
		_place("smelly_tofu", 2)
		assert_true(stones.has_status("smelly"), "Smelly Tofu's aura reaches its neighbour")
		assert_eq(stones.get_fulfillment(), 1, "Smelly drops Fulfillment 2 to 1")
		assert_false(_blocked(taster, stones), "now the Taster enters")

	func test_moonlit_locks_out_a_fulfillment_1_stall():
		var taster = _taster(1)
		var tea = _place("barley_tea", 1)
		_place("moon_terrace", 2)
		assert_false(_blocked(taster, tea), "Moonlit is dormant before Midnight")
		TurnSystem._midnight_emitted = true
		EventBus.midnight_reached.emit()
		assert_true(tea.has_status("moonlit_1"), "Moon Terrace buffs its neighbour at Midnight")
		assert_eq(tea.get_fulfillment(), 2)
		assert_true(_blocked(taster, tea), "Fulfillment 2: the Taster walks past")

	func test_a_fulfillment_status_locks_out_a_fulfillment_1_stall():
		var taster = _taster()
		var tea = create_stall("barley_tea")
		register_stall(tea, Vector2i(2, 1))
		BoardSystem.inflict_status(tea, "moonlit_1", 1)
		assert_true(_blocked(taster, tea), "Moonlit (+1 Fulfillment) lifts 1 to 2")
		BoardSystem.revoke_status(tea, "moonlit_1")
		assert_false(_blocked(taster, tea), "checked live: back to 1, the Taster enters again")

	func test_mooncakes_lock_out_at_midnight():
		var taster = _taster(1)
		var mooncakes = _place("mooncakes", 1)
		assert_false(_blocked(taster, mooncakes), "Fulfillment 1 before Midnight")
		TurnSystem._midnight_emitted = true
		EventBus.midnight_reached.emit()
		assert_eq(mooncakes.get_fulfillment(), 2, "Midnight doubles Mooncakes' Fulfillment")
		assert_true(_blocked(taster, mooncakes), "Fulfillment 2 after Midnight")

	func test_refreshed_and_zen_garden_bonuses_do_not_change_fulfillment():
		# Fulfillment bonuses act after entry; the stall's Fulfillment stays 1.
		var taster = _taster()
		BoardSystem.inflict_status(taster, "refreshed", 1)
		BoardSystem.inflict_status(taster, "numb", 2)
		assert_false(_blocked(taster, create_stall("zen_garden")), "Zen Garden is Fulfillment 1")
		assert_false(_blocked(taster, create_stall("barley_tea")), "Refreshed doesn't change Fulfillment")

	func test_spells_and_beasts_still_fulfill_the_taster():
		var taster = _taster()
		# Blessing: fulfill 1 random need of a guest on the target tile.
		var blessing: SpellDefinition = ContentRegistry.get_definition("spells", "blessing")
		var context = TriggerContext.create("spell_cast").with_tile(taster.current_tile)
		for effect in SkillEffectFactory.create_all(blessing.effects):
			assert_true(effect.execute(context, null).success, "Blessing fulfills the Taster")
		assert_eq(taster.get_total_remaining_needs(), 2, "3 needs - 1")
		# Nine-Tailed Fox Encounter: +2 Joy on the walkway, no stall entry involved.
		var fox = create_guest("nine_tailed_fox")
		register_guest(fox, taster.current_tile.position)
		taster.current_needs["joy"] = 1
		fire_for("on_encounter", TriggerContext.create("on_encounter") \
			.with_guest(taster).with_source(fox).with_target(taster), [fox])
		assert_lt(taster.get_remaining_need("joy"), 1, "the Fox fulfills the Taster's Joy")

	func test_fulfillment_parameter_override():
		var taster = _taster()
		for skill in taster.skill_instances:
			if skill.definition.id == "taster_fulfillment_one_only":
				skill.parameter_overrides["fulfillment"] = 2
		assert_false(_blocked(taster, create_stall("stone_stacking")), "override: Fulfillment 2 only")
		assert_true(_blocked(taster, create_stall("barley_tea")))

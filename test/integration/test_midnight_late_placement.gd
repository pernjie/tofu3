# test/integration/test_midnight_late_placement.gd
extends "res://test/helpers/test_base.gd"

## "Midnight:" skills fire once per night. A stall placed after Midnight fires
## its own Midnight: skills once, on placement (TriggerSystem._catch_up_midnight).


class TestLateMidnightPlacement:
	extends "res://test/helpers/test_base.gd"

	func _reach_midnight() -> void:
		# Mirrors TurnSystem: set the flag, then emit the event.
		TurnSystem._midnight_emitted = true
		EventBus.midnight_reached.emit()

	func _deploy(stall_id: String, pos: Vector2i) -> StallInstance:
		var def = ContentRegistry.get_definition("stalls", stall_id)
		return BoardSystem.deploy_stall(def, pos)

	func after_each():
		TurnSystem._midnight_emitted = false
		super.after_each()

	func test_teahouse_placed_after_midnight_closes():
		_reach_midnight()
		var teahouse = _deploy("teahouse", Vector2i(2, 1))
		assert_true(teahouse.has_status("closed"),
			"Teahouse placed after Midnight closes at once")

	func test_teahouse_placed_before_midnight_stays_open_until_midnight():
		var teahouse = _deploy("teahouse", Vector2i(2, 1))
		assert_false(teahouse.has_status("closed"), "Open before Midnight")
		_reach_midnight()
		assert_true(teahouse.has_status("closed"), "Closes at Midnight")

	func test_mooncake_placed_after_midnight_doubles_and_is_free():
		_reach_midnight()
		var mooncake = _deploy("mooncakes", Vector2i(2, 1))
		var base = mooncake.get_current_tier_data()
		assert_eq(mooncake.get_fulfillment(), base.fulfillment * 2, "Late Mooncake doubles Fulfillment")
		assert_eq(mooncake.get_cost_to_guest(), 0, "Late Mooncake becomes Free")

	func test_silk_market_placed_after_midnight_serves_food():
		_reach_midnight()
		var silk = _deploy("silk_market", Vector2i(2, 1))
		assert_eq(silk.get_need_type(), "food", "Late Silk Market switches to Food")

	func test_already_placed_stall_not_double_fired_by_late_placement():
		var early = _deploy("mooncakes", Vector2i(2, 1))
		_reach_midnight()
		var base_value: int = early.get_current_tier_data().fulfillment
		assert_eq(early.get_fulfillment(), base_value * 2, "Early Mooncake doubled at Midnight")

		var late = _deploy("mooncakes", Vector2i(4, 1))
		assert_eq(early.get_fulfillment(), base_value * 2,
			"Placing another Midnight stall must not re-fire the early one (no ×4)")
		assert_eq(late.get_fulfillment(), base_value * 2, "Late Mooncake doubled once")

	func test_late_placement_does_not_fire_other_entities_midnight_skills():
		# Spider Lady's Midnight: skill already fired; a late stall must not re-run it.
		var spider = create_guest("spider_lady")
		register_guest(spider, Vector2i(1, 0))
		_reach_midnight()
		var food_after_midnight: int = spider.get_remaining_need("food")
		spider.current_needs["joy"] = 3  # e.g. Joy gained after Midnight

		_deploy("teahouse", Vector2i(2, 1))

		assert_eq(spider.get_remaining_need("joy"), 3,
			"Spider Lady's Midnight transform must not re-fire on a late placement")
		assert_eq(spider.get_remaining_need("food"), food_after_midnight)

	func test_merge_after_midnight_does_not_refire():
		var mooncake = _deploy("mooncakes", Vector2i(2, 1))
		_reach_midnight()
		var upgraded = _deploy("mooncakes", Vector2i(2, 1))
		assert_eq(upgraded.current_tier, 2, "Second card merges")
		assert_eq(upgraded.get_fulfillment(), upgraded.get_current_tier_data().fulfillment * 2,
			"Merged Mooncake keeps one ×2, not ×4")
		assert_eq(mooncake, upgraded, "Merge upgrades the same instance")

	func test_late_teahouse_merge_keeps_single_closed():
		_reach_midnight()
		var teahouse = _deploy("teahouse", Vector2i(2, 1))
		_deploy("teahouse", Vector2i(2, 1))
		assert_eq(teahouse.current_tier, 2)
		assert_true(teahouse.has_status("closed"), "Still Closed after the Merge")
		assert_eq(teahouse.get_status("closed").stacks, 1, "Closed applied once")


class TestLateMoonTerrace:
	## Moon Terrace is a midnight_only aura (AuraSystem), not a Midnight: skill;
	## a late shrine switches on at once.
	extends "res://test/helpers/test_base.gd"

	var aura_system: AuraSystem

	func before_each():
		super.before_each()
		aura_system = AuraSystem.new()
		add_child(aura_system)
		aura_system.set_board_system(BoardSystem)
		aura_system.set_status_effect_system(status_effect_system)
		BoardSystem.set_aura_system(aura_system)

	func after_each():
		TurnSystem._midnight_emitted = false
		BoardSystem.set_aura_system(null)
		if aura_system:
			aura_system.clear_all()
			remove_child(aura_system)
			aura_system.free()
			aura_system = null
		super.after_each()

	func test_moon_terrace_placed_after_midnight_buffs_neighbour():
		var def_target = ContentRegistry.get_definition("stalls", "barley_tea")
		var target = BoardSystem.deploy_stall(def_target, Vector2i(3, 1))
		TurnSystem._midnight_emitted = true
		EventBus.midnight_reached.emit()

		var def_shrine = ContentRegistry.get_definition("stalls", "moon_terrace")
		BoardSystem.deploy_stall(def_shrine, Vector2i(2, 1))

		assert_true(target.has_status("moonlit_1"),
			"Moon Terrace placed after Midnight buffs its neighbour at once")
		assert_eq(target.get_fulfillment(), target.get_current_tier_data().fulfillment + 1)

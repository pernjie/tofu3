# test/integration/test_aura_skills.gd
extends "res://test/helpers/test_base.gd"


class TestMoonTerraceAura:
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
		BoardSystem.set_aura_system(null)
		if aura_system:
			aura_system.clear_all()
			remove_child(aura_system)
			aura_system.free()
			aura_system = null
		super.after_each()

	func register_stall_with_aura(stall: StallInstance, position: Vector2i) -> void:
		register_stall(stall, position)
		EventBus.stall_placed.emit(stall, null)

	# --- Before midnight: dormant ---

	func test_no_buff_before_midnight():
		var shrine = create_stall("moon_terrace")
		var target = create_stall("barley_tea")
		register_stall_with_aura(shrine, Vector2i(2, 1))
		register_stall_with_aura(target, Vector2i(3, 1))

		assert_false(target.has_status("moonlit_1"),
			"Adjacent stall should not have moonlit before midnight")
		var tier_data = target.get_current_tier_data()
		assert_eq(target.get_fulfillment(), tier_data.fulfillment,
			"Adjacent stall value should be unmodified before midnight")

	func test_no_aura_tiles_shown_before_midnight():
		var shrine = create_stall("moon_terrace")
		register_stall_with_aura(shrine, Vector2i(2, 1))

		var tiles = aura_system.get_all_aura_tiles()
		assert_true(tiles.is_empty(),
			"No aura tiles should be visible before midnight")

	# --- After midnight: active ---

	func test_buffs_adjacent_stall_after_midnight():
		var shrine = create_stall("moon_terrace")
		var target = create_stall("barley_tea")
		register_stall_with_aura(shrine, Vector2i(2, 1))
		register_stall_with_aura(target, Vector2i(3, 1))

		EventBus.midnight_reached.emit()

		assert_true(target.has_status("moonlit_1"),
			"Adjacent stall should have moonlit_1 after midnight")
		var tier_data = target.get_current_tier_data()
		assert_eq(target.get_fulfillment(), tier_data.fulfillment + 1,
			"Adjacent stall value should be +1 after midnight")

	func test_does_not_buff_self():
		var shrine = create_stall("moon_terrace")
		register_stall_with_aura(shrine, Vector2i(2, 1))

		EventBus.midnight_reached.emit()

		assert_false(shrine.has_status("moonlit_1"),
			"Moon Terrace should not buff itself")

	func test_does_not_buff_distant_stall():
		var shrine = create_stall("moon_terrace")
		var distant = create_stall("barley_tea")
		register_stall_with_aura(shrine, Vector2i(2, 1))
		register_stall_with_aura(distant, Vector2i(4, 1))

		EventBus.midnight_reached.emit()

		assert_false(distant.has_status("moonlit_1"),
			"Stall 2 tiles away should not receive moonlit buff")

	func test_buffs_multiple_adjacent_stalls():
		var shrine = create_stall("moon_terrace")
		var target_a = create_stall("barley_tea")
		var target_b = create_stall("stone_stacking")
		register_stall_with_aura(shrine, Vector2i(2, 1))
		register_stall_with_aura(target_a, Vector2i(3, 1))
		register_stall_with_aura(target_b, Vector2i(1, 1))

		EventBus.midnight_reached.emit()

		assert_true(target_a.has_status("moonlit_1"),
			"First adjacent stall should have moonlit")
		assert_true(target_b.has_status("moonlit_1"),
			"Second adjacent stall should have moonlit")

	# --- Tier scaling ---

	func test_tier_2_gives_plus_2_value():
		var shrine = create_stall("moon_terrace")
		shrine.upgrade()
		var target = create_stall("barley_tea")
		register_stall_with_aura(shrine, Vector2i(2, 1))
		register_stall_with_aura(target, Vector2i(3, 1))

		EventBus.midnight_reached.emit()

		assert_true(target.has_status("moonlit_2"),
			"Tier 2 shrine should apply moonlit_2")
		var tier_data = target.get_current_tier_data()
		assert_eq(target.get_fulfillment(), tier_data.fulfillment + 2,
			"Adjacent stall value should be +2 from tier 2 shrine")

	func test_tier_3_gives_plus_3_value():
		var shrine = create_stall("moon_terrace")
		shrine.upgrade()
		shrine.upgrade()
		var target = create_stall("barley_tea")
		register_stall_with_aura(shrine, Vector2i(2, 1))
		register_stall_with_aura(target, Vector2i(3, 1))

		EventBus.midnight_reached.emit()

		assert_true(target.has_status("moonlit_3"),
			"Tier 3 shrine should apply moonlit_3")
		var tier_data = target.get_current_tier_data()
		assert_eq(target.get_fulfillment(), tier_data.fulfillment + 3,
			"Adjacent stall value should be +3 from tier 3 shrine")

	# --- Stall placed after midnight ---

	func test_stall_placed_after_midnight_gets_buff():
		var shrine = create_stall("moon_terrace")
		register_stall_with_aura(shrine, Vector2i(2, 1))

		EventBus.midnight_reached.emit()

		var target = create_stall("barley_tea")
		register_stall_with_aura(target, Vector2i(3, 1))

		assert_true(target.has_status("moonlit_1"),
			"Stall placed after midnight should receive moonlit from active shrine")


class TestAuraSourceTracking:
	extends "res://test/helpers/test_base.gd"

	## Each aura source tracks the status it applied to each target. A target
	## keeps an aura status while any aura still covers it with that status: a
	## source leaving, shrinking or switching status (a Moon Terrace merge) only
	## releases its own hold. Slots: A (2,1) | M (3,1) | B (4,1) | N (5,1).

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
		super.after_each()

	func _place(stall_id: String, pos: Vector2i) -> StallInstance:
		var stall := create_stall(stall_id)
		register_stall(stall, pos)
		EventBus.stall_placed.emit(stall, null)
		return stall

	func _base(stall: StallInstance) -> int:
		return stall.get_current_tier_data().fulfillment

	func test_overlapping_aura_keeps_status_when_one_source_leaves():
		var a := _place("smelly_tofu", Vector2i(2, 1))
		var m := _place("barley_tea", Vector2i(3, 1))
		var b := _place("smelly_tofu", Vector2i(4, 1))
		assert_true(m.has_status("smelly"))
		assert_eq(m.get_fulfillment(), _base(m) - 1, "Smelly doesn't stack: -1 from two sources")
		aura_system.unregister_auras(a)
		assert_true(m.has_status("smelly"), "B still covers M")
		assert_eq(m.get_fulfillment(), _base(m) - 1)
		aura_system.unregister_auras(b)
		assert_false(m.has_status("smelly"), "the last source's release removes it")
		assert_eq(m.get_fulfillment(), _base(m))

	func test_release_order_does_not_matter():
		var a := _place("smelly_tofu", Vector2i(2, 1))
		var m := _place("barley_tea", Vector2i(3, 1))
		var b := _place("smelly_tofu", Vector2i(4, 1))
		aura_system.unregister_auras(b)
		assert_true(m.has_status("smelly"), "A still covers M")
		aura_system.unregister_auras(a)
		assert_false(m.has_status("smelly"))

	func test_overlapping_aura_survives_a_merge_of_one_source():
		_place("smelly_tofu", Vector2i(2, 1))
		var m := _place("barley_tea", Vector2i(3, 1))
		var b := _place("smelly_tofu", Vector2i(4, 1))
		BoardSystem.upgrade_and_notify(b)
		assert_true(m.has_status("smelly"))
		assert_eq(m.get_fulfillment(), _base(m) - 1)

	func test_moon_terrace_merge_after_midnight_swaps_its_moonlit():
		var terrace := _place("moon_terrace", Vector2i(2, 1))
		var m := _place("barley_tea", Vector2i(3, 1))
		EventBus.midnight_reached.emit()
		assert_true(m.has_status("moonlit_1"))
		BoardSystem.upgrade_and_notify(terrace)
		assert_false(m.has_status("moonlit_1"), "the T1 Moonlit is released on the merge")
		assert_true(m.has_status("moonlit_2"))
		assert_eq(m.get_fulfillment(), _base(m) + 2, "T2 Moon Terrace: +2 Fulfillment, as its text says")

	func test_two_moon_terraces_merge_one_keeps_the_others_moonlit():
		var a := _place("moon_terrace", Vector2i(2, 1))
		var m := _place("barley_tea", Vector2i(3, 1))
		_place("moon_terrace", Vector2i(4, 1))
		var n := _place("barley_tea", Vector2i(1, 1))  # only A covers N
		EventBus.midnight_reached.emit()
		BoardSystem.upgrade_and_notify(a)
		assert_true(m.has_status("moonlit_1"), "B (T1) still covers M")
		assert_true(m.has_status("moonlit_2"), "A (T2) covers M")
		assert_eq(m.get_fulfillment(), _base(m) + 3)
		assert_false(n.has_status("moonlit_1"), "A's old Moonlit left N")
		assert_eq(n.get_fulfillment(), _base(n) + 2)

	func test_clear_all_releases_everything():
		_place("smelly_tofu", Vector2i(2, 1))
		var m := _place("barley_tea", Vector2i(3, 1))
		_place("smelly_tofu", Vector2i(4, 1))
		aura_system.clear_all()
		assert_false(m.has_status("smelly"))

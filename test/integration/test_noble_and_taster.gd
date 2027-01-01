# test/integration/test_noble_and_taster.gd
extends "res://test/helpers/turn_test_base.gd"

## Full turns through the real TurnSystem for the Noble (never enters Free stalls) and
## the Taster (enters only Fulfillment-1 stalls). Trigger-level cases live in
## test_on_enter_stall_skills.gd (TestNobleRefusesFree, TestTasterFulfillmentOneOnly).


class TestNobleTurns:
	extends "res://test/helpers/turn_test_base.gd"

	var served: Array = []  # [{guest, stall, money_after}] for every serve

	func before_each():
		super.before_each()
		served.clear()
		EventBus.guest_served.connect(_on_guest_served)

	func after_each():
		EventBus.guest_served.disconnect(_on_guest_served)
		await super.after_each()

	func _on_guest_served(guest, stall) -> void:
		served.append({"guest": guest.definition.id, "stall": stall.definition.id,
			"money_after": guest.current_money})

	func test_skips_free_stalls_and_pays_printed_fees():
		setup_custom_queue(["noble"])
		await place_stall("red_bean", slot_behind_path(1))  # Stocked, Food 1, Fee 1: charged on entry
		await place_stall("barley_tea", slot_behind_path(2))  # Stocked, Food 1, Free
		await place_stall("footbath", slot_behind_path(3))  # Service, Joy 2, Fee 2: charged on completion
		await place_stall("stone_stacking", slot_behind_path(4))  # Service, Joy 2, Free
		await place_stall("spicy_skewers", slot_behind_path(5))  # Stocked, Food 2, Fee 1
		await run_level()

		var stalls: Array = served.map(func(s): return s.stall)
		assert_eq(stalls, ["red_bean", "footbath", "spicy_skewers"], "the Noble walks past both Free stalls")
		assert_eq(served[0].money_after, 9, "Red Bean: the printed Fee 1 (10 -> 9)")
		assert_eq(served[1].money_after, 7, "Footbath: the printed Fee 2 (9 -> 7)")
		assert_eq(served[2].money_after, 6, "Spicy Skewers: the printed Fee 1 (7 -> 6)")
		assert_eq(GameManager.reputation, 9, "J1 left wanting: drifts back, -1 Reputation")
		assert_no_violations()

	func test_economical_makes_a_fee_1_stall_free_and_turns_him_away():
		setup_custom_queue(["noble"])
		var cheap := await place_stall("spicy_skewers", slot_behind_path(1))
		var economical: EnhancementDefinition = ContentRegistry.get_definition("enhancements", "economical")
		cheap.enhancements = [economical]
		cheap.apply_enhancements([economical])
		assert_eq(cheap.get_cost_to_guest(), 0, "Economical drops Fee 1 to Free")
		await place_stall("spicy_skewers", slot_behind_path(3))  # plain: Fee 1, Fulfillment 2
		await run_level()

		var stalls: Array = served.map(func(s): return s.stall)
		assert_eq(stalls, ["spicy_skewers"], "only the plain Spicy Skewers serves him")
		assert_eq(served[0].money_after, 9, "pays the printed Fee 1 there")
		assert_no_violations()


class TestTasterTurns:
	extends "res://test/helpers/turn_test_base.gd"

	var aura_system: AuraSystem
	var served: Array = []  # stall ids, in serve order
	var fulfilled: Dictionary = {}  # need_type -> total fulfilled

	func before_each():
		super.before_each()
		aura_system = AuraSystem.new()
		add_child(aura_system)
		aura_system.set_board_system(BoardSystem)
		aura_system.set_status_effect_system(status_effect_system)
		BoardSystem.set_aura_system(aura_system)
		served.clear()
		fulfilled.clear()
		EventBus.guest_served.connect(_on_guest_served)
		EventBus.guest_need_fulfilled.connect(_on_need_fulfilled)

	func after_each():
		EventBus.guest_served.disconnect(_on_guest_served)
		EventBus.guest_need_fulfilled.disconnect(_on_need_fulfilled)
		await super.after_each()
		BoardSystem.set_aura_system(null)
		aura_system.clear_all()
		remove_child(aura_system)
		aura_system.free()
		aura_system = null

	func _on_guest_served(_guest, stall) -> void:
		served.append(stall.definition.id)

	func _on_need_fulfilled(_guest, need_type, amount, _source = null) -> void:
		fulfilled[need_type] = fulfilled.get(need_type, 0) + amount

	func test_skips_fulfillment_2_and_enters_fulfillment_1():
		setup_custom_queue(["taster"])
		await place_stall("stone_stacking", slot_behind_path(1))  # Joy, Fulfillment 2
		await place_stall("barley_tea", slot_behind_path(2))  # Food, Fulfillment 1
		await place_stall("spicy_skewers", slot_behind_path(4))  # Food, Fulfillment 2
		await place_stall("red_bean", slot_behind_path(6))  # Food, Fulfillment 1
		await run_level()

		assert_eq(served, ["barley_tea", "red_bean"], "only the Fulfillment-1 stalls serve the Taster")
		assert_eq(fulfilled.get("food", 0), 2, "F2 fulfilled")
		assert_eq(fulfilled.get("joy", 0), 0, "Stone Stacking (Fulfillment 2) never served its Joy")
		assert_eq(GameManager.reputation, 9, "J1 left wanting: drifts back, -1 Reputation")
		assert_no_violations()

	func test_smelly_tofu_neighbour_opens_stone_stacking():
		setup_custom_queue(["taster"])
		var stones := await place_stall("stone_stacking", slot_behind_path(1))
		await place_stall("smelly_tofu", slot_behind_path(2))  # Fulfillment 3: the Taster skips it
		await place_stall("barley_tea", slot_behind_path(4))  # not Smelly's neighbour: Fulfillment 1
		await place_stall("pickles", slot_behind_path(6))  # Free Food, Fulfillment 1
		assert_eq(stones.get_fulfillment(), 1, "Smelly drops Stone Stacking to 1")
		await run_level()

		assert_eq(served, ["stone_stacking", "barley_tea", "pickles"])
		assert_eq(fulfilled.get("joy", 0), 1, "Stone Stacking serves exactly 1 Joy now")
		assert_eq(GameManager.reputation, 10, "the Taster Ascends")
		assert_no_violations()

# test/integration/test_merchant_and_taster.gd
extends "res://test/helpers/turn_test_base.gd"

## Full turns through the real TurnSystem for the Merchant (pays double Fees) and the
## Taster (enters only Serving-1 stalls). Trigger-level cases live in
## test_on_spawn_skills.gd (TestMerchantDoubleFee) and test_on_enter_stall_skills.gd
## (TestTasterServingOneOnly).


class TestMerchantTurns:
	extends "res://test/helpers/turn_test_base.gd"

	var served: Array = []  # [{stall, money_after}] for every serve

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

	func test_pays_double_on_entry_and_on_service_completion():
		setup_custom_queue(["merchant"])
		await place_stall("red_bean", slot_behind_path(1))  # Stocked, Food 1, Fee 1: charged on entry
		await place_stall("footbath", slot_behind_path(3))  # Service, Joy 2, Fee 2: charged on completion
		await place_stall("barley_tea", slot_behind_path(5))  # Stocked, Food 1, Free
		await run_level()

		var stalls: Array = served.map(func(s): return s.stall)
		assert_eq(stalls, ["red_bean", "footbath", "barley_tea"], "the Merchant visits all three")
		assert_eq(served[0].money_after, 10, "Red Bean: Fee 1 x2 = 2 (12 -> 10)")
		assert_eq(served[1].money_after, 6, "Footbath: Fee 2 x2 = 4 (10 -> 6)")
		assert_eq(served[2].money_after, 6, "Barley Tea: Free x2 is still Free")
		assert_no_violations()

	func test_walks_past_a_fee_he_cannot_double():
		setup_custom_queue(["merchant"])
		await place_stall("footbath", slot_behind_path(1))  # Fee 2 -> 4
		await place_stall("stone_stacking", slot_behind_path(3))  # Free Joy 2
		var drain := func(_turn: int) -> void:
			for guest in BoardSystem.active_guests:
				if guest.definition.id == "merchant" and guest.current_money > 3:
					guest.current_money = 3  # enough for the printed Fee 2, not the doubled 4
		await run_level(drain)

		var stalls: Array = served.map(func(s): return s.stall)
		assert_eq(stalls, ["stone_stacking"], "skips the Footbath, enters the Free stall")
		assert_eq(served[0].money_after, 3, "Free costs him nothing")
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

	func test_skips_serving_2_and_enters_serving_1():
		setup_custom_queue(["taster"])
		await place_stall("stone_stacking", slot_behind_path(1))  # Joy, Serving 2
		await place_stall("barley_tea", slot_behind_path(2))  # Food, Serving 1
		await place_stall("spicy_skewers", slot_behind_path(4))  # Food, Serving 2
		await place_stall("red_bean", slot_behind_path(6))  # Food, Serving 1
		await run_level()

		assert_eq(served, ["barley_tea", "red_bean"], "only the Serving-1 stalls serve the Taster")
		assert_eq(fulfilled.get("food", 0), 2, "F2 fulfilled")
		assert_eq(fulfilled.get("joy", 0), 0, "Stone Stacking (Serving 2) never served its Joy")
		assert_eq(GameManager.reputation, 9, "J1 left wanting: drifts back, -1 Reputation")
		assert_no_violations()

	func test_smelly_tofu_neighbour_opens_stone_stacking():
		setup_custom_queue(["taster"])
		var stones := await place_stall("stone_stacking", slot_behind_path(1))
		await place_stall("smelly_tofu", slot_behind_path(2))  # Serving 3: the Taster skips it
		await place_stall("barley_tea", slot_behind_path(4))  # not Smelly's neighbour: Serving 1
		await place_stall("pickles", slot_behind_path(6))  # Free Food, Serving 1
		assert_eq(stones.get_value(), 1, "Smelly drops Stone Stacking to 1")
		await run_level()

		assert_eq(served, ["stone_stacking", "barley_tea", "pickles"])
		assert_eq(fulfilled.get("joy", 0), 1, "Stone Stacking serves exactly 1 Joy now")
		assert_eq(GameManager.reputation, 10, "the Taster Ascends")
		assert_no_violations()

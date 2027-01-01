# test/integration/test_on_pass_stall_skills.gd
extends "res://test/helpers/turn_test_base.gd"

## Hungry Traveler: "Passes a restocking Food stall: +1 Food need." (hangry_pass_restocking,
## on_pass_stall). Rulings (Pern Jie, 2027-01-01):
## - Once per Traveler, shown by the Hangry mark (a "marker" status: no effect of its own,
##   never a buff or debuff) that the skill checks; a marked Traveler never triggers again.
## - Only while the Traveler still needs Food.
## - "Restocking": a Stocked stall serving Food at 0 Stock, its Restock countdown running
##   (StallInstance.is_restocking). Not a full Service stall, an unaffordable stall, a
##   stall with Stock, or a sold-out stall that never Restocks on its own.
## - "Passes": in STALL_ENTRY the Traveler stands in front of the stall, could try it
##   (TurnSystem._may_enter_a_stall) and doesn't get in (EventBus.guest_passed_stall).
##   Tiles walked over without stopping (speed > 1) are not passed.
##
## Phase tests run STALL_ENTRY on guests placed on walkway tile (1, 0), in front of slot
## (1, 1); register_guest puts guests on the street settled (they can act).

const FRONT: Vector2i = Vector2i(1, 0)
const SLOT: Vector2i = Vector2i(1, 1)

var passes: Array = []  # [[guest, stall]] from EventBus.guest_passed_stall


func before_each():
	super.before_each()
	passes.clear()
	EventBus.guest_passed_stall.connect(_on_passed)


func after_each():
	EventBus.guest_passed_stall.disconnect(_on_passed)
	await super.after_each()


func _on_passed(guest, stall) -> void:
	passes.append([guest, stall])


func _place(stall_id: String, stock: int, cooldown: int = 0, pos: Vector2i = SLOT) -> StallInstance:
	var stall := create_stall(stall_id)
	register_stall(stall, pos)
	stall.current_stock = stock
	stall.restock_cooldown = cooldown
	return stall


func _traveler(pos: Vector2i = FRONT) -> GuestInstance:
	var guest := create_guest("hungry_traveler")
	register_guest(guest, pos)
	return guest


func _stall_entry() -> void:
	await TurnSystem._execute_stall_entry()
	TurnSystem.current_phase = TurnSystem.Phase.IDLE


func _assert_not_hangry(guest: GuestInstance, food: int, why: String) -> void:
	assert_eq(guest.get_remaining_need("food"), food, "%s: Food need unchanged" % why)
	assert_eq(guest.initial_needs.get("food", 0), food, "%s: no extra Food need" % why)
	assert_false(guest.has_status("hangry"), "%s: no Hangry mark" % why)


# =============================================================================
# Data
# =============================================================================

func test_traveler_card_text_is_the_decided_wording():
	var def := ContentRegistry.get_definition("guests", "hungry_traveler") as GuestDefinition
	assert_eq(def.get_description(), "Passes a restocking Food stall: +1 Food need.")


func test_hangry_is_a_passive_one_stack_marker():
	var def := ContentRegistry.get_definition("status_effects", "hangry") as StatusEffectDefinition
	assert_eq(def.effect_type, "marker", "neither a buff nor a debuff")
	assert_eq(def.stack_type, "passive", "lasts until the Traveler leaves")
	assert_eq(def.max_stacks, 1)
	assert_true(def.stat_modifiers.is_empty() and def.granted_skills.is_empty(), "no effect of its own")


# =============================================================================
# Triggering
# =============================================================================

func test_passing_a_restocking_food_stall_adds_one_food_need_and_the_mark():
	var tea := _place("barley_tea", 0, 2)
	var guest := _traveler()
	await _stall_entry()
	assert_eq(passes, [[guest, tea]], "the Traveler passed the Tea")
	assert_false(guest.is_in_stall)
	assert_eq(guest.get_remaining_need("food"), 4, "+1 Food need")
	assert_eq(guest.initial_needs["food"], 4, "the need itself grew (0/4)")
	assert_true(guest.has_status("hangry"), "marked Hangry")
	assert_eq(guest.get_status("hangry").stacks, 1)


func test_a_stall_drained_by_the_guest_ahead_counts_on_the_same_turn():
	## Stocked entries resolve one guest at a time: the first Traveler empties the Tea and
	## starts its Restock; the second's entry check then finds it restocking.
	var tea := _place("barley_tea", 1)
	var first := _traveler()
	var second := _traveler()
	await _stall_entry()
	assert_true(first.is_in_stall and first.current_stall == tea)
	assert_false(first.has_status("hangry"))
	assert_true(second.has_status("hangry"))
	assert_eq(second.get_remaining_need("food"), 4)


func test_the_once_limit_a_marked_traveler_never_triggers_again():
	_place("barley_tea", 0, 3)
	var guest := _traveler()
	await _stall_entry()
	assert_eq(guest.get_remaining_need("food"), 4)
	# Same stall next turn (stayed put), then a second restocking Tea further on
	await _stall_entry()
	_place("barley_tea", 0, 3, Vector2i(2, 1))
	guest.current_tile = BoardSystem.board.get_tile_at(Vector2i(2, 0))
	await _stall_entry()
	assert_eq(passes.size(), 3, "it passed a restocking Tea three times")
	assert_eq(guest.get_remaining_need("food"), 4, "only the first pass added Food need")
	assert_eq(guest.initial_needs["food"], 4)
	assert_eq(guest.get_status("hangry").stacks, 1, "one mark")


func test_applying_hangry_twice_keeps_one_stack():
	var guest := _traveler()
	BoardSystem.inflict_status(guest, "hangry")
	BoardSystem.inflict_status(guest, "hangry")
	assert_eq(guest.status_effects.size(), 1)
	assert_eq(guest.get_status("hangry").stacks, 1)


func test_debuff_cleanses_and_checks_ignore_the_mark():
	## A cleanse (remove_status "debuff", Footbath / Healthy) must not re-arm the once-limit.
	var guest := _traveler()
	BoardSystem.inflict_status(guest, "hangry")
	BoardSystem.inflict_status(guest, "wet")
	var context := TriggerContext.create(SkillTriggers.ON_SERVE)
	context.with_guest(guest).with_target(guest)
	var cleanse := RemoveStatusEffect.new(
		{"type": "remove_status", "target": "guest", "status_filter": "debuff", "count": -1})
	cleanse.execute(context, null)
	assert_false(guest.has_status("wet"), "the cleanse removed the debuff")
	assert_true(guest.has_status("hangry"), "a debuff cleanse keeps the mark")
	var has_debuff := HasDebuffCondition.new({"type": "has_debuff", "target": "guest"})
	assert_false(has_debuff.evaluate(context, null), "the mark alone is not a debuff")


# =============================================================================
# Not triggering
# =============================================================================

func test_no_trigger_while_fed():
	_place("barley_tea", 0, 2)
	var guest := _traveler()
	guest.current_needs["food"] = 0  # fed (initial stays 3)
	await _stall_entry()
	assert_eq(passes.size(), 1, "it still passes the Tea")
	assert_eq(guest.get_remaining_need("food"), 0, "fed: nothing added")
	assert_false(guest.has_status("hangry"), "fed: no mark")


func test_no_trigger_for_a_full_service_stall():
	## Hotpot (Service, Food, 1 seat) with its seat taken: the Traveler passes it, but it
	## is full, not restocking.
	var hotpot := _place("hotpot", 0)
	var diner := create_guest("playful_child")
	diner.current_needs = {"food": 3}
	diner.initial_needs = {"food": 3}
	hotpot.add_occupant(diner)
	diner.is_in_stall = true
	diner.current_stall = hotpot
	var guest := _traveler()
	await _stall_entry()
	assert_eq(passes, [[guest, hotpot]])
	_assert_not_hangry(guest, 3, "full Service stall")


func test_no_trigger_for_an_unaffordable_stall():
	## Roasted Chestnuts (Stocked Food, Fee 1) with Stock, for a Traveler with 0 Coins.
	_place("roasted_chestnuts", 2)
	var guest := _traveler()
	guest.current_money = 0
	await _stall_entry()
	assert_eq(passes.size(), 1, "it passes the stall it can't afford")
	_assert_not_hangry(guest, 3, "unaffordable")


func test_no_trigger_for_a_stall_with_stock():
	## Served by a stocked Tea; and a stocked Tea it is refused by another rule (Wet).
	_place("barley_tea", 2)
	var served_guest := _traveler()
	await _stall_entry()
	assert_true(served_guest.is_in_stall, "served")
	assert_false(served_guest.has_status("hangry"))
	passes.clear()
	var wet := _traveler()
	BoardSystem.inflict_status(wet, "wet")
	await _stall_entry()
	assert_eq(passes.size(), 1, "Wet made it pass the stocked Tea")
	_assert_not_hangry(wet, 3, "stall with Stock")


func test_no_trigger_for_a_sold_out_stall_that_never_restocks():
	## Paper Offerings (Stocked, any need, no auto Restock): 0 Stock and no countdown.
	var offerings := _place("paper_offerings", 0)
	var guest := _traveler()
	await _stall_entry()
	assert_false(offerings.is_restocking())
	assert_eq(passes.size(), 1)
	_assert_not_hangry(guest, 3, "sold out, not restocking")


func test_no_trigger_for_a_restocking_stall_that_no_longer_serves_food():
	var tea := _place("barley_tea", 0, 2)
	tea.need_type_override = "joy"
	var guest := _traveler()
	await _stall_entry()
	assert_eq(passes.size(), 1)
	_assert_not_hangry(guest, 3, "not a Food stall")


func test_a_guest_that_cannot_act_makes_no_entry_try_and_passes_nothing():
	## Arrival rule: a guest that arrived this turn doesn't try stalls (STALL_ENTRY gates on
	## can_act), so it passes nothing; a summon placed in front of a restocking Tea
	## mid-turn is not Hangry from it.
	_place("barley_tea", 0, 2)
	var guest := _traveler()
	guest.arrived_this_turn = true
	await _stall_entry()
	assert_true(passes.is_empty())
	_assert_not_hangry(guest, 3, "arrived this turn")


func test_a_fast_guest_does_not_pass_the_tiles_it_walks_over():
	## Speed 2 from (1, 0): it walks over (2, 0) to (3, 0). The restocking Tea behind (2, 0)
	## is never in front of it in STALL_ENTRY, so it isn't passed.
	_place("barley_tea", 0, 2, Vector2i(2, 1))
	var guest := _traveler()
	guest.modifier_stack.add_modifier(StatModifier.new("movement_speed", StatModifier.Operation.ADD, 1, self))
	assert_eq(guest.get_movement_speed(), 2)
	await TurnSystem._execute_guest_movement()
	assert_eq(guest.current_tile.position, Vector2i(3, 0))
	await _stall_entry()
	assert_true(passes.is_empty())
	_assert_not_hangry(guest, 3, "walked over")


# =============================================================================
# Level 1, hungry crowd
# =============================================================================

var _hangry_applied: Array = []


func _on_status_applied(target, instance) -> void:
	if instance.definition.id == "hangry":
		_hangry_applied.append(target)


func _one_small_tea(turn: int) -> void:
	# One T1 Barley Tea (Serving 1, Stock 2, Restock 3) behind route tile 1, built on turn 1:
	# the Travelers drain it and the ones behind them find it restocking.
	if turn == 1:
		await place_stall("barley_tea", slot_behind_path(1))


func test_level_1_hungry_crowd_travelers_get_hangry_once_each():
	_hangry_applied.clear()
	EventBus.status_applied.connect(_on_status_applied)
	setup_level("level_1", "hungry_crowd")
	await run_level(_one_small_tea)
	EventBus.status_applied.disconnect(_on_status_applied)

	assert_no_violations()
	assert_gt(_hangry_applied.size(), 0, "some Traveler passed the restocking Tea")
	var seen: Array = []
	for guest: GuestInstance in _hangry_applied:
		assert_eq(guest.definition.id, "hungry_traveler", "only Travelers get Hangry")
		assert_does_not_have(seen, guest, "%s got Hangry once" % guest.instance_id)
		seen.append(guest)
		assert_eq(guest.initial_needs["food"], 4, "%s: Food 3 + 1" % guest.instance_id)
	for guest: GuestInstance in checker.spawned:
		if guest.definition.id != "hungry_traveler":
			continue
		var grew: bool = guest.initial_needs["food"] > 3
		assert_eq(grew, guest in seen, "%s: extra Food need exactly when marked" % guest.instance_id)

# test/integration/test_stocked_entry.gd
extends "res://test/helpers/turn_test_base.gd"

## Stocked (product) stalls resolve one guest at a time in STALL_ENTRY
## (TurnSystem._resolve_stocked_entry). Stock is used by the serve, not by entry, so each
## guest's entry check, Fee step, entry refusals, entry, entry skills, serve and serve
## events (and their triggers) fully resolve before the next guest's entry check at that
## stall, in arrival order (active_guests). Each check sees the real Stock: after Oden takes
## a Coin instead, after a Depleted restock (Peddler, Gourd), after a Sushi course (1 Stock
## per visit).
##
## Backstop (Pern Jie, 2026-12-31): a Stocked serve that finds 0 Stock, for a guest not
## paying Coins instead of Stock, serves nothing and charges no Fee; the guest leaves the
## stall like a guest whose serve was blocked. A legal state: nothing is logged.
##
## Phase tests run STALL_ENTRY directly on guests placed on walkway tile (1, 0), in front of
## the slot (1, 1). register_guest puts guests on the street as settled (they can act).

const FRONT: Vector2i = Vector2i(1, 0)
const SLOT: Vector2i = Vector2i(1, 1)

var served: Array[GuestInstance] = []
var depleted: int = 0
var restocks: int = 0
var stall: StallInstance = null


func before_each():
	super.before_each()
	served.clear()
	depleted = 0
	restocks = 0
	stall = null
	EventBus.guest_served.connect(_on_served)
	EventBus.stall_depleted.connect(_on_depleted)
	EventBus.stall_restocked.connect(_on_restocked)


func after_each():
	EventBus.guest_served.disconnect(_on_served)
	EventBus.stall_depleted.disconnect(_on_depleted)
	EventBus.stall_restocked.disconnect(_on_restocked)
	await super.after_each()


func _on_served(guest, _stall) -> void:
	served.append(guest)


func _on_depleted(_stall) -> void:
	depleted += 1


func _on_restocked(_stall) -> void:
	restocks += 1


func _place(stall_id: String, stock: int) -> StallInstance:
	stall = create_stall(stall_id)
	register_stall(stall, SLOT)
	stall.current_stock = stock
	return stall


func _guest(guest_id: String, coins: int = -1, needs: Dictionary = {}) -> GuestInstance:
	var guest := create_guest(guest_id)
	if coins >= 0:
		guest.current_money = coins
	if not needs.is_empty():
		guest.current_needs = needs.duplicate()
		guest.initial_needs = needs.duplicate()
	register_guest(guest, FRONT)
	return guest


func _stall_entry() -> void:
	await TurnSystem._execute_stall_entry()
	TurnSystem.current_phase = TurnSystem.Phase.IDLE


func _seated(guests: Array) -> Array:
	return guests.filter(func(g: GuestInstance) -> bool: return g.is_in_stall and g.current_stall == stall)


# =============================================================================
# One guest at a time
# =============================================================================

func test_a_1_stock_barley_tea_serves_exactly_one_of_three():
	## Barley Tea (Free, Serving 1) with 1 Stock and 3 hungry guests in front: the first
	## (arrival order) is served and empties it; the other two see 0 Stock and walk on. The
	## Tea now waits to Restock, so each of them passes a restocking Food stall on its own
	## entry check and gets Hangry (+1 Food need, hangry_pass_restocking).
	_place("barley_tea", 1)
	var guests := [_guest("hungry_traveler"), _guest("hungry_traveler"), _guest("hungry_traveler")]
	await _stall_entry()
	assert_eq(served, [guests[0]] as Array[GuestInstance], "only the first guest is served")
	assert_eq(_seated(guests), [guests[0]], "only the first guest entered")
	assert_eq(stall.current_occupants.size(), 1)
	assert_eq(stall.current_stock, 0)
	assert_eq(depleted, 1)
	assert_eq(stall.restock_cooldown, stall.get_restock_duration(), "the Restock timer started once")
	for guest: GuestInstance in guests.slice(1):
		assert_eq(guest.get_remaining_need("food"), 4, "%s was not fed, and got Hangry" % guest.instance_id)
		assert_true(guest.has_status("hangry"), "%s is marked Hangry" % guest.instance_id)
		assert_false(guest.is_in_stall)
	assert_false(guests[0].has_status("hangry"), "the guest served never passed it")


func test_stock_left_admits_the_next_guests_in_arrival_order():
	_place("barley_tea", 2)
	var guests := [_guest("hungry_traveler"), _guest("playful_child", -1, {"food": 2}),
		_guest("hungry_traveler")]
	await _stall_entry()
	assert_eq(served, [guests[0], guests[1]] as Array[GuestInstance])
	assert_eq(stall.current_stock, 0)
	assert_false(guests[2].is_in_stall)


func test_oden_paying_a_coin_instead_of_stock_lets_the_next_guest_in():
	## Oden (Fee 1, Stock 1, "pays 1 extra Coin instead of Stock, if able"). The rich first
	## guest pays Fee + Coin and keeps the Stock, so the poor second guest still gets in and
	## spends it; the third then finds 0 Stock.
	_place("oden", 1)
	var rich := _guest("hungry_traveler", 3)
	var poor := _guest("hungry_traveler", 1)
	var late := _guest("hungry_traveler", 3)
	await _stall_entry()
	assert_eq(served, [rich, poor] as Array[GuestInstance])
	assert_eq(rich.current_money, 1, "Fee 1 + 1 extra Coin")
	assert_eq(poor.current_money, 0, "Fee 1 only: spent the Stock")
	assert_eq(stall.current_stock, 0)
	assert_false(late.is_in_stall, "no Stock left for the third guest")
	assert_eq(late.current_money, 3)


func test_a_depleted_restock_during_the_phase_lets_later_guests_in():
	## The Peddler ("Serve: Restock stall. If stock is empty.") empties the 1-Stock Barley
	## Tea and restocks it (Stock 2) inside its own serve, so both guests behind it get in.
	_place("barley_tea", 1)
	var peddler := _guest("peddler")
	var guests := [_guest("hungry_traveler"), _guest("hungry_traveler"), _guest("hungry_traveler")]
	await _stall_entry()
	assert_eq(served, [peddler, guests[0], guests[1]] as Array[GuestInstance],
		"the Peddler, then the two guests the restock's 2 Stock can serve")
	assert_eq(restocks, 1)
	assert_eq(depleted, 2, "emptied by the Peddler, then again by the second guest after it")
	assert_false(guests[2].is_in_stall, "the restocked Stock ran out again")


func test_a_gourd_double_restock_during_the_phase_lets_even_more_guests_in():
	## Gourd ("Restock: Double restock. Once per Night. Any stall."): the Peddler's restock
	## gives Barley Tea 2 + 2 Stock, so four more guests get in.
	register_relic(create_relic("gourd"), Vector2i(6, 1))
	_place("barley_tea", 1)
	var peddler := _guest("peddler")
	var guests: Array = []
	for i in 5:
		guests.append(_guest("hungry_traveler"))
	await _stall_entry()
	assert_eq(served.size(), 5, "the Peddler and four guests: %s" % [served])
	assert_eq(served[0], peddler)
	assert_eq(_seated(guests).size(), 4)
	assert_false(guests[4].is_in_stall)
	assert_eq(stall.current_stock, 0)


func test_a_sushi_course_uses_one_stock_per_visit():
	## Sushi (Fee 2, 3 pieces of Serving 1, Stock 1): the first guest eats all 3 pieces for
	## 1 Stock; the second finds 0 Stock.
	_place("sushi", 1)
	var first := _guest("playful_child", 5, {"food": 5})
	var second := _guest("playful_child", 5, {"food": 5})
	await _stall_entry()
	assert_eq(served, [first] as Array[GuestInstance])
	assert_eq(first.get_remaining_need("food"), 2, "3 pieces")
	assert_eq(first.current_money, 3, "one Fee 2 for the whole course")
	assert_eq(stall.current_stock, 0, "1 Stock for the whole course")
	assert_false(second.is_in_stall)
	assert_eq(second.get_remaining_need("food"), 5)


func test_a_2_stock_sushi_serves_two_full_courses():
	_place("sushi", 2)
	var guests := [_guest("hungry_traveler", 5, {"food": 5}), _guest("hungry_traveler", 5, {"food": 5}),
		_guest("hungry_traveler", 5, {"food": 5})]
	await _stall_entry()
	assert_eq(served, [guests[0], guests[1]] as Array[GuestInstance])
	for guest: GuestInstance in guests.slice(0, 2):
		assert_eq(guest.get_remaining_need("food"), 2, "%s ate 3 pieces" % guest.instance_id)
	assert_false(guests[2].is_in_stall)


func test_a_monkey_king_clone_spawned_by_a_serve_never_enters_that_phase():
	## Each serve's events resolve before the next entry check, so a clone appears in front
	## of the stall while guests are still waiting; it arrived this turn and can't enter.
	_place("barley_tea", 3)
	var king := _guest("monkey_king")
	var traveler := _guest("hungry_traveler")
	await _stall_entry()
	var clones := BoardSystem.active_guests.filter(func(g: GuestInstance) -> bool: return g.is_summoned())
	assert_eq(clones.size(), 1, "the King cloned on his serve")
	assert_eq(served, [king, traveler] as Array[GuestInstance], "the clone did not enter")
	assert_eq(stall.current_stock, 1)


# =============================================================================
# The 0-Stock backstop
# =============================================================================

func _take_the_last_stock_on_entry() -> Callable:
	## Something between the entry check and the serve takes the stall's last Stock (as an
	## entry skill could).
	var take := func(_guest: GuestInstance, entered: StallInstance) -> void:
		entered.current_stock = 0
	EventBus.guest_entered_stall.connect(take)
	return take


func test_a_serve_with_no_stock_left_serves_nothing_and_charges_no_fee():
	## Red Bean (Fee 1, Serving 1): its 1 Stock is gone when the serve resolves. No serve,
	## no Fee, no Depleted; the guest leaves next SERVICE_RESOLUTION like a blocked serve.
	_place("red_bean", 1)
	var guest := _guest("hungry_traveler", 3)
	var behind := _guest("hungry_traveler", 3)
	var take := _take_the_last_stock_on_entry()
	await _stall_entry()
	EventBus.guest_entered_stall.disconnect(take)
	assert_eq(served, [] as Array[GuestInstance], "no serve")
	assert_eq(guest.current_money, 3, "no Fee")
	assert_eq(guest.get_remaining_need("food"), 3, "nothing fulfilled")
	assert_eq(depleted, 0)
	assert_eq(stall.current_stock, 0)
	assert_false(behind.is_in_stall, "the next guest sees 0 Stock")
	assert_true(guest.is_in_stall, "seated until it leaves")
	await TurnSystem._execute_service_resolution()
	TurnSystem.current_phase = TurnSystem.Phase.IDLE
	assert_false(guest.is_in_stall, "left the stall as from a blocked serve")
	assert_eq(stall.current_occupants, [])
	assert_eq(guest.get_remaining_need("food"), 3)
	assert_eq(guest.current_money, 3)
	assert_push_error_count(0, "a legal state, not an error")
	assert_push_warning_count(0)


func test_the_backstop_lets_a_guest_paying_coins_instead_of_stock_through():
	## Oden with 0 Stock at serve time: a guest who can pay Fee 1 + 1 Coin is served and
	## Oden stays at 0 Stock (no Depleted: it was not this serve that emptied it).
	_place("oden", 1)
	var rich := _guest("hungry_traveler", 3)
	var take := _take_the_last_stock_on_entry()
	await _stall_entry()
	EventBus.guest_entered_stall.disconnect(take)
	assert_eq(served, [rich] as Array[GuestInstance])
	assert_eq(rich.current_money, 1, "Fee 1 + 1 extra Coin")
	assert_eq(rich.get_remaining_need("food"), 1, "Serving 2")
	assert_eq(stall.current_stock, 0)
	assert_eq(depleted, 0)


func test_the_backstop_stops_a_guest_who_cant_pay_the_extra_coin():
	_place("oden", 1)
	var poor := _guest("hungry_traveler", 1)
	var take := _take_the_last_stock_on_entry()
	await _stall_entry()
	EventBus.guest_entered_stall.disconnect(take)
	assert_eq(served, [] as Array[GuestInstance])
	assert_eq(poor.current_money, 1, "no Fee")
	assert_eq(poor.get_remaining_need("food"), 3)


# =============================================================================
# Through real turns
# =============================================================================

func test_a_group_reaching_a_1_stock_stall_together_gets_one_serve():
	## Turn 1: the queued guest arrives on the entry tile and three more arrive with it in
	## PLAYER_ACTION. All four reach Barley Tea (behind route index 1, 1 Stock) together on
	## turn 2: one serve, three walk on.
	setup_custom_queue(["hungry_traveler"])
	var tea: StallInstance = await place_stall("barley_tea", slot_behind_path(1))
	tea.current_stock = 1
	stall = tea
	await play_turns(2, func(turn: int) -> void:
		if turn == 1:
			for i in 3:
				BoardSystem.summon_guest(ContentRegistry.get_definition("guests", "hungry_traveler")))
	var group: Array = BoardSystem.active_guests.duplicate()
	assert_eq(group.size(), 4)
	assert_eq(served.size(), 1, "one of the four is served: %s" % [served])
	assert_eq(served[0] if not served.is_empty() else null, group[0], "the first to arrive")
	assert_eq(_seated(group).size(), 1)
	assert_eq(tea.current_stock, 0)
	assert_no_violations()

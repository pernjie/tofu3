# test/integration/test_on_pass_stall_skills.gd
extends "res://test/helpers/turn_test_base.gd"

## Hungry Traveler: "When this passes a Restocking Food stall, +1 Food need."
## (pass_restocking_food_need, on_pass_stall). Rulings (Pern Jie, 2027-01-01):
## - Every pass counts: no once-limit (no hidden rule). Each restocking Food stall it passes,
##   and the same one again on a later turn, adds +1 Food need.
## - Fed or not: a Traveler whose Food need is met gets +1 Food need again (simpler text).
## - "Restocking": a Stocked stall serving Food at 0 Stock, its Restock countdown running
##   (StallInstance.is_restocking). Not a full Service stall, an unaffordable stall, a
##   stall with Stock, or a sold-out stall that never Restocks on its own.
## - "Passes": in STALL_ENTRY the Traveler stands in front of the stall, could try it
##   (TurnSystem._may_enter_a_stall) and doesn't get in (EventBus.guest_passed_stall).
##   Tiles walked over without stopping (speed > 1) are not passed.
##
## Phase tests run STALL_ENTRY on guests placed on walkway tile (1, 0), in front of slot
## (1, 1); register_guest puts guests on the street settled (they can act).

const RecordingBoardView = preload("res://test/helpers/recording_board_view.gd")
const Street3DViewScene = preload("res://src/ui/street_3d_view.tscn")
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


func _assert_no_extra_need(guest: GuestInstance, food: int, why: String) -> void:
	assert_eq(guest.get_remaining_need("food"), food, "%s: Food need unchanged" % why)
	assert_eq(guest.initial_needs.get("food", 0), food, "%s: no extra Food need" % why)


# =============================================================================
# Data
# =============================================================================

func test_traveler_card_text_is_the_decided_wording():
	var def := ContentRegistry.get_definition("guests", "hungry_traveler") as GuestDefinition
	assert_eq(def.get_description(), "When this passes a Restocking Food stall, +1 Food need.")


func test_the_skill_has_no_once_limit():
	var skill := ContentRegistry.get_definition("skills", "pass_restocking_food_need") as SkillDefinition
	assert_false("once" in skill.tags, "not tagged once")
	for condition: Dictionary in skill.conditions:
		assert_ne(condition.get("type"), "has_status", "no hidden status check")
		assert_ne(condition.get("type"), "need_threshold", "fed or not, every pass counts")
	assert_eq(skill.effects.size(), 1, "just the +1 Food need")


# =============================================================================
# Triggering
# =============================================================================

func test_passing_a_restocking_food_stall_adds_one_food_need():
	var tea := _place("barley_tea", 0, 2)
	var guest := _traveler()
	await _stall_entry()
	assert_eq(passes, [[guest, tea]], "the Traveler passed the Tea")
	assert_false(guest.is_in_stall)
	assert_eq(guest.get_remaining_need("food"), 4, "+1 Food need")
	assert_eq(guest.initial_needs["food"], 4, "the need itself grew (0/4)")
	assert_true(guest.status_effects.is_empty(), "no status: the need is the only change")


func test_the_view_shows_the_extra_food_need():
	var view := RecordingBoardView.new()
	BoardSystem.set_board_view(view)
	_place("barley_tea", 0, 2)
	var guest := _traveler()
	await _stall_entry()
	BoardSystem.set_board_view(null)
	var shown: Array = view.calls_to("queue_need_changed").map(func(c): return c.args)
	assert_eq(shown, [[guest, "food", 1]], "one +1 Food need popup")
	view.free()


func test_a_stall_drained_by_the_guest_ahead_counts_on_the_same_turn():
	## Stocked entries resolve one guest at a time: the first Traveler empties the Tea and
	## starts its Restock; the second's entry check then finds it restocking.
	var tea := _place("barley_tea", 1)
	var first := _traveler()
	var second := _traveler()
	await _stall_entry()
	assert_true(first.is_in_stall and first.current_stall == tea)
	assert_eq(first.initial_needs["food"], 3, "the guest served never passed it")
	assert_eq(second.get_remaining_need("food"), 4)


func test_every_pass_counts_the_same_stall_on_later_turns_and_other_stalls():
	_place("barley_tea", 0, 3)
	var guest := _traveler()
	await _stall_entry()
	assert_eq(guest.get_remaining_need("food"), 4, "first pass: +1")
	# Same stall next turn (stayed put): it is still restocking, so it counts again
	await _stall_entry()
	assert_eq(guest.get_remaining_need("food"), 5, "same stall again: +1")
	# A second restocking Tea, then a third, further on
	_place("barley_tea", 0, 3, Vector2i(2, 1))
	guest.current_tile = BoardSystem.board.get_tile_at(Vector2i(2, 0))
	await _stall_entry()
	_place("barley_tea", 0, 3, Vector2i(3, 1))
	guest.current_tile = BoardSystem.board.get_tile_at(Vector2i(3, 0))
	await _stall_entry()
	assert_eq(passes.size(), 4, "it passed a restocking Tea four times")
	assert_eq(guest.get_remaining_need("food"), 7, "every pass added +1 Food need")
	assert_eq(guest.initial_needs["food"], 7)


func test_repeated_passes_continue_after_being_fed():
	## Fed between passes (Food need 0): the next restocking Tea adds +1 again.
	_place("barley_tea", 0, 3)
	var guest := _traveler()
	await _stall_entry()
	assert_eq(guest.get_remaining_need("food"), 4)
	guest.current_needs["food"] = 0  # fed in full (initial stays 4)
	_place("barley_tea", 0, 3, Vector2i(2, 1))
	guest.current_tile = BoardSystem.board.get_tile_at(Vector2i(2, 0))
	await _stall_entry()
	assert_eq(passes.size(), 2)
	assert_eq(guest.get_remaining_need("food"), 1, "fed: the second pass still adds +1")
	assert_eq(guest.initial_needs["food"], 5)


func test_a_fed_traveler_gets_one_food_need_again_and_stays_on_the_street():
	## Food met but still on the street (here it also needs Joy): the pass makes it hungry
	## again. The phase's sweep sees the new need, so it neither Ascends nor leaves, and the
	## view shows it: the +1 popup and Food 4/5 in the hover row.
	var view := RecordingBoardView.new()
	BoardSystem.set_board_view(view)
	_place("barley_tea", 0, 2)
	var guest := _traveler()
	guest.current_needs = {"food": 0, "joy": 1}  # fed in full
	guest.initial_needs = {"food": 4, "joy": 1}
	await _stall_entry()
	BoardSystem.set_board_view(null)
	assert_eq(passes.size(), 1, "it passes the Tea")
	assert_eq(guest.get_remaining_need("food"), 1, "+1 Food need again")
	assert_eq(guest.initial_needs["food"], 5, "the need itself grew (4/5)")
	assert_false(guest.is_exiting, "not Ascending or leaving")
	assert_has(BoardSystem.active_guests, guest, "still on the street")
	assert_eq(guest.current_tile.position, FRONT, "still in front of the Tea")
	var shown: Array = view.calls_to("queue_need_changed").map(func(c): return c.args)
	assert_eq(shown, [[guest, "food", 1]], "one +1 Food need popup")
	assert_true(view.calls_to("queue_guest_ascend").is_empty(), "no Ascend animation")
	view.free()
	var street: Street3DView = Street3DViewScene.instantiate()
	add_child_autofree(street)
	assert_string_contains(street._info_rows({"guest": guest})[0][1], "Food 4/5")


func test_a_fed_traveler_alone_on_the_street_gets_hungry_again_instead_of_ascending():
	## Fed in full with no other need: the pass comes before the phase's sweep, so the +1
	## keeps it from Ascending.
	_place("barley_tea", 0, 2)
	var guest := _traveler()
	guest.current_needs["food"] = 0  # fed (initial stays 3)
	await _stall_entry()
	assert_eq(passes.size(), 1, "it still passes the Tea")
	assert_eq(guest.get_remaining_need("food"), 1, "fed: +1 Food need again")
	assert_eq(guest.initial_needs["food"], 4, "the need grew (3/4)")
	assert_false(guest.is_exiting, "not Ascending")
	assert_has(BoardSystem.active_guests, guest)


# =============================================================================
# Not triggering
# =============================================================================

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
	_assert_no_extra_need(guest, 3, "full Service stall")


func test_no_trigger_for_an_unaffordable_stall():
	## Roasted Chestnuts (Stocked Food, Fee 1) with Stock, for a Traveler with 0 Coins.
	_place("roasted_chestnuts", 2)
	var guest := _traveler()
	guest.current_money = 0
	await _stall_entry()
	assert_eq(passes.size(), 1, "it passes the stall it can't afford")
	_assert_no_extra_need(guest, 3, "unaffordable")


func test_no_trigger_for_a_stall_with_stock():
	## Served by a stocked Tea; and a stocked Tea it is refused by another rule (Wet).
	_place("barley_tea", 2)
	var served_guest := _traveler()
	await _stall_entry()
	assert_true(served_guest.is_in_stall, "served")
	assert_eq(served_guest.initial_needs["food"], 3, "served: no extra Food need")
	passes.clear()
	var wet := _traveler()
	BoardSystem.inflict_status(wet, "wet")
	await _stall_entry()
	assert_eq(passes.size(), 1, "Wet made it pass the stocked Tea")
	_assert_no_extra_need(wet, 3, "stall with Stock")


func test_no_trigger_for_a_sold_out_stall_that_never_restocks():
	## Paper Offerings (Stocked, any need, no auto Restock): 0 Stock and no countdown.
	var offerings := _place("paper_offerings", 0)
	var guest := _traveler()
	await _stall_entry()
	assert_false(offerings.is_restocking())
	assert_eq(passes.size(), 1)
	_assert_no_extra_need(guest, 3, "sold out, not restocking")


func test_no_trigger_for_a_restocking_stall_that_no_longer_serves_food():
	var tea := _place("barley_tea", 0, 2)
	tea.need_type_override = "joy"
	var guest := _traveler()
	await _stall_entry()
	assert_eq(passes.size(), 1)
	_assert_no_extra_need(guest, 3, "not a Food stall")


func test_a_guest_that_cannot_act_makes_no_entry_try_and_passes_nothing():
	## Arrival rule: a guest that arrived this turn doesn't try stalls (STALL_ENTRY gates on
	## can_act), so it passes nothing; a summon placed in front of a restocking Tea
	## mid-turn gets no extra Food need from it.
	_place("barley_tea", 0, 2)
	var guest := _traveler()
	guest.arrived_this_turn = true
	await _stall_entry()
	assert_true(passes.is_empty())
	_assert_no_extra_need(guest, 3, "arrived this turn")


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
	_assert_no_extra_need(guest, 3, "walked over")


func test_the_ninja_does_not_pass_the_tiles_it_skips():
	## The Ninja (speed 2) from (1, 0): the restocking Tea behind (2, 0) isn't passed; the
	## one behind his landing tile (3, 0) is. Hopscotch (Playful Child) skips the same way.
	_place("barley_tea", 0, 2, Vector2i(2, 1))
	var landing := _place("barley_tea", 0, 2, Vector2i(3, 1))
	var ninja := create_guest("ninja")
	register_guest(ninja, FRONT)
	await TurnSystem._execute_guest_movement()
	assert_eq(ninja.current_tile.position, Vector2i(3, 0))
	await _stall_entry()
	assert_eq(passes, [[ninja, landing]], "only the landing tile's stall is passed")


# =============================================================================
# Level 1, hungry crowd
# =============================================================================

var _need_growth: Dictionary = {}  # GuestInstance -> passes of a restocking Food stall


func _on_passed_restocking_food(guest, stall) -> void:
	if stall.is_restocking() and stall.get_need_type() == "food":
		_need_growth[guest] = _need_growth.get(guest, 0) + 1


func _one_small_tea(turn: int) -> void:
	# One T1 Barley Tea (Fulfillment 1, Stock 2, Restock 3) behind route tile 1, built on turn 1:
	# the Travelers drain it and the ones behind them find it restocking.
	if turn == 1:
		await place_stall("barley_tea", slot_behind_path(1))


func test_level_1_hungry_crowd_travelers_gain_food_need_on_every_pass():
	_need_growth.clear()
	# Order-free: whether a pass counts doesn't read the Traveler's needs
	EventBus.guest_passed_stall.connect(_on_passed_restocking_food)
	setup_level("level_1", "hungry_crowd")
	await run_level(_one_small_tea)
	EventBus.guest_passed_stall.disconnect(_on_passed_restocking_food)

	assert_no_violations()
	assert_gt(_need_growth.size(), 0, "some Traveler passed the restocking Tea")
	for guest: GuestInstance in checker.spawned:
		if guest.definition.id != "hungry_traveler":
			continue
		assert_eq(guest.initial_needs["food"], 3 + _need_growth.get(guest, 0),
				"%s: Food 3 + 1 per restocking Food stall passed" % guest.instance_id)
	for guest: GuestInstance in _need_growth:
		assert_eq(guest.definition.id, "hungry_traveler", "only Travelers gain Food need")

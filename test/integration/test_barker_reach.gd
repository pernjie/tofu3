# test/integration/test_barker_reach.gd
extends "res://test/helpers/turn_test_base.gd"

## The Barker (Imp, Hustler starter): "Guests 1 tile away can enter its stall too."
## Rulings (Pern Jie, 2027-01-01):
## - A reach, not an area: same lane only, 1 tile along the guest path on either side of the
##   stall's entry tile. Conch does not widen it (EntryReach, EntryReachEffect).
## - Entry order: guests act in turn order; each tries the stall behind its own tile first,
##   then reaching stalls ahead before behind (the way it last walked; Lost flips it),
##   nearest first, and enters the first that lets it in: one entry per turn. Stock and
##   seats are checked live. One visit per Night still holds.
## - A reached guest walks to the stall's entry tile and leaves the stall from there; tiles
##   moved over are not passed (like the Child's skip), and it does not "move" (no Moved).
## - Only the stall behind a guest's own tile can be passed (Hungry Traveler).
##
## Phase tests run STALL_ENTRY on a 1-lane street: walkway (1..6, 0), slot (x, 1) behind
## walkway tile (x, 0); register_guest puts guests on the street settled (they can act).

const PlainGuest = preload("res://test/helpers/test_plain_guest.gd")
const LaneBoards = preload("res://test/helpers/lane_boards.gd")
const RecordingBoardView = preload("res://test/helpers/recording_board_view.gd")

var imps: ImpSystem
var passes: Array = []  # [[guest, stall]] from EventBus.guest_passed_stall
var entries: Array = []  # [[guest, stall]] from EventBus.guest_entered_stall
var moves: Array = []  # [guest] from EventBus.guest_moved


func before_each():
	super.before_each()
	PlainGuest.register()
	imps = ImpSystem.new()
	add_child(imps)
	passes.clear()
	entries.clear()
	moves.clear()
	EventBus.guest_passed_stall.connect(_on_passed)
	EventBus.guest_entered_stall.connect(_on_entered)
	EventBus.guest_moved.connect(_on_moved)


func after_each():
	EventBus.guest_passed_stall.disconnect(_on_passed)
	EventBus.guest_entered_stall.disconnect(_on_entered)
	EventBus.guest_moved.disconnect(_on_moved)
	remove_child(imps)
	imps.free()
	PlainGuest.unregister()
	await super.after_each()


func _on_passed(guest, stall) -> void:
	passes.append([guest, stall])


func _on_entered(guest, stall) -> void:
	entries.append([guest, stall])


func _on_moved(guest, _from, _to) -> void:
	moves.append(guest)


func _place(stall_id: String, x: int, y: int = 1) -> StallInstance:
	var stall := create_stall(stall_id)
	register_stall(stall, Vector2i(x, y))
	return stall


func _barker(stall: StallInstance) -> StallInstance:
	var card := CardInstance.new(ContentRegistry.get_card_definition("barker"))
	assert_true(imps.attach(card, stall), "the Barker goes on the stall")
	return stall


func _guest(x: int, y: int = 0, guest_id: String = PlainGuest.ID) -> GuestInstance:
	var guest := create_guest(guest_id)
	register_guest(guest, Vector2i(x, y))
	return guest


func _stall_entry() -> void:
	await TurnSystem._execute_stall_entry()
	TurnSystem.current_phase = TurnSystem.Phase.IDLE


func _leave_stall(guest: GuestInstance) -> void:
	## Finish the guest's stay the usual way: its timer runs out in SERVICE_RESOLUTION.
	guest.service_turns_remaining = 1
	guest.wait_turns_remaining = 1
	await TurnSystem._execute_service_resolution()
	TurnSystem.current_phase = TurnSystem.Phase.IDLE
	assert_false(guest.is_in_stall, "left the stall")


func _tile(guest: GuestInstance) -> Vector2i:
	return guest.current_tile.position


# =============================================================================
# Card and data
# =============================================================================

func test_card_text_is_the_decided_wording():
	var def := ContentRegistry.get_card_definition("barker")
	assert_true(def is ImpDefinition, "the Barker is an Imp")
	assert_eq(def.get_description(), "Guests 1 tile away can enter its stall too.")
	assert_eq(def.get_display_name(), "Barker")


func test_the_stall_hover_shows_the_barker_as_a_row():
	var tea := _barker(_place("barley_tea", 3))
	var rows := HanafudaCardAdapter.active_status_rows(tea)
	assert_true(rows.has(["Barker", "Guests 1 tile away can enter its stall too."]), "hover row: %s" % [rows])


func test_reach_is_read_from_the_stall_own_skill():
	var tea := _place("barley_tea", 3)
	var other := _place("barley_tea", 4)
	assert_eq(EntryReach.get_reach(tea), 0, "no Imp: no reach")
	_barker(tea)
	assert_eq(EntryReach.get_reach(tea), 1, "Barker: 1 tile")
	assert_eq(EntryReach.get_reach(other), 0, "only its own stall")


func test_conch_does_not_widen_the_reach_or_its_text():
	var tea := _barker(_place("barley_tea", 3))
	register_relic(create_relic("conch"), Vector2i(6, 1))
	assert_eq(AreaOfEffect.get_range_bonus(), 1, "Conch is on")
	assert_eq(EntryReach.get_reach(tea), 1, "the reach is not an area")
	assert_eq(ContentRegistry.get_card_definition("barker").get_description(),
			"Guests 1 tile away can enter its stall too.", "card text unchanged")
	var far := _guest(5)
	await _stall_entry()
	assert_false(far.is_in_stall, "2 tiles away: not reached, even with Conch")


# =============================================================================
# Shape: 1 tile along the path, same lane
# =============================================================================

func test_a_guest_one_tile_ahead_is_called_back():
	var tea := _barker(_place("barley_tea", 3))
	var guest := _guest(4)
	await _stall_entry()
	assert_eq(entries, [[guest, tea]], "entered from 1 tile ahead")
	assert_eq(_tile(guest), Vector2i(3, 0), "it stands at the stall's entry tile")
	assert_eq(guest.get_remaining_need("food"), 2, "served")
	await _leave_stall(guest)
	assert_eq(_tile(guest), Vector2i(3, 0), "it leaves from the stall's tile: a tile back")
	assert_eq(guest.path_index, 3)
	assert_eq(guest.facing, 1, "still walking forward")


func test_a_guest_one_tile_behind_is_called_forward():
	var tea := _barker(_place("barley_tea", 3))
	var guest := _guest(2)
	await _stall_entry()
	assert_eq(entries, [[guest, tea]], "entered from 1 tile behind")
	await _leave_stall(guest)
	assert_eq(_tile(guest), Vector2i(3, 0), "it gained a tile")


func test_two_tiles_away_is_out_of_reach():
	_barker(_place("barley_tea", 3))
	var ahead := _guest(5)
	var behind := _guest(1)
	await _stall_entry()
	assert_true(entries.is_empty(), "2 tiles away: no entry")
	assert_eq([_tile(ahead), _tile(behind)], [Vector2i(5, 0), Vector2i(1, 0)], "nobody moved")


func test_without_an_imp_nothing_changes():
	_place("barley_tea", 3)
	_guest(4)
	await _stall_entry()
	assert_true(entries.is_empty())


func test_the_entry_tile_is_in_reach_of_the_first_slot():
	## The entry (0, 0) opens onto Lane 1: a guest standing there (stepped back while Lost)
	## is 1 tile from slot 1's entry tile.
	var tea := _barker(_place("barley_tea", 1))
	var guest := _guest(0)
	await _stall_entry()
	assert_eq(entries, [[guest, tea]])
	assert_eq(_tile(guest), Vector2i(1, 0))


func test_the_reach_never_crosses_lanes():
	## Lane 1 ends at (6, 0), Lane 2's walkway (row 2) runs back right to left: (6, 2) is the
	## next route tile after (6, 0) but in another lane, and (5, 2) is a grid neighbour of
	## slot (5, 1) (an area would reach it; the reach doesn't).
	BoardSystem.board = LaneBoards.lane_board(2)
	var end_tea := _barker(_place("barley_tea", 6))
	var mid_tea := _barker(_place("barley_tea", 5))
	var next_lane := _guest(6, 2)
	var behind_terrace := _guest(4, 2)
	await _stall_entry()
	assert_true(entries.is_empty(), "no entry across lanes")
	assert_eq(EntryReach.get_reaching_stalls(next_lane, BoardSystem), [] as Array[StallInstance])
	assert_eq(EntryReach.get_reaching_stalls(behind_terrace, BoardSystem), [] as Array[StallInstance])
	assert_eq(end_tea.current_stock, 2)
	assert_eq(mid_tea.current_stock, 2)


func test_a_second_lane_barker_reaches_along_its_own_lane():
	## Lane 2 walks right to left: from (4, 2) the stall at (5, 3) is behind and (3, 3) ahead.
	BoardSystem.board = LaneBoards.lane_board(2)
	var behind := _barker(_place("barley_tea", 5, 3))
	var ahead := _barker(_place("barley_tea", 3, 3))
	var guest := _guest(4, 2)
	assert_eq(EntryReach.get_reaching_stalls(guest, BoardSystem), [ahead, behind] as Array[StallInstance],
			"ahead (its walking direction) first")


# =============================================================================
# Order: own stall first, then ahead before behind; one entry
# =============================================================================

func test_the_own_stall_comes_first():
	var own := _place("barley_tea", 3)
	_barker(_place("barley_tea", 4))
	var guest := _guest(3)
	await _stall_entry()
	assert_eq(entries, [[guest, own]], "the stall behind its tile first")
	assert_eq(_tile(guest), Vector2i(3, 0), "it didn't move")


func test_ahead_before_behind():
	var behind := _barker(_place("barley_tea", 2))
	var ahead := _barker(_place("barley_tea", 4))
	var guest := _guest(3)
	assert_eq(EntryReach.get_enterable_stalls(guest, BoardSystem), [ahead, behind] as Array[StallInstance],
			"no own stall: ahead, then behind")
	await _stall_entry()
	assert_eq(entries, [[guest, ahead]], "enters the stall ahead")
	assert_eq(behind.current_stock, 2, "one entry per turn")


func test_lost_flips_ahead_and_behind():
	## A guest that last stepped back (a Lost walk) faces the entry: the stall behind it in
	## route order is now ahead of it.
	var behind := _barker(_place("barley_tea", 2))
	var ahead := _barker(_place("barley_tea", 4))
	var guest := _guest(3)
	guest.facing = -1
	assert_eq(EntryReach.get_reaching_stalls(guest, BoardSystem), [behind, ahead] as Array[StallInstance])
	await _stall_entry()
	assert_eq(entries, [[guest, behind]])


func test_a_lost_step_back_turns_the_guest():
	var guest := _guest(3)
	BoardSystem.advance_guest_on_path(guest, BoardSystem.board.paths[0], 1, -1)
	assert_eq(guest.facing, -1, "walked back")
	BoardSystem.advance_guest_on_path(guest, BoardSystem.board.paths[0], 1, 1)
	assert_eq(guest.facing, 1, "walked forward again")


func test_a_refusal_moves_on_to_the_next_stall():
	var ahead := _barker(_place("barley_tea", 4))
	ahead.current_stock = 0
	ahead.restock_cooldown = 2
	var behind := _barker(_place("barley_tea", 2))
	var guest := _guest(3)
	await _stall_entry()
	assert_eq(entries, [[guest, behind]], "the empty stall ahead refused: the one behind let it in")
	assert_true(passes.is_empty(), "a reaching stall that refuses is not passed")


func test_one_entry_per_turn_even_when_the_own_stall_serves_quickly():
	var own := _place("barley_tea", 3)
	var reach := _barker(_place("barley_tea", 4))
	var guest := _guest(3)
	await _stall_entry()
	assert_eq(entries, [[guest, own]])
	assert_eq(reach.current_stock, 2, "the reaching stall was not tried too")


# =============================================================================
# Passing (Hungry Traveler): only the stall behind its own tile
# =============================================================================

func test_a_refusing_own_stall_is_passed_before_the_reach_is_tried():
	var own := _place("barley_tea", 3)
	own.current_stock = 0
	own.restock_cooldown = 2
	var reach := _barker(_place("barley_tea", 4))
	var traveler := _guest(3, 0, "hungry_traveler")
	var food_before := traveler.get_remaining_need("food")
	await _stall_entry()
	assert_eq(passes, [[traveler, own]], "its own restocking Tea is passed")
	assert_eq(entries, [[traveler, reach]], "then the Barker Tea calls it in")
	var fed := reach.get_fulfillment()
	assert_eq(traveler.get_remaining_need("food"), food_before + 1 - fed, "+1 Food from the pass, then served")


func test_a_refusing_reaching_stall_is_not_passed():
	var reach := _barker(_place("barley_tea", 4))
	reach.current_stock = 0
	reach.restock_cooldown = 2
	var traveler := _guest(3, 0, "hungry_traveler")
	var food_before := traveler.get_remaining_need("food")
	await _stall_entry()
	assert_true(passes.is_empty(), "not passed")
	assert_eq(traveler.get_remaining_need("food"), food_before, "no +1 Food")


func test_a_reach_entry_is_not_a_move():
	## Its own Stone has nothing for it (no Joy need): passed. The Barker Tea ahead calls it
	## in: it steps to (3, 0) without walking (no Moved).
	var own := _place("stone_stacking", 2)
	var tea := _barker(_place("barley_tea", 3))
	var guest := _guest(2)
	guest.current_needs["joy"] = 0
	await _stall_entry()
	assert_eq(passes, [[guest, own]], "only its own stall is passed")
	assert_eq(entries, [[guest, tea]])
	assert_true(moves.is_empty(), "no Moved")


# =============================================================================
# Live Stock and seats, turn order, one visit
# =============================================================================

func test_stock_is_live_and_turn_order_decides():
	## The guest who arrived first (ahead, reached) drains a 1-Stock Tea before the guest
	## standing in front of it gets its check.
	var tea := _barker(_place("barley_tea", 3))
	tea.current_stock = 1
	var first := _guest(4)
	var second := _guest(3)
	await _stall_entry()
	assert_eq(entries, [[first, tea]], "the earlier guest got in")
	assert_false(second.is_in_stall, "no Stock left")
	assert_eq(passes, [[second, tea]], "the guest in front passes its empty stall")


func test_seats_are_live_and_turn_order_decides():
	## A 1-seat Stone: the earlier guest (reached) takes the seat; the later one in front of
	## the Stone finds it full. Without the Barker, the same later guest would get in.
	var stone := _barker(_place("stone_stacking", 3))
	var first := _guest(4)
	var second := _guest(3)
	await _stall_entry()
	assert_eq(entries, [[first, stone]])
	assert_false(second.is_in_stall)
	assert_eq(passes, [[second, stone]], "passed: full")


func test_a_later_reached_guest_comes_after_the_guest_in_front():
	var stone := _barker(_place("stone_stacking", 3))
	var first := _guest(3)
	var second := _guest(4)
	await _stall_entry()
	assert_eq(entries, [[first, stone]])
	assert_false(second.is_in_stall, "the seat was taken")
	assert_true(passes.is_empty(), "a reaching stall that is full is not passed")


func test_one_visit_per_night_holds_for_a_reach():
	var tea := _barker(_place("barley_tea", 3))
	var guest := _guest(4)
	await _stall_entry()
	await _leave_stall(guest)
	guest.step_to(BoardSystem.board.paths[0], 4)
	await _stall_entry()
	assert_eq(entries, [[guest, tea]], "no second visit")
	assert_true(passes.is_empty(), "nor a pass: it is not its own stall")


func test_several_guests_on_one_tile_all_get_a_chance():
	var stone := _barker(_place("sumo_ring", 3))
	var a := _guest(4)
	var b := _guest(4)
	await _stall_entry()
	assert_eq(entries, [[a, stone], [b, stone]], "both called in from the same tile")
	assert_eq([_tile(a), _tile(b)], [Vector2i(3, 0), Vector2i(3, 0)])


# =============================================================================
# Who can be reached
# =============================================================================

func test_an_arrival_is_not_reached():
	var tea := _barker(_place("barley_tea", 3))
	var guest := _guest(4)
	guest.arrived_this_turn = true
	await _stall_entry()
	assert_true(entries.is_empty(), "it can't act on its arrival turn")
	assert_eq(tea.current_stock, 2)


func test_a_guest_stopped_by_an_encounter_is_not_reached():
	_barker(_place("barley_tea", 3))
	var guest := _guest(4)
	guest.interacted_this_turn = true
	await _stall_entry()
	assert_true(entries.is_empty())


func test_the_child_jumping_over_a_barker_stall_is_caught_from_the_landing_tile():
	## A served Child skips the next tile (Hopscotch: +1 speed for one move). From (2, 0) it
	## lands on (4, 0), over the Barker Stone at (3, 1), which calls it back.
	var stone := _barker(_place("stone_stacking", 3))
	var child := _guest(2, 0, "playful_child")
	BoardSystem.inflict_status(child, "hopscotch", 1)
	await TurnSystem._execute_guest_movement()
	assert_eq(_tile(child), Vector2i(4, 0), "it jumped over the Stone")
	passes.clear()
	await _stall_entry()
	assert_eq(entries, [[child, stone]], "caught from the landing tile")
	assert_eq(_tile(child), Vector2i(3, 0))
	assert_true(passes.is_empty(), "the jumped-over tile was not passed")


# =============================================================================
# Serves through a reach are ordinary serves
# =============================================================================

func test_a_reached_pilgrim_gets_the_new_stall_bonus():
	var tea := _barker(_place("barley_tea", 3))
	var pilgrim := _guest(4, 0, "pilgrim")
	var food_before := pilgrim.get_remaining_need("food")
	await _stall_entry()
	assert_eq(food_before - pilgrim.get_remaining_need("food"), tea.get_fulfillment() + 1, "new stall: +1")


func test_bright_star_counts_for_a_reached_serve():
	var tea := _barker(_place("barley_tea", 3))
	BoardSystem.apply_status_effect(tea, "bright_star", 1)
	var guest := _guest(4)
	await _stall_entry()
	assert_eq(guest.get_remaining_need("food"), 3 - 2, "Fulfillment 1 + 1")


func test_dark_star_reached_serve_of_zero_still_uses_stock_and_the_visit():
	var tea := _barker(_place("barley_tea", 3))
	BoardSystem.apply_status_effect(tea, "dark_star", 1)
	var guest := _guest(4)
	await _stall_entry()
	assert_eq(guest.get_remaining_need("food"), 3, "served 0")
	assert_eq(tea.current_stock, 1, "the Stock was spent")
	assert_eq(guest.entered_stalls, [tea])


func test_a_reached_sushi_visit_is_one_course_for_one_stock():
	var sushi := _barker(_place("sushi", 3))
	var guest := _guest(4)
	await _stall_entry()
	assert_eq(entries, [[guest, sushi]])
	assert_eq(sushi.current_stock, 1, "1 Stock for the whole course")
	assert_eq(guest.get_remaining_need("food"), 0, "3 pieces of 1")


func test_a_reached_guest_joins_a_crowd():
	var ring := _barker(_place("sumo_ring", 3))
	var in_front := _guest(3)
	var called := _guest(2)
	await _stall_entry()
	assert_eq(entries, [[in_front, ring], [called, ring]], "both in the Crowd")
	assert_eq(ring.current_occupants.size(), 2)


func test_a_merge_keeps_the_reach():
	var tea := BoardSystem.deploy_stall(ContentRegistry.get_definition("stalls", "barley_tea"), Vector2i(3, 1))
	_barker(tea)
	BoardSystem.deploy_stall(ContentRegistry.get_definition("stalls", "barley_tea"), Vector2i(3, 1))
	assert_eq(tea.current_tier, 2)
	assert_eq(EntryReach.get_reach(tea), 1, "the granted skill survived the Merge")
	var guest := _guest(4)
	await _stall_entry()
	assert_eq(entries, [[guest, tea]])


# =============================================================================
# Visuals: the walk along the walkway, then into the stall
# =============================================================================

func test_the_view_walks_the_guest_to_the_entry_tile_then_in():
	var view := RecordingBoardView.new()
	add_child(view)
	TurnSystem.set_board_view(view)
	TileOccupancyManager.set_board_view(view)
	var tea := _barker(_place("barley_tea", 3))
	var waiting := _guest(3)
	waiting.current_needs["food"] = 0  # stays on the entry tile
	var guest := _guest(4)
	view.calls.clear()
	await _stall_entry()
	var moved: Array = []
	var entered: Array = []
	for i in view.calls.size():
		var call: Dictionary = view.calls[i]
		if call.args.size() > 0 and call.args[0] == guest:
			if call.method == "queue_guest_move":
				moved.append(i)
			elif call.method == "queue_guest_enter_stall":
				entered.append(i)
	assert_eq(moved.size(), 1, "one walk")
	assert_eq(entered.size(), 1, "then in")
	var slot: GuestSlot = view.calls[moved[0]].args[1]
	assert_eq(slot.tile, Vector2i(3, 0), "to the stall's entry tile")
	assert_eq([slot.index, slot.count], [1, 2], "beside the guest already there")
	assert_lt(moved[0], entered[0], "walk first")
	assert_eq(tea.current_occupants, [guest])
	TurnSystem.set_board_view(null)
	TileOccupancyManager.set_board_view(null)
	remove_child(view)
	view.free()

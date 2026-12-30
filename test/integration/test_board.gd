# test/integration/test_board.gd
extends "res://test/helpers/test_base.gd"

## Terraced lane board model (src/board/board.gd, lane.gd,
## src/definitions/board_definition.gd): the Act 1 one-lane, six-slot street,
## same-lane left/right adjacency, and the 2- and 3-lane snake routes the
## board is ready to open in later acts. The area-of-effect shape (grid radius,
## across lanes) is covered in test_area_of_effect.gd.


const LaneBoards = preload("res://test/helpers/lane_boards.gd")


class TestActOneLayout:
	extends "res://test/helpers/test_base.gd"

	func test_standard_run_opens_one_six_slot_lane_in_act_one():
		var run_def: RunDefinition = ContentRegistry.get_definition("runs", "standard_run")
		assert_eq(run_def.board.slots_per_lane, 6, "6 placement slots per lane")
		assert_eq(run_def.board.get_max_lanes(), BoardDefinition.MAX_LANES, "street can grow to 3 lanes")
		assert_eq(run_def.get_total_acts(), 1)
		assert_eq(run_def.get_active_lanes(1), 1, "Act 1 opens Lane 1 only")

	func test_run_progression_builds_the_act_one_board():
		RunProgression.start_run("tamer", "standard_run", 1234)
		var board := RunProgression.build_board(GameManager.current_run)
		assert_eq(board.get_lane_count(), 1)
		assert_eq(board.get_valid_stall_positions().size(), 6)
		assert_eq(board.paths.size(), 1, "one route")

	func test_route_is_entry_six_walkway_tiles_exit():
		var board := LaneBoards.lane_board(1)
		var expected: Array[Vector2i] = [Vector2i(0, 0)]
		expected.append_array(LaneBoards.row([1, 2, 3, 4, 5, 6], 0))
		expected.append(Vector2i(7, 0))
		assert_eq(LaneBoards.route(board), expected, "entry (0,0) -> walkway (1..6,0) -> exit (7,0)")
		assert_eq(board.paths[0].get_spawn_tile().position, Vector2i(0, 0))
		assert_eq(board.paths[0].get_exit_tile().position, Vector2i(7, 0))
		assert_eq(board.tiles.size(), 8, "path tiles only: entry + 6 walkway + exit")
		assert_eq(board.get_all_path_positions(), expected, "path positions in route order")

	func test_six_placement_slots_behind_the_walkway():
		var board := LaneBoards.lane_board(1)
		var lane := board.get_lane(0)
		assert_eq(lane.get_slot_count(), 6)
		assert_eq(lane.slot_positions, LaneBoards.row([1, 2, 3, 4, 5, 6], 1))
		assert_eq(lane.walkway_positions, LaneBoards.row([1, 2, 3, 4, 5, 6], 0))
		assert_eq(board.get_valid_stall_positions(), lane.slot_positions)
		for i in 6:
			var slot := board.get_slot_position(0, i)
			assert_eq(board.get_slot_index(slot), i)
			assert_true(board.can_place_at(slot), "slot %d is placeable" % i)
			assert_null(board.get_tile_at(slot), "slots are not path tiles")
			assert_eq(board.get_tile_in_front_of(slot).position, lane.walkway_positions[i], "walkway in front")
			assert_eq(board.get_slots_behind(lane.walkway_positions[i]), [slot] as Array[Vector2i], "slot behind")

	func test_entry_exit_and_walkway_are_not_placeable():
		var board := LaneBoards.lane_board(1)
		for pos in board.get_all_path_positions():
			assert_false(board.can_place_at(pos), "%s is a path tile" % pos)
		assert_true(board.get_slots_behind(Vector2i(0, 0)).is_empty(), "no slot behind the entry")
		assert_true(board.get_slots_behind(Vector2i(7, 0)).is_empty(), "no slot behind the exit")
		assert_false(board.can_place_at(Vector2i(0, 1)), "nothing beside the entry")
		assert_false(board.can_place_at(Vector2i(7, 1)), "nothing beside the exit")
		assert_false(board.can_place_at(Vector2i(1, -1)), "nothing in front of the walkway")

	func test_default_test_board_is_the_act_one_layout():
		assert_eq(BoardSystem.board.get_lane_count(), 1)
		assert_eq(LaneBoards.route(BoardSystem.board), LaneBoards.route(LaneBoards.lane_board(1)))


class TestSameLaneAdjacency:
	extends "res://test/helpers/test_base.gd"

	var board: Board

	func before_each():
		super.before_each()
		board = LaneBoards.lane_board(1)

	func test_edge_slots_have_one_neighbour():
		var first := board.get_slot_position(0, 0)
		var last := board.get_slot_position(0, 5)
		assert_eq(board.get_adjacent_positions(first), [board.get_slot_position(0, 1)] as Array[Vector2i],
			"slot 0 only neighbours slot 1")
		assert_eq(board.get_adjacent_positions(last), [board.get_slot_position(0, 4)] as Array[Vector2i],
			"slot 5 only neighbours slot 4")

	func test_inner_slots_have_left_and_right_neighbours():
		for i in range(1, 5):
			var expected: Array[Vector2i] = [board.get_slot_position(0, i - 1), board.get_slot_position(0, i + 1)]
			assert_eq(board.get_adjacent_positions(board.get_slot_position(0, i)), expected, "slot %d" % i)

	func test_no_vertical_or_diagonal_adjacency():
		var slot := board.get_slot_position(0, 2)  # (3, 1)
		assert_false(board.are_adjacent(slot, Vector2i(3, 0)), "not the walkway tile in front")
		assert_false(board.are_adjacent(slot, Vector2i(2, 0)), "not diagonal")
		assert_false(board.are_adjacent(slot, Vector2i(4, 0)), "not diagonal")
		assert_false(board.are_adjacent(slot, Vector2i(3, 2)), "nothing behind the back row")
		assert_true(board.are_adjacent(slot, Vector2i(2, 1)))
		assert_true(board.are_adjacent(slot, Vector2i(4, 1)))

	func test_walkway_tiles_neighbour_along_the_walkway():
		var expected: Array[Vector2i] = [Vector2i(0, 0), Vector2i(2, 0)]
		assert_eq(board.get_adjacent_positions(Vector2i(1, 0)), expected, "entry and next walkway tile")
		assert_eq(board.get_adjacent_tiles(Vector2i(1, 0)).size(), 2)

	func test_off_board_positions_have_no_neighbours():
		assert_true(board.get_adjacent_positions(Vector2i(3, 5)).is_empty())
		assert_eq(board.get_distance(Vector2i(3, 5), Vector2i(3, 1)), -1)

	func test_range_is_the_grid_radius_around_the_cell():
		var slot := board.get_slot_position(0, 2)  # (3, 1)
		assert_eq(board.get_distance(slot, Vector2i(3, 0)), 1, "slot to its walkway tile")
		assert_eq(board.get_distance(slot, Vector2i(2, 0)), 1, "diagonals count 1")
		assert_eq(board.get_distance(slot, Vector2i(5, 1)), 2)
		var in_range := board.get_positions_in_range(slot, 1)
		in_range.sort()
		var expected: Array[Vector2i] = [Vector2i(2, 0), Vector2i(2, 1), Vector2i(3, 0), Vector2i(3, 1),
			Vector2i(4, 0), Vector2i(4, 1)]
		assert_eq(in_range, expected, "self, left/right slots and the 3 walkway tiles in front")

	func test_board_system_adjacent_stalls_are_left_and_right_only():
		var left := create_stall("barley_tea")
		var centre := create_stall("barley_tea")
		var right := create_stall("barley_tea")
		var far := create_stall("barley_tea")
		register_stall(left, Vector2i(2, 1))
		register_stall(centre, Vector2i(3, 1))
		register_stall(right, Vector2i(4, 1))
		register_stall(far, Vector2i(5, 1))
		var adjacent := BoardSystem.get_stalls_adjacent_to(Vector2i(3, 1))
		assert_eq(adjacent.size(), 2)
		assert_has(adjacent, left)
		assert_has(adjacent, right)
		assert_eq(BoardSystem.get_stalls_adjacent_to(Vector2i(5, 1)), [right] as Array[StallInstance],
			"slot 4 neighbours slot 3 (and the empty slot 5)")

	func test_guests_enter_only_the_stall_behind_their_tile():
		var behind := create_stall("barley_tea")
		var beside := create_stall("barley_tea")
		register_stall(behind, Vector2i(3, 1))
		register_stall(beside, Vector2i(4, 1))
		assert_eq(BoardSystem.get_stalls_behind(Vector2i(3, 0)), [behind] as Array[StallInstance])
		assert_true(BoardSystem.get_stalls_behind(Vector2i(0, 0)).is_empty(), "entry has no stall")


class TestMultiLaneLayout:
	extends "res://test/helpers/test_base.gd"

	func test_two_lanes_snake_back_right_to_left():
		var board := LaneBoards.lane_board(2)
		var expected: Array[Vector2i] = [Vector2i(0, 0)]
		expected.append_array(LaneBoards.row([1, 2, 3, 4, 5, 6], 0))
		expected.append_array(LaneBoards.row([6, 5, 4, 3, 2, 1], 2))
		expected.append(Vector2i(0, 2))
		assert_eq(LaneBoards.route(board), expected, "Lane 1 left->right, stairs, Lane 2 right->left, exit left")
		assert_eq(board.get_lane_count(), 2)
		assert_eq(board.get_lane(0).direction, 1)
		assert_eq(board.get_lane(1).direction, -1)
		assert_eq(board.get_valid_stall_positions().size(), 12)
		assert_eq(board.get_lane(1).slot_positions, LaneBoards.row([1, 2, 3, 4, 5, 6], 3),
			"Lane 2 slots indexed left to right")

	func test_three_lanes_snake_and_exit_right():
		var board := LaneBoards.lane_board(3)
		var expected: Array[Vector2i] = [Vector2i(0, 0)]
		expected.append_array(LaneBoards.row([1, 2, 3, 4, 5, 6], 0))
		expected.append_array(LaneBoards.row([6, 5, 4, 3, 2, 1], 2))
		expected.append_array(LaneBoards.row([1, 2, 3, 4, 5, 6], 4))
		expected.append(Vector2i(7, 4))
		assert_eq(LaneBoards.route(board), expected)
		assert_eq(board.get_lane_count(), 3)
		assert_eq(board.get_valid_stall_positions().size(), 18)
		assert_eq(board.get_lane(2).id, "lane_3")

	func test_route_steps_are_one_tile_or_one_stair():
		for lanes in [1, 2, 3]:
			var tiles := LaneBoards.route(LaneBoards.lane_board(lanes))
			for i in range(1, tiles.size()):
				var step: Vector2i = tiles[i] - tiles[i - 1]
				var ok := absi(step.x) + absi(step.y) == 1 or step == Vector2i(0, 2)
				assert_true(ok, "%d lanes: step %s -> %s" % [lanes, tiles[i - 1], tiles[i]])

	func test_opening_lanes_keeps_existing_slot_positions():
		var one := LaneBoards.lane_board(3, 1)
		var three := LaneBoards.lane_board(3)
		assert_eq(one.get_lane_count(), 1, "only the first lane of a 3-lane street is open")
		assert_eq(three.get_lane(0).slot_positions, one.get_lane(0).slot_positions)
		assert_false(one.can_place_at(three.get_slot_position(1, 0)), "closed lanes have no slots")

	func test_board_from_run_json_dictionary():
		var board := Board.from_dict({"slots_per_lane": 6, "lanes": [{"id": "a"}, {"id": "b"}]}, 2)
		assert_eq(board.get_lane_count(), 2)
		assert_eq(board.get_lane(1).id, "b")
		assert_eq(board.get_valid_stall_positions().size(), 12)


class TestCrossLaneAdjacency:
	## Adjacency never crosses lanes; areas and auras do (grid radius), but stall rows
	## are 2 apart, so radius 1 never reaches another lane's stalls.
	extends "res://test/helpers/test_base.gd"

	var aura_system: AuraSystem

	func before_each():
		super.before_each()
		BoardSystem.board = LaneBoards.lane_board(2)
		aura_system = AuraSystem.new()
		add_child(aura_system)
		aura_system.set_board_system(BoardSystem)
		aura_system.set_status_effect_system(status_effect_system)
		BoardSystem.set_aura_system(aura_system)

	func after_each():
		BoardSystem.set_aura_system(null)
		aura_system.clear_all()
		remove_child(aura_system)
		aura_system.free()
		aura_system = null
		super.after_each()

	func test_stacked_cells_in_different_lanes_are_never_adjacent():
		var board := BoardSystem.board
		# Lane 1 slot (3,1) sits directly below Lane 2's walkway tile (3,2).
		assert_eq(board.get_lane_index(Vector2i(3, 1)), 0)
		assert_eq(board.get_lane_index(Vector2i(3, 2)), 1)
		assert_false(board.are_adjacent(Vector2i(3, 1), Vector2i(3, 2)))
		assert_eq(board.get_distance(Vector2i(3, 1), Vector2i(3, 2)), 1, "but areas reach across: radius 1")
		assert_eq(board.get_distance(Vector2i(3, 1), Vector2i(3, 3)), 2, "stall rows are 2 apart")

	func test_lane_end_slots_do_not_neighbour_the_next_lane():
		var board := BoardSystem.board
		var lane_1_last := board.get_slot_position(0, 5)
		var lane_2_last := board.get_slot_position(1, 5)
		assert_eq(board.get_adjacent_positions(lane_1_last), [board.get_slot_position(0, 4)] as Array[Vector2i])
		assert_eq(board.get_adjacent_positions(lane_2_last), [board.get_slot_position(1, 4)] as Array[Vector2i])

	func test_stall_queries():
		var lane_1 := create_stall("barley_tea")
		var lane_2 := create_stall("barley_tea")
		register_stall(lane_1, Vector2i(3, 1))
		register_stall(lane_2, Vector2i(3, 3))
		assert_true(BoardSystem.get_stalls_adjacent_to(Vector2i(3, 1)).is_empty())
		assert_eq(BoardSystem.get_stalls_in_range(Vector2i(3, 1), 1), [lane_1] as Array[StallInstance])
		assert_eq(BoardSystem.get_stalls_in_range(Vector2i(3, 1), 2).size(), 2, "radius 2 reaches Lane 2")
		assert_eq(BoardSystem.get_stalls_behind(Vector2i(3, 2)), [lane_2] as Array[StallInstance],
			"Lane 2 guests reach Lane 2 stalls only")

	func test_radius_1_aura_does_not_reach_the_next_lanes_stalls():
		var shrine := create_stall("moon_terrace")
		var same_lane := create_stall("barley_tea")
		var other_lane := create_stall("barley_tea")
		register_stall(shrine, Vector2i(3, 1))
		EventBus.stall_placed.emit(shrine, null)
		register_stall(same_lane, Vector2i(4, 1))
		EventBus.stall_placed.emit(same_lane, null)
		register_stall(other_lane, Vector2i(3, 3))
		EventBus.stall_placed.emit(other_lane, null)

		EventBus.midnight_reached.emit()

		assert_true(same_lane.has_status("moonlit_1"), "neighbour in the same lane is buffed")
		assert_false(other_lane.has_status("moonlit_1"), "stall in the lane above is not")
		var covered: Array[Vector2i] = []
		covered.assign(aura_system.get_aura_tiles_for(shrine).keys())
		assert_has(covered, Vector2i(3, 2), "the overlay shows the area: Lane 2's walkway behind")
		assert_does_not_have(covered, Vector2i(3, 3), "but not Lane 2's stall")

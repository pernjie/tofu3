# test/integration/test_area_of_effect.gd
extends "res://test/helpers/test_base.gd"

## The one area-of-effect rule (AreaOfEffect, Board.get_distance / is_in_range /
## get_positions_in_range / get_tiles_in_range): "within N tiles" is every board cell
## within grid radius N (Chebyshev, max(|dx|, |dy|) <= N) of the source's own cell, a
## stall's or relic's slot or a guest's tile, across lanes, clipped to the board.
## Lane l has its walkway on row y = 2l and its slots on row y = 2l + 1, so a slot's
## 8 surrounding cells are the 3 walkway tiles in front, its 2 neighbouring slots and
## the 3 walkway tiles of the next lane behind it. Stall rows are 2 apart, so radius 1
## never reaches another lane's stalls.

const LaneBoards = preload("res://test/helpers/lane_boards.gd")
const DRUM_SKILL_ID: String = "festival_drum_area_coins"


class TestShape:
	## Board-level shape on hand-built streets.
	extends "res://test/helpers/test_base.gd"

	func test_distance_is_grid_radius_across_lanes():
		var board := LaneBoards.lane_board(3)
		var slot := Vector2i(3, 1)
		assert_eq(board.get_distance(slot, Vector2i(3, 0)), 1, "walkway tile in front")
		assert_eq(board.get_distance(slot, Vector2i(2, 0)), 1, "diagonal walkway tile")
		assert_eq(board.get_distance(slot, Vector2i(4, 1)), 1, "neighbouring slot")
		assert_eq(board.get_distance(slot, Vector2i(2, 2)), 1, "next lane's walkway, behind")
		assert_eq(board.get_distance(slot, Vector2i(3, 3)), 2, "next lane's stall")
		assert_eq(board.get_distance(slot, Vector2i(5, 4)), 3)
		assert_eq(board.get_distance(slot, Vector2i(0, 1)), -1, "not a board cell")
		assert_eq(board.get_distance(Vector2i(9, 9), slot), -1, "off the board")
		assert_false(board.is_in_range(slot, Vector2i(0, 1), 99), "off-board cells are never in range")

	func test_act_one_slot_radius_1_is_the_3_tiles_in_front_and_2_neighbours():
		var board := LaneBoards.lane_board(1)
		var slot := Vector2i(3, 1)
		var expected: Array[Vector2i] = [Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0),
			Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)]
		assert_eq(LaneBoards.sorted(board.get_positions_in_range(slot, 1)), LaneBoards.sorted(expected))
		assert_eq(LaneBoards.tile_positions(board.get_tiles_in_range(slot, 1)),
			LaneBoards.row([2, 3, 4], 0), "walkway (x-1..x+1, 0) in route order")

	func test_act_one_edge_slots_reach_the_entry_and_exit():
		var board := LaneBoards.lane_board(1)
		assert_eq(LaneBoards.tile_positions(board.get_tiles_in_range(Vector2i(1, 1), 1)),
			LaneBoards.row([0, 1, 2], 0), "entry (0, 0) is beside slot 0")
		assert_eq(LaneBoards.tile_positions(board.get_tiles_in_range(Vector2i(6, 1), 1)),
			LaneBoards.row([5, 6, 7], 0), "exit (7, 0) is beside slot 5")

	func test_a_slot_radius_1_is_its_8_surrounding_cells():
		var board := LaneBoards.lane_board(3)
		var slot := Vector2i(3, 3)  # Lane 2, slot 2
		var expected := LaneBoards.box([2, 3, 4], [2, 3, 4])
		assert_eq(LaneBoards.sorted(board.get_positions_in_range(slot, 1)), LaneBoards.sorted(expected),
			"itself + 3 walkway tiles in front, 2 neighbouring slots, 3 walkway tiles behind")

	func test_a_lane_1_stall_reaches_the_lane_2_walkway_behind_it():
		var board := LaneBoards.lane_board(2)
		var expected: Array[Vector2i] = LaneBoards.row([2, 3, 4], 0)
		expected.append_array(LaneBoards.row([4, 3, 2], 2))  # Lane 2 walks right to left
		assert_eq(LaneBoards.tile_positions(board.get_tiles_in_range(Vector2i(3, 1), 1)), expected,
			"route order: Lane 1's tiles, then Lane 2's")

	func test_the_last_lanes_stalls_have_nothing_behind():
		for lanes: int in [1, 2, 3]:
			var board := LaneBoards.lane_board(lanes)
			var slot := board.get_slot_position(lanes - 1, 2)
			var walkway_y: int = 2 * (lanes - 1)
			assert_eq(LaneBoards.sorted(LaneBoards.tile_positions(board.get_tiles_in_range(slot, 1))),
				LaneBoards.row([2, 3, 4], walkway_y), "%d lanes: only the walkway in front" % lanes)

	func test_closed_lanes_are_clipped():
		var board := LaneBoards.lane_board(3, 1)  # 3-lane street, Lane 1 open
		for pos in board.get_positions_in_range(Vector2i(3, 1), 3):
			assert_eq(board.get_lane_index(pos), 0, "%s is in the open lane" % pos)

	func test_the_snake_turn_exit_is_within_reach_of_the_corner_slots():
		# 2 lanes: the exit (0, 2) sits left of Lane 2's walkway, diagonal to Lane 1's
		# slot 0 (1, 1) and beside Lane 2's slot 0 (1, 3).
		var board := LaneBoards.lane_board(2)
		assert_eq(board.paths[0].get_exit_tile().position, Vector2i(0, 2))
		assert_has(LaneBoards.tile_positions(board.get_tiles_in_range(Vector2i(1, 1), 1)), Vector2i(0, 2))
		assert_has(LaneBoards.tile_positions(board.get_tiles_in_range(Vector2i(1, 3), 1)), Vector2i(0, 2))
		# The stair (6, 0) -> (6, 2) adds no tiles: nothing at (7, 0) or (7, 2).
		assert_false(board.is_on_board(Vector2i(7, 0)))
		assert_false(board.is_on_board(Vector2i(7, 2)))

	func test_radius_2():
		var board := LaneBoards.lane_board(3)
		var cells := board.get_positions_in_range(Vector2i(3, 1), 2)
		assert_eq(LaneBoards.sorted(cells), LaneBoards.sorted(LaneBoards.box([1, 2, 3, 4, 5], [0, 1, 2, 3])),
			"5 columns of Lane 1 and Lane 2 (walkways and slots); row -1 is off the board")
		var lane_3 := board.get_positions_in_range(Vector2i(3, 5), 2)
		assert_eq(LaneBoards.sorted(lane_3), LaneBoards.sorted(LaneBoards.box([1, 2, 3, 4, 5], [3, 4, 5])),
			"Lane 3 slot: its walkway and Lane 2's slots below; nothing behind")

	func test_adjacency_stays_left_right_in_lane():
		var board := LaneBoards.lane_board(2)
		assert_false(board.are_adjacent(Vector2i(3, 1), Vector2i(3, 2)), "areas cross lanes, adjacency does not")
		assert_eq(board.get_adjacent_positions(Vector2i(3, 1)), [Vector2i(2, 1), Vector2i(4, 1)] as Array[Vector2i])


class TestBoardSystemQueries:
	extends "res://test/helpers/test_base.gd"

	func _setup_default_board() -> void:
		BoardSystem.board = Board.create(BoardDefinition.create(3), 3)

	func test_stalls_in_range():
		var centre := create_stall("barley_tea")
		var beside := create_stall("barley_tea")
		var lane_2 := create_stall("barley_tea")
		var lane_2_diagonal := create_stall("barley_tea")
		register_stall(centre, Vector2i(3, 1))
		register_stall(beside, Vector2i(4, 1))
		register_stall(lane_2, Vector2i(3, 3))
		register_stall(lane_2_diagonal, Vector2i(5, 3))
		var r1 := BoardSystem.get_stalls_in_range(Vector2i(3, 1), 1)
		assert_eq(r1.size(), 2)
		assert_has(r1, centre)
		assert_has(r1, beside)
		var r2 := BoardSystem.get_stalls_in_range(Vector2i(3, 1), 2)
		assert_eq(r2.size(), 4, "radius 2 reaches Lane 2's stalls")
		assert_eq(BoardSystem.get_stalls_adjacent_to(Vector2i(3, 1)), [beside] as Array[StallInstance],
			"adjacency is still left/right only")

	func test_guests_in_range():
		var front := create_guest("hungry_traveler")
		var behind := create_guest("hungry_traveler")
		var far := create_guest("hungry_traveler")
		register_guest(front, Vector2i(2, 0))
		register_guest(behind, Vector2i(4, 2))
		register_guest(far, Vector2i(3, 4))
		var hit := BoardSystem.get_guests_in_range(Vector2i(3, 1), 1)
		assert_eq(hit.size(), 2)
		assert_has(hit, front)
		assert_has(hit, behind)


class TestAreaEffects:
	## Area effects ("adjacent_guests") from each kind of source on a 3-lane street.
	extends "res://test/helpers/test_base.gd"

	func _setup_default_board() -> void:
		BoardSystem.board = Board.create(BoardDefinition.create(3), 3)

	func _guest_at(guest_id: String, pos: Vector2i) -> GuestInstance:
		var guest := create_guest(guest_id)
		register_guest(guest, pos)
		guest.current_money = 0
		return guest

	func _serve(stall: StallInstance, guest: GuestInstance) -> void:
		var context = TriggerContext.create("on_serve") \
			.with_guest(guest).with_stall(stall).with_source(stall).with_target(guest)
		fire_for("on_serve", context, [guest, stall])

	func _paid(guests: Array) -> Array[Vector2i]:
		var result: Array[Vector2i] = []
		for guest: GuestInstance in guests:
			if guest.current_money > 0:
				result.append(guest.current_tile.position)
		result.sort()
		return result

	func _one_guest_per_walkway_tile() -> Array:
		var guests: Array = []
		for lane in BoardSystem.board.lanes:
			for pos in lane.walkway_positions:
				guests.append(_guest_at("hungry_traveler", pos))
		return guests

	func test_a_lane_1_stall_pays_the_walkway_behind_it():
		var drum := create_stall("festival_drum")
		register_stall(drum, Vector2i(3, 1))
		var served := _guest_at("playful_child", Vector2i(3, 0))
		var others := _one_guest_per_walkway_tile()
		_serve(drum, served)
		var expected: Array[Vector2i] = LaneBoards.box([2, 3, 4], [0, 2])
		expected.sort()
		assert_eq(_paid(others), expected, "3 tiles in front + 3 tiles of Lane 2 behind")
		assert_eq(served.current_money, 0, "exclude_guest still skips the served guest")

	func test_a_last_lane_stall_pays_only_its_own_walkway():
		var drum := create_stall("festival_drum")
		register_stall(drum, Vector2i(3, 5))
		var served := _guest_at("playful_child", Vector2i(3, 4))
		var others := _one_guest_per_walkway_tile()
		_serve(drum, served)
		assert_eq(_paid(others), LaneBoards.row([2, 3, 4], 4), "nothing behind Lane 3")

	func test_radius_2_from_a_stall():
		var drum := create_stall("festival_drum")
		register_stall(drum, Vector2i(3, 3))
		drum.skill_instances[0].parameter_overrides["range"] = 2
		var served := _guest_at("playful_child", Vector2i(3, 2))
		var others := _one_guest_per_walkway_tile()
		_serve(drum, served)
		var expected: Array[Vector2i] = LaneBoards.box([1, 2, 3, 4, 5], [2, 4])
		expected.sort()
		assert_eq(_paid(others), expected, "rows 1..5: Lane 2 and Lane 3 walkways, 5 columns")

	func test_a_relic_area_is_centred_on_its_slot():
		# No relic ships an area yet, but a relic owner is a supported source: its own slot.
		var relic := create_relic("gourd")
		register_relic(relic, Vector2i(5, 1))
		var skill := SkillInstance.new(ContentRegistry.get_definition("skills", DRUM_SKILL_ID), relic)
		var others := _one_guest_per_walkway_tile()
		var effect := SkillEffectFactory.create(skill.definition.effects[0])
		var context := TriggerContext.create("on_serve").with_source(relic)
		assert_true(effect.execute(context, skill).success)
		var expected: Array[Vector2i] = LaneBoards.box([4, 5, 6], [0, 2])
		expected.sort()
		assert_eq(_paid(others), expected)

	func test_an_unplaced_card_has_no_area():
		var drum := create_stall("festival_drum")  # board_position defaults to (0, 0), the entry
		var skill: SkillInstance = drum.skill_instances[0]
		var effect := SkillEffectFactory.create(skill.definition.effects[0])
		var near_entry := _guest_at("hungry_traveler", Vector2i(1, 0))
		effect.execute(TriggerContext.create("on_serve").with_source(drum), skill)
		assert_eq(near_entry.current_money, 0)

	func test_a_guest_area_skips_its_own_tile_and_reaches_across_lanes_at_radius_2():
		var cat := create_guest("cat")
		register_guest(cat, Vector2i(3, 2))
		var same_tile := _guest_at("playful_child", Vector2i(3, 2))
		var beside := _guest_at("playful_child", Vector2i(4, 2))
		var lane_1 := _guest_at("playful_child", Vector2i(3, 0))
		var lane_3 := _guest_at("playful_child", Vector2i(2, 4))
		var two_along := _guest_at("playful_child", Vector2i(5, 2))
		fire_for("on_ascend", TriggerContext.create("on_ascend").with_guest(cat).with_source(cat), [cat])
		assert_eq(same_tile.get_remaining_need("joy"), 3, "own tile skipped")
		assert_eq(beside.get_remaining_need("joy"), 2, "1 tile along the walkway")
		assert_eq(lane_1.get_remaining_need("joy"), 3, "walkway rows are 2 apart")
		assert_eq(lane_3.get_remaining_need("joy"), 3, "walkway rows are 2 apart")
		assert_eq(two_along.get_remaining_need("joy"), 3)

		var cat_skill: SkillInstance = cat.skill_instances[0]
		var effect_data: Dictionary = cat_skill.definition.effects[0].duplicate()
		effect_data["range"] = 2
		var effect := SkillEffectFactory.create(effect_data)
		effect.execute(TriggerContext.create("on_ascend").with_guest(cat).with_source(cat), cat_skill)
		assert_eq(same_tile.get_remaining_need("joy"), 3, "own tile still skipped")
		assert_eq(lane_1.get_remaining_need("joy"), 2, "radius 2 reaches Lane 1's walkway")
		assert_eq(lane_3.get_remaining_need("joy"), 2, "and Lane 3's")
		assert_eq(two_along.get_remaining_need("joy"), 2)


class TestAuras:
	extends "res://test/helpers/test_base.gd"

	var aura_system: AuraSystem

	func _setup_default_board() -> void:
		BoardSystem.board = Board.create(BoardDefinition.create(3), 3)

	func before_each():
		super.before_each()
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

	func _place(stall_id: String, pos: Vector2i) -> StallInstance:
		var stall := create_stall(stall_id)
		register_stall(stall, pos)
		EventBus.stall_placed.emit(stall, null)
		return stall

	func _place_stalls_around(centre: Vector2i) -> Dictionary:
		## Barley Tea in every slot within 2 columns of centre, in every lane
		## (Vector2i -> StallInstance), centre excluded.
		var placed: Dictionary = {}
		for pos in BoardSystem.board.get_valid_stall_positions():
			if pos != centre and absi(pos.x - centre.x) <= 2:
				placed[pos] = _place("barley_tea", pos)
		return placed

	func _smelly(placed: Dictionary) -> Array[Vector2i]:
		var result: Array[Vector2i] = []
		for pos: Vector2i in placed:
			if (placed[pos] as StallInstance).has_status("smelly"):
				result.append(pos)
		result.sort()
		return result

	func test_radius_1_aura_reaches_only_the_two_neighbouring_stalls():
		var placed := _place_stalls_around(Vector2i(3, 3))
		_place("smelly_tofu", Vector2i(3, 3))  # Lane 2, stalls above and below
		assert_eq(_smelly(placed), [Vector2i(2, 3), Vector2i(4, 3)] as Array[Vector2i],
			"stall rows are 2 apart, so Lanes 1 and 3 are out of reach")

	func test_aura_overlay_covers_the_walkways_in_front_and_behind():
		var tofu := _place("smelly_tofu", Vector2i(3, 1))
		var cells: Array[Vector2i] = []
		cells.assign(aura_system.get_aura_tiles_for(tofu).keys())
		assert_eq(LaneBoards.sorted(cells), LaneBoards.sorted(LaneBoards.box([2, 3, 4], [0, 1, 2])),
			"the 8 cells around it and itself")

	func test_radius_2_aura_reaches_the_next_lanes_stalls():
		var placed := _place_stalls_around(Vector2i(3, 3))
		var tofu := create_stall("smelly_tofu")
		tofu.skill_instances[0].parameter_overrides["range"] = 2
		register_stall(tofu, Vector2i(3, 3))
		EventBus.stall_placed.emit(tofu, null)
		var expected := LaneBoards.box([1, 2, 3, 4, 5], [1, 3, 5])
		expected.erase(Vector2i(3, 3))
		expected.sort()
		assert_eq(_smelly(placed), expected, "5 columns of Lanes 1, 2 and 3")

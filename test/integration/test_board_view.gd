# test/integration/test_board_view.gd
extends "res://test/helpers/test_base.gd"

## BoardView contract: GameSession wires one view into every system that
## renders, the simulation drives it with board-semantic calls only
## (instances, tiles, GuestSlot), and the 2D BoardVisual turns those into
## entities at the right canvas/viewport positions.

const RecordingBoardView = preload("res://test/helpers/recording_board_view.gd")
const BoardVisualScene = preload("res://src/ui/board_visual.tscn")


class TestWiring:
	extends "res://test/helpers/session_test_base.gd"

	var view: RecordingBoardView

	func before_each():
		super.before_each()
		view = RecordingBoardView.new()
		add_child_autofree(view)

	func test_setup_wires_the_view_into_every_system():
		await start_session(false, view)
		assert_eq(session.board_view, view)
		assert_eq(BoardSystem.board_view, view, "BoardSystem")
		assert_eq(TurnSystem.board_view, view, "TurnSystem")
		assert_eq(TileOccupancyManager.board_view, view, "TileOccupancyManager")
		assert_eq(session.status_effect_system.board_view, view, "StatusEffectSystem")
		assert_eq(view.calls[0].method, "setup", "setup comes before any entity")
		assert_eq(view.calls[0].args, [BoardSystem.board, session.aura_system])

	func test_teardown_detaches_the_view():
		await start_session(true, view)
		TurnSystem.stop_level()
		await session.settle()
		session.teardown()
		assert_null(BoardSystem.board_view, "BoardSystem")
		assert_null(TurnSystem.board_view, "TurnSystem")
		assert_null(TileOccupancyManager.board_view, "TileOccupancyManager")
		assert_null(session.status_effect_system.board_view, "StatusEffectSystem")

	func test_turns_drive_the_view_with_semantic_slots():
		await start_session(true, view)
		for i in 3:
			await next_turn()
		var spawns := view.calls_to("queue_guest_spawn")
		assert_gt(spawns.size(), 0, "guests spawned through the view")
		for call in spawns:
			assert_true(view.guests.has(call.args[0].instance_id), "add_guest precedes its spawn animation")
		var moves := view.calls_to("queue_guest_move")
		assert_gt(moves.size(), 0, "guests walked through the view")
		var slots: Array = []
		for call in spawns + moves + view.calls_to("queue_guest_reposition"):
			slots.append(call.args[1])
		for slot: GuestSlot in slots:
			assert_true(slot.index >= 0 and slot.index < slot.count, "%s is an occupant slot" % slot)
			if slot.anchor == GuestSlot.Anchor.PATH:
				assert_true(BoardSystem.board.tiles.has(slot.tile), "%s is on a path tile" % slot)

	func test_placing_a_stall_adds_it_to_the_view():
		await start_session(true, view)
		var card := give_card("warm_water")
		var pos := free_slot()
		assert_true(await session.play_card(card, pos))
		var adds := view.calls_to("add_stall")
		assert_eq(adds.size(), 1)
		assert_eq(adds[0].args[1], pos)


class TestBoardVisual2D:
	extends "res://test/helpers/session_test_base.gd"

	func test_slot_layouts_are_distinct_and_inside_the_tile():
		# Path tiles: a grid, fine for crowds. Stalls: one 32 px row, which fits
		# 5 occupants in a 144 px tile (stall capacity tops out at 4 today).
		var tile := Rect2(Vector2.ZERO, Vector2(BoardVisual.TILE_SIZE, BoardVisual.TILE_SIZE))
		var layouts: Array[Array] = []
		for count in range(1, 10):
			layouts.append([count, BoardVisual.path_slot_offsets(count)])
		for count in range(1, 6):
			layouts.append([count, BoardVisual.stall_slot_offsets(count)])
		for layout in layouts:
			var count: int = layout[0]
			var offsets: Array[Vector2] = layout[1]
			assert_eq(offsets.size(), count)
			var seen := {}
			for offset in offsets:
				assert_true(tile.has_point(offset), "%s inside the tile (count %d)" % [offset, count])
				assert_false(seen.has(offset), "%s unique (count %d)" % [offset, count])
				seen[offset] = true

	func test_non_occupant_and_lone_slots_use_the_tile_centre():
		var centre := BoardVisual.tile_origin(Vector2i(2, 1)) + BoardVisual.tile_center_offset()
		var lone := GuestSlot.create(GuestSlot.Anchor.PATH, Vector2i(2, 1), 0, 1)
		var missing := GuestSlot.create(GuestSlot.Anchor.STALL, Vector2i(2, 1), -1, 3)
		assert_eq(BoardVisual.slot_position(lone), centre)
		assert_eq(BoardVisual.slot_position(missing), centre)

	func test_renders_guests_at_their_slots_and_frames_the_board():
		var visual: BoardVisual = BoardVisualScene.instantiate()
		add_child_autofree(visual)
		await start_session(true, visual)
		assert_gt(BoardSystem.active_guests.size(), 0, "a guest spawned on turn 1")
		for guest in BoardSystem.active_guests:
			var entity := visual.get_guest_entity(guest)
			assert_not_null(entity, "entity for %s" % guest.instance_id)
			if entity and not guest.is_in_stall:
				var slot := TileOccupancyManager.get_path_slot(guest, guest.current_tile.position)
				assert_eq(entity.position, BoardVisual.slot_position(slot), "guest stands at its slot")

		visual.fit_to_viewport()
		var bounds := Rect2()
		var first := true
		for pos in BoardSystem.board.tiles.keys() + BoardSystem.board.get_valid_stall_positions():
			var rect := visual.get_tile_viewport_rect(pos)
			bounds = rect if first else bounds.merge(rect)
			first = false
		var viewport_centre := visual.get_viewport().get_visible_rect().size / 2.0
		assert_almost_eq(bounds.get_center(), viewport_centre, Vector2(0.01, 0.01), "board centred")
		var spawn: Vector2i = BoardSystem.board.paths[0].get_spawn_tile().position
		assert_eq(visual.get_tile_viewport_position(spawn), visual.get_tile_viewport_rect(spawn).get_center())

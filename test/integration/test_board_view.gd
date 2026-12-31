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
		var card := give_card("barley_tea")
		var pos := free_slot()
		assert_true(await session.play_card(card, pos))
		var adds := view.calls_to("add_stall")
		assert_eq(adds.size(), 1)
		assert_eq(adds[0].args[1], pos)


class TestBoardVisual2D:
	extends "res://test/helpers/session_test_base.gd"

	const ANCHORS: Array[GuestSlot.Anchor] = [GuestSlot.Anchor.PATH, GuestSlot.Anchor.STALL]

	func test_slot_layouts_are_distinct_and_inside_the_tile():
		# Any crowd fits: product stalls have no capacity (Monkey King clones),
		# so every count packs inside the tile, path tiles and stalls alike.
		var tile := Rect2(Vector2.ZERO, Vector2(BoardVisual.TILE_SIZE, BoardVisual.TILE_SIZE))
		for anchor in ANCHORS:
			for count in range(1, 31):
				var where := "%s x%d" % [GuestSlot.Anchor.keys()[anchor], count]
				var offsets := BoardVisual.slot_offsets(anchor, count)
				var spacing := BoardVisual.slot_spacing(anchor, count)
				assert_eq(offsets.size(), count, where)
				assert_true(spacing > 0.0 and spacing <= BoardVisual.SLOT_SPACING, "%s spacing %s" % [where, spacing])
				var seen := {}
				for i in offsets.size():
					var offset := offsets[i]
					assert_true(tile.has_point(offset), "%s: %s inside the tile" % [where, offset])
					assert_false(seen.has(offset), "%s: %s unique" % [where, offset])
					seen[offset] = true
					for j in i:
						assert_true(offset.distance_to(offsets[j]) >= spacing - 0.001,
								"%s: slots %d and %d at least one spacing apart" % [where, j, i])
					if count > 25:
						# Crowds packed past full spacing keep the whole shrunk token in the tile
						# (5-per-row layouts overhang by 8 px, as they always have).
						var half := GuestEntity.SPRITE_SIZE / 2.0 * spacing / BoardVisual.SLOT_SPACING
						var sprite := Rect2(offset - Vector2(half, half), Vector2(half, half) * 2.0)
						assert_true(tile.grow(0.001).encloses(sprite), "%s: sprite %s inside the tile" % [where, sprite])

	func test_tokens_shrink_with_the_spacing():
		for anchor in ANCHORS:
			for count in range(1, 31):
				var slot := GuestSlot.create(anchor, Vector2i(2, 1), count - 1, count)
				assert_almost_eq(BoardVisual.slot_scale(slot),
						BoardVisual.slot_spacing(anchor, count) / BoardVisual.SLOT_SPACING, 0.0001)
		var crowd := GuestSlot.create(GuestSlot.Anchor.PATH, Vector2i(2, 0), 0, 30)
		assert_almost_eq(BoardVisual.slot_scale(crowd), 0.75, 0.0001, "6 rows of 5: 24 px cells, 0.75 tokens")
		assert_eq(BoardVisual.slot_offsets(GuestSlot.Anchor.PATH, 30)[0], Vector2(24, 12), "6 rows of 5, 24 px apart")
		assert_eq(BoardVisual.slot_offsets(GuestSlot.Anchor.PATH, 30)[29], Vector2(120, 132))
		var outsider := GuestSlot.create(GuestSlot.Anchor.STALL, Vector2i(2, 1), -1, 30)
		assert_eq(BoardVisual.slot_scale(outsider), 1.0, "non-occupants keep full size")

	func test_small_layouts_are_unchanged():
		# Every count that already fitted keeps its old layout at full size:
		# path grids up to 25 guests (5x5), stall rows up to 5.
		for count in range(1, 26):
			assert_eq(BoardVisual.slot_offsets(GuestSlot.Anchor.PATH, count), _legacy_path_offsets(count),
					"path x%d" % count)
			assert_eq(BoardVisual.slot_spacing(GuestSlot.Anchor.PATH, count), BoardVisual.SLOT_SPACING)
		for count in range(1, 6):
			assert_eq(BoardVisual.slot_offsets(GuestSlot.Anchor.STALL, count), _legacy_stall_offsets(count),
					"stall x%d" % count)
			assert_eq(BoardVisual.slot_spacing(GuestSlot.Anchor.STALL, count), BoardVisual.SLOT_SPACING)
		assert_eq(BoardVisual.slot_offsets(GuestSlot.Anchor.PATH, 3),
				[Vector2(72, 56), Vector2(56, 88), Vector2(88, 88)] as Array[Vector2])
		assert_eq(BoardVisual.slot_offsets(GuestSlot.Anchor.STALL, 5),
				[Vector2(8, 72), Vector2(40, 72), Vector2(72, 72), Vector2(104, 72), Vector2(136, 72)] as Array[Vector2])

	func test_crowded_stall_wraps_into_the_path_grid():
		# Past 5 a stall row would leave the tile: it uses the same grid as a path tile.
		assert_eq(BoardVisual.slot_rows(GuestSlot.Anchor.STALL, 5), [5] as Array[int])
		for count in range(6, 31):
			assert_eq(BoardVisual.slot_offsets(GuestSlot.Anchor.STALL, count),
					BoardVisual.slot_offsets(GuestSlot.Anchor.PATH, count), "stall x%d" % count)

	func test_rendered_tokens_scale_with_the_crowd_and_restore():
		var visual: BoardVisual = BoardVisualScene.instantiate()
		add_child_autofree(visual)
		await start_session(true, visual)
		var guest: GuestInstance = BoardSystem.active_guests[0]
		var entity := visual.get_guest_entity(guest)
		var tile := Vector2i(3, 0)
		var stall_pos := Vector2i(3, 1)

		var crowded := GuestSlot.create(GuestSlot.Anchor.STALL, stall_pos, 29, 30)
		visual.queue_guest_enter_stall(guest, crowded)
		await AnimationCoordinator.play_batch()
		assert_almost_eq(entity.scale, Vector2.ONE * 0.75, Vector2(0.0001, 0.0001), "shrunk in a crowd of 30")
		assert_eq(entity.position, BoardVisual.slot_position(crowded))

		var thinned := GuestSlot.create(GuestSlot.Anchor.STALL, stall_pos, 1, 3)
		visual.queue_guest_reposition(guest, thinned)
		await AnimationCoordinator.play_batch()
		assert_eq(entity.scale, Vector2.ONE, "full size once the crowd thins")
		assert_eq(entity.position, BoardVisual.slot_position(thinned))

		visual.queue_guest_reposition(guest, crowded)
		await AnimationCoordinator.play_batch()
		var walkway := GuestSlot.create(GuestSlot.Anchor.PATH, tile, 0, 1)
		visual.queue_guest_move(guest, walkway)
		await AnimationCoordinator.play_batch()
		assert_eq(entity.scale, Vector2.ONE, "full size after moving on")
		assert_eq(entity.position, BoardVisual.slot_position(walkway))

		var packed_tile := GuestSlot.create(GuestSlot.Anchor.PATH, tile, 0, 30)
		visual.queue_guest_spawn(guest, packed_tile)
		await AnimationCoordinator.play_batch()
		assert_almost_eq(entity.scale, Vector2.ONE * 0.75, Vector2(0.0001, 0.0001), "spawns at the crowd's size")
		visual.queue_guest_descend(guest)
		await AnimationCoordinator.play_batch()
		assert_almost_eq(entity.scale, Vector2.ONE * 0.75 * 0.4, Vector2(0.0001, 0.0001),
				"descend shrinks relative to the token size")

	static func _legacy_path_offsets(count: int) -> Array[Vector2]:
		# The pre-packing layout (rows of ceil(sqrt) at 32 px), kept as the oracle.
		var slots: Array[Vector2] = []
		if count == 1:
			return [Vector2(72, 72)] as Array[Vector2]
		var num_rows := ceili(sqrt(float(count)))
		var rows: Array[int] = []
		rows.resize(num_rows)
		rows.fill(count / num_rows)
		for i in count % num_rows:
			var offset := (i + 1) / 2
			rows[mini(num_rows / 2 + offset, num_rows - 1) if i % 2 == 0 else maxi(num_rows / 2 - offset, 0)] += 1
		var start_y := (144 - (num_rows - 1) * 32.0) / 2.0
		for r in num_rows:
			var start_x := (144 - (rows[r] - 1) * 32.0) / 2.0
			for c in rows[r]:
				slots.append(Vector2(start_x + c * 32.0, start_y + r * 32.0))
		return slots

	static func _legacy_stall_offsets(count: int) -> Array[Vector2]:
		var slots: Array[Vector2] = []
		var start_x := (144 - (count - 1) * 32.0) / 2.0
		for i in count:
			slots.append(Vector2(start_x + i * 32.0, 72.0))
		return slots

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

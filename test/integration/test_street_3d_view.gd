# test/integration/test_street_3d_view.gd
extends "res://test/helpers/session_test_base.gd"

## Street3DView (the live 3D BoardView), headless: entities follow the simulation, the
## camera keeps the board between the top HUD and the hand, viewport queries and picking
## round-trip, placement targets come from GameSession, and lighting eases Dusk -> Midnight.

const Street3DViewScene = preload("res://src/ui/street_3d_view.tscn")

var view: Street3DView
var _saved_skip: bool = false


func before_each():
	super.before_each()
	_saved_skip = AnimationCoordinator.skip_animations
	AnimationCoordinator.skip_animations = true
	view = Street3DViewScene.instantiate()
	add_child_autofree(view)


func after_each():
	await super.after_each()
	AnimationCoordinator.skip_animations = _saved_skip


func test_guests_and_stalls_get_3d_entities():
	await start_session(true, view)
	assert_gt(BoardSystem.active_guests.size(), 0, "a guest spawned on turn 1")
	for guest in BoardSystem.active_guests:
		var entity := view.get_guest_entity(guest)
		assert_not_null(entity, "entity for %s" % guest.instance_id)
		if entity:
			assert_almost_eq(entity.fade, 1.0, 0.001, "spawn animation finished (skipped)")
	var product := give_card("warm_water")
	var service := give_card("stone_stacking")
	var pos := free_slot()
	assert_true(await session.play_card(product, pos))
	assert_eq(view.get_stall_visual(pos).kind, "tofu", "product stalls use the Product Stall model")
	await next_turn()
	var pos2 := free_slot()
	assert_true(await session.play_card(service, pos2))
	assert_eq(view.get_stall_visual(pos2).kind, "theatre", "service stalls use the Service Stall model")


func test_relics_use_the_fallback_model():
	await start_session(true, view)
	var relic := give_card("lucky_frog")
	var pos := free_slot()
	assert_true(await session.play_card(relic, pos))
	assert_true(view.has_relic_visual(pos))


func test_board_fits_between_the_hud_and_the_hand():
	await start_session(false, view)
	var size := view.get_viewport().get_visible_rect().size
	var k := size.y / Street3DView.REF_H
	var safe := Rect2(Vector2(0.0, Street3DView.TOP_SAFE * k),
			Vector2(size.x, size.y - (Street3DView.TOP_SAFE + Street3DView.BOTTOM_SAFE) * k)).grow(1.0)
	for pos in BoardSystem.board.get_valid_stall_positions() + BoardSystem.board.tiles.keys():
		var rect := view.get_tile_viewport_rect(pos)
		assert_true(rect.has_area(), "%s has an on-screen rect" % pos)
		assert_true(safe.encloses(rect), "%s rect %s inside the safe area %s" % [pos, rect, safe])


func test_picking_round_trips_every_slot_and_tile():
	await start_session(false, view)
	view.set_placement_mode(true, ContentRegistry.get_card_definition("warm_water"), [])
	for pos in BoardSystem.board.get_valid_stall_positions() + BoardSystem.board.tiles.keys():
		var at := view.get_tile_viewport_position(pos)
		assert_true(view.get_tile_viewport_rect(pos).has_point(at), "%s click point inside its rect" % pos)
		assert_eq(view.pick_target(at), pos, "pick_target at %s" % at)
	assert_null(view.pick_target(Vector2(4.0, 4.0)), "sky picks nothing")


func test_placement_targets_come_from_the_session():
	await start_session(true, view)
	var card := give_card("warm_water")
	var targets := session.get_targets(card)
	view.set_placement_mode(true, card.definition, targets)
	assert_true(view.is_placement_active())
	for pos in BoardSystem.board.get_valid_stall_positions():
		assert_eq(view.is_valid_placement_target(pos), pos in targets, "%s" % pos)
	view.set_placement_mode(false)
	assert_false(view.is_placement_active())
	assert_false(view.is_valid_placement_target(targets[0]))


func test_midnight_eases_in_and_resets_each_level():
	await start_session(false, view)
	assert_eq(view.midnight, 0.0, "levels start at Dusk")
	EventBus.midnight_reached.emit()
	assert_true(view.is_midnight())
	view._process(0.25)
	assert_between(view.midnight, 0.01, 0.99, "eases rather than snapping")
	view.render_at(1.0)
	assert_eq(view.midnight, 1.0)
	EventBus.level_started.emit()
	assert_false(view.is_midnight())
	assert_eq(view.midnight, 0.0, "back to Dusk for the next level")


func test_multi_lane_streets_build_and_frame():
	await start_session(false, view)
	var board := Board.create(BoardDefinition.create(3), 3)
	view.setup(board, null)
	var size := view.get_viewport().get_visible_rect().size
	for pos in board.get_valid_stall_positions() + board.tiles.keys():
		var rect := view.get_tile_viewport_rect(pos)
		assert_true(Rect2(Vector2.ZERO, size).encloses(rect), "%s on screen in a 3-lane street" % pos)
		assert_eq(view.pick_target(view.get_tile_viewport_position(pos)), pos, "3-lane pick %s" % pos)

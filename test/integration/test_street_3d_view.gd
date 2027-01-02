# test/integration/test_street_3d_view.gd
extends "res://test/helpers/session_test_base.gd"

## Street3DView (the live 3D BoardView), headless: entities follow the simulation, the
## camera keeps the board between the top HUD and the hand, viewport queries and picking
## round-trip, placement targets come from GameSession, lighting eases Dusk -> Midnight, and
## a stall's stacked enhancement lanterns stay clear of the guests in front of it.

const Street3DViewScene = preload("res://src/ui/street_3d_view.tscn")
const LanternChain = preload("res://src/street3d/lantern_chain.gd")
const SpiritRig = preload("res://src/street3d/spirit_rig.gd")
const StreetModels = preload("res://src/street3d/street_models.gd")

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
	var product := give_card("barley_tea")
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
	var relic := give_card("money_toad")
	var pos := free_slot()
	assert_true(await session.play_card(relic, pos))
	assert_true(view.has_relic_visual(pos))


func test_relic_hover_row_shows_the_live_range():
	## Money Toad's hover row reads its card text, with Conch's +1 reach once Conch is placed.
	await start_session(true, view)
	var pos := free_slot()
	assert_true(await session.play_card(give_card("money_toad"), pos))
	var toad: RelicInstance = BoardSystem.relics[pos]
	assert_eq(view._info_rows({"relic": toad}),
		[["Money Toad", "If a guest within 1 tile is 1 Coin short of a Fee, give it 1 Coin."]])
	await next_turn()
	assert_true(await session.play_card(give_card("conch"), free_slot()))
	assert_eq(view._info_rows({"relic": toad})[0][1],
		"If a guest within 2 tiles is 1 Coin short of a Fee, give it 1 Coin.")


func test_an_unserved_stall_shows_new_only_in_a_night_that_reads_it():
	## The "New" row follows the whole Night's lineup (a guest skill with the stall_unserved
	## condition), read from the data, and goes once someone is served there.
	await start_session(true, view)
	var pos := free_slot()
	assert_true(await session.play_card(give_card("barley_tea"), pos))
	var tea: StallInstance = BoardSystem.stalls[pos]
	var new_row := ["New", "No one served yet."]
	BoardSystem.night_lineup = [ContentRegistry.get_definition("guests", "hungry_traveler")]
	assert_false(view._info_rows({"stall": tea}).has(new_row), "no guest tonight reads it")
	BoardSystem.night_lineup.append(ContentRegistry.get_definition("guests", "pilgrim"))
	assert_eq(view._info_rows({"stall": tea})[1], new_row, "right after the stall's own row")
	tea.has_served = true
	assert_false(view._info_rows({"stall": tea}).has(new_row), "served: no longer new")


func test_a_serve_bonus_pops_over_the_guest_in_the_live_view():
	await start_session(true, view)
	var guest: GuestInstance = BoardSystem.active_guests[0]
	view._overlay.clear_popups()
	view.queue_serve_bonus(guest, 1)
	await AnimationCoordinator.play_batch()
	assert_eq(view._overlay._popups.map(func(p: Dictionary) -> String: return p["text"]), ["+1"])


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
	view.set_placement_mode(true, ContentRegistry.get_card_definition("barley_tea"), [])
	for pos in BoardSystem.board.get_valid_stall_positions() + BoardSystem.board.tiles.keys():
		var at := view.get_tile_viewport_position(pos)
		assert_true(view.get_tile_viewport_rect(pos).has_point(at), "%s click point inside its rect" % pos)
		assert_eq(view.pick_target(at), pos, "pick_target at %s" % at)
	assert_null(view.pick_target(Vector2(4.0, 4.0)), "sky picks nothing")


func test_placement_targets_come_from_the_session():
	await start_session(true, view)
	var card := give_card("barley_tea")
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


func test_spider_lady_changes_form_at_midnight_in_the_live_view():
	# The real path: her Midnight: skill fires on the Midnight event, its set_form effect tells the
	# live view, and the street plays the change; late arrivals and clones arrive changed.
	await start_session(true, view)
	var def := ContentRegistry.get_definition("guests", "spider_lady") as GuestDefinition
	var spider := BoardSystem.summon_guest(def)
	await session.settle()
	var entity := view.get_guest_entity(spider)
	assert_not_null(entity, "she has a street entity")
	if entity == null:
		return
	assert_eq(entity.form, "day", "she arrives in her day form")
	assert_not_null(entity.node.find_child("Prop_prop_spider_sash", true, false), "wearing the sash and bow")
	TurnSystem._midnight_emitted = true
	EventBus.midnight_reached.emit()
	await session.settle()
	assert_eq(spider.form, "midnight", "her Midnight: skill set her form")
	assert_eq(entity.form, "midnight", "the street changed her look")
	assert_not_null(entity.node.find_child("Prop_prop_spider_night", true, false), "she has her spider legs")
	assert_null(entity.node.find_child("Prop_prop_spider_sash", true, false), "the bow is gone")
	var late := BoardSystem.summon_guest(def)
	var late_entity := view.get_guest_entity(late)
	assert_eq(late_entity.form, "midnight", "a Spider Lady arriving after Midnight arrives changed")
	var clone_result := CloneSelfEffect.new({"type": "clone_self"}).execute(
			TriggerContext.create("test"), SkillInstance.new(null, spider))
	await session.settle()
	var clone: GuestInstance = clone_result.modified_targets[0]
	assert_eq(view.get_guest_entity(clone).form, "midnight", "her clone arrives changed")
	TurnSystem._midnight_emitted = false


func test_an_imp_floats_over_its_stall_and_calls_the_guest_its_reach_lets_in():
	## The real path: a Fragrant Tea's reach lets a guest one tile away in (TurnSystem
	## STALL_ENTRY), the guest walks over and the stall serves it; the Usher on the stall calls,
	## then gloats.
	await start_session(true, view)
	var card := give_card("barley_tea")
	assert_true(card.apply_enhancement(ContentRegistry.get_definition("enhancements", "fragrant")))
	assert_true(await session.play_card(card, Vector2i(3, 1)))
	var tea: StallInstance = BoardSystem.stalls[Vector2i(3, 1)]
	assert_eq(EntryReach.get_reach(tea), 1, "Fragrant")
	assert_true(session.imp_system.attach(CardInstance.new(ContentRegistry.get_card_definition("usher")), tea))
	var imps: Array = view._imps_on(tea)
	assert_eq(imps.size(), 1, "the Usher is on the street")
	var imp: Node3D = imps[0]
	var visual := view.get_stall_visual(tea.board_position)
	assert_eq(imp.get_parent(), visual.root, "it leaves with the stall's visuals")
	assert_gt(imp.position.y, visual.roof_top().y, "floating over the roof")
	var path: Path = BoardSystem.board.paths[0]
	var guest := BoardSystem.summon_guest(ContentRegistry.get_definition("guests", "hungry_traveler") as GuestDefinition,
			"", path.get_tile_index(BoardSystem.board.get_tile_at(Vector2i(4, 0))))
	guest.arrived_this_turn = false
	await session.settle()
	await TurnSystem._execute_stall_entry()
	TurnSystem.current_phase = TurnSystem.Phase.IDLE
	assert_true(guest.entered_stalls.has(tea), "the reach let the guest in")
	assert_gt(imp.called_at, -INF, "the Imp called the guest over")
	assert_gt(imp.served_at, imp.called_at, "then gloated over the serve")


func test_stacked_lanterns_follow_the_stalls_enhancements_and_clear_the_guests():
	## A stall's lanterns follow every enhancement a Merge stacks on it: 6 hang in two chains and
	## the tally bead says there are more. However many guests stand in front of it (the walkway
	## rows) or peek at its counter, no lantern reaches into a guest (a guest spirit's real
	## profile, floating and bobbing; props and bosses aside).
	await start_session(true, view)
	var spots: Array[Vector3] = []
	for id: String in ["barley_tea", "stone_stacking"]:
		var pos := free_slot()
		assert_true(await session.play_card(give_card(id), pos))
		await next_turn()
		var stall: StallInstance = BoardSystem.stalls[pos]
		var visual := view.get_stall_visual(pos)
		for count: int in [0, 1, 2, 3, 6, 9]:
			stall.enhancements.clear()
			for i in count:
				stall.enhancements.append(ContentRegistry.get_definition("enhancements", "bargain"))
			view.refresh(stall)
			assert_eq(visual.lantern_count(), count, "%s: the view passes every enhancement" % id)
			assert_eq(visual.shown_lanterns(), mini(count, 6), "%s, %d: lanterns shown" % [id, count])
			assert_eq(visual.lantern_layout["tally"], count > 6, "%s, %d: the tally bead past 6" % [id, count])
		spots.clear()
		var tile: Vector2i = BoardSystem.board.get_tile_in_front_of(pos).position
		for n in range(1, 9):
			for i in n:
				spots.append(view._guest_slot_world(GuestSlot.create(GuestSlot.Anchor.PATH, tile, i, n)))
		if visual.kind == "tofu":
			for i in 4:
				spots.append(view._guest_slot_world(GuestSlot.create(GuestSlot.Anchor.STALL, pos, i, 4)))
		for side in LanternChain.SIDES:
			for node in visual.lantern_chain(side).get_children():
				if node is Node3D and (String(node.name).begins_with("Lantern_") or node.name == "Tally"):
					_assert_clear_of_guests(node as Node3D, spots, "%s %s" % [id, node.name])


## The guest spirit's radius (horizontal, from its axis) per 0.05 of height above its hem, from
## its mesh.
func _spirit_profile() -> PackedFloat32Array:
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var out := PackedFloat32Array()
	out.resize(40)
	for mi in spirit.find_children("*", "MeshInstance3D", true, false):
		var xform := spirit.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform
		var mesh := (mi as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			for v: Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var p := xform * v
				var band := clampi(floori(p.y / 0.05), 0, out.size() - 1)
				out[band] = maxf(out[band], Vector2(p.x, p.z).length())
	return out


func _assert_clear_of_guests(lantern: Node3D, spots: Array[Vector3], label: String) -> void:
	const BOB: float = 0.1
	var profile := _spirit_profile()
	var box := AABB()
	var first := true
	for mi in lantern.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	var axis := Vector2(box.get_center().x, box.get_center().z)
	# a chain's bottom swings no further than a lone lantern's
	var radius := maxf(box.size.x, box.size.z) * 0.5 + LanternChain.SWAY * LanternChain.LENGTH
	for spot in spots:
		# the heights of the spirit that can reach the lantern's, floating SPIRIT_GAP up and bobbing
		var hem := spot.y + SpiritRig.SPIRIT_GAP
		var lo := clampi(floori((box.position.y - hem - BOB) / 0.05), 0, profile.size())
		var hi := clampi(ceili((box.end.y - hem + BOB) / 0.05), 0, profile.size())
		var guest_r := 0.0
		for band in range(lo, hi):
			guest_r = maxf(guest_r, profile[band])
		if guest_r <= 0.0:
			continue
		var gap := Vector2(spot.x, spot.z).distance_to(axis) - guest_r - radius
		assert_gt(gap, 0.0, "%s clear of a guest at %s (%.3f)" % [label, spot, gap])

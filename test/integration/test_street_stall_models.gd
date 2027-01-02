# test/integration/test_street_stall_models.gd
extends GutTest

## Stalls with a model of their own (StreetModels.STALL_MODELS): the Unagi is built on the product
## baseline's node names, so StreetStall drives it as a product stall, and adds moving parts: its
## hanging eels swing from their hooks and its fan flaps when a guest is served. It has no steam.
## Every stall's roof follows its need, whatever body it borrows.

const StreetModels = preload("res://src/street3d/street_models.gd")
const StreetStall = preload("res://src/street3d/street_stall.gd")
const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const GuestArea = preload("res://src/street3d/guest_area.gd")

## Node names StreetStall needs on a product stall model.
const PRODUCT_NODES: Array[String] = ["LanternHook_L", "LanternHook_R", "Anchor_LightMain",
		"Anchor_LightHot", "Griddle_Full", "Griddle_Half", "Counter_Full", "Counter_Half"]


func _stall_def(id: String) -> StallDefinition:
	return ContentRegistry.get_definition("stalls", id) as StallDefinition


func _place(def: StallDefinition) -> StreetStall:
	var parent := Node3D.new()
	add_child_autofree(parent)
	return StreetStall.new(StreetModels.stall_model_scene(def), parent, EdoMaterials.new(),
			StreetModels.stall_spec(def), 0, 0, Vector3.ZERO)


func test_unagi_has_its_own_model_on_the_product_baseline():
	var unagi := _stall_def("unagi")
	assert_eq(StreetModels.stall_kind(unagi), "tofu", "the Unagi is driven as a product stall")
	assert_eq(StreetModels.stall_model_scene(unagi).resource_path, "res://assets/models/stall_unagi.glb")
	assert_gt(StreetModels.stall_spec(unagi)["coal_breath"], 0.0, "its charcoal glow breathes")


## Node names StreetStall needs on a service stall model.
const SERVICE_NODES: Array[String] = ["LanternHook_L", "LanternHook_R", "Anchor_LightMain", "Anchor_LightAccent",
		"Anchor_Guest", "Anchor_Markers"]


func test_ghost_stories_has_its_own_model_on_the_service_baseline():
	var def := _stall_def("ghost_stories")
	assert_eq(StreetModels.stall_kind(def), "theatre", "Ghost Stories is driven as a service stall")
	assert_eq(StreetModels.stall_model_scene(def).resource_path, "res://assets/models/stall_ghost.glb")
	var node := StreetModels.stall_model_scene(def).instantiate() as Node3D
	add_child_autofree(node)
	for part in SERVICE_NODES:
		assert_not_null(node.find_child(part), "Ghost Stories has %s" % part)
	assert_null(node.find_child("Roof_T1"), "the body carries no roof of its own")
	var stall := _place(def)
	assert_eq(stall.need, "joy", "it wears the Joy roof")
	for t in [1, 2, 3]:
		stall.set_tier(t)
		assert_eq((stall.root.find_child("Roof_T3", true, false) as Node3D).visible, t >= 3, "tier %d roof" % t)


func test_sumo_ring_has_its_own_model_on_the_service_baseline():
	var def := _stall_def("sumo_ring")
	assert_eq(StreetModels.stall_kind(def), "theatre", "the Sumo Ring is driven as a service stall")
	assert_eq(StreetModels.stall_model_scene(def).resource_path, "res://assets/models/stall_sumo.glb")
	var node := StreetModels.stall_model_scene(def).instantiate() as Node3D
	add_child_autofree(node)
	for part in SERVICE_NODES:
		assert_not_null(node.find_child(part), "the Sumo Ring has %s" % part)
	assert_null(node.find_child("Roof_T1"), "the body carries no roof of its own")
	var stall := _place(def)
	assert_eq(stall.need, "joy", "it wears the Joy roof")
	for t in [1, 2, 3]:
		stall.set_tier(t)
		assert_eq((stall.root.find_child("Roof_T3", true, false) as Node3D).visible, t >= 3, "tier %d roof" % t)


func test_barley_tea_has_its_own_model_on_the_product_baseline():
	var def := _stall_def("barley_tea")
	assert_eq(StreetModels.stall_kind(def), "tofu", "Barley Tea is driven as a product stall")
	assert_eq(StreetModels.stall_model_scene(def).resource_path, "res://assets/models/stall_barley.glb")
	var node := StreetModels.stall_model_scene(def).instantiate() as Node3D
	add_child_autofree(node)
	for part in PRODUCT_NODES + ["Anchor_Markers"]:
		assert_not_null(node.find_child(part), "Barley Tea has %s" % part)
	assert_not_null(node.find_child("Anchor_Steam_1"), "steam rises from the kettle's spout")
	assert_null(node.find_child("Anchor_Steam_2"), "one wisp, from the spout only")
	assert_eq(StreetModels.stall_spec(def)["steam"], "wisp", "its steam is one curling wisp")
	assert_eq(StreetModels.stall_spec(_stall_def("smelly_tofu"))["steam"], "puffs", "the tofu wok keeps its puffs")
	var stall := _place(def)
	assert_eq(stall.need, "food", "it wears the Food roof")
	for t in [1, 2, 3]:
		stall.set_tier(t)
		assert_eq((stall.root.find_child("Roof_T3", true, false) as Node3D).visible, t >= 3, "tier %d roof" % t)


func test_stone_stacking_has_its_own_model_on_the_service_baseline():
	var def := _stall_def("stone_stacking")
	assert_eq(StreetModels.stall_kind(def), "theatre", "Stone Stacking is driven as a service stall")
	assert_eq(StreetModels.stall_model_scene(def).resource_path, "res://assets/models/stall_stones.glb")
	var node := StreetModels.stall_model_scene(def).instantiate() as Node3D
	add_child_autofree(node)
	for part in SERVICE_NODES:
		assert_not_null(node.find_child(part), "Stone Stacking has %s" % part)
	assert_null(node.find_child("Roof_T1"), "the body carries no roof of its own")
	var stall := _place(def)
	assert_eq(stall.need, "joy", "it wears the Joy roof")
	for t in [1, 2, 3]:
		stall.set_tier(t)
		assert_eq((stall.root.find_child("Roof_T3", true, false) as Node3D).visible, t >= 3, "tier %d roof" % t)


## Hotpot's shared pot, an oval (build_stall_hotpot.py: HEARTH x / z, and POT rx / rz with the
## handles' reach added).
const HOTPOT_POT := Vector2(0.0, 0.62)
const HOTPOT_POT_R := Vector2(0.68, 0.4)


func test_hotpot_has_its_own_model_and_seats_any_crowd_behind_the_pot():
	var def := _stall_def("hotpot")
	assert_eq(StreetModels.stall_kind(def), "theatre", "Hotpot is driven as a service stall")
	assert_eq(StreetModels.stall_model_scene(def).resource_path, "res://assets/models/stall_hotpot.glb")
	var node := StreetModels.stall_model_scene(def).instantiate() as Node3D
	add_child_autofree(node)
	for part in SERVICE_NODES + ["GuestArea"]:
		assert_not_null(node.find_child(part), "Hotpot has %s" % part)
	var stall := _place(def)
	assert_eq(stall.need, "food", "it wears the Food roof")
	for t in [1, 2, 3]:
		stall.set_tier(t)
		assert_eq((stall.root.find_child("Roof_T3", true, false) as Node3D).visible, t >= 3, "tier %d roof" % t)
	var area := stall.guest_area
	assert_false(area.is_empty(), "the stall reads its guest area from the model")
	assert_gt(float(area["bow"]), 0.0, "the area curves round the pot")
	# far more guests than its 3 seats (rule-breakers): all behind the pot, none in it
	for n in [1, 3, 6, 12, 30]:
		for i in n:
			var p: Vector3 = GuestArea.place(area, i, n)["pos"]
			assert_lte(absf(p.x), float(area["hw"]) + 0.001, "%d guests: guest %d within the stall's width" % [n, i])
			var d := (Vector2(p.x, p.z) - HOTPOT_POT) / HOTPOT_POT_R
			assert_gt(d.length(), 1.0, "%d guests: guest %d stands clear of the pot" % [n, i])
			assert_lt(p.z, HOTPOT_POT.y, "%d guests: guest %d is behind the pot's middle" % [n, i])


func test_every_service_stall_marks_its_guest_line():
	# the shared baseline (Shadow Theatre, which every borrowing service stall uses) and each own model
	for id in ["shadow_puppets", "ghost_stories", "sumo_ring", "stone_stacking", "hotpot", "teahouse", "footbath"]:
		var def := _stall_def(id)
		assert_eq(StreetModels.stall_kind(def), "theatre", "%s is a service stall" % id)
		var node := StreetModels.stall_model_scene(def).instantiate() as Node3D
		add_child_autofree(node)
		assert_not_null(node.find_child("GuestArea"), "%s marks where its guests stand" % id)
		var stall := _place(def)
		assert_false(stall.guest_area.is_empty(), "%s reads its guest line" % id)


func test_a_service_model_without_an_area_gets_a_plain_line_at_its_guest_spot():
	var area := GuestArea.from_anchor(Vector3(0.4, 0.34, 0.42))
	assert_eq(area["centre"], Vector3(0.0, 0.34, 0.42), "across the stall's middle, at the guest spot's height and depth")
	assert_eq(area["bow"], 0.0, "straight")
	assert_eq(GuestArea.place(area, 0, 1)["pos"], Vector3(0.0, 0.34, 0.42), "one guest stands at the spot")


func test_teahouse_has_its_own_model_on_the_service_baseline():
	var def := _stall_def("teahouse")
	assert_eq(StreetModels.stall_model_scene(def).resource_path, "res://assets/models/stall_teahouse.glb")
	var node := StreetModels.stall_model_scene(def).instantiate() as Node3D
	add_child_autofree(node)
	for part in SERVICE_NODES + ["GuestArea"]:
		assert_not_null(node.find_child(part), "Teahouse has %s" % part)
	var stall := _place(def)
	assert_eq(stall.need, "joy", "it wears the Joy roof")
	for t in [1, 2, 3]:
		stall.set_tier(t)
		assert_eq((stall.root.find_child("Roof_T3", true, false) as Node3D).visible, t >= 3, "tier %d roof" % t)
	# its most guests (4 at T3) fit along the bench without overlapping
	var f := GuestArea.fit(stall.guest_area, 4)
	assert_almost_eq(float(f["step"]), GuestArea.PLACE_W * float(f["scale"]), 0.001, "4 guests sit side by side")


func test_footbath_has_its_own_model_with_guests_in_the_tub():
	var def := _stall_def("footbath")
	assert_eq(StreetModels.stall_model_scene(def).resource_path, "res://assets/models/stall_footbath.glb")
	var node := StreetModels.stall_model_scene(def).instantiate() as Node3D
	add_child_autofree(node)
	for part in SERVICE_NODES + ["GuestArea"]:
		assert_not_null(node.find_child(part), "Footbath has %s" % part)
	var stall := _place(def)
	assert_eq(stall.need, "joy", "it wears the Joy roof")
	for t in [1, 2, 3]:
		stall.set_tier(t)
		assert_eq((stall.root.find_child("Roof_T3", true, false) as Node3D).visible, t >= 3, "tier %d roof" % t)
	# its 2 guests stand side by side in the tub, clear of the spout at the right (x 0.68 and out)
	for i in 2:
		var p: Vector3 = GuestArea.place(stall.guest_area, i, 2)["pos"]
		var half := 0.5 * GuestArea.PLACE_W * GuestArea.size(2)
		assert_lt(p.x + half, 0.68, "guest %d stands clear of the spout" % i)


func test_oden_has_its_own_model_on_the_product_baseline():
	var def := _stall_def("oden")
	assert_eq(StreetModels.stall_kind(def), "tofu", "Oden is driven as a product stall")
	assert_eq(StreetModels.stall_model_scene(def).resource_path, "res://assets/models/stall_oden.glb")
	assert_eq(StreetModels.stall_spec(def)["steam"], "wisp", "one soft curl of steam over the pot")
	var node := StreetModels.stall_model_scene(def).instantiate() as Node3D
	add_child_autofree(node)
	for part in PRODUCT_NODES + ["Anchor_Markers", "Anchor_Steam_1"]:
		assert_not_null(node.find_child(part), "Oden has %s" % part)
	var stall := _place(def)
	assert_eq(stall.need, "food", "it wears the Food roof")


func test_other_stalls_keep_their_baseline():
	for id in ["roasted_chestnuts", "paper_boats"]:
		var def := _stall_def(id)
		assert_not_null(def, "%s exists" % id)
		var baseline := StreetModels.stall_scene(StreetModels.stall_kind(def))
		assert_eq(StreetModels.stall_model_scene(def), baseline, "%s uses its operation model's baseline" % id)
		assert_eq(StreetModels.stall_spec(def)["coal_breath"], 0.0, "%s has steady coals" % id)


func test_unagi_model_has_the_product_nodes_and_its_moving_parts():
	var node := StreetModels.stall_model_scene(_stall_def("unagi")).instantiate() as Node3D
	add_child_autofree(node)
	for part in PRODUCT_NODES:
		assert_not_null(node.find_child(part), "the Unagi has %s" % part)
	for i in 4:
		assert_not_null(node.find_child("Sway_%d" % (i + 1)), "eel %d hangs from its own pivot" % (i + 1))
	assert_not_null(node.find_child("ServeFan"), "the fan has its own pivot")
	assert_null(node.find_child("Anchor_Steam_1"), "the Unagi has no steam")


func test_unagi_eels_swing_and_its_fan_flaps_on_a_serve():
	var stall := _place(_stall_def("unagi"))
	assert_true(stall.steam_anchors.is_empty(), "no steam anchors, so the view makes no steam")
	assert_true(stall.has_serve_motion(), "a serve shows on the Unagi")
	var eel := stall.root.find_child("Sway_1") as Node3D
	stall.update(1.0, 0.0, 1.0)
	var at_one := eel.basis
	stall.update(2.5, 0.0, 1.0)
	assert_false(eel.basis.is_equal_approx(at_one), "the eel swings over time")
	assert_lt(eel.basis.get_euler().length(), 0.05, "a limp swing, not a swim")
	var fan := stall.root.find_child("ServeFan") as Node3D
	var rest := fan.basis
	stall.serve(10.0)
	stall.update(10.1, 0.0, 1.0)
	assert_false(fan.basis.is_equal_approx(rest), "the fan flaps just after a serve")
	stall.update(10.0 + StreetStall.SERVE_TIME + 0.1, 0.0, 1.0)
	assert_true(fan.basis.is_equal_approx(rest), "and comes back to rest")


func test_baseline_product_stall_keeps_its_steam_and_no_serve_motion():
	var stall := _place(_stall_def("roasted_chestnuts"))
	assert_eq(stall.steam_anchors.size(), 3, "the Smelly Tofu baseline keeps its three steam anchors")
	assert_false(stall.has_serve_motion(), "it has no fan to flap")


# ---------------------------------------------------------------- roofs by need

func _roof_of(stall: StreetStall) -> String:
	var roof := stall.root.get_node("Roof") as Node3D
	return roof.scene_file_path


func test_the_roof_follows_the_need_not_the_body():
	var cases := {"hotpot": "food", "paper_offerings": "any", "smelly_tofu": "food", "unagi": "food",
		"shadow_puppets": "joy", "sumo_ring": "joy"}
	for id: String in cases:
		var stall := _place(_stall_def(id))
		assert_eq(stall.need, cases[id], "%s shows its need on the roof" % id)
		var want := StreetModels.stall_roof_scene(cases[id]).resource_path
		assert_eq(_roof_of(stall), want, "%s wears the %s roof" % [id, cases[id]])
		assert_eq(stall.root.find_children("Roof_T1", "", true, false).size(), 1, "%s has one roof" % id)
	assert_eq(StreetModels.stall_kind(_stall_def("hotpot")), "theatre", "Hotpot still borrows the service body")


func test_every_stall_in_the_data_gets_a_roof_for_its_need():
	for base: BaseDefinition in ContentRegistry.get_all_of_type("stalls"):
		var def := base as StallDefinition
		assert_true(StreetModels.STALL_ROOFS.has(StreetModels.stall_spec(def)["need"]), "%s has a roof for its need" % def.id)


func test_a_changed_need_swaps_the_roof_and_keeps_the_tier():
	var stall := _place(_stall_def("silk_market"))
	stall.set_tier(3)
	stall.set_need("food")
	assert_eq(_roof_of(stall), StreetModels.stall_roof_scene("food").resource_path, "the roof turns Food")
	assert_eq(stall.root.find_children("Roof_T1", "", true, false).size(), 1, "the old roof is gone")
	assert_true((stall.root.find_child("Roof_T3", true, false) as Node3D).visible, "the new roof keeps tier 3")


func test_roof_models_have_three_tiers():
	for need: String in StreetModels.STALL_ROOFS:
		var roof := StreetModels.stall_roof_scene(need).instantiate() as Node3D
		add_child_autofree(roof)
		for t in ["Roof_T1", "Roof_T2", "Roof_T3"]:
			assert_not_null(roof.find_child(t), "the %s roof has %s" % [need, t])


# ---------------------------------------------------------------- lighting

func test_a_stall_is_lit_while_a_guest_can_use_it_and_dim_when_not():
	var theatre := _place(_stall_def("shadow_puppets"))
	theatre.set_state(1, 0.0, Vector3(0, 2, 0.0), 0, false, true)
	var empty: float = theatre.levels["screen"]
	theatre.set_state(1, 0.5, Vector3(1, 2, 0.0), 0, true, true)
	assert_eq(theatre.levels["screen"], empty, "empty and part full are lit the same")
	assert_eq(theatre.levels["closed"], 0.0, "an open stall isn't closed")
	theatre.set_state(1, 1.0, Vector3(2, 2, 0.0), 0, true, false)
	assert_lt(theatre.levels["screen"], empty, "a full service stall dims")
	assert_eq(theatre.levels["closed"], 1.0, "and darkens its screen and panels")
	assert_eq(theatre.levels["screen"], StreetStall.CLOSED_LEVEL + EdoMaterials.TIER_BOOST[1] * 0.6,
			"to the shared dark level")
	var tofu := _place(_stall_def("smelly_tofu"))
	tofu.set_state(1, 0.25, Vector3(1, 4, 0.0), 0, false, true)
	var last_piece: float = tofu.levels["tofu_interior"]
	tofu.set_state(1, 0.0, Vector3(0, 4, 0.5), 0, false, false)
	assert_lt(tofu.levels["tofu_interior"], last_piece - 0.4, "out of stock is clearly dimmer than one piece left")
	assert_eq(tofu.levels["closed"], 1.0, "an empty product stall darkens like a full service stall")


func test_the_view_calls_a_stall_usable_by_its_stock_and_free_places():
	var tofu := StallInstance.new(_stall_def("smelly_tofu"))
	tofu.current_stock = 0
	assert_false(Street3DView._stall_usable(tofu), "out of stock")
	tofu.current_stock = 1
	assert_true(Street3DView._stall_usable(tofu), "one piece left")
	var theatre := StallInstance.new(_stall_def("shadow_puppets"))
	assert_true(Street3DView._stall_usable(theatre), "empty")
	for i in theatre.get_capacity():
		theatre.current_occupants.append(GuestInstance.new())
	assert_false(Street3DView._stall_usable(theatre), "full")
	theatre.current_occupants.pop_back()
	assert_true(Street3DView._stall_usable(theatre), "a place free")
	var sumo := StallInstance.new(_stall_def("sumo_ring"))
	sumo.bulk_phase = StallInstance.BulkPhase.SERVING
	assert_false(Street3DView._stall_usable(sumo), "a crowd stall mid-show")


# ---------------------------------------------------------------- slot markers

const StallMarkers = preload("res://src/street3d/stall_markers.gd")


func test_markers_count_the_stock_against_the_usual_amount():
	var one := StallMarkers.layout(1, 1)
	assert_eq(one["gold"], 0)
	assert_eq(one["units"], [StallMarkers.LIT] as Array[float], "1 of 1 shows one lit lens, not five")
	var three_of_four := StallMarkers.layout(3, 4)
	assert_eq(three_of_four["units"], [StallMarkers.LIT, StallMarkers.LIT, StallMarkers.LIT, StallMarkers.DARK]
			as Array[float], "3 of 4: three lit and one empty place")
	assert_eq(StallMarkers.layout(0, 2)["units"], [StallMarkers.DARK, StallMarkers.DARK] as Array[float])


func test_markers_past_five_use_gold_beads_for_fives():
	# gold beads come first in the one row
	var seven := StallMarkers.layout(7, 1)
	assert_eq(seven["gold"], 1, "7 is one gold bead for 5")
	assert_eq(seven["units"], [StallMarkers.LIT, StallMarkers.LIT] as Array[float], "and two lit lenses")
	var ten := StallMarkers.layout(10, 4)
	assert_eq(ten["gold"], 2)
	assert_true(ten["units"].is_empty(), "10 is two gold beads and nothing more")
	assert_eq(StallMarkers.layout(5, 5)["gold"], 0, "exactly 5 still shows five lenses")
	var nineteen := StallMarkers.layout(19, 4)
	assert_eq(nineteen["gold"], 3, "19 is three gold beads")
	assert_eq(nineteen["units"].size(), 4, "and four lenses")
	for n in StallMarkers.MAX_EXACT + 1:
		var l := StallMarkers.layout(n, 4)
		var shown: int = l["gold"] * 5 + l["units"].count(StallMarkers.LIT)
		assert_eq(shown, n, "%d shows exactly" % n)
		assert_lte(l["gold"] + l["units"].size(), StallMarkers.ROW, "%d fits the one row" % n)
	for n in [StallMarkers.MAX_EXACT + 1, 25, 40, 999]:
		var more := StallMarkers.layout(n, 1)
		assert_eq(more["gold"], StallMarkers.ROW, "%d: a full row of gold means more than 23" % n)
		assert_true(more["units"].is_empty())


func test_markers_refill_dimly_while_restocking():
	var waiting := StallMarkers.layout(0, 4, 0.5)
	assert_eq(waiting["units"], [StallMarkers.DIM, StallMarkers.DIM, StallMarkers.DARK, StallMarkers.DARK]
			as Array[float], "half way to its restock, half its places glow dimly")
	assert_eq(StallMarkers.layout(0, 4, 0.0)["units"].count(StallMarkers.DIM), 0, "just emptied: all dark")
	assert_eq(StallMarkers.layout(2, 4, 0.5)["units"].count(StallMarkers.DIM), 0, "only an empty stall refills")


func test_stall_draws_the_shared_markers_in_place_of_its_own_pips():
	var stall := _place(_stall_def("barley_tea"))
	assert_false((stall.root.find_child("Pips") as Node3D).visible, "the model's own lenses are hidden")
	assert_false((stall.root.find_child("PipHousing") as Node3D).visible, "and its pip bar")
	var markers := stall.root.find_child("Markers", true, false) as MeshInstance3D
	assert_not_null(markers, "the shared markers sit at Anchor_Markers")
	stall.set_state(1, 1.0, Vector3(3, 4, 0.0), 0, false, true)
	var four := markers.mesh
	assert_not_null(four)
	stall.set_state(1, 1.0, Vector3(7, 4, 0.0), 0, false, true)
	assert_ne(markers.mesh, four, "the markers rebuild when the count changes")
	assert_true(stall.has_stock())
	stall.set_state(1, 0.0, Vector3(0, 4, 0.0), 0, false, false)
	assert_false(stall.has_stock())

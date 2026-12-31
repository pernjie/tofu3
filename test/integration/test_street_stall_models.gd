# test/integration/test_street_stall_models.gd
extends GutTest

## Stalls with a model of their own (StreetModels.STALL_MODELS): the Unagi is built on the product
## baseline's node names, so StreetStall drives it as a product stall, and adds moving parts: its
## hanging eels swing from their hooks and its fan flaps when a guest is served. It has no steam.

const StreetModels = preload("res://src/street3d/street_models.gd")
const StreetStall = preload("res://src/street3d/street_stall.gd")
const EdoMaterials = preload("res://src/street3d/edo_materials.gd")

## Node names StreetStall needs on a product stall model.
const PRODUCT_NODES: Array[String] = ["LanternHook_L", "LanternHook_R", "Roof_T2", "Roof_T3", "Anchor_LightMain",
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


func test_other_stalls_keep_their_baseline():
	for id in ["barley_tea", "stone_stacking"]:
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
	var stall := _place(_stall_def("barley_tea"))
	assert_eq(stall.steam_anchors.size(), 3, "the Smelly Tofu baseline keeps its three steam anchors")
	assert_false(stall.has_serve_motion(), "it has no fan to flap")

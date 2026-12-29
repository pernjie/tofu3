# test/integration/test_beast_rig.gd
extends GutTest

## Midnight parade beasts (tools/blender/build_beast.py): the Tanuki and the Nine-Tailed Fox get
## their own glowing paper bodies, driven by BeastRig. A beast walks side-on along its path with a
## trot that keeps pace with the ground, mirrored when it walks the other way so its face stays
## toward the camera.

const BeastRig = preload("res://src/street3d/beast_rig.gd")
const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const StreetModels = preload("res://src/street3d/street_models.gd")
const StreetGuest = preload("res://src/street3d/street_guest.gd")


func _make_tanuki():
	return _make_beast("tanuki")


func _make_beast(id: String):
	var parent := Node3D.new()
	add_child_autofree(parent)
	return StreetGuest.new(GuestInstance.new(ContentRegistry.guests[id]), parent, EdoMaterials.new(), 0.0)


func test_only_beasts_with_a_model_use_a_beast_body():
	assert_not_null(StreetModels.beast_scene("tanuki"), "the Tanuki has its own beast body")
	assert_null(StreetModels.beast_scene("samurai"), "guests keep the guest body")
	assert_not_null(StreetModels.beast_scene("nine_tailed_fox"), "so has the Nine-Tailed Fox")
	var baku := ContentRegistry.guests["baku"] as GuestDefinition
	assert_eq(StreetModels.guest_scene(baku), StreetModels.SPIRIT, "a beast without a model yet keeps the guest body")
	assert_eq(StreetModels.guest_look(ContentRegistry.guests["tanuki"])["scale"], 1.0, "the beast body is built to size")


func test_street_guest_builds_the_tanuki_on_its_beast_body():
	var entity = _make_tanuki()
	assert_true(entity.is_beast, "the Tanuki is a parade beast")
	assert_true(entity.spirit is BeastRig, "driven by the beast rig")
	assert_null(entity.prop_material, "a beast carries no props")
	var rig = entity.spirit
	assert_eq((rig.node.find_child("Body", true, false) as MeshInstance3D).material_override, rig.paper,
			"the body wears the paper lantern material")
	assert_eq(rig.paper.next_pass, rig.ink, "with its ink outline as the second pass")
	assert_eq(rig.ink.shader.resource_path, "res://assets/shaders/edo_outline.gdshader", "in the guests' own ink")
	assert_eq(rig.ink.get_shader_parameter("outline_mode"), 3, "in its beast mode, bent by the walk")
	assert_not_null(rig.lamp, "a small lamp inside lights the street around it")
	assert_almost_eq(rig.paper.get_shader_parameter("tail_root").y, 0.57, 0.02, "the rig pivots come from the glb")
	entity.update(0.5)
	assert_between(entity.head_world().y, 0.6, 1.2, "picking and feedback sit at its head")


func test_tanuki_walks_side_on_and_trots_in_step_with_the_ground():
	var entity = _make_tanuki()
	var rig = entity.spirit
	var path := PackedVector3Array([Vector3.ZERO, Vector3(-3.0, 0.0, 0.0)])
	var anim: MethodAnimation = entity.walk_animation(entity.node, path, 1.0)
	anim.start.call()
	for i in 9:
		anim.step.call(0.1 * (i + 1))
		entity.update(0.05 * (i + 1))
	assert_almost_eq(wrapf(entity.yaw, -PI, PI), -PI / 2.0, 0.1, "walking left it faces straight along the path, side-on")
	assert_gt(entity.node.scale.x, 0.0, "walking left it is not mirrored")
	assert_gt(rig.paper.get_shader_parameter("walk"), 0.5, "its legs are walking")
	assert_ne(rig.paper.get_shader_parameter("stride_phase"), 0.0, "the trot advances as it covers ground")
	assert_eq(rig.paper.get_shader_parameter("stride_phase"), rig.ink.get_shader_parameter("stride_phase"),
			"the outline bends with the body")
	var back_path := PackedVector3Array([Vector3.ZERO, Vector3.RIGHT * 3.0])
	var back: MethodAnimation = entity.walk_animation(entity.node, back_path, 1.0)
	back.start.call()
	for i in 19:
		back.step.call(0.05 * (i + 1))
		entity.update(1.0 + 0.05 * (i + 1))
	assert_almost_eq(wrapf(entity.yaw, -PI, PI), PI / 2.0, 0.1, "walking right it faces the other way along the path")
	assert_lt(entity.node.scale.x, 0.0, "and is mirrored so its face stays toward the camera")
	back.step.call(1.0)
	back.finish.call()
	assert_almost_eq(absf(wrapf(entity.yaw, -PI, PI)), PI / 2.0, 0.01, "at rest it stays side-on")


func test_beast_yaw_is_side_on_on_walkways_and_away_on_stairs():
	assert_almost_eq(StreetGuest.beast_yaw(Vector3(1, 0, 0.2), 0.0), PI / 2.0, 1e-4)
	assert_almost_eq(StreetGuest.beast_yaw(Vector3(-1, 0, 0), 0.0), -PI / 2.0, 1e-4)
	assert_almost_eq(StreetGuest.beast_yaw(Vector3(0, 0, -1), 0.0), PI, 1e-4, "climbing, it faces away")


func test_the_fox_fans_nine_tails_that_ripple_one_after_another():
	var entity = _make_beast("nine_tailed_fox")
	assert_true(entity.spirit is BeastRig, "the fox is driven by the beast rig")
	var rig = entity.spirit
	assert_almost_eq(rig.paper.get_shader_parameter("tail_lift"), 0.13, 0.001, "its tail motion comes from the glb")
	assert_almost_eq(rig.ink.get_shader_parameter("tail_sway"), 0.1, 0.001, "and the outline moves with it")
	var mesh := (rig.node.find_child("Body", true, false) as MeshInstance3D).mesh
	var uv2: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var lags := {}
	for v in uv2:
		lags[snappedf(v.x, 0.01)] = true
	assert_eq(lags.size(), 9, "each of the nine tails carries its own place in the fan (UV2)")
	assert_gt(StreetModels.beast_length("nine_tailed_fox"), StreetModels.beast_length("tanuki"),
			"its fan makes it a little longer, so it gets more room on a crowded tile")
	assert_almost_eq(StreetModels.beast_length("tanuki"), 1.35, 0.05, "the Tanuki's room is its own length")
	assert_eq(StreetModels.beast_length("samurai"), 0.0, "guests have no beast length")
	var tanuki = _make_tanuki().spirit
	assert_almost_eq(tanuki.paper.get_shader_parameter("tail_sway"), 0.34, 0.001, "the Tanuki keeps its own swing")

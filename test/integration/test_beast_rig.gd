# test/integration/test_beast_rig.gd
extends GutTest

## Midnight parade beasts (tools/blender/build_beast.py): the Tanuki gets its own glowing paper
## body, driven by BeastRig; it walks side-on along its path with a trot that keeps pace with the
## ground, mirrored when it walks the other way so its face stays toward the camera.

const BeastRig = preload("res://src/street3d/beast_rig.gd")
const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const StreetModels = preload("res://src/street3d/street_models.gd")
const StreetGuest = preload("res://src/street3d/street_guest.gd")


func _make_tanuki():
	var parent := Node3D.new()
	add_child_autofree(parent)
	return StreetGuest.new(GuestInstance.new(ContentRegistry.guests["tanuki"]), parent, EdoMaterials.new(), 0.0)


func test_only_beasts_with_a_model_use_a_beast_body():
	assert_not_null(StreetModels.beast_scene("tanuki"), "the Tanuki has its own beast body")
	assert_null(StreetModels.beast_scene("samurai"), "guests keep the guest body")
	var fox := ContentRegistry.guests["nine_tailed_fox"] as GuestDefinition
	assert_eq(StreetModels.guest_scene(fox), StreetModels.SPIRIT, "a beast without a model yet keeps the guest body")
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
	assert_ne(rig.paper.get_shader_parameter("phase"), 0.0, "the trot advances as it covers ground")
	assert_eq(rig.paper.get_shader_parameter("phase"), rig.ink.get_shader_parameter("phase"),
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

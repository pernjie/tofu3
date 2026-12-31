# test/integration/test_beast_rig.gd
extends GutTest

## Midnight parade beasts (tools/blender/build_beast.py): the Tanuki, the Nine-Tailed Fox and the
## Qilin get their own glowing paper bodies, driven by BeastRig. A beast walks side-on along its
## path with a trot that keeps pace with the ground, mirrored when it walks the other way so its
## face stays toward the camera.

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
	assert_not_null(StreetModels.beast_scene("qilin"), "and the Qilin")
	assert_not_null(StreetModels.beast_scene("baku"), "and the Baku")
	assert_not_null(StreetModels.beast_scene("hanzaki"), "and the Hanzaki")
	assert_not_null(StreetModels.beast_scene("akashita"), "and the Akashita")
	assert_not_null(StreetModels.beast_scene("kappa"), "and the Kappa")
	for id: String in ContentRegistry.guests:
		var def := ContentRegistry.guests[id] as GuestDefinition
		if def.is_mythical_beast:
			assert_ne(StreetModels.guest_scene(def), StreetModels.SPIRIT, "every beast has its own body: %s" % id)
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
	assert_almost_eq(rig.paper.get_shader_parameter("tail_lift"), 0.05, 0.001, "its tail motion comes from the glb")
	assert_almost_eq(rig.ink.get_shader_parameter("tail_sway"), 0.08, 0.001, "and the outline moves with it")
	assert_almost_eq(rig.paper.get_shader_parameter("tail_flutter"), 0.06, 0.001, "each tail sways in the fan on its own")
	var mesh := (rig.node.find_child("Body", true, false) as MeshInstance3D).mesh
	var arrays := mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var lags := {}
	for i in uv.size():
		if roundi(uv[i].x * 8.0) == 5:  # tail vertices
			lags[snappedf(uv2[i].x, 0.01)] = true
	assert_eq(lags.size(), 9, "each of the nine tails carries its own place in the fan (UV2)")
	assert_gt(StreetModels.beast_length("nine_tailed_fox"), StreetModels.beast_length("tanuki"),
			"its fan makes it a little longer, so it gets more room on a crowded tile")
	assert_almost_eq(StreetModels.beast_length("tanuki"), 1.55, 0.05, "the Tanuki's room covers its longer end either way")
	assert_eq(StreetModels.beast_length("samurai"), 0.0, "guests have no beast length")
	var tanuki = _make_tanuki().spirit
	assert_almost_eq(tanuki.paper.get_shader_parameter("tail_sway"), 0.34, 0.001, "the Tanuki keeps its own swing")


func test_beasts_have_guest_eyes_that_blink_glance_and_turn_happy():
	for id in ["tanuki", "nine_tailed_fox", "qilin", "baku", "hanzaki"]:
		var rig = _make_beast(id).spirit
		assert_not_null(rig.eyes, "%s has open eyes" % id)
		assert_not_null(rig.happy_eyes, "%s has happy eyes" % id)
		assert_true(rig.eyes.visible and not rig.happy_eyes.visible, "%s starts with its eyes open" % id)
	var entity = _make_tanuki()
	var rig = entity.spirit
	entity.set_happy(0.0)
	entity.update(0.1)
	entity.update(0.5)
	assert_false(rig.eyes.visible, "a pleased beast closes its eyes")
	assert_true(rig.happy_eyes.visible, "and shows the happy arcs in their place")
	assert_gt(rig.paper.get_shader_parameter("glance"), 0.0, "and turns its face to the camera")
	assert_eq(rig.ink.get_shader_parameter("glance"), rig.paper.get_shader_parameter("glance"),
			"the outline turns with it")


func test_the_qilin_mane_is_one_piece_that_flickers_and_turns_with_the_neck():
	var rig = _make_beast("qilin").spirit
	var mesh := (rig.node.find_child("Body", true, false) as MeshInstance3D).mesh
	var arrays := mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var mane := 0
	var tips := 0
	var turning := 0
	for i in uv.size():
		if roundi(uv[i].x * 8.0) == 7:
			mane += 1
			if uv2[i].y > 0.5:
				tips += 1
			if uv[i].y > 0.5:
				turning += 1
	assert_gt(mane, 500, "the mane is its own part")
	assert_gt(tips, 50, "its flame tips flicker")
	assert_gt(turning, 50, "and its top turns with the head")
	assert_lt(turning, mane, "while its base stays with the neck")


func test_the_baku_trunk_curls_and_lifts_to_sniff_when_happy():
	var entity = _make_beast("baku")
	var rig = entity.spirit
	assert_almost_eq(rig.paper.get_shader_parameter("trunk_root").z, 0.61, 0.05, "its trunk pivot comes from the glb")
	var mesh := (rig.node.find_child("Body", true, false) as MeshInstance3D).mesh
	var arrays := mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var trunk := 0
	for i in uv.size():
		if roundi(uv[i].x * 8.0) == 8:
			trunk += 1
	assert_gt(trunk, 200, "the trunk is its own part")
	entity.set_happy(0.0)
	for k in 6:
		entity.update(0.1 * k)
	assert_gt(rig.paper.get_shader_parameter("sniff"), 0.5, "a pleased Baku lifts its trunk to sniff")


func test_the_hanzaki_wriggles_its_whole_hunched_body():
	var rig = _make_beast("hanzaki").spirit
	assert_almost_eq(rig.paper.get_shader_parameter("wriggle"), 0.035, 0.001, "its body wriggles as it walks")
	assert_almost_eq(rig.ink.get_shader_parameter("wriggle"), 0.035, 0.001, "and its outline wriggles with it")
	assert_almost_eq(rig.paper.get_shader_parameter("wriggle_up"), 0.35, 0.001,
		"the wave runs up its leaning body as well as along it")
	var other = _make_tanuki().spirit.paper.get_shader_parameter("wriggle")
	assert_true(other == null or is_zero_approx(float(other)), "other beasts don't (the shader's default is 0)")
	assert_not_null(rig.node.find_child("Markings", true, false), "its grin, nostrils and soft round spots")



func test_the_akashita_floats_and_its_cloud_billows():
	var rig = _make_beast("akashita").spirit
	assert_almost_eq(rig.paper.get_shader_parameter("hover"), 1.0, 0.001, "it floats instead of walking")
	assert_almost_eq(rig.ink.get_shader_parameter("hover"), 1.0, 0.001, "and its outline floats with it")
	assert_eq(rig.paper.get_shader_parameter("puff_count"), 14, "each billow of its cloud")
	assert_eq(rig.ink.get_shader_parameter("puff_count"), 14, "billows its outline with it")
	var puffs: Array = rig.paper.get_shader_parameter("puffs")
	assert_gt(puffs[0].w, 0.1, "the billows come from the glb, with their size")
	var other = _make_tanuki().spirit.paper.get_shader_parameter("hover")
	assert_true(other == null or is_zero_approx(float(other)), "other beasts walk (the shader's default is 0)")
	assert_not_null(rig.node.find_child("Markings", true, false), "its open mouth and gold horns")
	assert_almost_eq(rig.paper.get_shader_parameter("trunk_root").y, 0.61, 0.02,
			"its tongue flaps from its mouth, rigged like a trunk")


func test_the_kappa_waddles_and_bows_spilling_its_dish_when_it_meets_a_guest():
	var entity = _make_beast("kappa")
	var rig = entity.spirit
	assert_true(rig.bows, "the Kappa bows")
	assert_false(_make_tanuki().spirit.bows, "other beasts don't")
	assert_almost_eq(rig.paper.get_shader_parameter("waddle"), 0.1, 0.001, "it waddles")
	assert_almost_eq(rig.paper.get_shader_parameter("stride_swing"), 0.5, 0.001, "in short flat steps")
	assert_not_null(rig.node.find_child("Markings", true, false), "its shell, beak, saucer and hair")
	entity.update(0.0)
	assert_eq(rig.paper.get_shader_parameter("bow"), 0.0, "standing up straight before it meets anyone")
	entity.set_happy(0.1)
	var deepest := 0.0
	var spilled := 0.0
	for i in 20:
		entity.update(0.1 + 0.1 * i)
		deepest = maxf(deepest, float(rig.paper.get_shader_parameter("bow")))
		spilled = maxf(spilled, float(rig.ink.get_shader_parameter("splash")))
	assert_gt(deepest, 0.9, "meeting a guest, it bows deeply")
	assert_gt(spilled, 0.5, "and the water spills from its dish")
	assert_eq(rig.paper.get_shader_parameter("bow"), 0.0, "then stands back up")

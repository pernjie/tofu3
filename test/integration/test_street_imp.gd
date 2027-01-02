# test/integration/test_street_imp.gd
extends GutTest

## The Imp on the 3D street (StreetImp), headless: one shared model (imp_base.glb) whose colour and
## prop (StreetModels.IMP_PROPS) come from the Imp's data; it floats above its stall's roof
## (StreetStall.roof_top, read from the stall's visible meshes) on every stall model, roof and tier,
## clear of the roof tiers and lanterns; and its moods follow its stall and the view's events (idle,
## sly, calling, smug, sulky), shown by transforms and by which face shells are visible.

const StreetModels = preload("res://src/street3d/street_models.gd")
const StreetStall = preload("res://src/street3d/street_stall.gd")
const StreetImp = preload("res://src/street3d/street_imp.gd")
const EdoMaterials = preload("res://src/street3d/edo_materials.gd")

## A time in the idle part of the sly-look cycle for an Imp with phase 0.
const IDLE_T: float = 3.0


var _mats: EdoMaterials


func before_each():
	_mats = EdoMaterials.new()


func _stall(scene: PackedScene, kind: String, need: String) -> StreetStall:
	var parent := Node3D.new()
	add_child_autofree(parent)
	return StreetStall.new(scene, parent, _mats, {"kind": kind, "need": need}, 0, 0, Vector3.ZERO)


func _imp(stall: StreetStall, index: int = 0, count: int = 1) -> StreetImp:
	var imp := StreetImp.new(stall, _mats, Color("#f2a93b"), "pellet_drum", index, count, 0.0)
	stall.root.add_child(imp)
	return imp


## Every stall body (baselines and stalls with their own model) with its kind.
func _bodies() -> Array:
	var out: Array = []
	for kind: String in StreetModels.STALL_SCENES:
		out.append([StreetModels.STALL_SCENES[kind], kind])
	for id: String in StreetModels.STALL_MODELS:
		out.append([StreetModels.STALL_MODELS[id]["scene"], StreetModels.STALL_MODELS[id]["kind"]])
	return out


## The top of a node's meshes, local to the stall root (independent of roof_top's walk).
func _mesh_top(node: Node3D, root: Node3D) -> float:
	var top := -INF
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		var xform := root.global_transform.affine_inverse() * mi.global_transform
		top = maxf(top, (xform * mi.get_aabb()).end.y)
	return top


func _lowest_point(imp: StreetImp) -> float:
	return imp.position.y - imp.bottom - StreetImp.BOB_HEIGHT


## The face shells showing, by name.
func _shown(imp: StreetImp) -> Array[String]:
	var out: Array[String] = []
	for node in imp.find_child("Face", true, false).find_children("*", "MeshInstance3D", true, false):
		if (node as Node3D).is_visible_in_tree():
			out.append(String(node.name))
	return out


func test_every_imp_names_a_prop_with_a_model():
	var imps := ContentRegistry.get_all_of_type("imps")
	assert_gt(imps.size(), 0)
	for def: ImpDefinition in imps:
		if not def.prop.is_empty():
			assert_true(StreetModels.IMP_PROPS.has(def.prop), "%s holds a prop with a model (%s)" % [def.id, def.prop])
	var usher := ContentRegistry.get_definition("imps", "usher") as ImpDefinition
	assert_eq(usher.prop, "", "the Usher has no prop yet: empty-handed")
	assert_eq(usher.body_color, Color("#d8643a"), "in its own body colour")


func test_the_usher_floats_empty_handed():
	var def := ContentRegistry.get_definition("imps", "usher") as ImpDefinition
	var stall := _stall(StreetModels.PRODUCT_STALL, "tofu", "food")
	var imp := StreetImp.new(stall, _mats, def.body_color, def.prop, 0, 1, 0.0)
	stall.root.add_child(imp)
	imp.update(IDLE_T, PackedVector3Array())
	assert_null(imp.find_child("Prop", true, false), "no prop in its hand")
	var body := imp.find_child("Body", true, false) as MeshInstance3D
	assert_eq((body.material_override as ShaderMaterial).get_shader_parameter("col_mid"), def.body_color)


func test_every_prop_model_has_its_moving_parts():
	for id: String in StreetModels.IMP_PROPS:
		var prop := (StreetModels.IMP_PROPS[id] as PackedScene).instantiate()
		var spin := prop.find_child("Spin", true, false)
		assert_not_null(spin, "%s twirls about its Spin node" % id)
		prop.free()


func test_the_body_colour_tints_the_model():
	var stall := _stall(StreetModels.PRODUCT_STALL, "tofu", "food")
	var imp := _imp(stall)
	var body := imp.find_child("Body", true, false) as MeshInstance3D
	var mat := body.material_override as ShaderMaterial
	assert_eq(mat.get_shader_parameter("col_mid"), Color("#f2a93b"), "the body wears its colour")
	assert_eq(mat.get_shader_parameter("toon_mode"), EdoMaterials.TOON_SPIRIT, "in the guests' finish")
	assert_false(mat.get_shader_parameter("spirit_body"), "without the cloak billow")
	for part: String in ["Horns", "Arm_R", "Arm_L"]:
		assert_eq((imp.find_child(part, true, false) as MeshInstance3D).material_override, mat, "%s too" % part)
	var eye := imp.find_child("Eye_R", true, false) as MeshInstance3D
	assert_eq((eye.material_override as ShaderMaterial).get_shader_parameter("toon_mode"), EdoMaterials.TOON_INK,
			"the face is flat ink")
	assert_not_null(imp.find_child("Prop", true, false), "holding its prop")


func test_an_imp_without_a_visual_block_gets_the_default_look():
	var def := ImpDefinition.from_dict({"id": "plain", "card_type": "imp", "status": "plain"})
	assert_eq(def.body_color, ImpDefinition.DEFAULT_BODY_COLOR)
	assert_eq(def.prop, "", "empty-handed")
	var stall := _stall(StreetModels.PRODUCT_STALL, "tofu", "food")
	var imp := StreetImp.new(stall, _mats, def.body_color, def.prop, 0, 1, 0.0)
	stall.root.add_child(imp)
	imp.update(IDLE_T, PackedVector3Array())
	assert_null(imp.find_child("Prop", true, false), "no prop")


func test_it_floats_above_the_roof_of_every_stall_model_roof_and_tier():
	for body: Array in _bodies():
		for need: String in StreetModels.STALL_ROOFS:
			var stall := _stall(body[0], body[1], need)
			var imp := _imp(stall)
			var last_top := -INF
			for tier in [1, 2, 3]:
				stall.set_tier(tier)
				var label := "%s, %s roof, tier %d" % [(body[0] as PackedScene).resource_path.get_file(), need, tier]
				var top := stall.roof_top()
				var roof_tier := stall.root.find_child("Roof_T%d" % tier, true, false) as Node3D
				assert_almost_eq(top.y, maxf(_mesh_top(roof_tier, stall.root), top.y), 0.001,
						"%s: the top is at least the shown roof tier's" % label)
				assert_gt(top.y, _mesh_top(stall.root.get_child(0), stall.root), "%s: the roof is above the body" % label)
				assert_gt(top.y, last_top, "%s: a higher tier raises the top" % label)
				last_top = top.y
				for t in 60:
					imp.update(IDLE_T + t * 0.1, PackedVector3Array())
				assert_gt(_lowest_point(imp), top.y + 0.05, "%s: the Imp floats clear of the roof" % label)
				assert_lt(_lowest_point(imp), top.y + 0.4, "%s: but just above it" % label)
				for hook: String in ["LanternHook_L", "LanternHook_R"]:
					assert_gt(_lowest_point(imp), (stall.root.find_child(hook) as Node3D).position.y,
							"%s: above the lanterns" % label)


func test_imps_on_one_stall_share_the_ridge_side_by_side():
	var stall := _stall(StreetModels.SERVICE_STALL, "theatre", "joy")
	var first := _imp(stall, 0, 2)
	var second := _imp(stall, 1, 2)
	assert_almost_eq(first.position.y, second.position.y, 0.001, "at one height")
	assert_almost_eq(first.position.x + second.position.x, stall.roof_top().x * 2.0, 0.001, "centred on the ridge")
	assert_gt(absf(first.position.x - second.position.x), first.radius * 2.0, "apart")


func test_moods_follow_its_stall_and_the_view_events():
	var stall := _stall(StreetModels.PRODUCT_STALL, "tofu", "food")
	var imp := _imp(stall)
	imp.update(IDLE_T, PackedVector3Array())
	assert_eq(imp.mood, "idle")
	imp.update(StreetImp.SLY_EVERY + 0.2, PackedVector3Array())
	assert_eq(imp.mood, "sly", "now and then a sly look")
	stall.set_state(1, 0.0, Vector3(0, 5, 0.3), 0, false, false)
	imp.update(IDLE_T + StreetImp.SLY_EVERY, PackedVector3Array())
	assert_eq(imp.mood, "sulky", "out of Stock: nothing to offer")
	var t := IDLE_T + StreetImp.SLY_EVERY * 2.0
	imp.serve(t)
	imp.update(t + 0.1, PackedVector3Array())
	assert_eq(imp.mood, "smug", "its stall served someone")
	imp.call_guest(t + 0.2, Vector3(-3.0, 0.0, 2.0))
	imp.update(t + 0.3, PackedVector3Array())
	assert_eq(imp.mood, "calling", "calling beats everything")
	imp.update(t + 0.3 + StreetImp.CALL_TIME + StreetImp.SMUG_TIME, PackedVector3Array())
	assert_eq(imp.mood, "sulky", "and back to its stall's mood")
	stall.set_state(1, 1.0, Vector3(5, 5, 0), 0, false, true)
	imp.update(IDLE_T + StreetImp.SLY_EVERY * 3.0, PackedVector3Array())
	assert_eq(imp.mood, "idle", "restocked")


func test_a_full_service_stall_is_busy_not_sulky():
	var stall := _stall(StreetModels.SERVICE_STALL, "theatre", "joy")
	var imp := _imp(stall)
	stall.set_state(1, 1.0, Vector3(3, 3, 0), 0, true, false)
	imp.update(IDLE_T, PackedVector3Array())
	assert_eq(imp.mood, "idle", "full of guests is no reason to sulk")


func test_calling_twirls_the_prop_and_flings_its_beads():
	var stall := _stall(StreetModels.PRODUCT_STALL, "tofu", "food")
	var imp := _imp(stall)
	var spin := imp.find_child("Spin", true, false) as Node3D
	var bead := imp.find_child("Swing_1", true, false) as Node3D
	var rest := bead.basis
	imp.update(IDLE_T, PackedVector3Array())
	assert_true(spin.basis.is_equal_approx(Basis.IDENTITY), "idle: the drum rests")
	imp.call_guest(IDLE_T, Vector3(3.0, 0.0, 2.0))
	var turned := 0.0
	for i in 12:
		imp.update(IDLE_T + 0.02 * (i + 1), PackedVector3Array())
		turned = maxf(turned, absf(spin.basis.get_euler().y))
	assert_gt(turned, 0.5, "twirled")
	assert_false(bead.basis.is_equal_approx(rest), "the beads fly out")


func test_it_glances_at_the_nearest_guest():
	var stall := _stall(StreetModels.PRODUCT_STALL, "tofu", "food")
	var imp := _imp(stall)
	var eye := imp.find_child("Eye_R", true, false) as Node3D
	var rest := eye.position
	var right := PackedVector3Array([imp.global_position + Vector3(3.0, -3.0, 2.0),
			imp.global_position + Vector3(-30.0, 0.0, 2.0)])
	for i in 30:
		imp.update(IDLE_T + 0.05 * i, right)
	assert_gt(eye.position.x, rest.x + 0.01, "its eyes slide toward the guest on its right")
	var pivot := imp.get_node("Pivot") as Node3D
	assert_gt(pivot.basis.get_euler().y, 0.05, "and the body turns a little")


func test_each_mood_shows_its_face():
	var stall := _stall(StreetModels.PRODUCT_STALL, "tofu", "food")
	var imp := _imp(stall)
	imp.update(IDLE_T, PackedVector3Array())
	var face := _shown(imp)
	for part: String in ["Eye_R", "Eye_L", "Brow_R", "Brow_L", "Mouth_Smirk", "Mouth_Smirk_Fang"]:
		assert_has(face, part, "idle: a sly smirk with one fang (%s)" % part)
	assert_does_not_have(face, "Mouth_Grin")
	var t := IDLE_T + 20.0
	imp.serve(t)
	imp.update(t + 0.1, PackedVector3Array())
	face = _shown(imp)
	for part: String in ["SmugEye_R", "Eye_L", "Mouth_Grin", "Mouth_Grin_Teeth"]:
		assert_has(face, part, "smug: a wink and a grin (%s)" % part)
	assert_does_not_have(face, "Eye_R")
	imp.call_guest(t + 0.2, Vector3(-3.0, 0.0, 2.0))
	imp.update(t + 0.3, PackedVector3Array())
	assert_has(_shown(imp), "Mouth_Shout", "calling: shouting")
	stall.set_state(1, 0.0, Vector3(0, 5, 0.3), 0, false, false)
	imp.update(t + 5.0, PackedVector3Array())
	face = _shown(imp)
	for part: String in ["DroopEye_R", "DroopEye_L", "Mouth_Pout"]:
		assert_has(face, part, "sulky: droopy eyes and a pout (%s)" % part)
	for mouth: String in ["Mouth_Smirk", "Mouth_Grin", "Mouth_Shout"]:
		assert_does_not_have(face, mouth, "one mouth at a time")

# test/integration/test_critter_rig.gd
extends GutTest

## Spirit critters (summoned tokens, tools/blender/build_critter.py): the Cat gets its own small
## body instead of the guest's, driven by CritterRig, which keeps the guest's face and shaders and
## adds its own ears and beckoning paw; its body trails into a wisp that is its tail.

const CritterRig = preload("res://src/street3d/critter_rig.gd")
const SpiritRig = preload("res://src/street3d/spirit_rig.gd")
const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const StreetModels = preload("res://src/street3d/street_models.gd")


func _make_cat() -> CritterRig:
	var mats := EdoMaterials.new()
	var node := StreetModels.critter_scene("cat").instantiate() as Node3D
	add_child_autofree(node)
	var extras: Dictionary = (node.find_child("CritterBase") as Node3D).get_meta("extras", {})
	var spirit_set := mats.make_spirit(extras.get("rig_scale", 0.66), extras.get("rig_origin_y", -0.6))
	mats.apply_spirit(node, spirit_set)
	var rig := CritterRig.new(node, {"state": "idle"})
	rig.body_materials = [spirit_set["body"], spirit_set["body_ink"]]
	rig.body_ink = spirit_set["body_ink"]
	return rig


func test_only_the_cat_uses_a_critter_body():
	assert_not_null(StreetModels.critter_scene("cat"), "the summoned Cat has its own critter body")
	assert_null(StreetModels.critter_scene("cat_lady"), "the Cat Lady keeps the guest body")
	assert_null(StreetModels.critter_scene("samurai"), "guests keep the guest body")


func test_cat_is_a_small_spirit_with_the_guest_face():
	var rig := _make_cat()
	assert_true(rig is SpiritRig, "the critter rig shares the guest rig's face and shader code")
	for part in ["Part_Ear_R", "Part_Ear_L", "Part_Paw_R", "Part_Paw_L", "Eye_R", "Mouth_Happy"]:
		assert_not_null(rig.node.find_child(part, true, false), "the cat has %s" % part)
	assert_lt(rig.head_y, 0.7, "its head sits well below a guest's (1.05)")
	assert_eq(rig._hem_tips.size(), 3, "its wisp sheds motes")
	assert_null(rig.node.find_child("Part_Tail", true, false), "the cat's tail is its wisp, not a separate part")


func test_happy_cat_beckons_and_its_wisp_billows():
	var rig := _make_cat()
	var paw := rig.node.find_child("Part_Paw_R", true, false) as Node3D
	rig.update(0.0)
	var paw_rest := paw.basis
	var idle_hem := rig.hem
	var idle_wave := rig.wave
	assert_gt(idle_wave.x, 0.0, "the wisp swims with a wave even at rest")
	rig.set_state("happy")
	for i in 40:
		rig.update(0.05 * (i + 1))
	assert_false(paw.basis.is_equal_approx(paw_rest), "the right paw lifts to beckon when happy")
	assert_gt(rig.hem.x, idle_hem.x, "the wisp billows more when happy")
	assert_gt(rig.wave.x, idle_wave.x, "the wisp wave grows when happy")
	assert_gt(rig.wave.y, idle_wave.y, "and runs faster")
	assert_true(rig.node.find_child("HappyEye_R", true, false).visible, "happy eyes show")


func test_street_guest_builds_the_cat_as_a_critter():
	var StreetGuest := load("res://src/street3d/street_guest.gd")
	var parent := Node3D.new()
	add_child_autofree(parent)
	var cat := GuestInstance.new(ContentRegistry.guests["cat"])
	var entity = StreetGuest.new(cat, parent, EdoMaterials.new(), 0.0)
	assert_true(entity.spirit is CritterRig, "the summoned Cat is driven by the critter rig")
	assert_null(entity.prop_material, "a critter carries no props")
	entity.update(0.5)
	assert_lt(entity.head_world().y, 0.7, "picking and feedback sit at the cat's head height")
	var guest = StreetGuest.new(GuestInstance.new(ContentRegistry.guests["cat_lady"]), parent, EdoMaterials.new(), 0.0)
	assert_false(guest.spirit is CritterRig, "the Cat Lady keeps the guest body")

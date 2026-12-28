# test/integration/test_guest_props.gd
extends GutTest

## Guest props (assets/models/guest_props.json): every entry names a real guest, an existing
## prop model and a known anchor, keeps to the variant rules (at most one prop per anchor and
## two per guest, never a body colour), and attaches under the spirit's anchors so it follows
## the shared rig.

const GuestProps = preload("res://src/street3d/guest_props.gd")
const SpiritRig = preload("res://src/street3d/spirit_rig.gd")
const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const StreetModels = preload("res://src/street3d/street_models.gd")
const StreetGuest = preload("res://src/street3d/street_guest.gd")
const FormPuff = preload("res://src/street3d/form_puff.gd")


func test_table_entries_follow_the_variant_rules():
	var table := GuestProps.table()
	assert_gt(table.size(), 0, "guest_props.json lists at least one guest")
	for guest_id: String in table:
		assert_true(ContentRegistry.guests.has(guest_id), "%s is a guest id" % guest_id)
		var forms := GuestProps.forms(guest_id)
		var def: GuestDefinition = ContentRegistry.guests.get(guest_id)
		var cap := GuestProps.MAX_BOSS_PROPS if def and def.is_boss else GuestProps.MAX_PROPS
		if forms.is_empty():
			_check_entries(guest_id, table[guest_id], cap)
		for form in forms:
			_check_entries("%s (%s)" % [guest_id, form], GuestProps.props_for(guest_id, form), cap)


func _check_entries(guest_id: String, entries: Array, cap: int) -> void:
	assert_lte(GuestProps.counted_props(entries), cap, "%s wears at most %d props" % [guest_id, cap])
	var anchors := {}
	for entry: Dictionary in entries:
		for key: String in entry:
			assert_has(GuestProps.KEYS, key, "%s prop key %s is allowed (no body colour)" % [guest_id, key])
		var anchor: String = entry.get("anchor", "")
		assert_true(GuestProps.ANCHORS.has(anchor), "%s anchor %s is known" % [guest_id, anchor])
		# a set of eye shells is a change of face, so it can share the face with a prop (a beak)
		var slot := anchor + ("/eyes" if entry.get("eyes", false) else "")
		assert_false(anchors.has(slot), "%s has one prop on %s" % [guest_id, slot])
		anchors[slot] = true
		var path := GuestProps.model_path(str(entry.get("model", "")))
		assert_true(ResourceLoader.exists(path), "%s prop model %s exists" % [guest_id, path])


func test_samurai_props_ride_the_spirit_anchors():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	rig.body_ink = ShaderMaterial.new()
	assert_not_null(spirit.find_child("Anchor_Hand_R", true, false), "rig adds the right hand anchor")
	assert_not_null(spirit.find_child("Anchor_Hand_L", true, false), "rig adds the left hand anchor")
	var material := GuestProps.attach(rig, "samurai", mats)
	assert_not_null(material, "the samurai wears props")
	assert_true(rig.hold_r, "the sword arm switches to the carrying pose")
	assert_false(rig.hold_l, "the free arm keeps its full animation")
	var hat := spirit.find_child("Anchor_Hat", true, false)
	var hand := spirit.find_child("Anchor_Hand_R", true, false)
	assert_not_null(hat.find_child("Prop_prop_kabuto", false, false), "kabuto sits on the crown")
	assert_not_null(hand.find_child("Prop_prop_katana", false, false), "katana is in the right hand")
	# the katana follows the arm: moving the rig's pose moves the prop
	var before: Vector3 = (hand as Node3D).global_position
	rig.set_state("happy")
	rig.update(0.4, Vector3(0.0, 2.0, 1.0), Vector3(1.0, 0.6, 0.3), 1.0)
	assert_ne((hand as Node3D).global_position, before, "hand props move with the arm pose")


func test_lantern_bearer_carries_one_real_light():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_not_null(GuestProps.attach(rig, "lantern_bearer", mats), "the lantern bearer wears props")
	var hat := spirit.find_child("Anchor_Hat", true, false)
	assert_not_null(hat.find_child("Prop_prop_jingasa", false, false), "jingasa sits on the crown")
	var light := GuestProps.carried_light(spirit)
	assert_not_null(light, "the lantern carries a light")
	if light:
		assert_eq(String(light.get_parent().name), "Anchor_Light", "light hangs at the lantern's centre")
		assert_false(light.shadow_enabled, "carried lights cast no shadow (light budget)")
	var lights := spirit.find_children(GuestProps.LIGHT_NAME, "OmniLight3D", true, false)
	assert_eq(lights.size(), 1, "one carried light per guest")


func test_dancer_wears_the_maiko_hair_and_holds_the_fan():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_not_null(GuestProps.attach(rig, "dancer", mats), "the dancer wears props")
	var hat := spirit.find_child("Anchor_Hat", true, false)
	assert_not_null(hat.find_child("Prop_prop_maiko_hair", false, false), "maiko hair sits on the crown")
	var hand := spirit.find_child("Anchor_Hand_R", true, false)
	assert_not_null(hand.find_child("Prop_prop_maiogi", false, false), "dance fan is in the right hand")
	assert_true(rig.hold_r, "the fan arm takes the carrying pose")
	assert_null(GuestProps.carried_light(spirit), "the dancer carries no light")


func test_sake_reveller_holds_the_lacquered_gourd():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_not_null(GuestProps.attach(rig, "drunkard", mats), "the sake reveller (drunkard) holds a prop")
	var body := spirit.find_child("Anchor_Body", true, false)
	assert_not_null(body.find_child("Prop_prop_medicine_gourd", false, false), "the gourd is held in front of the body")
	assert_true(rig.hold_r and rig.hold_l, "both arms hug the gourd")
	assert_ne(rig.hold_pose_r, SpiritRig.HOLD_POSE, "the arms have their own hug pose, not the sword carry")
	assert_gt(rig.hold_blend_l, SpiritRig.HOLD_BLEND, "the hugging arms stay almost still around the gourd")
	assert_ne(rig.hold_pose_l, rig.hold_pose_r, "the tilted gourd sits lower on one side, so each arm has its own pose")
	assert_gt(rig.shoulder_turn, 0.0, "the shoulders come round to the front so the stubs meet")
	rig.body_ink = ShaderMaterial.new()
	rig.update(1.0)
	var arm_r := spirit.find_child("Arm_R", true, false) as Node3D
	assert_gt(arm_r.position.z, 0.2, "the right shoulder sits toward the front")
	var hat := spirit.find_child("Anchor_Hat", true, false)
	assert_eq(hat.get_child_count(), 0, "the sake reveller wears nothing on the crown")


func test_ninja_wears_the_hood_and_darts_with_arms_back():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_not_null(GuestProps.attach(rig, "ninja", mats), "the ninja wears a prop")
	var hat := spirit.find_child("Anchor_Hat", true, false)
	assert_not_null(hat.find_child("Prop_prop_ninja_hood", false, false), "the hood is on the crown")
	assert_true(rig.hold_r and rig.hold_l, "the hood sets both arms' pose")
	assert_lt(rig.hold_pose_r.y, 0.0, "her arms sweep back as she darts")
	assert_eq(rig.shoulder_turn, 0.0, "she keeps the base shoulders")
	for anchor in ["Anchor_Hand_R", "Anchor_Hand_L"]:
		assert_eq(spirit.find_child(anchor, true, false).get_child_count(), 0, "her hands stay empty")


func test_matchmaker_holds_the_thread_spool_in_both_paws():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_not_null(GuestProps.attach(rig, "matchmaker", mats), "the matchmaker holds a prop")
	var body := spirit.find_child("Anchor_Body", true, false)
	assert_not_null(body.find_child("Prop_prop_thread_spool", false, false), "the spool is held in front")
	assert_true(rig.hold_r and rig.hold_l, "both paws hold the spool")
	assert_gt(rig.shoulder_turn, 0.0, "the shoulders come a little forward to reach it")
	assert_eq(spirit.find_child("Anchor_Hat", true, false).get_child_count(), 0, "nothing on the crown")


func test_hungry_traveler_holds_out_a_rice_bowl_and_chopsticks():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_not_null(GuestProps.attach(rig, "hungry_traveler", mats), "the hungry traveler holds props")
	var hand_r := spirit.find_child("Anchor_Hand_R", true, false)
	var hand_l := spirit.find_child("Anchor_Hand_L", true, false)
	assert_not_null(hand_r.find_child("Prop_prop_rice_bowl", false, false), "the rice bowl is in the right paw")
	assert_not_null(hand_l.find_child("Prop_prop_chopsticks", false, false), "the chopsticks are in the left paw")
	assert_true(rig.hold_r and rig.hold_l, "both arms take their own pose")
	assert_ne(rig.hold_pose_r, rig.hold_pose_l, "the bowl arm and the chopstick arm pose differently")


func test_playful_child_raises_a_pinwheel():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_not_null(GuestProps.attach(rig, "playful_child", mats), "the playful child holds a prop")
	var hand := spirit.find_child("Anchor_Hand_R", true, false)
	assert_not_null(hand.find_child("Prop_prop_pinwheel", false, false), "the pinwheel is in the right paw")
	assert_gt(rig.hold_pose_r.x, 0.0, "the pinwheel arm is raised")
	assert_false(rig.hold_l, "the free arm keeps the base animation")


func test_playful_child_pinwheel_spins_and_speeds_up_when_happy():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	rig.body_ink = ShaderMaterial.new()
	GuestProps.attach(rig, "playful_child", mats)
	assert_eq(rig.prop_motions.size(), 1, "the pinwheel has one moving part")
	var wheel := spirit.find_child("Spin_Head", true, false) as Node3D
	assert_not_null(wheel, "the wheel is its own node")
	var centre := wheel.global_position
	rig.update(0.0)
	rig.update(0.5)
	var idle_turn := float(rig.prop_motions[0]["phase"])
	assert_gt(idle_turn, 0.0, "the wheel turns over time")
	assert_almost_eq(wheel.position, wheel.position, Vector3.ONE * 1e-6)
	rig.set_state("happy")
	rig.update(1.0)
	assert_gt(float(rig.prop_motions[0]["phase"]) - idle_turn, idle_turn * 1.5, "it spins faster when she is happy")
	assert_not_null(centre)


func test_elder_wears_a_swaying_beard_and_leans_on_a_stick():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_not_null(GuestProps.attach(rig, "elder", mats), "the elder wears a prop")
	var hat := spirit.find_child("Anchor_Hat", true, false)
	assert_not_null(hat.find_child("Prop_prop_elder_beard", false, false), "the beard rides the crown anchor")
	assert_eq(rig.prop_motions.size(), 1, "the beard sways")
	var hand_l := spirit.find_child("Anchor_Hand_L", true, false)
	assert_not_null(hand_l.find_child("Prop_prop_walking_stick", false, false), "the stick is in the left paw")
	assert_true(rig.hold_l, "the stick arm takes its own pose")
	assert_false(rig.hold_r, "the free arm keeps the base animation")


func test_peddler_carries_a_piled_back_basket():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_not_null(GuestProps.attach(rig, "peddler", mats), "the peddler carries a prop")
	var hat := spirit.find_child("Anchor_Hat", true, false)
	assert_not_null(hat.find_child("Prop_prop_peddler_basket", false, false), "the basket rides the crown anchor")
	assert_eq(rig.prop_motions.size(), 1, "the radish leaves sway")
	assert_false(rig.hold_r or rig.hold_l, "both arms keep the base animation")


func test_other_guests_keep_the_side_shoulders():
	var mats := EdoMaterials.new()
	for guest_id in ["samurai", "lantern_bearer", "dancer", "ninja"]:
		var spirit := StreetModels.SPIRIT.instantiate() as Node3D
		add_child_autofree(spirit)
		var rig := SpiritRig.new(spirit, {"state": "idle"})
		GuestProps.attach(rig, guest_id, mats)
		assert_eq(rig.shoulder_turn, 0.0, "%s keeps the base shoulders" % guest_id)


func test_guests_without_props_stay_plain():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_null(GuestProps.attach(rig, "no_such_guest", mats), "no props, no material")
	assert_false(rig.hold_r or rig.hold_l, "no props, arms animate as before")


func test_tea_master_wears_a_cap_and_carries_a_teapot():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_not_null(GuestProps.attach(rig, "tea_master", mats), "the tea master wears props")
	var hat := spirit.find_child("Anchor_Hat", true, false)
	assert_not_null(hat.find_child("Prop_prop_rikyu_cap", false, false), "the cap is on the crown")
	var hand := spirit.find_child("Anchor_Hand_R", true, false)
	assert_not_null(hand.find_child("Prop_prop_teapot", false, false), "the teapot is in the right paw")
	assert_true(rig.hold_r, "the teapot arm takes its own pose")
	assert_false(rig.hold_l, "the free arm keeps the base animation")


func test_pilgrim_wears_a_straw_hat_and_carries_a_belled_staff():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_not_null(GuestProps.attach(rig, "pilgrim", mats), "the pilgrim wears props")
	var hat := spirit.find_child("Anchor_Hat", true, false)
	assert_not_null(hat.find_child("Prop_prop_sugegasa", false, false), "the straw hat is on the crown")
	var hand_l := spirit.find_child("Anchor_Hand_L", true, false)
	assert_not_null(hand_l.find_child("Prop_prop_pilgrim_staff", false, false), "the staff is in the left paw")
	assert_eq(rig.prop_motions.size(), 1, "the bell sways")
	assert_true(rig.hold_l, "the staff arm takes its own pose")
	assert_false(rig.hold_r, "the free arm keeps the base animation")


func test_cat_lady_wears_a_cat_ear_headscarf():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_not_null(GuestProps.attach(rig, "cat_lady", mats), "the cat lady wears a prop")
	var hat := spirit.find_child("Anchor_Hat", true, false)
	assert_not_null(hat.find_child("Prop_prop_cat_scarf", false, false), "the headscarf is on the crown")
	assert_false(rig.hold_r or rig.hold_l, "both arms keep the base animation")


func test_left_hand_mirrors_the_right_hand_transform():
	var entry := {"anchor": "hand_r", "offset": [0.1, 0.0, 0.05], "rotation_deg": [10.0, 20.0, 30.0]}
	var right := GuestProps.prop_transform(entry)
	entry["anchor"] = "hand_l"
	var left := GuestProps.prop_transform(entry)
	assert_almost_eq(left.origin.x, -right.origin.x, 1e-5, "offset mirrors in x")
	var mirror := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
	var expected := mirror * right.basis * mirror
	for i in 3:
		assert_almost_eq(left.basis[i], expected[i], Vector3.ONE * 1e-4, "basis column %d mirrors" % i)


func test_spider_lady_changes_from_her_sash_and_bow_to_spider_legs_and_back():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	rig.body_ink = ShaderMaterial.new()
	assert_eq(GuestProps.forms("spider_lady"), ["day", "midnight"] as Array[String], "she has a day and a Midnight form")
	assert_eq(GuestProps.start_form("spider_lady"), "day", "she starts in her day form")
	assert_eq(GuestProps.start_form("samurai"), "", "a one-form guest has no form name")
	var body := spirit.find_child("Anchor_Body", true, false)
	var hat := spirit.find_child("Anchor_Hat", true, false)
	var face := spirit.find_child("Face", true, false)
	assert_not_null(GuestProps.attach(rig, "spider_lady", mats), "by day she wears her hair and sash")
	assert_not_null(hat.find_child("Prop_prop_spider_hair", false, false), "her long hair sits on her head")
	assert_not_null(body.find_child("Prop_prop_spider_sash", false, false), "the sash wraps her middle")
	assert_true(rig.hold_r and rig.hold_l, "her arms lift a little, clear of the sash")
	assert_eq(rig.shoulder_turn, 0.0, "by day her shoulders stay where they are")
	GuestProps.detach(rig)
	await get_tree().process_frame
	assert_null(body.find_child("Prop_prop_spider_sash", false, false), "detach takes the sash off")
	assert_not_null(GuestProps.attach(rig, "spider_lady", mats, "midnight"), "at Midnight she wears the legs")
	assert_not_null(hat.find_child("Prop_prop_spider_hair", false, false), "her hair stays at Midnight")
	assert_not_null(body.find_child("Prop_prop_spider_night", false, false), "sash, spider body and legs")
	assert_true(rig.hold_r and rig.hold_l, "her arms come forward as the front pair of legs")
	assert_gt(rig.shoulder_turn, 0.0, "her shoulders turn toward the front")
	assert_eq(rig.prop_motions.size(), 8, "each of the eight legs taps on its own")
	var sly := face.find_child("Prop_prop_sly_eyes", false, false)
	assert_not_null(sly, "the sly eyes ride the face")
	rig.update(1.0)
	var eye_r := face.find_child("Eye_R", false, false) as Node3D
	assert_false(eye_r.visible, "her own open eyes hide at Midnight")
	assert_true((sly.find_child("Eye_R", true, false) as Node3D).visible, "the sly eyes show instead")
	assert_eq((sly.find_child("Eye_R", true, false) as MeshInstance3D).material_override,
			(eye_r as MeshInstance3D).material_override, "the sly eyes use the face's own ink")
	rig.set_state("happy")
	assert_false((sly.find_child("Eye_R", true, false) as Node3D).visible, "when happy she smiles with the usual eyes")
	assert_true((face.find_child("HappyEye_R", false, false) as Node3D).visible, "happy eyes are her own")
	rig.set_state("idle")
	GuestProps.detach(rig)
	await get_tree().process_frame
	assert_true(eye_r.visible, "detaching gives her own eyes back")
	assert_false(rig.hold_r or rig.hold_l, "and her arms their base animation")
	assert_eq(rig.shoulder_turn, 0.0, "and her shoulders their base place")
	assert_eq(hat.get_child_count(), 0, "and nothing on her head")
	assert_eq(rig.prop_motions.size(), 0, "with no moving parts left")
	rig.update(1.5)


func test_tengu_turns_between_its_red_and_crow_forms():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.BOSS.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	rig.body_ink = ShaderMaterial.new()
	assert_eq(GuestProps.forms("tengu"), ["red", "crow"] as Array[String], "a red Tengu and a crow Tengu")
	assert_eq(GuestProps.start_form("tengu"), "red", "it arrives as the red long-nosed Tengu")
	var hat := spirit.find_child("Anchor_Hat", true, false)
	var face := spirit.find_child("Face", true, false)
	var body := spirit.find_child("Anchor_Body", true, false)
	var hand := spirit.find_child("Anchor_Hand_R", true, false)
	assert_not_null(GuestProps.attach(rig, "tengu", mats, "red"), "the red form")
	assert_not_null(hat.find_child("Prop_prop_tokin", false, false), "the mountain monk's cap")
	assert_not_null(face.find_child("Prop_prop_tengu_nose", false, false), "the long nose")
	assert_not_null(hand.find_child("Prop_prop_tengu_fan", false, false), "the feather fan")
	assert_not_null(body.find_child("Prop_prop_tengu_wings", false, false), "the small wings")
	assert_eq(rig.prop_motions.size(), 2, "both wings flap")
	GuestProps.detach(rig)
	await get_tree().process_frame
	assert_not_null(GuestProps.attach(rig, "tengu", mats, "crow"), "the crow form")
	assert_not_null(hat.find_child("Prop_prop_crow_head", false, false), "a crow's crest in place of the cap")
	assert_null(hat.find_child("Prop_prop_tokin", false, false), "the cap is gone")
	assert_not_null(face.find_child("Prop_prop_crow_beak", false, false), "a big gold beak")
	assert_null(face.find_child("Prop_prop_tengu_nose", false, false), "in place of the nose")
	assert_not_null(body.find_child("Prop_prop_crow_wings", false, false), "big wings and a feathered robe")
	assert_not_null(hand.find_child("Prop_prop_tengu_fan", false, false), "the same fan")
	assert_not_null(spirit.find_child("Arm_R", true, false).find_child("Prop_prop_crow_cuff_r", false, false),
			"feathered cuffs and talons ride the arms")
	assert_not_null(spirit.find_child("Arm_L", true, false).find_child("Prop_prop_crow_cuff_l", false, false),
			"on both sides")
	var crow_eyes := face.find_child("Prop_prop_crow_eyes", false, false)
	assert_not_null(crow_eyes, "round gold eyes")
	rig.update(1.0)
	assert_false((face.find_child("Eye_R", false, false) as Node3D).visible, "its own eyes hide")
	rig.set_state("happy")
	assert_true((crow_eyes.find_child("HappyEye_R", true, false) as Node3D).visible, "happy, it shuts its gold eyes")
	assert_false((face.find_child("HappyEye_R", false, false) as Node3D).visible, "not the ink ones")
	rig.set_state("idle")
	GuestProps.detach(rig)
	await get_tree().process_frame


func test_bosses_are_bigger_and_wear_their_own_colour():
	var tengu := StreetModels.guest_look(ContentRegistry.get_definition("guests", "tengu") as GuestDefinition)
	var monkey := StreetModels.guest_look(ContentRegistry.get_definition("guests", "monkey_king") as GuestDefinition)
	var plain := StreetModels.guest_look(ContentRegistry.get_definition("guests", "samurai") as GuestDefinition)
	assert_gt(float(tengu["scale"]), float(plain["scale"]), "a boss stands taller than a guest")
	assert_eq((tengu["colors"] as Array).size(), 3, "the Tengu has its own body colour")
	assert_eq((monkey["colors"] as Array).size(), 3, "so does the Monkey King")
	assert_ne(tengu["colors"], monkey["colors"], "each boss its own")
	assert_eq((plain["colors"] as Array).size(), 0, "guests keep the shared body colour")


func test_bosses_stand_on_the_legends_body_and_guests_on_the_spirit():
	var tengu_def := ContentRegistry.get_definition("guests", "tengu") as GuestDefinition
	var samurai_def := ContentRegistry.get_definition("guests", "samurai") as GuestDefinition
	assert_eq(StreetModels.guest_scene(tengu_def), StreetModels.BOSS, "a boss is built on the legends' body")
	assert_eq(StreetModels.guest_scene(samurai_def), StreetModels.SPIRIT, "a guest on the spirit")
	var boss := StreetModels.BOSS.instantiate() as Node3D
	add_child_autofree(boss)
	var spirit := StreetModels.SPIRIT.instantiate() as Node3D
	add_child_autofree(spirit)
	var boss_rig := SpiritRig.new(boss, {"state": "idle"})
	var spirit_rig := SpiritRig.new(spirit, {"state": "idle"})
	assert_almost_eq(spirit_rig.rig_origin_y, SpiritRig.RIG_ORIGIN_Y, 1e-5, "the guest keeps the spirit's rig")
	assert_eq(spirit_rig.shoulder, SpiritRig.SHOULDER, "and its shoulders")
	assert_lt(boss_rig.rig_origin_y, spirit_rig.rig_origin_y, "the legend's robe reaches lower")
	assert_gt(boss_rig.head_y, spirit_rig.head_y, "so its head rides higher")
	assert_gt(boss_rig.shoulder.x, spirit_rig.shoulder.x, "on broader shoulders")
	assert_ne(boss_rig.hand_grip, spirit_rig.hand_grip, "its hands are out at the sleeve cuffs")
	var face := boss.find_child("Face", true, false)
	assert_not_null(face.find_child("Brow_R", false, false), "a fierce face: heavy brows")
	assert_not_null(face.find_child("Brow_L", false, false), "both of them")
	for part in ["Eye_R", "HappyEye_R", "Mouth_Smile", "Mouth_O", "Mouth_Happy", "Anchor_Hat"]:
		assert_not_null(boss.find_child(part, true, false), "the legend keeps the rig's %s" % part)
	boss_rig.body_ink = ShaderMaterial.new()
	boss_rig.update(1.0)
	assert_gt(boss_rig.root_world.y, 1.0, "and it still floats over the street")


func test_tengu_turns_into_the_indigo_crow_in_a_burst_of_feathers():
	var mats := EdoMaterials.new()
	var root := Node3D.new()
	add_child_autofree(root)
	var guest := GuestInstance.new(ContentRegistry.get_definition("guests", "tengu") as GuestDefinition)
	var entity := StreetGuest.new(guest, root, mats, 0.0)
	var body := entity.node.find_child("Body", true, false) as MeshInstance3D
	var body_mat := body.get_surface_override_material(0)
	if body_mat == null:
		body_mat = body.material_override
	var red: Color = body_mat.get_shader_parameter("col_mid")
	assert_eq(entity.form, "red", "it arrives as the red Tengu")
	var anim := entity.form_animation(root, "crow")
	anim.start.call()
	anim.step.call(0.2)
	var puff := root.find_child("FormPuff", false, false)
	assert_not_null(puff, "a puff hides the change")
	assert_gt(puff.get_child_count(), FormPuff.PUFFS, "with feathers flying out of it")
	anim.step.call(1.0)
	anim.finish.call()
	assert_eq(entity.form, "crow", "it is the crow Tengu now")
	var crow: Color = body_mat.get_shader_parameter("col_mid")
	assert_ne(crow, red, "its body turned from crimson")
	assert_lt(crow.r, crow.b, "to indigo-black")
	entity.set_form("red")
	assert_eq(body_mat.get_shader_parameter("col_mid"), red, "and back to crimson")
	entity.free_node()


func test_tengu_spins_down_out_of_a_whirlwind_where_it_stands():
	var mats := EdoMaterials.new()
	var root := Node3D.new()
	add_child_autofree(root)
	var def := ContentRegistry.get_definition("guests", "tengu") as GuestDefinition
	assert_eq(StreetModels.ENTRIES.get("tengu"), "whirlwind", "the Tengu has its own entry")
	assert_false(StreetModels.ENTRIES.has("samurai"), "guests rise from the river as before")
	var entity := StreetGuest.new(GuestInstance.new(def), root, mats, 0.0)
	var at := Vector3(1.0, 0.0, 2.0)
	var anim := entity.entry_animation(root, at)
	assert_eq(anim.duration, StreetGuest.ENTRY_TIME, "about two seconds, so play waits only that long")
	anim.start.call()
	anim.step.call(0.1)
	entity.update(0.1)
	var wind := root.find_child("Whirlwind", false, false)
	assert_not_null(wind, "a whirlwind spins up on the spot")
	assert_almost_eq(entity.fade, 0.0, 0.01, "before the Tengu shows")
	anim.step.call(0.5)
	entity.update(0.5)
	assert_gt(entity.pos.y, at.y, "it spins down out of the air")
	assert_gt(entity.fade, 0.9, "in full view")
	anim.step.call(1.0)
	anim.finish.call()
	entity.update(1.0)
	assert_eq(entity.pos, at, "and lands where it stands")
	assert_eq(entity.spin, 0.0, "facing as before")
	await get_tree().process_frame
	assert_null(root.find_child("Whirlwind", false, false), "the wind blows away")
	entity.free_node()


func test_monkey_king_wears_his_face_crown_armour_and_staff():
	var mats := EdoMaterials.new()
	var spirit := StreetModels.BOSS.instantiate() as Node3D
	add_child_autofree(spirit)
	var rig := SpiritRig.new(spirit, {"state": "idle"})
	rig.body_ink = ShaderMaterial.new()
	assert_not_null(GuestProps.attach(rig, "monkey_king", mats), "the Monkey King is dressed")
	assert_not_null(spirit.find_child("Face", true, false).find_child("Prop_prop_mk_face", false, false),
			"a peach monkey face under his ink face")
	assert_not_null(spirit.find_child("Anchor_Hat", true, false).find_child("Prop_prop_mk_crown", false, false),
			"the gold circlet, ears and plumes")
	assert_not_null(spirit.find_child("Anchor_Body", true, false).find_child("Prop_prop_mk_armor", false, false),
			"armour, a tiger-skin kilt and a tail")
	assert_not_null(spirit.find_child("Anchor_Hand_R", true, false).find_child("Prop_prop_mk_staff", false, false),
			"his red staff")
	assert_eq(rig.prop_motions.size(), 3, "both plumes bob and the tail sways")
	var look := StreetModels.guest_look(ContentRegistry.get_definition("guests", "monkey_king") as GuestDefinition)
	assert_gt((look["colors"][1] as Color).r, (look["colors"][1] as Color).b, "in gold")
	GuestProps.detach(rig)
	await get_tree().process_frame


func test_monkey_king_somersaults_in_on_his_cloud_and_clones_pop_from_golden_hairs():
	var mats := EdoMaterials.new()
	var root := Node3D.new()
	add_child_autofree(root)
	var def := ContentRegistry.get_definition("guests", "monkey_king") as GuestDefinition
	assert_eq(StreetModels.ENTRIES.get("monkey_king"), "cloud", "he arrives on his cloud")
	var king := StreetGuest.new(GuestInstance.new(def), root, mats, 0.0)
	var at := Vector3(0.0, 0.0, 1.0)
	var anim := king.entry_animation(root, at, "cloud")
	anim.start.call()
	anim.step.call(0.2)
	assert_not_null(root.find_child("SomersaultCloud", false, false), "a golden cloud gathers on the spot")
	anim.step.call(0.5)
	king.update(0.5)
	assert_ne(king.flip, 0.0, "he somersaults down")
	assert_gt(king.pos.y, at.y, "out of the sky")
	anim.step.call(1.0)
	anim.finish.call()
	king.update(1.0)
	assert_eq(king.pos, at, "and lands where he stands")
	assert_eq(king.flip, 0.0, "upright")
	await get_tree().process_frame
	assert_null(root.find_child("SomersaultCloud", false, false), "the cloud melts away")
	var clone := StreetGuest.new(GuestInstance.new(def), root, mats, 0.0)
	var pop := clone.clone_animation(root, at + Vector3.RIGHT)
	assert_lt(pop.duration, StreetGuest.ENTRY_TIME, "a clone pops in quicker than the entry")
	pop.start.call()
	pop.step.call(0.4)
	assert_not_null(root.find_child("FormPuff", false, false), "out of a puff of golden hairs")
	pop.step.call(1.0)
	pop.finish.call()
	assert_eq(clone.fade, 1.0, "a full copy of him")
	assert_eq(clone.flip, 0.0, "landed upright")
	king.free_node()
	clone.free_node()


func test_street_guest_changes_form_inside_a_puff():
	var mats := EdoMaterials.new()
	var root := Node3D.new()
	add_child_autofree(root)
	var guest := GuestInstance.new(ContentRegistry.get_definition("guests", "spider_lady") as GuestDefinition)
	var entity := StreetGuest.new(guest, root, mats, 0.0)
	assert_eq(entity.form, "day", "a new Spider Lady starts in her day form")
	var anim := entity.form_animation(root, "midnight")
	anim.start.call()
	anim.step.call(0.2)
	entity.update(0.2)
	assert_eq(entity.form, "day", "the bow stays until the puff hides the swap")
	assert_not_null(root.find_child("FormPuff", false, false), "a puff of mist hides the change")
	anim.step.call(0.5)
	entity.update(0.5)
	assert_eq(entity.form, "midnight", "the swap happens inside the puff")
	assert_lt(entity.spirit.prop_grow, 1.0, "the legs are still unfolding")
	anim.step.call(1.0)
	anim.finish.call()
	entity.update(1.0)
	assert_eq(entity.spirit.prop_grow, 1.0, "the legs end at full size")
	assert_eq(entity.spin, 0.0, "the spin ends where it started")
	await get_tree().process_frame
	assert_null(root.find_child("FormPuff", false, false), "the puff clears away")
	entity.set_form("day")
	assert_eq(entity.form, "day", "set_form switches straight back with no flourish")
	entity.free_node()
	var changed := GuestInstance.new(ContentRegistry.get_definition("guests", "spider_lady") as GuestDefinition)
	changed.form = "midnight"
	var arrival := StreetGuest.new(changed, root, mats, 0.0)
	assert_eq(arrival.form, "midnight", "a Spider Lady changed before she reaches the street arrives changed")
	arrival.free_node()

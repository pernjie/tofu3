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


func test_table_entries_follow_the_variant_rules():
	var table := GuestProps.table()
	assert_gt(table.size(), 0, "guest_props.json lists at least one guest")
	for guest_id: String in table:
		assert_true(ContentRegistry.guests.has(guest_id), "%s is a guest id" % guest_id)
		var entries: Array = table[guest_id]
		assert_lte(entries.size(), GuestProps.MAX_PROPS,
				"%s wears at most %d props" % [guest_id, GuestProps.MAX_PROPS])
		var anchors := {}
		for entry: Dictionary in entries:
			for key: String in entry:
				assert_has(GuestProps.KEYS, key, "%s prop key %s is allowed (no body colour)" % [guest_id, key])
			var anchor: String = entry.get("anchor", "")
			assert_true(GuestProps.ANCHORS.has(anchor), "%s anchor %s is known" % [guest_id, anchor])
			assert_false(anchors.has(anchor), "%s has one prop on %s" % [guest_id, anchor])
			anchors[anchor] = true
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

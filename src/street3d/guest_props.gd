extends RefCounted
## Per-guest props on the one shared Basic Spirit Guest (spirit_base.glb), or on the bosses'
## shared legend body (boss_base.glb), which has the same anchors.
##
## Every guest keeps the same body, face, ink and animation; its identity comes from at most
## two props: one on the crown (Anchor_Hat, baked into the glb) and one in a hand
## (Anchor_Hand_R / Anchor_Hand_L, added by SpiritRig at the arm tips). Props are separate
## .glb files (tools/blender/build_props.py -> assets/models/prop_*.glb) parented to those
## anchors, so they follow every pose for free and any change to the base spirit reaches every
## guest. Which props a guest wears lives in assets/models/guest_props.json.
##
## A guest can have more than one form (the Spider Lady's day and Midnight looks): its entry in
## the table is then an object of form name -> props instead of one list, and StreetGuest swaps
## them (detach() then attach() with the new form). A prop on the "face" anchor with "eyes": true
## is a set of eye shells that replaces the guest's open eyes (SpiritRig.use_eyes).
##
## Body colour is never set here: it is reserved for game state, apart from each boss's own body
## colour (StreetModels.guest_look). A boss may wear up to MAX_BOSS_PROPS props, and may hang them
## on its arms (arm_r / arm_l).

const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const SpiritRig = preload("res://src/street3d/spirit_rig.gd")
const StreetLights = preload("res://src/street3d/street_lights.gd")

const TABLE_PATH: String = "res://assets/models/guest_props.json"
const MODELS_DIR: String = "res://assets/models/"
const ANCHORS: Dictionary = {
	"hat": "Anchor_Hat", "hand_r": "Anchor_Hand_R", "hand_l": "Anchor_Hand_L", "body": "Anchor_Body",
	"face": "Face", "arm_r": "Arm_R", "arm_l": "Arm_L",
}
const KEYS: Array[String] = [
	"model", "anchor", "offset", "rotation_deg", "scale", "light",
	"hold", "hold_l", "hold_blend", "shoulder_turn_deg", "animate", "eyes",
]
## The form a guest with several forms starts in (when its table entry has it).
const DEFAULT_FORM: String = "day"
## Meta flag on every prop root GuestProps attaches, so detach() finds them.
const PROP_META: StringName = &"guest_prop"
## Name of the light a glowing prop (a held lantern) gets at its Anchor_Light: one shadowless
## StreetLights lantern light, at most one per guest, so it fits the street's light budget.
const LIGHT_NAME: String = "PropLight"
const MAX_PROPS: int = 2
const MAX_BOSS_PROPS: int = 6


## Props that count toward MAX_PROPS: a face prop that replaces the eyes is a change of face, not
## a prop.
static func counted_props(entries: Array) -> int:
	return entries.filter(func(e: Dictionary) -> bool: return not e.get("eyes", false)).size()

static var _table: Dictionary = {}
static var _loaded: bool = false


## guest id -> Array of prop entries (Dictionaries), or for a guest with several forms a
## Dictionary of form name -> Array, as authored.
static func table() -> Dictionary:
	if not _loaded:
		_loaded = true
		var file := FileAccess.open(TABLE_PATH, FileAccess.READ)
		if file == null:
			push_warning("GuestProps: missing %s" % TABLE_PATH)
			return _table
		var data: Variant = JSON.parse_string(file.get_as_text())
		if data is Dictionary:
			for key: String in data:
				if key.begins_with("_") or not (data[key] is Array or data[key] is Dictionary):
					continue
				_table[key] = data[key]
		else:
			push_warning("GuestProps: %s is not a JSON object" % TABLE_PATH)
	return _table


## The guest's props in one form ("" = its starting form; a one-form guest ignores the name).
static func props_for(guest_id: String, form: String = "") -> Array:
	var value: Variant = table().get(guest_id, [])
	if value is Dictionary:
		var forms: Dictionary = value
		if forms.is_empty():
			return []
		var name := form if forms.has(form) else start_form(guest_id)
		return forms.get(name, [])
	return value


## Names of the guest's forms (empty for a one-form guest).
static func forms(guest_id: String) -> Array[String]:
	var out: Array[String] = []
	var value: Variant = table().get(guest_id, [])
	if value is Dictionary:
		for key: String in value:
			out.append(key)
	return out


## The form a guest starts in: DEFAULT_FORM when it has one, else its first form ("" for a
## one-form guest).
static func start_form(guest_id: String) -> String:
	var names := forms(guest_id)
	if names.is_empty():
		return ""
	return DEFAULT_FORM if names.has(DEFAULT_FORM) else names[0]


static func model_path(model: String) -> String:
	return MODELS_DIR + model + ".glb"


## Local transform of one prop under its anchor. hand_l mirrors the right-hand transform
## across the body's YZ plane (offset.x and the Y / Z rotations flip). arm_r / arm_l ride the whole
## arm (a cuff on the sleeve end turns fully with it); a prop is built for the right arm, and on
## the left it turns half round about Y, as the left arm mesh itself is baked.
static func prop_transform(entry: Dictionary) -> Transform3D:
	var off := _vec3(entry.get("offset", [0.0, 0.0, 0.0]))
	var rot := _vec3(entry.get("rotation_deg", [0.0, 0.0, 0.0]))
	if entry.get("anchor", "") == "hand_l":
		off.x = -off.x
		rot = Vector3(rot.x, -rot.y, -rot.z)
	var basis := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
	var xf := Transform3D(basis.scaled(Vector3.ONE * float(entry.get("scale", 1.0))), off)
	if entry.get("anchor", "") == "arm_l":
		xf = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * xf
	return xf


## Parents the guest's props under the anchors of a spirit driven by `rig` (SpiritRig adds the
## hand anchors) and switches the rig's holding arms to their steady carrying pose. Returns the
## props' shared toon material, or null when the guest wears nothing. The real lantern lights
## around the guest light the props (street_lights.gd); a prop that glows itself (a held
## lantern) adds a StreetLights light as its child.
static func attach(rig: SpiritRig, guest_id: String, mats: EdoMaterials, form: String = "") -> ShaderMaterial:
	var spirit_root := rig.node
	var entries := props_for(guest_id, form)
	if entries.is_empty():
		return null
	var material := mats.make_stall(Vector3.ZERO, Vector3.ZERO)
	for entry: Dictionary in entries:
		var path := model_path(str(entry.get("model", "")))
		var anchor := spirit_root.find_child(ANCHORS.get(entry.get("anchor", ""), ""), true, false) as Node3D
		if anchor == null or not ResourceLoader.exists(path):
			push_warning("GuestProps: %s has a bad prop %s" % [guest_id, entry])
			continue
		var prop := (load(path) as PackedScene).instantiate() as Node3D
		prop.name = "Prop_" + str(entry["model"])
		prop.transform = prop_transform(entry)
		prop.set_meta(PROP_META, true)
		anchor.add_child(prop)
		if entry.get("eyes", false):
			# eye shells take the face's own ink material and replace the open eyes
			rig.use_eyes(prop)
			continue
		mats.apply_stall(prop, material)
		if entry.has("light"):
			_add_light(prop, entry["light"])
		for motion in entry.get("animate", []):
			_add_motion(rig, prop, motion)
		_set_hold(rig, entry)
	return material


## Takes every prop attach() gave the guest off again and returns its rig to the base spirit's
## arms, shoulders and eyes (before attaching another form).
static func detach(rig: SpiritRig) -> void:
	for prop in rig.node.find_children("Prop_*", "Node3D", true, false):
		if prop.has_meta(PROP_META):
			prop.get_parent().remove_child(prop)
			prop.queue_free()
	rig.reset_props()


## Registers a moving part of the prop with the rig. Each "animate" item: "node" (the part's own
## node in the glb, built around its pivot), "type" ("spin" or "sway"), "axis" (local), "rate"
## (turns or swings per second), "deg" (sway amplitude), "phase" (start, degrees), "happy" and
## "moving" (rate multipliers). The rig moves it every frame.
static func _add_motion(rig: SpiritRig, prop: Node3D, motion: Dictionary) -> void:
	var node := prop.find_child(str(motion.get("node", "")), true, false) as Node3D
	if node == null:
		push_warning("GuestProps: %s has no moving part %s" % [prop.name, motion.get("node", "")])
		return
	rig.prop_motions.append({
		"node": node, "rest": node.basis, "type": str(motion.get("type", "sway")),
		"axis": _vec3(motion.get("axis", [0.0, 0.0, 1.0])).normalized(),
		"rate": float(motion.get("rate", 0.5)), "deg": float(motion.get("deg", 8.0)),
		"happy": float(motion.get("happy", 1.0)), "moving": float(motion.get("moving", 1.0)),
		"phase": deg_to_rad(float(motion.get("phase", 0.0))),
	})


## Switches the arms that hold this prop to its carrying pose: the hand it rides, or both arms
## for a prop on Anchor_Body with a "hold" (held in front, like the Drunkard's gourd; "hold_l" can
## give the left arm its own pose; a body prop without "hold", like a bow, is worn and leaves the
## arms alone). Only those arms leave
## the base animation, and only by "hold_blend"; "shoulder_turn_deg" brings both shoulders
## round toward the front so short arms can meet in front. A worn (hat) prop with "hold" sets
## both arms' pose without holding anything.
static func _set_hold(rig: SpiritRig, entry: Dictionary) -> void:
	var pose := _hold_pose(entry)
	var blend := clampf(float(entry.get("hold_blend", SpiritRig.HOLD_BLEND)), 0.0, 1.0)
	var anchor: String = entry["anchor"]
	if anchor == "body" and not entry.has("hold"):
		anchor = ""
	if anchor == "hand_r" or anchor == "body":
		rig.hold_r = true
		rig.hold_pose_r = pose
		rig.hold_blend_r = blend
	if anchor == "hand_l" or anchor == "body":
		rig.hold_l = true
		# a two-armed hold can give the left arm its own pose (a tilted gourd sits lower on one side)
		rig.hold_pose_l = _vec3(entry["hold_l"]) if anchor == "body" and entry.has("hold_l") else pose
		rig.hold_blend_l = blend
	if anchor == "hat" and entry.has("hold"):
		# a worn prop can set the guest's own arm pose (the Ninja's arms swept back as she darts)
		rig.hold_r = true
		rig.hold_l = true
		rig.hold_pose_r = pose
		rig.hold_pose_l = _vec3(entry["hold_l"]) if entry.has("hold_l") else pose
		rig.hold_blend_r = blend
		rig.hold_blend_l = blend
	if entry.has("shoulder_turn_deg"):
		rig.shoulder_turn = deg_to_rad(float(entry["shoulder_turn_deg"]))


## The carrying pose (raise, fwd, twist) for the arm holding this prop: the entry's "hold",
## or SpiritRig.HOLD_POSE.
static func _hold_pose(entry: Dictionary) -> Vector3:
	var h: Variant = entry.get("hold")
	if h is Array and (h as Array).size() == 3:
		return Vector3(float(h[0]), float(h[1]), float(h[2]))
	return SpiritRig.HOLD_POSE


## The light a guest carries (a glowing prop's PropLight), or null.
static func carried_light(spirit_root: Node3D) -> OmniLight3D:
	return spirit_root.find_child(LIGHT_NAME, true, false) as OmniLight3D


static func _add_light(prop: Node3D, spec: Variant) -> void:
	var at := prop.find_child("Anchor_Light", true, false) as Node3D
	if at == null or not spec is Dictionary:
		push_warning("GuestProps: %s has a light but no Anchor_Light" % prop.name)
		return
	var light := StreetLights.make(StreetLights.LANTERN, _vec3(spec.get("color", [1.0, 0.72, 0.42])),
			float(spec.get("energy", 1.0)))
	light.name = LIGHT_NAME
	light.shadow_enabled = false
	if spec.has("range"):
		light.omni_range = float(spec["range"])
	at.add_child(light)


static func _vec3(v: Variant) -> Vector3:
	if v is Array and (v as Array).size() == 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return Vector3.ZERO

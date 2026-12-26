extends RefCounted
## Per-guest props on the one shared Basic Spirit Guest (spirit_base.glb).
##
## Every guest keeps the same body, face, ink and animation; its identity comes from at most
## two props: one on the crown (Anchor_Hat, baked into the glb) and one in a hand
## (Anchor_Hand_R / Anchor_Hand_L, added by SpiritRig at the arm tips). Props are separate
## .glb files (tools/blender/build_props.py -> assets/models/prop_*.glb) parented to those
## anchors, so they follow every pose for free and any change to the base spirit reaches every
## guest. Which props a guest wears lives in assets/models/guest_props.json.
##
## Body colour is never set per guest: it is reserved for game state (StreetModels.guest_look).

const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const SpiritRig = preload("res://src/street3d/spirit_rig.gd")

const TABLE_PATH: String = "res://assets/models/guest_props.json"
const MODELS_DIR: String = "res://assets/models/"
const ANCHORS: Dictionary = {"hat": "Anchor_Hat", "hand_r": "Anchor_Hand_R", "hand_l": "Anchor_Hand_L"}
const KEYS: Array[String] = ["model", "anchor", "offset", "rotation_deg", "scale"]
const MAX_PROPS: int = 2
## Reach of the warm light the props pick up from the guest's nearest stall.
const LIGHT_RANGE: float = 3.0

static var _table: Dictionary = {}
static var _loaded: bool = false


## guest id -> Array of prop entries (Dictionaries), as authored.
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
				if not key.begins_with("_") and data[key] is Array:
					_table[key] = data[key]
		else:
			push_warning("GuestProps: %s is not a JSON object" % TABLE_PATH)
	return _table


static func props_for(guest_id: String) -> Array:
	return table().get(guest_id, [])


static func model_path(model: String) -> String:
	return MODELS_DIR + model + ".glb"


## Local transform of one prop under its anchor. hand_l mirrors the right-hand transform
## across the body's YZ plane (offset.x and the Y / Z rotations flip).
static func prop_transform(entry: Dictionary) -> Transform3D:
	var off := _vec3(entry.get("offset", [0.0, 0.0, 0.0]))
	var rot := _vec3(entry.get("rotation_deg", [0.0, 0.0, 0.0]))
	if entry.get("anchor", "") == "hand_l":
		off.x = -off.x
		rot = Vector3(rot.x, -rot.y, -rot.z)
	var basis := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
	return Transform3D(basis.scaled(Vector3.ONE * float(entry.get("scale", 1.0))), off)


## Parents the guest's props under the anchors of a spirit driven by `rig` (SpiritRig adds the
## hand anchors) and switches the rig's holding arms to their steady carrying pose. Returns the
## props' shared toon material, or null when the guest wears nothing; feed it light with
## light_props().
static func attach(rig: SpiritRig, guest_id: String, mats: EdoMaterials) -> ShaderMaterial:
	var spirit_root := rig.node
	var entries := props_for(guest_id)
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
		anchor.add_child(prop)
		mats.apply_stall(prop, material)
		match entry["anchor"]:
			"hand_r":
				rig.hold_r = true
			"hand_l":
				rig.hold_l = true
	return material


## Light a guest's props with its nearest stall's warm light (the edo_toon stall pools).
static func light_props(material: ShaderMaterial, lamp: Vector3, lamp_color: Vector3) -> void:
	var pos := PackedVector4Array()
	var cols := PackedVector3Array()
	pos.resize(EdoMaterials.LIGHT_SLOTS)
	cols.resize(EdoMaterials.LIGHT_SLOTS)
	pos.fill(Vector4(0.0, -50.0, 0.0, 1.0))
	cols.fill(Vector3.ZERO)
	pos[0] = Vector4(lamp.x, lamp.y, lamp.z, LIGHT_RANGE)
	cols[0] = lamp_color
	material.set_shader_parameter("lights", pos)
	material.set_shader_parameter("light_cols", cols)


static func _vec3(v: Variant) -> Vector3:
	if v is Array and (v as Array).size() == 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return Vector3.ZERO

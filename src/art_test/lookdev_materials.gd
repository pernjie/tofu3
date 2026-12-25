extends RefCounted
## Builds the Edo look-dev ShaderMaterials and assigns them to the imported glb trees.
##
## Every surface of the look-dev .glb files is overridden here (the glTF materials only
## exist for DCC previews):
##   stalls / lanterns  edo_toon (stall mode) + edo_outline next_pass (stall ink)
##   theatre Screen     shadow_screen
##   plinth             cobble_plinth + stall ink
##   spirit Body / Arm  edo_toon (spirit mode) + edo_outline (spirit body / arm ink)
##   spirit face shells edo_toon (flat ink mode), no outline (as the study)

const TOON_SHADER: Shader = preload("res://assets/shaders/edo_toon.gdshader")
const OUTLINE_SHADER: Shader = preload("res://assets/shaders/edo_outline.gdshader")
const SCREEN_SHADER: Shader = preload("res://assets/shaders/shadow_screen.gdshader")
const COBBLE_SHADER: Shader = preload("res://assets/shaders/cobble_plinth.gdshader")

const TOON_STALL: int = 0
const TOON_SPIRIT: int = 1
const TOON_INK: int = 2
const SPIRIT_INK_DARK_DUSK: Vector3 = Vector3(0.1176, 0.0863, 0.2039)  # #1e1634
const SPIRIT_INK_DARK_MIDNIGHT: Vector3 = Vector3(0.102, 0.0784, 0.1882)  # #1a1430
const SPIRIT_INK_LIGHT_DUSK: Vector3 = Vector3(0.3216, 0.2902, 0.5098)  # #524a82
const SPIRIT_INK_LIGHT_MIDNIGHT: Vector3 = Vector3(0.3529, 0.3216, 0.5647)  # #5a5290

## Every material that takes the shared midnight_blend.
var all_materials: Array[ShaderMaterial] = []
var stall_ink: ShaderMaterial
var plinth: ShaderMaterial
var screen: ShaderMaterial


func _init() -> void:
	stall_ink = _material(OUTLINE_SHADER, {"outline_mode": 0, "outline_px": 2.3, "outline_max": 0.032})
	plinth = _material(COBBLE_SHADER, {})
	plinth.next_pass = stall_ink
	screen = _material(SCREEN_SHADER, {"aspect": 2.32 / 1.6})


func make_stall(pip_on: Vector3, pip_off: Vector3) -> ShaderMaterial:
	var mat := _material(TOON_SHADER, {"toon_mode": TOON_STALL, "pip_on": pip_on, "pip_off": pip_off})
	mat.next_pass = stall_ink
	return mat


## Returns {body, body_ink, arm, arm_ink, face} for one spirit guest.
func make_spirit(rig_scale: float, rig_origin_y: float) -> Dictionary:
	var rig := {"rig_scale": rig_scale, "rig_origin_y": rig_origin_y}
	var ink := {
		"ink_dark_dusk": SPIRIT_INK_DARK_DUSK, "ink_dark_midnight": SPIRIT_INK_DARK_MIDNIGHT,
		"ink_light_dusk": SPIRIT_INK_LIGHT_DUSK, "ink_light_midnight": SPIRIT_INK_LIGHT_MIDNIGHT,
		"outline_max": 0.03 * rig_scale,
	}
	var body := _material(TOON_SHADER, _merge(rig, {"toon_mode": TOON_SPIRIT, "spirit_body": true}))
	var body_ink := _material(OUTLINE_SHADER, _merge(_merge(rig, ink), {"outline_mode": 1, "outline_px": 2.8}))
	body.next_pass = body_ink
	var arm := _material(TOON_SHADER, _merge(rig, {"toon_mode": TOON_SPIRIT, "spirit_body": false}))
	var arm_ink := _material(OUTLINE_SHADER, _merge(_merge(rig, ink), {"outline_mode": 2, "outline_px": 2.6}))
	arm.next_pass = arm_ink
	var face := _material(TOON_SHADER, {"toon_mode": TOON_INK})
	return {"body": body, "body_ink": body_ink, "arm": arm, "arm_ink": arm_ink, "face": face}


## Stall / lantern trees: every mesh gets the stall material, the puppet screen its own shader.
func apply_stall(root: Node, stall_material: ShaderMaterial) -> void:
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		mi.material_override = screen if mi.name == &"Screen" else stall_material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func apply_plinth(root: Node) -> void:
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_override = plinth


func apply_spirit(root: Node, spirit_set: Dictionary) -> void:
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.name == &"Body":
			mi.material_override = spirit_set["body"]
		elif String(mi.name).begins_with("Arm_"):
			mi.material_override = spirit_set["arm"]
		else:
			mi.material_override = spirit_set["face"]


func broadcast(param: StringName, value: Variant) -> void:
	for mat in all_materials:
		mat.set_shader_parameter(param, value)


func _material(shader: Shader, params: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for key in params:
		mat.set_shader_parameter(key, params[key])
	all_materials.append(mat)
	return mat


static func _merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	out.merge(b, true)
	return out

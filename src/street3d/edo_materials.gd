extends RefCounted
## Builds the Edo look-dev ShaderMaterials and assigns them to the imported glb trees.
##
## Every surface of the look-dev .glb files is overridden here (the glTF materials only
## exist for DCC previews):
##   stalls / lanterns  edo_toon (stall mode) + edo_outline next_pass (stall ink)
##   theatre Screen     shadow_screen
##   plinth             cobble_plinth + stall ink
##   spirit Body / Arm  edo_toon (spirit mode) + edo_outline (spirit body / arm ink)
##   critter Part_*     (ears, tail, paws) as the spirit arms
##   spirit face shells edo_toon (flat ink mode), no outline (as the study)
##   parade beasts      beast_paper (BeastRig) + edo_outline (beast ink, make_beast_ink)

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
## A parade beast's ink cap (world units): the guests' (0.03 x their rig scale 0.66), so the
## beasts' line weight matches the guests' at every distance.
const BEAST_OUTLINE_MAX: float = 0.0198

## Stall light rig shared by the look-dev scenes ([dusk, midnight] pairs; everything else
## lives in the shaders as *_dusk / *_midnight uniform pairs blended by midnight_blend).
const STALL_LIGHTING: Dictionary = {
	"tofu_glow": [Vector3(1.0, 0.62, 0.28), Vector3(1.0, 0.58, 0.24)],
	"tofu_hot": [Vector3(1.0, 0.42, 0.16), Vector3(1.0, 0.38, 0.14)],
	"screen_glow": [Vector3(1.0, 0.76, 0.42), Vector3(1.0, 0.72, 0.38)],
	"theatre_accent": [Vector3(0.96, 0.38, 0.36), Vector3(0.96, 0.34, 0.36)],
	"lantern_fresh": [Vector3(0.8, 1.0, 0.72), Vector3(0.76, 1.0, 0.7)],
	"lantern_exotic": [Vector3(1.0, 0.7, 0.32), Vector3(1.0, 0.66, 0.28)],
	"stall_light": [1.0, 1.3],
	"pool_k": [1.0, 1.35],
}
## Interior glow boost per tier (index = tier).
const TIER_BOOST: Array[float] = [0.0, 0.0, 0.05, 0.14]
## HDR lift on glowing surfaces (interiors, embers, chochin paper, lit pips) so only they cross
## the environment's glow threshold (street_3d_view.tscn: glow_hdr_threshold 1.0).
const EMISSIVE_HDR: float = 1.45
## Lantern paper centre below its eave hook.
const LANTERN_DROP: Vector3 = Vector3(0.0, -0.47, 0.0)
const TOFU_PIP_ON: Vector3 = Vector3(1.0, 0.9, 0.62)
const TOFU_PIP_OFF: Vector3 = Vector3(0.16, 0.1, 0.09)
const THEATRE_PIP_ON: Vector3 = Vector3(0.82, 0.98, 0.6)
const THEATRE_PIP_OFF: Vector3 = Vector3(0.14, 0.1, 0.1)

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
	var mat := _material(TOON_SHADER, {"toon_mode": TOON_STALL, "pip_on": pip_on, "pip_off": pip_off,
			"emissive_hdr": EMISSIVE_HDR})
	mat.next_pass = stall_ink
	return mat


## The ink outline of one Midnight parade beast (next_pass of its paper material, BeastRig):
## the guests' spirit ink, bent by the beast's walk, at a guest's line weight.
func make_beast_ink() -> ShaderMaterial:
	return _material(OUTLINE_SHADER, {
		"outline_mode": 3, "outline_px": 2.8, "outline_max": BEAST_OUTLINE_MAX,
		"ink_dark_dusk": SPIRIT_INK_DARK_DUSK, "ink_dark_midnight": SPIRIT_INK_DARK_MIDNIGHT,
		"ink_light_dusk": SPIRIT_INK_LIGHT_DUSK, "ink_light_midnight": SPIRIT_INK_LIGHT_MIDNIGHT,
	})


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


## A separate puppet-screen material (scenes with several theatres in different states).
func make_screen() -> ShaderMaterial:
	return _material(SCREEN_SHADER, {"aspect": 2.32 / 1.6})


## Stall / lantern trees: every mesh gets the stall material, the puppet screen its own shader
## (the shared `screen` unless a per-stall screen_material is given). Stall bodies cast shadows
## from the real lantern lights (street_lights.gd); lanterns and held props don't.
func apply_stall(root: Node, stall_material: ShaderMaterial, screen_material: ShaderMaterial = null,
		cast_shadows: bool = false) -> void:
	var screen_mat := screen_material if screen_material != null else screen
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		mi.material_override = screen_mat if mi.name == &"Screen" else stall_material
		mi.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func apply_plinth(root: Node) -> void:
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_override = plinth


func apply_spirit(root: Node, spirit_set: Dictionary) -> void:
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.name == &"Body":
			mi.material_override = spirit_set["body"]
		elif String(mi.name).begins_with("Arm_") or String(mi.name).begins_with("Part_"):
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

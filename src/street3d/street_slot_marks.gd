extends RefCounted
## The Night's slot marks painted on the street (BoardView.show_slot_marks): one flat mark per
## slot status, on the terrace under the pad, so it shows from the start of the Night on an
## empty pad and stays visible beside the stall built there. Nothing goes on the stall itself.
##
## Each slot status has its own look, keyed on its id in STYLES; a status without an entry
## takes its effect type's look (FALLBACK), so a new hero's slot status shows at once and can
## get a mark of its own by adding an entry. Drawn by slot_mark.gdshader (the modes below).
##
##   bright_star   vermilion lacquer corner brackets with gold lines and a gold mon coin inlaid
##                 at the pad centre (the coin is hidden under a stall, the brackets peek out)
##   dark_star     a ragged soot scorch with flecked ash round it, spilling past the pad
##
## Greys are warm: the moonlight turns a neutral grey lavender (as on Stone Stacking's cairn).

const SHADER: Shader = preload("res://src/street3d/slot_mark.gdshader")
const MODE_GILT_CORNERS: int = 0
const MODE_SOOT: int = 1
const STYLES: Dictionary = {
	"bright_star": {"mode": MODE_GILT_CORNERS, "ink": Color(0.84, 0.27, 0.15), "accent": Color(0.97, 0.76, 0.36),
		"coin": true, "self_lit": 0.6},
	"dark_star": {"mode": MODE_SOOT, "ink": Color(0.15, 0.12, 0.1), "accent": Color(0.74, 0.61, 0.46),
		"coin": false, "self_lit": 0.5},
}
## The look for a status with no STYLES entry, by effect type.
const FALLBACK: Dictionary = {"buff": "bright_star", "debuff": "dark_star"}
## Just above the pad, and drawn under the placement highlights.
const LIFT: float = 0.03
const RENDER_PRIORITY: int = -1
## Quad half-size beyond the pad: room for the brackets, the glow and the soot spilling out
## beside a stall, yet short of the next pad (0.82 away) and on the terrace (the step down to
## the walkway is 0.18 in front of the pad).
const MARGIN: Vector2 = Vector2(0.8, 0.2)

var _root: Node3D
var _mats: Dictionary = {}  # style id -> ShaderMaterial, shared by every mark of that style
var _all_materials: Array[ShaderMaterial]


## `all_materials` takes each new material (EdoMaterials.all_materials), so the view's
## midnight_blend / anim_time broadcast reaches the marks.
func _init(parent: Node3D, all_materials: Array[ShaderMaterial]) -> void:
	_root = Node3D.new()
	_root.name = "SlotMarks"
	parent.add_child(_root)
	_all_materials = all_materials


func clear() -> void:
	for child in _root.get_children():
		child.free()


## Paints `status_def`'s mark on the pad centred at `pad_centre` (ground level).
func add(status_def: StatusEffectDefinition, pad_centre: Vector3, pad_half: Vector2) -> void:
	var quad := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = (pad_half + MARGIN) * 2.0
	quad.mesh = plane
	quad.material_override = _material(style_id(status_def), pad_half)
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.position = pad_centre + Vector3(0.0, LIFT, 0.0)
	_root.add_child(quad)


## The STYLES entry drawn for a status.
static func style_id(status_def: StatusEffectDefinition) -> String:
	return status_def.id if STYLES.has(status_def.id) else FALLBACK.get(status_def.effect_type, "bright_star")


func _material(id: String, pad_half: Vector2) -> ShaderMaterial:
	if not _mats.has(id):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.render_priority = RENDER_PRIORITY
		var style: Dictionary = STYLES[id]
		for key: String in style:
			mat.set_shader_parameter(key, style[key])
		_all_materials.append(mat)
		_mats[id] = mat
	var mat: ShaderMaterial = _mats[id]
	mat.set_shader_parameter("pad_half", pad_half)
	mat.set_shader_parameter("quad_half", pad_half + MARGIN)
	return mat

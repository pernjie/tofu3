extends RefCounted
## The Night's slot marks painted on the street (BoardView.show_slot_marks): one flat mark per
## slot status, on the terrace under the pad, so it shows from the start of the Night on an
## empty pad and stays visible beside the stall built there. Nothing goes on the stall itself.
##
## Each slot status has its own look, keyed on its id in STYLES; a status without an entry
## takes its effect type's look (FALLBACK), so a new hero's slot status shows at once and can
## get a mark of its own by adding an entry. Drawn by slot_mark.gdshader (the modes below).
##
## Both marks carry their meaning in bold corner brackets just outside the pad, so they read the
## same round a built stall as on an empty pad; the centre motif shows on an empty pad only.
##
##   bright_star   vermilion lacquer brackets with gold lines, a gold mon coin at the centre
##   dark_star     funeral-white brackets with ash lines (white is mourning), thin cracks in the pad
##
## Whites and greys lean green-cool: the moonlight turns a neutral grey lavender.

const SHADER: Shader = preload("res://src/street3d/slot_mark.gdshader")
const MODE_COIN: int = 0
const MODE_CRACKS: int = 1
const STYLES: Dictionary = {
	"bright_star": {"mode": MODE_COIN, "ink": Color(0.84, 0.27, 0.15), "accent": Color(0.97, 0.76, 0.36),
		"self_lit": 0.6},
	"dark_star": {"mode": MODE_CRACKS, "ink": Color(0.86, 0.92, 0.88), "accent": Color(0.52, 0.57, 0.55),
		"self_lit": 0.75},
}
## The look for a status with no STYLES entry, by effect type.
const FALLBACK: Dictionary = {"buff": "bright_star", "debuff": "dark_star"}
## Just above the pad, and drawn under the placement highlights.
const LIFT: float = 0.03
const RENDER_PRIORITY: int = -1
## Quad half-size beyond the pad: room for the brackets (slot_mark.gdshader), half the gap to the
## next pad (0.82), so neighbouring marks never overlap, and on the terrace (the step down to the
## walkway is 0.18 in front of the pad).
const MARGIN: Vector2 = Vector2(0.41, 0.15)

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
	return mat

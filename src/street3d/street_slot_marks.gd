extends RefCounted
## The Night's slot marks on the street (BoardView.show_slot_marks): one mark per slot status on
## the terrace under the pad, so it shows from the start of the Night on an empty pad and round
## the base of the stall built there. Each mark is a ground decal spilling a little past the pad
## (slot_mark.gdshader) and a few GPU particles over it (slot_mark_particles.gdshader moves them,
## slot_mark_sprite.gdshader draws them).
##
## Nothing lights or touches the stall: the decal and sprites are unshaded and additive (the pool
## darkens the ground only) and write no depth, and there is no real light, so a stall's own
## lighting keeps meaning "a guest can use this".
##
## Each slot status has its own look, keyed on its id in STYLES; a status without an entry takes
## its effect type's look (FALLBACK), so a new hero's slot status shows at once and can get a
## look of its own by adding an entry.
##
##   bright_star   MODE_GLOW: the pad lit warm gold from underneath, the light spilling onto the
##                 street, a few gold motes rising slowly from its edge and twinkling
##   dark_star     MODE_POOL: a shadowy pool creeping past the pad, thin cracks glowing faintly,
##                 small pale blue-green ghost fires (onibi) drifting low over it, flickering
##
## The ghost fire stays blue-green and over its pool, never lavender (the guests' colour): its
## additive teal turns a pale blue over the violet street, so it leans green.

const GROUND_SHADER: Shader = preload("res://src/street3d/slot_mark.gdshader")
const MOTION_SHADER: Shader = preload("res://src/street3d/slot_mark_particles.gdshader")
const SPRITE_SHADER: Shader = preload("res://src/street3d/slot_mark_sprite.gdshader")
const MODE_GLOW: int = 0
const MODE_POOL: int = 1
## Shader parameters of the ground decal and the sprites.
const STYLES: Dictionary = {
	"bright_star": {"mode": MODE_GLOW, "tint": Color(1.0, 0.68, 0.26), "core": Color(1.0, 0.94, 0.72)},
	"dark_star": {"mode": MODE_POOL, "tint": Color(0.28, 0.95, 0.68), "core": Color(0.8, 1.0, 0.9)},
}
## The look for a status with no STYLES entry, by effect type.
const FALLBACK: Dictionary = {"buff": "bright_star", "debuff": "dark_star"}
## Particles per mark by mode: how many, and each one's life in seconds.
const PARTICLES: Dictionary = {
	MODE_GLOW: {"amount": 12, "lifetime": 4.5},
	MODE_POOL: {"amount": 7, "lifetime": 5.5},
}
## Just above the pad's inlays, and drawn under the placement highlights.
const LIFT: float = 0.05
const RENDER_PRIORITY: int = -1
## The decal's reach past the pad's left / right edges, its back and its front: into the gap to
## the next pad (0.82; neighbouring marks only meet where both have faded out), and furthest in
## front, over the step and onto the walkway, the ground that shows in front of a stall.
const SPILL: Vector3 = Vector3(0.55, 0.35, 1.1)
## Height the particles stay within (the motes' rise).
const PARTICLE_HEIGHT: float = 2.2

var _root: Node3D
var _mats: Dictionary = {}  # style id -> {ground, motion, sprite} materials, shared by its marks
var _sprite_quad := QuadMesh.new()
var _all_materials: Array[ShaderMaterial]


## `all_materials` takes each new decal material (EdoMaterials.all_materials), so the view's
## anim_time broadcast reaches the marks.
func _init(parent: Node3D, all_materials: Array[ShaderMaterial]) -> void:
	_root = Node3D.new()
	_root.name = "SlotMarks"
	parent.add_child(_root)
	_all_materials = all_materials


func clear() -> void:
	for child in _root.get_children():
		child.free()


## Puts `status_def`'s mark on the pad centred at `pad_centre` (ground level).
func add(status_def: StatusEffectDefinition, pad_centre: Vector3, pad_half: Vector2) -> void:
	var id := style_id(status_def)
	var mats: Dictionary = _materials(id, pad_half)
	var mark := Node3D.new()
	mark.position = pad_centre + Vector3(0.0, LIFT, 0.0)
	_root.add_child(mark)

	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var plane := PlaneMesh.new()
	plane.size = Vector2(pad_half.x + SPILL.x, pad_half.y + (SPILL.y + SPILL.z) * 0.5) * 2.0
	plane.center_offset = Vector3(0.0, 0.0, (SPILL.z - SPILL.y) * 0.5)
	ground.mesh = plane
	ground.material_override = mats["ground"]
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.add_child(ground)

	var particles := GPUParticles3D.new()
	particles.name = "Particles"
	var settings: Dictionary = PARTICLES[STYLES[id]["mode"]]
	particles.amount = settings["amount"]
	particles.lifetime = settings["lifetime"]
	particles.preprocess = settings["lifetime"]
	particles.randomness = 0.5
	particles.local_coords = true
	particles.process_material = mats["motion"]
	particles.draw_pass_1 = _sprite_quad
	particles.material_override = mats["sprite"]
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reach := Vector3(pad_half.x + SPILL.x + 0.5, 0.0, pad_half.y + SPILL.z + 0.5)
	particles.visibility_aabb = AABB(-reach, reach * 2.0 + Vector3(0.0, PARTICLE_HEIGHT, 0.0))
	mark.add_child(particles)


## The STYLES entry drawn for a status.
static func style_id(status_def: StatusEffectDefinition) -> String:
	return status_def.id if STYLES.has(status_def.id) else FALLBACK.get(status_def.effect_type, "bright_star")


func _materials(id: String, pad_half: Vector2) -> Dictionary:
	if not _mats.has(id):
		var style: Dictionary = STYLES[id]
		var ground := _material(GROUND_SHADER, style)
		ground.set_shader_parameter("spill", SPILL)
		ground.render_priority = RENDER_PRIORITY
		_all_materials.append(ground)
		_mats[id] = {
			"ground": ground,
			"motion": _material(MOTION_SHADER, {"mode": style["mode"], "spill": SPILL}),
			"sprite": _material(SPRITE_SHADER, style),
		}
	var mats: Dictionary = _mats[id]
	for key: String in ["ground", "motion"]:
		(mats[key] as ShaderMaterial).set_shader_parameter("pad_half", pad_half)
	return mats


static func _material(shader: Shader, params: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for key: String in params:
		mat.set_shader_parameter(key, params[key])
	return mat

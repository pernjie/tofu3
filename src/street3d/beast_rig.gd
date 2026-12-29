extends RefCounted
## Drives one Midnight parade beast (assets/models/beast_<species>.glb, tools/blender/build_beast.py):
## a glowing paper-lantern animal, not a guest or a spirit (docs/art-direction.md, "Midnight
## parade beasts"). It stands in for SpiritRig in StreetGuest, with the same fields the street reads
## (state, stand_pos, yaw, travel_trail, root_world, head_y).
##
## Its ink is the guests' (EdoMaterials.make_beast_ink), so the beasts and guests share one line.
## The body is one mesh; its legs, tail and head bend in the shader (beast_walk.gdshaderinc), which
## this rig drives: the trot's phase advances with the distance walked, so the feet keep pace with
## the ground at any speed, and eases between walking and resting (a slow tail sway, the head
## looking about). A happy beast gives a little hop. A small warm lamp inside lights the street
## around it, as a paper lantern would.

const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const PAPER_SHADER: Shader = preload("res://assets/shaders/beast_paper.gdshader")
const PIVOTS: Array[String] = ["leg_fr", "leg_fl", "leg_br", "leg_bl", "tail_root", "neck"]
## How each species' tail moves (radians), also from the extras.
const TAIL_MOTION: Array[String] = ["tail_sway", "tail_lift"]
## Distance (glb units, at scale 1) the beast covers in one trot cycle.
const STRIDE: float = 0.6
## How quickly it eases between walking and resting (per second).
const WALK_EASE: float = 5.0
const LAMP_COLOR: Color = Color(1.0, 0.72, 0.42)
const LAMP_ENERGY: float = 0.7
const LAMP_RANGE: float = 1.8

var node: Node3D
var state: String = "idle"
var phase: float = 0.0
var stand_pos: Vector3 = Vector3.ZERO
var yaw: float = 0.0
## Body-space travel direction while walking (StreetGuest sets it; zero at rest).
var travel_trail: Vector3 = Vector3.ZERO
## Ground point under the beast (contact shadow).
var root_world: Vector3 = Vector3.ZERO
## Height of the head above the feet (glb units), for picking and floating feedback.
var head_y: float = 1.0
## Unused (a beast wears no props); kept so StreetGuest can treat every rig alike.
var prop_grow: float = 1.0
var paper: ShaderMaterial
var ink: ShaderMaterial
var lamp: OmniLight3D
var _stride: float = 0.0
var _walk: float = 0.0
var _last_pos: Vector3 = Vector3.INF
var _last_t: float = -1.0


func _init(p_node: Node3D, mats: EdoMaterials, cfg: Dictionary = {}) -> void:
	node = p_node
	state = cfg.get("state", "idle")
	phase = cfg.get("phase", 0.0)
	stand_pos = cfg.get("pos", Vector3.ZERO)
	yaw = cfg.get("yaw", 0.0)
	paper = ShaderMaterial.new()
	paper.shader = PAPER_SHADER
	ink = mats.make_beast_ink()
	paper.next_pass = ink
	var base := node.find_child("BeastBase", true, false) as Node3D
	var extras: Dictionary = base.get_meta("extras", {}) if base else {}
	for key in PIVOTS:
		if extras.has(key):
			var p: Array = extras[key]
			_set_both(key, Vector3(p[0], p[1], p[2]))
	for key in TAIL_MOTION:
		if extras.has(key):
			_set_both(key, float(extras[key]))
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = paper
		head_y = maxf(head_y, mesh.get_aabb().end.y * 0.82)
	lamp = OmniLight3D.new()
	lamp.light_color = LAMP_COLOR
	lamp.light_energy = LAMP_ENERGY
	lamp.omni_range = LAMP_RANGE
	lamp.shadow_enabled = false
	lamp.position = Vector3(0.0, 0.55, 0.0)
	node.add_child(lamp)


func set_state(value: String) -> void:
	state = value


func update(t: float) -> void:
	var tt := t + phase
	var dt := 0.0 if _last_t < 0.0 else clampf(tt - _last_t, 0.0, 0.1)
	_last_t = tt
	# the trot keeps pace with the ground: its phase advances with the distance walked
	var scale := maxf(absf(node.scale.y), 0.05)
	var step := Vector2(stand_pos.x - _last_pos.x, stand_pos.z - _last_pos.z)
	var moved := 0.0 if _last_pos == Vector3.INF else step.length()
	_last_pos = stand_pos
	_stride = fmod(_stride + moved / (STRIDE * scale) * TAU, TAU)
	var walking := travel_trail.length() > 0.001 or moved > 1e-4
	_walk = move_toward(_walk, 1.0 if walking else 0.0, dt * WALK_EASE)
	var hop := 0.0
	if state == "happy" and not walking:
		hop = 0.09 * scale * pow(absf(sin(tt * 6.0)), 0.8)
	root_world = stand_pos
	node.transform = Transform3D(Basis(Vector3.UP, yaw), stand_pos + Vector3(0.0, hop, 0.0))
	_set_both("stride_phase", _stride)
	_set_both("walk", smoothstep(0.0, 1.0, _walk))
	_set_both("idle_time", tt)


func _set_both(key: String, value: Variant) -> void:
	paper.set_shader_parameter(key, value)
	ink.set_shader_parameter(key, value)

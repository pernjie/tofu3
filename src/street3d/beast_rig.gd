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
## looking about). The face lives like the guests': the head looks ahead and glances at the camera
## now and then, the eyes blink, and a happy beast (its boon given) turns to the camera with happy
## eyes and a little hop; a beast that bows (the Kappa, whose glb has a bow_root) bows deeply
## instead, spilling the water from its dish. A small warm lamp inside lights the street around it,
## as a paper lantern would.

const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const PAPER_SHADER: Shader = preload("res://assets/shaders/beast_paper.gdshader")
const PIVOTS: Array[String] = ["leg_fr", "leg_fl", "leg_br", "leg_bl", "tail_root", "neck", "trunk_root",
		"bow_root", "splash_root"]
## How each species moves (its tail, spine and float), also from the extras.
const TAIL_MOTION: Array[String] = ["tail_sway", "tail_lift", "tail_flutter", "wriggle", "wriggle_up", "hover",
		"waddle", "hop", "stride_swing"]
## Distance (glb units, at scale 1) the beast covers in one trot cycle.
const STRIDE: float = 0.6
## How quickly it eases between walking and resting (per second).
const WALK_EASE: float = 5.0
const LAMP_COLOR: Color = Color(1.0, 0.72, 0.42)
const LAMP_ENERGY: float = 0.7
const LAMP_RANGE: float = 1.8
## Seconds between glances at the camera (random in this range), how long one lasts, and how fast
## the head turns (per second).
const GLANCE_GAP: Vector2 = Vector2(3.0, 6.5)
const GLANCE_HOLD: float = 1.3
const GLANCE_TURN: float = 3.0
## How fast a trunk lifts to sniff while the beast is happy, and lowers after (per second).
const SNIFF_EASE: float = 4.0
## How long a bow takes (seconds), and when in it the dish spills (fractions of the bow).
const BOW_TIME: float = 1.6
const SPILL: Vector2 = Vector2(0.22, 0.62)
## Seconds between blinks (random in this range) and how long one takes.
const BLINK_GAP: Vector2 = Vector2(2.5, 5.5)
const BLINK_TIME: float = 0.16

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
## The open eyes and the happy arcs shown in their place (separate meshes in the glb).
var eyes: Node3D
var happy_eyes: Node3D
var _stride: float = 0.0
var _walk: float = 0.0
var _last_pos: Vector3 = Vector3.INF
var _last_t: float = -1.0
var _glance: float = 0.0
var _sniff: float = 0.0
var _glance_until: float = -1.0
var _next_glance: float = 0.0
var _blink_at: float = -1.0
var _next_blink: float = 0.0
var _rng := RandomNumberGenerator.new()
## A beast that bows when it is happy (its glb has a bow_root), and when its bow began (-1: none).
var bows: bool = false
var _bow_at: float = -1.0


func _init(p_node: Node3D, mats: EdoMaterials, cfg: Dictionary = {}) -> void:
	node = p_node
	state = cfg.get("state", "idle")
	phase = cfg.get("phase", 0.0)
	stand_pos = cfg.get("pos", Vector3.ZERO)
	yaw = cfg.get("yaw", 0.0)
	# each beast keeps its own rhythm of glances and blinks
	_rng.seed = hash(phase) ^ node.get_instance_id()
	_next_glance = _rng.randf_range(1.0, GLANCE_GAP.y)
	_next_blink = _rng.randf_range(0.5, BLINK_GAP.y)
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
	bows = extras.has("bow_root")
	for key in TAIL_MOTION:
		if extras.has(key):
			_set_both(key, float(extras[key]))
	# a cloud's billows: x, y, z, radius each
	if extras.has("puffs"):
		var flat: Array = extras["puffs"]
		var puffs: Array[Vector4] = []
		for i in range(0, flat.size() - 3, 4):
			puffs.append(Vector4(flat[i], flat[i + 1], flat[i + 2], flat[i + 3]))
		_set_both("puffs", puffs)
		_set_both("puff_count", puffs.size())
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = paper
		head_y = maxf(head_y, mesh.get_aabb().end.y * 0.82)
	eyes = node.find_child("Eyes", true, false) as Node3D
	happy_eyes = node.find_child("HappyEyes", true, false) as Node3D
	if happy_eyes:
		happy_eyes.visible = false
	lamp = OmniLight3D.new()
	lamp.light_color = LAMP_COLOR
	lamp.light_energy = LAMP_ENERGY
	lamp.omni_range = LAMP_RANGE
	lamp.shadow_enabled = false
	lamp.position = Vector3(0.0, 0.55, 0.0)
	node.add_child(lamp)


func set_state(value: String) -> void:
	# a bowing beast bows as it turns happy (it has just met a guest)
	if bows and value == "happy" and state != "happy":
		_bow_at = _last_t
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
	_update_bow(tt)
	if state == "happy" and not walking and not bows:
		hop = 0.09 * scale * pow(absf(sin(tt * 6.0)), 0.8)
	root_world = stand_pos
	node.transform = Transform3D(Basis(Vector3.UP, yaw), stand_pos + Vector3(0.0, hop, 0.0))
	_set_both("stride_phase", _stride)
	_set_both("walk", smoothstep(0.0, 1.0, _walk))
	_set_both("idle_time", tt)
	_update_face(tt, dt)


## A bow: it tips forward from the hips and back up over BOW_TIME, the dish spilling in the middle.
func _update_bow(tt: float) -> void:
	if not bows:
		return
	if _bow_at < 0.0 and state == "happy":
		_bow_at = tt
	var k := (tt - _bow_at) / BOW_TIME if _bow_at >= 0.0 else -1.0
	if k > 1.0:
		k = -1.0
	var bend := smoothstep(0.05, 0.3, k) * (1.0 - smoothstep(0.62, 0.88, k)) if k >= 0.0 else 0.0
	var spill := clampf((k - SPILL.x) / (SPILL.y - SPILL.x), 0.0, 1.0) if k > SPILL.x and k < SPILL.y else 0.0
	_set_both("bow", bend)
	_set_both("splash", spill)


## Glances, blinks and happy eyes (see the class notes).
func _update_face(tt: float, dt: float) -> void:
	var happy := state == "happy"
	if tt >= _next_glance:
		_glance_until = tt + GLANCE_HOLD
		_next_glance = tt + GLANCE_HOLD + _rng.randf_range(GLANCE_GAP.x, GLANCE_GAP.y)
	var looking := happy or tt < _glance_until
	_glance = move_toward(_glance, 1.0 if looking else 0.0, dt * GLANCE_TURN)
	if tt >= _next_blink:
		_blink_at = tt
		_next_blink = tt + _rng.randf_range(BLINK_GAP.x, BLINK_GAP.y)
	var k := (tt - _blink_at) / BLINK_TIME
	var blink := 1.0 - absf(k * 2.0 - 1.0) if k >= 0.0 and k <= 1.0 else 0.0
	_set_both("glance", smoothstep(0.0, 1.0, _glance))
	# a trunk (the Baku's) lifts to sniff up the bad dream while it is happy
	_sniff = move_toward(_sniff, 1.0 if happy else 0.0, dt * SNIFF_EASE)
	_set_both("sniff", smoothstep(0.0, 1.0, _sniff))
	_set_both("blink", blink)
	# happy eyes swap in whole, as the guests' do
	if eyes and happy_eyes:
		eyes.visible = not happy
		happy_eyes.visible = happy


func _set_both(key: String, value: Variant) -> void:
	paper.set_shader_parameter(key, value)
	ink.set_shader_parameter(key, value)

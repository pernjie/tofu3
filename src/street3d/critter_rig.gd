extends "res://src/street3d/spirit_rig.gd"
## Drives one spirit critter (assets/models/critter_<species>.glb, tools/blender/build_critter.py):
## the small floating spirit animals that guests summon (the Cat Lady's Cat first).
##
## Same face, blink, gaze, body gradient, ink and drip billow as the guests (it reuses SpiritRig's
## face code and the spirit shaders), with its own body moves: a soft floating bob that turns
## into little hops when happy, ears that twitch, perk forward when curious and fold back in a
## happy wiggle, a wisp that swims with a wave running from root to tip (faster when happy or moving;
## a species with a separate tail sways it too), and a right paw that beckons
## like a maneki-neko when happy. It has no arms, so it holds no props.

## Float gap between the lowest point and the floor (glb units).
const CRITTER_GAP: float = 0.16
## Body-local point the pose rotations turn about (the middle of the loaf).
const CRITTER_PIVOT: Vector3 = Vector3(0.0, -0.2, -0.15)
const EAR_NAMES: Array[String] = ["Part_Ear_R", "Part_Ear_L"]
## Arm-cover uniforms for the body ink, parked far away (a critter has no arm roots to hide).
const NO_ARM: Vector3 = Vector3(0.0, 100.0, 0.0)
## The wisp wave speeds up this much while the critter travels along the street.
const WAVE_MOVING: float = 1.5

## Body-space height of the lowest point (glb origin), from the glb's extras.
var origin_y: float = -0.64
var _ears: Array[Node3D] = []
var _ear_rest: Array[Transform3D] = []
var _tail: Node3D
var _tail_rest: Transform3D
var _paws: Array[Node3D] = []
var _paw_rest: Array[Transform3D] = []
var _tail_phase: float = 0.0
var _beckon: float = 0.0
## The wisp wave this frame (amplitude in body units, rate), mirrored by deform_local.
var wave: Vector2 = Vector2.ZERO


func _bind_parts() -> void:
	var base := node.find_child("CritterBase", true, false) as Node3D
	var extras: Dictionary = base.get_meta("extras", {}) if base else {}
	origin_y = extras.get("rig_origin_y", origin_y)
	for ear_name in EAR_NAMES:
		var ear := node.find_child(ear_name, true, false) as Node3D
		_ears.append(ear)
		_ear_rest.append(ear.transform)
	_tail = node.find_child("Part_Tail", true, false) as Node3D
	if _tail:
		_tail_rest = _tail.transform
	for paw_name in ["Part_Paw_R", "Part_Paw_L"]:
		var paw := node.find_child(paw_name, true, false) as Node3D
		_paws.append(paw)
		_paw_rest.append(paw.transform)
	for i in range(1, 4):
		var tip := node.find_child("Anchor_HemTip_%d" % i, true, false) as Node3D
		if tip:
			_hem_tips.append(tip.position / RIG_SCALE + Vector3(0.0, origin_y, 0.0))
	head_y = CRITTER_GAP - origin_y * RIG_SCALE


## CPU replica of the shader body deform (the guests' billow plus the wisp wave), for the motes.
func deform_local(p: Vector3, s: float, th: float) -> Vector3:
	var out := super(p, s, th)
	var w := clampf(((s - 0.68) / 1.2 - 0.6) / 0.4, 0.0, 1.0)
	if wave.x <= 0.0 or w <= 0.0:
		return out
	var ph := s * 13.0 - (pose_time + phase) * wave.y * 4.2
	var a := wave.x * pow(w, 1.4)
	return out + Vector3(0.3 * a * sin(ph * 0.5 + 1.3), a * sin(ph), 0.0)


func body_to_world(p: Vector3) -> Vector3:
	return node.global_transform * ((p - Vector3(0.0, origin_y, 0.0)) * RIG_SCALE)


func update(t: float, _lantern_pos: Vector3 = Vector3.ZERO, _lantern_color: Vector3 = Vector3.ZERO,
		_flicker: float = 1.0) -> void:
	var tt := t + phase
	var dt := 0.0 if _last_t < 0.0 else clampf(tt - _last_t, 0.0, 0.1)
	pose_time = tt
	var p := critter_pose(state, tt)
	var base_r := Basis(Vector3.UP, yaw)
	var origin: Vector3 = stand_pos + Vector3(0.0, CRITTER_GAP, 0.0) + base_r * (p["pos"] * RIG_SCALE)
	root_world = origin + Vector3(0.0, -origin_y * RIG_SCALE, 0.0)
	var r := _euler(p["yaw"], p["pitch"], p["roll"])
	var pivot := (CRITTER_PIVOT - Vector3(0.0, origin_y, 0.0)) * RIG_SCALE
	node.transform = (Transform3D(base_r, origin) * Transform3D(Basis.IDENTITY, pivot)
			* Transform3D(r, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -pivot))

	# drip trail (body units), as the guest's hem
	var pp := critter_pose(state, tt - 0.32)
	var trail_w: Vector3 = (p["pos"] - pp["pos"]) * -0.95 + p["trail"] + travel_trail
	if trail_w.length() > 0.18:
		trail_w = trail_w * (0.18 / trail_w.length())
	trail = r.transposed() * trail_w
	var pq := critter_pose(state, tt - 0.09)
	var lag := Vector2(
		clampf(-(p["yaw"] - pq["yaw"]) * 0.22, -0.03, 0.03),
		clampf(-(p["pos"].y - pq["pos"].y) * 0.25 - (p["pitch"] - pq["pitch"]) * 0.15, -0.02, 0.02))
	var h: Vector3 = p["hem"]
	hem = Vector4(h.x, h.y, h.z, 1.0)

	_animate_parts(tt, dt, p)
	_animate_props(tt)
	_apply_face(tt, p, lag)
	var moving := travel_trail.length() > 0.01
	wave = Vector2(p["wave"], float(p["wave_rate"]) * (WAVE_MOVING if moving else 1.0))
	for mat in body_materials:
		mat.set_shader_parameter("anim_time", tt)
		mat.set_shader_parameter("hem", hem)
		mat.set_shader_parameter("trail", trail)
		mat.set_shader_parameter("wisp_wave", wave.x)
		mat.set_shader_parameter("wisp_rate", wave.y)
	if body_ink:
		body_ink.set_shader_parameter("arm_o0", NO_ARM)
		body_ink.set_shader_parameter("arm_o1", NO_ARM)


func _animate_parts(tt: float, dt: float, p: Dictionary) -> void:
	# ears: perk (+ forward, - folded back), droop (tips out and down), plus a quick twitch now and then
	var perk: float = p["ear_perk"]
	var droop: float = p["ear_droop"]
	for i in _ears.size():
		var side := 1.0 if i == 0 else -1.0
		var twitch := _twitch(tt, 3.1 + 1.3 * i, 0.37 * i + 0.2) * float(p["twitch"])
		var b := Basis(Vector3.BACK, -side * (droop + 0.35 * twitch)) * Basis(Vector3.RIGHT, perk - 0.25 * twitch)
		_ears[i].transform = Transform3D(_ear_rest[i].basis * b, _ear_rest[i].origin)
	# tail: a sway whose phase accumulates, so a change of speed never makes it jump
	var moving := travel_trail.length() > 0.01
	var rate: float = p["tail_rate"] * (1.6 if moving else 1.0)
	_tail_phase = fmod(_tail_phase + TAU * rate * dt, TAU)
	var sway: float = p["tail_amp"] * sin(_tail_phase)
	var curl: float = p["tail_lift"] + 0.06 * sin(_tail_phase * 2.0 + 0.6)
	if _tail:
		_tail.transform = Transform3D(_tail_rest.basis * Basis(Vector3.UP, sway) * Basis(Vector3.RIGHT, -curl),
			_tail_rest.origin)
	# paws: the right one beckons when happy (eased in and out), both bob a little with the float
	var want := 1.0 if state == "happy" else 0.0
	_beckon = move_toward(_beckon, want, dt * 4.0)
	var beck := smoothstep(0.0, 1.0, _beckon)
	var wave := beck * (1.05 + 0.4 * sin(tt * 9.0))
	_paws[0].transform = Transform3D(_paw_rest[0].basis * Basis(Vector3.RIGHT, -wave - p["paw"]) *
			Basis(Vector3.BACK, 0.25 * beck), _paw_rest[0].origin)
	_paws[1].transform = Transform3D(_paw_rest[1].basis * Basis(Vector3.RIGHT, -p["paw"] * 0.8),
			_paw_rest[1].origin)


## The guest's face code, plus the nose, which rides with the mouth so the two stay one shape.
func _apply_face(tt: float, p: Dictionary, lag: Vector2) -> void:
	super(tt, p, lag)
	var gaze: Vector2 = p["gaze"]
	_place("Nose", lag.x * 1.15 + gaze.x * 0.03, lag.y * 1.2 + gaze.y * 0.02, Vector3.ONE)


## 0..1 pulse: a quick ear flick every `period` seconds (offset by `seed_value`).
static func _twitch(t: float, period: float, seed_value: float) -> float:
	var ph := fmod(t / period + seed_value, 1.0)
	return sin(PI * clampf(ph / 0.08, 0.0, 1.0)) if ph < 0.08 else 0.0


## Critter pose library. Body units: pos is the float offset; ear_perk / ear_droop / tail_* / paw in
## radians.
static func critter_pose(pose_name: String, t: float) -> Dictionary:
	match pose_name:
		"peeking":
			return {
				"pos": Vector3(0.0, 0.03 * sin(t * 1.8), 0.06),
				"yaw": 0.3 + 0.05 * sin(t * 0.9), "pitch": 0.12 + 0.02 * sin(t * 1.8), "roll": -0.1,
				"gaze": Vector2(0.55, -0.05), "eye_scale": 1.12,
				"ear_perk": 0.22, "ear_droop": -0.05, "twitch": 0.4,
				"tail_rate": 0.3, "tail_amp": 0.18, "tail_lift": 0.12, "paw": 0.1,
				"hem": Vector3(0.03, 0.025, 0.9), "trail": Vector3(0.0, 0.02, -0.04),
				"wave": 0.05, "wave_rate": 0.8,
			}
		"happy":
			return {
				"pos": Vector3(0.0, 0.03 + 0.11 * pow(absf(sin(t * 2.8)), 0.8), 0.0),
				"yaw": 0.22 * sin(t * 1.4), "pitch": -0.05 + 0.04 * sin(t * 5.6), "roll": 0.08 * sin(t * 2.8),
				"gaze": Vector2.ZERO, "eye_scale": 1.0,
				"ear_perk": -0.12 + 0.1 * sin(t * 11.0), "ear_droop": 0.08, "twitch": 0.0,
				"tail_rate": 1.4, "tail_amp": 0.42, "tail_lift": 0.2, "paw": 0.0,
				"hem": Vector3(0.05, 0.04, 1.7), "trail": Vector3(0.0, 0.06, -0.04),
				"wave": 0.09, "wave_rate": 1.8,
			}
	return {
		"pos": Vector3(0.0, 0.05 * sin(t * 1.6), 0.0),
		"yaw": 0.08 * sin(t * 0.5), "pitch": 0.035 * sin(t * 1.6 + 0.8), "roll": 0.04 * sin(t * 0.9 + 1.0),
		"gaze": _glance(t, 2.7, 2.3, 0.5, 0.25), "eye_scale": 1.0,
		"ear_perk": 0.04 * sin(t * 1.6 + 1.4), "ear_droop": 0.0, "twitch": 1.0,
		"tail_rate": 0.45, "tail_amp": 0.3, "tail_lift": 0.0, "paw": 0.12 * sin(t * 1.6 + 2.0),
		"hem": Vector3(0.035, 0.03, 1.0), "trail": Vector3(0.0, 0.02, -0.03),
		"wave": 0.07, "wave_rate": 1.0,
	}

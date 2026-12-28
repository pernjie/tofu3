extends RefCounted
## Drives one Basic Spirit Guest v3 (assets/models/spirit_base.glb) in the look-dev sandbox.
##
## Port of the locked study's guest code (tofu-stall-study/src/07_scene_anim.js: POSES,
## SpiritGuest, naturalBlink, glance): layered float / bob, arm swings, natural irregular
## blinking, gaze, face follow-through lag, silk-hem trail. The cloak billow itself runs in
## the shaders (edo_toon / edo_outline, `hem` + `trail` uniforms).
##
## Rig constants come from tools/blender/build_spirit.py (also exported as glTF extras on
## SpiritBase): the glb is baked at RIG_SCALE with its origin at the lowest hem point.

const RIG_SCALE: float = 0.66
## Body-space height of the lowest hem point (glb origin).
const RIG_ORIGIN_Y: float = -1.3356818
## Float gap between the hem and the floor (study SPIRIT_GAP).
const SPIRIT_GAP: float = 0.2
## Body-local right shoulder hinge (left is mirrored in x) and the arm's buried root length.
const SHOULDER: Vector3 = Vector3(0.5483, -0.5, 0.06)
const ARM_PIVOT: float = 0.1
## Grip point in the middle of each stubby hand, in the right arm's node space (glb units;
## the left arm mirrors x). SpiritRig adds Anchor_Hand_R / Anchor_Hand_L there so hand-held
## guest props (GuestProps) swing with the arm poses. Arm = 0.44 body units incl. its 0.1
## buried root, so the rounded tip ends 0.34 out; the grip sits one tip radius inside it.
const HAND_GRIP: Vector3 = Vector3(0.27 * RIG_SCALE, -0.02, 0.0)
## How much a hand anchor turns with its arm (0 = stays upright in the body frame, 1 = turns
## fully with the arm). The anchor always moves with the hand; keeping most of its turn in the
## body frame stops long held props (a sword) swinging into the head or body as the arms flap.
const HAND_FOLLOW: float = 0.15
## An arm holding a prop (hold_r / hold_l) eases its pose toward a steady carrying pose
## (raise, fwd, twist) by HOLD_BLEND. It still floats, lifts and peeks, only less, so a held
## sword never swings into the head, helmet or cloak. The free arm animates as before.
const HOLD_POSE: Vector3 = Vector3(-0.35, 0.45, 0.0)
const HOLD_BLEND: float = 0.65
## Body-local pivot the pose rotations turn about.
const POSE_PIVOT_Y: float = -0.35
## Spine arc length of the hem emitter points (B + qr + 0.02).
const HEM_TIP_S: float = 1.82
const BLINK_PERIOD: float = 600.0
## Face toggles per expression (v3 locked table).
const EXPRESSIONS: Dictionary = {
	"idle": {"eyes": "normal", "mouth": "Mouth_Smile"},
	"peeking": {"eyes": "normal", "mouth": "Mouth_O"},
	"happy": {"eyes": "happy", "mouth": "Mouth_Happy"},
}
const MOUTHS: Array[String] = ["Mouth_Smile", "Mouth_O", "Mouth_Happy"]

static var _blink_events: PackedFloat64Array = PackedFloat64Array()

var node: Node3D
var state: String = "idle"
var mirror: bool = false
var phase: float = 0.0
var stand_pos: Vector3 = Vector3.ZERO
var yaw: float = 0.0
## Study-space "root" (head centre, world) and the hem trail of the last update.
var root_world: Vector3 = Vector3.ZERO
var trail: Vector3 = Vector3.ZERO
var hem: Vector4 = Vector4.ZERO
var pose_time: float = 0.0
## Extra hem trail from world travel (body units, in the yaw frame); 0 for standing guests.
var travel_trail: Vector3 = Vector3.ZERO

## Arms holding a prop (set by GuestProps.attach): the carrying pose each eases toward and how
## far (0 = the base animation, 1 = locked in the pose). A prop can override both
## (guest_props.json "hold", "hold_blend"): a big gourd hugged to the side needs the arm almost
## still around it, a sword only needs its swing calmed. Only the holding arm changes; the body,
## face, cloak and the free arm keep the base animation.
var hold_r: bool = false
var hold_l: bool = false
var hold_pose_r: Vector3 = HOLD_POSE
var hold_pose_l: Vector3 = HOLD_POSE
var hold_blend_r: float = HOLD_BLEND
var hold_blend_l: float = HOLD_BLEND
## How far both shoulders turn round the body toward the front (radians, mirrored for the left
## arm). 0 = the base spirit's side shoulders. A guest that holds something in front with both
## arms (the Drunkard's gourd) brings its stubs forward so they meet in front, instead of
## stretching them: the arm mesh, length and animation stay the base spirit's.
var shoulder_turn: float = 0.0

## Moving parts of the guest's props (GuestProps.attach), each a Dictionary: node (Node3D), rest
## (its rest Basis), type ("spin": turns round its axis; "sway": swings back and forth on it),
## axis (local Vector3), rate (turns or swings per second), deg (sway amplitude), happy and
## moving (rate multipliers) and phase (accumulated, radians).
var prop_motions: Array[Dictionary] = []
## How grown the moving parts are (0 = folded away, 1 = full size), for a form change that
## unfolds them (the Spider Lady's legs); they scale about their own pivots.
var prop_grow: float = 1.0
var _last_t: float = -1.0
## Open eyes replaced by a prop's eye shells (use_eyes): the Spider Lady's sly Midnight eyes.
var _alt_eyes: bool = false
## Happy eyes replaced too (use_eyes with HappyEye_R / HappyEye_L): the crow Tengu's gold eyes, which
## stay readable on its dark body where the ink happy eyes would vanish.
var _alt_happy: bool = false

var body_materials: Array[ShaderMaterial] = []
var body_ink: ShaderMaterial

var _face: Node3D
var _features: Dictionary = {}
var _rest: Dictionary = {}
var _arm_r: Node3D
var _arm_l: Node3D
var _arm_r_origin: Vector3
var _arm_l_origin: Vector3
var _hand_r: Node3D
var _hand_l: Node3D
var _body_anchor: Node3D
var _hem_tips: Array[Vector3] = []
## Height of the head centre above the guest's foot position at rest (glb units), for picking and
## floating feedback.
var head_y: float = 1.05
## The body form's rig values: the guest's constants, or the ones a different form (the bosses'
## boss_base.glb) exports as glTF extras on SpiritBase (see _read_form).
var rig_origin_y: float = RIG_ORIGIN_Y
var shoulder: Vector3 = SHOULDER
var arm_pivot: float = ARM_PIVOT
var hand_grip: Vector3 = HAND_GRIP
var hem_tip_s: float = HEM_TIP_S


func _init(spirit_root: Node3D, config: Dictionary) -> void:
	node = spirit_root
	state = config.get("state", "idle")
	mirror = config.get("mirror", false)
	phase = config.get("phase", 0.0)
	stand_pos = config.get("pos", Vector3.ZERO)
	yaw = config.get("yaw", 0.0)
	_face = node.find_child("Face", true, false) as Node3D
	for feature in _face.find_children("*", "Node3D", true, false):
		_features[String(feature.name)] = feature
		_rest[String(feature.name)] = (feature as Node3D).transform
	_bind_parts()
	_ensure_blink_events()
	set_state(state)


## Finds the arms, hand anchors and hem tips (a critter rig binds its own parts instead).
## Takes the rig values a body form exports on its SpiritBase (glTF extras), so a form with
## other proportions (the bosses' longer robe and broad shoulders) rides the same rig.
func _read_form() -> void:
	var base := node.find_child("SpiritBase", true, false)
	if base == null:
		return
	var extras: Dictionary = base.get_meta("extras", {})
	rig_origin_y = extras.get("rig_origin_y", RIG_ORIGIN_Y)
	arm_pivot = extras.get("arm_pivot", ARM_PIVOT)
	hem_tip_s = extras.get("hem_tip_s", HEM_TIP_S)
	head_y += (RIG_ORIGIN_Y - rig_origin_y) * RIG_SCALE
	var sh: Array = extras.get("shoulder", [])
	if sh.size() == 3:
		shoulder = Vector3(sh[0], sh[1], sh[2])
	var grip: Array = extras.get("hand_grip", [])
	if grip.size() == 3:
		hand_grip = Vector3(grip[0], grip[1], grip[2])


func _bind_parts() -> void:
	_read_form()
	_arm_r = node.find_child("Arm_R", true, false) as Node3D
	_arm_l = node.find_child("Arm_L", true, false) as Node3D
	_arm_r_origin = _arm_r.position
	_arm_l_origin = _arm_l.position
	_hand_r = _add_anchor(_arm_r, "Anchor_Hand_R", hand_grip)
	_hand_l = _add_anchor(_arm_l, "Anchor_Hand_L", Vector3(-hand_grip.x, hand_grip.y, hand_grip.z))
	# body frame (glb units, origin at the lowest hem point): for a prop held in front with both arms
	_body_anchor = _add_anchor(node, "Anchor_Body", Vector3.ZERO)
	for i in range(1, 6):
		var tip := node.find_child("Anchor_HemTip_%d" % i, true, false) as Node3D
		_hem_tips.append(tip.position / RIG_SCALE + Vector3(0.0, rig_origin_y, 0.0))


static func _add_anchor(arm: Node3D, anchor_name: String, at: Vector3) -> Node3D:
	var anchor := arm.find_child(anchor_name, false, false) as Node3D
	if anchor:
		return anchor
	anchor = Node3D.new()
	anchor.name = anchor_name
	anchor.position = at
	arm.add_child(anchor)
	return anchor


func set_state(value: String) -> void:
	state = value
	var expr: Dictionary = EXPRESSIONS[state]
	var normal: bool = expr["eyes"] == "normal"
	for side in ["R", "L"]:
		_features["Eye_" + side].visible = normal and not _alt_eyes
		if _alt_eyes:
			_features["AltEye_" + side].visible = normal
		_features["HappyEye_" + side].visible = not normal and not _alt_happy
		if _alt_happy:
			_features["AltHappyEye_" + side].visible = not normal
	for mouth in MOUTHS:
		_features[mouth].visible = mouth == expr["mouth"]


## Swaps the open eyes for a prop's eye shells (Eye_R / Eye_L and their highlights, built in the
## base eyes' own frame under Face): they take the base eyes' ink material, gaze and blink. The
## happy eyes stay the guest's own unless the prop brings its own (HappyEye_R / HappyEye_L).
func use_eyes(root: Node3D) -> void:
	for side in ["R", "L"]:
		var eye := root.find_child("Eye_" + side, true, false) as MeshInstance3D
		var catch := root.find_child("Eye_%s_Highlight" % side, true, false) as MeshInstance3D
		if eye == null or catch == null:
			push_warning("SpiritRig: %s has no Eye_%s / highlight" % [root.name, side])
			return
		eye.material_override = (_features["Eye_" + side] as MeshInstance3D).material_override
		catch.material_override = (_features["Eye_%s_Highlight" % side] as MeshInstance3D).material_override
		# any other layers of the shell (the crow Tengu's gold iris and pupil) are face ink too
		for layer in eye.find_children("*", "MeshInstance3D", true, false):
			if layer != catch:
				(layer as MeshInstance3D).material_override = eye.material_override
		for key: String in ["AltEye_" + side, "AltEye_%s_Highlight" % side]:
			var feature: MeshInstance3D = eye if key == "AltEye_" + side else catch
			_features[key] = feature
			_rest[key] = feature.transform
	_alt_eyes = true
	var happy_r := root.find_child("HappyEye_R", true, false) as MeshInstance3D
	var happy_l := root.find_child("HappyEye_L", true, false) as MeshInstance3D
	if happy_r and happy_l:
		for side in ["R", "L"]:
			var happy: MeshInstance3D = happy_r if side == "R" else happy_l
			happy.material_override = (_features["HappyEye_" + side] as MeshInstance3D).material_override
			_features["AltHappyEye_" + side] = happy
			_rest["AltHappyEye_" + side] = happy.transform
		_alt_happy = true
	set_state(state)


## Back to the base spirit: no held props, base shoulders, own eyes, no moving parts.
func reset_props() -> void:
	hold_r = false
	hold_l = false
	hold_pose_r = HOLD_POSE
	hold_pose_l = HOLD_POSE
	hold_blend_r = HOLD_BLEND
	hold_blend_l = HOLD_BLEND
	shoulder_turn = 0.0
	prop_motions.clear()
	prop_grow = 1.0
	if _alt_eyes:
		for side in ["R", "L"]:
			for key: String in ["AltEye_" + side, "AltEye_%s_Highlight" % side]:
				_features.erase(key)
				_rest.erase(key)
		_alt_eyes = false
	if _alt_happy:
		for side in ["R", "L"]:
			_features.erase("AltHappyEye_" + side)
			_rest.erase("AltHappyEye_" + side)
		_alt_happy = false
	set_state(state)


## Body-local point (study units, head centre at origin) -> world.
func body_to_world(p: Vector3) -> Vector3:
	return node.global_transform * ((p - Vector3(0.0, rig_origin_y, 0.0)) * RIG_SCALE)


## World positions of the (deformed) hem lobe tips, for the mote emitters.
func hem_tip_world(index: int) -> Vector3:
	var i := index % _hem_tips.size()
	var th := float(i) / _hem_tips.size() * TAU
	return body_to_world(deform_local(_hem_tips[i], hem_tip_s, th))


## Poses the rig at t. Warm light comes from the real lights around it (street_lights.gd); the
## lantern arguments are kept for older callers and ignored.
func update(t: float, _lantern_pos: Vector3 = Vector3.ZERO, _lantern_color: Vector3 = Vector3.ZERO,
		_flicker: float = 1.0) -> void:
	var tt := t + phase
	pose_time = tt
	var p := raw_pose(tt)
	var base_r := Basis(Vector3.UP, yaw)
	var origin: Vector3 = stand_pos + Vector3(0.0, SPIRIT_GAP, 0.0) + base_r * (p["pos"] * RIG_SCALE)
	root_world = origin + Vector3(0.0, -rig_origin_y * RIG_SCALE, 0.0)
	var r := _euler(p["yaw"], p["pitch"], p["roll"])
	var pivot := Vector3(0.0, (POSE_PIVOT_Y - rig_origin_y) * RIG_SCALE, 0.0)
	node.transform = (Transform3D(base_r, origin) * Transform3D(Basis.IDENTITY, pivot)
			* Transform3D(r, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -pivot))

	# silk-hem trail (body units, exactly as v3)
	var pp := raw_pose(tt - 0.32)
	var trail_w: Vector3 = (p["pos"] - pp["pos"]) * -0.95 + p["trail"] + travel_trail
	if trail_w.length() > 0.22:
		trail_w = trail_w * (0.22 / trail_w.length())
	trail_w += Vector3(-(p["yaw"] - pp["yaw"]) * 0.18, 0.0, 0.0)
	trail = r.transposed() * trail_w
	var pq := raw_pose(tt - 0.09)
	var lag := Vector2(
		clampf(-(p["yaw"] - pq["yaw"]) * 0.22, -0.03, 0.03),
		clampf(-(p["pos"].y - pq["pos"].y) * 0.25 - (p["pitch"] - pq["pitch"]) * 0.15, -0.02, 0.02))
	var h: Vector3 = p["hem"]
	hem = Vector4(h.x, h.y, h.z, 1.0)

	var arm_r: Vector3 = p["arm_r"]
	var arm_l: Vector3 = p["arm_l"]
	if hold_r:
		arm_r = arm_r.lerp(hold_pose_r, hold_blend_r)
	if hold_l:
		arm_l = arm_l.lerp(hold_pose_l, hold_blend_l)
	var axes := _apply_arms(arm_r, arm_l)
	_animate_props(tt)
	_apply_face(tt, p, lag)
	for mat in body_materials:
		mat.set_shader_parameter("anim_time", tt)
		mat.set_shader_parameter("hem", hem)
		mat.set_shader_parameter("trail", trail)
	body_ink.set_shader_parameter("arm_o0", axes[0])
	body_ink.set_shader_parameter("arm_d0", axes[1])
	body_ink.set_shader_parameter("arm_o1", axes[2])
	body_ink.set_shader_parameter("arm_d1", axes[3])


func raw_pose(t: float) -> Dictionary:
	var p := pose_for(state, t)
	return mirror_pose(p) if mirror else p


## CPU replica of the shader cloak deform (edo_form_deform) for body-local points.
func deform_local(p: Vector3, s: float, th: float) -> Vector3:
	var w := smoothstep(0.54, 1.32, s - 0.68)
	if w <= 0.0:
		return p
	var w2 := w * w
	var w3 := w2 * w
	var off := Vector3.ZERO
	if hem.w > 0.5:
		var t := pose_time * hem.z
		var rs := sin(th)
		var rc := cos(th)
		var bil := (sin(th * 2.0 - t * 1.3 + s * 1.7) * 0.55 + sin(th * 3.0 + t * 1.9 + 0.8) * 0.3
				+ sin(s * 8.0 - t * 3.1 + th) * 0.15)
		var fl := sin(t * 2.3 + th * 2.0) * 0.6 + sin(t * 3.6 - th * 3.0 + 1.1) * 0.4
		var sw := sin(t * 1.15 + s * 2.4) * 0.7 + sin(t * 1.9 - s * 3.1 + 0.6) * 0.3
		off.x += rs * bil * hem.x * w2 + rc * sw * hem.x * 0.9 * w3
		off.z += rc * bil * hem.x * w2 - rs * sw * hem.x * 0.9 * w3
		off.y += fl * hem.y * w3
	return p + off + trail * (w2 * (0.55 + 0.45 * w))


func _apply_arms(arm_r: Vector3, arm_l: Vector3) -> Array[Vector3]:
	# arm vectors: (raise, fwd, twist); right arm hinges on +X, left is the study's rotY(pi) copy
	# shoulder_turn swings each shoulder round the body's vertical axis toward the front
	var turn_r := Basis(Vector3.UP, -shoulder_turn)
	var turn_l := Basis(Vector3.UP, shoulder_turn)
	var rr := turn_r * Basis(Vector3.UP, -arm_r.y) * Basis(Vector3.BACK, arm_r.x) * Basis(Vector3.RIGHT, arm_r.z)
	var rl := (turn_l * Basis(Vector3.UP, PI) * Basis(Vector3.UP, arm_l.y) * Basis(Vector3.BACK, arm_l.x)
			* Basis(Vector3.RIGHT, arm_l.z))
	_arm_r.transform = Transform3D(rr, turn_r * _arm_r_origin)
	# the left arm mesh is baked already turned by rotY(pi)
	_arm_l.transform = Transform3D(rl * Basis(Vector3.UP, -PI), turn_l * _arm_l_origin)
	_hand_r.basis = _hand_basis(rr)
	_hand_l.basis = _hand_basis(_arm_l.basis)
	var sh_l := Vector3(-shoulder.x, shoulder.y, shoulder.z)
	return [turn_r * shoulder + rr * Vector3(-arm_pivot, 0.0, 0.0), rr * Vector3.RIGHT,
		turn_l * sh_l + rl * Vector3(-arm_pivot, 0.0, 0.0), rl * Vector3.RIGHT]


## Moves the props' moving parts: spins them, or swings them gently. Faster when happy or
## moving; the phase accumulates, so a change of speed never makes a part jump.
func _animate_props(tt: float) -> void:
	var dt := 0.0 if _last_t < 0.0 else clampf(tt - _last_t, 0.0, 0.1)
	_last_t = tt
	if prop_motions.is_empty():
		return
	var moving := travel_trail.length() > 0.01
	for m in prop_motions:
		var mul := 1.0
		if state == "happy":
			mul *= float(m["happy"])
		if moving:
			mul *= float(m["moving"])
		m["phase"] = fmod(float(m["phase"]) + TAU * float(m["rate"]) * mul * dt, TAU)
		var angle := float(m["phase"])
		if m["type"] == "sway":
			angle = deg_to_rad(float(m["deg"])) * sin(angle)
		var basis := (m["rest"] as Basis) * Basis(m["axis"] as Vector3, angle)
		(m["node"] as Node3D).basis = basis.scaled(Vector3.ONE * maxf(prop_grow, 0.001)) if prop_grow != 1.0 else basis


## Local basis of a hand anchor under an arm whose body-space basis is `arm`: the anchor ends up
## turned HAND_FOLLOW of the way from the body frame toward the arm.
static func _hand_basis(arm: Basis) -> Basis:
	return arm.inverse() * Basis.IDENTITY.slerp(arm, HAND_FOLLOW)


func _apply_face(tt: float, p: Dictionary, lag: Vector2) -> void:
	var gaze: Vector2 = p["gaze"]
	var es: float = p["eye_scale"]
	var close := 0.0 if state == "happy" else natural_blink(tt)
	var sy := es * (1.0 - 0.82 * close)
	var sx := es * (1.0 + 0.05 * close)
	for side in ["R", "L"]:
		var eye: String = ("AltEye_" if _alt_eyes else "Eye_") + side
		_place(eye, lag.x + gaze.x * 0.06, lag.y + gaze.y * 0.045, Vector3(sx, sy, 1.0))
		_features[eye + "_Highlight"].visible = close < 0.5
		var happy: String = ("AltHappyEye_" if _alt_happy else "HappyEye_") + side
		_place(happy, lag.x + gaze.x * 0.03, lag.y + gaze.y * 0.02, Vector3.ONE)
	var my := lag.x * 1.15 + gaze.x * 0.03
	var mp := lag.y * 1.2 + gaze.y * 0.02
	var pulse := sin(tt * 2.4) * 0.5 + 0.5
	var mouth_open := 0.85 + 0.15 * sin(tt * 5.2)
	_place("Mouth_Smile", my, mp, Vector3.ONE)
	_place("Mouth_O", my, mp, Vector3(1.0 - 0.06 * pulse, 1.0 + 0.1 * pulse, 1.0))
	_place("Mouth_Happy", my, mp, Vector3(1.0, 0.8 + 0.2 * mouth_open, 1.0))


## Slide a face shell over the head (rotate about the head centre) and scale it about its pivot.
func _place(feature_name: String, dyaw: float, dpitch: float, scale_uv: Vector3) -> void:
	var rot := Basis(Vector3.UP, dyaw) * Basis(Vector3.RIGHT, -dpitch)
	var rest: Transform3D = _rest[feature_name]
	(_features[feature_name] as Node3D).transform = (Transform3D(rot, Vector3.ZERO) * rest
			* Transform3D(Basis.from_scale(scale_uv), Vector3.ZERO))


static func _euler(y: float, x: float, z: float) -> Basis:
	return Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, x) * Basis(Vector3.BACK, z)


# --------------------------------------------------------------------------
# v3 pose library (verbatim from the locked study)
# --------------------------------------------------------------------------


static func pose_for(pose_name: String, t: float) -> Dictionary:
	match pose_name:
		"peeking":
			var ph := fmod(t, 3.4) / 3.4
			var back := smoothstep(0.62, 0.7, ph) * (1.0 - smoothstep(0.9, 0.98, ph))
			return {
				"pos": Vector3(-0.04, -0.03 + 0.025 * sin(t * 1.8), 0.08),
				"yaw": 0.42 + 0.05 * sin(t * 0.9), "pitch": 0.2 + 0.02 * sin(t * 1.8),
				"roll": -0.14 + 0.03 * sin(t * 0.7),
				"arm_r": Vector3(-0.12 + 0.07 * sin(t * 2.2), 0.78 + 0.06 * sin(t * 2.2 + 1.0), 0.2),
				"arm_l": Vector3(-1.0 + 0.04 * sin(t * 1.6), 0.78 + 0.05 * sin(t * 1.6), -0.2),
				"gaze": Vector2(lerpf(0.7, -0.55, back), lerpf(-0.05, 0.1, back)), "eye_scale": 1.12,
				"hem": Vector3(0.026, 0.026, 0.9), "trail": Vector3(0.0, 0.02, -0.05),
			}
		"happy":
			return {
				"pos": Vector3(0.0, 0.04 + 0.13 * pow(absf(sin(t * 2.6)), 0.8), 0.0),
				"yaw": 0.32 * sin(t * 1.3), "pitch": -0.06 + 0.04 * sin(t * 5.2), "roll": 0.09 * sin(t * 2.6),
				"arm_r": Vector3(0.55 + 0.28 * sin(t * 10.0), 0.1 + 0.1 * sin(t * 5.0), 0.2 * sin(t * 10.0)),
				"arm_l": Vector3(0.55 + 0.28 * sin(t * 10.0 + PI), 0.1 + 0.1 * sin(t * 5.0 + 1.0),
					0.2 * sin(t * 10.0 + PI)),
				"gaze": Vector2.ZERO, "eye_scale": 1.0,
				"hem": Vector3(0.045, 0.05, 1.7), "trail": Vector3(0.0, 0.07, -0.04),
			}
	return {
		"pos": Vector3(0.0, 0.065 * sin(t * 1.5), 0.0),
		"yaw": 0.07 * sin(t * 0.45), "pitch": 0.03 * sin(t * 1.5 + 0.8), "roll": 0.045 * sin(t * 0.8 + 1.0),
		"arm_r": Vector3(-0.62 + 0.13 * sin(t * 1.7), 0.12 + 0.1 * sin(t * 1.7 + 0.9), 0.1 * sin(t * 1.7)),
		"arm_l": Vector3(-0.62 + 0.13 * sin(t * 1.7 + 2.6), 0.12 + 0.1 * sin(t * 1.7 + 3.5), 0.1 * sin(t * 1.7 + 2.6)),
		"gaze": _glance(t, 2.9, 1.7, 0.55, 0.28), "eye_scale": 1.0,
		"hem": Vector3(0.036, 0.036, 1.0), "trail": Vector3(0.0, 0.02, -0.03),
	}


## Mirror a pose across the body's YZ plane (a left-handed peek, same rig).
static func mirror_pose(p: Dictionary) -> Dictionary:
	var m := p.duplicate()
	var pos: Vector3 = p["pos"]
	var gaze: Vector2 = p["gaze"]
	var tr: Vector3 = p["trail"]
	m["pos"] = Vector3(-pos.x, pos.y, pos.z)
	m["yaw"] = -p["yaw"]
	m["roll"] = -p["roll"]
	m["arm_r"] = p["arm_l"]
	m["arm_l"] = p["arm_r"]
	m["gaze"] = Vector2(-gaze.x, gaze.y)
	m["trail"] = Vector3(-tr.x, tr.y, tr.z)
	return m


static func hash1(n: float) -> float:
	var s := sin(n * 127.1 + 311.7) * 43758.5453123
	return s - floorf(s)


static func _glance(t: float, seg: float, seed_value: float, ax: float, ay: float) -> Vector2:
	var k := floorf(t / seg)
	var a := Vector2((hash1((k - 1.0) * 7.13 + seed_value) * 2.0 - 1.0) * ax,
		(hash1((k - 1.0) * 3.71 + seed_value + 9.1) * 2.0 - 1.0) * ay)
	var b := Vector2((hash1(k * 7.13 + seed_value) * 2.0 - 1.0) * ax,
		(hash1(k * 3.71 + seed_value + 9.1) * 2.0 - 1.0) * ay)
	return a.lerp(b, smoothstep(0.0, 0.32, t - k * seg))


static func natural_blink(t: float) -> float:
	var tm := fposmod(t, BLINK_PERIOD)
	var lo := 0
	var hi := _blink_events.size() - 1
	while lo < hi:
		var m := (lo + hi + 1) >> 1
		if _blink_events[m] <= tm:
			lo = m
		else:
			hi = m - 1
	var b := 0.0
	for i in range(maxi(0, lo - 1), mini(_blink_events.size() - 1, lo + 1) + 1):
		b = maxf(b, _blink_shape(tm - _blink_events[i]))
	return b


static func _blink_shape(dt: float) -> float:
	if dt < 0.0 or dt > 0.27:
		return 0.0
	if dt < 0.075:
		return smoothstep(0.0, 0.075, dt)
	if dt < 0.11:
		return 1.0
	return 1.0 - smoothstep(0.11, 0.27, dt)


static func _ensure_blink_events() -> void:
	if not _blink_events.is_empty():
		return
	var rng := Mulberry32.new(1234)
	var t := 1.4
	while t < BLINK_PERIOD:
		_blink_events.append(t)
		if rng.next() < 0.18:
			_blink_events.append(t + 0.3)
		t += 2.3 + rng.next() * 3.4


## The study's mulberry32 PRNG (bit-exact), so blinks land on the same frames as the HTML study.
class Mulberry32:
	var _a: int = 0

	func _init(seed_value: int) -> void:
		_a = seed_value & 0xFFFFFFFF

	func next() -> float:
		_a = (_a + 0x6d2b79f5) & 0xFFFFFFFF
		var t := _a
		t = _imul(t ^ (t >> 15), t | 1)
		t ^= (t + _imul(t ^ (t >> 7), t | 61)) & 0xFFFFFFFF
		return float((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0

	static func _imul(a: int, b: int) -> int:
		var a_lo := a & 0xFFFF
		var a_hi := (a >> 16) & 0xFFFF
		var b_lo := b & 0xFFFF
		var b_hi := (b >> 16) & 0xFFFF
		return (a_lo * b_lo + (((a_hi * b_lo + a_lo * b_hi) & 0xFFFF) << 16)) & 0xFFFFFFFF

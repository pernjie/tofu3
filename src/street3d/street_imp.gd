extends Node3D
## A stall's Imp on the 3D street: a small round creature floating just above its stall's roof
## ridge, with stubby arms, tiny horn nubs (a dokkaebi nod), a sly face and a prop in its right
## hand. Every Imp is the one shared model (assets/models/imp_base.glb, tools/blender/build_imp.py);
## its body colour and prop come from its data (ImpDefinition.body_color / prop, "visual" in
## data/imps/*.json; the prop models are StreetModels.IMP_PROPS). Art only, never logic; it runs
## headless.
##
## Finish: the body, horns and arms wear the guests' arm finish (EdoMaterials.make_spirit: edo_toon
## spirit mode without the cloak billow, their plum ink) in a gradient of the body colour
## (body_gradient); the face is the guests' flat ink shells; the prop takes the stalls' toon finish.
##
## Where: above its stall's roof (StreetStall.roof_top(), read from the stall's visible meshes, so
## any stall model, roof and tier works and the Imp rises when the stall is upgraded), so it never
## covers the stall's face, roof tiers or lanterns. Several Imps on one stall share the ridge, side
## by side.
##
## Moods (Street3DView drives them; all subtle, it is small). Everything is transforms and shown /
## hidden face shells, as SpiritRig drives the guests:
##   idle     hovers and bobs, glances at the nearest guest, blinks; now and then a sly look (a
##            tilt, narrowed eyes, one brow up, a flick of the prop)
##   calling  call_guest(): a guest its stall's reach let in walks over; it leans toward them,
##            shouts, beckons and twirls its prop (the pellet drum's beads fly out)
##   smug     serve(): the stall served a guest; a little spin with a hop, a wink and a grin
##   sulky    while its stall can offer nothing (dark: out of Stock) and no guest is inside;
##            droops and bobs slower, lets its arms and the prop hang, looks away and pouts

const StreetModels = preload("res://src/street3d/street_models.gd")
const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const StreetStall = preload("res://src/street3d/street_stall.gd")

## Gap between the top of the roof and the Imp's lowest point, and how far in front of the ridge
## it floats.
const HOVER_GAP: float = 0.14
const FORWARD: float = 0.15
## Imps on one stall float this far apart along the ridge.
const SPREAD: float = 0.95
const BOB_HEIGHT: float = 0.045
const BOB_SPEED: float = 2.1
## Body colour -> the spirit gradient: the crown paler toward warm cream, the drip deeper and a
## touch toward lacquer red (the horns sit at the deep end).
const CROWN_TINT: Color = Color(1.0, 0.97, 0.86)
const DEEP_TINT: Color = Color(0.85, 0.3, 0.2)
## Looking: guests further than this (world units) are ignored; how far the body turns toward the
## one it watches (radians), and how far the face shells slide over the body for the rest.
const LOOK_RANGE: float = 9.0
const BODY_TURN: float = 0.15
const LOOK_YAW: float = 0.16
const LOOK_PITCH: float = 0.12
## Event lengths (seconds): the call, the smug spin and its grin, and the sly look's cycle.
const CALL_TIME: float = 1.5
const SPIN_TIME: float = 0.65
const SMUG_TIME: float = 1.7
const SLY_EVERY: float = 7.0
const SLY_TIME: float = 1.6
const BLINK_EVERY: float = 4.1
const BLINK_TIME: float = 0.14
## How fast expressions and poses ease (1/s).
const EASE: float = 9.0
## The prop's twirl: swing (radians) and rate (rad/s) of its Spin node, and how far the Swing_N
## parts fly out per rad/s of spin.
const TWIRL_SWING: float = 1.5
const TWIRL_RATE: float = 17.0
const FLING: float = 0.065
## Face shells per mood (imp_base.glb): which eye shell each side shows ("Eye", "SmugEye",
## "WideEye", "DroopEye"; [+X side, -X side]), how open the open eyes are, the mouth, and the brows
## (raise in radians over the body, extra tilt in radians; + tilt = inner end lower) per side.
const FACES: Dictionary = {
	"idle": {"eyes": ["Eye", "Eye"], "open": 1.0, "mouth": "Mouth_Smirk",
			"brows": [Vector2(0.0, 0.0), Vector2(0.0, 0.0)]},
	"sly": {"eyes": ["Eye", "Eye"], "open": 0.62, "mouth": "Mouth_Smirk",
			"brows": [Vector2(0.05, -0.45), Vector2(-0.015, 0.12)]},
	"calling": {"eyes": ["WideEye", "WideEye"], "open": 1.0, "mouth": "Mouth_Shout",
			"brows": [Vector2(0.07, -0.6), Vector2(0.07, -0.6)]},
	"smug": {"eyes": ["SmugEye", "Eye"], "open": 0.7, "mouth": "Mouth_Grin",
			"brows": [Vector2(-0.01, 0.1), Vector2(0.05, -0.35)]},
	"sulky": {"eyes": ["DroopEye", "DroopEye"], "open": 1.0, "mouth": "Mouth_Pout",
			"brows": [Vector2(-0.02, -0.75), Vector2(-0.02, -0.75)]},
}
const EYE_SHELLS: Array[String] = ["Eye", "WideEye", "SmugEye", "DroopEye"]
## The open eyes, which blink and carry a catchlight (<shell>_<side>_Highlight).
const OPEN_EYES: Array[String] = ["Eye", "WideEye"]
const MOUTHS: Array[String] = ["Mouth_Smirk", "Mouth_Grin", "Mouth_Shout", "Mouth_Pout"]
const SIDES: Array[String] = ["R", "L"]
## Arm poses (raise, forward, twist) radians, as SpiritRig's; [prop arm (+X), free arm (-X)].
## The prop arm holds the prop up by the shoulder at rest.
const ARMS: Dictionary = {
	"idle": [Vector3(0.55, 0.55, 0.0), Vector3(-0.55, 0.25, 0.0)],
	"calling": [Vector3(1.15, 0.2, 0.0), Vector3(0.15, 1.05, 0.0)],
	"smug": [Vector3(0.85, 0.35, 0.0), Vector3(-0.85, -0.35, 0.0)],
	"sulky": [Vector3(-1.05, 0.25, 0.0), Vector3(-1.1, 0.2, 0.0)],
}
const EMPTY_HANDED_ARM: Vector3 = Vector3(-0.55, 0.25, 0.0)

var _phase: float
var _stall: StreetStall
var _offset: Vector3
var _pivot: Node3D
var _model: Node3D
var _arms: Array[Node3D] = []
var _features: Dictionary = {}
var _rest: Dictionary = {}
var _prop: Node3D
var _spin: Node3D
var _swings: Array[Node3D] = []
var _swing_rest: Array[Basis] = []
## Eased state: eye openness, brows, arm poses, the body's turn / lean / droop, the gaze.
var _open: float = 1.0
var _brows: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _arm_pose: Array[Vector3] = []
var _turn: float = 0.0
var _look: Vector2 = Vector2.ZERO
var _lean: Vector3 = Vector3.ZERO
var _droop: float = 0.0
var _fling: float = 0.0
var _last_t: float = -1.0
var _perch: Vector3
var _call_from: Vector3 = Vector3.ZERO
## The model's size (glTF extras on ImpBase): its half-width and how far its lowest point (the
## drip's tip) hangs below its origin, in glb units.
var radius: float = 0.42
var bottom: float = 0.54
## When it last called a guest over / its stall last served (view clock; -INF = never).
var called_at: float = -INF
var served_at: float = -INF
## The mood the last update settled on ("idle", "sly", "calling", "smug", "sulky"), for tests.
var mood: String = "idle"


## stall: the StreetStall it floats over (its parent is the stall's root). index / count: this
## Imp's place among the stall's Imps.
func _init(stall: StreetStall, mats: EdoMaterials, body_color: Color, prop_id: String, index: int, count: int,
		phase: float) -> void:
	name = "Imp_%d" % index
	_stall = stall
	_phase = phase
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)
	_model = StreetModels.IMP.instantiate() as Node3D
	_pivot.add_child(_model)
	var base := _model.find_child("ImpBase", true, false)
	var extras: Dictionary = base.get_meta("extras", {}) if base else {}
	radius = extras.get("radius", radius)
	bottom = extras.get("bottom", bottom)
	_apply_materials(mats, body_color, extras.get("rig_scale", 0.66))
	for side in SIDES:
		_arms.append(_model.find_child("Arm_" + side, true, false) as Node3D)
	var face := _model.find_child("Face", true, false)
	for feature in face.find_children("*", "Node3D", true, false):
		_features[String(feature.name)] = feature
		_rest[String(feature.name)] = (feature as Node3D).transform
	_attach_prop(mats, prop_id)
	_arm_pose = [_arm_target("idle", 0), _arm_target("idle", 1)]
	_offset = Vector3((float(index) - float(count - 1) * 0.5) * SPREAD, HOVER_GAP + bottom, FORWARD)
	_perch = stall.roof_top() + _offset
	position = _perch
	update(0.0, PackedVector3Array())


## The spirit gradient (top, mid, bottom) an Imp of this body colour wears.
static func body_gradient(body_color: Color) -> Array[Color]:
	return [body_color.lerp(CROWN_TINT, 0.45), body_color, body_color.darkened(0.22).lerp(DEEP_TINT, 0.15)]


## A guest its stall's reach let in starts walking over from `from` (world): lean and twirl.
func call_guest(t: float, from: Vector3) -> void:
	called_at = t
	_call_from = from


## Its stall just served a guest: a smug spin and grin.
func serve(t: float) -> void:
	served_at = t


## Per frame. guests: world positions of the guests on the street (what it glances at).
func update(t: float, guests: PackedVector3Array) -> void:
	var dt := clampf(t - _last_t, 0.0, 0.1) if _last_t >= 0.0 else 0.0
	_last_t = t
	var k := 1.0 - exp(-dt * EASE)
	var sulky: bool = not _stall.usable and not _stall.occupied
	var calling := t >= called_at and t - called_at < CALL_TIME
	var smug := t >= served_at and t - served_at < SMUG_TIME
	var sly_k := fposmod(t + _phase * 3.1, SLY_EVERY)
	var sly := not sulky and sly_k < SLY_TIME
	mood = "calling" if calling else ("smug" if smug else ("sulky" if sulky else ("sly" if sly else "idle")))

	# where it floats: over the roof (rising when the stall is upgraded), bobbing
	_perch = _perch.lerp(_stall.roof_top() + _offset, 1.0 - exp(-dt * 3.0)) if dt > 0.0 else _perch
	_droop = lerpf(_droop, 1.0 if mood == "sulky" else 0.0, k * 0.5)
	var bob_speed := BOB_SPEED * (1.0 - 0.45 * _droop)
	var bob := sin(t * bob_speed + _phase) * BOB_HEIGHT * (1.0 - 0.5 * _droop)
	var hop := 0.0
	var spin := 0.0
	if smug:
		var s := clampf((t - served_at) / SPIN_TIME, 0.0, 1.0)
		spin = TAU * s * s * (3.0 - 2.0 * s)
		hop = 0.1 * sin(PI * s)
	position = _perch + Vector3(0.0, bob + hop - 0.06 * _droop, 0.0)

	# what it watches: the guest it calls, else the nearest guest (a sulky Imp looks away)
	var target := _nearest(guests)
	if calling:
		target = to_local(_call_from) if is_inside_tree() else _call_from
	var want_turn := 0.0
	var want_look := Vector2.ZERO
	if target != Vector3.INF:
		var yaw := atan2(target.x, maxf(target.z, 0.3))
		var pitch := atan2(target.y, Vector2(target.x, target.z).length())
		want_turn = clampf(yaw, -1.0, 1.0) * BODY_TURN
		want_look = Vector2(clampf((yaw - want_turn) / LOOK_YAW, -1.0, 1.0), clampf(pitch / LOOK_PITCH, -1.0, 1.0))
	if mood == "sulky":
		want_turn = -0.35 if _phase > 1.0 else 0.35
		want_look = Vector2(signf(want_turn) * 0.7, -0.6)
	elif mood == "sly":
		want_look.x = 0.9 * _sly_side()
	_turn = lerpf(_turn, want_turn, k * 0.6)
	_look = _look.lerp(want_look, k)

	# lean toward the guest it calls; tilt for a sly look; a slow idle sway
	var want_lean := Vector3(0.0, 0.0, 0.06 * sin(t * 0.9 + _phase))
	if calling and target != Vector3.INF:
		var dir := Vector2(target.x, target.z).normalized()
		want_lean = Vector3(0.14 * dir.y, 0.0, -0.2 * dir.x)
	elif mood == "sly":
		want_lean.z += 0.24 * _sly_side()
	want_lean.x += 0.12 * _droop
	_lean = _lean.lerp(want_lean, k * 0.7)
	_pivot.basis = Basis(Vector3.UP, _turn + spin) * Basis.from_euler(Vector3(_lean.x, 0.0, _lean.z))
	var squash := 1.0 - 0.05 * maxf(0.0, -sin(t * bob_speed + _phase))
	_model.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))

	_update_face(t, k)
	_update_arms(t, k, sly_k)


## The side (+1 / -1) this Imp's sly looks go to.
func _sly_side() -> float:
	return signf(sin(_phase * 5.0) + 0.1)


func _update_face(t: float, k: float) -> void:
	var face: Dictionary = FACES[mood]
	_open = lerpf(_open, face["open"], k)
	var blink := fposmod(t + _phase * 1.7, BLINK_EVERY) < BLINK_TIME \
			or fposmod(t + _phase * 1.7 - 0.3, BLINK_EVERY * 3.0) < BLINK_TIME
	var look := Vector2(_look.x * LOOK_YAW, _look.y * LOOK_PITCH)
	for i in 2:
		var side: String = SIDES[i]
		var shown: String = face["eyes"][i]
		for shell in EYE_SHELLS:
			(_features[shell + "_" + side] as Node3D).visible = shell == shown
		var open := 0.08 if blink else _open
		for shell in OPEN_EYES:
			_place(shell + "_" + side, look, Vector3(1.0, open, 1.0))
			(_features["%s_%s_Highlight" % [shell, side]] as Node3D).visible = open > 0.4
		_place("SmugEye_" + side, look * 0.6, Vector3.ONE)
		_place("DroopEye_" + side, look, Vector3(1.0, 0.25 if blink else 1.0, 1.0))
		_brows[i] = _brows[i].lerp(face["brows"][i], k)
		var tilt := _brows[i].y * (1.0 if i == 0 else -1.0)
		_place("Brow_" + side, look + Vector2(0.0, _brows[i].x), Vector3.ONE, tilt)
	for mouth in MOUTHS:
		(_features[mouth] as Node3D).visible = mouth == face["mouth"]
		_place(mouth, look * 0.45, Vector3.ONE)


## Slides a face shell over the body (turns it about the body centre: yaw, pitch) and scales it
## about its own pivot; roll turns it about its own normal.
func _place(feature: String, look: Vector2, scale_uv: Vector3, roll: float = 0.0) -> void:
	var rot := Basis(Vector3.UP, look.x) * Basis(Vector3.RIGHT, -look.y)
	var rest: Transform3D = _rest[feature]
	(_features[feature] as Node3D).transform = (Transform3D(rot, Vector3.ZERO) * rest
			* Transform3D(Basis(Vector3.BACK, roll).scaled(scale_uv), Vector3.ZERO))


func _arm_target(pose: String, i: int) -> Vector3:
	if i == 0 and _prop == null and pose != "sulky":
		return EMPTY_HANDED_ARM
	return ARMS.get(pose, ARMS["idle"])[i]


func _update_arms(t: float, k: float, sly_k: float) -> void:
	var pose := "idle" if mood == "sly" else mood
	var swing := 0.06 * sin(t * BOB_SPEED + _phase + 0.6)
	for i in 2:
		var want := _arm_target(pose, i) + Vector3(swing, 0.0, 0.0)
		if mood == "calling" and i == 1:
			want.y += 0.4 * sin(t * 9.0)  # beckoning: come here
		_arm_pose[i] = _arm_pose[i].lerp(want, k)
		var p := _arm_pose[i]
		if i == 0:
			_arms[i].basis = Basis(Vector3.UP, -p.y) * Basis(Vector3.BACK, p.x) * Basis(Vector3.RIGHT, p.z)
		else:
			# the left arm mesh is baked already turned by rotY(pi), as the guests'
			_arms[i].basis = (Basis(Vector3.UP, PI) * Basis(Vector3.UP, p.y) * Basis(Vector3.BACK, p.x)
					* Basis(Vector3.RIGHT, p.z) * Basis(Vector3.UP, -PI))
	if _prop == null:
		return
	# the prop stays upright in the hand (dangling when sulky); twirled while calling, flicked
	# during a sly look
	var upright := (_arms[0].basis.inverse() * Basis(Vector3.BACK, -0.12)).get_rotation_quaternion()
	var limp := (_arms[0].basis.inverse() * Basis(Vector3.BACK, -2.2)).get_rotation_quaternion()
	_prop.quaternion = upright.slerp(limp, _droop)
	var twirl := 0.0
	if mood == "calling":
		twirl = TWIRL_SWING
	elif mood == "sly":
		twirl = 0.35 * TWIRL_SWING * clampf(sin(sly_k / SLY_TIME * PI), 0.0, 1.0)
	_spin.basis = Basis(Vector3.UP, twirl * sin(t * TWIRL_RATE))
	# the loose parts fly out with the spin's speed and drop back as it turns round
	var fling := minf(absf(twirl * TWIRL_RATE * cos(t * TWIRL_RATE)) * FLING, 1.45)
	_fling = lerpf(_fling, fling, k)
	for i in _swings.size():
		_swings[i].basis = _swing_rest[i] * Basis(Vector3.BACK, _fling)


## The nearest guest in range, local to this Imp, or Vector3.INF.
func _nearest(guests: PackedVector3Array) -> Vector3:
	if not is_inside_tree():
		return Vector3.INF
	var best := Vector3.INF
	var best_d := LOOK_RANGE * LOOK_RANGE
	for g in guests:
		var d := global_position.distance_squared_to(g)
		if d < best_d:
			best_d = d
			best = to_local(g)
	return best


## The guests' arm finish (no cloak billow) in the body colour's gradient on the body, horns and
## arms; the flat ink on the face shells.
func _apply_materials(mats: EdoMaterials, body_color: Color, rig_scale: float) -> void:
	var spirit_set := mats.make_spirit(rig_scale, 0.0)
	var skin: ShaderMaterial = spirit_set["arm"]
	var colors := body_gradient(body_color)
	skin.set_shader_parameter("col_top", colors[0])
	skin.set_shader_parameter("col_mid", colors[1])
	skin.set_shader_parameter("col_bot", colors[2])
	var face := _model.find_child("Face", true, false)
	for mesh in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = spirit_set["face"] if face.is_ancestor_of(mi) else skin


## The prop in its right hand (StreetModels.IMP_PROPS; "" or an unknown id = empty-handed), in the
## stalls' toon finish, with its moving parts (Spin, Swing_N).
func _attach_prop(mats: EdoMaterials, prop_id: String) -> void:
	var scene := StreetModels.IMP_PROPS.get(prop_id) as PackedScene
	if scene == null:
		if not prop_id.is_empty():
			push_warning("StreetImp: no prop model %s" % prop_id)
		return
	_prop = scene.instantiate() as Node3D
	_prop.name = "Prop"
	mats.apply_stall(_prop, mats.make_stall(Vector3.ZERO, Vector3.ZERO))
	(_model.find_child("Anchor_Hand_R", true, false) as Node3D).add_child(_prop)
	_spin = _prop.find_child("Spin", true, false) as Node3D
	for child in _spin.get_children():
		if String(child.name).begins_with("Swing_"):
			_swings.append(child)
			_swing_rest.append((child as Node3D).basis)

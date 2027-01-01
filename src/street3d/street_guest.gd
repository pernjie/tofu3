extends RefCounted
## One live guest on the 3D street: a Basic Spirit Guest rig (SpiritRig) plus the motion
## state Street3DView animates (foot position, facing, expression, fade scale).
##
## Motion is a polyline walk: walk_animation() eases the spirit along world waypoints (the
## snake route's walkway points and stair flights, or the river-dock steps on spawn), facing
## along its heading (three-quarter toward the camera on walkways, back view on stairs) and
## trailing its silk hem. Every animation is a MethodAnimation, so AnimationCoordinator can
## batch, speed up or skip it; skip() snaps to the end state.

const SpiritRig = preload("res://src/street3d/spirit_rig.gd")
const CritterRig = preload("res://src/street3d/critter_rig.gd")
const BeastRig = preload("res://src/street3d/beast_rig.gd")
const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const StreetModels = preload("res://src/street3d/street_models.gd")
const GuestProps = preload("res://src/street3d/guest_props.gd")
const FormPuff = preload("res://src/street3d/form_puff.gd")
const Whirlwind = preload("res://src/street3d/whirlwind.gd")
const SomersaultCloud = preload("res://src/street3d/somersault_cloud.gd")

## Facing (yaw about +Y): along a walkway, three-quarter toward the camera; climbing away from
## the camera, three-quarter back view; at rest, a gentle turn toward the street.
const GLIDE_YAW: float = 0.62
const CLIMB_YAW: float = 2.5
const REST_YAW: float = 0.22
## A parade beast walks on legs, so it faces straight along its path, side-on (its head is turned
## toward the camera), never at the guests' three-quarter glide; it climbs away from the camera.
const BEAST_YAW: float = PI / 2.0
const BEAST_CLIMB_YAW: float = PI
const TRAIL: float = 0.09
## Seconds a "happy" expression lasts after a need is fulfilled.
const HAPPY_TIME: float = 1.3
## A change of form (the Spider Lady at Midnight): how long it takes and when, inside it, the
## props swap (hidden by the puff and the spin).
const FORM_TIME: float = 0.85
const FORM_SWAP: float = 0.4

var guest: GuestInstance
## The body rig: SpiritRig (guests and bosses), CritterRig (summoned critters) or BeastRig (parade
## beasts with their own body); all of them read stand_pos / yaw / travel_trail / state.
var spirit
## A parade beast on its own body (BeastRig): it faces along its path and has no props or forms.
var is_beast: bool = false
## Toon material shared by this guest's props (GuestProps); null when it wears none.
var prop_material: ShaderMaterial
var node: Node3D
var look_scale: float = 1.0
var pos: Vector3 = Vector3.ZERO
var yaw: float = REST_YAW
## 0..1 fade (spawn / exit), multiplied with the look scale.
var fade: float = 1.0
## Below 1 only while the guest stands in a crowded stall area (GuestArea); only walk_animation
## changes it, and every walk that ends on the street brings it back to 1.
var crowd: float = 1.0
## Expression the guest rests in (idle / peeking); "happy" overrides it until happy_until.
var mood: String = "idle"
var happy_until: float = -1.0
## Extra hem trail from world travel (world units, set while walking).
var travel: Vector3 = Vector3.ZERO
## The guest's current form (GuestProps forms; "" for a one-form guest).
var form: String = ""
## Extra turn and squash while changing form (form_animation).
var spin: float = 0.0
## Somersault (radians about the body's side axis, round its middle): the Monkey King's flip.
var flip: float = 0.0
var squash: float = 0.0
var _mats: EdoMaterials
## The body and arm materials (EdoMaterials.make_spirit), recoloured when a boss changes form.
var _body_set: Dictionary = {}
var _puff: Node3D
var _whirlwind: Node3D
## Where the guest's last queued motion ends (motions in one batch chain from here).
var goal: Vector3 = Vector3.ZERO
## Leaving the street (ascend / descend / banish played): no longer pickable.
var leaving: bool = false


func _init(p_guest: GuestInstance, parent: Node3D, mats: EdoMaterials, phase: float) -> void:
	guest = p_guest
	var def := guest.definition as GuestDefinition
	var critter := StreetModels.critter_scene(def.id if def else "")
	node = StreetModels.guest_scene(def).instantiate() as Node3D
	node.name = "Guest_%s" % guest.instance_id
	parent.add_child(node)
	_mats = mats
	if StreetModels.beast_scene(def.id if def else ""):
		is_beast = true
		look_scale = StreetModels.guest_look(def)["scale"]
		yaw = -BEAST_YAW
		spirit = BeastRig.new(node, mats, {"state": "idle", "phase": phase, "yaw": yaw})
		return
	var base := node.find_child("CritterBase" if critter else "SpiritBase") as Node3D
	var rig: Dictionary = base.get_meta("extras", {})
	var spirit_set := mats.make_spirit(rig.get("rig_scale", SpiritRig.RIG_SCALE),
			rig.get("rig_origin_y", SpiritRig.RIG_ORIGIN_Y))
	_body_set = spirit_set
	if def and not critter:
		# a guest that changed form before it reached the street (a clone) arrives changed
		form = guest.form if GuestProps.forms(def.id).has(guest.form) else GuestProps.start_form(def.id)
	var look := StreetModels.guest_look(def, form)
	look_scale = look["scale"]
	_apply_colors(look["colors"])
	mats.apply_spirit(node, spirit_set)
	var rig_script: GDScript = CritterRig if critter else SpiritRig
	spirit = rig_script.new(node, {"state": "idle", "phase": phase})
	var body_materials: Array[ShaderMaterial] = [spirit_set["body"], spirit_set["body_ink"]]
	spirit.body_materials = body_materials
	spirit.body_ink = spirit_set["body_ink"]
	if def and not critter:
		prop_material = GuestProps.attach(spirit, def.id, mats, form)


## Body colours for the current form (a boss's own colour; none keeps the shared gradient).
func _apply_colors(colors: Array) -> void:
	if colors.size() != 3:
		return
	for key: String in ["body", "arm"]:
		var mat: ShaderMaterial = _body_set[key]
		mat.set_shader_parameter("col_top", colors[0])
		mat.set_shader_parameter("col_mid", colors[1])
		mat.set_shader_parameter("col_bot", colors[2])


func free_node() -> void:
	if is_instance_valid(node):
		node.queue_free()
	if is_instance_valid(_puff):
		_puff.queue_free()
	if is_instance_valid(_whirlwind):
		_whirlwind.queue_free()


func is_shown() -> bool:
	return is_instance_valid(node) and fade * look_scale > 0.01


## The guest's size now: its look scale, and a little smaller in a crowded stall.
func size() -> float:
	return look_scale * crowd


## Head centre (world), for picking and floating feedback.
func head_world() -> Vector3:
	return pos + Vector3(0.0, spirit.head_y * size(), 0.0)


func set_happy(now: float) -> void:
	happy_until = now + HAPPY_TIME


## Per frame: pose the rig at `now` (the real lantern lights around it light it).
func update(now: float) -> void:
	var want := "happy" if now < happy_until else mood
	if spirit.state != want:
		spirit.set_state(want)
	spirit.stand_pos = pos
	spirit.yaw = yaw + spin
	var base_r := Basis(Vector3.UP, yaw)
	spirit.travel_trail = base_r.inverse() * travel
	spirit.update(now)
	if flip != 0.0:
		var mid := Vector3(0.0, spirit.head_y * 0.55, 0.0)
		node.transform = (node.transform * Transform3D(Basis.IDENTITY, mid) * Transform3D(Basis(Vector3.RIGHT, flip))
				* Transform3D(Basis.IDENTITY, -mid))
	var s := maxf(fade * size(), 0.001)
	# a beast's head is turned toward the camera side of its body, so it is mirrored when it walks
	# the other way (toward +X)
	var mirror := -1.0 if is_beast and sin(yaw) > 0.0 else 1.0
	node.scale = Vector3(s * (1.0 + 0.1 * squash) * mirror, s * (1.0 - 0.14 * squash), s * (1.0 + 0.1 * squash))
	node.visible = fade > 0.01


## Switches to another of the guest's forms at once (a guest arriving already changed).
func set_form(value: String) -> void:
	if value == form or not (guest and guest.definition):
		return
	GuestProps.detach(spirit)
	prop_material = GuestProps.attach(spirit, guest.definition.id, _mats, value)
	form = value
	_apply_colors(StreetModels.guest_look(guest.definition as GuestDefinition, value)["colors"])


## Changes form with a flourish: the guest squashes and spins inside a puff of mist, the props
## swap while the puff hides them, and the new form's moving parts (the Spider Lady's legs)
## unfold out of the puff with a little overshoot.
func form_animation(host: Node, value: String) -> MethodAnimation:
	var state := {"swapped": false}
	var start := func() -> void:
		if _puff == null:
			_puff = FormPuff.new(StreetModels.FORM_PUFFS.get(guest.definition.id if guest.definition else "", "mist"))
			node.get_parent().add_child(_puff)
	var step := func(k: float) -> void:
		spin = TAU * (1.0 - pow(1.0 - k, 2.2))
		squash = sin(PI * smoothstep(0.0, FORM_SWAP * 1.6, k)) * (1.0 - smoothstep(FORM_SWAP, 1.0, k))
		if not state["swapped"] and k >= FORM_SWAP:
			state["swapped"] = true
			set_form(value)
		if state["swapped"]:
			var g := clampf((k - FORM_SWAP) / (1.0 - FORM_SWAP), 0.0, 1.0)
			spirit.prop_grow = _overshoot(g)
		if _puff:
			_puff.position = spirit.root_world + Vector3(0.0, -0.3 * look_scale, 0.0)
			_puff.set_progress(k, look_scale)
	var finish := func() -> void:
		if not state["swapped"]:
			set_form(value)
		spin = 0.0
		squash = 0.0
		spirit.prop_grow = 1.0
		if _puff:
			_puff.queue_free()
			_puff = null
	return MethodAnimation.create(host, FORM_TIME, step, start, finish)


## Ease out with a small overshoot (0 -> 1.08 -> 1).
static func _overshoot(t: float) -> float:
	var c := 1.9
	var u := t - 1.0
	return 1.0 + (c + 1.0) * u * u * u + c * u * u


# ---------------------------------------------------------------- animations

## Walk along `points` (world, points[0] is replaced by wherever the spirit is when the
## animation starts). fade_in / fade_out ramp the spirit's scale over the first / last 40%.
## to_crowd is the size the walk eases to: 1 (the default, so every walk that ends on the street
## restores full size), or less for a place in a crowded stall area.
func walk_animation(host: Node, points: PackedVector3Array, duration: float, end_mood: String = "idle",
		end_yaw: float = INF, fade_in: bool = false, fade_out: bool = false,
		to_crowd: float = 1.0) -> MethodAnimation:
	goal = points[points.size() - 1]
	# lambdas capture locals by value: the path lives in a shared dictionary
	var walk := {"path": Array(points), "lengths": [], "total": 0.0, "crowd": crowd}
	var start := func() -> void:
		var path: Array = walk["path"]
		path[0] = pos
		var lengths: Array = [0.0]
		var total := 0.0
		for i in range(1, path.size()):
			total += (path[i - 1] as Vector3).distance_to(path[i])
			lengths.append(total)
		walk["lengths"] = lengths
		walk["total"] = total
		walk["crowd"] = crowd
		mood = "idle"
		if fade_in:
			fade = 0.0
	var step := func(k: float) -> void:
		var path: Array = walk["path"]
		var lengths: Array = walk["lengths"]
		var e := smoothstep(0.0, 1.0, k) if path.size() <= 2 else k
		var d: float = e * float(walk["total"])
		var seg := 1
		while seg < path.size() - 1 and float(lengths[seg]) < d:
			seg += 1
		var span: float = maxf(float(lengths[seg]) - float(lengths[seg - 1]), 1e-4)
		var a: Vector3 = path[seg - 1]
		var b: Vector3 = path[seg]
		pos = a.lerp(b, clampf((d - float(lengths[seg - 1])) / span, 0.0, 1.0))
		var heading := Vector3(b.x - a.x, 0.0, b.z - a.z)
		if heading.length() > 1e-3 and k < 1.0:
			yaw = lerp_angle(yaw, facing(heading, yaw), 0.25)
			travel = -heading.normalized() * TRAIL
		if fade_in:
			fade = smoothstep(0.0, 0.4, k)
		if fade_out:
			fade = 1.0 - smoothstep(0.6, 1.0, k)
		crowd = lerpf(float(walk["crowd"]), to_crowd, smoothstep(0.0, 1.0, k))
	var finish := func() -> void:
		var path: Array = walk["path"]
		pos = path[path.size() - 1]
		travel = Vector3.ZERO
		mood = end_mood
		yaw = end_yaw if end_yaw != INF else rest_yaw()
		fade = 0.0 if fade_out else 1.0
		crowd = to_crowd
	return MethodAnimation.create(host, duration, step, start, finish)


## How long a boss's entry takes (it holds the turn only that long; skip and speed apply).
const ENTRY_TIME: float = 2.0


## A boss's entry where it will stand (StreetModels.ENTRIES). "whirlwind": a whirlwind spins up
## on the spot, the Tengu spins down out of the air inside it, slowing, lands with a little squash,
## and the wind flares out and blows away. "cloud": a golden cloud swirls in to the spot, the
## Monkey King drops out of the sky in one somersault, lands on it with a squash, and the cloud
## melts away.
func entry_animation(host: Node, at: Vector3, style: String = "whirlwind") -> MethodAnimation:
	goal = at
	var start := func() -> void:
		pos = at
		fade = 0.0
		mood = "idle"
		if _whirlwind == null:
			_whirlwind = SomersaultCloud.new() if style == "cloud" else Whirlwind.new()
			node.get_parent().add_child(_whirlwind)
		_whirlwind.position = at
	var step := func(k: float) -> void:
		if style == "cloud":
			# he somersaults at the top of a little hop, and starts to drop as the flip comes round,
			# so the last of the turn and the fall overlap; he falls like a thrown ball, quicker
			# toward the cloud, upright as he lands
			var rise := clampf((k - 0.18) / 0.24, 0.0, 1.0)
			var t := clampf((k - 0.42) / 0.3, 0.0, 1.0)
			var top := 1.7 - 0.14 * (1.0 - rise) * (1.0 - rise)
			pos = at + Vector3(0.0, look_scale * top * (1.0 - t * t), 0.0)
			fade = smoothstep(0.16, 0.28, k)
			flip = -TAU * smoothstep(0.18, 0.56, k)
			squash = 0.8 * sin(PI * smoothstep(0.7, 0.92, k))
		else:
			var fall := smoothstep(0.18, 0.78, k)
			pos = at + Vector3(0.0, 1.3 * look_scale * (1.0 - fall) * (1.0 - fall), 0.0)
			fade = smoothstep(0.16, 0.42, k)
			spin = TAU * 3.0 * (1.0 - pow(1.0 - smoothstep(0.16, 0.82, k), 2.0))
			squash = 0.7 * sin(PI * smoothstep(0.74, 0.96, k))
		if _whirlwind:
			_whirlwind.set_progress(k, look_scale)
	var finish := func() -> void:
		pos = at
		fade = 1.0
		spin = 0.0
		flip = 0.0
		squash = 0.0
		if _whirlwind:
			_whirlwind.queue_free()
			_whirlwind = null
	return MethodAnimation.create(host, ENTRY_TIME, step, start, finish)


## How long a clone takes to pop in (it holds the turn only that long).
const CLONE_TIME: float = 0.7


## The Monkey King's clone pops in where it stands out of a puff of golden hairs (in the story he
## blows on a few plucked hairs and they become copies of him), with one quick flip.
func clone_animation(host: Node, at: Vector3) -> MethodAnimation:
	goal = at
	var start := func() -> void:
		pos = at
		fade = 0.0
		if _puff == null:
			_puff = FormPuff.new("hairs")
			node.get_parent().add_child(_puff)
	var step := func(k: float) -> void:
		fade = smoothstep(0.15, 0.55, k)
		flip = -TAU * smoothstep(0.12, 0.75, k)
		pos = at + Vector3(0.0, 0.35 * look_scale * sin(PI * smoothstep(0.1, 0.8, k)), 0.0)
		squash = 0.6 * sin(PI * smoothstep(0.75, 1.0, k))
		if _puff:
			_puff.position = at + Vector3(0.0, 0.6 * look_scale, 0.0)
			_puff.set_progress(k, look_scale)
	var finish := func() -> void:
		pos = at
		fade = 1.0
		flip = 0.0
		squash = 0.0
		if _puff:
			_puff.queue_free()
			_puff = null
	return MethodAnimation.create(host, CLONE_TIME, step, start, finish)


## Pop in where the guest stands (summoned mid-street).
func appear_animation(host: Node, at: Vector3) -> MethodAnimation:
	goal = at
	return MethodAnimation.create(host, 0.5, func(k: float) -> void: fade = smoothstep(0.0, 1.0, k),
			func() -> void:
				pos = at
				fade = 0.0)


## Ascend (satisfied, happy and rising) or descend (left wanting, sinking), fading out.
func leave_animation(host: Node, now_fn: Callable, rise: float, happy: bool) -> MethodAnimation:
	leaving = true
	var from := {"pos": Vector3.ZERO}
	return MethodAnimation.create(host, 0.9, func(k: float) -> void:
		pos = (from["pos"] as Vector3) + Vector3(0.0, rise * smoothstep(0.0, 1.0, k), 0.0)
		fade = 1.0 - smoothstep(0.35, 1.0, k),
		func() -> void:
			from["pos"] = pos
			mood = "idle"
			if happy:
				set_happy(float(now_fn.call()) + 2.0))


## Banished: a quick lift, spin and shrink.
func banish_animation(host: Node) -> MethodAnimation:
	leaving = true
	var from := {"pos": Vector3.ZERO, "yaw": 0.0}
	return MethodAnimation.create(host, 0.45, func(k: float) -> void:
		pos = (from["pos"] as Vector3) + Vector3(0.0, 0.35 * k, 0.0)
		yaw = float(from["yaw"]) + k * TAU
		fade = 1.0 - smoothstep(0.2, 1.0, k),
		func() -> void:
			from["pos"] = pos
			from["yaw"] = yaw)


## Facing for a heading: a beast's side-on facing, everyone else's heading_yaw.
func facing(h: Vector3, prev: float) -> float:
	return beast_yaw(h, prev) if is_beast else heading_yaw(h, prev)


## Facing at rest, on the side the guest last faced: a gentle turn toward the street, or a beast
## staying side-on.
func rest_yaw() -> float:
	var side := signf(sin(yaw)) if absf(sin(yaw)) > 1e-3 else 1.0
	return (BEAST_YAW if is_beast else REST_YAW) * side


## A beast's facing for a heading: side-on along the walkways, straight away up the stairs.
static func beast_yaw(h: Vector3, prev: float) -> float:
	if h.length() < 1e-3:
		return prev
	if absf(h.x) >= absf(h.z):
		return BEAST_YAW * signf(h.x)
	return BEAST_CLIMB_YAW if h.z < 0.0 else 0.0


## Facing for a heading: three-quarter toward the camera along the walkways, three-quarter
## back view when moving away (stairs, dock steps), keeping the side of the previous facing.
static func heading_yaw(h: Vector3, prev: float) -> float:
	if h.length() < 1e-3:
		return prev
	if absf(h.x) >= absf(h.z):
		return GLIDE_YAW * signf(h.x)
	if h.z < 0.0:
		var side := signf(sin(prev)) if absf(sin(prev)) > 1e-3 else 1.0
		return CLIMB_YAW * side
	return 0.0

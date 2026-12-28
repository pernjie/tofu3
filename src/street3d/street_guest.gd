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
const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const StreetModels = preload("res://src/street3d/street_models.gd")
const GuestProps = preload("res://src/street3d/guest_props.gd")

## Facing (yaw about +Y): along a walkway, three-quarter toward the camera; climbing away from
## the camera, three-quarter back view; at rest, a gentle turn toward the street.
const GLIDE_YAW: float = 0.62
const CLIMB_YAW: float = 2.5
const REST_YAW: float = 0.22
const TRAIL: float = 0.09
## Seconds a "happy" expression lasts after a need is fulfilled.
const HAPPY_TIME: float = 1.3

var guest: GuestInstance
var spirit: SpiritRig
## Toon material shared by this guest's props (GuestProps); null when it wears none.
var prop_material: ShaderMaterial
var node: Node3D
var look_scale: float = 1.0
var pos: Vector3 = Vector3.ZERO
var yaw: float = REST_YAW
## 0..1 fade (spawn / exit), multiplied with the look scale.
var fade: float = 1.0
## Expression the guest rests in (idle / peeking); "happy" overrides it until happy_until.
var mood: String = "idle"
var happy_until: float = -1.0
## Extra hem trail from world travel (world units, set while walking).
var travel: Vector3 = Vector3.ZERO
## Where the guest's last queued motion ends (motions in one batch chain from here).
var goal: Vector3 = Vector3.ZERO
## Leaving the street (ascend / descend / banish played): no longer pickable.
var leaving: bool = false


func _init(p_guest: GuestInstance, parent: Node3D, mats: EdoMaterials, phase: float) -> void:
	guest = p_guest
	var def := guest.definition as GuestDefinition
	var critter := StreetModels.critter_scene(def.id if def else "")
	node = (critter if critter else StreetModels.SPIRIT).instantiate() as Node3D
	node.name = "Guest_%s" % guest.instance_id
	parent.add_child(node)
	var base := node.find_child("CritterBase" if critter else "SpiritBase") as Node3D
	var rig: Dictionary = base.get_meta("extras", {})
	var spirit_set := mats.make_spirit(rig.get("rig_scale", SpiritRig.RIG_SCALE),
			rig.get("rig_origin_y", SpiritRig.RIG_ORIGIN_Y))
	var look := StreetModels.guest_look(guest.definition as GuestDefinition)
	look_scale = look["scale"]
	var colors: Array = look["colors"]
	if colors.size() == 3:
		for key: String in ["body", "arm"]:
			var mat: ShaderMaterial = spirit_set[key]
			mat.set_shader_parameter("col_top", colors[0])
			mat.set_shader_parameter("col_mid", colors[1])
			mat.set_shader_parameter("col_bot", colors[2])
	mats.apply_spirit(node, spirit_set)
	var rig_script: GDScript = CritterRig if critter else SpiritRig
	spirit = rig_script.new(node, {"state": "idle", "phase": phase})
	spirit.body_materials = [spirit_set["body"], spirit_set["body_ink"]]
	spirit.body_ink = spirit_set["body_ink"]
	if def and not critter:
		prop_material = GuestProps.attach(spirit, def.id, mats)


func free_node() -> void:
	if is_instance_valid(node):
		node.queue_free()


func is_shown() -> bool:
	return is_instance_valid(node) and fade * look_scale > 0.01


## Head centre (world), for picking and floating feedback.
func head_world() -> Vector3:
	return pos + Vector3(0.0, spirit.head_y * look_scale, 0.0)


func set_happy(now: float) -> void:
	happy_until = now + HAPPY_TIME


## Per frame: pose the rig at `now` (the real lantern lights around it light it).
func update(now: float) -> void:
	var want := "happy" if now < happy_until else mood
	if spirit.state != want:
		spirit.set_state(want)
	spirit.stand_pos = pos
	spirit.yaw = yaw
	var base_r := Basis(Vector3.UP, yaw)
	spirit.travel_trail = base_r.inverse() * travel
	spirit.update(now)
	node.scale = Vector3.ONE * maxf(fade * look_scale, 0.001)
	node.visible = fade > 0.01


# ---------------------------------------------------------------- animations

## Walk along `points` (world, points[0] is replaced by wherever the spirit is when the
## animation starts). fade_in / fade_out ramp the spirit's scale over the first / last 40%.
func walk_animation(host: Node, points: PackedVector3Array, duration: float, end_mood: String = "idle",
		end_yaw: float = INF, fade_in: bool = false, fade_out: bool = false) -> MethodAnimation:
	goal = points[points.size() - 1]
	# lambdas capture locals by value: the path lives in a shared dictionary
	var walk := {"path": Array(points), "lengths": [], "total": 0.0}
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
			yaw = lerp_angle(yaw, heading_yaw(heading, yaw), 0.25)
			travel = -heading.normalized() * TRAIL
		if fade_in:
			fade = smoothstep(0.0, 0.4, k)
		if fade_out:
			fade = 1.0 - smoothstep(0.6, 1.0, k)
	var finish := func() -> void:
		var path: Array = walk["path"]
		pos = path[path.size() - 1]
		travel = Vector3.ZERO
		mood = end_mood
		yaw = end_yaw if end_yaw != INF else REST_YAW * (signf(sin(yaw)) if absf(sin(yaw)) > 1e-3 else 1.0)
		fade = 0.0 if fade_out else 1.0
	return MethodAnimation.create(host, duration, step, start, finish)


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

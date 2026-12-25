extends RefCounted
## Spirit guests on the terraced street, following the bottom-up ascending snake route
## (StreetLayout): each walker rises out of the river mist at the dock, floats up the dock
## steps under the entry archway, strolls Lane 1's front walkway left -> right, climbs the
## right stone stair to Lane 2, strolls it right -> left, climbs the left stair to Lane 3,
## strolls it left -> right and fades into the moon gate at the far end of the highest active
## lane, stepping up to peek into a few stalls on the way (a happy bounce when served). Plus
## a happy guest inside every active Shadow Theatre. Every position is a pure function of the
## clock, so frozen captures are exact.

const LookdevSpirit = preload("res://src/art_test/lookdev_spirit.gd")
const LookdevMaterials = preload("res://src/art_test/lookdev_materials.gd")
const StreetLayout = preload("res://src/art_test/street_layout.gd")
const StreetStall = preload("res://src/art_test/street_stall.gd")
const SPIRIT_SCENE: PackedScene = preload("res://assets/models/spirit_base.glb")

## Walkers on the route per number of active lanes (evenly spaced along one shared period).
const WALKERS: Array[int] = [0, 3, 5, 7]
## Phase of the walker train per number of active lanes (fraction of the period). Spacing stays
## even; the phase is chosen so the look-dev capture frame (t = 6.3) shows the route's key
## beats: a spirit landing at the dock, one mid-climb on each active staircase.
const PHASE: Array[float] = [0.0, 0.2, 0.1575, 0.3075]
const SPEED: float = 1.05
const CLIMB_SPEED: float = 0.75
const PEEK_TIME: float = 2.6
const HAPPY_TIME: float = 1.2
const REST_TIME: float = 0.8
const FADE_TIME: float = 1.3
const TURN_TIME: float = 0.45
const MAX_PEEKS_PER_LANE: int = 2
## Peek spot: on the walkway's back edge beside the counter, clear of the pips (|x| <= 0.53).
const PEEK_DX: float = 1.3
const PEEK_Z: float = 1.74
const GLIDE_YAW: float = 0.62
## Three-quarter back view while climbing away from the camera.
const CLIMB_YAW: float = 2.5
const PEEK_YAW: float = 0.9
const TRAIL: float = 0.09

var walkers: Array[Dictionary] = []
var occupants: Array[Dictionary] = []
## Spirits drawn this frame (for sparkles / contact shadows).
var active: Array = []

var _layout: StreetLayout
var _stalls: Array = []
## active lanes -> {"period": float, "routes": Array[Array[Dictionary]]}
var _plans: Dictionary = {}


func _init(parent: Node3D, mats: LookdevMaterials, layout: StreetLayout, stalls: Array) -> void:
	_layout = layout
	_stalls = stalls
	var most: int = WALKERS.max()
	for i in most:
		var spirit := _make_spirit(parent, mats, "Walker_%d" % (i + 1), {"state": "idle", "phase": 0.9 * i})
		walkers.append({"spirit": spirit, "index": i})
	for lanes in range(1, StreetLayout.LANE_COUNT + 1):
		_plans[lanes] = _plan_all(lanes)
	for stall: StreetStall in stalls:
		if stall.kind != "theatre":
			continue
		var spirit := _make_spirit(parent, mats, "Guest_L%d_S%d" % [stall.lane + 1, stall.slot + 1], {
			"state": "happy", "phase": 1.7 + stall.slot * 0.83 + stall.lane * 0.41, "yaw": 0.62, "pos": stall.guest_anchor,
		})
		occupants.append({"spirit": spirit, "stall": stall})


## Moves every spirit to time t. Returns walker contact shadows (xyz foot, w radius).
func update(t: float, active_lanes: int, midnight: float, flick: float) -> Array[Vector4]:
	active.clear()
	var shadows: Array[Vector4] = []
	var plan: Dictionary = _plans[clampi(active_lanes, 1, StreetLayout.LANE_COUNT)]
	var count: int = WALKERS[clampi(active_lanes, 1, StreetLayout.LANE_COUNT)]
	var period: float = plan["period"]
	for w in walkers:
		var spirit: LookdevSpirit = w["spirit"]
		var i: int = w["index"]
		var pose := {}
		if i < count:
			var offset := period * (float(i) / count + PHASE[clampi(active_lanes, 1, StreetLayout.LANE_COUNT)])
			pose = _pose(plan["routes"][i], fposmod(t + offset, period))
		var shown: bool = not pose.is_empty() and pose["scale"] > 0.01
		spirit.node.visible = shown
		if not shown:
			continue
		if spirit.state != pose["state"]:
			spirit.set_state(pose["state"])
		spirit.stand_pos = pose["pos"]
		spirit.yaw = pose["yaw"]
		var base_r := Basis(Vector3.UP, spirit.yaw)
		spirit.travel_trail = base_r.inverse() * (pose["trail"] as Vector3)
		var lamp := _nearest_light(pose["lane"], pose["pos"], midnight)
		spirit.update(t, lamp[0], lamp[1], flick)
		var s: float = pose["scale"]
		spirit.node.scale = Vector3.ONE * s
		active.append(spirit)
		var foot: Vector3 = pose["pos"]
		shadows.append(Vector4(spirit.root_world.x + 0.06, foot.y, spirit.root_world.z + 0.06, 0.5 * s))
	for o in occupants:
		var spirit: LookdevSpirit = o["spirit"]
		var stall: StreetStall = o["stall"]
		var shown := stall.lane < active_lanes and stall.has_guest()
		spirit.node.visible = shown
		var shadow := Vector4(0.0, 0.0, 1.0, 0.0)
		if shown:
			spirit.update(t, stall.light_main, StreetStall.light("screen_glow", midnight), flick)
			active.append(spirit)
			shadow = Vector4(spirit.root_world.x + 0.06, spirit.root_world.z + 0.06, 0.48, 0.4)
		stall.material.set_shader_parameter("guest_shadow", shadow)
		stall.material.set_shader_parameter("guest_shadow_y", stall.guest_anchor.y if shown else -10.0)
	return shadows


func _make_spirit(parent: Node3D, mats: LookdevMaterials, node_name: String, cfg: Dictionary) -> LookdevSpirit:
	var node := SPIRIT_SCENE.instantiate() as Node3D
	node.name = node_name
	parent.add_child(node)
	var rig: Dictionary = (node.find_child("SpiritBase") as Node3D).get_meta("extras", {})
	var spirit_set := mats.make_spirit(rig.get("rig_scale", LookdevSpirit.RIG_SCALE),
			rig.get("rig_origin_y", LookdevSpirit.RIG_ORIGIN_Y))
	mats.apply_spirit(node, spirit_set)
	var spirit := LookdevSpirit.new(node, cfg)
	spirit.body_materials = [spirit_set["body"], spirit_set["body_ink"]]
	spirit.lantern_materials = [spirit_set["body"], spirit_set["arm"]]
	spirit.body_ink = spirit_set["body_ink"]
	return spirit


# ---------------------------------------------------------------- route planning

## Every walker's route for `lanes` active lanes, padded to one shared period so the walkers
## stay evenly spaced along the snake.
func _plan_all(lanes: int) -> Dictionary:
	var routes: Array = []
	var longest := 0.0
	for i in WALKERS[lanes]:
		var segs := _plan(lanes, i)
		routes.append(segs)
		longest = maxf(longest, float(segs[-1]["t1"]))
	return {"period": longest + REST_TIME, "routes": routes}


## Deterministic route: segments {t0, t1, a, b, state, yaw, lane, fade, trail}.
func _plan(lanes: int, id: int) -> Array[Dictionary]:
	var segs: Array[Dictionary] = []
	var lay := _layout
	var e := lay.entry_origin()
	var pier_y := -1.28
	var dock_foot := Vector3(e.x, pier_y + 0.02, lay.front + 1.95)
	# rise out of the river mist at the dock, float up the steps under the archway
	_add(segs, Vector3(e.x + 0.15, lay.river_y - 0.25, lay.front + 3.1), dock_foot, 0, "in", FADE_TIME * 1.5)
	_add(segs, dock_foot, Vector3(e.x, 0.02, lay.front - 0.12), 0, "", -CLIMB_SPEED)
	var p := Vector3(e.x, lay.walk_y, lay.walk_z)
	_add(segs, segs[-1]["b"], p, 0, "", -SPEED)
	for lane in lanes:
		var o := lay.lane_origin(lane)
		var dir := StreetLayout.lane_dir(lane)
		var last := lane == lanes - 1
		var x_end := lay.route_x(lay.exit_side(lanes) if last else lay.stair_side(lane))
		var lane_stalls: Array = _stalls.filter(func(s: StreetStall) -> bool: return s.lane == lane)
		lane_stalls.sort_custom(func(a: StreetStall, b: StreetStall) -> bool: return a.slot * dir < b.slot * dir)
		var visits := 0
		for stall: StreetStall in lane_stalls:
			var roll := _hash(id * 13.7 + stall.slot * 5.3 + lane * 2.9 + 0.7)
			if roll > 0.42 or visits >= MAX_PEEKS_PER_LANE:
				continue
			var peek := Vector3(stall.root.position.x - dir * PEEK_DX, o.y + lay.walk_y, o.z + PEEK_Z)
			if (peek.x - p.x) * dir < 0.6:
				continue
			_add(segs, p, peek, lane, "", -SPEED)
			p = peek
			_add(segs, p, p, lane, "", PEEK_TIME, "peeking", dir * PEEK_YAW)
			if stall.has_stock() or stall.has_guest():
				_add(segs, p, p, lane, "", HAPPY_TIME, "happy", dir * PEEK_YAW * 0.5)
			visits += 1
		var turn := Vector3(x_end, o.y + lay.walk_y, o.z + lay.walk_z)
		_add(segs, p, turn, lane, "", -SPEED)
		if last:
			# turn off the walkway and fade into the moon gate's glowing opening
			var gate := lay.exit_origin(lanes)
			var near := Vector3(gate.x, gate.y + lay.walk_y + 0.05, gate.z + 0.85)
			_add(segs, turn, near, lane, "", -SPEED * 0.8)
			_add(segs, near, Vector3(gate.x, gate.y + 0.18, gate.z - 0.2), lane, "out", FADE_TIME)
		else:
			# glide up onto the first treads, climb the flight, step onto the next walkway
			var onto := Vector3(x_end, lay.stair_y(lane, lay.walk_z) + 0.04, o.z + lay.walk_z)
			var top := Vector3(x_end, o.y + lay.rise + 0.03, o.z + lay.front - lay.setback)
			var nxt := lay.lane_origin(lane + 1)
			_add(segs, turn, onto, lane, "", -CLIMB_SPEED)
			_add(segs, onto, top, lane, "", -CLIMB_SPEED)
			p = Vector3(x_end, nxt.y + lay.walk_y, nxt.z + lay.walk_z)
			_add(segs, top, p, lane + 1, "", -CLIMB_SPEED)
	return segs


## Appends a segment from a to b. duration > 0 = fixed seconds, < 0 = -speed (m/s).
func _add(segs: Array[Dictionary], a: Vector3, b: Vector3, lane: int, fade: String, duration: float,
		state: String = "idle", yaw: float = INF) -> void:
	var t0: float = segs[-1]["t1"] if not segs.is_empty() else 0.0
	var dur := duration if duration > 0.0 else maxf(a.distance_to(b) / -duration, 0.2)
	var heading := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var moving := heading.length() > 1e-3 and state == "idle"
	if yaw == INF:
		yaw = _heading_yaw(heading, segs[-1]["yaw"] if not segs.is_empty() else CLIMB_YAW)
	segs.append({
		"t0": t0, "t1": t0 + dur, "a": a, "b": b, "state": state, "yaw": yaw, "lane": lane, "fade": fade,
		"prev_yaw": segs[-1]["yaw"] if not segs.is_empty() else yaw,
		"trail": -heading.normalized() * TRAIL if moving else Vector3.ZERO,
	})


## Facing for a heading: three-quarter toward the camera along the walkways, three-quarter
## back view when moving away (stairs, dock steps), keeping the side of the previous facing.
static func _heading_yaw(h: Vector3, prev: float) -> float:
	if h.length() < 1e-3:
		return prev
	if absf(h.x) >= absf(h.z):
		return GLIDE_YAW * signf(h.x)
	if h.z < 0.0:
		var side := signf(sin(prev)) if absf(sin(prev)) > 1e-3 else 1.0
		return CLIMB_YAW * side
	return 0.0


func _pose(segs: Array, lt: float) -> Dictionary:
	var seg: Dictionary = {}
	for s: Dictionary in segs:
		if lt < s["t1"]:
			seg = s
			break
	if seg.is_empty():
		return {}
	var t0: float = seg["t0"]
	var k := clampf((lt - t0) / maxf(float(seg["t1"]) - t0, 1e-3), 0.0, 1.0)
	var pos: Vector3 = (seg["a"] as Vector3).lerp(seg["b"], k)
	var scale := 1.0
	match seg["fade"]:
		"in": scale = smoothstep(0.0, 0.7, k)
		"out": scale = 1.0 - smoothstep(0.25, 1.0, k)
	var yaw := lerp_angle(float(seg["prev_yaw"]), float(seg["yaw"]), smoothstep(0.0, TURN_TIME, lt - t0))
	return {"scale": scale, "state": seg["state"], "pos": pos, "yaw": yaw, "trail": seg["trail"], "lane": seg["lane"]}


## The stall light a guest is lit by: the nearest stall interior on its lane (fading with
## distance), else a faint warm street glow.
func _nearest_light(lane: int, p: Vector3, midnight: float) -> Array:
	var best := Vector3(p.x, p.y + 2.2, p.z - 1.5)
	var best_col := Vector3(1.0, 0.62, 0.3) * 0.35
	var best_d := 4.5
	for stall: StreetStall in _stalls:
		var d := absf(stall.light_main.x - p.x)
		if stall.lane != lane or d >= best_d:
			continue
		best_d = d
		best = stall.light_main
		var tofu := stall.kind == "tofu"
		var c: Vector3 = StreetStall.light("tofu_glow" if tofu else "screen_glow", midnight)
		var level: float = stall.levels["tofu_interior" if tofu else "screen"]
		best_col = c * (0.45 + 0.55 * clampf(level, 0.0, 1.0))
	return [best, best_col]


static func _hash(n: float) -> float:
	var s := sin(n * 127.1 + 311.7) * 43758.5453123
	return s - floorf(s)

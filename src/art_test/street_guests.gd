extends RefCounted
## Spirit guests on the terraced street: v3 spirits gliding left -> right along each lane's
## walkway (emerging through the entry gate, peeking into a few stalls, a happy bounce when
## served, fading out past the exit gate) plus a happy guest inside every active Shadow
## Theatre. Every position is a pure function of the clock, so frozen captures are exact.

const LookdevSpirit = preload("res://src/art_test/lookdev_spirit.gd")
const LookdevMaterials = preload("res://src/art_test/lookdev_materials.gd")
const StreetLayout = preload("res://src/art_test/street_layout.gd")
const StreetStall = preload("res://src/art_test/street_stall.gd")
const SPIRIT_SCENE: PackedScene = preload("res://assets/models/spirit_base.glb")

const WALKERS_PER_LANE: int = 2
const SPEED: float = 0.95
const PEEK_TIME: float = 2.8
const HAPPY_TIME: float = 1.2
const REST_TIME: float = 1.6
## Peek spot: beside the stall's left post, clear of its counter / threshold pips.
const PEEK_DX: float = -1.95
const PEEK_DZ: float = -0.12
const GLIDE_YAW: float = 0.62
const FADE_DIST: float = 0.9

var walkers: Array[Dictionary] = []
var occupants: Array[Dictionary] = []
## Spirits drawn this frame (for sparkles / contact shadows).
var active: Array = []

var _layout: StreetLayout
var _stalls: Array = []


func _init(parent: Node3D, mats: LookdevMaterials, layout: StreetLayout, stalls: Array) -> void:
	_layout = layout
	_stalls = stalls
	for lane in StreetLayout.LANE_COUNT:
		var lane_stalls: Array = stalls.filter(func(s: StreetStall) -> bool: return s.lane == lane)
		lane_stalls.sort_custom(func(a: StreetStall, b: StreetStall) -> bool: return a.slot < b.slot)
		for w in WALKERS_PER_LANE:
			var id := lane * WALKERS_PER_LANE + w
			var spirit := _make_spirit(parent, mats, "Walker_L%d_%d" % [lane + 1, w + 1],
					{"state": "idle", "phase": 0.9 * id})
			var plan := _plan(lane, id, lane_stalls)
			plan["spirit"] = spirit
			plan["lane"] = lane
			plan["offset"] = float(plan["period"]) * (float(w) / WALKERS_PER_LANE + 0.13 * lane)
			walkers.append(plan)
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
	for w in walkers:
		var spirit: LookdevSpirit = w["spirit"]
		var lane: int = w["lane"]
		var pose := _walker_pose(w, t)
		var shown: bool = lane < active_lanes and pose["scale"] > 0.01
		spirit.node.visible = shown
		if not shown:
			continue
		if spirit.state != pose["state"]:
			spirit.set_state(pose["state"])
		spirit.stand_pos = pose["pos"]
		spirit.yaw = pose["yaw"]
		var base_r := Basis(Vector3.UP, spirit.yaw)
		spirit.travel_trail = base_r.inverse() * Vector3(-0.09 * pose["moving"], 0.0, 0.0)
		var lamp := _nearest_light(lane, pose["pos"], midnight)
		spirit.update(t, lamp[0], lamp[1], flick)
		var s: float = pose["scale"]
		if s < 0.999:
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


## Deterministic route: segments {t0, t1, x0, x1, state} from the entry gate to the exit.
func _plan(lane: int, id: int, lane_stalls: Array) -> Dictionary:
	var segs: Array[Dictionary] = []
	var x0 := _layout.gate_x(true) - FADE_DIST
	var x_end := _layout.gate_x(false) + FADE_DIST
	var x := x0
	var t := 0.0
	var visits := 0
	for stall: StreetStall in lane_stalls:
		var roll := _hash(id * 13.7 + stall.slot * 5.3 + 0.7)
		if roll > 0.52 or visits >= 3:
			continue
		var stop_x: float = stall.root.position.x + PEEK_DX
		if stop_x <= x + 0.5:
			continue
		t = _move(segs, t, x, stop_x)
		x = stop_x
		segs.append({"t0": t, "t1": t + PEEK_TIME, "x0": x, "x1": x, "state": "peeking"})
		t += PEEK_TIME
		if stall.has_stock() or stall.has_guest():
			segs.append({"t0": t, "t1": t + HAPPY_TIME, "x0": x, "x1": x, "state": "happy"})
			t += HAPPY_TIME
		visits += 1
	t = _move(segs, t, x, x_end)
	return {"segs": segs, "period": t + REST_TIME, "x0": x0, "x_end": x_end}


func _move(segs: Array[Dictionary], t: float, xa: float, xb: float) -> float:
	var dur := absf(xb - xa) / SPEED
	segs.append({"t0": t, "t1": t + dur, "x0": xa, "x1": xb, "state": "idle"})
	return t + dur


func _walker_pose(w: Dictionary, t: float) -> Dictionary:
	var lt := fposmod(t + float(w["offset"]), float(w["period"]))
	var o := _layout.lane_origin(w["lane"])
	var seg: Dictionary = {}
	for s: Dictionary in w["segs"]:
		if lt < s["t1"]:
			seg = s
			break
	if seg.is_empty():
		return {"scale": 0.0, "state": "idle", "pos": o, "yaw": 0.0, "moving": 0.0}
	var k := clampf((lt - float(seg["t0"])) / maxf(float(seg["t1"]) - float(seg["t0"]), 1e-3), 0.0, 1.0)
	var x := lerpf(seg["x0"], seg["x1"], k)
	var moving := 1.0 if seg["state"] == "idle" else 0.0
	var z := _layout.walk_z + 0.07 * sin(x * 0.9 + float(w["offset"])) * moving + PEEK_DZ * (1.0 - moving)
	var fade := smoothstep(float(w["x0"]), float(w["x0"]) + 2.0 * FADE_DIST, x)
	fade = minf(fade, 1.0 - smoothstep(float(w["x_end"]) - 2.0 * FADE_DIST, float(w["x_end"]), x))
	var lift := (1.0 - fade) * 0.35 if x > 0.0 else 0.0
	var yaw := GLIDE_YAW if moving > 0.5 else (0.36 if seg["state"] == "peeking" else 0.25)
	return {"scale": fade, "state": seg["state"], "pos": o + Vector3(x, lift, z), "yaw": yaw, "moving": moving}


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

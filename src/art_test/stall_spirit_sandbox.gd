extends Node3D
## Stall + spirit look-dev sandbox (standalone; not part of the game flow).
##
## Faithful Godot port of the locked HTML/WebGL two-stall study (tofu-stall-study) with the
## locked v3 spirit guests: Smelly Tofu Stand (product) and Shadow Theatre (service) on the
## cobble plinth, shaded with the Edo night-market toon + sumi-ink outline shaders.
## All lighting is uniform-driven (stall light rig, lanterns, street pools); no Godot lights.
##
## Public API (also used by tools/art_test/capture_lookdev.gd):
##   set_view("both"|"tofu"|"theatre"), set_tier(1..3), set_state("full"|"half"|"empty"),
##   set_lanterns(0..2), set_camera("front"|"game"|"side"), set_lighting("dusk"|"midnight"),
##   render_at(t) freezes the clock at t and snaps every smoothed value (deterministic).
##
## CLI (after --): --view= --tier= --state= --lanterns= --camera= --lighting= --time=

const LookdevSpirit = preload("res://src/art_test/lookdev_spirit.gd")
const LookdevMaterials = preload("res://src/art_test/lookdev_materials.gd")
const LANTERN_SCENES: Array[PackedScene] = [
	preload("res://assets/models/lantern_fresh.glb"),
	preload("res://assets/models/lantern_exotic.glb"),
]

## Study camera presets (degrees / world units). The game view keeps the study's 20° pitch.
const CAMERA_PRESETS: Dictionary = {
	"front": {"azim": 0.0, "elev": 6.0, "fov": 30.0, "dist": 13.4, "target": Vector3(0.0, 2.08, 0.3)},
	"game": {"azim": 0.0, "elev": 20.0, "fov": 24.0, "dist": 19.6, "target": Vector3(0.0, 1.5, 0.45)},
	"side": {"azim": -33.0, "elev": 14.0, "fov": 30.0, "dist": 14.2, "target": Vector3(0.3, 1.72, 0.45)},
}
const VIEWS: Dictionary = {
	"both": {"x": 0.0, "k": 1.0},
	"tofu": {"x": -2.65, "k": 0.8},
	"theatre": {"x": 2.65, "k": 0.8},
}
const STOCK: Array[String] = ["full", "half", "empty"]
const TIER_BOOST: Array[float] = [0.0, 0.0, 0.05, 0.14]
## Lighting values the scene script needs itself (everything else lives in the shaders as
## *_dusk / *_midnight uniform pairs blended by midnight_blend).
const LIGHTING: Dictionary = {
	"tofu_glow": [Vector3(1.0, 0.62, 0.28), Vector3(1.0, 0.58, 0.24)],
	"tofu_hot": [Vector3(1.0, 0.42, 0.16), Vector3(1.0, 0.38, 0.14)],
	"screen_glow": [Vector3(1.0, 0.76, 0.42), Vector3(1.0, 0.72, 0.38)],
	"theatre_accent": [Vector3(0.96, 0.38, 0.36), Vector3(0.96, 0.34, 0.36)],
	"lantern_fresh": [Vector3(0.8, 1.0, 0.72), Vector3(0.76, 1.0, 0.7)],
	"lantern_exotic": [Vector3(1.0, 0.7, 0.32), Vector3(1.0, 0.66, 0.28)],
	"stall_light": [1.0, 1.3],
	"pool_k": [1.0, 1.35],
}
const LIGHT_SLOTS: int = 8
const LANTERN_DROP: Vector3 = Vector3(0.0, -0.47, 0.0)
const TOFU_PIP_ON: Vector3 = Vector3(1.0, 0.9, 0.62)
const TOFU_PIP_OFF: Vector3 = Vector3(0.16, 0.1, 0.09)
const THEATRE_PIP_ON: Vector3 = Vector3(0.82, 0.98, 0.6)
const THEATRE_PIP_OFF: Vector3 = Vector3(0.14, 0.1, 0.1)

var view: String = "both"
var tier: int = 2
var stock: String = "full"
var lanterns: int = 2
var preset: String = "front"
var lighting: String = "dusk"
var frozen: bool = false
var t: float = 0.0
var midnight: float = 0.0
var levels: Dictionary = {}

var _cam: Dictionary = {}
var _cam_goal: Dictionary = {}
var _dragging: bool = false
var _mats: LookdevMaterials
var _stalls: Array[Dictionary] = []
var _spirits: Array = []
var _spirit_cfg: Array[Dictionary] = []
var _steam_local: Array[Vector3] = []

@onready var _camera: Camera3D = $Camera3D
@onready var _sky_material: ShaderMaterial = ($WorldEnvironment as WorldEnvironment).environment.sky.sky_material
@onready var _fx: Node3D = $FX
@onready var _hud: CanvasLayer = $HUD


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_sky_material.set_shader_parameter("output_srgb",
			RenderingServer.get_current_rendering_method() == "gl_compatibility")
	_mats = LookdevMaterials.new()
	_mats.apply_plinth($Plinth)
	_stalls = [
		_setup_stall($StallTofu, "tofu", _mats.make_stall(TOFU_PIP_ON, TOFU_PIP_OFF)),
		_setup_stall($StallTheatre, "theatre", _mats.make_stall(THEATRE_PIP_ON, THEATRE_PIP_OFF)),
	]
	for i in 3:
		_steam_local.append((_stalls[0]["root"].find_child("Anchor_Steam_%d" % (i + 1)) as Node3D).position)
	var tofu_x: float = _stalls[0]["x"]
	var theatre: Node3D = _stalls[1]["root"]
	var guest_anchor := theatre.find_child("Anchor_Guest") as Node3D
	_spirit_cfg = [
		{"pos": Vector3(tofu_x + 1.95, 0.0, 2.05), "yaw": -0.36, "state": "peeking", "mirror": true, "phase": 0.0},
		{"pos": theatre.position + guest_anchor.position, "yaw": 0.62, "state": "happy", "mirror": false, "phase": 1.7},
	]
	var spirit_nodes: Array[Node3D] = [$SpiritTofu, $SpiritTheatre]
	for i in 2:
		_spirits.append(_setup_spirit(spirit_nodes[i], _spirit_cfg[i], _stalls[i]))
	_hud.option_selected.connect(_on_option_selected)
	levels = _target_levels()
	_apply_cam_preset("front")
	_cam = _cam_goal.duplicate()
	_apply_cli(OS.get_cmdline_user_args())
	_sync_hud()
	_render_frame()


func _process(delta: float) -> void:
	if frozen:
		return
	var dt := minf(delta, 0.1)
	t += dt
	_advance(dt)
	_render_frame()


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb:
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var notch := -1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
			_cam_goal["dist"] = clampf(_cam_goal["dist"] * exp(notch * maxf(mb.factor, 1.0) * 0.11), 3.5, 34.0)
			_went_custom()
		return
	var mm := event as InputEventMouseMotion
	if mm and _dragging:
		_cam_goal["azim"] -= mm.relative.x * 0.007
		_cam_goal["elev"] = clampf(_cam_goal["elev"] + mm.relative.y * 0.005, -0.05, 1.2)
		_went_custom()
		return
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		_on_key(key.keycode)


# ---------------------------------------------------------------- public controls

func set_view(value: String) -> bool:
	if not VIEWS.has(value):
		return false
	view = value
	_apply_cam_preset("front" if preset == "custom" else preset)
	_sync_hud()
	return true


func set_tier(value: int) -> bool:
	if value < 1 or value > 3:
		return false
	tier = value
	if frozen:
		levels = _target_levels()
	_sync_hud()
	return true


func set_state(value: String) -> bool:
	var k := value.to_lower().split("/")[0].strip_edges()
	if k not in STOCK:
		return false
	stock = k
	if frozen:
		levels = _target_levels()
	_sync_hud()
	return true


func set_lanterns(value: int) -> bool:
	if value < 0 or value > 2:
		return false
	lanterns = value
	_sync_hud()
	return true


func set_camera(value: String) -> bool:
	if not CAMERA_PRESETS.has(value):
		return false
	_apply_cam_preset(value)
	_sync_hud()
	return true


func set_lighting(value: String) -> bool:
	if value not in ["dusk", "midnight"]:
		return false
	lighting = value
	if frozen:
		midnight = 1.0 if lighting == "midnight" else 0.0
	_sync_hud()
	return true


## Freeze the clock at `time`, snap levels / lighting / camera to their targets and redraw.
func render_at(time: float) -> void:
	frozen = true
	t = time
	levels = _target_levels()
	midnight = 1.0 if lighting == "midnight" else 0.0
	_cam = _cam_goal.duplicate()
	_render_frame()


func resume() -> void:
	frozen = false


# ---------------------------------------------------------------- setup

func _setup_stall(root: Node3D, key: String, material: ShaderMaterial) -> Dictionary:
	_mats.apply_stall(root, material)
	var hooks: Array[Node3D] = [root.find_child("LanternHook_L") as Node3D, root.find_child("LanternHook_R") as Node3D]
	var lantern_nodes: Array[Node3D] = []
	for i in 2:
		var lantern := LANTERN_SCENES[i].instantiate() as Node3D
		lantern.name = "Lantern_%d" % i
		hooks[i].add_child(lantern)
		_mats.apply_stall(lantern, material)
		lantern_nodes.append(lantern)
	var stall := {
		"key": key, "root": root, "x": root.position.x, "material": material,
		"hooks": hooks, "lanterns": lantern_nodes,
		"roofs": [root.find_child("Roof_T2") as Node3D, root.find_child("Roof_T3") as Node3D],
		"light_main": root.position + (root.find_child("Anchor_LightMain") as Node3D).position,
	}
	if key == "tofu":
		stall["light_aux"] = root.position + (root.find_child("Anchor_LightHot") as Node3D).position
		stall["stock_full"] = [root.find_child("Griddle_Full") as Node3D, root.find_child("Counter_Full") as Node3D]
		stall["stock_half"] = [root.find_child("Griddle_Half") as Node3D, root.find_child("Counter_Half") as Node3D]
	else:
		stall["light_aux"] = root.position + (root.find_child("Anchor_LightAccent") as Node3D).position
	return stall


func _setup_spirit(node: Node3D, cfg: Dictionary, stall: Dictionary) -> LookdevSpirit:
	var rig: Dictionary = (node.find_child("SpiritBase") as Node3D).get_meta("extras", {})
	var rig_scale: float = rig.get("rig_scale", LookdevSpirit.RIG_SCALE)
	var rig_origin_y: float = rig.get("rig_origin_y", LookdevSpirit.RIG_ORIGIN_Y)
	var spirit_set := _mats.make_spirit(rig_scale, rig_origin_y)
	_mats.apply_spirit(node, spirit_set)
	var spirit := LookdevSpirit.new(node, cfg)
	spirit.body_materials = [spirit_set["body"], spirit_set["body_ink"]]
	spirit.lantern_materials = [spirit_set["body"], spirit_set["arm"]]
	spirit.body_ink = spirit_set["body_ink"]
	return spirit


func _apply_cli(args: PackedStringArray) -> void:
	var time := -1.0
	for arg in args:
		var parts := arg.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2:
			continue
		var value: String = parts[1]
		match parts[0]:
			"view": set_view(value)
			"tier": set_tier(value.trim_prefix("t").trim_prefix("T").to_int())
			"state": set_state(value)
			"lanterns": set_lanterns(value.to_int())
			"camera": set_camera(value)
			"lighting": set_lighting(value)
			"time": time = value.to_float()
	if time >= 0.0:
		render_at(time)


# ---------------------------------------------------------------- state

func _target_levels() -> Dictionary:
	var si := STOCK.find(stock)
	var boost: float = TIER_BOOST[tier]
	return {
		"tofu_interior": [1.0, 0.88, 0.34][si] + boost,
		"tofu_hot": [1.0, 0.72, 0.12][si],
		"steam": [1.0, 0.6, 0.0][si],
		"tofu_pips": [5, 3, 0][si],
		"screen": [1.0, 0.9, 0.5][si] + boost * 0.6,
		"show": [1.0, 1.0, 0.0][si],
		"theatre_pips": [3, 2, 0][si],
		"guest": [1, 1, 0][si],
	}


func _advance(dt: float) -> void:
	var target := _target_levels()
	var k := 1.0 - exp(-dt * 3.2)
	for key: String in target:
		if key.ends_with("_pips") or key == "guest":
			levels[key] = target[key]
		else:
			levels[key] = lerpf(levels[key], target[key], k)
	midnight = lerpf(midnight, 1.0 if lighting == "midnight" else 0.0, 1.0 - exp(-dt * 2.5))
	var ck := 1.0 - exp(-dt * 5.0)
	for key: String in ["azim", "elev", "dist", "fov"]:
		_cam[key] = lerpf(_cam[key], _cam_goal[key], ck)
	_cam["target"] = (_cam["target"] as Vector3).lerp(_cam_goal["target"], ck)


func _apply_cam_preset(name: String) -> void:
	preset = name
	var p: Dictionary = CAMERA_PRESETS[name]
	var v: Dictionary = VIEWS[view]
	var k: float = v["k"]
	var tgt: Vector3 = p["target"]
	_cam_goal = {
		"azim": deg_to_rad(p["azim"]), "elev": deg_to_rad(p["elev"]), "fov": p["fov"], "dist": p["dist"] * k,
		"target": Vector3(tgt.x * k + v["x"], tgt.y - (1.0 - k) * 0.35, tgt.z),
	}
	if frozen:
		_cam = _cam_goal.duplicate()


func _went_custom() -> void:
	if frozen:
		resume()
	preset = "custom"
	_sync_hud()


func _visible(stall: Dictionary) -> bool:
	return view == "both" or view == stall["key"]


func _light(key: String) -> Variant:
	var pair: Array = LIGHTING[key]
	if pair[0] is float:
		return lerpf(pair[0], pair[1], midnight)
	return (pair[0] as Vector3).lerp(pair[1], midnight)


# ---------------------------------------------------------------- frame

func _render_frame() -> void:
	var flick := 1.0 + 0.05 * sin(t * 7.3) + 0.03 * sin(t * 13.1 + 1.0)
	_update_camera()
	_mats.broadcast("midnight_blend", midnight)
	_mats.broadcast("anim_time", t)
	var tofu: Dictionary = _stalls[0]
	var theatre: Dictionary = _stalls[1]
	var show_tofu := _visible(tofu)
	var show_theatre := _visible(theatre)

	# stall geometry: visibility, tier roofs, stock, lantern upgrades + sway
	for stall in _stalls:
		var root: Node3D = stall["root"]
		root.visible = _visible(stall)
		var roofs: Array = stall["roofs"]
		(roofs[0] as Node3D).visible = tier >= 2
		(roofs[1] as Node3D).visible = tier >= 3
		var lantern_nodes: Array = stall["lanterns"]
		for i in 2:
			var lantern: Node3D = lantern_nodes[i]
			lantern.visible = i < lanterns
			var sway := 0.035 * sin(t * 1.3 + i * 1.9 + float(stall["x"]))
			lantern.basis = Basis(Vector3.BACK, sway) * Basis(Vector3.RIGHT, 0.5 * sway)
	for node: Node3D in tofu["stock_full"]:
		node.visible = stock == "full"
	for node: Node3D in tofu["stock_half"]:
		node.visible = stock == "half"

	var lantern_lights := _push_lights(flick, show_tofu, show_theatre)

	# stall glow, pips, puppet screen
	var tofu_mat: ShaderMaterial = tofu["material"]
	tofu_mat.set_shader_parameter("glow", Vector3(levels["tofu_interior"], levels["tofu_hot"], 1.0))
	tofu_mat.set_shader_parameter("pip_lit", float(levels["tofu_pips"]))
	var theatre_mat: ShaderMaterial = theatre["material"]
	theatre_mat.set_shader_parameter("glow", Vector3(levels["screen"], 0.0, 1.0))
	theatre_mat.set_shader_parameter("pip_lit", float(levels["theatre_pips"]))
	_mats.screen.set_shader_parameter("glow", levels["screen"])
	_mats.screen.set_shader_parameter("show", levels["show"])

	# spirits (each lit by its stall's main light)
	var spirit_visible: Array[bool] = [show_tofu, show_theatre and levels["guest"] > 0.5]
	var spirit_glow: Array[Vector3] = [_light("tofu_glow"), _light("screen_glow")]
	var active: Array = []
	for i in 2:
		var spirit: LookdevSpirit = _spirits[i]
		spirit.node.visible = spirit_visible[i]
		if spirit_visible[i]:
			spirit.update(t, _stalls[i]["light_main"], spirit_glow[i], flick)
			active.append(spirit)
		else:
			active.append(null)

	# guest contact shadows: deck guest on the stalls, street guest on the cobbles
	var deck_shadow := Vector4(0.0, 0.0, 1.0, 0.0)
	var deck_y := -10.0
	var street_shadows: Array[Vector4] = [Vector4(0.0, 0.0, 1.0, 0.0), Vector4(0.0, 0.0, 1.0, 0.0)]
	for i in 2:
		if active[i] == null:
			continue
		var root: Vector3 = (active[i] as LookdevSpirit).root_world
		var stand: Vector3 = _spirit_cfg[i]["pos"]
		if stand.y < 0.05:
			street_shadows[i] = Vector4(root.x + 0.08, root.z + 0.08, 0.5, 0.42)
		elif deck_y < -5.0:
			deck_shadow = Vector4(root.x + 0.06, root.z + 0.06, 0.48, 0.4)
			deck_y = stand.y
	for stall in _stalls:
		var mat: ShaderMaterial = stall["material"]
		mat.set_shader_parameter("guest_shadow", deck_shadow)
		mat.set_shader_parameter("guest_shadow_y", deck_y)
	_push_street(flick, show_tofu, show_theatre, lantern_lights, street_shadows)

	# steam + sparkles
	var steam_anchors: Array[Vector3] = []
	for p in _steam_local:
		steam_anchors.append(p + Vector3(tofu["x"], 0.0, 0.0))
	_fx.update_steam(t, steam_anchors, levels["steam"], show_tofu)
	_fx.update_particles({
		"t": t, "midnight": midnight, "camera": _camera, "lanterns": lantern_lights,
		"tofu_shown": show_tofu, "tofu_x": tofu["x"], "tofu_hot": levels["tofu_hot"], "spirits": active,
	})


func _update_camera() -> void:
	var az: float = _cam["azim"]
	var el: float = _cam["elev"]
	var target: Vector3 = _cam["target"]
	var eye := target + Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * float(_cam["dist"])
	_camera.fov = _cam["fov"]
	_camera.near = 0.1
	_camera.far = 120.0
	_camera.look_at_from_position(eye, target, Vector3.UP)
	var size := get_viewport().get_visible_rect().size
	var horizon := clampf(0.5 + tan(el) / tan(deg_to_rad(_camera.fov) * 0.5) * 0.5, -0.5, 1.5)
	_sky_material.set_shader_parameter("anim_time", t)
	_sky_material.set_shader_parameter("midnight_blend", midnight)
	_sky_material.set_shader_parameter("horizon", horizon)
	_sky_material.set_shader_parameter("azim", az)
	_sky_material.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	var basis := _camera.global_transform.basis
	_sky_material.set_shader_parameter("cam_right", basis.x)
	_sky_material.set_shader_parameter("cam_up", basis.y)
	_sky_material.set_shader_parameter("cam_fwd", -basis.z)
	_sky_material.set_shader_parameter("tan_half_fov", tan(deg_to_rad(_camera.fov) * 0.5))


## Fills the 8-slot stall light rig; returns the lit lanterns as [world pos, Color] pairs.
func _push_lights(flick: float, show_tofu: bool, show_theatre: bool) -> Array:
	var k: float = _light("stall_light")
	var pos := PackedVector4Array()
	var cols := PackedVector3Array()
	pos.resize(LIGHT_SLOTS)
	cols.resize(LIGHT_SLOTS)
	pos.fill(Vector4(0.0, -50.0, 0.0, 1.0))
	cols.fill(Vector3.ZERO)
	var tofu: Dictionary = _stalls[0]
	var theatre: Dictionary = _stalls[1]
	if show_tofu:
		_set_light(pos, cols, 0, tofu["light_main"], 3.5, _light("tofu_glow") * (1.05 * levels["tofu_interior"] * k))
		_set_light(pos, cols, 1, tofu["light_aux"], 2.0, _light("tofu_hot") * (0.9 * levels["tofu_hot"] * k * flick))
	if show_theatre:
		_set_light(pos, cols, 2, theatre["light_main"], 3.6, _light("screen_glow") * (levels["screen"] * k))
		_set_light(pos, cols, 3, theatre["light_aux"], 2.4,
				_light("theatre_accent") * (0.55 * (0.5 + 0.5 * levels["screen"]) * k))
	var lit: Array = []
	var slot := 4
	for stall in _stalls:
		if not _visible(stall):
			continue
		var hooks: Array = stall["hooks"]
		for i in lanterns:
			var p: Vector3 = (stall["root"] as Node3D).position + (hooks[i] as Node3D).position + LANTERN_DROP
			var c: Vector3 = _light("lantern_fresh") if i == 0 else _light("lantern_exotic")
			_set_light(pos, cols, slot, p, 1.6, c * (0.7 * k * flick))
			slot += 1
			lit.append([p, Color(c.x, c.y, c.z)])
	for stall in _stalls:
		var mat: ShaderMaterial = stall["material"]
		mat.set_shader_parameter("lights", pos)
		mat.set_shader_parameter("light_cols", cols)
	return lit


func _set_light(pos: PackedVector4Array, cols: PackedVector3Array, slot: int, p: Vector3, range_val: float,
		c: Vector3) -> void:
	pos[slot] = Vector4(p.x, p.y, p.z, range_val)
	cols[slot] = c


func _push_street(flick: float, show_tofu: bool, show_theatre: bool, lantern_lights: Array,
		shadows: Array[Vector4]) -> void:
	var pool_k: float = _light("pool_k")
	var mat := _mats.plinth
	var lant := PackedVector4Array()
	var lant_col := PackedVector3Array()
	lant.resize(4)
	lant_col.resize(4)
	lant.fill(Vector4(0.0, 0.0, 1.0, 0.0))
	lant_col.fill(Vector3.ZERO)
	for i in mini(lantern_lights.size(), 4):
		var p: Vector3 = lantern_lights[i][0]
		var c: Color = lantern_lights[i][1]
		lant[i] = Vector4(p.x, p.z + 0.15, 0.85, 0.42 * pool_k * flick)
		lant_col[i] = Vector3(c.r, c.g, c.b)
	mat.set_shader_parameter("lant", lant)
	mat.set_shader_parameter("lant_col", lant_col)
	mat.set_shader_parameter("pool_col0", _light("tofu_glow"))
	mat.set_shader_parameter("pool_edge1", _light("theatre_accent"))
	mat.set_shader_parameter("pool_k", Vector2(
			0.62 * (0.3 + 0.7 * levels["tofu_interior"]) * pool_k * flick if show_tofu else 0.0,
			0.6 * (0.3 + 0.7 * levels["screen"]) * pool_k if show_theatre else 0.0))
	mat.set_shader_parameter("shadow0", shadows[0])
	mat.set_shader_parameter("shadow1", shadows[1])
	mat.set_shader_parameter("rect_on", Vector2(1.0 if show_tofu else 0.0, 1.0 if show_theatre else 0.0))


# ---------------------------------------------------------------- HUD

func _sync_hud() -> void:
	if _hud == null or not _hud.is_node_ready():
		return
	_hud.sync({"view": view, "tier": tier, "state": stock, "lanterns": lanterns, "camera": preset, "lighting": lighting})


func _on_option_selected(group: String, value: String) -> void:
	match group:
		"view": set_view(value)
		"tier": set_tier(value.to_int())
		"state": set_state(value)
		"lanterns": set_lanterns(value.to_int())
		"camera": set_camera(value)
		"lighting": set_lighting(value)


func _on_key(code: Key) -> void:
	match code:
		KEY_1, KEY_2, KEY_3: set_tier(code - KEY_0)
		KEY_F: set_state("full")
		KEY_H: set_state("half")
		KEY_E: set_state("empty")
		KEY_C: set_camera("front")
		KEY_G: set_camera("game")
		KEY_S: set_camera("side")
		KEY_M: set_lighting("dusk" if lighting == "midnight" else "midnight")
		KEY_V: set_view({"both": "tofu", "tofu": "theatre", "theatre": "both"}[view])
		KEY_U: set_lanterns((lanterns + 1) % 3)

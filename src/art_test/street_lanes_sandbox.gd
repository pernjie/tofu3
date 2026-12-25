extends Node3D
## 3-lane terraced street look-dev (standalone; not part of the game flow).
##
## Checks the agreed-but-unlocked street rules of docs/art-direction.md in Godot: terraced
## Lanes 1-3 built from the modular street kit (two-zone terraces with a front cobble
## walkway, the bottom-up snake route: river-dock entry archway, switchback stairs, moon-gate
## exit), the locked stalls / lanterns / v3 spirits in a lively mixed market, the four
## foreground / background separation rules (outlines only on gameplay, cool muted backdrop,
## calm river below Lane 1, haze behind Lane 3) and the "Fit Safe Board" camera that
## reframes on lane unlock and on any screen aspect.
##
## Public API (also used by tools/art_test/capture_street.gd):
##   set_lanes(1..3), set_tier_stress("mixed"|"all_t3"), set_river(bool), set_hud_safe(bool),
##   set_aspect("16:9"|"16:10"|"21:9"), set_lighting("dusk"|"midnight"), reset_camera(),
##   set_hover(lane, slot), render_at(t) (freezes the clock and snaps every eased value),
##   occlusion_report() (screen-space stall-top clearance under the lane above),
##   stall_px_report() (projected stall heights, for before / after framing comparisons).
##
## CLI (after --): --slots= --lanes= --tier= --river= --hud= --aspect= --lighting= --hover=L,S --time=

const LookdevMaterials = preload("res://src/street3d/edo_materials.gd")
const LookdevFX = preload("res://src/street3d/street_fx.gd")
const LookdevUI = preload("res://src/art_test/lookdev_ui.gd")
const StreetLayout = preload("res://src/street3d/street_layout.gd")
const StreetMarket = preload("res://src/art_test/street_market.gd")
const StreetKit = preload("res://src/street3d/street_kit.gd")
const StreetStall = preload("res://src/street3d/street_stall.gd")
const StreetGuests = preload("res://src/art_test/street_guests.gd")
const StreetCamera = preload("res://src/street3d/street_camera.gd")
const StreetOverlay = preload("res://src/art_test/street_overlay.gd")
const STALL_SCENES: Dictionary = {
	"tofu": preload("res://assets/models/stall_tofu.glb"),
	"theatre": preload("res://assets/models/stall_theatre.glb"),
}
const UI_GROUPS: Array[Dictionary] = [
	{"id": "lanes", "label": "Lanes", "items": [["1", "1 Lane"], ["2", "2 Lanes"], ["3", "3 Lanes"]]},
	{"id": "tier", "label": "Tier Stress", "items": [["mixed", "Mixed"], ["all_t3", "All T3"]]},
	{"id": "river", "label": "River", "items": [["on", "On"], ["off", "Off"]]},
	{"id": "hud", "label": "HUD Safe Zone", "items": [["off", "Off"], ["on", "On"]]},
	{"id": "aspect", "label": "Aspect", "items": [["16:9", "16:9"], ["16:10", "16:10"], ["21:9", "21:9"]]},
	{"id": "lighting", "label": "Lighting", "items": [["dusk", "Dusk Lantern"], ["midnight", "Midnight"]]},
]
## Locked lanes stay visible but recede into the violet mist.
const LOCKED_MIST: float = 0.8
const HOVER_EASE: float = 9.0

@export_range(1, 12) var slots_per_lane: int = 6

var lanes: int = 3
var tier_stress: String = "mixed"
var river_on: bool = true
var hud_safe: bool = false
var aspect: String = "16:9"
var lighting: String = "dusk"
var frozen: bool = false
var t: float = 0.0
var midnight: float = 0.0
var hover_slot: Vector2i = Vector2i(-1, -1)
var hover_amount: float = 0.0

var _layout: StreetLayout
var _kit: StreetKit
var _mats: LookdevMaterials
var _rig: StreetCamera
var _guests: StreetGuests
var _stalls: Array = []
var _steam_fx: Array = []
var _hover_shown: Vector2i = Vector2i(-1, -1)
var _dragging: bool = false
var _overlay: StreetOverlay
var _hud: LookdevUI
var _vertex_cache: Dictionary = {}

@onready var _camera: Camera3D = $Camera3D
@onready var _sky_material: ShaderMaterial = ($WorldEnvironment as WorldEnvironment).environment.sky.sky_material
@onready var _fx: Node3D = $FX


func _ready() -> void:
	# Agreed screen-size target (docs/art-direction.md): 3D at native resolution, UI scaled
	# from the 1280x720 base, wider screens reveal more street instead of black bars.
	var window := get_tree().root
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_sky_material.set_shader_parameter("output_srgb",
			RenderingServer.get_current_rendering_method() == "gl_compatibility")
	_sky_material.set_shader_parameter("roofline_strength", 0.0)
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--slots="):
			slots_per_lane = clampi(arg.trim_prefix("--slots=").to_int(), 1, 12)
	_mats = LookdevMaterials.new()
	_layout = StreetLayout.new(slots_per_lane, StreetKit.read_metrics())
	_kit = StreetKit.new()
	_kit.build($Street, _layout)
	_build_market()
	_guests = StreetGuests.new($Spirits, _mats, _layout, _stalls)
	_rig = StreetCamera.new()
	_build_ui()
	get_viewport().size_changed.connect(_refit)
	_apply_cli(args)
	_refit()
	_rig.snap()
	_sync_hud()
	_render_frame()


func _process(delta: float) -> void:
	if frozen:
		return
	var dt := minf(delta, 0.1)
	t += dt
	midnight = lerpf(midnight, 1.0 if lighting == "midnight" else 0.0, 1.0 - exp(-dt * 2.5))
	var target := 1.0 if hover_slot.x >= 0 else 0.0
	if hover_slot != _hover_shown and hover_slot.x >= 0:
		_hover_shown = hover_slot
		hover_amount = 0.0
	hover_amount = lerpf(hover_amount, target, 1.0 - exp(-dt * HOVER_EASE))
	_rig.advance(dt)
	_render_frame()


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb:
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_unfreeze()
			_rig.zoom_by((-1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0) * maxf(mb.factor, 1.0))
		return
	var mm := event as InputEventMouseMotion
	if mm:
		if _dragging:
			_unfreeze()
			_rig.orbit(mm.relative.x, mm.relative.y)
		else:
			_update_hover(mm.position)
		return
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		match key.keycode:
			KEY_1, KEY_2, KEY_3: set_lanes(key.keycode - KEY_0)
			KEY_T: set_tier_stress("mixed" if tier_stress == "all_t3" else "all_t3")
			KEY_R: set_river(not river_on)
			KEY_H: set_hud_safe(not hud_safe)
			KEY_M: set_lighting("dusk" if lighting == "midnight" else "midnight")
			KEY_C: reset_camera()


# ---------------------------------------------------------------- public controls

func set_lanes(value: int) -> bool:
	if value < 1 or value > StreetLayout.LANE_COUNT:
		return false
	lanes = value
	if _kit:
		_kit.set_active_lanes(lanes)
	_refit()
	_sync_hud()
	return true


func set_tier_stress(value: String) -> bool:
	if value not in ["mixed", "all_t3"]:
		return false
	tier_stress = value
	for stall: StreetStall in _stalls:
		stall.set_tier(3 if value == "all_t3" else int(stall.spec.get("tier", 1)))
	_sync_hud()
	return true


func set_river(value: bool) -> void:
	river_on = value
	_sync_hud()


func set_hud_safe(value: bool) -> void:
	hud_safe = value
	_overlay.configure(aspect, hud_safe)
	_sync_hud()


func set_aspect(value: String) -> bool:
	if not StreetOverlay.ASPECTS.has(value):
		return false
	aspect = value
	_overlay.configure(aspect, hud_safe)
	_refit()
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


func reset_camera() -> void:
	_rig.reset_view()
	_refit()


## Highlights an empty pad as if hovered (captures / tests); (-1, -1) clears it.
func set_hover(lane: int, slot: int) -> void:
	var key := Vector2i(lane, slot)
	hover_slot = key if _is_empty_slot(key) else Vector2i(-1, -1)
	_hover_shown = hover_slot


## Freeze the clock at `time`, snap lighting / hover / camera to their targets and redraw.
func render_at(time: float) -> void:
	frozen = true
	t = time
	midnight = 1.0 if lighting == "midnight" else 0.0
	hover_amount = 1.0 if hover_slot.x >= 0 else 0.0
	_refit()
	_rig.snap()
	_render_frame()


func resume() -> void:
	frozen = false


## Screen-space clearance (px, + = clear) between every stall's projected top on lane L
## (its real silhouette: the tallest finial / ridge vertex) and the lane above: its front curb
## (the lowest point of that walkway on screen), the spirits' glide line and every counter /
## threshold pip.
func occlusion_report() -> Dictionary:
	var out := {}
	for lane in lanes - 1:
		var upper := _layout.lane_origin(lane + 1)
		var curb := INF
		var glide := INF
		var pips := INF
		for stall: StreetStall in _stalls:
			if stall.lane != lane:
				continue
			var box := _screen_box(stall.root)
			for i in 41:
				var x := lerpf(-_layout.board_half_w(), _layout.board_half_w(), i / 40.0)
				curb = minf(curb, _clearance(box, upper + Vector3(x, 0.0, _layout.front - 0.02)))
				glide = minf(glide, _clearance(box, upper + Vector3(x, _layout.walk_y + 0.2, _layout.walk_z)))
			for other: StreetStall in _stalls:
				if other.lane == lane + 1:
					var py := 0.53 if other.kind == "tofu" else 0.27
					for dx in [-0.47, 0.0, 0.47]:
						pips = minf(pips, _clearance(box, other.root.position + Vector3(dx, py, 1.08)))
		out["lane%d_over_lane%d" % [lane + 1, lane + 2]] = {"curb_px": curb, "glide_px": glide, "pips_px": pips}
	return out


## Projected on-screen height (px) of every shown stall, keyed "L<lane>S<slot> <kind> T<tier>",
## plus the camera distance under "cam_dist".
func stall_px_report() -> Dictionary:
	var out := {"cam_dist": _rig.dist}
	for stall: StreetStall in _stalls:
		if stall.lane >= lanes:
			continue
		var box := _screen_box(stall.root)
		out["L%dS%d %s T%d" % [stall.lane + 1, stall.slot + 1, stall.kind, stall.tier]] = box.size.y
	return out


# ---------------------------------------------------------------- setup

func _build_market() -> void:
	for lane in StreetLayout.LANE_COUNT:
		for slot in _layout.slots_per_lane:
			var spec: Dictionary = StreetMarket.cell(lane, slot)
			if spec["kind"] == "empty":
				continue
			var stall := StreetStall.new(STALL_SCENES[spec["kind"]], $Stalls, _mats, spec, lane, slot,
					_layout.slot_origin(lane, slot))
			_stalls.append(stall)
			_kit.set_slot_occupied(Vector2i(lane, slot), true)
			if stall.kind == "tofu":
				var fx := LookdevFX.new()
				fx.name = "Steam_L%d_S%d" % [lane + 1, slot + 1]
				$Stalls.add_child(fx)
				_steam_fx.append([fx, stall])


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Guides"
	layer.layer = 5
	add_child(layer)
	_overlay = StreetOverlay.new()
	_overlay.name = "SafeZones"
	layer.add_child(_overlay)
	_overlay.configure(aspect, hud_safe)
	_hud = LookdevUI.new()
	_hud.name = "HUD"
	_hud.groups = UI_GROUPS
	_hud.title_text = "Terraced Street Study"
	_hud.subtitle_text = "Lanes 1-3 · Fit Safe Board · Godot Look-dev"
	_hud.actions = [["reset", "Reset Camera"]]
	add_child(_hud)
	_hud.option_selected.connect(_on_option_selected)
	_hud.action_pressed.connect(func(_id: String) -> void: reset_camera())


func _apply_cli(args: PackedStringArray) -> void:
	var time := -1.0
	for arg in args:
		var parts := arg.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2:
			continue
		var value: String = parts[1]
		match parts[0]:
			"lanes": set_lanes(value.to_int())
			"tier": set_tier_stress(value)
			"river": set_river(value in ["on", "true", "1"])
			"hud": set_hud_safe(value in ["on", "true", "1"])
			"aspect": set_aspect(value)
			"lighting": set_lighting(value)
			"hover":
				var ls := value.split(",")
				if ls.size() == 2:
					set_hover(ls[0].to_int() - 1, ls[1].to_int() - 1)
			"time": time = value.to_float()
	if time >= 0.0:
		render_at(time)


# ---------------------------------------------------------------- framing

func _refit() -> void:
	if _rig == null:
		return
	var size := get_viewport().get_visible_rect().size
	var safe := StreetOverlay.safe_ndc(size, aspect)
	_rig.set_goal(StreetCamera.fit(_layout.fit_points(lanes), safe, size.x / maxf(size.y, 1.0)))
	if frozen:
		_rig.snap()


func _unfreeze() -> void:
	if frozen:
		resume()


func _is_empty_slot(key: Vector2i) -> bool:
	if key.x < 0 or key.x >= lanes or key.y < 0 or key.y >= _layout.slots_per_lane:
		return false
	return StreetMarket.cell(key.x, key.y)["kind"] == "empty"


func _update_hover(mouse: Vector2) -> void:
	var origin := _camera.project_ray_origin(mouse)
	var dir := _camera.project_ray_normal(mouse)
	var key := _layout.pick_slot(origin, dir, lanes)
	hover_slot = key if _is_empty_slot(key) else Vector2i(-1, -1)


# ---------------------------------------------------------------- frame

func _render_frame() -> void:
	var flick := 1.0 + 0.05 * sin(t * 7.3) + 0.03 * sin(t * 13.1 + 1.0)
	_rig.apply(_camera)
	_update_sky()
	_mats.broadcast("midnight_blend", midnight)
	_mats.broadcast("anim_time", t)
	_kit.broadcast("midnight_blend", midnight)
	_kit.broadcast("anim_time", t)

	var pools := PackedVector4Array()
	var pool_cols := PackedVector3Array()
	pools.resize(24)
	pool_cols.resize(24)
	pools.fill(Vector4(0.0, -1000.0, 0.0, 0.0))
	pool_cols.fill(Vector3.ZERO)
	var refl := PackedVector4Array()
	var refl_cols := PackedVector3Array()
	refl.resize(12)
	refl_cols.resize(12)
	refl.fill(Vector4.ZERO)
	refl_cols.fill(Vector3.ZERO)
	var lit_lanterns: Array = []
	var n_pool := 0
	var n_refl := 0
	for stall: StreetStall in _stalls:
		var shown := stall.lane < lanes
		stall.root.visible = shown
		if not shown:
			continue
		lit_lanterns.append_array(stall.update(t, midnight, flick))
		var spill: Array = stall.spill(midnight, flick)
		if n_pool < 24:
			var o := stall.root.position
			pools[n_pool] = Vector4(o.x, o.y, o.z, spill[1])
			pool_cols[n_pool] = spill[0]
			n_pool += 1
		if stall.lane == 0 and n_refl < 8:
			refl[n_refl] = Vector4(stall.root.position.x, spill[1] * 1.1, 0.75, 3.4)
			refl_cols[n_refl] = spill[0]
			n_refl += 1

	# route lights (entry chochin, stair toro, moon-gate glow, brazier) warm the street; the
	# entry lanterns (and a Lane 1 moon gate / stair toro) also reflect in the river
	var gate_lights := PackedVector4Array()
	var gate_cols := PackedVector3Array()
	gate_lights.resize(6)
	gate_cols.resize(6)
	var route: Array = _kit.route_lights(flick)
	for i in mini(route.size(), 6):
		var r: Array = route[i]
		var p: Vector3 = r[0]
		gate_lights[i] = Vector4(p.x, p.y, p.z, r[2])
		gate_cols[i] = r[1]
	for i in 2:
		refl[8 + i] = Vector4(_kit.entry_lights[i].x, 0.3 * flick, 0.35, 2.6)
		refl_cols[8 + i] = StreetKit.ENTRY_LIGHT
	if lanes == 1:
		refl[10] = Vector4(_kit.exit_lights[0][0].x, 0.3, 0.6, 2.6)
		refl_cols[10] = StreetKit.GLOW_LIGHT
	else:
		refl[11] = Vector4(_kit.stair_lights[0].x, 0.22 * flick, 0.35, 2.2)
		refl_cols[11] = StreetKit.TORO_LIGHT

	for key: Vector2i in _kit.pads:
		(_kit.pads[key] as Node3D).visible = key.x < lanes and StreetMarket.cell(key.x, key.y)["kind"] == "empty"

	var shadow_list := _guests.update(t, lanes, midnight, flick)
	var shadows := PackedVector4Array()
	shadows.resize(16)
	shadows.fill(Vector4.ZERO)
	for i in mini(shadow_list.size(), 16):
		shadows[i] = shadow_list[i]

	var terrain := _kit.terrain
	terrain.set_shader_parameter("pools", pools)
	terrain.set_shader_parameter("pool_cols", pool_cols)
	terrain.set_shader_parameter("gate_lights", gate_lights)
	terrain.set_shader_parameter("gate_cols", gate_cols)
	terrain.set_shader_parameter("shadows", shadows)
	var hover_pos := Vector4(0.0, -1000.0, 0.0, 0.0)
	if hover_slot.x >= 0:
		var o := _layout.slot_origin(hover_slot.x, hover_slot.y)
		hover_pos = Vector4(o.x, o.y, o.z + _layout.pad_cz, hover_amount)
	terrain.set_shader_parameter("hover_pad", hover_pos)
	var locked := lanes < StreetLayout.LANE_COUNT
	terrain.set_shader_parameter("mist_z", _layout.wall_z(lanes - 1) - 0.02 if locked else -1000.0)
	# the locked lane's walkway lip overhangs the wall: mist it from just under the lip up
	var lip_z := _layout.lane_origin(lanes - 1).z + _layout.back + _layout.overhang + 0.06
	terrain.set_shader_parameter("mist_lip_z", lip_z if locked else -1000.0)
	terrain.set_shader_parameter("mist_y", _layout.lane_origin(lanes).y - 0.36 if locked else 1000.0)
	terrain.set_shader_parameter("mist_amount", LOCKED_MIST if locked else 0.0)
	_kit.river_node.visible = river_on
	_kit.river.set_shader_parameter("refl", refl)
	_kit.river.set_shader_parameter("refl_cols", refl_cols)

	for entry in _steam_fx:
		var stall: StreetStall = entry[1]
		(entry[0] as Node3D).call("update_steam", t, stall.steam_anchors, stall.levels["steam"],
				stall.root.visible)
	# the shared FX node only draws sparkles / motes; steam is per tofu stall (_steam_fx)
	_fx.update_steam(t, [] as Array[Vector3], 0.0, false)
	_fx.update_particles({
		"t": t, "midnight": midnight, "camera": _camera, "lanterns": lit_lanterns,
		"tofu_shown": false, "tofu_x": 0.0, "tofu_hot": 0.0, "spirits": _guests.active,
	})


func _update_sky() -> void:
	var size := get_viewport().get_visible_rect().size
	var basis := _camera.global_transform.basis
	var el := asin(clampf(basis.z.y, -1.0, 1.0))
	var tan_half := tan(deg_to_rad(_camera.fov) * 0.5)
	_sky_material.set_shader_parameter("anim_time", t)
	_sky_material.set_shader_parameter("midnight_blend", midnight)
	_sky_material.set_shader_parameter("horizon", clampf(0.5 + tan(el) / tan_half * 0.5, -0.5, 1.5))
	_sky_material.set_shader_parameter("azim", 0.0)
	_sky_material.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	_sky_material.set_shader_parameter("cam_right", basis.x)
	_sky_material.set_shader_parameter("cam_up", basis.y)
	_sky_material.set_shader_parameter("cam_fwd", -basis.z)
	_sky_material.set_shader_parameter("tan_half_fov", tan_half)


## Vertex-precise screen rect of a stall's shown meshes (enhancement lanterns excluded: they
## hang under the eave). Vertices are cached per mesh, so repeated reports stay cheap.
func _screen_box(root: Node3D) -> Rect2:
	var box := Rect2()
	var first := true
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		if not mi.is_visible_in_tree() or String(mi.get_parent().name).begins_with("Lantern"):
			continue
		var xf := mi.global_transform
		for v: Vector3 in _mesh_vertices(mi.mesh):
			var p := _camera.unproject_position(xf * v)
			if first:
				box = Rect2(p, Vector2.ZERO)
				first = false
			else:
				box = box.expand(p)
	return box


func _mesh_vertices(mesh: Mesh) -> PackedVector3Array:
	if not _vertex_cache.has(mesh):
		var verts := PackedVector3Array()
		for s in mesh.get_surface_count():
			verts.append_array(mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
		_vertex_cache[mesh] = verts
	return _vertex_cache[mesh]


## + = the point is drawn above the stall's projected top (unobstructed), in pixels.
func _clearance(box: Rect2, world: Vector3) -> float:
	var p := _camera.unproject_position(world)
	if p.x < box.position.x or p.x > box.end.x:
		return INF
	return box.position.y - p.y


# ---------------------------------------------------------------- HUD

func _sync_hud() -> void:
	if _hud == null or not _hud.is_node_ready():
		return
	_hud.sync({
		"lanes": lanes, "tier": tier_stress, "river": "on" if river_on else "off", "hud": "on" if hud_safe else "off",
		"aspect": aspect, "lighting": lighting,
	})


func _on_option_selected(group: String, value: String) -> void:
	match group:
		"lanes": set_lanes(value.to_int())
		"tier": set_tier_stress(value)
		"river": set_river(value == "on")
		"hud": set_hud_safe(value == "on")
		"aspect": set_aspect(value)
		"lighting": set_lighting(value)

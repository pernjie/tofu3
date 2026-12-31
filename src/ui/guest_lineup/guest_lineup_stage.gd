class_name GuestLineupStage
extends Control

## The lineup's 3D stage: every guest of a lineup as its real street spirit (StreetGuest, the
## same rig, props, toon finish and idle bob as on the street; src/street3d/ is used read-only)
## standing along a misty river dock (GuestLineupDock), in ONE SubViewport with ONE camera.
##
## The SubViewport renders at the window's native resolution (the stage size times the canvas
## stretch scale) and is drawn by a TextureRect, so the sumi outlines stay crisp under the
## project's canvas_items stretch. Pure view: GuestLineupView owns input and selection and calls
##   set_entries()   rebuilds the row (bosses stand last, larger, with a crimson halo light)
##   set_hovered()   lifts a guest a little
##   focus() / unfocus()
##                   tweens the camera in on one guest (left of centre, room for the info panel
##                   on the right) or back out to the whole row; the inspected guest floats
##                   forward, turns to the camera and does its happy hop, the others make room
##                   and blur (depth of field on Forward+ / Mobile) or sink into a mist veil
##                   (the Compatibility fallback, also a light touch under the blur)
## and reads screen positions back (get_actor_screen_rect, get_actor_foot, get_actor_head) for
## its 2D overlay and picking. Projections are in this Control's local coordinates.
##
## Building and first-show cost: set_entries() on a hidden stage only records the row; it is
## built when the stage is shown, or ahead of that by prewarm(). Most of a first show's wait is
## not the build but the first render (shader compiles and other first-use costs, see
## ShaderWarmup), so prewarm() builds the row and then renders it offscreen over the next frames,
## a few new materials per frame, while the stage stays hidden. Showing the stage at any point
## ends the warm-up (whatever is not warm yet is simply drawn then). set_entries() with the row
## already on stage keeps it as built.

const StreetGuest = preload("res://src/street3d/street_guest.gd")
const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const StreetLights = preload("res://src/street3d/street_lights.gd")

## Camera moves: zoom in / out and sliding along the row (cubic ease-out).
const ZOOM_TIME: float = 0.36
const SLIDE_TIME: float = 0.38
## Easing rates (1/s) of the hover lift, the step forward / back and the turn to the camera.
const EASE_RATE: float = 10.0
const YAW_RATE: float = 6.0
## Render scale cap (native-resolution SubViewport, bounded for 4K).
const MAX_RENDER_SCALE: float = 2.0
## A soft warm-neutral portrait light in front of each guest ([range, attenuation, shadow]).
const PORTRAIT_LIGHT: Array = [4.4, 1.15, false]
const PORTRAIT_RGB: Vector3 = Vector3(1.0, 0.9, 0.8)
const PORTRAIT_ENERGY: float = 0.55
## The boss's crimson glow: a light behind it and a soft additive halo.
const BOSS_GLOW_LIGHT: Array = [3.4, 1.2, false]
const BOSS_GLOW_RGB: Vector3 = Vector3(1.0, 0.26, 0.2)
const BOSS_HALO: Color = Color(0.95, 0.22, 0.18, 0.7)
## The crimson pool of light the boss stands in, on the planks.
const BOSS_POOL: Color = Color(1.0, 0.2, 0.16, 0.5)
## The mist veil between the inspected guest (stepped forward) and the rest (stepped back).
const VEIL_Z: float = 0.6
const VEIL_COLOR: Color = Color(0.07, 0.06, 0.16)
const VEIL_ALPHA_DOF: float = 0.24
const VEIL_ALPHA_FALLBACK: float = 0.62
const DOF_AMOUNT: float = 0.14
const DOF_TRANSITION: float = 0.9
## World room for the float gap, bob and happy hop above a spirit's rest bounds.
const FLOAT_ROOM: float = 0.32
## The offscreen render size while warming up (big enough for every glow level to run).
const WARM_SIZE: Vector2i = Vector2i(320, 180)
const BACKGROUND: Color = Color("2a2450")

## Animate the clock (off: frozen for deterministic captures, see set_clock()).
var animate: bool = true
var clock: float = 0.0
## Tweened camera state: look target, distance, and how far into a focus we are (0..1).
var cam_target: Vector3 = Vector3(0.0, 0.8, 0.0)
var cam_dist: float = 15.0
var focus_blend: float = 0.0

var viewport: SubViewport
var camera: Camera3D
var _view_rect: TextureRect
var _world: Node3D
var _spirits: Node3D
var _lights: Node3D
var _dock: GuestLineupDock
var _veil: MeshInstance3D
var _veil_material: StandardMaterial3D
var _attributes: CameraAttributesPractical
var _mats: EdoMaterials
var _actors: Array[Actor] = []
var _entries: Array[GuestLineupEntry] = []
var _focused: int = -1
var _hovered: int = -1
var _tween: Tween
var _needs_build: bool = false
var _overview: Dictionary = {}
## prewarm() asked for, not done yet; the warm-up in progress (null when none).
var _warm_requested: bool = false
var _warmup: ShaderWarmup
var _warm: bool = false


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport = SubViewport.new()
	viewport.name = "Viewport"
	viewport.own_world_3d = true
	viewport.transparent_bg = false
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.size = Vector2i(2, 2)
	add_child(viewport)
	_view_rect = TextureRect.new()
	_view_rect.name = "View"
	_view_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_view_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view_rect.texture = viewport.get_texture()
	add_child(_view_rect)
	_world = Node3D.new()
	_world.name = "World"
	viewport.add_child(_world)
	var env := WorldEnvironment.new()
	env.name = "WorldEnvironment"
	env.environment = _make_environment()
	_world.add_child(env)
	_attributes = CameraAttributesPractical.new()
	_attributes.dof_blur_far_enabled = false
	_attributes.dof_blur_near_enabled = false
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = GuestLineupLayout.FOV_DEG
	camera.near = 1.0
	camera.far = 260.0
	camera.attributes = _attributes
	camera.current = true
	_world.add_child(camera)
	_dock = GuestLineupDock.new()
	_dock.name = "Dock"
	_world.add_child(_dock)
	_spirits = Node3D.new()
	_spirits.name = "Spirits"
	_world.add_child(_spirits)
	_lights = Node3D.new()
	_lights.name = "Lights"
	_world.add_child(_lights)
	_veil = _make_veil()
	_world.add_child(_veil)
	_mats = EdoMaterials.new()
	resized.connect(_on_resized)
	visibility_changed.connect(_on_visibility_changed)


func _ready() -> void:
	_on_visibility_changed()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_clear_actors()


# =============================================================================
# API
# =============================================================================

## Shows these entries (in order; GuestLineupData puts bosses last): rebuilds the row, now when
## the stage is on screen, else when it is shown or prewarmed. The same entries as the row on
## stage only reset the view (no rebuild).
func set_entries(entries: Array[GuestLineupEntry]) -> void:
	if GuestLineupData.same_entries(entries, _entries) and (_needs_build or not _actors.is_empty()):
		if _focused >= 0:
			unfocus(false)
		_hovered = -1
		settle()
		return
	_entries = entries.duplicate()
	_focused = -1
	_hovered = -1
	focus_blend = 0.0
	_warm = is_visible_in_tree()
	if is_visible_in_tree():
		_build()
	else:
		_needs_build = true


## Builds the row (if not built yet) and warms it up offscreen over the next frames while the
## stage is hidden, so its first show doesn't wait on shader compiles. No-op once warm or shown.
func prewarm() -> void:
	if not _warm and not is_visible_in_tree():
		_warm_requested = true


## True once the row on stage has been rendered offscreen in full (or shown).
func is_warm() -> bool:
	return _warm


func is_warming_up() -> bool:
	return _warm_requested


func get_warmup() -> ShaderWarmup:
	return _warmup


func get_entries() -> Array[GuestLineupEntry]:
	return _entries


func get_actor_count() -> int:
	return _actors.size()


## The StreetGuest standing for entry `index` (null out of range).
func get_actor_guest(index: int) -> StreetGuest:
	return _actors[index].guest if _valid(index) else null


func set_hovered(index: int) -> void:
	_hovered = index if _valid(index) else -1


func get_hovered() -> int:
	return _hovered


## Zooms the camera in on guest `index`: it floats forward, turns to the camera and hops happily.
func focus(index: int, animate_camera: bool = true) -> void:
	if not _valid(index):
		return
	var sliding := _focused >= 0
	_focused = index
	var actor := _actors[index]
	actor.guest.set_happy(clock)
	_move_camera(_focus_frame(index), 1.0, SLIDE_TIME if sliding else ZOOM_TIME, animate_camera)


## Back out to the whole row.
func unfocus(animate_camera: bool = true) -> void:
	_focused = -1
	_move_camera(_overview, 0.0, ZOOM_TIME, animate_camera)


func get_focused() -> int:
	return _focused


func is_focused() -> bool:
	return _focused >= 0


## True where the renderer blurs with depth of field (Forward+ / Mobile); Compatibility falls
## back to the mist veil alone.
static func supports_depth_of_field() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"


func is_depth_of_field_active() -> bool:
	return _attributes.dof_blur_far_enabled


func get_veil_alpha() -> float:
	return _veil_material.albedo_color.a if _veil.visible else 0.0


func get_camera() -> Camera3D:
	return camera


## Screen rect (local) covering guest `index`'s current bounds; empty out of range.
func get_actor_screen_rect(index: int) -> Rect2:
	if not _valid(index):
		return Rect2()
	var box := _actors[index].current_bounds()
	var rect := Rect2(_project(box.get_endpoint(0)), Vector2.ZERO)
	for corner in range(1, 8):
		rect = rect.expand(_project(box.get_endpoint(corner)))
	return rect


## Screen point (local) on the deck just under guest `index` (its 2D strip hangs from here).
func get_actor_foot(index: int) -> Vector2:
	if not _valid(index):
		return Vector2.ZERO
	var actor := _actors[index]
	return _project(actor.position() + Vector3(0.0, 0.0, actor.front_z))


## Screen point (local) just above guest `index`'s head (its name tag sits on it).
func get_actor_head(index: int) -> Vector2:
	if not _valid(index):
		return Vector2.ZERO
	var actor := _actors[index]
	return _project(actor.position() + Vector3(0.0, actor.top, 0.0))


## The guest under a local point (the nearest centre wins where rects overlap); -1 for none.
func pick(local_pos: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in _actors.size():
		var rect := get_actor_screen_rect(i)
		if rect.has_point(local_pos):
			var d := local_pos.distance_squared_to(rect.get_center())
			if d < best_d:
				best_d = d
				best = i
	return best


## Freezes the clock at `time` and settles every eased value (camera, lifts, turns, blur).
func set_clock(time: float) -> void:
	clock = time
	settle()


## Finishes any camera move and snaps every guest to its goal pose.
func settle() -> void:
	if _tween and _tween.is_valid():
		_tween.custom_step(10.0)
		_tween.kill()
	for i in _actors.size():
		var actor := _actors[i]
		actor.lift = _lift_goal(i)
		actor.step = _step_goal(i)
		actor.guest.yaw = _yaw_goal(i)
	_render()


# =============================================================================
# Build
# =============================================================================

func _build() -> void:
	_needs_build = false
	_end_warmup()
	_clear_actors()
	# one material set per row, so a rebuilt row never keeps animating the last one's materials
	_mats = EdoMaterials.new()
	var widths := PackedFloat32Array()
	var gaps := PackedFloat32Array()
	for i in _entries.size():
		var actor := Actor.new(_entries[i], _spirits, _mats, float(i) * 0.93 + 0.4)
		_actors.append(actor)
		widths.append(actor.width)
		gaps.append(GuestLineupLayout.BOSS_GAP if actor.entry.is_boss and i > 0 else 0.0)
	var xs := GuestLineupLayout.row_positions(widths, gaps)
	for i in _actors.size():
		_actors[i].home = Vector3(xs[i], 0.0, 0.0)
	var half := 2.0
	var poles := PackedFloat32Array()
	if not _actors.is_empty():
		var first := _actors[0]
		var last := _actors[_actors.size() - 1]
		half = maxf(absf(first.home.x - first.width * 0.5), absf(last.home.x + last.width * 0.5)) + 2.0
		poles.append(first.home.x - first.width * 0.5 - 0.45)
		for i in range(1, _actors.size()):
			var a := _actors[i - 1]
			var b := _actors[i]
			poles.append(((a.home.x + a.width * 0.5) + (b.home.x - b.width * 0.5)) * 0.5)
		poles.append(last.home.x + last.width * 0.5 + 0.45)
	_dock.build(half, poles)
	_build_lights()
	(_veil.mesh as QuadMesh).size = Vector2(half * 2.0 + 120.0, 40.0)
	_sync_viewport_size()
	_overview = _overview_frame()
	for i in _actors.size():
		var actor := _actors[i]
		actor.rest_yaw = actor.guest.yaw if actor.is_beast() \
				else GuestLineupLayout.rest_yaw(actor.home.x, float(_overview.get("dist", 15.0)))
	_move_camera(_overview, 0.0, 0.0, false)
	settle()


func _build_lights() -> void:
	for child in _lights.get_children():
		_lights.remove_child(child)
		child.free()
	for actor in _actors:
		var s := actor.scale()
		var light := StreetLights.make([PORTRAIT_LIGHT[0] * maxf(s, 1.0), PORTRAIT_LIGHT[1], false], PORTRAIT_RGB,
				PORTRAIT_ENERGY)
		light.name = "Portrait"
		light.position = actor.home + Vector3(0.0, 1.9 * s, 2.1 * maxf(s, 1.0))
		_lights.add_child(light)
		if actor.entry.is_boss:
			_add_boss_glow(actor)


func _add_boss_glow(actor: Actor) -> void:
	var s := actor.scale()
	var glow := StreetLights.make([BOSS_GLOW_LIGHT[0] * s, BOSS_GLOW_LIGHT[1], false], BOSS_GLOW_RGB, 1.6)
	glow.name = "BossGlow"
	glow.position = actor.home + Vector3(0.0, 1.2 * s, -0.85)
	_lights.add_child(glow)
	var halo := MeshInstance3D.new()
	halo.name = "BossHalo"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.6, 2.6) * s
	halo.mesh = quad
	halo.position = actor.home + Vector3(0.0, actor.top * 0.55, -0.7)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = GuestLineupDock._gradient_texture([[0.0, Color(1, 1, 1, 1)], [0.45, Color(1, 1, 1, 0.45)],
			[1.0, Color(1, 1, 1, 0)]], true)
	mat.albedo_color = BOSS_HALO
	halo.material_override = mat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lights.add_child(halo)
	actor.halo = mat
	var pool := MeshInstance3D.new()
	pool.name = "BossPool"
	var plane := PlaneMesh.new()
	plane.size = Vector2(actor.width + 1.4, 1.9)
	pool.mesh = plane
	pool.position = actor.home + Vector3(0.0, 0.006, 0.05)
	var pool_mat := mat.duplicate() as StandardMaterial3D
	pool_mat.albedo_color = BOSS_POOL
	pool.material_override = pool_mat
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lights.add_child(pool)


func _clear_actors() -> void:
	for actor in _actors:
		actor.guest.free_node()
	_actors.clear()


# =============================================================================
# Warm-up
# =============================================================================

## One frame of the warm-up (hidden stage only): build first, then one ShaderWarmup step per
## frame; the focus effects (mist veil, depth of field) are on for it so they are warm as well.
func _warm_step() -> void:
	if _needs_build:
		_build()
		return
	if _warmup == null:
		_warmup = ShaderWarmup.new(viewport, camera, _world, WARM_SIZE)
		_veil.visible = true
		_veil_material.albedo_color = Color(VEIL_COLOR, VEIL_ALPHA_FALLBACK)
		_attributes.dof_blur_far_enabled = supports_depth_of_field()
		_warmup.start()
	if _warmup.step():
		_warm_requested = false
		_warm = true
		_end_warmup()


## Puts the stage back as it was before the warm-up (finished, cut short by a show, or by a
## rebuild).
func _end_warmup() -> void:
	if _warmup == null:
		return
	_warmup.finish()
	_warmup = null
	_apply_focus_effects()
	_sync_viewport_size()
	_update_render_mode()


static func _make_environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BACKGROUND
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = 1.05
	env.glow_hdr_scale = 1.6
	for level in 7:
		env.set_glow_level(level, [0.0, 1.0, 1.0, 0.7, 0.4, 0.0, 0.0][level])
	return env


func _make_veil() -> MeshInstance3D:
	var veil := MeshInstance3D.new()
	veil.name = "Veil"
	var quad := QuadMesh.new()
	quad.size = Vector2(120.0, 40.0)
	veil.mesh = quad
	veil.position = Vector3(0.0, 18.0, VEIL_Z)
	_veil_material = StandardMaterial3D.new()
	_veil_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_veil_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_veil_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_veil_material.albedo_color = Color(VEIL_COLOR, 0.0)
	veil.material_override = _veil_material
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veil.visible = false
	return veil


# =============================================================================
# Camera
# =============================================================================

func _overview_frame() -> Dictionary:
	var bounds: Array[AABB] = []
	for actor in _actors:
		bounds.append(actor.bounds_at(actor.home))
	return GuestLineupLayout.frame(GuestLineupLayout.overview_bounds(bounds), GuestLineupLayout.OVERVIEW_SAFE,
			_aspect())


func _focus_frame(index: int) -> Dictionary:
	var actor := _actors[index]
	var at := actor.home + Vector3(0.0, 0.0, GuestLineupLayout.STEP_FORWARD)
	var bounds: Array[AABB] = [actor.bounds_at(at)]
	return GuestLineupLayout.frame(bounds, GuestLineupLayout.FOCUS_SAFE, _aspect())


func _move_camera(goal: Dictionary, blend: float, duration: float, animate_camera: bool) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	var target: Vector3 = goal.get("target", cam_target)
	var dist: float = goal.get("dist", cam_dist)
	if not animate_camera or duration <= 0.0 or not is_inside_tree():
		cam_target = target
		cam_dist = dist
		focus_blend = blend
		return
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "cam_target", target, duration)
	_tween.tween_property(self, "cam_dist", dist, duration)
	_tween.tween_property(self, "focus_blend", blend, duration)


func _apply_camera() -> void:
	camera.look_at_from_position(GuestLineupLayout.eye(cam_target, cam_dist), cam_target, Vector3.UP)


func _aspect() -> float:
	return size.x / maxf(size.y, 1.0) if size.y > 1.0 else 16.0 / 9.0


# =============================================================================
# Frame
# =============================================================================

func _process(delta: float) -> void:
	if _warm_requested and not is_visible_in_tree():
		_warm_step()
		return
	if _actors.is_empty() or not is_visible_in_tree():
		return
	var dt := minf(delta, 0.1)
	if animate:
		clock += dt
	var k := 1.0 - exp(-dt * EASE_RATE)
	var ky := 1.0 - exp(-dt * YAW_RATE)
	for i in _actors.size():
		var actor := _actors[i]
		actor.lift = lerpf(actor.lift, _lift_goal(i), k)
		actor.step = lerpf(actor.step, _step_goal(i), k)
		actor.guest.yaw = lerp_angle(actor.guest.yaw, _yaw_goal(i), ky)
	_render()


func _render() -> void:
	if not is_inside_tree():
		return
	_sync_viewport_size()
	for actor in _actors:
		actor.guest.pos = actor.position()
		actor.guest.update(clock)
		if actor.halo:
			actor.halo.albedo_color = Color(BOSS_HALO, BOSS_HALO.a * (0.85 + 0.15 * sin(clock * 1.6)))
	_mats.broadcast("anim_time", clock)
	_dock.flicker(clock)
	_apply_camera()
	_apply_focus_effects()


func _apply_focus_effects() -> void:
	var dof := supports_depth_of_field()
	var alpha := focus_blend * (VEIL_ALPHA_DOF if dof else VEIL_ALPHA_FALLBACK)
	_veil_material.albedo_color = Color(VEIL_COLOR, alpha)
	_veil.visible = alpha > 0.002
	var blur := dof and focus_blend > 0.002 and _focused >= 0
	_attributes.dof_blur_far_enabled = blur
	if blur:
		var actor := _actors[_focused]
		var depth := -(camera.global_transform.affine_inverse() * (actor.position() + Vector3(0.0, actor.top * 0.5,
				0.0))).z
		_attributes.dof_blur_far_distance = maxf(depth + 0.55 * actor.scale(), 0.1)
		_attributes.dof_blur_far_transition = DOF_TRANSITION
		_attributes.dof_blur_amount = DOF_AMOUNT * focus_blend


func _lift_goal(index: int) -> float:
	return 1.0 if index == _hovered or index == _focused else 0.0


func _step_goal(index: int) -> float:
	if _focused < 0:
		return 0.0
	return 1.0 if index == _focused else -1.0


func _yaw_goal(index: int) -> float:
	var actor := _actors[index]
	return 0.0 if index == _focused and not actor.is_beast() else actor.rest_yaw


func _project(world: Vector3) -> Vector2:
	if viewport.size.x <= 0 or size.x <= 0.0:
		return Vector2.ZERO
	var px := camera.unproject_position(world)
	return px * (size / Vector2(viewport.size))


func _valid(index: int) -> bool:
	return index >= 0 and index < _actors.size()


func _sync_viewport_size() -> void:
	var scale_factor := 1.0
	if is_inside_tree():
		scale_factor = get_viewport().get_screen_transform().get_scale().y \
				* get_global_transform_with_canvas().get_scale().y
	scale_factor = clampf(scale_factor, 1.0, MAX_RENDER_SCALE)
	var want := Vector2i(maxi(roundi(size.x * scale_factor), 2), maxi(roundi(size.y * scale_factor), 2))
	if viewport.size != want:
		viewport.size = want


func _on_resized() -> void:
	_sync_viewport_size()
	if _actors.is_empty():
		return
	_overview = _overview_frame()
	_move_camera(_focus_frame(_focused) if _focused >= 0 else _overview, focus_blend, 0.0, false)
	_render()


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		# shown: no more warming up; whatever isn't warm yet is simply drawn now
		_warm_requested = false
		_end_warmup()
		if _needs_build:
			_build()
		_warm = true
	_update_render_mode()


## Renders every frame while shown; while hidden only the warm-up renders (one frame at a time).
func _update_render_mode() -> void:
	if _warmup:
		return
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_visible_in_tree() \
			else SubViewport.UPDATE_DISABLED


## One guest on the stage: its StreetGuest, where it stands and its eased pose state.
class Actor:

	var entry: GuestLineupEntry
	var guest: StreetGuest
	var home: Vector3 = Vector3.ZERO
	var lift: float = 0.0
	## -1 (made room, stepped back) .. 0 (in the row) .. 1 (inspected, stepped forward).
	var step: float = 0.0
	var rest_yaw: float = 0.0
	## Room the guest takes along the row (world units, scaled).
	var width: float = 1.2
	## Height of the top of its bounds above the deck, room for float and hop included.
	var top: float = 1.8
	## How far in front of its feet the 2D strip hangs from.
	var front_z: float = 0.3
	var halo: StandardMaterial3D
	var _box: AABB

	func _init(p_entry: GuestLineupEntry, parent: Node3D, mats: RefCounted, phase: float) -> void:
		entry = p_entry
		guest = StreetGuest.new(GuestLineupPreviewGuest.new(entry.guest), parent, mats, phase)
		if entry.is_boss:
			guest.look_scale *= GuestLineupLayout.BOSS_EMPHASIS
		guest.fade = 1.0
		guest.mood = "idle"
		var s := scale()
		_box = _local_bounds(guest.node)
		var left := minf(_box.position.x, -0.45) * s
		var right := maxf(_box.end.x, 0.45) * s
		width = right - left
		top = _box.end.y * s + GuestLineupStage.FLOAT_ROOM + GuestLineupLayout.HOVER_LIFT * s
		front_z = maxf(_box.end.z, 0.2) * s * 0.6

	func scale() -> float:
		return guest.look_scale

	func is_beast() -> bool:
		return guest.is_beast

	## Where it floats now: home, lifted when hovered, stepped forward / back when inspecting.
	func position() -> Vector3:
		var dz := step * (GuestLineupLayout.STEP_FORWARD if step > 0.0 else GuestLineupLayout.STEP_BACK)
		return home + Vector3(0.0, lift * GuestLineupLayout.HOVER_LIFT * scale(), dz)

	## World bounds if it stood at `at` (rest pose, float room included).
	func bounds_at(at: Vector3) -> AABB:
		var s := scale()
		var lo := Vector3(minf(_box.position.x, -0.45) * s, 0.0, _box.position.z * s)
		var hi := Vector3(maxf(_box.end.x, 0.45) * s, top, _box.end.z * s)
		return AABB(at + lo, hi - lo)

	func current_bounds() -> AABB:
		return bounds_at(position())

	## Union of the spirit's meshes (props included) in its own space, at rest.
	static func _local_bounds(root: Node3D) -> AABB:
		var box := AABB(Vector3(-0.5, 0.0, -0.4), Vector3(1.0, 1.35, 0.8))
		var first := true
		for node in root.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			var xf := Transform3D.IDENTITY
			var walk: Node = mi
			while walk != null and walk != root:
				if walk is Node3D:
					xf = (walk as Node3D).transform * xf
				walk = walk.get_parent()
			var part: AABB = xf * mi.get_aabb()
			box = part if first else box.merge(part)
			first = false
		return box

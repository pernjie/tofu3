class_name Street3DView
extends BoardView

## 3D BoardView: the locked terraced street (docs/art-direction.md) rendered in the root
## viewport, so it draws at native resolution under canvas_items + expand and picks with
## plain camera rays. game.tscn mounts it under the HUD and the Tall Hanafuda hand.
##
## Built from the shared street kit (src/street3d/): the modular street_*.glb terraces with
## river, cobble walkways, river-dock entry archway, switchback stairs and moon-gate exit,
## the Edo toon + sumi-ink outline finish, the locked Product / Service stall models and the
## Basic Spirit Guest. StreetModels is the single fallback lookup for undesigned content
## (relics, bosses, beasts).
##
## Board -> world: lane l of the Board is terrace l of StreetLayout; slot (i + 1, 2l + 1) sits
## on terrace slot i; walkway tile (x, 2l) is the walkway point in front of slot x - 1, the
## entry is the dock archway (left of Lane 1) and the exit the moon gate at the far end of
## the highest open lane. The route between tiles follows the snake (stairs between lanes).
## Every lane is built; lanes the act hasn't opened recede into violet mist and the "Fit Safe
## Board" camera frames only the open ones, between the Top HUD and the card hand.
##
## Lighting eases Dusk -> Midnight on EventBus.midnight_reached and back to Dusk on every
## new level (setup / level_started).

signal hover_changed(target: Variant)

const EdoMaterials = preload("res://src/street3d/edo_materials.gd")
const StreetLayout = preload("res://src/street3d/street_layout.gd")
const StreetKit = preload("res://src/street3d/street_kit.gd")
const StreetStall = preload("res://src/street3d/street_stall.gd")
const StreetCamera = preload("res://src/street3d/street_camera.gd")
const StreetModels = preload("res://src/street3d/street_models.gd")
const StreetGuest = preload("res://src/street3d/street_guest.gd")
const GuestArea = preload("res://src/street3d/guest_area.gd")
const StreetFX = preload("res://src/street3d/street_fx.gd")
const StreetLights = preload("res://src/street3d/street_lights.gd")
const StreetSlotMarks = preload("res://src/street3d/street_slot_marks.gd")
const StreetImp = preload("res://src/street3d/street_imp.gd")
const HIGHLIGHT_SHADER: Shader = preload("res://assets/shaders/slot_highlight.gdshader")

## Safe margins at the 720 px reference height (scaled with the viewport): the floating Top
## HUD's charms and centre row (hanafuda_top_hud.gd SAFE_HEIGHT) and the bottom hand zone
## (CardHandDisplay.SAFE_HEIGHT), so no stall or spirit ever sits under them. The sky behind
## the HUD stays open; only the framing keeps the lanes below it.
const REF_H: float = 720.0
const TOP_SAFE: float = 56.0
const BOTTOM_SAFE: float = 190.0
const SIDE_SAFE: float = 18.0
const LOCKED_MIST: float = 0.8
const MIDNIGHT_EASE: float = 0.9
const HOVER_EASE: float = 9.0
## Walking speed (world units / s) and clamps for one queued move.
const WALK_SPEED: float = 6.5
const MOVE_MIN: float = 0.45
const MOVE_MAX: float = 1.6
## Product stall peek spot: on the walkway's back edge beside the counter, clear of the pips.
const PEEK_DX: float = 1.3
const PEEK_Z: float = 1.74
const PEEK_YAW: float = 0.9
## Room a walker takes across a crowded walkway tile (world units): a guest, and a parade beast on
## its own body its whole room (StreetModels.beast_length: it walks side-on and may face either
## way), so a beast sharing a tile never overlaps the guests.
const SLOT_GUEST_W: float = 0.8
const SLOT_BEAST_FILL: float = 1.0
const SLOT_GAP: float = 0.08
const SLOT_ROW_W: float = 3.4
## Feedback popups: duration a queued popup holds its batch.
const FEEDBACK_TIME: float = 0.7
const FOOD_COLOR: Color = Color(1.0, 0.8, 0.45)
const JOY_COLOR: Color = Color(0.62, 0.96, 0.86)
const BLOCK_COLOR: Color = Color(1.0, 0.56, 0.58)
const INFO_COLOR: Color = Color(0.98, 0.92, 0.8)
const BUFF_COLOR: Color = Color(0.7, 0.95, 0.7)
const DEBUFF_COLOR: Color = Color(0.82, 0.68, 1.0)
## Highlight tints.
const VALID: Color = Color(0.99, 0.86, 0.6)
const VALID_HOT: Color = Color(1.0, 0.94, 0.74)
const MERGE: Color = Color(1.0, 0.74, 0.3)
const INVALID: Color = Color(0.95, 0.42, 0.48)
const AURA: Color = Color(0.66, 0.9, 1.0)
const PAD_Y: float = 0.045
const MERGE_LABEL_Y: float = 5.0
const STALL_BOX: Vector3 = Vector3(4.0, StreetLayout.STALL_TOP, 3.2)

var board: Board = null
var aura_system: AuraSystem = null
var layout: StreetLayout = null
## Animation clock (seconds) and the eased 0..1 Dusk -> Midnight blend.
var clock: float = 0.0
var midnight: float = 0.0
var midnight_target: float = 0.0

var _mats: EdoMaterials
var _kit: StreetKit
var _rig: StreetCamera
var _lanes: int = 1
var _stalls: Dictionary = {}  # Vector2i -> {"instance": StallInstance, "visual": StreetStall, "steam": StreetFX,
#                                 "imps": Array[StreetImp] (show_imps; absent = none)}
## Vector2i -> {"instance": RelicInstance, "node": Node3D, "material": ShaderMaterial, "light": OmniLight3D}
var _relics: Dictionary = {}
var _guests: Dictionary = {}  # instance_id -> StreetGuest
var _highlights: Dictionary = {}  # Vector2i -> MeshInstance3D
var _route: Array[Vector3] = []
var _route_index: Dictionary = {}  # Vector2i path tile -> index into _route
var _placement: bool = false
var _placement_def: CardDefinition = null
var _targets: Dictionary = {}  # Vector2i -> true
var _mouse_target: Variant = null
var _drag_target: Variant = null
var _hover_amount: float = 0.0
var _aura_source: BaseInstance = null
var _aura_tiles: Dictionary = {}
var _hover_info: Variant = null
var _slot_marks: Dictionary = {}  # Vector2i -> Array[StatusEffectDefinition] (show_slot_marks)
var _pad_marks: StreetSlotMarks

@onready var _camera: Camera3D = $World/Camera3D
@onready var _sky: ShaderMaterial = ($World/WorldEnvironment as WorldEnvironment).environment.sky.sky_material
@onready var _street_root: Node3D = $World/Street
@onready var _stall_root: Node3D = $World/Stalls
@onready var _spirit_root: Node3D = $World/Spirits
@onready var _highlight_root: Node3D = $World/Highlights
@onready var _fx: StreetFX = $World/FX
@onready var _overlay: Control = $Overlay/StreetOverlay


func _ready() -> void:
	_sky.set_shader_parameter("output_srgb", RenderingServer.get_current_rendering_method() == "gl_compatibility")
	_sky.set_shader_parameter("roofline_strength", 0.0)
	_mats = EdoMaterials.new()
	_rig = StreetCamera.new()
	_pad_marks = StreetSlotMarks.new($World, _mats.all_materials)
	_overlay.camera = _camera
	get_viewport().size_changed.connect(fit_to_viewport)
	EventBus.midnight_reached.connect(_on_midnight_reached)
	EventBus.level_started.connect(_reset_lighting)
	EventBus.beast_interacted.connect(_on_beast_interacted)


func _exit_tree() -> void:
	if EventBus.midnight_reached.is_connected(_on_midnight_reached):
		EventBus.midnight_reached.disconnect(_on_midnight_reached)
	if EventBus.level_started.is_connected(_reset_lighting):
		EventBus.level_started.disconnect(_reset_lighting)
	if EventBus.beast_interacted.is_connected(_on_beast_interacted):
		EventBus.beast_interacted.disconnect(_on_beast_interacted)


# =============================================================================
# Lifecycle
# =============================================================================

func setup(p_board: Board, p_aura_system: AuraSystem) -> void:
	board = p_board
	aura_system = p_aura_system
	_clear_entities()
	if layout == null or layout.slots_per_lane != board.slots_per_lane:
		for child in _street_root.get_children():
			child.free()
		layout = StreetLayout.new(board.slots_per_lane, StreetKit.read_metrics())
		_kit = StreetKit.new()
		_kit.build(_street_root, layout)
		_build_highlights()
	_lanes = clampi(board.get_lane_count(), 1, StreetLayout.LANE_COUNT)
	_kit.set_active_lanes(_lanes)
	for key: Vector2i in _kit.pads:
		_kit.set_slot_occupied(key, false)
	_build_route()
	_reset_lighting()
	fit_to_viewport()


func fit_to_viewport() -> void:
	if layout == null or not is_inside_tree():
		return
	var size := get_viewport().get_visible_rect().size
	_rig.set_goal(StreetCamera.fit(layout.fit_points(_lanes), safe_ndc(size), size.x / maxf(size.y, 1.0)))
	_rig.snap()
	_rig.apply(_camera)


## The playable window between the Top HUD and the card hand, in NDC (x right, y up).
static func safe_ndc(view_size: Vector2) -> Rect2:
	var k := view_size.y / REF_H
	var x0 := SIDE_SAFE * k / view_size.x * 2.0 - 1.0
	var y_top := 1.0 - TOP_SAFE * k / view_size.y * 2.0
	var y_bot := 1.0 - (view_size.y - BOTTOM_SAFE * k) / view_size.y * 2.0
	return Rect2(Vector2(x0, y_bot), Vector2(-2.0 * x0, y_top - y_bot))


## Back to Dusk (new level). Snaps: the street never visibly fades in from midnight.
func _reset_lighting() -> void:
	midnight_target = 0.0
	midnight = 0.0


func is_midnight() -> bool:
	return midnight_target > 0.5


## Freeze the animation clock at `time` and settle every eased value (deterministic captures).
func render_at(time: float) -> void:
	clock = time
	midnight = midnight_target
	_hover_amount = 1.0 if _hover_cell() != null else 0.0
	fit_to_viewport()
	_render_frame(0.0)


func get_camera() -> Camera3D:
	return _camera


## A beast giving its boon turns to the camera with happy eyes, in turn with the queued feedback.
func _on_beast_interacted(beast: GuestInstance, _guest: GuestInstance) -> void:
	var entity := get_guest_entity(beast)
	if entity == null:
		return
	_queue(MethodAnimation.create(self, 0.0, func(_k: float) -> void: pass,
			func() -> void: entity.set_happy(clock)))


func _on_midnight_reached() -> void:
	midnight_target = 1.0


func _clear_entities() -> void:
	for entry: Dictionary in _stalls.values():
		(entry["visual"] as StreetStall).root.queue_free()
		if entry["steam"]:
			(entry["steam"] as Node).queue_free()
	for entry: Dictionary in _relics.values():
		(entry["node"] as Node).queue_free()
	for guest: StreetGuest in _guests.values():
		guest.free_node()
	_stalls.clear()
	_relics.clear()
	_guests.clear()
	_overlay.clear_popups()
	_placement = false
	_targets.clear()
	_aura_source = null
	_aura_tiles.clear()
	_slot_marks.clear()
	_pad_marks.clear()


# =============================================================================
# Entities
# =============================================================================

func add_guest(guest: GuestInstance) -> void:
	var entity := StreetGuest.new(guest, _spirit_root, _mats, float(_guests.size()) * 0.93 + 0.4)
	if guest.current_tile:
		entity.pos = tile_point(guest.current_tile.position)
	entity.goal = entity.pos
	entity.fade = 0.0  # the spawn animation brings it in
	_guests[guest.instance_id] = entity


func remove_guest(guest: GuestInstance) -> void:
	var entity: StreetGuest = _guests.get(guest.instance_id, null)
	if entity:
		entity.free_node()
		_guests.erase(guest.instance_id)


func add_stall(stall: StallInstance, pos: Vector2i) -> void:
	if _stalls.has(pos):
		refresh(stall)
		return
	var def := stall.definition as StallDefinition
	var spec := StreetModels.stall_spec(def, stall.get_need_type())
	var visual := StreetStall.new(StreetModels.stall_model_scene(def), _stall_root, _mats, spec,
			board.get_lane_index(pos), pos.x - 1, slot_origin(pos))
	var steam: StreetFX = null
	if not visual.steam_anchors.is_empty():
		steam = StreetFX.new()
		steam.name = "Steam_%d_%d" % [pos.x, pos.y]
		_stall_root.add_child(steam)
		steam.set_steam_style(spec["steam"])
	_stalls[pos] = {"instance": stall, "visual": visual, "steam": steam}
	_kit.set_slot_occupied(_kit_key(pos), true)
	_sync_stall(pos)


func add_relic(relic: RelicInstance, pos: Vector2i) -> void:
	if _relics.has(pos):
		return
	var node := MeshInstance3D.new()
	node.name = "Relic_%d_%d" % [pos.x, pos.y]
	node.mesh = StreetModels.relic_mesh()
	var material := _mats.make_stall(EdoMaterials.TOFU_PIP_ON, EdoMaterials.TOFU_PIP_OFF)
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = slot_origin(pos) + Vector3(0.0, 0.0, layout.pad_cz)
	_stall_root.add_child(node)
	material.set_shader_parameter("glow", Vector3(1.0, 0.0, 1.0))
	var lamp := StreetLights.make(StreetLights.RELIC, Vector3.ZERO)
	lamp.name = "FireboxLight"
	lamp.position = StreetModels.RELIC_LIGHT + Vector3(0.0, 0.0, 0.5)
	node.add_child(lamp)
	_relics[pos] = {"instance": relic, "node": node, "material": material, "light": lamp}
	_kit.set_slot_occupied(_kit_key(pos), true)


func refresh(target: BaseInstance) -> void:
	if target is StallInstance:
		_sync_stall((target as StallInstance).board_position)


func refresh_stall_labels(stall: StallInstance) -> void:
	_sync_stall(stall.board_position)


func get_guest_entity(guest: GuestInstance) -> StreetGuest:
	return _guests.get(guest.instance_id, null)


func get_stall_visual(pos: Vector2i) -> StreetStall:
	var entry: Dictionary = _stalls.get(pos, {})
	return entry.get("visual", null)


func has_relic_visual(pos: Vector2i) -> bool:
	return _relics.has(pos)


func _sync_stall(pos: Vector2i) -> void:
	var entry: Dictionary = _stalls.get(pos, {})
	if entry.is_empty():
		return
	var stall: StallInstance = entry["instance"]
	var visual: StreetStall = entry["visual"]
	var lanterns := stall.enhancements.size()
	if stall.get_operation_model() == "product":
		var full := maxi(stall.get_restock_amount(), 1)
		var fill := clampf(float(stall.current_stock) / full, 0.0, 1.0)
		# the markers count the stock; while it waits empty, they refill dimly toward the restock
		var refill := 0.0
		var duration := stall.get_restock_duration()
		if stall.current_stock <= 0 and stall.restock_cooldown > 0 and duration > 0:
			refill = float(duration - stall.restock_cooldown) / duration
		visual.set_state(stall.current_tier, fill, Vector3(stall.current_stock, full, refill), lanterns, false,
				_stall_usable(stall))
	else:
		var occupants := stall.current_occupants.size()
		var capacity := maxi(stall.get_capacity(), 1)
		var markers := Vector3(occupants, stall.get_capacity(), 0.0)
		visual.set_state(stall.current_tier, clampf(float(occupants) / capacity, 0.0, 1.0), markers, lanterns,
				occupants > 0, _stall_usable(stall))


## Whether a guest could use this stall now, whoever they are (the stall's side of
## StallInstance.can_serve_guest_ignoring_fee): stock left, a free place, a crowd stall not
## mid-show. The stall is lit while it is, and dims when it isn't.
static func _stall_usable(stall: StallInstance) -> bool:
	match stall.get_operation_model():
		"product":
			return stall.current_stock > 0
		"bulk_service":
			return stall.current_occupants.size() < stall.get_capacity() \
					and stall.bulk_phase != StallInstance.BulkPhase.SERVING
		_:
			return stall.current_occupants.size() < stall.get_capacity()


# =============================================================================
# Board -> world
# =============================================================================

func _kit_key(pos: Vector2i) -> Vector2i:
	return Vector2i(board.get_lane_index(pos), pos.x - 1)


## Origin (ground centre) of a placement slot.
func slot_origin(pos: Vector2i) -> Vector3:
	return layout.slot_origin(maxi(board.get_lane_index(pos), 0), pos.x - 1)


## Where a lone guest stands on a path tile (walkway, dock archway or moon-gate threshold).
func tile_point(pos: Vector2i) -> Vector3:
	var lane := maxi(board.get_lane_index(pos), 0)
	var o := layout.lane_origin(lane)
	var path := board.paths[0]
	if pos == path.get_exit_tile().position:
		var gate := layout.exit_origin(_lanes)
		return Vector3(gate.x, gate.y + layout.walk_y + 0.05, gate.z + 0.85)
	var x: float
	if pos.x <= 0:
		x = layout.route_x(-1)
	elif pos.x > board.slots_per_lane:
		x = layout.route_x(1)
	else:
		x = layout.slot_x(pos.x - 1)
	return o + Vector3(x, layout.walk_y, layout.walk_z)


## World position of a guest slot: a row across a walkway tile, inside a service stall's
## archway, or at a product stall's counter.
func _guest_slot_world(slot: GuestSlot) -> Vector3:
	if slot.anchor == GuestSlot.Anchor.STALL:
		return _stall_slot_world(slot)
	var p := tile_point(slot.tile)
	if slot.is_centered():
		return p
	var wide := _wide_row_x(slot)
	if not is_nan(wide):
		return p + Vector3(wide, 0.0, -0.04)
	var per_row := 4
	var row := slot.index / per_row
	var in_row := slot.index % per_row
	var row_n := mini(per_row, slot.count - row * per_row)
	var spread := minf(0.95, 3.4 / maxf(row_n, 1))
	var dz := -0.24 + row * 0.42 + (0.08 if in_row % 2 == 1 else -0.04)
	return p + Vector3((in_row - (row_n - 1) * 0.5) * spread, 0.0, dz)


## X offset of a walkway slot when a parade beast on its own body shares the tile (one row, each
## walker given its own width, so the longer beast never overlaps the guests); NAN otherwise, and
## the usual rows apply.
func _wide_row_x(slot: GuestSlot) -> float:
	if slot.count > 4:
		return NAN
	var widths: Array[float] = []
	var any_beast := false
	for g in BoardSystem.active_guests:
		if g.is_exiting or g.is_in_stall or g.current_tile == null or g.current_tile.position != slot.tile:
			continue
		var length := StreetModels.beast_length(g.definition.id if g.definition else "")
		any_beast = any_beast or length > 0.0
		widths.append(length * SLOT_BEAST_FILL if length > 0.0 else SLOT_GUEST_W)
	if not any_beast or widths.size() != slot.count or slot.index >= widths.size():
		return NAN
	var total := SLOT_GAP * (widths.size() - 1)
	for w in widths:
		total += w
	var squeeze := minf(1.0, SLOT_ROW_W / total)
	var x := -0.5 * total
	for i in slot.index:
		x += widths[i] + SLOT_GAP
	return (x + 0.5 * widths[slot.index]) * squeeze


func _stall_slot_world(slot: GuestSlot) -> Vector3:
	var entry: Dictionary = _stalls.get(slot.tile, {})
	var origin := slot_origin(slot.tile)
	var index := maxi(slot.index, 0)
	if not entry.is_empty() and (entry["visual"] as StreetStall).kind == "theatre":
		# the stall's guest area: the shared rule fits any number into one line there
		return origin + GuestArea.place((entry["visual"] as StreetStall).guest_area, index, slot.count)["pos"]
	var dir := StreetLayout.lane_dir(maxi(board.get_lane_index(slot.tile), 0))
	var side := -dir if index % 2 == 0 else dir
	var dx := PEEK_DX + (index / 2) * 0.75
	return Vector3(origin.x + side * dx, origin.y + layout.walk_y, origin.z + PEEK_Z)


## A guest's size in its stall slot: below 1 only when a service stall's guest area is crowded
## (GuestArea); everywhere else, and on the street, full size.
func _stall_slot_scale(slot: GuestSlot) -> float:
	if slot.anchor != GuestSlot.Anchor.STALL:
		return 1.0
	var entry: Dictionary = _stalls.get(slot.tile, {})
	if entry.is_empty() or (entry["visual"] as StreetStall).guest_area.is_empty():
		return 1.0
	return GuestArea.place((entry["visual"] as StreetStall).guest_area, maxi(slot.index, 0), slot.count)["scale"]


func _stall_slot_yaw(slot: GuestSlot, at: Vector3) -> float:
	var entry: Dictionary = _stalls.get(slot.tile, {})
	if not entry.is_empty() and (entry["visual"] as StreetStall).kind == "theatre":
		return 0.3 * signf(slot_origin(slot.tile).x - at.x)
	return PEEK_YAW * signf(slot_origin(slot.tile).x - at.x)


## World points of the snake route, one per path tile plus the turns and stair flights
## between lanes.
func _build_route() -> void:
	_route.clear()
	_route_index.clear()
	var path := board.paths[0]
	var prev_lane := -1
	for i in path.tiles.size():
		var pos := path.tiles[i].position
		var lane := maxi(board.get_lane_index(pos), 0)
		if i > 0 and lane != prev_lane:
			var low := mini(lane, prev_lane)
			var sx := layout.route_x(layout.stair_side(low))
			var lo := layout.lane_origin(low)
			var hi := layout.lane_origin(low + 1)
			var flight: Array[Vector3] = [
				Vector3(sx, lo.y + layout.walk_y, lo.z + layout.walk_z),
				Vector3(sx, layout.stair_y(low, layout.walk_z) + 0.04, lo.z + layout.walk_z),
				Vector3(sx, lo.y + layout.rise + 0.03, lo.z + layout.front - layout.setback),
				Vector3(sx, hi.y + layout.walk_y, hi.z + layout.walk_z),
			]
			if lane < prev_lane:
				flight.reverse()
			_route.append_array(flight)
		if i == path.tiles.size() - 1 and i > 0:
			var o := layout.lane_origin(lane)
			_route.append(o + Vector3(layout.route_x(layout.exit_side(_lanes)), layout.walk_y, layout.walk_z))
		_route_index[pos] = _route.size()
		_route.append(tile_point(pos))
		prev_lane = lane


## Route waypoints from path tile `a` to `b` (either direction), or [] if either is off-route.
func _route_between(a: Variant, b: Vector2i) -> PackedVector3Array:
	var out := PackedVector3Array()
	if not a is Vector2i or not _route_index.has(a) or not _route_index.has(b):
		return out
	var ia: int = _route_index[a]
	var ib: int = _route_index[b]
	var step := 1 if ib >= ia else -1
	var i := ia
	while true:
		out.append(_route[i])
		if i == ib:
			break
		i += step
	return out


func _move_duration(points: PackedVector3Array) -> float:
	var length := 0.0
	for i in range(1, points.size()):
		length += points[i - 1].distance_to(points[i])
	return clampf(length / WALK_SPEED, MOVE_MIN, MOVE_MAX)


# =============================================================================
# Guest motion (queued)
# =============================================================================

func _queue(anim: QueuedAnimation) -> void:
	if anim:
		AnimationCoordinator.queue(anim)


func queue_guest_spawn(guest: GuestInstance, slot: GuestSlot) -> void:
	var entity := get_guest_entity(guest)
	if entity == null:
		return
	var target := _guest_slot_world(slot)
	var path := board.paths[0]
	entity.set_meta("route_tile", slot.tile)
	entity.set_meta("in_stall", false)
	var def := guest.definition as GuestDefinition
	if def and StreetModels.ENTRIES.has(def.id):
		if _has_twin(entity, def.id):
			# a copy of a boss already on the street (the Monkey King's clone) pops out of its puff
			_queue(entity.clone_animation(self, target))
		else:
			# a boss arrives on the spot in its own entry (the Tengu's whirlwind, the Monkey King's cloud)
			_queue(entity.entry_animation(self, target, StreetModels.ENTRIES[def.id]))
	elif slot.tile == path.get_spawn_tile().position and guest.get_move_direction() >= 0:
		# rise out of the river mist at the dock and float up the steps under the archway
		var e := layout.entry_origin()
		var points := PackedVector3Array([
			Vector3(e.x + 0.15, layout.river_y - 0.25, layout.front + 3.1),
			Vector3(e.x, -1.26, layout.front + 1.95),
			Vector3(e.x, 0.02, layout.front - 0.12),
			target,
		])
		entity.pos = points[0]
		_queue(entity.walk_animation(self, points, 1.2, "idle", INF, true))
	elif slot.tile == path.get_exit_tile().position:
		# parade beasts step out of the moon gate's glow
		var gate := layout.exit_origin(_lanes)
		var points := PackedVector3Array([Vector3(gate.x, gate.y + 0.18, gate.z - 0.2), target])
		entity.pos = points[0]
		_queue(entity.walk_animation(self, points, 0.8, "idle", INF, true))
	else:
		_queue(entity.appear_animation(self, target))


## Whether another guest of this kind is already on the street (so a newcomer is its clone).
func _has_twin(entity: StreetGuest, guest_id: String) -> bool:
	for other: StreetGuest in _guests.values():
		if other != entity and not other.leaving and other.guest.definition \
				and other.guest.definition.id == guest_id:
			return true
	return false


func queue_guest_move(guest: GuestInstance, slot: GuestSlot) -> void:
	var entity := get_guest_entity(guest)
	if entity == null:
		return
	var target := _guest_slot_world(slot)
	var points := PackedVector3Array()
	if not entity.get_meta("in_stall", false):
		points = _route_between(entity.get_meta("route_tile", null), slot.tile)
	if points.size() < 2:
		points = PackedVector3Array([entity.goal, target])
	points[0] = entity.goal
	points[points.size() - 1] = target
	entity.set_meta("route_tile", slot.tile)
	entity.set_meta("in_stall", false)
	var duration := _move_duration(points)
	_queue(entity.walk_animation(self, points, duration))
	# a guest already let into a stall walking along the street is one that stall's reach
	# called in (TurnSystem._walk_to_entry_tile): the stall's Imps call it over as it comes
	var imps := _imps_on(guest.current_stall) if guest.is_in_stall and guest.current_stall is StallInstance else []
	if not imps.is_empty():
		var from := points[0]
		_queue(MethodAnimation.create(self, duration, func(_k: float) -> void: pass,
				func() -> void:
					for figure: StreetImp in imps:
						if is_instance_valid(figure):
							figure.call_guest(clock, from)))


func queue_guest_enter_stall(guest: GuestInstance, slot: GuestSlot) -> void:
	var entity := get_guest_entity(guest)
	if entity == null:
		return
	var target := _guest_slot_world(slot)
	var points := PackedVector3Array([entity.goal])
	var visual := get_stall_visual(slot.tile)
	var service := visual != null and visual.kind == "theatre"
	if service:
		# step up off the walkway, then turn in under the archway
		points.append(Vector3(target.x, entity.goal.y, slot_origin(slot.tile).z + layout.walk_back + 0.25))
	points.append(target)
	entity.set_meta("in_stall", true)
	_queue(entity.walk_animation(self, points, 0.55, "idle" if service else "peeking",
			_stall_slot_yaw(slot, target), false, false, _stall_slot_scale(slot)))


func queue_guest_reposition(guest: GuestInstance, slot: GuestSlot) -> void:
	var entity := get_guest_entity(guest)
	if entity == null:
		return
	var target := _guest_slot_world(slot)
	var in_stall := slot.anchor == GuestSlot.Anchor.STALL
	var visual := get_stall_visual(slot.tile) if in_stall else null
	var mood := "peeking" if visual != null and visual.kind == "tofu" else "idle"
	var yaw := _stall_slot_yaw(slot, target) if in_stall else INF
	_queue(entity.walk_animation(self, PackedVector3Array([entity.goal, target]), 0.3, mood, yaw, false, false,
			_stall_slot_scale(slot)))


func queue_guest_ascend(guest: GuestInstance) -> void:
	var entity := get_guest_entity(guest)
	if entity == null:
		return
	if _at_exit(guest):
		# satisfied: glide happily into the moon gate's glow
		var gate := layout.exit_origin(_lanes)
		entity.set_happy(clock + 2.0)
		entity.leaving = true
		_queue(entity.walk_animation(self, PackedVector3Array([entity.goal, Vector3(gate.x, gate.y + 0.18,
				gate.z - 0.2)]), 0.9, "idle", INF, false, true))
	else:
		_queue(entity.leave_animation(self, func() -> float: return clock, 2.4, true))


func queue_guest_descend(guest: GuestInstance) -> void:
	var entity := get_guest_entity(guest)
	if entity == null:
		return
	if _at_exit(guest):
		var gate := layout.exit_origin(_lanes)
		entity.leaving = true
		_queue(entity.walk_animation(self, PackedVector3Array([entity.goal, Vector3(gate.x, gate.y - 0.4,
				gate.z - 0.1)]), 0.9, "idle", INF, false, true))
	else:
		_queue(entity.leave_animation(self, func() -> float: return clock, -1.0, false))


func queue_guest_banish(guest: GuestInstance) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_overlay.popup(entity.head_world(), "Banished", BLOCK_COLOR)
		_queue(entity.banish_animation(self))


func _at_exit(guest: GuestInstance) -> bool:
	return guest.current_tile != null and guest.current_tile.position == board.paths[0].get_exit_tile().position


# =============================================================================
# Guest / stall feedback (queued)
# =============================================================================

func queue_need_fulfilled(guest: GuestInstance, amount: int, need_type: String) -> void:
	var entity := get_guest_entity(guest)
	if entity == null:
		return
	var color := FOOD_COLOR if need_type == "food" else (JOY_COLOR if need_type == "joy" else INFO_COLOR)
	_queue_guest_popup(entity, "+%d %s" % [amount, need_type.capitalize()], color, true)
	# the stall serving the guest reacts too (a model with moving parts, e.g. the Unagi's fan)
	var stall := guest.current_stall as StallInstance if guest.is_in_stall else null
	var visual := get_stall_visual(stall.board_position) if stall else null
	var imps := _imps_on(stall) if stall else []
	if visual and (visual.has_serve_motion() or not imps.is_empty()):
		_queue(MethodAnimation.create(self, FEEDBACK_TIME, func(_k: float) -> void: pass,
				func() -> void: _show_serve(visual, imps)))


## A stall served a guest: its moving parts (the Unagi's fan) and its Imps react.
func _show_serve(visual: StreetStall, imps: Array) -> void:
	if visual.has_serve_motion():
		visual.serve(clock)
	for figure: StreetImp in imps:
		if is_instance_valid(figure):
			figure.serve(clock)


func queue_need_transformed(guest: GuestInstance, from_type: String, to_type: String) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue_guest_popup(entity, "%s → %s" % [from_type.capitalize(), to_type.capitalize()], INFO_COLOR)


func queue_need_changed(guest: GuestInstance, need_type: String, delta: int) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue_guest_popup(entity, "%+d %s need" % [delta, need_type.capitalize()], INFO_COLOR)


func queue_serve_bonus(guest: GuestInstance, amount: int) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue_guest_popup(entity, "%+d" % amount, INFO_COLOR)


func queue_guest_form_changed(guest: GuestInstance, form: String) -> void:
	var entity := get_guest_entity(guest)
	if entity == null:
		return
	if entity.is_shown():
		_queue(entity.form_animation(self, form))
	else:
		# still arriving (a late Spider Lady or a clone after Midnight): she arrives already changed
		entity.set_form(form)


func queue_service_blocked(guest: GuestInstance) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue_guest_popup(entity, "Blocked", BLOCK_COLOR)


func queue_entry_blocked(guest: GuestInstance) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue_guest_popup(entity, "Blocked", BLOCK_COLOR)


func queue_banish_blocked(guest: GuestInstance) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue_guest_popup(entity, "Resisted", AURA)


func queue_service_tick(guest: GuestInstance, turns_remaining: int) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue_guest_popup(entity, "%d turn%s left" % [turns_remaining, "" if turns_remaining == 1 else "s"],
				INFO_COLOR)


func queue_wait_tick(guest: GuestInstance, turns_remaining: int) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue_guest_popup(entity, "Waiting %d" % turns_remaining, INFO_COLOR)


func queue_stall_restocked(stall: StallInstance) -> void:
	var visual := get_stall_visual(stall.board_position)
	if visual == null:
		return
	var root := visual.root
	var top := root.position + Vector3(0.0, MERGE_LABEL_Y - 0.6, 0.0)
	_queue(MethodAnimation.create(self, 0.35, func(k: float) -> void:
		var s := 1.0 + 0.05 * sin(PI * k)
		root.scale = Vector3(1.0 / sqrt(s), s, 1.0 / sqrt(s)),
		func() -> void: _overlay.popup(top, "Restocked", FOOD_COLOR)))


func queue_stall_need_type_changed(stall: StallInstance, old_type: String, new_type: String) -> void:
	var visual := get_stall_visual(stall.board_position)
	if visual:
		var world := visual.root.position + Vector3(0.0, MERGE_LABEL_Y - 0.6, 0.0)
		# the roof changes with the need, as its label pops up
		_queue(MethodAnimation.create(self, FEEDBACK_TIME, func(_k: float) -> void: pass, func() -> void:
			if is_instance_valid(visual.root):
				visual.set_need(new_type)
			_overlay.popup(world, "%s → %s" % [old_type.capitalize(), new_type.capitalize()], INFO_COLOR)))


func _queue_guest_popup(entity: StreetGuest, text: String, color: Color, happy: bool = false) -> void:
	var follow := func() -> Variant: return entity.head_world() + Vector3(0.0, 0.5, 0.0) if entity.is_shown() else null
	_queue(MethodAnimation.create(self, FEEDBACK_TIME, func(_k: float) -> void: pass, func() -> void:
		if happy:
			entity.set_happy(clock)
		_overlay.popup(entity.head_world() + Vector3(0.0, 0.5, 0.0), text, color, follow)))


func _queue_popup(world: Vector3, text: String, color: Color) -> void:
	_queue(MethodAnimation.create(self, FEEDBACK_TIME, func(_k: float) -> void: pass,
			func() -> void: _overlay.popup(world, text, color)))


# =============================================================================
# Status effects (queued)
# =============================================================================

func _show_status_applied(target: BaseInstance, status_def: StatusEffectDefinition, stacks: int) -> void:
	_queue_status(target, "+%s %d" % [status_def.get_display_name(), stacks], status_def)


func _show_status_removed(target: BaseInstance, status_def: StatusEffectDefinition) -> void:
	_queue_status(target, "−%s" % status_def.get_display_name(), status_def)


func _show_status_stacks_changed(target: BaseInstance, status_def: StatusEffectDefinition, delta: int) -> void:
	_queue_status(target, "%s %s%d" % [status_def.get_display_name(), "+" if delta > 0 else "", delta], status_def)


func _show_status_blocked(target: BaseInstance, status_def: StatusEffectDefinition) -> void:
	if target is GuestInstance:
		var entity := get_guest_entity(target)
		if entity:
			_queue_guest_popup(entity, "Resisted %s" % status_def.get_display_name(), AURA)


func _queue_status(target: BaseInstance, text: String, status_def: StatusEffectDefinition) -> void:
	var color := DEBUFF_COLOR if status_def.effect_type == "debuff" else BUFF_COLOR
	if target is GuestInstance:
		var entity := get_guest_entity(target)
		if entity:
			_queue_guest_popup(entity, text, color)
		return
	var anchor := _entity_top(target)
	if anchor != Vector3.INF:
		_queue_popup(anchor, text, color)


func _entity_top(target: BaseInstance) -> Vector3:
	if target is StallInstance and _stalls.has(target.board_position):
		return slot_origin(target.board_position) + Vector3(0.0, MERGE_LABEL_Y - 0.6, 0.0)
	if target is RelicInstance and _relics.has(target.board_position):
		return slot_origin(target.board_position) + Vector3(0.0, StreetModels.RELIC_HEIGHT + 0.5, 0.0)
	return Vector3.INF


# =============================================================================
# Slot marks
# =============================================================================

## Each mark is painted on its pad (StreetSlotMarks), under whatever stands there.
func show_slot_marks(marks: Dictionary) -> void:
	_slot_marks = marks
	_pad_marks.clear()
	for pos: Vector2i in marks:
		for status_def: StatusEffectDefinition in marks[pos]:
			if not status_def.hidden:
				_pad_marks.add(status_def, slot_origin(pos) + Vector3(0.0, 0.0, layout.pad_cz), layout.pad_half)


## Each Imp floats over its stall's roof (StreetImp), parented to the stall's model, so it
## leaves with the stall's visuals. Its look (body colour, prop) is its definition's data.
func show_imps(stall: StallInstance, imps: Array[ImpDefinition]) -> void:
	var entry: Dictionary = _stalls.get(stall.board_position, {})
	if entry.is_empty():
		return
	for figure: Node3D in entry.get("imps", []):
		figure.queue_free()
	var visual: StreetStall = entry["visual"]
	var figures: Array[Node3D] = []
	for i in imps.size():
		var figure := StreetImp.new(visual, _mats, imps[i].body_color, imps[i].prop, i, imps.size(),
				float(stall.board_position.x) * 1.9 + float(i))
		visual.root.add_child(figure)
		figures.append(figure)
	entry["imps"] = figures


## The Imps on a stall (show_imps), oldest first.
func _imps_on(stall: StallInstance) -> Array:
	return _stalls.get(stall.board_position, {}).get("imps", [])


## Hover rows naming each mark on a slot: "Bright Star · A stall on this spot: +1 Fulfillment."
func _spot_rows(pos: Vector2i) -> Array:
	var rows: Array = []
	for status_def: StatusEffectDefinition in _slot_marks.get(pos, []):
		if not status_def.hidden:
			rows.append([status_def.get_display_name(),
				tr("UI_SPOT_LINE").format({"effect": status_def.get_description()})])
	return rows


# =============================================================================
# Placement & aura highlighting
# =============================================================================

func set_placement_mode(enabled: bool, card_def: CardDefinition = null, targets: Array = []) -> void:
	_placement = enabled
	_placement_def = card_def if enabled else null
	_targets.clear()
	if enabled:
		for target: Variant in targets:
			if target is Vector2i:
				_targets[target] = true
	_drag_target = null


func is_placement_active() -> bool:
	return _placement


func is_valid_placement_target(pos: Variant) -> bool:
	return _placement and pos is Vector2i and _targets.has(pos)


func select_aura_source(source: BaseInstance) -> void:
	_aura_source = source
	_aura_tiles = aura_system.get_aura_tiles_for(source) if aura_system else {}


func clear_aura_selection() -> void:
	_aura_source = null
	_aura_tiles.clear()


func get_selected_aura_source() -> BaseInstance:
	return _aura_source


func set_hover_target(target: Variant) -> void:
	_drag_target = target


func _hover_cell() -> Variant:
	return _drag_target if _drag_target != null else _mouse_target


func _build_highlights() -> void:
	for child in _highlight_root.get_children():
		child.free()
	_highlights.clear()


func _highlight(pos: Vector2i) -> MeshInstance3D:
	if _highlights.has(pos):
		return _highlights[pos]
	var quad := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = HIGHLIGHT_SHADER
	quad.material_override = mat
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.mesh = plane
	quad.visible = false
	_highlight_root.add_child(quad)
	_highlights[pos] = quad
	return quad


## Shows (or hides with alpha 0) the highlight quad for a board cell.
func _show_highlight(pos: Vector2i, color: Color, fill: float, edge: float, merge: bool, pulse: float) -> void:
	var quad := _highlight(pos)
	var mat := quad.material_override as ShaderMaterial
	var plane := quad.mesh as PlaneMesh
	var size: Vector2
	if board.is_slot(pos):
		if merge:
			size = Vector2(4.2, 3.0)
			quad.position = slot_origin(pos) + Vector3(0.0, PAD_Y, 0.1)
		else:
			size = layout.pad_half * 2.0 + Vector2(0.24, 0.24)
			quad.position = slot_origin(pos) + Vector3(0.0, PAD_Y, layout.pad_cz)
	else:
		size = Vector2(layout.slot_w * 0.88, (layout.front - layout.walk_back) * 0.9)
		var p := tile_point(pos)
		quad.position = Vector3(p.x, p.y + PAD_Y, layout.lane_origin(maxi(board.get_lane_index(pos), 0)).z
				+ (layout.front + layout.walk_back) * 0.5)
	plane.size = size
	mat.set_shader_parameter("quad_size", size)
	mat.set_shader_parameter("mode", 1 if merge else 0)
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("fill_alpha", fill)
	mat.set_shader_parameter("edge_alpha", edge)
	mat.set_shader_parameter("pulse", pulse)
	quad.visible = fill > 0.0 or edge > 0.0


func _update_highlights() -> void:
	var shown := {}
	var pulse := 0.5 + 0.5 * sin(clock * 4.2)
	var hover: Variant = _hover_cell()
	var chips: Array = []
	if _placement:
		for pos: Vector2i in _targets:
			var hot: bool = hover == pos
			var merge := _stalls.has(pos) and _placement_def is StallDefinition \
					and (_stalls[pos]["instance"] as StallInstance).can_upgrade()
			if merge:
				var tier := (_stalls[pos]["instance"] as StallInstance).current_tier
				_show_highlight(pos, MERGE, 0.16 if hot else 0.08, (0.85 if hot else 0.5) + 0.3 * pulse, true, pulse)
				chips.append({"world": slot_origin(pos) + Vector3(0.0, MERGE_LABEL_Y, 0.0),
					"text": "Merge → Tier %d" % (tier + 1)})
			else:
				var c := VALID_HOT if hot else VALID
				_show_highlight(pos, c, 0.26 if hot else 0.07 + 0.05 * pulse, 0.95 if hot else 0.55 + 0.2 * pulse, false,
						pulse)
			shown[pos] = true
		if hover is Vector2i and not _targets.has(hover) and (board.is_slot(hover) or board.tiles.has(hover)):
			_show_highlight(hover, INVALID, 0.05, 0.4, false, 0.0)
			shown[hover] = true
	elif _aura_source:
		for pos: Variant in _aura_tiles:
			if pos is Vector2i and (board.is_slot(pos) or board.tiles.has(pos)):
				_show_highlight(pos, AURA, 0.12, 0.55, false, pulse)
				shown[pos] = true
	for pos: Vector2i in _highlights:
		if not shown.has(pos):
			(_highlights[pos] as Node3D).visible = false
	_overlay.chips = chips


# =============================================================================
# Viewport queries & picking
# =============================================================================

func get_tile_viewport_rect(pos: Vector2i) -> Rect2:
	if board == null or layout == null:
		return Rect2()
	var corners: Array[Vector3] = []
	if board.is_slot(pos):
		var o := slot_origin(pos) + Vector3(0.0, PAD_Y, layout.pad_cz)
		var h := layout.pad_half
		corners = [o + Vector3(-h.x, 0, -h.y), o + Vector3(h.x, 0, -h.y), o + Vector3(h.x, 0, h.y), o + Vector3(-h.x, 0, h.y)]
	elif board.tiles.has(pos):
		var p := tile_point(pos)
		var z0 := layout.lane_origin(maxi(board.get_lane_index(pos), 0)).z + layout.walk_back + 0.1
		var z1 := z0 - 0.1 + layout.front - layout.walk_back - 0.15
		var hx := layout.slot_w * 0.42
		corners = [Vector3(p.x - hx, p.y, z0), Vector3(p.x + hx, p.y, z0), Vector3(p.x + hx, p.y, z1),
			Vector3(p.x - hx, p.y, z1)]
	else:
		return Rect2()
	var rect := Rect2(_camera.unproject_position(corners[0]), Vector2.ZERO)
	for c in corners:
		rect = rect.expand(_camera.unproject_position(c))
	return rect


func get_tile_viewport_position(pos: Vector2i) -> Vector2:
	if board and board.is_slot(pos):
		return _camera.unproject_position(slot_origin(pos) + Vector3(0.0, PAD_Y, layout.pad_cz))
	if board and board.tiles.has(pos):
		var p := tile_point(pos)
		var z := layout.lane_origin(maxi(board.get_lane_index(pos), 0)).z + (layout.front + layout.walk_back) * 0.5
		return _camera.unproject_position(Vector3(p.x, p.y, z))
	return get_tile_viewport_rect(pos).get_center()


## Board cell (slot or path tile) under a viewport point, or null. In placement mode for
## cards that don't target guests, spirits never block the slot behind them.
func pick_target(viewport_pos: Vector2) -> Variant:
	if board == null or layout == null:
		return null
	var hit := _pick(viewport_pos, not _placement or _wants_guests())
	return hit.get("cell", null)


## Nearest pickable thing under the point: {"cell": Vector2i, "guest": GuestInstance,
## "stall": StallInstance, "relic": RelicInstance} (keys present when hit), or {}.
func _pick(viewport_pos: Vector2, with_guests: bool) -> Dictionary:
	var origin := _camera.project_ray_origin(viewport_pos)
	var dir := _camera.project_ray_normal(viewport_pos)
	var best := INF
	var out := {}
	if with_guests:
		for entity: StreetGuest in _guests.values():
			if entity.leaving or not entity.is_shown():
				continue
			var t := _ray_sphere(origin, dir, entity.head_world() + Vector3(0.0, -0.3, 0.0), 0.72 * entity.size())
			if t < best and entity.guest.current_tile:
				best = t
				out = {"cell": entity.guest.current_tile.position, "guest": entity.guest}
	for pos: Vector2i in _stalls:
		var t := _ray_box(origin, dir, AABB(slot_origin(pos) + Vector3(-STALL_BOX.x * 0.5, 0.0, -1.7), STALL_BOX))
		if t < best:
			best = t
			out = {"cell": pos, "stall": _stalls[pos]["instance"]}
	for pos: Vector2i in _relics:
		var t := _ray_box(origin, dir, AABB(slot_origin(pos) + Vector3(-0.8, 0.0, -0.7),
				Vector3(1.6, StreetModels.RELIC_HEIGHT, 1.4)))
		if t < best:
			best = t
			out = {"cell": pos, "relic": _relics[pos]["instance"]}
	var ground := _pick_ground(origin, dir)
	if not ground.is_empty() and float(ground["t"]) < best:
		out = {"cell": ground["cell"]}
	return out


## Terrace planes, top lane first: the back strip picks its slot column, the walkway its
## path tile.
func _pick_ground(origin: Vector3, dir: Vector3) -> Dictionary:
	if absf(dir.y) < 1e-5:
		return {}
	for lane in range(_lanes - 1, -1, -1):
		var o := layout.lane_origin(lane)
		for plane_y: float in [o.y, o.y + layout.walk_y]:
			var t := (plane_y - origin.y) / dir.y
			if t <= 0.0:
				continue
			var hit := origin + dir * t
			var lz := hit.z - o.z
			if lz < layout.back or lz > layout.front + 0.15:
				continue
			var col := roundi(hit.x / layout.slot_w + (layout.slots_per_lane - 1) * 0.5) + 1
			var slot_zone := lz < layout.walk_back
			if slot_zone and plane_y == o.y:
				var pos := board.get_slot_position(lane, col - 1) if col >= 1 and col <= board.slots_per_lane \
						else Vector2i(-1, -1)
				if board.is_slot(pos):
					return {"t": t, "cell": pos}
				return {}
			if not slot_zone and plane_y != o.y:
				var tile: Variant = _walkway_tile(lane, hit.x)
				return {"t": t, "cell": tile} if tile != null else {}
	return {}


## Path tile of `lane` whose walkway span contains world x (entry / exit included).
func _walkway_tile(lane: int, x: float) -> Variant:
	var best: Variant = null
	var best_d := INF
	for pos: Vector2i in board.tiles:
		if board.get_lane_index(pos) != lane:
			continue
		var d := absf(tile_point(pos).x - x)
		if d < best_d and d <= layout.slot_w * 0.55:
			best_d = d
			best = pos
	return best


func _wants_guests() -> bool:
	var spell := _placement_def as SpellDefinition
	return spell != null and spell.target_type == "guest"


static func _ray_sphere(origin: Vector3, dir: Vector3, centre: Vector3, radius: float) -> float:
	var oc := origin - centre
	var b := oc.dot(dir)
	var c := oc.length_squared() - radius * radius
	var disc := b * b - c
	if disc < 0.0:
		return INF
	var t := -b - sqrt(disc)
	return t if t > 0.0 else INF


static func _ray_box(origin: Vector3, dir: Vector3, box: AABB) -> float:
	var hit: Variant = box.intersects_ray(origin, dir)
	return origin.distance_to(hit) if hit is Vector3 else INF


# =============================================================================
# Input
# =============================================================================

func _unhandled_input(event: InputEvent) -> void:
	## Unhandled so clicks on the hand, HUD and overlays never reach the street.
	if board == null:
		return
	var motion := event as InputEventMouseMotion
	if motion:
		_update_mouse(motion.position)
		return
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	if mb.button_index == MOUSE_BUTTON_LEFT:
		if _placement:
			var target: Variant = pick_target(mb.position)
			if is_valid_placement_target(target):
				slot_clicked.emit(target)
				get_viewport().set_input_as_handled()
			return
		var hit := _pick(mb.position, true)
		if hit.has("guest"):
			EventBus.debug_show_guest.emit(hit["guest"])
		elif hit.has("stall"):
			EventBus.debug_show_stall.emit(hit["stall"])
		elif hit.has("relic"):
			EventBus.debug_show_relic.emit(hit["relic"])
		var cell: Variant = hit.get("cell", null)
		if cell is Vector2i and board.is_slot(cell):
			slot_clicked.emit(cell)
		if not hit.is_empty():
			get_viewport().set_input_as_handled()
	elif mb.button_index == MOUSE_BUTTON_RIGHT and not _placement:
		var hit := _pick(mb.position, true)
		if hit.has("guest"):
			EventBus.unit_preview_requested.emit((hit["guest"] as GuestInstance).definition)
		elif hit.has("stall"):
			var stall: StallInstance = hit["stall"]
			EventBus.tier_preview_requested.emit(stall.definition as StallDefinition, stall.current_tier)
		elif hit.has("relic"):
			EventBus.card_preview_requested.emit(CardInstance.new((hit["relic"] as RelicInstance).definition))
		else:
			return
		get_viewport().set_input_as_handled()


func _update_mouse(at: Vector2) -> void:
	var target: Variant = pick_target(at)
	if target != _mouse_target:
		_mouse_target = target
		hover_changed.emit(target)
	_hover_info = _pick(at, true) if not _placement else {}


## The mouse moved onto GUI (hand, HUD, an overlay): GUI eats the motion, so drop the
## street hover rather than leave a stale highlight / info box behind.
func _clear_hover() -> void:
	if _mouse_target != null:
		_mouse_target = null
		hover_changed.emit(null)
	_hover_info = null


## Hover info rows for the guest / stall / relic under the mouse. A stall no one has been
## served at yet gets a "New" row, only in a Night whose lineup has a skill that reads it
## (the stall_unserved condition).
func _info_rows(hit: Dictionary) -> Array:
	if hit.has("guest"):
		var guest: GuestInstance = hit["guest"]
		var parts: Array[String] = []
		for need: String in guest.initial_needs:
			var base: int = guest.initial_needs[need]
			parts.append("%s %d/%d" % [need.capitalize(), base - guest.get_remaining_need(need), base])
		parts.append(_coins_text(guest.get_effective_money()))
		var rows: Array = [[guest.definition.get_display_name(), "  ·  ".join(parts)]]
		rows.append_array(HanafudaCardAdapter.active_status_rows(guest))
		if not guest.entered_stalls.is_empty():
			rows.append([tr("UI_GUEST_VISITED"), _visited_text(guest)])
		return rows
	if hit.has("stall"):
		var stall: StallInstance = hit["stall"]
		var line: String
		if stall.get_operation_model() == "product":
			line = "Stock %d/%d" % [stall.current_stock, stall.get_restock_amount()]
			if stall.current_stock <= 0 and stall.restock_cooldown > 0:
				line += "  ·  restocks in %d" % stall.restock_cooldown
		else:
			line = "Guests %d/%d" % [stall.current_occupants.size(), stall.get_capacity()]
		var fee: int = stall.get_cost_to_guest()
		var fee_text: String = "Free" if fee == 0 else _coins_text(fee)
		line += "  ·  %d %s for %s" % [stall.get_fulfillment(), stall.get_need_type(), fee_text]
		var stall_rows: Array = [["%s  ·  Tier %d" % [stall.definition.get_display_name(), stall.current_tier], line]]
		if stall.is_unserved() and _night_lineup_has_skill_condition(StallUnservedCondition.TYPE):
			stall_rows.append([tr("UI_STALL_NEW"), tr("UI_STALL_NEW_LINE")])
		# every enhancement a Merge stacked here, copies folded (the eave shows at most 2 lanterns)
		stall_rows.append_array(HanafudaCardAdapter.enhancement_rows(stall.enhancements))
		stall_rows.append_array(HanafudaCardAdapter.active_status_rows(stall))
		return stall_rows
	if hit.has("relic"):
		var relic: RelicInstance = hit["relic"]
		var relic_line: String = relic.definition.get_description().replace("\n", " ")
		var countdown: String = HanafudaCardAdapter.countdown_text(relic)
		if not countdown.is_empty():
			relic_line += "  ·  " + countdown
		var relic_rows: Array = [[relic.definition.get_display_name(), relic_line]]
		relic_rows.append_array(_spot_rows(relic.board_position))
		return relic_rows
	if hit.get("cell") is Vector2i:
		return _spot_rows(hit["cell"])
	return []


## Whether a guest in this Night's lineup (BoardSystem.night_lineup, fixed for the whole
## Night so the row never flickers as guests arrive) has a skill with a condition of
## `condition_type`, read from the skills (GuestDefinition.has_skill_condition).
static func _night_lineup_has_skill_condition(condition_type: String) -> bool:
	return BoardSystem.night_lineup.any(
			func(def: GuestDefinition) -> bool: return def.has_skill_condition(condition_type))


## The stalls a guest has entered this Night, in entry order (GuestInstance.entered_stalls):
## each takes it only once (docs/glossary.md "Visited").
static func _visited_text(guest: GuestInstance) -> String:
	var names: Array[String] = []
	for stall: StallInstance in guest.entered_stalls:
		names.append(stall.definition.get_display_name())
	return ", ".join(names)


## Guest currency in player-facing text (docs/glossary.md): "1 coin", "3 coins".
static func _coins_text(amount: int) -> String:
	return "1 coin" if amount == 1 else "%d coins" % amount


func _update_info() -> void:
	var hit: Dictionary = _hover_info if _hover_info is Dictionary else {}
	if hit.is_empty() or (hit.has("guest") and not get_guest_entity(hit["guest"])):
		_overlay.hide_info()
		return
	var anchor := Vector3.INF
	if hit.has("guest"):
		anchor = get_guest_entity(hit["guest"]).head_world()
	elif hit.has("stall") or hit.has("relic"):
		anchor = slot_origin(hit["cell"]) + Vector3(0.0, 2.6, 0.0)
	elif hit.get("cell") is Vector2i and _slot_marks.has(hit["cell"]):
		anchor = slot_origin(hit["cell"]) + Vector3(0.0, 1.2, layout.pad_cz)
	if anchor == Vector3.INF:
		_overlay.hide_info()
		return
	_overlay.show_info(anchor, _info_rows(hit))


func get_hover_info_rows() -> Array:
	return _overlay.info_rows()


# =============================================================================
# Frame
# =============================================================================

func _process(delta: float) -> void:
	if layout == null:
		return
	var dt := minf(delta, 0.1)
	clock += dt
	midnight = move_toward(midnight, midnight_target, dt * MIDNIGHT_EASE)
	if (_mouse_target != null or _hover_info != null) and get_viewport().gui_get_hovered_control() != null:
		_clear_hover()
	_render_frame(dt)


func _render_frame(dt: float) -> void:
	var flick := 1.0 + 0.05 * sin(clock * 7.3) + 0.03 * sin(clock * 13.1 + 1.0)
	var hover: Variant = _hover_cell()
	var hover_pad: bool = hover is Vector2i and board.is_slot(hover) and not _stalls.has(hover) \
			and not _relics.has(hover) and (not _placement or _targets.has(hover))
	_hover_amount = lerpf(_hover_amount, 1.0 if hover_pad else 0.0, 1.0 - exp(-dt * HOVER_EASE)) if dt > 0.0 \
			else _hover_amount
	_rig.apply(_camera)
	_update_sky()
	_mats.broadcast("midnight_blend", midnight)
	_mats.broadcast("anim_time", clock)
	_kit.broadcast("midnight_blend", midnight)
	_kit.broadcast("anim_time", clock)

	var pools := PackedVector4Array()
	pools.resize(24)
	pools.fill(Vector4(0.0, -1000.0, 0.0, 0.0))
	var refl := PackedVector4Array()
	var refl_cols := PackedVector3Array()
	refl.resize(12)
	refl_cols.resize(12)
	refl.fill(Vector4.ZERO)
	refl_cols.fill(Vector3.ZERO)
	var lit_lanterns: Array = []
	var n_pool := 0
	var n_refl := 0
	for entry: Dictionary in _stalls.values():
		var visual: StreetStall = entry["visual"]
		lit_lanterns.append_array(visual.update(clock, midnight, flick))
		var spill: Array = visual.spill(midnight, flick)
		var o := visual.root.position
		if n_pool < 24:
			pools[n_pool] = Vector4(o.x, o.y, o.z, spill[1])
			n_pool += 1
		if visual.lane == 0 and n_refl < 8:
			refl[n_refl] = Vector4(o.x, spill[1] * 1.1, 0.75, 3.4)
			refl_cols[n_refl] = spill[0]
			n_refl += 1
		var steam: StreetFX = entry["steam"]
		if steam:
			steam.update_steam(clock, visual.steam_anchors, visual.levels["steam"], true)
	for entry: Dictionary in _relics.values():
		var node: Node3D = entry["node"]
		var lamp := node.position + StreetModels.RELIC_LIGHT
		var col: Vector3 = StreetStall.light("lantern_exotic", midnight)
		StreetLights.set_color(entry["light"], col * (0.8 * flick * StreetStall.light("stall_light", midnight)))
		lit_lanterns.append([lamp, Color(col.x, col.y, col.z)])

	_kit.update_lights(flick, StreetStall.light("stall_light", midnight))
	for i in 2:
		refl[8 + i] = Vector4(_kit.entry_lights[i].x, 0.3 * flick, 0.35, 2.6)
		refl_cols[8 + i] = StreetKit.ENTRY_LIGHT
	if _lanes == 1:
		refl[10] = Vector4(_kit.exit_lights[0][0].x, 0.3, 0.6, 2.6)
		refl_cols[10] = StreetKit.GLOW_LIGHT
	else:
		refl[11] = Vector4(_kit.stair_lights[0].x, 0.22 * flick, 0.35, 2.2)
		refl_cols[11] = StreetKit.TORO_LIGHT

	var shadows := PackedVector4Array()
	shadows.resize(16)
	shadows.fill(Vector4.ZERO)
	var spirits: Array = []
	var guest_points := PackedVector3Array()
	var n_shadow := 0
	for entity: StreetGuest in _guests.values():
		if not is_instance_valid(entity.node):
			continue
		entity.update(clock)
		if not entity.is_shown():
			continue
		if not entity.is_beast:
			spirits.append(entity.spirit)  # spirit sparkles and hem motes (a beast is no spirit)
		if not entity.leaving:
			guest_points.append(entity.spirit.root_world)
		if n_shadow < 16:
			var root: Vector3 = entity.spirit.root_world
			shadows[n_shadow] = Vector4(root.x + 0.06, entity.pos.y, root.z + 0.06, 0.5 * entity.fade * entity.size())
			n_shadow += 1

	for entry: Dictionary in _stalls.values():
		for figure: StreetImp in entry.get("imps", []):
			figure.update(clock, guest_points)

	var terrain := _kit.terrain
	terrain.set_shader_parameter("pools", pools)
	terrain.set_shader_parameter("shadows", shadows)
	var hover_vec := Vector4(0.0, -1000.0, 0.0, 0.0)
	if hover_pad:
		var o := slot_origin(hover)
		hover_vec = Vector4(o.x, o.y, o.z + layout.pad_cz, _hover_amount)
	terrain.set_shader_parameter("hover_pad", hover_vec)
	var locked := _lanes < StreetLayout.LANE_COUNT
	terrain.set_shader_parameter("mist_z", layout.wall_z(_lanes - 1) - 0.02 if locked else -1000.0)
	var lip_z := layout.lane_origin(_lanes - 1).z + layout.back + layout.overhang + 0.06
	terrain.set_shader_parameter("mist_lip_z", lip_z if locked else -1000.0)
	terrain.set_shader_parameter("mist_y", layout.lane_origin(_lanes).y - 0.36 if locked else 1000.0)
	terrain.set_shader_parameter("mist_amount", LOCKED_MIST if locked else 0.0)
	_kit.river.set_shader_parameter("refl", refl)
	_kit.river.set_shader_parameter("refl_cols", refl_cols)

	_fx.update_steam(clock, [] as Array[Vector3], 0.0, false)
	_fx.update_particles({
		"t": clock, "midnight": midnight, "camera": _camera, "lanterns": lit_lanterns,
		"tofu_shown": false, "tofu_x": 0.0, "tofu_hot": 0.0, "spirits": spirits,
	})
	_update_highlights()
	_update_info()


func _update_sky() -> void:
	var size := get_viewport().get_visible_rect().size
	var basis := _camera.global_transform.basis
	var el := asin(clampf(basis.z.y, -1.0, 1.0))
	var tan_half := tan(deg_to_rad(_camera.fov) * 0.5)
	_sky.set_shader_parameter("anim_time", clock)
	_sky.set_shader_parameter("midnight_blend", midnight)
	_sky.set_shader_parameter("horizon", clampf(0.5 + tan(el) / tan_half * 0.5, -0.5, 1.5))
	_sky.set_shader_parameter("azim", 0.0)
	_sky.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	_sky.set_shader_parameter("cam_right", basis.x)
	_sky.set_shader_parameter("cam_up", basis.y)
	_sky.set_shader_parameter("cam_fwd", -basis.z)
	_sky.set_shader_parameter("tan_half_fov", tan_half)

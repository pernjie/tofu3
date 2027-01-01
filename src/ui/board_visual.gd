class_name BoardVisual
extends BoardView

## 2D BoardView: flat grid of TILE_SIZE squares drawn on a Node2D canvas, with
## Node2D guest/stall/relic entities. All pixel math for the board lives here.
##
## Board y grows up the hillside (Board), screen y grows down, so rows are
## flipped: each lane draws as its slot row above its walkway row, Lane 1 at
## the bottom, on a terrace band.

const TILE_SIZE := 144
## Gap between guests sharing a path tile or a stall (centre to centre), px.
const SLOT_SPACING := 32.0
## Widest a crowd may spread at full spacing (centre to centre, each axis):
## 128 px, 5 guests per row/column, every slot SLOT_SPACING / 4 inside the tile.
## Larger crowds split the tile into equal cells instead, with tokens shrunk to
## fill one cell each (slot_scale), so whole tokens stay inside the tile.
const SLOT_SPAN := TILE_SIZE - SLOT_SPACING / 2.0
const AURA_PASSIVE_FILL := Color(0.4, 0.2, 0.6, 0.15)
const AURA_PASSIVE_BORDER := Color(0.5, 0.3, 0.7, 0.3)
const AURA_SELECTED_FILL := Color(0.4, 0.2, 0.6, 0.4)
const AURA_SELECTED_BORDER := Color(0.6, 0.3, 0.8, 0.7)
const TERRACE_FILL := Color(0.16, 0.15, 0.22)
const TERRACE_WALL := Color(0.32, 0.29, 0.38)
const ENTRY_FILL := Color(0.22, 0.32, 0.36)
const EXIT_FILL := Color(0.38, 0.33, 0.22)
## Slot marks (show_slot_marks): a good spot (buff) in vermilion-gold, a bad one (debuff)
## in ash, drawn as an inset border so the placement fill stays readable.
const GOOD_SPOT_BORDER := Color(0.96, 0.55, 0.22)
const BAD_SPOT_BORDER := Color(0.55, 0.55, 0.6)
const SPOT_INSET := 8.0

var board: Board
var stall_slots: Array[Vector2i] = []
var placement_mode: bool = false
var occupied_slots: Dictionary = {}  # Vector2i -> bool
var selected_card_def: CardDefinition = null
var _placement_targets: Dictionary = {}  # Vector2i -> true (GameSession.get_targets)
var aura_system: AuraSystem = null
var _selected_aura_source: BaseInstance = null
var _selected_aura_tiles: Dictionary = {}  # Vector2i -> true
var slot_marks: Dictionary = {}  # Vector2i -> Array[StatusEffectDefinition] (show_slot_marks)

## Everything 2D hangs off this; its position frames the board in the viewport.
@onready var canvas: Node2D = $Canvas
@onready var stall_container: Node2D = $Canvas/StallContainer
@onready var guest_container: Node2D = $Canvas/GuestContainer

var guest_scene: PackedScene = preload("res://src/entities/guest/guest.tscn")
var stall_scene: PackedScene = preload("res://src/entities/stall/stall.tscn")
var relic_scene: PackedScene = preload("res://src/entities/relic/relic.tscn")

var guest_entities: Dictionary = {}  # instance_id -> GuestEntity
var stall_entities: Dictionary = {}  # Vector2i -> StallEntity
var relic_entities: Dictionary = {}  # Vector2i -> RelicEntity


func _ready() -> void:
	canvas.draw.connect(_draw_board)
	get_viewport().size_changed.connect(fit_to_viewport)


# =============================================================================
# Lifecycle
# =============================================================================

func setup(p_board: Board, p_aura_system: AuraSystem) -> void:
	board = p_board
	stall_slots = board.get_valid_stall_positions()
	occupied_slots.clear()
	slot_marks.clear()
	_set_aura_system(p_aura_system)
	canvas.queue_redraw()


func fit_to_viewport() -> void:
	## Centre the board's bounding box (path tiles and stall slots) on screen,
	## shrinking it only if it would not fit (e.g. 3 open lanes).
	if not board:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var bounds := _board_canvas_rect()
	var fit := minf(1.0, minf(viewport_size.x / bounds.size.x, viewport_size.y / bounds.size.y))
	canvas.scale = Vector2(fit, fit)
	canvas.position = (viewport_size - bounds.size * fit) / 2 - bounds.position * fit


func _board_canvas_rect() -> Rect2:
	## Canvas-space rect covering every path tile and placement slot.
	var bounds := Rect2()
	var first := true
	for pos in board.get_all_path_positions() + stall_slots:
		var rect := Rect2(tile_origin(pos), Vector2(TILE_SIZE, TILE_SIZE))
		bounds = rect if first else bounds.merge(rect)
		first = false
	return bounds


func _set_aura_system(system: AuraSystem) -> void:
	if aura_system and aura_system.aura_tiles_changed.is_connected(canvas.queue_redraw):
		aura_system.aura_tiles_changed.disconnect(canvas.queue_redraw)
	aura_system = system
	if aura_system:
		aura_system.aura_tiles_changed.connect(canvas.queue_redraw)


# =============================================================================
# Entities
# =============================================================================

func add_guest(guest: GuestInstance) -> void:
	var entity = guest_scene.instantiate() as GuestEntity
	entity.board_view = self
	guest_container.add_child(entity)
	entity.setup(guest)
	if guest.current_tile:
		var pos := tile_origin(guest.current_tile.position) + tile_center_offset()
		entity.set_position_immediate(pos)
		entity.update_last_path_position(pos)
	guest_entities[guest.instance_id] = entity


func remove_guest(guest: GuestInstance) -> void:
	if guest.instance_id in guest_entities:
		var entity = guest_entities[guest.instance_id]
		entity.queue_free()
		guest_entities.erase(guest.instance_id)


func add_stall(stall: StallInstance, pos: Vector2i) -> void:
	var entity = stall_scene.instantiate() as StallEntity
	entity.board_view = self
	stall_container.add_child(entity)
	entity.setup(stall, tile_origin(pos) + tile_center_offset())
	stall_entities[pos] = entity
	occupied_slots[pos] = true
	canvas.queue_redraw()  # Redraw to update slot colors


func add_relic(relic: RelicInstance, pos: Vector2i) -> void:
	var entity = relic_scene.instantiate() as RelicEntity
	entity.board_view = self
	stall_container.add_child(entity)
	entity.setup(relic, tile_origin(pos) + tile_center_offset())
	relic_entities[pos] = entity
	occupied_slots[pos] = true
	canvas.queue_redraw()


func refresh(target: BaseInstance) -> void:
	var entity = _entity_for(target)
	if entity:
		entity.refresh()


func refresh_stall_labels(stall: StallInstance) -> void:
	var entity := get_stall_entity(stall.board_position)
	if entity:
		entity.update_labels()


func get_guest_entity(guest: GuestInstance) -> GuestEntity:
	return guest_entities.get(guest.instance_id, null)


func get_stall_entity(pos: Vector2i) -> StallEntity:
	return stall_entities.get(pos, null)


func get_relic_entity(pos: Vector2i) -> RelicEntity:
	return relic_entities.get(pos, null)


func _entity_for(target: BaseInstance) -> Node2D:
	if target is GuestInstance:
		return get_guest_entity(target)
	if target is StallInstance:
		return get_stall_entity(target.board_position)
	if target is RelicInstance:
		return get_relic_entity(target.board_position)
	return null


func _queue(anim: QueuedAnimation) -> void:
	if anim:
		AnimationCoordinator.queue(anim)


# =============================================================================
# Guest motion
# =============================================================================

func queue_guest_spawn(guest: GuestInstance, slot: GuestSlot) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_spawn_animation(slot_position(slot), slot_scale(slot)))


func queue_guest_move(guest: GuestInstance, slot: GuestSlot) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		var pos := slot_position(slot)
		entity.update_last_path_position(pos)
		_queue(entity.create_move_animation(pos, slot_scale(slot)))


func queue_guest_enter_stall(guest: GuestInstance, slot: GuestSlot) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_enter_stall_animation(slot_position(slot), slot_scale(slot)))


func queue_guest_reposition(guest: GuestInstance, slot: GuestSlot) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_reposition_animation(slot_position(slot), slot_scale(slot)))


func queue_guest_ascend(guest: GuestInstance) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_ascend_animation())


func queue_guest_descend(guest: GuestInstance) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_descend_animation())


func queue_guest_banish(guest: GuestInstance) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_banish_animation())


# =============================================================================
# Guest / stall feedback
# =============================================================================

func queue_need_fulfilled(guest: GuestInstance, amount: int, need_type: String) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_need_fulfilled_animation(amount, need_type))


func queue_guest_form_changed(_guest: GuestInstance, _form: String) -> void:
	pass  # the 2D board has one look per guest


func queue_need_transformed(guest: GuestInstance, from_type: String, to_type: String) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(_floating_text(entity, "%s -> %s!" % [from_type.capitalize(), to_type.capitalize()],
				Color.ORANGE_RED))


func queue_need_changed(guest: GuestInstance, need_type: String, delta: int) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(_floating_text(entity, "%+d %s need" % [delta, need_type.capitalize()], Color.ORANGE_RED))


func queue_serve_bonus(guest: GuestInstance, amount: int) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(_floating_text(entity, "%+d" % amount, Color.GOLD))


func queue_service_blocked(guest: GuestInstance) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_service_blocked_animation())


func queue_entry_blocked(guest: GuestInstance) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_entry_blocked_animation())


func queue_banish_blocked(guest: GuestInstance) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_banish_blocked_animation())


func queue_service_tick(guest: GuestInstance, turns_remaining: int) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_service_tick_animation(turns_remaining))


func queue_wait_tick(guest: GuestInstance, turns_remaining: int) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_wait_tick_animation(turns_remaining))


func queue_stall_restocked(stall: StallInstance) -> void:
	var entity := get_stall_entity(stall.board_position)
	if entity:
		_queue(entity.create_restock_animation())


func queue_stall_need_type_changed(stall: StallInstance, old_type: String, new_type: String) -> void:
	var entity := get_stall_entity(stall.board_position)
	if entity:
		_queue(_floating_text(entity, "%s -> %s!" % [old_type.capitalize(), new_type.capitalize()],
				Color.MEDIUM_PURPLE))


func _floating_text(entity: Node2D, text: String, color: Color) -> FloatingTextAnimation:
	var anim := FloatingTextAnimation.new()
	anim.target = entity
	anim.text = text
	anim.color = color
	return anim


# =============================================================================
# Status effects
# =============================================================================

func _show_status_applied(target: BaseInstance, status_def: StatusEffectDefinition, stacks: int) -> void:
	var entity = _entity_for(target)
	if entity:
		_queue(entity.create_status_applied_animation(status_def, stacks))


func _show_status_removed(target: BaseInstance, status_def: StatusEffectDefinition) -> void:
	var entity = _entity_for(target)
	if entity:
		_queue(entity.create_status_removed_animation(status_def))


func _show_status_stacks_changed(target: BaseInstance, status_def: StatusEffectDefinition, delta: int) -> void:
	var entity = _entity_for(target)
	if entity:
		_queue(entity.create_status_stacks_changed_animation(status_def, delta))


func _show_status_blocked(target: BaseInstance, status_def: StatusEffectDefinition) -> void:
	# Only guests show a "blocked" popup.
	if target is GuestInstance:
		var entity := get_guest_entity(target)
		if entity:
			_queue(entity.create_status_blocked_animation(status_def))


# =============================================================================
# Coordinates & slot layout (2D pixels, relative to the canvas)
# =============================================================================

static func tile_origin(pos: Vector2i) -> Vector2:
	## Top-left of a board cell on the canvas (board y is flipped: up the hill
	## is up the screen).
	return Vector2(pos.x, -pos.y) * TILE_SIZE


static func canvas_to_board(canvas_pos: Vector2) -> Vector2i:
	## Board cell under a canvas position (inverse of tile_origin).
	return Vector2i(floori(canvas_pos.x / TILE_SIZE), -floori(canvas_pos.y / TILE_SIZE))


static func tile_center_offset() -> Vector2:
	return Vector2(TILE_SIZE / 2, TILE_SIZE / 2)


static func slot_position(slot: GuestSlot) -> Vector2:
	## Canvas position of a guest slot (see slot_offsets); non-occupants and
	## out-of-range indices stand at the tile centre.
	var offsets := slot_offsets(slot.anchor, slot.count)
	var offset := tile_center_offset()
	if slot.index >= 0 and slot.index < offsets.size():
		offset = offsets[slot.index]
	return tile_origin(slot.tile) + offset


static func slot_scale(slot: GuestSlot) -> float:
	## Token scale for a guest in this slot: 1.0 unless its crowd had to be
	## packed tighter than SLOT_SPACING to fit the tile (see slot_offsets).
	if slot.index < 0 or slot.count <= 1:
		return 1.0
	return slot_spacing(slot.anchor, slot.count) / SLOT_SPACING


static func slot_offsets(anchor: GuestSlot.Anchor, count: int) -> Array[Vector2]:
	## Offsets within a tile for `count` guests sharing it, one rule for path
	## tiles and stalls: centred rows (slot_rows) slot_spacing apart.
	var slots: Array[Vector2] = []
	if count <= 0:
		return slots
	var rows := slot_rows(anchor, count)
	var spacing := _rows_spacing(rows)
	var start_y := (TILE_SIZE - (rows.size() - 1) * spacing) / 2.0
	for row_idx in rows.size():
		var start_x := (TILE_SIZE - (rows[row_idx] - 1) * spacing) / 2.0
		var y := start_y + row_idx * spacing
		for col in rows[row_idx]:
			slots.append(Vector2(start_x + col * spacing, y))
	return slots


static func slot_rows(anchor: GuestSlot.Anchor, count: int) -> Array[int]:
	## Guests per row, top to bottom. Stalls queue in one row while it fits at
	## full spacing; path tiles, and stalls past that, use the near-square grid.
	if anchor == GuestSlot.Anchor.STALL and _span(count) <= SLOT_SPAN:
		return [count] as Array[int]
	return _grid_rows(count)


static func slot_spacing(anchor: GuestSlot.Anchor, count: int) -> float:
	## Distance between neighbouring slot centres (see _rows_spacing).
	return _rows_spacing(slot_rows(anchor, count))


static func _rows_spacing(rows: Array[int]) -> float:
	## SLOT_SPACING while the longest line (the widest row, or the column of
	## rows) spans at most SLOT_SPAN. Past that, each guest of that line gets an
	## equal TILE_SIZE / line cell: a token is SLOT_SPACING wide at full size
	## (GuestEntity.SPRITE_SIZE), so at slot_scale it fills its cell exactly and
	## the whole crowd's tokens fit inside the tile.
	var line := rows.size()
	for guests_in_row in rows:
		line = maxi(line, guests_in_row)
	if _span(line) <= SLOT_SPAN:
		return SLOT_SPACING
	return TILE_SIZE / float(line)


static func _span(guests_in_line: int) -> float:
	## Width of a line of guests at full spacing (centre to centre).
	return maxi(guests_in_line - 1, 0) * SLOT_SPACING


static func _grid_rows(count: int) -> Array[int]:
	## ceil(sqrt(count)) rows, spread evenly, extras going to the middle rows.
	var num_rows := ceili(sqrt(float(count)))
	var rows: Array[int] = []
	rows.resize(num_rows)
	rows.fill(count / num_rows)

	var middle := num_rows / 2
	for i in count % num_rows:
		var offset := (i + 1) / 2
		var target_row: int
		if i % 2 == 0:
			target_row = mini(middle + offset, num_rows - 1)
		else:
			target_row = maxi(middle - offset, 0)
		rows[target_row] += 1

	return rows


func get_tile_viewport_rect(pos: Vector2i) -> Rect2:
	return canvas.get_global_transform_with_canvas() * Rect2(tile_origin(pos), Vector2(TILE_SIZE, TILE_SIZE))


# =============================================================================
# Placement & aura highlighting
# =============================================================================

func set_placement_mode(enabled: bool, card_def: CardDefinition = null, targets: Array = []) -> void:
	placement_mode = enabled
	selected_card_def = card_def
	_placement_targets.clear()
	for target: Variant in targets:
		if target is Vector2i:
			_placement_targets[target] = true
	canvas.queue_redraw()


func is_placement_active() -> bool:
	return placement_mode


func select_aura_source(source: BaseInstance) -> void:
	## Highlight aura range for a specific source entity.
	_selected_aura_source = source
	if aura_system:
		_selected_aura_tiles = aura_system.get_aura_tiles_for(source)
	canvas.queue_redraw()


func clear_aura_selection() -> void:
	## Clear the aura source selection highlight.
	if _selected_aura_source == null:
		return
	_selected_aura_source = null
	_selected_aura_tiles.clear()
	canvas.queue_redraw()


func get_selected_aura_source() -> BaseInstance:
	return _selected_aura_source


func _is_valid_placement(slot_pos: Vector2i) -> bool:
	## A placement slot the selected card may target (rules live in GameSession).
	return placement_mode and _placement_targets.has(slot_pos)


func _is_valid_spell_path_tile(pos: Vector2i) -> bool:
	## A path tile the selected spell may target.
	return placement_mode and _placement_targets.has(pos)


func pick_target(viewport_pos: Vector2) -> Variant:
	var pos := canvas_to_board(canvas.to_local(viewport_pos))
	if pos in stall_slots or (board and board.tiles.has(pos)):
		return pos
	return null


# =============================================================================
# Drawing & input
# =============================================================================

func show_slot_marks(marks: Dictionary) -> void:
	slot_marks = marks
	canvas.queue_redraw()


func show_imps(_stall: StallInstance, _imps: Array[ImpDefinition]) -> void:
	## The 2D board draws no Imp figure: an Imp shows as its stall's status row.
	pass


static func _spot_color(status_def: StatusEffectDefinition) -> Color:
	return GOOD_SPOT_BORDER if status_def.effect_type == "buff" else BAD_SPOT_BORDER


func _draw_aura_tiles() -> void:
	if not aura_system:
		return

	var all_tiles = aura_system.get_all_aura_tiles()

	# Draw passive aura tiles (skip any that are in the selected set)
	for pos in all_tiles:
		if _selected_aura_tiles.has(pos):
			continue
		var rect = Rect2(tile_origin(pos), Vector2(TILE_SIZE, TILE_SIZE))
		canvas.draw_rect(rect, AURA_PASSIVE_FILL)
		canvas.draw_rect(rect, AURA_PASSIVE_BORDER, false, 2.0)

	# Draw selected aura tiles (prominent)
	for pos in _selected_aura_tiles:
		var rect = Rect2(tile_origin(pos), Vector2(TILE_SIZE, TILE_SIZE))
		canvas.draw_rect(rect, AURA_SELECTED_FILL)
		canvas.draw_rect(rect, AURA_SELECTED_BORDER, false, 2.0)


func _draw_board() -> void:
	## Connected to canvas.draw: draws beneath the entity containers.
	if not board:
		return

	_draw_terraces()

	# Draw path tiles (entry and exit tinted)
	var route := board.get_all_path_positions()
	for pos in route:
		var rect = Rect2(tile_origin(pos), Vector2(TILE_SIZE, TILE_SIZE))
		if _is_valid_spell_path_tile(pos):
			canvas.draw_rect(rect, Color.DARK_GREEN)
			canvas.draw_rect(rect, Color.GREEN, false, 2.0)
		else:
			var fill := Color.DIM_GRAY
			if pos == route[0]:
				fill = ENTRY_FILL
			elif pos == route[-1]:
				fill = EXIT_FILL
			canvas.draw_rect(rect, fill)
			canvas.draw_rect(rect, Color.GRAY, false, 2.0)

	# Draw stall slots
	for slot_pos in stall_slots:
		var rect = Rect2(tile_origin(slot_pos), Vector2(TILE_SIZE, TILE_SIZE))

		var is_occupied = occupied_slots.get(slot_pos, false)
		var is_valid = _is_valid_placement(slot_pos)
		var fill_color: Color
		var border_color: Color

		if placement_mode and is_valid:
			if is_occupied:
				# Upgradeable stall - blue highlight
				fill_color = Color(0.2, 0.3, 0.5, 0.5)
				border_color = Color.DODGER_BLUE
			else:
				# Empty valid slot - green highlight
				fill_color = Color.DARK_GREEN
				border_color = Color.GREEN
		elif is_occupied:
			fill_color = Color(0.3, 0.3, 0.3, 0.3)
			border_color = Color.DARK_GRAY
		else:
			fill_color = Color(0.2, 0.3, 0.2, 0.5)
			border_color = Color.DARK_GREEN

		canvas.draw_rect(rect, fill_color)
		canvas.draw_rect(rect, border_color, false, 2.0)
		for status_def: StatusEffectDefinition in slot_marks.get(slot_pos, []):
			canvas.draw_rect(rect.grow(-SPOT_INSET), _spot_color(status_def), false, 4.0)

	# Aura range overlay
	_draw_aura_tiles()


func _draw_terraces() -> void:
	## One band per open lane (its slot row over its walkway row, entry to exit
	## columns), topped by a retaining-wall line. Lanes never touch: the bands
	## make the lane boundaries read at a glance.
	for lane in board.lanes:
		var top_left := tile_origin(Vector2i(0, lane.slot_positions[0].y))
		var size := Vector2(board.slots_per_lane + 2, 2) * TILE_SIZE
		canvas.draw_rect(Rect2(top_left, size), TERRACE_FILL)
		canvas.draw_line(top_left, top_left + Vector2(size.x, 0), TERRACE_WALL, 4.0)


func _unhandled_input(event: InputEvent) -> void:
	## Unhandled (not _input) so clicks on GUI drawn over the board (hand cards,
	## overlays, HUD) never fall through to the stall slot underneath.
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			# Convert global position to canvas-local, accounting for board framing
			var tile_pos := canvas_to_board(canvas.to_local(event.global_position))

			# In placement mode: allow clicking valid stall slots or valid path tiles (for spells)
			# Without placement mode: allow clicking any stall slot (for aura selection)
			if placement_mode:
				if tile_pos in stall_slots and _is_valid_placement(tile_pos):
					slot_clicked.emit(tile_pos)
				elif board and board.tiles.has(tile_pos) and _is_valid_spell_path_tile(tile_pos):
					slot_clicked.emit(tile_pos)
			elif tile_pos in stall_slots:
				slot_clicked.emit(tile_pos)

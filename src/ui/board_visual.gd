class_name BoardVisual
extends BoardView

## 2D BoardView: flat grid of TILE_SIZE squares drawn on a Node2D canvas, with
## Node2D guest/stall/relic entities. All pixel math for the board lives here.
##
## Board y grows up the hillside (Board), screen y grows down, so rows are
## flipped: each lane draws as its slot row above its walkway row, Lane 1 at
## the bottom, on a terrace band.

const TILE_SIZE := 144
## Gap between guests sharing a path tile (grid) or a stall (one row), px.
const PATH_SLOT_SPACING := 32.0
const STALL_SLOT_SPACING := 32.0
const AURA_PASSIVE_FILL := Color(0.4, 0.2, 0.6, 0.15)
const AURA_PASSIVE_BORDER := Color(0.5, 0.3, 0.7, 0.3)
const AURA_SELECTED_FILL := Color(0.4, 0.2, 0.6, 0.4)
const AURA_SELECTED_BORDER := Color(0.6, 0.3, 0.8, 0.7)
const TERRACE_FILL := Color(0.16, 0.15, 0.22)
const TERRACE_WALL := Color(0.32, 0.29, 0.38)
const ENTRY_FILL := Color(0.22, 0.32, 0.36)
const EXIT_FILL := Color(0.38, 0.33, 0.22)

var board: Board
var stall_slots: Array[Vector2i] = []
var placement_mode: bool = false
var occupied_slots: Dictionary = {}  # Vector2i -> bool
var selected_card_def: CardDefinition = null  # For placement validation
var aura_system: AuraSystem = null
var _selected_aura_source: BaseInstance = null
var _selected_aura_tiles: Dictionary = {}  # Vector2i -> true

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
		_queue(entity.create_spawn_animation(slot_position(slot)))


func queue_guest_move(guest: GuestInstance, slot: GuestSlot) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		var pos := slot_position(slot)
		entity.update_last_path_position(pos)
		_queue(entity.create_move_animation(pos))


func queue_guest_enter_stall(guest: GuestInstance, slot: GuestSlot) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_enter_stall_animation(slot_position(slot)))


func queue_guest_reposition(guest: GuestInstance, slot: GuestSlot) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(entity.create_reposition_animation(slot_position(slot)))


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


func queue_need_transformed(guest: GuestInstance, from_type: String, to_type: String) -> void:
	var entity := get_guest_entity(guest)
	if entity:
		_queue(_floating_text(entity, "%s -> %s!" % [from_type.capitalize(), to_type.capitalize()],
				Color.ORANGE_RED))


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

func queue_status_applied(target: BaseInstance, status_def: StatusEffectDefinition, stacks: int) -> void:
	var entity = _entity_for(target)
	if entity:
		_queue(entity.create_status_applied_animation(status_def, stacks))


func queue_status_removed(target: BaseInstance, status_def: StatusEffectDefinition) -> void:
	var entity = _entity_for(target)
	if entity:
		_queue(entity.create_status_removed_animation(status_def))


func queue_status_stacks_changed(target: BaseInstance, status_def: StatusEffectDefinition, delta: int) -> void:
	var entity = _entity_for(target)
	if entity:
		_queue(entity.create_status_stacks_changed_animation(status_def, delta))


func queue_status_blocked(target: BaseInstance, status_def: StatusEffectDefinition) -> void:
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
	## Canvas position of a guest slot: a grid on path tiles, a row in stalls.
	var offsets: Array[Vector2]
	if slot.anchor == GuestSlot.Anchor.STALL:
		offsets = stall_slot_offsets(slot.count)
	else:
		offsets = path_slot_offsets(slot.count)
	var offset := tile_center_offset()
	if slot.index >= 0 and slot.index < offsets.size():
		offset = offsets[slot.index]
	return tile_origin(slot.tile) + offset


static func path_slot_offsets(count: int) -> Array[Vector2]:
	## Offsets within a tile for `count` guests: centred rows, middle rows fuller.
	if count == 0:
		return []
	if count == 1:
		return [tile_center_offset()]

	var slots: Array[Vector2] = []
	var rows = _get_row_distribution(count)
	var num_rows = rows.size()
	var total_height = (num_rows - 1) * PATH_SLOT_SPACING
	var start_y = (TILE_SIZE - total_height) / 2.0

	for row_idx in num_rows:
		var guests_in_row = rows[row_idx]
		var row_width = (guests_in_row - 1) * PATH_SLOT_SPACING
		var start_x = (TILE_SIZE - row_width) / 2.0
		var y = start_y + row_idx * PATH_SLOT_SPACING

		for col in guests_in_row:
			var x = start_x + col * PATH_SLOT_SPACING
			slots.append(Vector2(x, y))

	return slots


static func stall_slot_offsets(count: int) -> Array[Vector2]:
	## Offsets within a stall tile for `count` occupants: one centred row.
	if count == 0:
		return []
	if count == 1:
		return [tile_center_offset()]

	var slots: Array[Vector2] = []
	var row_width = (count - 1) * STALL_SLOT_SPACING
	var start_x = (TILE_SIZE - row_width) / 2.0
	var y = TILE_SIZE / 2.0

	for i in count:
		slots.append(Vector2(start_x + i * STALL_SLOT_SPACING, y))

	return slots


static func _get_row_distribution(count: int) -> Array[int]:
	var num_rows = ceili(sqrt(float(count)))
	var rows: Array[int] = []
	rows.resize(num_rows)

	var base_per_row = count / num_rows
	var extras = count % num_rows

	for i in num_rows:
		rows[i] = base_per_row

	var middle = num_rows / 2
	for i in extras:
		var offset = (i + 1) / 2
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

func set_placement_mode(enabled: bool, card_def: CardDefinition = null) -> void:
	placement_mode = enabled
	selected_card_def = card_def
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
	## Check if a stall slot is valid for the currently selected card.
	## Spells: depends on target_type (stall slots handle "stall" and "tile" targets).
	## Relics: valid only on empty slots (no stall, no relic).
	## Stalls: valid on empty slots OR same-type stall that can upgrade.
	if not placement_mode or not selected_card_def:
		return false

	var is_occupied = occupied_slots.get(slot_pos, false)

	if selected_card_def is SpellDefinition:
		var spell_def := selected_card_def as SpellDefinition
		match spell_def.target_type:
			"stall":
				if not is_occupied:
					return false
				var stall = BoardSystem.get_stall_at(slot_pos)
				return stall != null and spell_def.is_valid_stall_target(stall)
			"tile":
				return _check_spell_tile_filter(spell_def, slot_pos)
			"guest":
				return _has_valid_guest_at(spell_def, slot_pos)
			_:
				return false

	if selected_card_def is RelicDefinition:
		# Relics can only go on empty slots
		return not is_occupied

	# Stall placement
	if not is_occupied:
		return true  # Empty slot is always valid

	# Check if occupied by same type stall and upgradeable
	var stall_entity = stall_entities.get(slot_pos)
	if stall_entity and stall_entity.instance:
		var stall_def = selected_card_def as StallDefinition
		if stall_def and stall_entity.instance.definition.id == stall_def.id and stall_entity.instance.can_upgrade():
			return true

	return false


func _is_spell_targeting_tiles() -> bool:
	## Returns true when the current spell needs path tile interaction (tile or guest targeting).
	if not placement_mode or not selected_card_def is SpellDefinition:
		return false
	var spell_def := selected_card_def as SpellDefinition
	return spell_def.target_type in ["tile", "guest"]


func _is_valid_spell_path_tile(pos: Vector2i) -> bool:
	## Check if a path tile is a valid target for the current spell.
	if not _is_spell_targeting_tiles():
		return false
	var spell_def := selected_card_def as SpellDefinition
	if spell_def.target_type == "guest":
		return _has_valid_guest_at(spell_def, pos)
	# target_type == "tile"
	return _check_spell_tile_filter(spell_def, pos)


func _has_valid_guest_at(spell_def: SpellDefinition, pos: Vector2i) -> bool:
	## Check if any guest at a position passes the spell's target_filter.
	for guest in BoardSystem.get_guests_at(pos):
		if spell_def.is_valid_guest_target(guest):
			return true
	return false


func _check_spell_tile_filter(spell_def: SpellDefinition, pos: Vector2i) -> bool:
	## Apply the spell's target_filter to a tile position.
	return spell_def.is_valid_tile_target(pos)


# =============================================================================
# Drawing & input
# =============================================================================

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
	var spell_targets_tiles = _is_spell_targeting_tiles()
	var route := board.get_all_path_positions()
	for pos in route:
		var rect = Rect2(tile_origin(pos), Vector2(TILE_SIZE, TILE_SIZE))
		if spell_targets_tiles and _is_valid_spell_path_tile(pos):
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

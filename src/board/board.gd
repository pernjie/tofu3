class_name Board
extends RefCounted

## The terraced market street: up to 3 lanes, each a line of placement slots
## fronted by a walkway, joined into one snake route from entry to exit.
##
## Board space, not screen space: x is the column and y grows up the
## hillside, toward the back lanes. Lane l (0 = Lane 1, the front) has its
## walkway on row y = 2l and its slots on row y = 2l + 1. Slot i of every lane
## sits at x = i + 1, directly behind walkway tile (i + 1, 2l). Positions only
## depend on the lane index, so they stay put when more lanes open (relics
## keep their slot across levels).
##
## Route (paths[0]): entry (0, 0) -> Lane 1 left to right -> Lane 2 right to
## left -> Lane 3 left to right -> exit, one column past the end of the
## highest active lane (right end for 1 or 3 lanes, left end for 2). The
## stairs between lanes are one step along the path, not tiles.
##
##   1 lane, 6 slots:  slots         (1,1) (2,1) (3,1) (4,1) (5,1) (6,1)
##                     route  (0,0) > (1,0) > (2,0) > ... > (6,0) > (7,0)
##                            entry                                 exit
##
## Two spatial rules, kept apart:
## - Adjacency ("neighbouring stalls", get_adjacent_positions) is same-lane
##   left/right only: slot i neighbours slots i - 1 and i + 1 of its lane.
## - Areas of effect ("within N tiles": every area effect and aura) cover every
##   board cell within grid radius N of a source cell: Chebyshev distance
##   max(|dx|, |dy|) <= N, clipped to the board (get_distance, is_in_range,
##   get_positions_in_range, get_tiles_in_range). Radius 1 around a slot is its
##   8 surrounding cells: the 3 walkway tiles in front, the 2 neighbouring
##   slots and the 3 walkway tiles of the next lane up, behind it. Areas cross
##   lanes; stall rows are 2 apart, so radius 1 still reaches no other lane's
##   stalls. The entry and exit are ordinary cells: Lane 1's slot 0 is within 1
##   of the entry (0, 0), and the slots at the exit's end of the last lane (and
##   of the lane below it) are within 1 of the exit.

const MAIN_PATH_ID := "main_path"
const ENTRY_POSITION := Vector2i(0, 0)

var paths: Array[Path] = []
var tiles: Dictionary = {}  # Vector2i -> Tile: path tiles (entry, walkways, exit)
var lanes: Array[Lane] = []  # Active lanes, front (Lane 1) to back
var slots_per_lane: int = 0
var _lane_of: Dictionary = {}  # Vector2i -> int: lane index of every board cell (path tile or slot)
var _slot_lanes: Dictionary = {}  # Vector2i -> Lane, slot positions only


static func create(definition: BoardDefinition, active_lanes: int = 1) -> Board:
	## Build the street with the first `active_lanes` lanes of `definition` open.
	var board := Board.new()
	var max_lanes := maxi(definition.get_max_lanes(), 1)
	if active_lanes < 1 or active_lanes > max_lanes:
		push_error("Board: active_lanes %d is outside 1..%d" % [active_lanes, max_lanes])
		active_lanes = clampi(active_lanes, 1, max_lanes)
	board.slots_per_lane = maxi(definition.slots_per_lane, 1)

	var path := Path.new(MAIN_PATH_ID)
	board._add_path_tile(path, ENTRY_POSITION, 0)
	for lane_index in active_lanes:
		var lane := Lane.new()
		lane.index = lane_index
		lane.id = definition.lane_ids[lane_index] if lane_index < definition.lane_ids.size() \
				else "lane_%d" % (lane_index + 1)
		lane.direction = 1 if lane_index % 2 == 0 else -1
		for slot_index in board.slots_per_lane:
			var slot_pos := Vector2i(slot_index + 1, 2 * lane_index + 1)
			lane.slot_positions.append(slot_pos)
			lane.walkway_positions.append(Vector2i(slot_index + 1, 2 * lane_index))
			board._lane_of[slot_pos] = lane_index
			board._slot_lanes[slot_pos] = lane
		var walk_order := lane.walkway_positions.duplicate()
		if lane.direction < 0:
			walk_order.reverse()
		for pos in walk_order:
			board._add_path_tile(path, pos, lane_index)
		board.lanes.append(lane)

	var last_lane: Lane = board.lanes[-1]
	var exit_x := board.slots_per_lane + 1 if last_lane.direction > 0 else 0
	board._add_path_tile(path, Vector2i(exit_x, 2 * last_lane.index), last_lane.index)
	board.paths.append(path)
	return board


static func from_dict(data: Dictionary, active_lanes: int = 1) -> Board:
	## Build from a run JSON "board" dictionary (see BoardDefinition).
	return create(BoardDefinition.from_dict(data), active_lanes)


func _add_path_tile(path: Path, pos: Vector2i, lane_index: int) -> void:
	var tile := Tile.new(pos)
	tiles[pos] = tile
	_lane_of[pos] = lane_index
	path.tiles.append(tile)


# =============================================================================
# Tiles, paths & lanes
# =============================================================================

func get_tile_at(pos: Vector2i) -> Tile:
	return tiles.get(pos, null)


func get_path_by_id(path_id: String) -> Path:
	for path in paths:
		if path.id == path_id:
			return path
	return null


func get_all_path_positions() -> Array[Vector2i]:
	## Every path tile position, in route order (entry first, exit last).
	var result: Array[Vector2i] = []
	for pos in tiles.keys():
		result.append(pos)
	return result


func get_lane_count() -> int:
	return lanes.size()


func get_lane(lane_index: int) -> Lane:
	return lanes[lane_index] if lane_index >= 0 and lane_index < lanes.size() else null


func get_lane_index(pos: Vector2i) -> int:
	## Lane of a board cell (slot or path tile; the entry and exit belong to the
	## lane they open onto). -1 off the board.
	return _lane_of.get(pos, -1)


func get_lane_at(pos: Vector2i) -> Lane:
	return get_lane(get_lane_index(pos))


func is_on_board(pos: Vector2i) -> bool:
	## Whether pos is a board cell: a placement slot or a path tile of an open
	## lane.
	return _lane_of.has(pos)


# =============================================================================
# Placement slots
# =============================================================================

func is_slot(pos: Vector2i) -> bool:
	return _slot_lanes.has(pos)


func can_place_at(pos: Vector2i) -> bool:
	## Stalls and relics go on placement slots only.
	return is_slot(pos)


func get_valid_stall_positions() -> Array[Vector2i]:
	## Every placement slot: lane by lane from the front, each left to right.
	var result: Array[Vector2i] = []
	for lane in lanes:
		result.append_array(lane.slot_positions)
	return result


func get_slot_index(pos: Vector2i) -> int:
	## Slot index (left to right within its lane) of a slot position, or -1.
	var lane: Lane = _slot_lanes.get(pos, null)
	return lane.get_slot_index(pos) if lane else -1


func get_slot_position(lane_index: int, slot_index: int) -> Vector2i:
	## Position of slot `slot_index` of lane `lane_index`. Errors (and returns
	## Vector2i(-1, -1)) outside the active lanes.
	var lane := get_lane(lane_index)
	if lane == null or slot_index < 0 or slot_index >= lane.get_slot_count():
		push_error("Board: no slot %d in lane %d" % [slot_index, lane_index])
		return Vector2i(-1, -1)
	return lane.slot_positions[slot_index]


func get_tile_in_front_of(slot_pos: Vector2i) -> Tile:
	## The walkway tile in front of a slot: guests standing there can enter its
	## stall. Null if `slot_pos` is not a slot.
	var lane: Lane = _slot_lanes.get(slot_pos, null)
	if lane == null:
		return null
	return get_tile_at(lane.walkway_positions[lane.get_slot_index(slot_pos)])


func get_slots_behind(tile_pos: Vector2i) -> Array[Vector2i]:
	## The slot behind a walkway tile (the one whose stall its guests can
	## enter). Empty for the entry, the exit and non-path positions.
	var result: Array[Vector2i] = []
	var lane := get_lane_at(tile_pos)
	if lane:
		var index := lane.get_walkway_index(tile_pos)
		if index >= 0:
			result.append(lane.slot_positions[index])
	return result


# =============================================================================
# Adjacency (same lane, left/right only)
# =============================================================================

func get_adjacent_positions(pos: Vector2i) -> Array[Vector2i]:
	## Left/right neighbours of a board cell within its own lane and strip:
	## slot i -> slots i - 1 and i + 1 (edge slots have one neighbour); a path
	## tile -> the walkway/entry/exit tiles beside it. Never another lane, never
	## the walkway tile in front of a slot, never diagonal. Not an area: areas
	## of effect use get_positions_in_range.
	var result: Array[Vector2i] = []
	var lane_index := get_lane_index(pos)
	if lane_index < 0:
		return result
	for side in [Vector2i.LEFT, Vector2i.RIGHT]:
		var neighbour: Vector2i = pos + side
		if get_lane_index(neighbour) == lane_index:
			result.append(neighbour)
	return result


func are_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return b in get_adjacent_positions(a)


func get_adjacent_tiles(pos: Vector2i) -> Array[Tile]:
	## Path tiles left/right of a path tile in the same lane.
	var result: Array[Tile] = []
	for adj_pos in get_adjacent_positions(pos):
		var tile = get_tile_at(adj_pos)
		if tile:
			result.append(tile)
	return result


# =============================================================================
# Areas of effect (grid radius, across lanes)
# =============================================================================
## The one area shape. Every area effect (SkillEffect.resolve_area_guests),
## aura (AuraSystem) and range query (BoardSystem.get_*_in_range) measures
## "within N tiles" here; the source cell comes from
## AreaOfEffect.get_source_cell and the radius from AreaOfEffect.get_range.

func get_distance(from_pos: Vector2i, to_pos: Vector2i) -> int:
	## Grid radius between two board cells: Chebyshev distance
	## max(|dx|, |dy|), so diagonals count 1 and lanes are not walls (a slot is
	## 1 from its 8 surrounding cells). -1 when either cell is off the board.
	## Prefer is_in_range() for range checks.
	if not is_on_board(from_pos) or not is_on_board(to_pos):
		return -1
	return maxi(absi(from_pos.x - to_pos.x), absi(from_pos.y - to_pos.y))


func is_in_range(from_pos: Vector2i, to_pos: Vector2i, range_val: int) -> bool:
	## Whether to_pos is within range_val tiles of from_pos (see get_distance).
	var distance := get_distance(from_pos, to_pos)
	return distance >= 0 and distance <= range_val


func get_positions_in_range(center: Vector2i, range_val: int) -> Array[Vector2i]:
	## Board cells (slots and path tiles) within range_val tiles of center,
	## center included, clipped to the board. Empty if center is off the board.
	## Board order: the entry, then lane by lane (slots left to right, then
	## walkway tiles in walking order), the exit last; path tiles are therefore
	## in route order.
	var result: Array[Vector2i] = []
	for pos in _lane_of.keys():
		if is_in_range(center, pos, range_val):
			result.append(pos)
	return result


func get_tiles_in_range(center: Vector2i, range_val: int) -> Array[Tile]:
	## Path tiles within range_val tiles of center (get_positions_in_range), in
	## route order.
	var result: Array[Tile] = []
	for pos in get_positions_in_range(center, range_val):
		var tile = get_tile_at(pos)
		if tile:
			result.append(tile)
	return result

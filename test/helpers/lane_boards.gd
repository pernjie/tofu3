extends RefCounted

## Board builders and cell helpers for lane-layout and area tests
## (test/integration/test_board.gd, test_area_of_effect.gd).


static func lane_board(lane_count: int, open_lanes: int = -1) -> Board:
	## A street of `lane_count` lanes (6 slots each) with `open_lanes` open
	## (default: all of them).
	return Board.create(BoardDefinition.create(lane_count), lane_count if open_lanes < 0 else open_lanes)


static func route(board: Board) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for tile in board.paths[0].tiles:
		result.append(tile.position)
	return result


static func row(xs: Array, y: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for x in xs:
		result.append(Vector2i(x, y))
	return result


static func box(xs: Array, ys: Array) -> Array[Vector2i]:
	## Every (x, y) for x in xs, y in ys, row by row.
	var result: Array[Vector2i] = []
	for y in ys:
		result.append_array(row(xs, y))
	return result


static func tile_positions(tiles: Array[Tile]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for tile in tiles:
		result.append(tile.position)
	return result


static func sorted(cells: Array[Vector2i]) -> Array[Vector2i]:
	var result := cells.duplicate()
	result.sort()
	return result

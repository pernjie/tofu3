extends RefCounted

## Board builders for lane-layout tests (test/integration/test_board.gd).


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

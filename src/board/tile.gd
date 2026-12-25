class_name Tile
extends RefCounted

## A single path tile on the board (entry, walkway or exit).
## Tiles are pure spatial data - runtime state (occupants, stalls) is tracked
## elsewhere, and lane membership lives on the Board.

var position: Vector2i


func _init(pos: Vector2i = Vector2i.ZERO) -> void:
	position = pos

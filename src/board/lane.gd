class_name Lane
extends RefCounted

## One terraced lane of the street: a back strip with a single line of
## placement slots, fronted by the walkway guests stroll along.
##
## Slots are indexed left to right (0 .. slot_count - 1) regardless of which
## way guests walk the lane; walkway_positions[i] is the walkway tile in front
## of slot_positions[i]. Adjacency is left/right only: slot i neighbours slots
## i - 1 and i + 1 of the same lane, never another lane's slots.

var index: int = 0  # 0 = Lane 1 (front, lowest terrace)
var id: String = ""
## Walking direction along the snake route: 1 = left to right, -1 = right to left.
var direction: int = 1
var slot_positions: Array[Vector2i] = []
var walkway_positions: Array[Vector2i] = []


func get_slot_count() -> int:
	return slot_positions.size()


func get_slot_index(pos: Vector2i) -> int:
	## Slot index (left to right) of a slot position in this lane, or -1.
	return slot_positions.find(pos)


func get_walkway_index(pos: Vector2i) -> int:
	## Index (left to right) of the walkway tile at `pos`, or -1. Shares the
	## slot index of the slot behind it.
	return walkway_positions.find(pos)

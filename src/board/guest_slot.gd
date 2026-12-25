class_name GuestSlot
extends RefCounted

## Where a guest stands, in board terms: the `index`-th of `count` guests
## sharing a path tile or a stall. TileOccupancyManager decides who gets which
## index; each BoardView decides what a slot looks like (2D grid offsets,
## 3D walkway spots, ...). index -1 means "not an occupant": use the anchor's
## centre.

enum Anchor { PATH, STALL }

var anchor: Anchor = Anchor.PATH
var tile: Vector2i = Vector2i.ZERO
var index: int = -1
var count: int = 0


static func create(p_anchor: Anchor, p_tile: Vector2i, p_index: int, p_count: int) -> GuestSlot:
	var slot := GuestSlot.new()
	slot.anchor = p_anchor
	slot.tile = p_tile
	slot.index = p_index
	slot.count = p_count
	return slot


func is_centered() -> bool:
	## True when the guest should stand at the anchor's centre (alone, or not
	## an occupant).
	return index < 0 or count <= 1


func _to_string() -> String:
	return "GuestSlot(%s %s %d/%d)" % [Anchor.keys()[anchor], tile, index, count]

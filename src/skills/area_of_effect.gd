# src/skills/area_of_effect.gd
class_name AreaOfEffect
extends RefCounted

## The street's one area-of-effect rule ("within N tiles"), shared by every
## area effect (SkillEffect.resolve_area_guests, target "adjacent_guests") and
## every aura (AuraSystem). Each part lives in exactly one place:
##   - source cell: get_source_cell() (a placed card's own slot, a guest's tile)
##   - range:       get_range() (the reach after any street-wide bonus)
##   - shape:       Board.is_in_range() / get_positions_in_range() /
##                  get_tiles_in_range(): every board cell within grid radius N
##                  (Chebyshev distance) of the source cell, across lanes,
##                  clipped to the board
## Targeting flags (exclude_guest, include_beasts, exclude_self, target_type...)
## stay with the area effect or aura that owns them.

const DEFAULT_RANGE: int = 1
const NO_CELL := Vector2i(-1, -1)


static func get_range(base_range: int, _skill: SkillInstance) -> int:
	## The final reach of an area or aura whose own "range" is base_range. Every
	## area effect and aura reads its reach through here, so a street-wide range
	## bonus ("areas reach 1 tile further") belongs here and nowhere else.
	return base_range


static func get_source_cell(entity: BaseInstance, board: Board) -> Vector2i:
	## The cell an entity's areas and auras are measured from: a placed stall's
	## or relic's own slot, a guest's current tile. NO_CELL when there is no
	## board or the entity is not on it (an unplaced card, a guest off the route).
	if board == null or entity == null:
		return NO_CELL
	if entity is StallInstance or entity is RelicInstance:
		var slot: Vector2i = entity.board_position
		return slot if board.is_slot(slot) else NO_CELL
	if entity is GuestInstance:
		var tile: Tile = (entity as GuestInstance).current_tile
		return tile.position if tile and board.is_on_board(tile.position) else NO_CELL
	return NO_CELL

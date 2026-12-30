# src/skills/area_of_effect.gd
class_name AreaOfEffect
extends RefCounted

## The street's one area-of-effect rule ("within N tiles"), shared by every
## area effect (SkillEffect.resolve_area_guests, target "adjacent_guests") and
## every aura (AuraSystem). Each part lives in exactly one place:
##   - source cell: get_source_cell() (a placed card's own slot, a guest's tile)
##   - range:       get_range() (the reach after any street-wide bonus:
##                  get_range_bonus(), summed from every active passive skill
##                  with an "area_range_bonus" effect, e.g. Conch's +1)
##   - shape:       Board.is_in_range() / get_positions_in_range() /
##                  get_tiles_in_range(): every board cell within grid radius N
##                  (Chebyshev distance) of the source cell, across lanes,
##                  clipped to the board
## Targeting flags (exclude_guest, include_beasts, exclude_self, target_type...)
## stay with the area effect or aura that owns them.

const DEFAULT_RANGE: int = 1
const NO_CELL := Vector2i(-1, -1)
## Trigger type of always-on skills (TriggerSystem.get_active_skills) that carry a
## range bonus (AreaRangeBonusEffect).
const PASSIVE_TRIGGER: String = "passive"


static func get_range(base_range: int, _skill: SkillInstance) -> int:
	## The final reach of an area or aura whose own "range" is base_range: base_range
	## plus the street-wide bonus (get_range_bonus), never below 0. Every area effect
	## and aura reads its reach through here, guest-side areas included, so a range
	## bonus applies to all of them alike.
	return add_range_bonus(base_range, get_range_bonus())


static func add_range_bonus(base_range: int, bonus: int) -> int:
	## A reach widened (or narrowed) by bonus tiles, never below 0 (own cell only).
	## Shared by get_range and card text (SkillDefinition.format_description).
	return maxi(0, base_range + bonus)


static func get_range_bonus() -> int:
	## The street-wide area range bonus: the sum of every "area_range_bonus" effect on
	## an active passive skill (TriggerSystem.get_active_skills("passive")). A passive
	## skill is active while its owner is on the street (a placed relic or stall, a
	## guest on the route), so a relic in hand or deck adds nothing. Each copy counts:
	## two Conches add +2. Read live, never cached: card text (SkillDefinition) and
	## AuraSystem (on EventBus.passive_skills_changed) call this too.
	var bonus := 0
	for skill: SkillInstance in TriggerSystem.get_active_skills(PASSIVE_TRIGGER):
		for effect_data: Dictionary in skill.definition.effects:
			if effect_data.get("type", "") == AreaRangeBonusEffect.TYPE:
				bonus += AreaRangeBonusEffect.new(effect_data).get_bonus(skill)
	return bonus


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

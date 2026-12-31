# src/skill_conditions/guest_in_area_condition.gd
class_name GuestInAreaCondition
extends SkillCondition

## Passes when the context guest is within the skill owner's area: "within N tiles", the
## street's one area rule (AreaOfEffect), the same reach and shape an area effect
## (target "adjacent_guests", SkillEffect.resolve_area_guests) would hit:
##   - source cell: AreaOfEffect.get_source_cell(owner): a placed stall's or relic's own
##     slot, a guest owner's tile (whose own tile does not count, as for guest-side areas)
##   - reach: AreaOfEffect.get_range(range), so a street-wide bonus widens it (Conch)
##   - shape: Board.is_in_range, grid radius (Chebyshev) across lanes. A guest seated in a
##     stall stands on that stall's walkway tile, so it counts like any guest on that tile
## Like an area effect, guests leaving this sweep (is_exiting) and, unless include_beasts,
## Beasts never pass. Fails off the board, for an unplaced owner or a guest off the route.
##
## Card text shows the live reach: SkillDefinition.get_area_range_parameters lists this
## condition's "{param}" range like an area effect's, so write "within {range} tiles".
##
## Condition data:
##   type: "guest_in_area"
##   range: int or "{parameter_name}" (default 1)
##   include_beasts: bool (default false)
##   target: "self", "target", "guest" (default "guest")

const TYPE: String = "guest_in_area"


func evaluate(context: TriggerContext, skill: SkillInstance) -> bool:
	var target_entity = context.resolve_target_entity(condition_data.get("target", "guest"), skill)
	if not target_entity is GuestInstance:
		return false
	var guest := target_entity as GuestInstance
	if guest.is_exiting:
		return false
	if guest.is_mythical_beast() and not bool(condition_data.get("include_beasts", false)):
		return false

	var board: Board = BoardSystem.board
	var owner: BaseInstance = skill.owner if skill else null
	var center := AreaOfEffect.get_source_cell(owner, board)
	var cell := AreaOfEffect.get_source_cell(guest, board)
	if center == AreaOfEffect.NO_CELL or cell == AreaOfEffect.NO_CELL:
		return false
	if owner is GuestInstance and cell == center:
		return false
	var reach := AreaOfEffect.get_range(resolve_int_parameter("range", skill, AreaOfEffect.DEFAULT_RANGE), skill)
	return board.is_in_range(center, cell, reach)

# src/skill_effects/skill_effect.gd
class_name SkillEffect
extends RefCounted

## Base class for skill effects.
## Subclasses implement execute() to perform the actual effect.
##
## Must be stateless: instances are shared per definition (built once by
## SkillDefinition/SpellDefinition.get_effect_objects()) and reused by every
## owner and every execution. Never write members after _init, never write into
## effect_data or the dicts/arrays it holds, never cache inside an effect; keep
## per-execution state in locals, the TriggerContext or the SkillInstance.

var effect_data: Dictionary = {}


func _init(data: Dictionary = {}) -> void:
	effect_data = data


func execute(context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	## Override in subclasses to implement the effect.
	push_warning("SkillEffect.execute() not implemented for: %s" % get_effect_type())
	return SkillEffectResult.failed("Not implemented")


func get_effect_type() -> String:
	return effect_data.get("type", "unknown")


func get_target_string() -> String:
	return effect_data.get("target", "self")


func resolve_target(context: TriggerContext, skill: SkillInstance) -> BaseInstance:
	## Resolve the target entity for this effect.
	var target_str = get_target_string()
	return context.resolve_target_entity(target_str, skill)


# =============================================================================
# Encounter benefits
# =============================================================================

func scale_encounter_benefit(amount: int, context: TriggerContext) -> int:
	## A beneficial amount scaled by the encounter's benefit_multiplier (set by
	## on_pre_encounter skills, e.g. modify_encounter). Unchanged outside an
	## encounter (empty encounter_result). The one place effects apply it, on
	## every target path, so a new beneficial effect only calls this.
	if context.encounter_result.is_empty():
		return amount
	return int(amount * context.encounter_result.get(InterceptResult.BENEFIT_MULTIPLIER, 1.0))


# =============================================================================
# Area targeting ("target": "adjacent_guests")
# =============================================================================
## Shared by every effect that can hit an area of guests (fulfill_need,
## apply_status, give_money). Effect data:
##   target: "adjacent_guests"
##   range: int or "{parameter_name}" (default 1): "within N tiles", the grid
##          radius around the source cell (AreaOfEffect; Board.get_tiles_in_range,
##          across lanes). Read only through resolve_area_range()
##   exclude_guest: bool (default true): skip the context guest (the served guest
##                  for a stall's Serve)
##   include_beasts: bool (default false): whether Beasts are hit (Beasts are not
##                   guests, as for spread_money)
##   max_targets: int or "{parameter_name}" (default 0 = every guest): hit only this many,
##                the nearest first (Board.get_distance from the source cell), ties in
##                the order below. Chosen among the guests the effect can act on (the
##                effect's accepts filter: fulfill_need skips guests without the need), so
##                a pick never lands on a guest it would do nothing for (Lively)
##
## The source cell (AreaOfEffect.get_source_cell) depends on the skill's owner:
##   - a placed card (stall or relic): its own slot, so range 1 reaches the guests
##     on the 3 walkway tiles in front of it and, on a multi-lane street, on the 3
##     walkway tiles of the next lane behind it. Guests inside a stall stand on its
##     walkway tile, so they count like any guest on that tile
##   - otherwise (a guest's own skill) the context guest's tile, every guest on it
##     skipped: "nearby guests" means the tiles around the owner, not its own tile
## Guests leaving this sweep (is_exiting: ascending, banished, off the route) are
## never hit. Order: tile by tile in route order (Board.get_tiles_in_range), then
## arrival order; with max_targets, nearest first, then that order.

const AREA_TARGET: String = "adjacent_guests"


func is_area_target() -> bool:
	return get_target_string() == AREA_TARGET


func resolve_area_range(skill: SkillInstance) -> int:
	## The area's reach in tiles: the effect's "range" through AreaOfEffect.get_range
	## (the one place a street-wide range bonus applies, auras included).
	return AreaOfEffect.get_range(resolve_int_parameter("range", skill, AreaOfEffect.DEFAULT_RANGE), skill)


func resolve_area_guests(context: TriggerContext, skill: SkillInstance,
		accepts: Callable = Callable()) -> Array[GuestInstance]:
	## The guests an area effect reaches (see "Area targeting" above), only those accepts
	## returns true for when given (a guest the effect can act on). Empty when there is no
	## board or no source cell.
	var result: Array[GuestInstance] = []
	var board: Board = BoardSystem.board
	if not board:
		return result

	var owner = skill.owner if skill else null
	var source: BaseInstance = owner if owner is StallInstance or owner is RelicInstance else context.guest
	var center := AreaOfEffect.get_source_cell(source, board)
	if center == AreaOfEffect.NO_CELL:
		return result
	var skip_center_tile := source is GuestInstance

	var exclude_guest := resolve_bool_parameter("exclude_guest", skill, true)
	var include_beasts := resolve_bool_parameter("include_beasts", skill, false)
	for tile in board.get_tiles_in_range(center, resolve_area_range(skill)):
		if skip_center_tile and tile.position == center:
			continue
		for guest in BoardSystem.get_guests_at(tile.position):
			if guest.is_exiting:
				continue
			if exclude_guest and guest == context.guest:
				continue
			if guest.is_mythical_beast() and not include_beasts:
				continue
			if accepts.is_valid() and not accepts.call(guest):
				continue
			result.append(guest)
	var max_targets := resolve_int_parameter("max_targets", skill, 0)
	if max_targets > 0 and result.size() > max_targets:
		result = _nearest(result, center, board).slice(0, max_targets)
	return result


static func _nearest(guests: Array[GuestInstance], center: Vector2i, board: Board) -> Array[GuestInstance]:
	## guests sorted nearest first (grid distance from center), keeping their order on ties.
	var keyed: Array = []
	for i in guests.size():
		keyed.append([board.get_distance(center, guests[i].current_tile.position), i, guests[i]])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var result: Array[GuestInstance] = []
	for entry: Array in keyed:
		result.append(entry[2])
	return result


# =============================================================================
# Parameters: thin delegates to SkillParams (the one resolver)
# =============================================================================

func resolve_parameter(value: Variant, skill: SkillInstance) -> Variant:
	## Resolve a value that may be a parameter reference ("{param_name}"), see
	## SkillParams.resolve_value(). An unresolved reference (or a
	## null skill) warns and returns null, so the typed resolvers fall back to default.
	return SkillParams.resolve_value(value, skill, SkillParams.Missing.AS_NULL)


func resolve_int_parameter(key: String, skill: SkillInstance, default: int = 0) -> int:
	## effect_data[key] as an int (SkillParams.resolve_int).
	return SkillParams.resolve_int(effect_data, key, skill, default, SkillParams.Missing.AS_NULL)


func resolve_float_parameter(key: String, skill: SkillInstance, default: float = 0.0) -> float:
	## effect_data[key] as a float (SkillParams.resolve_float).
	return SkillParams.resolve_float(effect_data, key, skill, default, SkillParams.Missing.AS_NULL)


func resolve_string_parameter(key: String, skill: SkillInstance, default: String = "") -> String:
	## effect_data[key] as a String; null falls back to default.
	return SkillParams.resolve_string(effect_data, key, skill, default, SkillParams.Missing.AS_NULL)


func resolve_bool_parameter(key: String, skill: SkillInstance, default: bool = false) -> bool:
	## effect_data[key] as a bool (SkillParams.resolve_bool).
	return SkillParams.resolve_bool(effect_data, key, skill, default, SkillParams.Missing.AS_NULL)


func resolve_array_parameter(key: String, skill: SkillInstance, default: Array = []) -> Array:
	## effect_data[key] as an Array (SkillParams.resolve_array).
	return SkillParams.resolve_array(effect_data, key, skill, default, SkillParams.Missing.AS_NULL)

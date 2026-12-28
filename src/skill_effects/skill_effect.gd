# src/skill_effects/skill_effect.gd
class_name SkillEffect
extends RefCounted

## Base class for skill effects.
## Subclasses implement execute() to perform the actual effect.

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
# Area targeting ("target": "adjacent_guests")
# =============================================================================
## Shared by every effect that can hit an area of guests (fulfill_need,
## apply_status, give_money). Effect data:
##   target: "adjacent_guests"
##   range: int or "{parameter_name}" (default 1): steps within the centre's lane
##          (Board.get_tiles_in_range; never another lane). Read only through
##          resolve_area_range(), the one place a range bonus would apply
##   exclude_guest: bool (default true): skip the context guest (the served guest
##                  for a stall's Serve)
##   include_beasts: bool (default false): whether Beasts are hit (Beasts are not
##                   guests, as for spread_money)
##
## The centre depends on the skill's owner:
##   - a placed card (stall or relic): the walkway tile in front of its slot, so
##     range 1 reaches the guests in front of it and in front of its left/right
##     neighbours. Guests inside a stall stand on its walkway tile, so they count
##     like any guest on that tile
##   - otherwise (a guest's own skill) the context guest's tile, every guest on it
##     skipped: "nearby guests" means the tiles around the owner, not its own tile
## Guests leaving this sweep (is_exiting: ascending, banished, off the route) are
## never hit. Order: tile by tile (Board.get_tiles_in_range), then arrival order.

const AREA_TARGET: String = "adjacent_guests"


func is_area_target() -> bool:
	return get_target_string() == AREA_TARGET


func resolve_area_range(skill: SkillInstance) -> int:
	## The area's reach in steps. Every area effect reads its range here, so a
	## street-wide range bonus ("area effects reach 1 slot further") belongs here
	## (and in AuraSystem.get_aura_range for auras).
	return resolve_int_parameter("range", skill, 1)


func resolve_area_guests(context: TriggerContext, skill: SkillInstance) -> Array[GuestInstance]:
	## The guests an area effect reaches (see "Area targeting" above). Empty when
	## there is no board or no centre.
	var result: Array[GuestInstance] = []
	if not BoardSystem.board:
		return result

	var center_tile: Tile = null
	var skip_center_tile := false
	var owner = skill.owner if skill else null
	if owner is StallInstance or owner is RelicInstance:
		center_tile = BoardSystem.board.get_tile_in_front_of(owner.board_position)
	elif context.guest and context.guest.current_tile:
		center_tile = context.guest.current_tile
		skip_center_tile = true
	if not center_tile:
		return result

	var exclude_guest := resolve_bool_parameter("exclude_guest", skill, true)
	var include_beasts := resolve_bool_parameter("include_beasts", skill, false)
	for tile in BoardSystem.board.get_tiles_in_range(center_tile.position, resolve_area_range(skill)):
		if skip_center_tile and tile.position == center_tile.position:
			continue
		for guest in BoardSystem.get_guests_at(tile.position):
			if guest.is_exiting:
				continue
			if exclude_guest and guest == context.guest:
				continue
			if guest.is_mythical_beast() and not include_beasts:
				continue
			result.append(guest)
	return result


func resolve_parameter(value: Variant, skill: SkillInstance) -> Variant:
	## Resolve a value that may be a parameter reference.
	## Parameter references are strings like "{gold_amount}".
	if value is String and value.begins_with("{") and value.ends_with("}"):
		var param_name = value.substr(1, value.length() - 2)
		if not skill:
			push_warning("Cannot resolve parameter '%s' without a skill instance" % param_name)
			return null
		var param_value = skill.get_parameter(param_name)
		if param_value != null:
			return param_value
		push_warning("Parameter '%s' not found in skill '%s'" % [param_name, skill.definition.id])
		return null
	return value


func resolve_int_parameter(key: String, skill: SkillInstance, default: int = 0) -> int:
	## Convenience method to resolve an integer parameter.
	var raw_value = effect_data.get(key, default)
	var resolved = resolve_parameter(raw_value, skill)
	if resolved is int:
		return resolved
	if resolved is float:
		return int(resolved)
	if resolved is String:
		return int(resolved) if resolved.is_valid_int() else default
	return default


func resolve_float_parameter(key: String, skill: SkillInstance, default: float = 0.0) -> float:
	## Convenience method to resolve a float parameter.
	var raw_value = effect_data.get(key, default)
	var resolved = resolve_parameter(raw_value, skill)
	if resolved is float:
		return resolved
	if resolved is int:
		return float(resolved)
	if resolved is String:
		return float(resolved) if resolved.is_valid_float() else default
	return default


func resolve_string_parameter(key: String, skill: SkillInstance, default: String = "") -> String:
	## Convenience method to resolve a string parameter.
	var raw_value = effect_data.get(key, default)
	var resolved = resolve_parameter(raw_value, skill)
	if resolved == null:
		return default
	return str(resolved)


func resolve_bool_parameter(key: String, skill: SkillInstance, default: bool = false) -> bool:
	## Convenience method to resolve a boolean parameter.
	var raw_value = effect_data.get(key, default)
	var resolved = resolve_parameter(raw_value, skill)
	if resolved is bool:
		return resolved
	return default


func resolve_array_parameter(key: String, skill: SkillInstance, default: Array = []) -> Array:
	## Convenience method to resolve an array parameter.
	var raw_value = effect_data.get(key, default)
	var resolved = resolve_parameter(raw_value, skill)
	if resolved is Array:
		return resolved
	return default

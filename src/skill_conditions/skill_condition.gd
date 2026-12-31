# src/skill_conditions/skill_condition.gd
class_name SkillCondition
extends RefCounted

## Base class for skill conditions.
## Subclasses implement evaluate() to check if the condition is met.
##
## Must be stateless: instances are shared per definition (built once by
## SkillDefinition.get_condition_objects()) and reused by every owner and every
## evaluation. Never write members after _init, never write into condition_data
## or the dicts/arrays it holds, never cache inside a condition; keep state in
## locals, the TriggerContext or the SkillInstance.

var condition_data: Dictionary = {}


func _init(data: Dictionary = {}) -> void:
	condition_data = data


func evaluate(context: TriggerContext, skill: SkillInstance) -> bool:
	## Override in subclasses to implement the condition check.
	push_warning("SkillCondition.evaluate() not implemented for: %s" % get_condition_type())
	return false


func get_condition_type() -> String:
	return condition_data.get("type", "unknown")


func get_turns_until_met(_skill: SkillInstance) -> int:
	## For turn-count (periodic) conditions: how many turns after the current
	## one this condition next passes, 0 when it passes this turn. -1 for every
	## other condition (not a countdown). Read through
	## SkillInstance.get_turns_until_trigger() so UI never names a condition type.
	return -1


# =============================================================================
# Parameters: thin delegates to SkillParams (the one resolver)
# =============================================================================

func resolve_parameter(value: Variant, skill: SkillInstance) -> Variant:
	## Resolve a value that may be a parameter reference ("{param_name}"), see
	## SkillParams.resolve_value(). An unresolved reference is a data bug:
	## push_error, returns 0; expects a skill.
	return SkillParams.resolve_value(value, skill, SkillParams.Missing.AS_ZERO)


func resolve_int_parameter(key: String, skill: SkillInstance, default: int = 0) -> int:
	## condition_data[key] as an int (SkillParams.resolve_int).
	return SkillParams.resolve_int(condition_data, key, skill, default, SkillParams.Missing.AS_ZERO)


func resolve_float_parameter(key: String, skill: SkillInstance, default: float = 0.0) -> float:
	## condition_data[key] as a float (SkillParams.resolve_float).
	return SkillParams.resolve_float(condition_data, key, skill, default, SkillParams.Missing.AS_ZERO)


func resolve_string_parameter(key: String, skill: SkillInstance, default: String = "") -> String:
	## str() of condition_data[key]; no null fallback.
	return SkillParams.resolve_string(condition_data, key, skill, default, SkillParams.Missing.AS_ZERO)

# src/skills/skill_params.gd
class_name SkillParams
extends RefCounted

## The one resolver for skill parameter values, shared by SkillEffect,
## SkillCondition and SkillDefinition (static helpers, no state).
##
## A value in effect or condition data is either a literal (5, "food", true) or
## a parameter reference: a string "{param_name}" read from the skill through
## SkillInstance.get_parameter() (instance overrides, then definition defaults,
## then the derived STATUS_STACKS, then the owner's persistent_state).
##
## Effects and conditions differ on a reference that does not resolve. Pass the
## caller's policy explicitly (see Missing); the two are kept apart on purpose.

## Derived reference: a name no skill declares, filled from the skill's live
## situation by SkillInstance.get_parameter (after overrides and defaults).
## "{status_stacks}": the current stacks, on the skill's owner, of the status that
## granted the skill (SkillInstance.granted_by_status_id), 0 once that status is
## gone. Lets a status scale any effect or condition by its stacks (Snacking: +1
## Food per stack). Only a status's granted skill can use it, and no skill may
## declare a parameter of this name (tools/validate_data.py).
const STATUS_STACKS := "status_stacks"

## What resolve_value() returns for a "{param}" reference that does not resolve.
enum Missing {
	## SkillEffect: warn and return null, so the typed resolvers fall back to
	## their default. A null skill is allowed: it warns and returns null too.
	AS_NULL,
	## SkillCondition: push_error and return 0. An unresolved reference in a
	## condition is a data bug (usually a typo'd parameter name that would turn a
	## threshold into 0), so it is reported as an error; tools/validate_data.py
	## rejects it before it ships. Expects a skill: a reference resolved with a
	## null skill is a script error, as it always was.
	AS_ZERO,
}


static func is_reference(value: Variant) -> bool:
	## True when value is a parameter reference string: "{param_name}".
	return value is String and value.begins_with("{") and value.ends_with("}")


static func reference_name(reference: String) -> String:
	## The parameter name inside a reference: "{gold_amount}" -> "gold_amount".
	## Only meaningful when is_reference(reference).
	return reference.substr(1, reference.length() - 2)


static func resolve_value(value: Variant, skill: SkillInstance, missing: Missing) -> Variant:
	## Resolve a value that may be a parameter reference. Literals pass through
	## untouched (the skill is never read); an unresolved reference follows missing.
	if not is_reference(value):
		return value
	var param_name := reference_name(value)
	if missing == Missing.AS_NULL and not skill:
		push_warning("Cannot resolve parameter '%s' without a skill instance" % param_name)
		return null
	var param_value: Variant = skill.get_parameter(param_name)
	if param_value != null:
		return param_value
	if missing == Missing.AS_NULL:
		push_warning("Parameter '%s' not found in skill '%s'" % [param_name, skill.definition.id])
		return null
	push_error("Condition parameter '%s' not found in skill '%s' (%s); it resolves to 0"
		% [param_name, skill.definition.id, "no parameter, override or owner persistent_state"])
	return 0


static func resolve(data: Dictionary, key: String, skill: SkillInstance, default: Variant,
		missing: Missing) -> Variant:
	## data[key] (default when the key is absent), resolved through resolve_value().
	return resolve_value(data.get(key, default), skill, missing)


# =============================================================================
# Typed resolvers: data[key] resolved, then coerced; default when it doesn't fit
# =============================================================================

static func resolve_int(data: Dictionary, key: String, skill: SkillInstance, default: int,
		missing: Missing) -> int:
	## An int; floats truncate, numeric strings parse.
	var resolved: Variant = resolve(data, key, skill, default, missing)
	if resolved is int:
		return resolved
	if resolved is float:
		return int(resolved)
	if resolved is String:
		return int(resolved) if resolved.is_valid_int() else default
	return default


static func resolve_float(data: Dictionary, key: String, skill: SkillInstance, default: float,
		missing: Missing) -> float:
	## A float; ints widen, numeric strings parse.
	var resolved: Variant = resolve(data, key, skill, default, missing)
	if resolved is float:
		return resolved
	if resolved is int:
		return float(resolved)
	if resolved is String:
		return float(resolved) if resolved.is_valid_float() else default
	return default


static func resolve_string(data: Dictionary, key: String, skill: SkillInstance, default: String,
		missing: Missing) -> String:
	## str() of the resolved value. With AS_NULL a null falls back to default;
	## with AS_ZERO there is no null fallback (an unresolved reference reads "0").
	var resolved: Variant = resolve(data, key, skill, default, missing)
	if missing == Missing.AS_NULL and resolved == null:
		return default
	return str(resolved)


static func resolve_bool(data: Dictionary, key: String, skill: SkillInstance, default: bool,
		missing: Missing) -> bool:
	## A bool; anything else (including 0/1) falls back to default.
	var resolved: Variant = resolve(data, key, skill, default, missing)
	if resolved is bool:
		return resolved
	return default


static func resolve_array(data: Dictionary, key: String, skill: SkillInstance, default: Array,
		missing: Missing) -> Array:
	## An Array; anything else falls back to default.
	var resolved: Variant = resolve(data, key, skill, default, missing)
	if resolved is Array:
		return resolved
	return default

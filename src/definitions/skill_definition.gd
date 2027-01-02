class_name SkillDefinition extends BaseDefinition

## trigger_order of a skill that resolves after the other skills of its trigger (Cozy's Warm).
const LATE_TRIGGER_ORDER: int = 1

var trigger_type: String  # passive, on_serve, on_turn_end, on_spawn, etc.
var owner_types: Array[String]  # ["guest", "stall", "relic"]
var global: bool  # If true, fires on any matching event regardless of entity involvement
## Where this skill fires among the skills of its trigger: ascending, then registration order
## (TriggerSystem). 0 by default; Serve: skills that apply a status to the served guest use
## LATE_TRIGGER_ORDER, so the status lands after everything else the serve does.
var trigger_order: int
var effects: Array[Dictionary]
var conditions: Array[Dictionary]
var parameters: Dictionary  # Parameter definitions with type, default, min, max
var state_template: Dictionary  # Initial state for stateful skills

# Built-object caches for get_effect_objects()/get_condition_objects(): filled on
# first use, never reset (definitions are immutable after load).
var _effect_objects: Array[SkillEffect] = []
var _effect_objects_built: bool = false
var _condition_objects: Array[SkillCondition] = []
var _condition_objects_built: bool = false


func get_effect_objects() -> Array[SkillEffect]:
	## This skill's effects as SkillEffect objects, in data order, built once by
	## SkillEffectFactory on first call and shared by every SkillInstance of this
	## definition (effects are stateless; parameter overrides are read from the
	## SkillInstance at execution time). Read-only: do not modify the array.
	if not _effect_objects_built:
		_effect_objects = SkillEffectFactory.create_all(effects)
		_effect_objects_built = true
	return _effect_objects


func get_condition_objects() -> Array[SkillCondition]:
	## This skill's conditions as SkillCondition objects, in data order, built once
	## by SkillConditionFactory on first call and shared like get_effect_objects().
	## Read-only: do not modify the array.
	if not _condition_objects_built:
		_condition_objects = SkillConditionFactory.create_all(conditions)
		_condition_objects_built = true
	return _condition_objects


func get_parameter_default(param_name: String) -> Variant:
	## A parameter's default, as SkillInstance.get_parameter resolves it.
	if not parameters.has(param_name):
		return null
	var param_def = parameters[param_name]
	if param_def is Dictionary and param_def.has("default"):
		return param_def["default"]
	return param_def


func format_description(parameter_overrides: Dictionary = {}, range_bonus: int = 0) -> String:
	## Card text with every "{param}" token filled in: the skill entry's
	## parameter overrides first (a stall tier's, guest's or relic's
	## "parameters"), then this skill's parameter defaults. A plural token
	## "{param|singular|plural}" becomes the word that agrees with the value
	## ("+{coins} {coins|Coin|Coins}" -> "+1 Coin", "+2 Coins"). Tokens that name
	## no parameter are left as written. range_bonus is added to every area range
	## parameter (get_area_range_parameters), so "within {range} tiles" shows the
	## reach the area really has, auras included (0 = the printed text;
	## card text passes AreaOfEffect.get_range_bonus(), see describe_entries).
	return fill_parameters(description, parameter_overrides, range_bonus)


func fill_parameters(text: String, parameter_overrides: Dictionary = {}, range_bonus: int = 0) -> String:
	## text with this skill's "{param}" and "{param|singular|plural}" tokens filled in, as
	## format_description fills its own description. Also fills the text of an entity that
	## grants this skill and writes its own (an enhancement's, EnhancementDefinition).
	if text.find("{") < 0:
		return text
	var names: Array = parameters.keys()
	for param_name in parameter_overrides:
		if param_name not in names:
			names.append(param_name)
	var area_ranges := get_area_range_parameters() if range_bonus != 0 else ([] as Array[String])
	for param_name in names:
		var value: Variant = parameter_overrides.get(param_name, get_parameter_default(param_name))
		if value == null:
			continue
		if param_name in area_ranges and (value is int or value is float):
			value = AreaOfEffect.add_range_bonus(int(value), range_bonus)
		text = _replace_plural_tokens(text, param_name, value)
		var token := "{%s}" % param_name
		if text.find(token) >= 0:
			text = text.replace(token, _format_value(value))
	return text


static func _replace_plural_tokens(text: String, param_name: String, value: Variant) -> String:
	## Fill every "{param_name|singular|plural}" token: singular when value is 1.
	var prefix := "{%s|" % param_name
	var start := text.find(prefix)
	while start >= 0:
		var end := text.find("}", start)
		if end < 0:
			break
		var forms := text.substr(start + prefix.length(), end - start - prefix.length()).split("|")
		if forms.size() != 2:
			start = text.find(prefix, end)
			continue
		var is_one: bool = (value is int or value is float) and is_equal_approx(float(value), 1.0)
		var word: String = forms[0] if is_one else forms[1]
		text = text.substr(0, start) + word + text.substr(end + 1)
		start = text.find(prefix, start + word.length())
	return text


func get_area_range_parameters() -> Array[String]:
	## The parameters that set this skill's area or aura reach ("within N tiles"),
	## read from the data, never from a skill id: an aura's "range" (AuraSystem), each
	## "{param}" an area effect (target "adjacent_guests") reads as its "range"
	## (SkillEffect.resolve_area_range), and each "{param}" an area condition
	## (guest_in_area, e.g. Money Toad) reads as its "range". A literal range has no
	## parameter, so to show its live reach the card text needs a "{range}" parameter.
	var result: Array[String] = []
	if trigger_type == SkillTriggers.AURA and parameters.has("range"):
		result.append("range")
	for effect: Dictionary in effects:
		if effect.get("target", "") == SkillEffect.AREA_TARGET:
			_append_range_reference(result, effect.get("range"))
	for condition: Dictionary in conditions:
		if condition.get("type", "") == GuestInAreaCondition.TYPE:
			_append_range_reference(result, condition.get("range"))
	return result


func uses_condition(condition_type: String) -> bool:
	## Whether any of this skill's conditions is of `condition_type` (e.g.
	## StallUnservedCondition.TYPE), read from the data, never from a skill id.
	return conditions.any(func(condition: Dictionary) -> bool: return condition.get("type", "") == condition_type)


static func _append_range_reference(result: Array[String], raw: Variant) -> void:
	## Add the parameter a "{param}" range names, once; a literal range names none.
	if SkillParams.is_reference(raw):
		var param_name := SkillParams.reference_name(raw)
		if param_name not in result:
			result.append(param_name)


static func normalize_entries(raw: Array) -> Array[Dictionary]:
	## A definition's "skills" list as skill entries ([{ "skill_id", "parameters" }]):
	## a Dictionary is kept as is (not copied), a bare String id becomes
	## { "skill_id": id }, anything else is dropped. Data order is kept.
	var entries: Array[Dictionary] = []
	for skill: Variant in raw:
		if skill is Dictionary:
			entries.append(skill)
		elif skill is String:
			entries.append({ "skill_id": skill })
	return entries


static func describe_entries(entries: Array[Dictionary], range_bonus: int = 0) -> String:
	## Concatenated card text for skill entries ([{ "skill_id", "parameters" }]),
	## one line per skill that has text, with parameters filled in and area ranges
	## widened by range_bonus (format_description). Definitions' get_description()
	## passes AreaOfEffect.get_range_bonus(), so card text is live.
	var parts: Array[String] = []
	for entry in entries:
		var skill_id: String = entry.get("skill_id", "")
		if skill_id.is_empty():
			continue
		var skill_def := ContentRegistry.get_definition("skills", skill_id) as SkillDefinition
		if skill_def and skill_def.description:
			parts.append(skill_def.format_description(entry.get("parameters", {}), range_bonus))
	return "\n".join(parts)


static func _format_value(value: Variant) -> String:
	# JSON numbers load as floats: show 2.0 as "2"
	if value is float and is_equal_approx(value, roundf(value)):
		return str(int(value))
	return str(value)


static func from_dict(data: Dictionary) -> SkillDefinition:
	var def = SkillDefinition.new()
	def._populate_from_dict(data)

	def.trigger_type = data.get("trigger_type", SkillTriggers.PASSIVE)
	def.owner_types = Array(data.get("owner_types", []), TYPE_STRING, "", null)
	def.global = data.get("global", false)
	def.trigger_order = int(data.get("trigger_order", 0))
	def.parameters = data.get("parameters", {})
	def.state_template = data.get("state_template", {})

	var effects_arr: Array[Dictionary] = []
	for effect in data.get("effects", []):
		effects_arr.append(effect)
	def.effects = effects_arr

	var conditions_arr: Array[Dictionary] = []
	for condition in data.get("conditions", []):
		conditions_arr.append(condition)
	def.conditions = conditions_arr

	return def

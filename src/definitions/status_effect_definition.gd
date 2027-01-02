class_name StatusEffectDefinition extends BaseDefinition

## The data value of "max_stacks" for a status with no stack cap (Snacking).
const UNLIMITED_STACKS_KEY: String = "unlimited"
## max_stacks of a status with no stack cap. Read the cap only through
## has_stack_limit() / clamp_stacks(), never by comparing max_stacks.
const NO_STACK_LIMIT: int = -1

var effect_type: String  # buff, debuff
## An internal status ("hidden": true, Hopscotch): the mechanics run as usual, but no
## player-facing surface shows it (BoardView's status calls skip it; no hover or keyword
## row, HanafudaCardAdapter), so it has no display name or description to show.
var hidden: bool = false
## False for a status no cleanse can remove ("cleansable": false): one held by where its
## holder stands (a spot's Bright Star, SlotStatusSystem). remove_status skips it.
var cleansable: bool = true
var stack_type: String  # time, trigger, passive
var max_stacks: int  # a positive cap, or NO_STACK_LIMIT ("max_stacks": "unlimited")
var initial_stacks: int = 1
var applicable_to: Array[String]  # ["guest", "stall"]
var stat_modifiers: Array[Dictionary]
var on_apply_effects: Array[Dictionary]
var on_turn_end_effects: Array[Dictionary]
var on_remove_effects: Array[Dictionary]
var is_aura: bool = false
var aura_range: int = 0
var aura_target_filter: Dictionary
var granted_skills: Array[Dictionary] = []  # Skills granted to target while active
var visual: Dictionary  # particle_effect, tint_color


func has_stack_limit() -> bool:
	## False for a status that stacks without a cap ("max_stacks": "unlimited").
	return max_stacks != NO_STACK_LIMIT


func can_stack() -> bool:
	## Whether the status can hold more than one stack.
	return not has_stack_limit() or max_stacks > 1


func clamp_stacks(count: int) -> int:
	## count limited to the stack cap; unchanged for an unlimited status.
	return mini(count, max_stacks) if has_stack_limit() else count


func get_max_stacks_text() -> String:
	## The cap for debug output: the number, or "unlimited".
	return str(max_stacks) if has_stack_limit() else UNLIMITED_STACKS_KEY


func get_description() -> String:
	## Its own text if it sets one, with each "{param}" token filled from its granted skills'
	## entries (SkillDefinition.fill_parameters), else the text of the skills it grants. An
	## Imp's status sets its own when its skill's text speaks as the stall (the Usher: "... its
	## stall ... up to {turns} turns" over the shared entry_wait skill's "... this stall ...").
	var own := super.get_description()
	if own.is_empty():
		return SkillDefinition.describe_entries(granted_skills)
	for entry: Dictionary in granted_skills:
		var skill_def := ContentRegistry.get_definition("skills", entry.get("skill_id", "")) as SkillDefinition
		if skill_def:
			own = skill_def.fill_parameters(own, entry.get("parameters", {}))
	return own


static func _parse_max_stacks(raw: Variant, status_id: String) -> int:
	## "max_stacks" from data: a positive integer (JSON numbers load as floats), or
	## "unlimited" for no cap. Anything else is a data bug: reported, read as 1.
	if raw is String and raw == UNLIMITED_STACKS_KEY:
		return NO_STACK_LIMIT
	if (raw is int or raw is float) and int(raw) >= 1 and is_equal_approx(float(raw), float(int(raw))):
		return int(raw)
	push_error("StatusEffectDefinition %s: max_stacks must be a positive integer or \"%s\", got %s; using 1"
		% [status_id, UNLIMITED_STACKS_KEY, raw])
	return 1


static func from_dict(data: Dictionary) -> StatusEffectDefinition:
	var def = StatusEffectDefinition.new()
	def._populate_from_dict(data)

	def.effect_type = data.get("effect_type", "buff")
	def.hidden = data.get("hidden", false)
	def.cleansable = data.get("cleansable", true)
	def.stack_type = data.get("stack_type", "time")
	def.max_stacks = _parse_max_stacks(data.get("max_stacks", 1), def.id)
	def.initial_stacks = data.get("initial_stacks", 1)
	def.applicable_to = Array(data.get("applicable_to", []), TYPE_STRING, "", null)
	def.is_aura = data.get("is_aura", false)
	def.aura_range = data.get("aura_range", 0)
	def.aura_target_filter = data.get("aura_target_filter", {})
	def.visual = data.get("visual", {})

	var stat_mods: Array[Dictionary] = []
	for mod in data.get("stat_modifiers", []):
		stat_mods.append(mod)
	def.stat_modifiers = stat_mods

	var apply_effects: Array[Dictionary] = []
	for effect in data.get("on_apply_effects", []):
		apply_effects.append(effect)
	def.on_apply_effects = apply_effects

	var turn_effects: Array[Dictionary] = []
	for effect in data.get("on_turn_end_effects", []):
		turn_effects.append(effect)
	def.on_turn_end_effects = turn_effects

	var remove_effects: Array[Dictionary] = []
	for effect in data.get("on_remove_effects", []):
		remove_effects.append(effect)
	def.on_remove_effects = remove_effects

	var g_skills: Array[Dictionary] = []
	for skill_data in data.get("granted_skills", []):
		g_skills.append(skill_data)
	def.granted_skills = g_skills

	return def

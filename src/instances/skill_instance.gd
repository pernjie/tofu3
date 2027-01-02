# src/instances/skill_instance.gd
class_name SkillInstance
extends RefCounted

## Runtime instance of a skill, tracking per-instance state.
## Each entity with a skill gets its own SkillInstance.

var definition: SkillDefinition
var owner: BaseInstance  # The entity that has this skill
var state: Dictionary     # Runtime state (counters, etc.)
var is_active: bool = true
var parameter_overrides: Dictionary = {}  # Instance-level parameter overrides
## Id of the status effect that granted this skill (StatusEffectInstance.grant_skills),
## empty for an entity's own skills. consume_status_stacks spends this status's stacks.
## An id, not the instance, so status and skill don't hold each other (an entity has
## at most one instance per status id).
var granted_by_status_id: String = ""


func _init(def: SkillDefinition = null, skill_owner: BaseInstance = null) -> void:
	if def:
		definition = def
		# Deep copy state template so each instance has independent state
		if def.state_template:
			state = def.state_template.duplicate(true)
		else:
			state = {}
	owner = skill_owner


static func from_entry(entry: Dictionary, skill_owner: BaseInstance) -> SkillInstance:
	## The instance for one skill entry ({ "skill_id", "parameters" }, as
	## SkillDefinition.normalize_entries builds them), owned by skill_owner (null for a
	## card's own skills), with the entry's parameters as overrides. Null when the skill
	## id is unknown (ContentRegistry warns). Only builds: the caller appends it to its
	## skill_instances and registers it, in its own order.
	return from_id(entry.get("skill_id", ""), skill_owner, entry.get("parameters", {}))


static func from_id(skill_id: String, skill_owner: BaseInstance, overrides: Dictionary = {}) -> SkillInstance:
	## from_entry for a bare skill id (an enhancement's added_skills).
	var skill_def := ContentRegistry.get_definition("skills", skill_id) as SkillDefinition
	if not skill_def:
		return null
	var skill_instance := SkillInstance.new(skill_def, skill_owner)
	skill_instance.set_parameter_overrides(overrides)
	return skill_instance


func set_parameter_overrides(overrides: Dictionary) -> void:
	## Replace this instance's overrides with a copy of overrides (instance level: the
	## shared entry / definition is never mutated). A Merge calls this on the tier
	## skills it carries over, keeping their state.
	parameter_overrides = overrides.duplicate()


func get_parameter(param_name: String) -> Variant:
	## Get a parameter value.
	## Resolution order: instance overrides → definition defaults → derived
	## references (SkillParams.STATUS_STACKS, for a skill granted by a status)
	## → owner persistent_state.
	if parameter_overrides.has(param_name):
		return parameter_overrides[param_name]
	if definition and definition.parameters.has(param_name):
		var param_def = definition.parameters[param_name]
		if param_def is Dictionary and param_def.has("default"):
			return param_def["default"]
		return param_def
	if param_name == SkillParams.STATUS_STACKS and not granted_by_status_id.is_empty():
		return get_granting_status_stacks()
	if owner and owner.persistent_state.has(param_name):
		return owner.persistent_state[param_name]
	return null


func get_granting_status_stacks() -> int:
	## Current stacks of the status that granted this skill, on its owner (read live,
	## so a status that gains stacks scales at once); 0 for a skill no status granted
	## or once that status is gone.
	if granted_by_status_id.is_empty() or not owner:
		return 0
	var status: StatusEffectInstance = owner.get_status(granted_by_status_id)
	return status.stacks if status else 0


func get_copies() -> int:
	## How many times this skill counts where copies of a rule add up (EntryReach.get_reach,
	## EntryWait.get_turns): once, or, for a skill a status granted, once per stack of that
	## status, read live (an Imp's status holds one stack per Imp on its stall, so two Ushers on
	## one stall wait 2 + 2 turns); 0 once that status is gone.
	if granted_by_status_id.is_empty():
		return 1
	return get_granting_status_stacks()


func get_state(key: String, default_value: Variant = null) -> Variant:
	return state.get(key, default_value)


func set_state(key: String, value: Variant) -> void:
	state[key] = value


func increment_state(key: String, amount: int = 1) -> int:
	var current = state.get(key, 0)
	state[key] = current + amount
	return state[key]


func reset_state() -> void:
	if definition and definition.state_template:
		state = definition.state_template.duplicate(true)
	else:
		state.clear()


func get_turns_until_trigger() -> int:
	## Countdown for periodic skills ("Every N turns: ..."): how many turns after
	## the current one the skill's turn-count condition next passes, 0 when it
	## passes this turn (an every_n_turns skill on on_turn_end fires at this
	## turn's end). -1 when the skill has no turn-count condition. Read-only and
	## derived from the Night's turn number, so it needs no state and is correct
	## right after placement or a new Night. UI and tools read this, never a
	## condition type; if a skill has several turn-count conditions, the first
	## one listed is the countdown.
	if not definition:
		return -1
	for condition in definition.get_condition_objects():
		var turns := condition.get_turns_until_met(self)
		if turns >= 0:
			return turns
	return -1

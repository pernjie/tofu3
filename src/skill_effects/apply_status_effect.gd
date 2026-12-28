# src/skill_effects/apply_status_effect.gd
class_name ApplyStatusEffect
extends SkillEffect

## Applies a status effect to a target or area.
##
## Effect data:
##   type: "apply_status"
##   target: "self", "target", "guest", "stall", "adjacent_guests"
##   status_id: string (ID of the status effect definition)
##   stacks: int or "{parameter_name}" (optional, default 1)
##   range, exclude_guest, include_beasts: area options for "adjacent_guests"
##          (see SkillEffect "Area targeting": centred on the owning stall's walkway
##          tile, or on the context guest's tile, which is skipped)


func execute(context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	var status_id = resolve_string_parameter("status_id", skill, "")
	if status_id.is_empty():
		return SkillEffectResult.failed("No status_id specified")

	var stacks = resolve_int_parameter("stacks", skill, 1)

	if is_area_target():
		return _execute_area(context, skill, status_id, stacks)
	return _execute_single(context, skill, status_id, stacks)


func _execute_single(context: TriggerContext, skill: SkillInstance, status_id: String,
		stacks: int) -> SkillEffectResult:
	var target_entity = resolve_target(context, skill)
	if not target_entity:
		return SkillEffectResult.failed("No valid target")

	var result = SkillEffectResult.succeeded()
	if _apply_status_to(target_entity, status_id, stacks):
		result.add_modified_target(target_entity)
	else:
		return SkillEffectResult.failed("Failed to apply status: %s" % status_id)
	return result


func _execute_area(context: TriggerContext, skill: SkillInstance, status_id: String, stacks: int) -> SkillEffectResult:
	if not BoardSystem.board:
		return SkillEffectResult.failed("No board available")

	var result = SkillEffectResult.succeeded()
	for guest in resolve_area_guests(context, skill):
		if _apply_status_to(guest, status_id, stacks):
			result.add_modified_target(guest)

	return result


func _apply_status_to(target, status_id: String, stacks: int) -> bool:
	var instance = BoardSystem.inflict_status(target, status_id, stacks)
	return instance != null

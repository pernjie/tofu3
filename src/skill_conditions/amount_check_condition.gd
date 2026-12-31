# src/skill_conditions/amount_check_condition.gd
class_name AmountCheckCondition
extends SkillCondition

## Compares the trigger context's amount against a threshold.
##
## Condition data:
##   type: "amount_check"
##   comparison: "greater_than", "less_than", "equal", "greater_or_equal", "less_or_equal"
##   value: int or "{parameter_name}"


func get_turn_signature(skill: SkillInstance, turn: int) -> Variant:
	## On on_turn_start / on_turn_end, context.amount is the Night's turn number
	## (TriggerSystem._on_turn_started / _on_turn_ended), so the check reads the turn.
	if not skill.definition:
		return null
	if skill.definition.trigger_type not in [SkillTriggers.ON_TURN_START, SkillTriggers.ON_TURN_END]:
		return null
	return turn_threshold_signature(turn, resolve_int_parameter("value", skill, 0))


func evaluate(context: TriggerContext, skill: SkillInstance) -> bool:
	var threshold = resolve_int_parameter("value", skill, 0)
	var comparison = condition_data.get("comparison", "equal")

	match comparison:
		"greater_than":
			return context.amount > threshold
		"less_than":
			return context.amount < threshold
		"equal":
			return context.amount == threshold
		"greater_or_equal":
			return context.amount >= threshold
		"less_or_equal":
			return context.amount <= threshold
		_:
			push_warning("AmountCheckCondition: unknown comparison '%s'" % comparison)
			return false

# src/skill_conditions/stall_restocking_condition.gd
class_name StallRestockingCondition
extends SkillCondition
## Passes when the context stall is restocking (StallInstance.is_restocking): a Stocked
## stall at 0 Stock whose Restock countdown is running. A stall with Stock, a Service or
## Crowd stall, and a sold-out stall that never Restocks on its own all fail.
##
## Condition data:
##   type: "stall_restocking"
##   invert: bool (optional, if true passes when the stall is not restocking)


func evaluate(context: TriggerContext, _skill: SkillInstance) -> bool:
	var stall: StallInstance = context.stall as StallInstance
	if not stall:
		return false
	return stall.is_restocking() != bool(condition_data.get("invert", false))

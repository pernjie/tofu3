# src/skill_conditions/stall_need_type_condition.gd
class_name StallNeedTypeCondition
extends SkillCondition
## Passes when the context stall serves a need type (StallInstance.get_need_type, so a
## need change such as Silk Market's counts). A stall that serves "any" need serves
## every type. Reads the stall's declared type and never draws the random pick an
## "any" stall makes at serve time (resolve_need_type_for_guest).
##
## Condition data:
##   type: "stall_need_type"
##   need_type: string or "{parameter_name}" (e.g. "food", "joy")


func evaluate(context: TriggerContext, skill: SkillInstance) -> bool:
	var stall: StallInstance = context.stall as StallInstance
	if not stall:
		return false
	var need_type := resolve_string_parameter("need_type", skill, "")
	if need_type.is_empty():
		push_warning("StallNeedTypeCondition: missing need_type")
		return false
	var serves := stall.get_need_type()
	return serves == need_type or serves == "any"

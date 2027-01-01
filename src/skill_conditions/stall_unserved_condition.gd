# src/skill_conditions/stall_unserved_condition.gd
class_name StallUnservedCondition
extends SkillCondition
## Passes when the context stall has served no guest yet since it was built or last
## upgraded (StallInstance.is_unserved: Merge and Roof Raising count as upgrades, a Restock
## doesn't). Any guest's unblocked serve uses it up, a Serving-0 or Bewitched-zeroed one
## too (ServeResolver); a blocked serve doesn't. On on_pre_serve it reads the stall before
## this serve counts, so only the first guest served there passes (the Pilgrim).
##
## Condition data:
##   type: "stall_unserved"
##   invert: bool (optional, if true passes when the stall has already served someone)


func evaluate(context: TriggerContext, _skill: SkillInstance) -> bool:
	var stall: StallInstance = context.stall as StallInstance
	if not stall:
		return false
	return stall.is_unserved() != bool(condition_data.get("invert", false))

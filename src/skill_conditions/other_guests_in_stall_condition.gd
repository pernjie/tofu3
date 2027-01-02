# src/skill_conditions/other_guests_in_stall_condition.gd
class_name OtherGuestsInStallCondition
extends SkillCondition

## Passes when at least `min` guests other than the context guest are inside the context
## stall (StallInstance.current_occupants) as the condition runs: "If the guest isn't alone
## here" (Family). On on_pre_serve every guest still seated counts: a seat-mate mid-serve,
## one that finishes this same turn (guests leave a Service stall only after every serve of
## the phase), a whole Crowd (served together, so a Crowd of 2+ is never alone) and, at a
## Stocked stall, an earlier entrant of this turn (it leaves next SERVICE_RESOLUTION). Each
## serve reads it afresh: every Hotpot round, once per Sushi-style course.
##
## Condition data:
##   type: "other_guests_in_stall"
##   min: int or "{parameter_name}" (default 1)
##   invert: bool (optional, if true passes when fewer than `min` other guests are inside)

const TYPE: String = "other_guests_in_stall"


func evaluate(context: TriggerContext, skill: SkillInstance) -> bool:
	var stall: StallInstance = context.stall as StallInstance
	if not stall:
		return false
	var others := 0
	for occupant: GuestInstance in stall.current_occupants:
		if occupant != context.guest:
			others += 1
	return (others >= resolve_int_parameter("min", skill, 1)) != bool(condition_data.get("invert", false))

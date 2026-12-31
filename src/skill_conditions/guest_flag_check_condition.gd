# src/skill_conditions/guest_flag_check_condition.gd
class_name GuestFlagCheckCondition
extends SkillCondition

## Checks a boolean flag on the context guest (GuestInstance.has_flag).
## Supports GuestInstance.FLAGS: is_mythical_beast, is_boss, is_core_guest (from the
## definition), is_summoned (instance state: created by a summon, copy or clone effect) and
## arrived_this_turn (instance state: appeared on the street this turn, so it can't act yet;
## GuestInstance.can_act)
##
## Condition data:
##   type: "guest_flag_check"
##   flag: string (the boolean flag to check)
##   invert: bool (optional, if true passes when the flag is false, e.g. "not a Beast")
##   target: "self", "target", "guest" (default "guest")


func evaluate(context: TriggerContext, skill: SkillInstance) -> bool:
	var target_str = condition_data.get("target", "guest")
	var target_entity = context.resolve_target_entity(target_str, skill)

	if not target_entity or not target_entity is GuestInstance:
		return false

	var guest = target_entity as GuestInstance
	var flag = resolve_string_parameter("flag", skill, "")
	var invert := bool(condition_data.get("invert", false))

	if flag not in GuestInstance.FLAGS:
		push_warning("GuestFlagCheckCondition: unknown flag '%s'" % flag)
		return false
	return guest.has_flag(flag) != invert

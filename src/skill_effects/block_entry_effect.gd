# src/skill_effects/block_entry_effect.gd
class_name BlockEntryEffect
extends SkillEffect

## Blocks a guest from entering a stall.
## Sets entry_result.blocked = true on the TriggerContext and appends the skill
## to entry_result.blocked_by (so a Wet charge can tell whether it was the only
## thing that stopped this entry, see consume_status_stacks unless_blocked_by_other).
## Used with on_pre_enter_stall triggers.
##
## Effect data:
##   type: "block_entry"

const TYPE: String = "block_entry"


func execute(context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	context.entry_result[InterceptResult.BLOCKED] = true
	var blocked_by: Array = context.entry_result.get(InterceptResult.BLOCKED_BY, [])
	blocked_by.append(skill)
	context.entry_result[InterceptResult.BLOCKED_BY] = blocked_by

	var owner_name = skill.owner.definition.id if skill.owner and skill.owner.definition else "unknown"
	print("[BlockEntry] %s blocked stall entry" % owner_name)

	var result = SkillEffectResult.succeeded()
	result.set_value_changed("entry_blocked", false, true)
	return result

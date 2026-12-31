# src/skill_effects/clone_self_effect.gd
class_name CloneSelfEffect
extends SkillEffect

## Clones the skill owner (BoardSystem.clone_guest): a summoned copy on the owner's
## tile with its current remaining needs, Coins and every status, at the same stacks
## and remaining duration, debuffs included (aura statuses come from the auras
## around the clone). The clone can't act on the turn it appears.
##
## Effect data:
##   type: "clone_self"


func execute(_context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	var owner = skill.owner
	if not owner is GuestInstance:
		return SkillEffectResult.failed("Clone owner is not a guest")

	var clone = BoardSystem.clone_guest(owner as GuestInstance)
	if not clone:
		return SkillEffectResult.failed("Failed to spawn clone")

	var result = SkillEffectResult.succeeded()
	result.add_modified_target(clone)
	return result

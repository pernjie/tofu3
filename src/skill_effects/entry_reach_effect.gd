# src/skill_effects/entry_reach_effect.gd
class_name EntryReachEffect
extends SkillEffect

## Lets guests a few tiles away enter the owning stall too ("Guests 1 tile away can enter
## this stall too."). A reach, not an area: same lane only, counted in tiles along the guest
## path from the stall's own entry tile, never widened by area range bonuses (Conch). Lives
## on a "passive" skill owned by a stall (the shared "entry_reach" skill, added by an
## enhancement or granted by a status): it never fires; EntryReach adds up get_reach() over
## every active passive skill its stall owns.
##
## Effect data:
##   type: "entry_reach"
##   reach: int or "{parameter_name}" (default 1): tiles along the path on either side of
##          the stall's entry tile

const TYPE: String = "entry_reach"


func get_reach(skill: SkillInstance) -> int:
	return maxi(0, resolve_int_parameter("reach", skill, 1))


func execute(_context: TriggerContext, _skill: SkillInstance) -> SkillEffectResult:
	## Passive: read by EntryReach, nothing happens when run.
	return SkillEffectResult.succeeded()

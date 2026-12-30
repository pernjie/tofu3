# src/skill_effects/area_range_bonus_effect.gd
class_name AreaRangeBonusEffect
extends SkillEffect

## A street-wide bonus to the reach of every area and aura ("Areas and auras reach
## 1 tile further."), guest-side areas included. Lives on a "passive" skill: it never
## fires; AreaOfEffect.get_range_bonus() sums get_bonus() over every active passive
## skill, so the bonus is on exactly while the owner is on the street (a placed
## relic, a placed stall, a guest on the route) and each copy adds its own amount.
##
## Effect data:
##   type: "area_range_bonus"
##   amount: int or "{parameter_name}" (default 1): tiles added to every area's and
##           aura's "within N tiles"

const TYPE: String = "area_range_bonus"


func get_bonus(skill: SkillInstance) -> int:
	return resolve_int_parameter("amount", skill, 1)


func execute(_context: TriggerContext, _skill: SkillInstance) -> SkillEffectResult:
	## Passive: read by AreaOfEffect.get_range_bonus(), nothing happens when run.
	return SkillEffectResult.succeeded()

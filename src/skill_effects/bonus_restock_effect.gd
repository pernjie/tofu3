# src/skill_effects/bonus_restock_effect.gd
class_name BonusRestockEffect
extends SkillEffect

## Adds bonus stock to a stall equal to its restock_amount (on top of its current
## stock), then emits stall_restocked so the stall's "Restock:" skills (Pickle,
## Red Bean, Unagi, Magic Mochi) and global ones (Vine Basket) fire for the
## bonus, like every other restock source.
##
## The bonus restock fires on_restock again, which is usually what triggered
## this effect. Skills using it must mark themselves spent before this effect
## runs (e.g. Gourd: increment_state first, then bonus_restock). As a backstop,
## a skill can't re-enter its own bonus_restock while it is resolving.
##
## Effect data:
##   type: "bonus_restock"

static var _resolving: Array[SkillInstance] = []


func execute(context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	var stall = context.stall
	if not stall:
		return SkillEffectResult.failed("No stall in context")
	if skill in _resolving:
		return SkillEffectResult.failed("Bonus restock already resolving for this skill")

	var bonus = stall.get_restock_amount()
	if bonus == 0:
		return SkillEffectResult.failed("Stall has zero restock amount")
	var old_stock = stall.current_stock
	stall.current_stock += bonus

	if BoardSystem.board_view:
		BoardSystem.board_view.refresh_stall_labels(stall)
		BoardSystem.board_view.queue_stall_restocked(stall)

	_resolving.append(skill)
	EventBus.stall_restocked.emit(stall)
	_resolving.erase(skill)

	var result = SkillEffectResult.succeeded()
	result.set_value_changed("stock", old_stock, stall.current_stock)
	return result

# src/skill_conditions/fee_shortfall_condition.gd
class_name FeeShortfallCondition
extends SkillCondition

## Passes when the guest is exactly `amount` Coins short of the charge being checked:
## context.amount (on_pre_fee_check: the Fee, or Oden's extra Coins) minus the guest's
## Coins (GuestInstance.get_effective_money, the value can_afford reads). A guest who can
## afford the charge is 0 short and never passes for amount >= 1; neither does a guest
## further short. Read live, so a second skill on the same check sees the Coins the first
## one gave (two Money Toads give 1 Coin, not 2).
##
## Condition data:
##   type: "fee_shortfall"
##   amount: int or "{parameter_name}" (default 1): the exact shortfall, in Coins
##   target: "self", "target", "guest" (default "guest")

const TYPE: String = "fee_shortfall"


func evaluate(context: TriggerContext, skill: SkillInstance) -> bool:
	var target_entity = context.resolve_target_entity(condition_data.get("target", "guest"), skill)
	if not target_entity is GuestInstance:
		return false
	var guest := target_entity as GuestInstance
	var shortfall: int = context.amount - guest.get_effective_money()
	return shortfall == resolve_int_parameter("amount", skill, 1)

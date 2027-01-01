# src/skill_effects/pay_coins_instead_of_stock_effect.gd
class_name PayCoinsInsteadOfStockEffect
extends SkillEffect

## Offers the guest a deal on this serve: pay N extra Coins and the stall keeps its
## Stock (Oden: "Serve: If the guest can, it pays +1 Coin instead of using Stock.").
##
## Use on on_pre_serve. The effect only records the offer in
## context.service_result["coins_instead_of_stock"]; nothing is charged here, because
## a later on_pre_serve skill may still block the serve and the Fee has not been paid
## yet. ServeResolver._complete_service settles it after charging the Fee: if the guest
## still has N Coins, they pay N more and no Stock is used (no depletion, so no
## Restock and no Restock: triggers); otherwise Stock is used as normal. A blocked
## serve never reaches _complete_service, so it charges nothing and keeps the Stock.
##
## Only Stocked (product) stalls have Stock to waive. On any other operation model
## the effect fails and records nothing, and TurnSystem only reads the key on the
## Stocked serve path, so a Service or Crowd stall charges just its Fee.
##
## Several offers on one serve don't stack: the dearest offer is kept (each one
## waives the same single Stock use).
##
## Effect data:
##   type: "pay_coins_instead_of_stock"
##   amount: int or "{parameter_name}" (extra Coins, default 1)

const RESULT_KEY: String = InterceptResult.COINS_INSTEAD_OF_STOCK


func execute(context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	var amount = resolve_int_parameter("amount", skill, 1)
	if amount <= 0:
		return SkillEffectResult.failed("Amount must be positive")
	if context.service_result.is_empty():
		return SkillEffectResult.failed("No service_result (use on on_pre_serve)")
	if not context.stall or context.stall.get_operation_model() != "product":
		return SkillEffectResult.failed("Only Stocked stalls have Stock to waive")

	var old_offer: int = context.service_result.get(RESULT_KEY, 0)
	context.service_result[RESULT_KEY] = maxi(old_offer, amount)

	var result = SkillEffectResult.succeeded()
	result.set_value_changed(RESULT_KEY, old_offer, context.service_result[RESULT_KEY])
	return result

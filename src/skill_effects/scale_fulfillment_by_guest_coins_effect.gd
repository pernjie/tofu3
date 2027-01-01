# src/skill_effects/scale_fulfillment_by_guest_coins_effect.gd
class_name ScaleFulfillmentByGuestCoinsEffect
extends SkillEffect

## Adds Fulfillment to this serve from the served guest's remaining Coins:
## +bonus per coins_per_bonus Coins, rounded down (Portraits: "Serve: +1 Fulfillment for
## every 3 / 2 / 1 Coins the guest has left after the Fee").
##
##   service_result.fulfillment_bonus += floor(remaining_coins / coins_per_bonus) * bonus
##
## It adds to fulfillment_bonus, so it stacks additively with the stall's own Fulfillment
## (Moonlit, Smelly and the other Fulfillment modifiers) and with every other on_pre_serve
## bonus. TurnSystem applies the serve's fulfillment_multiplier to the total, so a
## Bewitched serve that fulfills nothing also gets no Coin bonus. on_pre_fulfill
## modifiers (Refreshed's x2, Spooked's -1) then apply to the total too.
##
## Fee timing: use on on_pre_serve. Nothing has been charged yet: no stall charges its
## Fee on entry (StallInstance.can_serve_guest only checks the guest can afford it), and
## TurnSystem charges it with guest.spend_money(stall.get_cost_to_guest()) right after
## fulfilling the need (_resolve_service_for_guest for Service / Crowd stalls,
## _complete_service for Stocked ones). So "remaining" Coins are read as
## guest.get_money_after_spending(live Fee): the Coins left once that Fee is paid,
## with the Fee as modified on the stall right now. Nothing is deducted here, so the
## Fee is subtracted exactly once. If the guest can no longer afford the Fee (they lost
## Coins while being served), spend_money charges nothing and this reads their Coins
## as they are. Coins don't change between on_pre_serve and the Fee (no on_pre_fulfill
## skill moves Coins), and other pending charges, such as a pay_coins_instead_of_stock
## offer settled after the Fee, are not subtracted.
##
## Effect data:
##   type: "scale_fulfillment_by_guest_coins"
##   coins_per_bonus: int or "{parameter_name}" (Coins per step, default 1, must be >= 1)
##   bonus: int or "{parameter_name}" (Fulfillment per step, default 1)
##   after_fee: bool (default true) read the Coins left after the stall's live Fee;
##     false reads the guest's Coins before paying it


func execute(context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	if context.service_result.is_empty():
		return SkillEffectResult.failed("No service_result (use on on_pre_serve)")
	var guest: GuestInstance = context.guest
	if not guest:
		return SkillEffectResult.failed("No served guest")
	var coins_per_bonus: int = resolve_int_parameter("coins_per_bonus", skill, 1)
	if coins_per_bonus < 1:
		return SkillEffectResult.failed("coins_per_bonus must be at least 1")
	var bonus_per_step: int = resolve_int_parameter("bonus", skill, 1)

	var fee: int = 0
	if resolve_bool_parameter("after_fee", skill, true) and context.stall:
		fee = context.stall.get_cost_to_guest()
	var remaining_coins: int = maxi(guest.get_money_after_spending(fee), 0)
	@warning_ignore("integer_division")
	var bonus: int = (remaining_coins / coins_per_bonus) * bonus_per_step  # floor: both >= 0

	var old_bonus: int = context.service_result.get(InterceptResult.FULFILLMENT_BONUS, 0)
	context.service_result[InterceptResult.FULFILLMENT_BONUS] = old_bonus + bonus

	var result = SkillEffectResult.succeeded()
	result.set_value_changed("fulfillment_bonus", old_bonus, old_bonus + bonus)
	return result

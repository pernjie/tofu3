# src/skill_effects/spread_money_effect.gd
class_name SpreadMoneyEffect
extends SkillEffect

## Spreads the target guest's remaining Coins to the other guests on the street,
## a few at a time, re-picking the recipient before every step. A transfer: each
## Coin given leaves the target guest.
##
## Effect data:
##   type: "spread_money"
##   target: the guest whose Coins are spread (default "guest", the context guest)
##   amount_per_step: int or "{parameter_name}" (Coins per step, default 1; the last
##                    step gives what is left)
##   order: "poorest_first" (default): each step goes to the recipient with the
##          fewest Coins at that moment, so recipients catch up, then alternate
##   tiebreak: "furthest_along" (default): among recipients tied on Coins, the one
##             furthest along the route (highest path_index) first. Remaining ties
##             fall back to arrival order (BoardSystem.active_guests)
##   include_beasts: bool (default false): whether Beasts can receive Coins
##
## Recipients: BoardSystem.get_present_guests() minus the target guest, so guests
## ascending in the same sweep, banished or leaving the route are never paid.
## No Coins or no recipients: nothing moves and the effect fails (the Coins fizzle).
## Coins change the same way as give_money / steal_money (current_money directly,
## reported in the result); there is no Coin event or animation.

const ORDER_POOREST_FIRST: String = "poorest_first"
const TIEBREAK_FURTHEST_ALONG: String = "furthest_along"


func execute(context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	var amount_per_step := resolve_int_parameter("amount_per_step", skill, 1)
	if amount_per_step <= 0:
		return SkillEffectResult.failed("amount_per_step must be positive")

	var order := resolve_string_parameter("order", skill, ORDER_POOREST_FIRST)
	if order != ORDER_POOREST_FIRST:
		push_warning("SpreadMoneyEffect: unknown order '%s'" % order)
		return SkillEffectResult.failed("Unknown order: %s" % order)

	var tiebreak := resolve_string_parameter("tiebreak", skill, TIEBREAK_FURTHEST_ALONG)
	if tiebreak != TIEBREAK_FURTHEST_ALONG:
		push_warning("SpreadMoneyEffect: unknown tiebreak '%s'" % tiebreak)
		return SkillEffectResult.failed("Unknown tiebreak: %s" % tiebreak)

	var target_entity = resolve_target(context, skill)
	if not target_entity or not target_entity is GuestInstance:
		return SkillEffectResult.failed("No valid guest target")
	var giver: GuestInstance = target_entity

	var coins := giver.get_effective_money()
	if coins <= 0:
		return SkillEffectResult.failed("Target has no Coins to spread")

	var recipients := _get_recipients(giver, resolve_bool_parameter("include_beasts", skill, false))
	if recipients.is_empty():
		return SkillEffectResult.failed("No other guests to receive Coins")

	var result := SkillEffectResult.succeeded()
	var old_money := giver.current_money
	while coins > 0:
		var step := mini(amount_per_step, coins)
		var recipient := _pick_poorest(recipients)
		giver.current_money -= step
		recipient.current_money += step
		coins -= step
		result.add_modified_target(recipient)

	result.add_modified_target(giver)
	result.set_value_changed("money", old_money, giver.current_money)
	return result


func _get_recipients(giver: GuestInstance, include_beasts: bool) -> Array[GuestInstance]:
	var recipients: Array[GuestInstance] = []
	for guest in BoardSystem.get_present_guests():
		if guest == giver:
			continue
		if guest.is_mythical_beast() and not include_beasts:
			continue
		recipients.append(guest)
	return recipients


static func _pick_poorest(recipients: Array[GuestInstance]) -> GuestInstance:
	## Fewest Coins, then furthest along the route; the first such guest in arrival
	## order wins any remaining tie (strict comparisons keep the earlier one).
	var best: GuestInstance = recipients[0]
	for guest in recipients:
		var coins := guest.get_effective_money()
		var best_coins := best.get_effective_money()
		if coins < best_coins or (coins == best_coins and guest.path_index > best.path_index):
			best = guest
	return best


# src/skill_effects/repeat_service_effect.gd
class_name RepeatServiceEffect
extends SkillEffect

## Offers the served guest another round at this Service stall once this serve is done
## (Hotpot: "Serve: If this fed the guest, it still needs Food and it can pay the Fee, serve
## it another round.").
##
## Use on on_pre_serve. The effect only records the offer in
## context.service_result["repeat_service"]; the guest has not been fulfilled or charged
## yet, and a later on_pre_serve skill may still block the serve. TurnSystem settles it
## in SERVICE_RESOLUTION, after this round has fulfilled the need, charged the live Fee
## and fired its Serve: / Need fulfilled: triggers (_execute_service_resolution, Phase 3):
## the guest stays seated and starts a fresh round (full service duration, Elder's
## multiplier included) only if they are still on the street and not Ascending or
## Banished, the round fulfilled something (its serve's actual fulfillment, after
## on_pre_fulfill: a Fulfillment-0, Bewitched or Numb round fulfills 0 and never repeats, so
## an always-affordable empty round can't hold the seat forever), the stall can still
## serve them (TurnSystem._starts_another_round:
## StallInstance.can_serve_guest for the need, the live Fee and a seat, which the guest
## keeps) and the stall is not Closed. Entry refusals (on_pre_enter_stall: Wet, Trance, a
## Noble at a Free stall, the Taster) are not re-run, since the guest is not entering.
## Otherwise they leave as usual. A blocked serve (Closed) never offers a round.
##
## The new round is not a new entry: no Enter: triggers fire (a Drunkard does not reset
## the stall again) and the one-visit rule does not apply (it is the same visit). The
## round ticks from the next turn, so it lasts its full duration.
##
## Only Service stalls seat guests for timed rounds. On any other operation model the
## effect fails and records nothing, and TurnSystem only settles the offer on Service
## stalls.
##
## Effect data:
##   type: "repeat_service"

const RESULT_KEY: String = InterceptResult.REPEAT_SERVICE


func execute(context: TriggerContext, _skill: SkillInstance) -> SkillEffectResult:
	if context.service_result.is_empty():
		return SkillEffectResult.failed("No service_result (use on on_pre_serve)")
	if not context.stall or context.stall.get_operation_model() != "service":
		return SkillEffectResult.failed("Only Service stalls serve in rounds")

	var old_offer: bool = context.service_result.get(RESULT_KEY, false)
	context.service_result[RESULT_KEY] = true

	var result = SkillEffectResult.succeeded()
	result.set_value_changed(RESULT_KEY, old_offer, true)
	return result

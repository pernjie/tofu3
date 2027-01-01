# src/skill_effects/multi_hit_serve_effect.gd
class_name MultiHitServeEffect
extends SkillEffect

## Turns this serve into a course of N hits: the serve's Fulfillment lands N times, each hit a
## separate fulfillment (Sushi: "Serves 3 pieces of 1 Fulfillment each.").
##
## Use on on_pre_serve. The effect only records the hit count in
## context.service_result["hits"]; a later on_pre_serve skill may still block the serve.
## TurnSystem settles it (_serve_follow_up_hits), on every operation model:
## - Once per visit: on_pre_serve (so Bewitched, Closed and Fulfillment bonuses are decided
##   once and apply to every hit), the live Fee, the Stock use, the need type the stall
##   resolves for the guest, and the Serve: (on_serve) and Depleted triggers after the
##   last hit.
## - Per hit: board_system.fulfill_guest_need (on_pre_fulfill: Refreshed doubles each
##   hit, Numb lowers each hit and spends a stack while Food remains), then, if the
##   hit fulfilled anything, guest_need_fulfilled (Need fulfilled: triggers: the Monkey
##   King clones, Tengu flips, the Tea Master Ascends on exactly 2) before the next hit.
## The first hit resolves with the Fee like any serve; the follow-up hits resolve when the
## serve's events are emitted, each right after the previous hit's Need fulfilled:
## triggers. The course is forced: a hit on a need that is already full fulfills nothing
## (GuestInstance.fulfill_need) and the guest keeps eating while it has other needs. It
## stops early only when the guest can no longer take a hit
## (ServeResolver._can_take_next_hit): Banished, Ascending (all needs met or force_ascend),
## exiting, off the street, or out of this stall.
##
## Several offers on one serve don't stack: the longest course is kept.
##
## Effect data:
##   type: "multi_hit_serve"
##   hits: int or "{parameter_name}" (hits per serve, default 1; must be at least 1)

const RESULT_KEY: String = InterceptResult.HITS


func execute(context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	var hits = resolve_int_parameter("hits", skill, 1)
	if hits < 1:
		return SkillEffectResult.failed("A serve needs at least 1 hit")
	if context.service_result.is_empty():
		return SkillEffectResult.failed("No service_result (use on on_pre_serve)")

	var old_hits: int = context.service_result.get(RESULT_KEY, 1)
	context.service_result[RESULT_KEY] = maxi(old_hits, hits)

	var result = SkillEffectResult.succeeded()
	result.set_value_changed(RESULT_KEY, old_hits, context.service_result[RESULT_KEY])
	return result

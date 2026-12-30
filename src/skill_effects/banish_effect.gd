# src/skill_effects/banish_effect.gd
class_name BanishEffect
extends SkillEffect

## Banishes a guest from the board (forced removal, no reputation penalty).
## The guest is marked for banishment; _flush_and_sweep handles the rest.
##
## Optional threshold and fallback (Hanzaki):
##   conditions: the Banish is attempted only when every condition passes (same
##     format and context as skill conditions)
##   fallback_effects: run instead when the Banish does not happen, either
##     because a condition failed or because an on_pre_banish skill blocked it
##     (Samurai). Not run when there is no guest or the guest is already exiting.
##     With fallback_effects the effect succeeds whenever the Banish or the
##     fallback ran, even if every fallback effect was itself blocked (Samurai
##     ignores statuses), so an Encounter still counts. Fallback effects must
##     resolve immediately (deferred choice requests are not forwarded).
##
## Effect data:
##   type: "banish"
##   target: "guest" (resolved from trigger context)
##   conditions: Array of condition dicts (optional)
##   fallback_effects: Array of effect dicts (optional)
##
## The nested conditions and fallback effects are built once, when this effect
## is built (it is shared per definition, see SkillEffect), and never change.

var _conditions: Array[SkillCondition] = []
var _fallback_effects: Array[SkillEffect] = []


func _init(data: Dictionary = {}) -> void:
	super(data)
	_conditions = SkillConditionFactory.create_all(effect_data.get("conditions", []))
	_fallback_effects = SkillEffectFactory.create_all(effect_data.get("fallback_effects", []))


func execute(context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	var guest = context.guest
	if not guest:
		return SkillEffectResult.failed("No guest in context")

	if guest.is_exiting:
		return SkillEffectResult.failed("Guest already exiting")

	var meets_threshold = SkillConditionFactory.evaluate_all(_conditions, context, skill)

	if meets_threshold and BoardSystem.banish_guest(guest):
		print("[Banish] Guest: %s" % guest.definition.id)
		var banished = SkillEffectResult.succeeded()
		banished.add_modified_target(guest)
		banished.set_value_changed("banished", false, true)
		return banished

	var reason = "Banishment was blocked" if meets_threshold else "Banish conditions not met"
	if _fallback_effects.is_empty():
		return SkillEffectResult.failed(reason)

	print("[Banish] Not banished (%s), fallback for: %s" % [reason, guest.definition.id])
	var result = SkillEffectResult.succeeded()
	result.set_value_changed("banished", false, false)
	for effect in _fallback_effects:
		var fallback_result = effect.execute(context, skill)
		for target in fallback_result.modified_targets:
			result.add_modified_target(target)
	return result

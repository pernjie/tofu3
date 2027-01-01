# src/skill_effects/chance_block_fulfillment_effect.gd
class_name ChanceBlockFulfillmentEffect
extends SkillEffect

## Rolls a random chance to block fulfillment while allowing service to proceed.
## Sets service_result.fulfillment_multiplier = 0.0 on the TriggerContext, which
## TurnSystem applies to the stall's Fulfillment plus every on_pre_serve fulfillment_bonus,
## so the serve fulfills nothing, bonuses included (Zen Garden, Mochi, Portraits).
## Unlike chance_block_service, the guest still pays and the stall still serves.
##
## Effect data:
##   type: "chance_block_fulfillment"
##   chance: float or "{parameter_name}" (0.0 to 1.0)


func execute(context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	var chance = resolve_float_parameter("chance", skill, 0.25)

	if GameRng.chance(GameRng.EFFECTS, chance):
		context.service_result[InterceptResult.FULFILLMENT_MULTIPLIER] = 0.0
		print("[Charm] Blocked fulfillment! Guest: %s, Stall: %s (chance: %.0f%%)" % [
			context.guest.definition.id if context.guest else "unknown",
			context.stall.definition.id if context.stall else "unknown",
			chance * 100.0
		])
		var result = SkillEffectResult.succeeded()
		result.set_value_changed("fulfillment_blocked", false, true)
		return result

	return SkillEffectResult.succeeded()

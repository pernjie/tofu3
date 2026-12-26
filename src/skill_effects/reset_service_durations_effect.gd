# src/skill_effects/reset_service_durations_effect.gd
class_name ResetServiceDurationsEffect
extends SkillEffect

## Resets service_turns_remaining for the guests being served at the context
## stall (the stall the triggering guest just entered). Guests in other stalls
## are untouched. Each guest's timer is recalculated from the stall's base
## duration and their own service_duration_multiplier stat.
##
## Effect data:
##   type: "reset_service_durations"


func execute(context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	var stall: StallInstance = context.stall
	if not stall:
		return SkillEffectResult.failed("No stall in context")

	var reset_count: int = 0
	for guest in stall.current_occupants:
		# Don't reset the guest who triggered this (they just entered)
		if guest == context.guest:
			continue
		if guest.current_stall != stall:
			continue

		if BoardSystem.reset_guest_service(guest):
			reset_count += 1

	if reset_count == 0:
		return SkillEffectResult.failed("No guests to reset")

	var result = SkillEffectResult.succeeded()
	result.set_value_changed("guests_reset", 0, reset_count)
	return result

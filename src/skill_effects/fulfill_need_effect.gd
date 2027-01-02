# src/skill_effects/fulfill_need_effect.gd
class_name FulfillNeedEffect
extends SkillEffect

## Directly fulfills a need on a target guest or area.
##
## Effect data:
##   type: "fulfill_need"
##   target: "self", "target", "guest", "adjacent_guests"
##   need_type: string: food, joy; "context" (TriggerContext.CONTEXT_NEED): the need the
##              trigger is about (a Serve:'s served need, Lively); or "random": one of
##              the guest's unmet needs (GameRng.EFFECTS)
##   exclude_need_type: string (optional): a need never picked, "context" or a need name
##              (Fusion: "random" except "context" = one of the guest's other needs)
##   amount: int, "{parameter_name}", or "remaining" (fulfills all remaining of that need)
##   range, exclude_guest, include_beasts, max_targets: area options for "adjacent_guests"
##          (see SkillEffect "Area targeting": centred on the owning stall's slot, or on
##          the context guest's tile, which is skipped). A max_targets pick only counts
##          guests with the need to fulfill (_fulfillable_needs)
##
## Single target and area differ only in which guests they reach; every guest hit
## goes through _fulfill_guest(), so "random" (one GameRng.EFFECTS draw per guest),
## "remaining" and the encounter benefit_multiplier apply the same way on both. A guest
## with nothing to fulfill (no such need left, or leaving this sweep: Banished, Ascending)
## is skipped, a no-op and never a failure.

const RANDOM_NEED: String = "random"


func execute(context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	var need_type = resolve_string_parameter("need_type", skill, "")
	if need_type.is_empty():
		return SkillEffectResult.failed("No need_type specified")

	var use_remaining = _is_remaining_amount(skill)
	var amount = 0 if use_remaining else resolve_int_parameter("amount", skill, 1)

	var guests: Array[GuestInstance] = []
	if is_area_target():
		if not BoardSystem.board:
			return SkillEffectResult.failed("No board available")
		guests = resolve_area_guests(context, skill,
				func(guest: GuestInstance) -> bool: return not _fulfillable_needs(guest, context, skill).is_empty())
	else:
		var target_entity = resolve_target(context, skill)
		if not target_entity:
			return SkillEffectResult.failed("No valid target")
		if not target_entity is GuestInstance:
			return SkillEffectResult.failed("Target is not a guest")
		guests.append(target_entity)

	var result = SkillEffectResult.succeeded()
	for guest in guests:
		_fulfill_guest(guest, amount, use_remaining, context, skill, result)
	return result


func _is_remaining_amount(skill: SkillInstance) -> bool:
	var raw = effect_data.get("amount", 1)
	var resolved = resolve_parameter(raw, skill)
	return resolved is String and resolved == "remaining"


func _fulfill_guest(guest: GuestInstance, amount: int, use_remaining: bool,
		context: TriggerContext, skill: SkillInstance, result: SkillEffectResult) -> void:
	## Fulfill one guest's need: pick the need (_fulfillable_needs; "random" draws here),
	## resolve "remaining", scale by the encounter benefit, then fulfill and notify.
	var needs := _fulfillable_needs(guest, context, skill)
	if needs.is_empty():
		return
	var resolved_need_type: String = needs[0]
	if resolve_string_parameter("need_type", skill, "") == RANDOM_NEED:
		resolved_need_type = GameRng.pick_random(GameRng.EFFECTS, needs)
	var final_amount = guest.get_remaining_need(resolved_need_type) if use_remaining else amount
	if final_amount <= 0:
		return
	final_amount = scale_encounter_benefit(final_amount, context)

	var old_value = guest.get_remaining_need(resolved_need_type)
	var source = skill.owner if skill else null
	var fulfilled = BoardSystem.fulfill_and_notify(guest, resolved_need_type, final_amount, source)
	if fulfilled > 0:
		result.add_modified_target(guest)
	# values_changed is a single-target record (one key per stat); area results
	# report the guests hit through modified_targets only.
	if not is_area_target():
		result.set_value_changed(resolved_need_type, old_value, guest.get_remaining_need(resolved_need_type))


func _fulfillable_needs(guest: GuestInstance, context: TriggerContext, skill: SkillInstance) -> Array[String]:
	## The needs this effect could fulfill on guest, in the guest's need order, without
	## drawing: "random" -> every unmet need but the excluded one; any other need_type ->
	## that need if it is unmet. Empty when there is none, or the guest is leaving this
	## sweep (is_exiting: Banished or Ascending, as area targeting skips it).
	var result: Array[String] = []
	if guest.is_exiting:
		return result
	var excluded := context.resolve_need(resolve_string_parameter("exclude_need_type", skill, ""))
	var need_type := resolve_string_parameter("need_type", skill, "")
	if need_type == RANDOM_NEED:
		for key: String in guest.current_needs:
			if key != excluded and guest.get_remaining_need(key) > 0:
				result.append(key)
		return result
	var resolved := context.resolve_need(need_type)
	if not resolved.is_empty() and resolved != excluded and guest.get_remaining_need(resolved) > 0:
		result.append(resolved)
	return result

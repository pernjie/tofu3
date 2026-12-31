# src/skill_effects/fulfill_need_effect.gd
class_name FulfillNeedEffect
extends SkillEffect

## Directly fulfills a need on a target guest or area.
##
## Effect data:
##   type: "fulfill_need"
##   target: "self", "target", "guest", "adjacent_guests"
##   need_type: string (food, joy, or "random" to pick a random unfulfilled need)
##   amount: int, "{parameter_name}", or "remaining" (fulfills all remaining of that need)
##   range, exclude_guest, include_beasts: area options for "adjacent_guests"
##          (see SkillEffect "Area targeting": centred on the owning stall's walkway
##          tile, or on the context guest's tile, which is skipped)
##
## Single target and area differ only in which guests they reach; every guest hit
## goes through _fulfill_guest(), so "random" (one GameRng.EFFECTS draw per guest),
## "remaining" and the encounter benefit_multiplier apply the same way on both.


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
		guests = resolve_area_guests(context, skill)
	else:
		var target_entity = resolve_target(context, skill)
		if not target_entity:
			return SkillEffectResult.failed("No valid target")
		if not target_entity is GuestInstance:
			return SkillEffectResult.failed("Target is not a guest")
		guests.append(target_entity)

	var result = SkillEffectResult.succeeded()
	for guest in guests:
		_fulfill_guest(guest, need_type, amount, use_remaining, context, skill, result)
	return result


func _is_remaining_amount(skill: SkillInstance) -> bool:
	var raw = effect_data.get("amount", 1)
	var resolved = resolve_parameter(raw, skill)
	return resolved is String and resolved == "remaining"


func _fulfill_guest(guest: GuestInstance, need_type: String, amount: int, use_remaining: bool,
		context: TriggerContext, skill: SkillInstance, result: SkillEffectResult) -> void:
	## Fulfill one guest's need: resolve "random" and "remaining" for this guest,
	## scale by the encounter benefit, then fulfill and notify. A guest with
	## nothing to fulfill is skipped (a no-op, never a failure).
	var resolved_need_type := _resolve_need_type(guest, need_type)
	if resolved_need_type.is_empty():
		return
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


func _resolve_need_type(guest: GuestInstance, need_type: String) -> String:
	## need_type for this guest: "random" picks one of its unfulfilled needs
	## (GameRng.EFFECTS), "" when it has none left; any other value as is.
	if need_type != "random":
		return need_type
	var unfulfilled: Array[String] = []
	for key in guest.current_needs:
		if guest.current_needs[key] > 0:
			unfulfilled.append(key)
	if unfulfilled.is_empty():
		return ""
	return GameRng.pick_random(GameRng.EFFECTS, unfulfilled)

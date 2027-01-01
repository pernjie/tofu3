# src/skill_effects/consume_status_stacks_effect.gd
class_name ConsumeStatusStacksEffect
extends SkillEffect

## Spends stacks of a status: the building block of "trigger" (charge) statuses.
## Put it last in a status's granted skill, so each time that skill fires the
## status loses `amount` stacks and is removed at 0 (BoardSystem.consume_status_stacks:
## stack-change or removal visual, status_stack_changed / status_removed event).
## Works on any trigger type; the skill's conditions decide what counts as a trigger.
##
## The spend waits until the current trigger call finishes (TriggerSystem.after_trigger):
## the firing skill's own effects (the block, the -1) always apply, including on the
## last stack, and every other skill on the same trigger still sees the status
## (e.g. Zen Garden's "guest has a debuff" on the serve that spends the last
## Bewitched). The status is gone before the next trigger call.
##
## Effect data:
##   type: "consume_status_stacks"
##   status_id: string or "{parameter_name}" (optional; default: the status that
##              granted this skill, SkillInstance.granted_by_status_id)
##   amount: int, "{parameter_name}" or "all" (default 1). "all" spends every stack
##              the status has when the spend runs (Hopscotch: every skip is used up
##              on the one move it lengthened)
##   target: "self" (default), "target", "guest" — whose status is spent
##   unless_blocked_by_other: bool (default false; on_pre_enter_stall only) — keep
##              the stacks if another skill also blocked this entry attempt
##              (entry_result.blocked_by, read after the trigger resolves, so skill
##              order doesn't matter). Wet uses it: it is spent only on a stall the
##              guest would otherwise have entered, never on a Closed stall or a
##              Free stall the Noble refuses anyway.

const SPEND_ALL := "all"


func execute(context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	var status_id = resolve_string_parameter("status_id", skill, "")
	if status_id.is_empty() and skill:
		status_id = skill.granted_by_status_id
	if status_id.is_empty():
		return SkillEffectResult.failed("No status_id and the skill was not granted by a status")

	var raw_amount: Variant = effect_data.get("amount")
	var spend_all: bool = raw_amount is String and raw_amount == SPEND_ALL
	var amount: int = 0 if spend_all else resolve_int_parameter("amount", skill, 1)
	if not spend_all and amount <= 0:
		return SkillEffectResult.failed("amount must be positive")

	var target_entity = resolve_target(context, skill)
	if not target_entity:
		return SkillEffectResult.failed("No valid target")

	var instance = target_entity.get_status(status_id)
	if not instance:
		return SkillEffectResult.failed("Target has no %s" % status_id)

	var unless_blocked_by_other: bool = effect_data.get("unless_blocked_by_other", false)

	# Bound to this instance: if it is cleansed (or cleansed and re-applied) before
	# the trigger call finishes, BoardSystem.consume_status_stacks is a no-op.
	TriggerSystem.after_trigger(func() -> void:
		if unless_blocked_by_other and _blocked_by_other(context, skill):
			return
		BoardSystem.consume_status_stacks(target_entity, instance, instance.stacks if spend_all else amount))

	var result = SkillEffectResult.succeeded()
	result.add_modified_target(target_entity)
	result.set_value_changed("%s_stacks" % status_id, instance.stacks,
			0 if spend_all else maxi(instance.stacks - amount, 0))
	return result


static func _blocked_by_other(context: TriggerContext, skill: SkillInstance) -> bool:
	for blocker in context.entry_result.get(InterceptResult.BLOCKED_BY, []):
		if blocker != skill:
			return true
	return false

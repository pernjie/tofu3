# src/skill_effects/set_form_effect.gd
class_name SetFormEffect
extends SkillEffect

## Changes how the skill's owner guest looks (its form) without changing any of its numbers: the
## Spider Lady's Midnight: skill turns her into her spider form. The form is a name from the
## guest's looks (assets/models/guest_props.json); views that have no such look ignore it.
##
## Effect data:
##   type: "set_form"
##   form: string (the form to change into, e.g. "midnight")


func execute(_context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	var form: String = resolve_string_parameter("form", skill, "")
	if form.is_empty():
		return SkillEffectResult.failed("No form specified")
	var guest = skill.owner as GuestInstance
	if not guest:
		return SkillEffectResult.failed("Skill owner is not a guest")
	if guest.form == form:
		return SkillEffectResult.succeeded()
	guest.form = form
	if BoardSystem.board_view:
		BoardSystem.board_view.queue_guest_form_changed(guest, form)
	var result = SkillEffectResult.succeeded()
	result.add_modified_target(guest)
	return result

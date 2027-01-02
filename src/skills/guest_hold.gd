# src/skills/guest_hold.gd
class_name GuestHold
extends RefCounted

## Whether a guest is held in place: it owns an active passive skill with a "hold" effect
## (HoldEffect, on the shared "hold" skill), from whatever gave it (a status such as the entry
## wait's "waiting"). A held guest doesn't move: the movement phases skip it before anything
## about its move resolves (no on_pre_move, no step, no Moved). How long the hold lasts is its
## source's business (the "waiting" status: a "time" status, 1 turn per stack).


static func is_held(guest: GuestInstance) -> bool:
	for skill: SkillInstance in TriggerSystem.get_active_skills(SkillTriggers.PASSIVE):
		if skill.owner != guest:
			continue
		for effect_data: Dictionary in skill.definition.effects:
			if effect_data.get("type", "") == HoldEffect.TYPE:
				return true
	return false

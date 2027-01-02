# src/skill_effects/hold_effect.gd
class_name HoldEffect
extends SkillEffect

## Keeps the owning guest where it stands ("Doesn't move."): GUEST_MOVEMENT (and, for a Beast,
## BEAST_MOVEMENT) skips it, so it takes no step, fires no on_pre_move (Lost rolls nothing and
## spends no stack) and emits no Moved (a pending Hopscotch skip is kept for its next real
## move). Everything else still reaches it: it enters stalls, is Encountered, and areas, auras
## and spells act on it. Lives on a "passive" skill owned by a guest (the shared "hold" skill,
## granted by the "waiting" status the entry wait applies; a status that stops guests for a
## turn can grant it too): it never fires; GuestHold.is_held reads it.
##
## Effect data:
##   type: "hold"

const TYPE: String = "hold"


func execute(_context: TriggerContext, _skill: SkillInstance) -> SkillEffectResult:
	## Passive: read by GuestHold, nothing happens when run.
	return SkillEffectResult.succeeded()

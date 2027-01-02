# src/skill_effects/entry_wait_effect.gd
class_name EntryWaitEffect
extends SkillEffect

## Lets a guest that can't enter the owning stall only because it is full or out of Stock wait
## in front of it for a few turns instead of passing it ("When a guest can't enter this stall
## because it's full or out of Stock, the guest waits there for up to 2 turns."). Lives on a
## "passive" skill owned by a stall (the shared "entry_wait" skill, granted by the Usher
## Imp's status; an enhancement could add it too): it never fires; EntryWait adds up
## get_turns() over every active passive skill its stall owns, and TurnSystem's STALL_ENTRY
## runs the wait (see EntryWait).
##
## Effect data:
##   type: "entry_wait"
##   turns: int or "{parameter_name}" (default 2): how many turns a guest may wait
##   status_id: the guest status that holds a waiting guest in place while it waits, applied
##              with one stack per turn of the wait (a "time" status granting the "hold"
##              skill: "waiting")

const TYPE: String = "entry_wait"


func get_turns(skill: SkillInstance) -> int:
	return maxi(0, resolve_int_parameter("turns", skill, 2))


func get_status_id(skill: SkillInstance) -> String:
	return resolve_string_parameter("status_id", skill)


func execute(_context: TriggerContext, _skill: SkillInstance) -> SkillEffectResult:
	## Passive: read by EntryWait, nothing happens when run.
	return SkillEffectResult.succeeded()

# src/skill_conditions/every_n_turns_condition.gd
class_name EveryNTurnsCondition
extends SkillCondition

## Periodic gate: passes on every Nth turn of the Night (turns N, 2N, 3N...).
## Put it on a turn trigger ("on_turn_end" fires at turn end, "on_turn_start" at
## turn start) to build "Every N turns: ..." cards from data.
##
## The count is the Night's own turn number (TurnSystem.current_turn: 1 on a
## Night's first turn, back to 1 every Night), so the countdown restarts each
## Night by construction and does not depend on when the owner was placed: a
## card placed on turn 2 with period 3 first fires on turn 3. No skill state to
## keep or reset.
##
## Condition data:
##   type: "every_n_turns"
##   period: int or "{parameter_name}" (default 1; values below 1 count as 1)
##
## Countdown: get_turns_until_met() (via SkillInstance.get_turns_until_trigger())
## is how many turns after the current one the next firing turn is, 0 on a
## firing turn.


func evaluate(_context: TriggerContext, skill: SkillInstance) -> bool:
	return get_turns_until_met(skill) == 0


func get_turns_until_met(skill: SkillInstance) -> int:
	return turns_until(get_period(skill), TurnSystem.current_turn)


func get_period(skill: SkillInstance) -> int:
	return maxi(resolve_int_parameter("period", skill, 1), 1)


func get_turn_signature(skill: SkillInstance, turn: int) -> Variant:
	## Firing turns repeat every period, so turns in the same phase (turn modulo period)
	## see the same firing turns from then on.
	return posmod(turn, get_period(skill))


static func turns_until(period: int, turn: int) -> int:
	## Turns from `turn` to the next turn that is a multiple of `period`
	## (0 when `turn` is one). Before the Night's first turn (turn 0) the next
	## firing turn is turn `period`.
	var step := maxi(period, 1)
	var next_turn := ceili(float(maxi(turn, 1)) / step) * step
	return next_turn - turn

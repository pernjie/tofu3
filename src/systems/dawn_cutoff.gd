# src/systems/dawn_cutoff.gd
class_name DawnCutoff
extends RefCounted

## Decides when TurnSystem must cut a Night off at Dawn. TurnSystem._check_dawn asks once
## per turn, after TURN_END; TurnSystem._bring_dawn then ends the Night. Two cutoffs, both
## reset at the start of every Night (reset()):
##   - The turn cap (TurnSystem.DawnReason.TURN_CAP), the last-resort backstop against a
##     Night that never ends: Dawn comes at the end of the turn max_turns_after_midnight
##     turns after the one Midnight struck on. Turns before Midnight need no cap: the
##     guest queue only shrinks (one arrival per turn, nothing refills it) and Midnight
##     strikes at the latest on the turn it empties. Only a bug gets here, so TurnSystem
##     logs an error and the simulator flags the run.
##   - The fast-forward (TurnSystem.DawnReason.REPEATED_STATE, normal play): once nothing
##     more can arrive, an end-of-turn state (NightStateSnapshot) that repeats an earlier
##     one of this Night (NightLoopDetector) means the street replays the same turns
##     forever.

## Turns a Night may run after the turn Midnight struck on. Nights normally take 11 to 15
## turns in all.
const MAX_TURNS_AFTER_MIDNIGHT: int = 40

## The cap in use: MAX_TURNS_AFTER_MIDNIGHT. Only tests lower it (test_base.gd restores
## it); reset() leaves it alone.
var max_turns_after_midnight: int = MAX_TURNS_AFTER_MIDNIGHT
## The turn whose GUEST_SPAWN struck Midnight this Night; -1 before Midnight.
var midnight_turn: int = -1
# End-of-turn snapshots for the fast-forward; reset each Night.
var _loop_detector := NightLoopDetector.new()


func reset() -> void:
	## A new Night: Midnight is still to come and no snapshot is kept.
	midnight_turn = -1
	_loop_detector.reset()


func record_midnight(turn: int) -> void:
	midnight_turn = turn


func is_turn_cap_reached(turn: int) -> bool:
	## Whether the end of turn `turn` is max_turns_after_midnight turns after Midnight's.
	return midnight_turn >= 0 and turn - midnight_turn >= max_turns_after_midnight


func find_repeated_turn(board_system, turn: int, nothing_to_arrive: bool) -> int:
	## The fast-forward: the earlier turn of this Night whose end-of-turn state turn `turn`
	## repeats, or -1. States are only compared while nothing_to_arrive holds (no guest can
	## arrive on its own and a core guest still holds the Night open: see
	## TurnSystem._check_dawn); otherwise the snapshots kept so far are discarded.
	if not nothing_to_arrive:
		_loop_detector.reset()
		return -1
	return _loop_detector.observe(board_system, turn)


func get_snapshot_count() -> int:
	return _loop_detector.get_snapshot_count()

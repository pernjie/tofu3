# src/systems/night_loop_detector.gd
class_name NightLoopDetector
extends RefCounted

## Detects a Night that can never change again, for TurnSystem's fast-forward to Dawn.
##
## DawnCutoff (for TurnSystem._check_dawn) calls observe() at the end of every turn once
## nothing more can arrive (see TurnSystem.has_pending_arrivals) and reset() at the start
## of each Night and whenever arrivals are pending again. observe() takes the turn's NightStateSnapshot and returns
## the earlier turn of this Night that had the very same snapshot, if any.
##
## Why a repeat proves the Night is stuck: the snapshot holds everything that carries from
## one turn to the next (NightStateSnapshot), the turn number included as far as skills
## read it. Turns are a deterministic function of that state, the player's plays and the
## dice. A card play changes the snapshot for good (the card leaves the hand and never
## returns during a Night), so equal snapshots also mean the player played nothing in
## between. Dice are the remaining input: the snapshot leaves GameRng's stream states out,
## so instead every snapshot seen so far is discarded whenever a stream was drawn from
## since the last one (a chance roll could go the other way next time). With no rolls and
## no plays in between, the street replays the same turns forever: only the player's
## future plays could break the loop.

var _seen: Dictionary = {}  # snapshot text -> the turn it was first seen
var _rng_state: Dictionary = {}  # GameRng.get_state() at the last observe()


func reset() -> void:
	## Forget every snapshot (a new Night, or arrivals pending again).
	_seen.clear()
	_rng_state = {}


func observe(board_system, turn: int) -> int:
	## Record the state at the end of `turn`. Returns the earlier turn with the same
	## state, or -1 if this state is new (or dice were rolled since the last observe()).
	var rng_state := GameRng.get_state()
	if rng_state != _rng_state:
		_seen.clear()
		_rng_state = rng_state
	var snapshot := NightStateSnapshot.capture(board_system, turn)
	if _seen.has(snapshot):
		return _seen[snapshot]
	_seen[snapshot] = turn
	return -1


func get_snapshot_count() -> int:
	## Snapshots currently remembered (tests and debugging).
	return _seen.size()

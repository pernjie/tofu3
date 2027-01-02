class_name RunStats
extends RefCounted

## Passive per-run statistics for the screen flow (Run End summary, Hub, future saves).
##
## Only observes: it listens to EventBus signals and is told about level results by
## LevelFlowManager. It never writes gameplay state and never draws from a GameRng stream,
## so sims stay identical with or without it. LevelFlowManager owns one
## (LevelFlowManager.run_stats), connected once, reset by start_new_run().
##
## Sources:
##   nights_reached      record_night_started() when a Night's game scene opens (its Night N)
##   nights_survived     record_level_finished(true)
##   total_jade_earned   every rise of the player's Jade (EventBus.tokens_changed): Night win
##                       rewards and skill grants; shop spending never lowers it
##   guests_ascended /   mirrored from GameManager.run_stats (core guests only, and drift-backs
##   guests_drifted_back include core guests still queued at Dawn, the rule's own count)
##   best_stall_id /     the stall definition with the most EventBus.guest_served events this
##   best_stall_serves   run (the first to reach the top count keeps it on a tie)
##   outcome             OUTCOME_IN_PROGRESS until finish(): win / loss / abandoned

const OUTCOME_NONE: StringName = &""
const OUTCOME_IN_PROGRESS: StringName = &"in_progress"
const OUTCOME_WIN: StringName = &"win"
const OUTCOME_LOSS: StringName = &"loss"
const OUTCOME_ABANDONED: StringName = &"abandoned"

var nights_reached: int = 0
var nights_survived: int = 0
var total_jade_earned: int = 0
var guests_ascended: int = 0
var guests_drifted_back: int = 0
var best_stall_id: String = ""
var best_stall_serves: int = 0
var outcome: StringName = OUTCOME_NONE
## Stall definition id -> guests served this run.
var serves_by_stall: Dictionary = {}

var _bus: Node = null


## Listens to `bus` (EventBus) until disconnect_from_bus(); counts only while a run is active.
func connect_to_bus(bus: Node) -> void:
	disconnect_from_bus()
	_bus = bus
	bus.tokens_changed.connect(_on_tokens_changed)
	bus.guest_served.connect(_on_guest_served)


func disconnect_from_bus() -> void:
	if _bus == null or not is_instance_valid(_bus):
		_bus = null
		return
	if _bus.tokens_changed.is_connected(_on_tokens_changed):
		_bus.tokens_changed.disconnect(_on_tokens_changed)
	if _bus.guest_served.is_connected(_on_guest_served):
		_bus.guest_served.disconnect(_on_guest_served)
	_bus = null


func reset() -> void:
	nights_reached = 0
	nights_survived = 0
	total_jade_earned = 0
	guests_ascended = 0
	guests_drifted_back = 0
	best_stall_id = ""
	best_stall_serves = 0
	serves_by_stall = {}
	outcome = OUTCOME_IN_PROGRESS


func is_active() -> bool:
	return outcome == OUTCOME_IN_PROGRESS


func record_night_started(night_number: int) -> void:
	if is_active():
		nights_reached = maxi(nights_reached, night_number)


func record_level_finished(won: bool, game_stats: Dictionary = {}) -> void:
	if not is_active():
		return
	if won:
		nights_survived += 1
	sync_guest_counts(game_stats)


## Copies the core-guest counters from GameManager.run_stats (the end screens' source).
func sync_guest_counts(game_stats: Dictionary) -> void:
	guests_ascended = int(game_stats.get("guests_ascended", guests_ascended))
	guests_drifted_back = int(game_stats.get("guests_descended", guests_drifted_back))


## Ends the run with OUTCOME_WIN / OUTCOME_LOSS / OUTCOME_ABANDONED (first call wins).
func finish(result: StringName, game_stats: Dictionary = {}) -> void:
	if not is_active():
		return
	sync_guest_counts(game_stats)
	outcome = result


func to_dict() -> Dictionary:
	return {
		"nights_reached": nights_reached,
		"nights_survived": nights_survived,
		"total_jade_earned": total_jade_earned,
		"guests_ascended": guests_ascended,
		"guests_drifted_back": guests_drifted_back,
		"best_stall_id": best_stall_id,
		"best_stall_serves": best_stall_serves,
		"outcome": outcome,
	}


func _on_tokens_changed(old_value: int, new_value: int) -> void:
	if is_active() and new_value > old_value:
		total_jade_earned += new_value - old_value


func _on_guest_served(_guest: Variant, stall: Variant, _need_type: Variant) -> void:
	if not is_active() or not (stall is StallInstance):
		return
	var stall_id: String = (stall as StallInstance).definition.id
	var count: int = int(serves_by_stall.get(stall_id, 0)) + 1
	serves_by_stall[stall_id] = count
	if count > best_stall_serves:
		best_stall_serves = count
		best_stall_id = stall_id

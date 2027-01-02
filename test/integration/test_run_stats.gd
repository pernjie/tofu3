extends GutTest

## RunStats: passive counters fed by EventBus-style signals and LevelFlowManager calls.


class FakeBus:
	extends Node
	signal tokens_changed(old_value: int, new_value: int)
	signal guest_served(guest, stall, need_type)


var bus: FakeBus
var stats: RunStats


func before_each() -> void:
	bus = FakeBus.new()
	add_child_autofree(bus)
	stats = RunStats.new()
	stats.connect_to_bus(bus)
	stats.reset()


func after_each() -> void:
	stats.disconnect_from_bus()


func _stall(stall_id: String) -> StallInstance:
	var def: StallDefinition = ContentRegistry.get_definition("stalls", stall_id)
	assert_not_null(def, "stall %s exists" % stall_id)
	return StallInstance.new(def)


func _any_stall_ids(count: int) -> Array[String]:
	var ids: Array[String] = []
	for def in ContentRegistry.get_all_of_type("stalls"):
		ids.append(def.id)
	ids.sort()
	return ids.slice(0, count)


func test_reset_starts_in_progress() -> void:
	assert_eq(stats.outcome, RunStats.OUTCOME_IN_PROGRESS)
	assert_true(stats.is_active())
	assert_eq(stats.to_dict()["nights_survived"], 0)


func test_jade_earned_counts_only_rises() -> void:
	bus.tokens_changed.emit(10, 15)
	bus.tokens_changed.emit(15, 9)
	bus.tokens_changed.emit(9, 12)
	assert_eq(stats.total_jade_earned, 8)


func test_best_stall_first_to_top_count_keeps_ties() -> void:
	var ids := _any_stall_ids(2)
	var a := _stall(ids[0])
	var b := _stall(ids[1])
	bus.guest_served.emit(null, b, "")
	bus.guest_served.emit(null, a, "")
	assert_eq(stats.best_stall_id, ids[1], "b reached 1 serve first")
	bus.guest_served.emit(null, a, "")
	assert_eq(stats.best_stall_id, ids[0])
	assert_eq(stats.best_stall_serves, 2)
	bus.guest_served.emit(null, null, "")
	assert_eq(stats.serves_by_stall.size(), 2, "non-stall sources are ignored")


func test_nights_and_guest_counts() -> void:
	stats.record_night_started(1)
	stats.record_level_finished(true, {"guests_ascended": 4, "guests_descended": 1})
	stats.record_night_started(2)
	stats.record_night_started(1)
	assert_eq(stats.nights_reached, 2)
	assert_eq(stats.nights_survived, 1)
	assert_eq(stats.guests_ascended, 4)
	assert_eq(stats.guests_drifted_back, 1)


func test_finish_freezes_the_run() -> void:
	stats.finish(RunStats.OUTCOME_ABANDONED, {"guests_ascended": 2})
	stats.finish(RunStats.OUTCOME_WIN)
	assert_eq(stats.outcome, RunStats.OUTCOME_ABANDONED, "the first finish wins")
	assert_eq(stats.guests_ascended, 2)
	bus.tokens_changed.emit(0, 50)
	stats.record_level_finished(true)
	assert_eq(stats.total_jade_earned, 0, "nothing counts after the run ends")
	assert_eq(stats.nights_survived, 0)


func test_level_flow_manager_owns_connected_stats() -> void:
	assert_true(LevelFlowManager.run_stats is RunStats)
	assert_true(EventBus.guest_served.is_connected(LevelFlowManager.run_stats._on_guest_served))

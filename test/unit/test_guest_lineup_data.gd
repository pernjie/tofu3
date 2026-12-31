# test/unit/test_guest_lineup_data.gd
extends GutTest

## GuestLineupData: the Hub lineup shows a Night's bag grouped by guest (×N), bosses last, the
## act's boss only on its own Night, and Left / Right selection wraps (or clamps) along the row.


func _def(id: String) -> GuestDefinition:
	return ContentRegistry.get_definition("guests", id)


func _ids(entries: Array[GuestLineupEntry]) -> PackedStringArray:
	var out := PackedStringArray()
	for entry in entries:
		out.append("%s×%d" % [entry.get_id(), entry.count])
	return out


func test_group_bag_counts_duplicates_in_first_appearance_order():
	var bag := [_def("playful_child"), _def("hungry_traveler"), _def("playful_child"), _def("elder"),
			_def("playful_child"), _def("hungry_traveler")]
	var entries := GuestLineupData.group_bag(bag)
	assert_eq(_ids(entries), PackedStringArray(["playful_child×3", "hungry_traveler×2", "elder×1"]))
	assert_eq(GuestLineupData.total_count(entries), 6, "the entries still stand for every guest")
	for entry in entries:
		assert_false(entry.is_boss)


func test_group_bag_moves_bosses_to_the_end_and_skips_nulls():
	var entries := GuestLineupData.group_bag([_def("monkey_king"), null, _def("elder"), _def("elder")])
	assert_eq(_ids(entries), PackedStringArray(["elder×2", "monkey_king×1"]))
	assert_true(entries[1].is_boss)
	assert_true(GuestLineupData.group_bag([]).is_empty())


func test_act_boss_stays_out_of_the_lineup_before_its_night():
	var boss := _def("monkey_king")
	var preview := [_def("elder"), _def("elder"), boss]
	for night in [1, 4]:
		var entries := GuestLineupData.for_night(preview, boss, night, 5)
		assert_eq(_ids(entries), PackedStringArray(["elder×2"]), "Night %d: the kōsatsu announces it" % night)
	assert_false(GuestLineupData.boss_in_lineup(4, 5))
	assert_false(GuestLineupData.boss_in_lineup(6, 5), "after its Night it is gone")
	assert_false(GuestLineupData.boss_in_lineup(1, 0), "no boss Night planned")


func test_act_boss_stands_last_on_its_night():
	var boss := _def("tengu")
	var preview := [boss, _def("playful_child"), _def("hungry_traveler"), _def("playful_child")]
	var entries := GuestLineupData.for_night(preview, boss, 5, 5)
	assert_true(GuestLineupData.boss_in_lineup(5, 5))
	assert_eq(_ids(entries), PackedStringArray(["playful_child×2", "hungry_traveler×1", "tengu×1"]))
	assert_true(entries[entries.size() - 1].is_boss, "the boss closes the row")
	assert_eq(GuestLineupData.total_count(entries), 4)


func test_entry_count_never_drops_below_one():
	var entry := GuestLineupEntry.new(_def("elder"), 0)
	assert_eq(entry.count, 1)
	assert_eq(entry.get_display_name(), "Elder")
	assert_eq(GuestLineupEntry.new(null).get_id(), "")


func test_step_index_wraps_round_the_row():
	assert_eq(GuestLineupData.step_index(0, 1, 3), 1)
	assert_eq(GuestLineupData.step_index(2, 1, 3), 0, "Right past the end comes round to the first")
	assert_eq(GuestLineupData.step_index(0, -1, 3), 2, "Left past the start comes round to the last")
	assert_eq(GuestLineupData.step_index(1, 5, 3), 0, "big steps wrap too")
	assert_eq(GuestLineupData.step_index(0, 1, 1), 0, "a row of one stays put")


func test_step_index_clamps_without_wrap():
	assert_eq(GuestLineupData.step_index(2, 1, 3, false), 2, "stops at the last")
	assert_eq(GuestLineupData.step_index(0, -1, 3, false), 0, "stops at the first")
	assert_eq(GuestLineupData.step_index(1, 1, 3, false), 2)


func test_step_index_handles_empty_rows_and_stale_indices():
	assert_eq(GuestLineupData.step_index(0, 1, 0), -1, "nothing to select")
	assert_eq(GuestLineupData.step_index(-1, 1, 4), 1, "no selection starts from the first")
	assert_eq(GuestLineupData.step_index(9, -1, 4), 2, "past the end starts from the last")
	assert_eq(GuestLineupData.step_index(9, 0, 4, false), 3)

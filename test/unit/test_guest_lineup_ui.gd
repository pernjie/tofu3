# test/unit/test_guest_lineup_ui.gd
extends GutTest

## The guest lineup's pieces: the row layout, the display-only preview guest (no run ids), the
## strip under each guest, the guest info panel (tags, needs, ability, boss line) and the modal
## the kōsatsu opens, and the lineup view's selection / zoom state.

const PlainGuest = preload("res://test/helpers/test_plain_guest.gd")


func _def(id: String) -> GuestDefinition:
	return ContentRegistry.get_definition("guests", id)


func _entries(ids: Array, counts: Array = []) -> Array[GuestLineupEntry]:
	var out: Array[GuestLineupEntry] = []
	for i in ids.size():
		var def := _def(ids[i])
		out.append(GuestLineupEntry.new(def, int(counts[i]) if i < counts.size() else 1, def.is_boss))
	return out


func test_row_positions_are_centred_with_gaps_and_boss_room():
	var xs := GuestLineupLayout.row_positions(PackedFloat32Array([1.0, 1.0, 1.0]))
	assert_eq(xs.size(), 3)
	assert_almost_eq(xs[1], 0.0, 0.0001, "an odd row centres its middle guest")
	assert_almost_eq(xs[0], -xs[2], 0.0001, "symmetric")
	assert_almost_eq(xs[1] - xs[0], 1.0 + GuestLineupLayout.GAP, 0.0001)
	var with_boss := GuestLineupLayout.row_positions(PackedFloat32Array([1.0, 2.0]),
			PackedFloat32Array([0.0, GuestLineupLayout.BOSS_GAP]))
	assert_almost_eq(with_boss[1] - with_boss[0], 1.5 + GuestLineupLayout.GAP + GuestLineupLayout.BOSS_GAP, 0.0001)
	assert_almost_eq((with_boss[0] - 0.5) + (with_boss[1] + 1.0), 0.0, 0.0001, "the row's ends are centred")
	assert_true(GuestLineupLayout.row_positions(PackedFloat32Array()).is_empty())


func test_overview_frames_at_least_the_minimum_span():
	var one: Array[AABB] = [AABB(Vector3(-0.4, 0.0, -0.4), Vector3(0.8, 1.2, 0.8))]
	var close := GuestLineupLayout.frame(one, GuestLineupLayout.OVERVIEW_SAFE, 16.0 / 9.0)
	var wide := GuestLineupLayout.frame(GuestLineupLayout.overview_bounds(one), GuestLineupLayout.OVERVIEW_SAFE,
			16.0 / 9.0)
	assert_gt(float(wide["dist"]), float(close["dist"]), "one guest still sits on a stretch of dock")


func test_preview_guest_never_takes_run_ids():
	var before := IdGenerator.peek_next()
	var guest := GuestLineupPreviewGuest.new(_def("monkey_king"))
	assert_eq(IdGenerator.peek_next(), before, "opening the Guests view must not shift instance ids")
	assert_eq(guest.instance_id, "lineup_monkey_king")
	assert_eq(guest.definition.id, "monkey_king")


func test_strip_shows_the_count_badge_and_boss_seal():
	var strip := GuestLineupStrip.new()
	add_child_autofree(strip)
	strip.setup(_entries(["playful_child"], [5])[0])
	assert_eq(strip.get_count_text(), "×5")
	assert_false(strip.has_boss_seal())
	strip.setup(_entries(["hungry_traveler"])[0])
	assert_eq(strip.get_count_text(), "", "a single guest has no badge")
	var plain_w := strip.get_plaque_width()
	strip.setup(_entries(["monkey_king"])[0])
	assert_true(strip.has_boss_seal())
	assert_gt(strip.get_plaque_width(), plain_w, "the Boss seal widens the strip")


func test_stat_icons_list_needs_then_coins():
	assert_eq(GuestStatIcons.items(_def("monkey_king")), [["food", 3], ["joy", 3], ["coin", 8]])
	assert_eq(GuestStatIcons.items(null), [])
	assert_eq(GuestStatIcons.need_name("food"), "Food")
	assert_eq(GuestStatIcons.need_name("joy"), "Joy")


func test_info_panel_tags_tell_boss_beast_guest_and_summon():
	assert_eq(GuestInfoPanel.tags_for(_entries(["monkey_king"])[0]), PackedStringArray(["boss"]))
	assert_eq(GuestInfoPanel.tags_for(_entries(["hungry_traveler"])[0]), PackedStringArray(["guest"]))
	assert_eq(GuestInfoPanel.tags_for(_entries(["baku"])[0]), PackedStringArray(["beast"]))
	assert_eq(GuestInfoPanel.tags_for(_entries(["cat"])[0]), PackedStringArray(["summon"]))
	assert_true(GuestInfoPanel.tags_for(null).is_empty())


func test_info_panel_shows_a_boss_entry():
	var panel := GuestInfoPanel.new()
	add_child_autofree(panel)
	panel.show_entry(_entries(["monkey_king"])[0], 5)
	assert_eq(panel.get_name_text(), "Monkey King")
	assert_eq(panel.get_count_text(), "")
	assert_eq(panel.get_tag_texts(), PackedStringArray(["BOSS"]))
	assert_eq(panel.get_ability_text(), _def("monkey_king").get_description().strip_edges())
	assert_string_contains(panel.get_boss_line(), "Night 5")


func test_info_panel_shows_counts_and_a_fallback_ability():
	var panel := GuestInfoPanel.new()
	add_child_autofree(panel)
	panel.show_entry(_entries(["playful_child"], [3])[0])
	assert_eq(panel.get_count_text(), "×3")
	assert_eq(panel.get_boss_line(), "", "not a boss")
	assert_eq(GuestInfoPanel.ability_text(PlainGuest.definition()), "No special ability.", "no skills, no text")
	assert_eq(GuestInfoPanel.ability_text(null), "No special ability.")


func test_info_modal_opens_and_closes():
	var modal := GuestInfoModal.new()
	add_child_autofree(modal)
	watch_signals(modal)
	assert_false(modal.visible)
	modal.open_entry(_entries(["tengu"])[0], 5)
	assert_true(modal.visible)
	assert_true(modal.is_in_group(PauseGate.MODAL_GROUP), "Esc closes it instead of pausing")
	modal.close()
	assert_false(modal.visible)
	assert_signal_emitted(modal, "closed")


func test_lineup_view_selects_wraps_and_zooms_out():
	var view := GuestLineupView.new()
	view.size = Vector2(1100.0, 480.0)
	add_child_autofree(view)
	view.set_entries(_entries(["playful_child", "hungry_traveler", "monkey_king"], [5, 1, 1]), 5)
	assert_eq(view.get_entries().size(), 3)
	assert_eq(view.get_strip(0).get_count_text(), "×5")
	assert_true(view.get_strip(2).has_boss_seal())
	assert_false(view.is_zoomed())
	view.select(2)
	assert_true(view.is_zoomed())
	assert_eq(view.get_selected(), 2)
	view.step_selection(1)
	assert_eq(view.get_selected(), 0, "Right past the boss wraps to the first guest")
	view.step_selection(-1)
	assert_eq(view.get_selected(), 2)
	view.zoom_out()
	assert_false(view.is_zoomed())
	assert_eq(view.get_selected(), -1)

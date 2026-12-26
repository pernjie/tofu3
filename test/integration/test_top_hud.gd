# test/integration/test_top_hud.gd
extends "res://test/helpers/test_base.gd"

## The floating Top HUD and the End gong: NightProgress (the Midnight badge's countdown from
## the midnight rule), the badge staying in sync with TurnSystem's real midnight, the gong's
## turn states, and the HUD widgets' behaviour.

const Gong = preload("res://src/ui/hanafuda/hanafuda_gong.gd")
const TopHud = preload("res://src/ui/hanafuda/hanafuda_top_hud.gd")


func _progress(queued: int, threshold: int = 0, after: bool = false, turn: int = 1) -> NightProgress:
	var p := NightProgress.new()
	p.turn = turn
	p.core_queued = queued
	p.midnight_threshold = threshold
	p.after_midnight = after
	return p


func test_countdown_counts_core_arrivals_left_before_the_threshold():
	assert_eq(_progress(6).guests_until_midnight(), 6, "default: every core guest must arrive")
	assert_eq(_progress(1).guests_until_midnight(), 1)
	assert_false(_progress(1).is_midnight())
	assert_eq(_progress(6, 3).guests_until_midnight(), 3, "Ox Hour Bell: midnight at half")
	assert_eq(_progress(4, 3).guests_until_midnight(), 1)


func test_countdown_hits_zero_only_as_midnight_fires():
	assert_eq(_progress(0).guests_until_midnight(), 0)
	assert_true(_progress(0).is_midnight(), "the arrival that reaches the threshold fires midnight")
	assert_true(_progress(3, 3).is_midnight())
	assert_true(_progress(2, 3).is_midnight(), "below the threshold (it was raised mid-night)")
	assert_eq(_progress(4, 0, true).guests_until_midnight(), 0, "after midnight nothing is left to count")
	assert_true(_progress(4, 0, true).is_midnight())


func test_midnight_badge_counts_down_then_flips_to_the_full_moon():
	var hud: TopHud = TopHud.new()
	add_child_autofree(hud)
	var badge := hud.get_midnight_badge()
	hud.reset_night(_progress(6))
	assert_false(badge.is_midnight())
	assert_eq(badge.shown_number(), 6)
	var tag_width := badge.size.x
	hud.set_night_progress(_progress(1))
	assert_eq(badge.shown_number(), 1)
	# The last core arrival before midnight: the badge never reads 0, it is Midnight.
	hud.set_night_progress(_progress(0))
	assert_true(badge.is_midnight())
	assert_eq(badge.shown_number(), -1, "the Full Moon seal has no number")
	await wait_seconds(badge.FLIP_TIME + 0.3)
	assert_eq(badge.size.x, badge.plaque_height, "the tag folded into a square seal")
	assert_lt(badge.size.x, tag_width)
	hud.set_night_progress(_progress(0, 0, true))
	hud.strike_midnight()
	assert_true(badge.is_blooming(), "midnight_reached blooms the moon")
	assert_true(badge.is_midnight())
	await wait_seconds(badge.BLOOM_TIME + 0.3)
	assert_false(badge.is_blooming(), "the bloom is brief")
	assert_true(badge.is_midnight(), "the Full Moon stays after the bloom")


func test_new_night_snaps_back_to_the_countdown():
	var hud: TopHud = TopHud.new()
	add_child_autofree(hud)
	var badge := hud.get_midnight_badge()
	hud.reset_night(_progress(5))
	var tag_width := badge.size.x
	hud.set_night_progress(_progress(0, 0, true))
	hud.strike_midnight()
	hud.reset_night(_progress(7))
	assert_false(badge.is_midnight())
	assert_false(badge.is_blooming())
	assert_eq(badge.shown_number(), 7)
	assert_eq(badge.size.x, tag_width, "no fold animation into a new night")


func test_midnight_tooltip_shows_turn_countdown_and_meaning():
	var hud: TopHud = TopHud.new()
	add_child_autofree(hud)
	hud.set_night(2)
	hud.reset_night(_progress(3, 0, false, 4))
	hud.get_midnight_badge().hover_changed.emit(true)
	var rows := hud.get_tooltip_rows()
	assert_eq(rows.size(), 2)
	if rows.size() == 2:
		assert_eq(rows[0], ["Night 2 · Turn 4", "3 guests until Midnight"])
		assert_eq(rows[1][0], "Midnight")
	hud.set_night_progress(_progress(1, 0, false, 5))
	assert_eq(hud.get_tooltip_rows()[0][1], "1 guest until Midnight")
	hud.set_night_progress(_progress(0, 0, true, 6))
	assert_eq(hud.get_tooltip_rows()[0], ["Night 2 · Turn 6", "Midnight active"])
	hud.get_midnight_badge().hover_changed.emit(false)
	assert_eq(hud.get_tooltip_rows(), [])


func test_gong_states_follow_plays_and_phase():
	assert_eq(Gong.state_for(1, true), Gong.State.PLAYS_LEFT)
	assert_eq(Gong.state_for(0, true), Gong.State.NO_PLAYS)
	assert_eq(Gong.state_for(1, false), Gong.State.RESOLVING)
	assert_eq(Gong.state_for(0, false), Gong.State.RESOLVING)


func test_gong_shows_pips_only_for_bonus_plays():
	var gong: Gong = Gong.new()
	add_child_autofree(gong)
	gong.set_turn_state(1, true)
	assert_eq(gong.pip_count(), 0, "a normal 1-play turn has no pips")
	gong.set_turn_state(3, true)
	assert_eq(gong.pip_count(), 3)
	gong.set_turn_state(3, false)
	assert_eq(gong.pip_count(), 0, "no pips while the market resolves")
	gong.set_turn_state(0, true)
	assert_eq(gong.state, Gong.State.NO_PLAYS)
	assert_true(gong.is_processing(), "the lit gong breathes")


func test_gong_still_emits_pressed_while_resolving():
	var gong: Gong = Gong.new()
	add_child_autofree(gong)
	gong.set_turn_state(1, false)
	watch_signals(gong)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	gong._gui_input(click)
	assert_signal_emitted(gong, "pressed", "the game decides whether the turn may end")


func test_reputation_drop_flashes_the_lantern():
	var hud: TopHud = TopHud.new()
	add_child_autofree(hud)
	hud.set_reputation(10)
	assert_false(hud.get_reputation_control().is_flashing(), "the first value never flashes")
	hud.set_reputation(11)
	assert_false(hud.get_reputation_control().is_flashing(), "a gain doesn't flash")
	hud.set_reputation(9)
	assert_true(hud.get_reputation_control().is_flashing(), "a drop flickers the lantern")
	assert_eq(hud.get_reputation_control().value, 9)


func test_arriving_badge_click_asks_for_the_queue():
	var hud: TopHud = TopHud.new()
	add_child_autofree(hud)
	hud.set_arriving(5)
	watch_signals(hud)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	hud.get_arriving_control()._gui_input(click)
	assert_signal_emitted(hud, "arriving_pressed")
	assert_eq(hud.get_arriving_control().value, 5)


func test_centre_row_shares_the_charms_midline():
	var hud: TopHud = TopHud.new()
	add_child_autofree(hud)
	hud.set_arriving(5)
	hud.reset_night(_progress(3))
	var mid := hud.get_reputation_control().get_rect().get_center().y
	var stamp := hud.get_night_stamp().get_rect()
	var arriving := hud.get_arriving_control().get_rect()
	var badge := hud.get_midnight_badge().get_rect()
	for piece: Rect2 in [stamp, arriving, badge]:
		assert_almost_eq(piece.get_center().y, mid, 1.0, "centred on the charms' midline")
	assert_lt(stamp.end.x, arriving.position.x, "[Night N] [Arriving] [Midnight], left to right")
	assert_lt(arriving.end.x, badge.position.x)
	assert_lte(badge.end.y, TopHud.SAFE_HEIGHT, "inside the camera's safe band")


class TestMidnightBadgeFollowsTheRealMidnight:
	extends "res://test/helpers/turn_test_base.gd"

	var _hud: TopHud
	var _at_start: int = -1
	var _at_spawn: Array[int] = []
	var _zero_turn: int = -1
	var _midnight_turn: int = -1
	var _shown_before_midnight: Array[int] = []

	func before_each():
		super.before_each()
		_hud = TopHud.new()
		add_child_autofree(_hud)
		_at_start = -1
		_at_spawn.clear()
		_zero_turn = -1
		_midnight_turn = -1
		_shown_before_midnight.clear()
		EventBus.level_started.connect(_on_level_started)
		EventBus.midnight_reached.connect(_on_midnight)
		EventBus.guest_spawned.connect(_on_spawned)

	func after_each():
		EventBus.level_started.disconnect(_on_level_started)
		EventBus.midnight_reached.disconnect(_on_midnight)
		EventBus.guest_spawned.disconnect(_on_spawned)
		await super.after_each()

	func _on_level_started() -> void:
		_at_start = TurnSystem.get_night_progress().guests_until_midnight()
		_hud.reset_night(TurnSystem.get_night_progress())

	func _on_midnight() -> void:
		_midnight_turn = TurnSystem.current_turn
		var p := TurnSystem.get_night_progress()
		assert_true(p.after_midnight)
		assert_eq(p.guests_until_midnight(), 0)
		_hud.set_night_progress(p)
		_hud.strike_midnight()

	func _on_spawned(guest: GuestInstance) -> void:
		if not guest.is_core_guest() or TurnSystem.is_after_midnight():
			return
		var p := TurnSystem.get_night_progress()
		_at_spawn.append(p.guests_until_midnight())
		if p.guests_until_midnight() == 0 and _zero_turn < 0:
			_zero_turn = TurnSystem.current_turn
		_hud.set_night_progress(p)
		var badge := _hud.get_midnight_badge()
		_shown_before_midnight.append(badge.shown_number())

	func test_countdown_reaches_zero_on_the_midnight_arrival():
		# level_1 / hungry_crowd: 6 core guests, midnight when the last one arrives.
		setup_level("level_1", "hungry_crowd")
		await run_level()
		assert_no_violations()
		assert_eq(_at_start, 6)
		assert_eq(_at_spawn, [5, 4, 3, 2, 1, 0] as Array[int])
		assert_eq(_zero_turn, _midnight_turn, "0 left means midnight fires in that same arrival phase")
		assert_false(0 in _shown_before_midnight, "the badge never reads 0")
		assert_eq(_shown_before_midnight.back(), -1, "the midnight arrival shows the Full Moon")
		assert_true(_hud.get_midnight_badge().is_midnight())

	func test_ox_hour_bell_starts_the_countdown_at_its_early_threshold():
		# Ox Hour Bell: midnight once 3 of 6 core guests have arrived.
		BoardSystem.relics[Vector2i(1, 1)] = create_relic("ox_hour_bell")
		BoardSystem.relics[Vector2i(1, 1)].board_position = Vector2i(1, 1)
		setup_level("level_1", "hungry_crowd")
		await run_level()
		BoardSystem.relics.clear()
		assert_no_violations()
		assert_eq(_at_start, 3, "the bell's threshold is set before the night's first read")
		assert_eq(_at_spawn, [2, 1, 0] as Array[int], "the 3rd arrival is the midnight one")
		assert_eq(_zero_turn, _midnight_turn)
		assert_false(0 in _shown_before_midnight, "the badge never reads 0")

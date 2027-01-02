# test/integration/test_top_hud.gd
extends "res://test/helpers/test_base.gd"

## The floating Top HUD and the End gong: NightProgress (the Midnight countdown from the
## midnight rule, and the night fraction the dial shows), the time-of-day dial walking Dusk ->
## Midnight -> Dawn with its "Night N" tag and countdown caption, staying in sync with
## TurnSystem's real midnight, the corner gear, the gong's turn states, and the HUD widgets'
## behaviour.

const Gong = preload("res://src/ui/hanafuda/hanafuda_gong.gd")
const TopHud = preload("res://src/ui/hanafuda/hanafuda_top_hud.gd")


## A snapshot of a 6-core-guest night (`left` = core guests still queued or on the street,
## default: just the queued ones).
func _progress(queued: int, threshold: int = 0, after: bool = false, turn: int = 1, left: int = -1) -> NightProgress:
	var p := NightProgress.new()
	p.turn = turn
	p.core_queued = queued
	p.midnight_threshold = threshold
	p.after_midnight = after
	p.core_total = 6
	p.core_left = queued if left < 0 else left
	return p


func test_countdown_counts_core_arrivals_left_before_the_threshold():
	assert_eq(_progress(6).guests_until_midnight(), 6, "default: every core guest must arrive")
	assert_eq(_progress(1).guests_until_midnight(), 1)
	assert_false(_progress(1).is_midnight())
	assert_eq(_progress(6, 3).guests_until_midnight(), 3, "Midnight Bell: midnight at half")
	assert_eq(_progress(4, 3).guests_until_midnight(), 1)


func test_countdown_hits_zero_only_as_midnight_fires():
	assert_eq(_progress(0).guests_until_midnight(), 0)
	assert_true(_progress(0).is_midnight(), "the arrival that reaches the threshold fires midnight")
	assert_true(_progress(3, 3).is_midnight())
	assert_true(_progress(2, 3).is_midnight(), "below the threshold (it was raised mid-night)")
	assert_eq(_progress(4, 0, true).guests_until_midnight(), 0, "after midnight nothing is left to count")
	assert_true(_progress(4, 0, true).is_midnight())


func test_night_fraction_walks_dusk_to_midnight_to_dawn():
	assert_eq(_progress(6).night_fraction(), 0.0, "Dusk: no core guest has arrived")
	assert_almost_eq(_progress(3).night_fraction(), 0.25, 0.001, "half the arrivals: halfway to Midnight")
	assert_almost_eq(_progress(6, 3).night_fraction(), 0.0, 0.001, "Midnight Bell: the span is 3 arrivals")
	assert_almost_eq(_progress(5, 3).night_fraction(), 1.0 / 6.0, 0.001)
	assert_eq(_progress(0, 0, false, 1, 4).night_fraction(4), 0.5, "the Midnight arrival: the pointer on Midnight")
	assert_almost_eq(_progress(0, 0, true, 3, 2).night_fraction(4), 0.75, 0.001, "half the guests out: halfway to Dawn")
	assert_eq(_progress(0, 0, true, 5, 0).night_fraction(4), 1.0, "nobody left: Dawn")
	assert_eq(_progress(0, 0, true, 5, 3).night_fraction(), 0.5, "without the Midnight count it stays on Midnight")


func _hud(arriving: int, progress: NightProgress) -> TopHud:
	var hud: TopHud = TopHud.new()
	add_child_autofree(hud)
	hud.set_night(1)
	hud.set_arriving(arriving)
	hud.reset_night(progress)
	return hud


## Centre of the centre row ([dial + Night N] [Arriving]).
func _row_center(hud: TopHud) -> float:
	return hud.get_dial().get_rect().merge(hud.get_arriving_control().get_rect()).get_center().x


func test_dial_starts_the_night_at_dusk_with_its_tag():
	var hud := _hud(6, _progress(6))
	var dial := hud.get_dial()
	assert_eq(dial.get_progress(), 0.0)
	assert_eq(dial.get_displayed_progress(), 0.0, "a new night snaps, no easing")
	assert_eq(dial.get_phase(), TimeOfDayDial.Phase.DUSK)
	assert_eq(dial.get_night_number(), 1)
	assert_eq(dial.title_text, "Night 1")
	assert_eq(dial.caption_text, "6 to Midnight", "the guests-until-Midnight count stays on screen")
	hud.set_night(3)
	assert_eq(dial.title_text, "Night 3")
	assert_eq(dial.get_night_number(), 3)


func test_dial_follows_arrivals_to_midnight_then_dawn():
	var hud := _hud(6, _progress(6, 3))
	var dial := hud.get_dial()
	assert_eq(dial.caption_text, "3 to Midnight", "Midnight Bell: 3 arrivals to Midnight")
	hud.set_arriving(4)
	hud.set_night_progress(_progress(4, 3))
	assert_almost_eq(dial.get_progress(), 1.0 / 3.0, 0.001)
	assert_eq(dial.caption_text, "1 to Midnight", "never a 0 countdown")
	hud.set_night_progress(_progress(3, 3, false, 2, 5))
	assert_eq(dial.get_progress(), 0.5, "the Midnight arrival puts the pointer on Midnight")
	assert_eq(dial.caption_text, "Midnight")
	hud.set_night_progress(_progress(3, 3, true, 2, 5))
	hud.strike_midnight()
	assert_true(dial.is_pulsing(), "midnight_reached pulses a moonlit halo")
	assert_eq(dial.get_phase(), TimeOfDayDial.Phase.MIDNIGHT)
	hud.set_night_progress(_progress(2, 3, true, 4, 1))
	assert_almost_eq(dial.get_progress(), 0.9, 0.001, "4 of the 5 core guests out at Midnight are gone")
	await wait_seconds(1.0)
	assert_almost_eq(dial.get_displayed_progress(), 0.9, 0.01, "the pointer eased there")
	await wait_seconds(TimeOfDayDial.PULSE_TIME)
	assert_false(dial.is_pulsing(), "the pulse is brief")


func test_new_night_snaps_the_dial_back_to_dusk():
	var hud := _hud(5, _progress(5))
	var dial := hud.get_dial()
	hud.set_arriving(0)
	hud.set_night_progress(_progress(0, 0, true, 3, 0))
	hud.strike_midnight()
	hud.set_arriving(6)
	hud.reset_night(_progress(6))
	assert_eq(dial.get_progress(), 0.0)
	assert_eq(dial.get_displayed_progress(), 0.0, "no sweep back across the dial")
	assert_eq(dial.caption_text, "6 to Midnight")


func test_night_tooltip_on_the_dial():
	var hud := _hud(6, _progress(6, 3, false, 4))
	hud.set_night(2)
	hud.get_dial().hover_changed.emit(true)
	var rows := hud.get_tooltip_rows()
	assert_eq(rows, [
		["Night 2 · Turn 4", "3 guests until Midnight"],
		["Midnight", "Midnight effects trigger; the Parade's Beasts arrive each turn."],
	])
	hud.set_night_progress(_progress(4, 3, false, 5))
	assert_eq(hud.get_tooltip_rows()[0][1], "1 guest until Midnight")
	hud.set_night_progress(_progress(3, 3, true, 6))
	assert_eq(hud.get_tooltip_rows()[0], ["Night 2 · Turn 6", "Midnight active"])
	hud.get_dial().hover_changed.emit(false)
	assert_eq(hud.get_tooltip_rows(), [])


func test_time_of_day_dial_api():
	var dial := TimeOfDayDial.new()
	add_child_autofree(dial)
	dial.set_phase(TimeOfDayDial.Phase.MIDNIGHT, false)
	assert_eq(dial.get_progress(), 0.5)
	assert_eq(dial.get_displayed_progress(), 0.5)
	dial.set_phase(TimeOfDayDial.Phase.DAWN, false)
	assert_eq(dial.get_progress(), 1.0)
	assert_eq(dial.get_phase(), TimeOfDayDial.Phase.DAWN)
	dial.set_progress(1.7, false)
	assert_eq(dial.get_progress(), 1.0, "progress is clamped to the Night")
	dial.set_progress(-1.0, false)
	assert_eq(dial.get_phase(), TimeOfDayDial.Phase.DUSK)
	dial.set_progress(0.5)
	assert_true(dial.is_processing(), "animated: the pointer eases toward its target")
	assert_lt(dial.get_displayed_progress(), 0.5)
	await wait_seconds(1.5)
	assert_almost_eq(dial.get_displayed_progress(), 0.5, 0.001)
	assert_false(dial.is_processing(), "settled: no per-frame redraws")
	assert_eq(TimeOfDayDial.phase_for(0.49), TimeOfDayDial.Phase.DUSK)
	assert_eq(TimeOfDayDial.phase_for(0.5), TimeOfDayDial.Phase.MIDNIGHT)
	assert_almost_eq(TimeOfDayDial.hand_angle(0.0), PI, 0.0001, "Dusk on the left")
	assert_almost_eq(TimeOfDayDial.hand_angle(0.5), PI * 1.5, 0.0001, "Midnight at the top")
	assert_almost_eq(TimeOfDayDial.hand_angle(1.0), TAU, 0.0001, "Dawn on the right")
	dial.set_night_number(4)
	assert_eq(dial.get_night_number(), 4)
	var bare_w := dial.size.x
	assert_almost_eq(dial.size.x, dial.radius * 2.0 + 4.0, 0.5, "no tag: just the dial")
	dial.title_text = "Dawn"
	dial.caption_text = "Next: Night 4"
	assert_gt(dial.size.x, bare_w, "the tag widens the control")
	assert_almost_eq(dial.size.y, dial.radius * 2.0 + 4.0, 0.5)


func test_gong_states_follow_what_is_playable_and_phase():
	assert_eq(Gong.state_for(true, true), Gong.State.PLAYABLE)
	assert_eq(Gong.state_for(false, true), Gong.State.DONE)
	assert_eq(Gong.state_for(true, false), Gong.State.RESOLVING)
	assert_eq(Gong.state_for(false, false), Gong.State.RESOLVING)


func test_gong_shows_pips_only_for_bonus_plays():
	var gong: Gong = Gong.new()
	add_child_autofree(gong)
	gong.set_turn_state(1, true, true)
	assert_eq(gong.pip_count(), 0, "a normal 1-play turn has no pips")
	gong.set_turn_state(3, true, true)
	assert_eq(gong.pip_count(), 3)
	gong.set_turn_state(3, true, false)
	assert_eq(gong.pip_count(), 0, "no pips while the market resolves")
	gong.set_turn_state(0, false, true)
	assert_eq(gong.state, Gong.State.DONE)
	assert_true(gong.is_processing(), "the lit gong breathes")


func test_gong_glows_only_once_nothing_is_left_to_play():
	var gong: Gong = Gong.new()
	add_child_autofree(gong)
	gong.set_turn_state(0, true, true)
	assert_eq(gong.state, Gong.State.PLAYABLE, "a play that uses none keeps it calm once the play is spent")
	assert_eq(gong.pip_count(), 0, "with no pips: no play is left")
	gong.set_turn_state(2, false, true)
	assert_eq(gong.state, Gong.State.DONE, "plays left but no card to use them: done")
	assert_eq(gong.pip_count(), 0, "the lit gong shows no pips")


func test_gong_still_emits_pressed_while_resolving():
	var gong: Gong = Gong.new()
	add_child_autofree(gong)
	gong.set_turn_state(1, true, false)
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


func test_centre_row_shares_the_charms_midline_and_stays_centred():
	var hud := _hud(5, _progress(5, 2))
	var mid := hud.get_reputation_control().get_rect().get_center().y
	var dial := hud.get_dial().get_rect()
	var arriving := hud.get_arriving_control().get_rect()
	for piece: Rect2 in [dial, arriving]:
		assert_almost_eq(piece.get_center().y, mid, 1.0, "centred on the charms' midline")
	assert_lt(dial.end.x, arriving.position.x, "[dial Night N] [Arriving], left to right")
	assert_lte(dial.end.y, TopHud.SAFE_HEIGHT, "inside the camera's safe band")
	assert_gte(dial.position.y, 0.0)
	assert_almost_eq(_row_center(hud), hud.size.x * 0.5, 1.0, "centred")


func test_corner_gear_opens_the_menu_and_sits_top_right():
	var hud := _hud(6, _progress(6))
	var gear := hud.get_menu_button()
	assert_almost_eq(gear.get_rect().end.x, hud.size.x - TopHud.RIGHT_MARGIN, 1.0, "in the top-right corner")
	assert_lte(gear.get_rect().end.y, TopHud.SAFE_HEIGHT)
	watch_signals(hud)
	gear.pressed.emit()
	assert_signal_emitted(hud, "menu_pressed")


class TestMidnightFollowsTheRealMidnight:
	extends "res://test/helpers/turn_test_base.gd"

	var _hud: TopHud
	var _at_start: int = -1
	var _at_spawn: Array[int] = []
	var _zero_turn: int = -1
	var _midnight_turn: int = -1
	## The dial's progress after each core arrival before Midnight.
	var _dial_before_midnight: Array[float] = []
	var _dial_at_midnight: float = -1.0

	func before_each():
		super.before_each()
		_hud = TopHud.new()
		add_child_autofree(_hud)
		_at_start = -1
		_at_spawn.clear()
		_zero_turn = -1
		_midnight_turn = -1
		_dial_before_midnight.clear()
		_dial_at_midnight = -1.0
		EventBus.level_started.connect(_on_level_started)
		EventBus.midnight_reached.connect(_on_midnight)
		EventBus.guest_spawned.connect(_on_spawned)

	func after_each():
		EventBus.level_started.disconnect(_on_level_started)
		EventBus.midnight_reached.disconnect(_on_midnight)
		EventBus.guest_spawned.disconnect(_on_spawned)
		await super.after_each()

	## game.gd's feed: Arriving is BoardSystem.guest_queue, then the night progress.
	func _feed(progress: NightProgress) -> void:
		_hud.set_arriving(BoardSystem.guest_queue.size())
		_hud.set_night_progress(progress)

	func _on_level_started() -> void:
		_at_start = TurnSystem.get_night_progress().guests_until_midnight()
		_hud.set_arriving(BoardSystem.guest_queue.size())
		_hud.reset_night(TurnSystem.get_night_progress())

	func _on_midnight() -> void:
		_midnight_turn = TurnSystem.current_turn
		var p := TurnSystem.get_night_progress()
		assert_true(p.after_midnight)
		assert_eq(p.guests_until_midnight(), 0)
		_feed(p)
		_hud.strike_midnight()
		_dial_at_midnight = _hud.get_dial().get_progress()

	func _on_spawned(guest: GuestInstance) -> void:
		if not guest.is_core_guest() or TurnSystem.is_after_midnight():
			return
		var p := TurnSystem.get_night_progress()
		_at_spawn.append(p.guests_until_midnight())
		if p.guests_until_midnight() == 0 and _zero_turn < 0:
			_zero_turn = TurnSystem.current_turn
		_feed(p)
		_dial_before_midnight.append(_hud.get_dial().get_progress())

	func test_default_night_walks_the_dial_to_midnight():
		# level_1 / hungry_crowd: 6 core guests, midnight when the last one arrives.
		setup_level("level_1", "hungry_crowd")
		await run_level()
		assert_no_violations()
		assert_eq(_at_start, 6)
		assert_eq(_at_spawn, [5, 4, 3, 2, 1, 0] as Array[int])
		assert_eq(_zero_turn, _midnight_turn, "0 left means midnight fires in that same arrival phase")
		assert_eq(_dial_before_midnight.size(), 6)
		for i in 5:
			assert_almost_eq(_dial_before_midnight[i], 0.5 * float(i + 1) / 6.0, 0.001, "arrival %d" % (i + 1))
		assert_eq(_dial_before_midnight[5], 0.5, "the last core arrival is Midnight")
		assert_eq(_dial_at_midnight, 0.5)
		_feed(TurnSystem.get_night_progress())
		assert_eq(_hud.get_dial().get_progress(), 1.0, "every core guest gone: Dawn")

	func test_midnight_bell_moves_midnight_earlier_on_the_dial():
		# Midnight Bell: midnight once 3 of 6 core guests have arrived.
		BoardSystem.relics[Vector2i(1, 1)] = create_relic("midnight_bell")
		BoardSystem.relics[Vector2i(1, 1)].board_position = Vector2i(1, 1)
		setup_level("level_1", "hungry_crowd")
		await run_level()
		BoardSystem.relics.clear()
		assert_no_violations()
		assert_eq(_at_start, 3, "the bell's threshold is set before the night's first read")
		assert_eq(_at_spawn, [2, 1, 0] as Array[int], "the 3rd arrival is the midnight one")
		assert_eq(_zero_turn, _midnight_turn)
		assert_almost_eq(_dial_before_midnight[0], 1.0 / 6.0, 0.001)
		assert_almost_eq(_dial_before_midnight[1], 1.0 / 3.0, 0.001)
		assert_eq(_dial_before_midnight[2], 0.5, "three arrivals reach Midnight")
		assert_eq(_dial_at_midnight, 0.5)


# =============================================================================
# Boss preview pill
# =============================================================================

const BossBadge = preload("res://src/ui/hanafuda/hanafuda_boss_badge.gd")


func _boss(id: String) -> GuestDefinition:
	return ContentRegistry.get_definition("guests", id)


func test_boss_pill_is_hidden_until_a_boss_is_set():
	var hud := _hud(6, _progress(6))
	assert_false(hud.get_boss_badge().visible, "no boss, no pill")
	hud.set_boss(_boss("tengu"), 5)
	assert_true(hud.get_boss_badge().visible)
	assert_eq(hud.get_boss_badge().get_boss_name(), "Tengu")
	assert_eq(hud.get_boss_badge().get_kicker(), "NIGHT 5 BOSS")
	hud.set_boss(null, 0)
	assert_false(hud.get_boss_badge().visible)


func test_boss_pill_sits_top_right_clear_of_the_centre_row_and_the_gear():
	var hud := _hud(6, _progress(6))
	hud.set_boss(_boss("monkey_king"), 5)
	var pill := hud.get_boss_badge().get_rect()
	var gear := hud.get_menu_button().get_rect()
	assert_gt(hud.size.x, 0.0, "the HUD spans the viewport")
	assert_almost_eq(pill.end.x, gear.position.x - TopHud.MENU_GAP, 1.0, "right-aligned, left of the gear")
	assert_lt(pill.end.y, TopHud.SAFE_HEIGHT, "inside the HUD band")
	var row := hud.get_dial().get_rect().merge(hud.get_arriving_control().get_rect())
	assert_false(pill.intersects(row), "never over [dial] [Arriving]")
	assert_false(pill.intersects(gear))


func test_boss_tooltip_shows_needs_and_ability():
	var rows := BossBadge.tooltip_rows(_boss("tengu"), 5)
	assert_eq(rows[0], ["Tengu · Night 5 Boss", "Joy 10 · 8 Coins"])
	assert_eq(rows[1], ["Ability", "After this has Joy fulfilled, its remaining Joy becomes Food."])
	assert_eq(rows[2], ["Ability", "After this has Food fulfilled, its remaining Food becomes Joy."])
	assert_eq(rows.back()[0], "Draft for it")
	assert_true(rows.back()[1].contains("Night 5"))
	var monkey := BossBadge.tooltip_rows(_boss("monkey_king"), 5)
	assert_eq(monkey[0], ["Monkey King · Night 5 Boss", "Food 3 · Joy 3 · 8 Coins"])
	assert_true(monkey[1][1].begins_with("After this has a need fulfilled"))
	assert_true(BossBadge.tooltip_rows(null, 5).is_empty())


func test_hovering_the_boss_pill_shows_its_tooltip_and_clicking_emits_pressed():
	var hud := _hud(6, _progress(6))
	hud.set_boss(_boss("tengu"), 5)
	var pill := hud.get_boss_badge()
	pill.hover_changed.emit(true)
	assert_eq(hud.get_tooltip_rows(), BossBadge.tooltip_rows(_boss("tengu"), 5))
	pill.hover_changed.emit(false)
	assert_true(hud.get_tooltip_rows().is_empty())
	watch_signals(hud)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	pill._gui_input(click)
	assert_signal_emitted(hud, "boss_pressed")

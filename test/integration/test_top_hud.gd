# test/integration/test_top_hud.gd
extends "res://test/helpers/test_base.gd"

## The floating Top HUD and the End gong: NightProgress (the Midnight countdown from the
## midnight rule), the centre row's three Midnight states (normal Dusk hides the countdown,
## divergent Dusk shows [crescent M], Midnight turns the Night N stamp moonlit), staying in sync
## with TurnSystem's real midnight, the gong's turn states, and the HUD widgets' behaviour.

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
	assert_eq(_progress(6, 3).guests_until_midnight(), 3, "Midnight Bell: midnight at half")
	assert_eq(_progress(4, 3).guests_until_midnight(), 1)


func test_countdown_hits_zero_only_as_midnight_fires():
	assert_eq(_progress(0).guests_until_midnight(), 0)
	assert_true(_progress(0).is_midnight(), "the arrival that reaches the threshold fires midnight")
	assert_true(_progress(3, 3).is_midnight())
	assert_true(_progress(2, 3).is_midnight(), "below the threshold (it was raised mid-night)")
	assert_eq(_progress(4, 0, true).guests_until_midnight(), 0, "after midnight nothing is left to count")
	assert_true(_progress(4, 0, true).is_midnight())


func _hud(arriving: int, progress: NightProgress) -> TopHud:
	var hud: TopHud = TopHud.new()
	add_child_autofree(hud)
	hud.set_night(1)
	hud.set_arriving(arriving)
	hud.reset_night(progress)
	return hud


## Centre of the visible centre row ([Night N] [Arriving] and the countdown when shown).
func _row_center(hud: TopHud) -> float:
	var row := hud.get_night_stamp().get_rect().merge(hud.get_arriving_control().get_rect())
	if hud.get_midnight_badge().visible:
		row = row.merge(hud.get_midnight_badge().get_rect())
	return row.get_center().x


func test_normal_dusk_hides_the_duplicate_countdown():
	# Default: every queued guest is core and the threshold is 0, so the countdown equals Arriving.
	var hud := _hud(6, _progress(6))
	var badge := hud.get_midnight_badge()
	assert_false(hud.is_countdown_shown())
	assert_false(badge.visible, "[Night 1] [spirit 6] only: no second 6")
	assert_false(hud.get_night_stamp().is_midnight(), "the stamp is the vermilion Dusk stamp")
	hud.set_arriving(5)
	hud.set_night_progress(_progress(5))
	await wait_seconds(TopHud.COUNTDOWN_FADE + 0.1)
	assert_false(badge.visible, "an arrival moves both numbers together, so it stays hidden")


func test_divergent_dusk_shows_the_crescent_countdown():
	# Midnight Bell: Midnight at 3 of 6 core guests, while 6 are still arriving.
	var hud := _hud(6, _progress(6, 3))
	var badge := hud.get_midnight_badge()
	assert_true(hud.is_countdown_shown())
	assert_true(badge.visible, "[Night 1] [spirit 6] [crescent 3]")
	assert_eq(badge.value, 3)
	assert_eq(badge.modulate.a, 1.0, "a new night snaps it in, no fade")
	# A non-core guest in the queue also splits the numbers: 7 arriving, 6 core.
	var hud2 := _hud(6, _progress(6))
	assert_false(hud2.get_midnight_badge().visible)
	hud2.set_arriving(7)
	assert_true(hud2.is_countdown_shown())
	await wait_seconds(TopHud.COUNTDOWN_FADE + 0.1)
	assert_true(hud2.get_midnight_badge().visible)
	assert_eq(hud2.get_midnight_badge().value, 6)
	assert_eq(hud2.get_midnight_badge().modulate.a, 1.0, "faded fully in")
	# Back in step: it fades out and leaves the row.
	hud2.set_arriving(6)
	await wait_seconds(TopHud.COUNTDOWN_FADE + 0.1)
	assert_false(hud2.get_midnight_badge().visible)


func test_midnight_hides_the_countdown_and_turns_the_stamp_moonlit():
	var hud := _hud(6, _progress(6, 3))
	var badge := hud.get_midnight_badge()
	var stamp := hud.get_night_stamp()
	var dusk_width := stamp.size.x
	hud.set_arriving(4)
	hud.set_night_progress(_progress(4, 3))
	assert_eq(badge.value, 1, "the countdown never reads 0")
	# The arrival that reaches the threshold is the one that fires Midnight.
	hud.set_arriving(3)
	hud.set_night_progress(_progress(3, 3))
	assert_false(hud.is_countdown_shown(), "no lone moon icon: the countdown leaves the row")
	assert_eq(badge.value, 1, "the last count fades out with the badge, never a 0")
	assert_true(stamp.is_midnight())
	hud.set_night_progress(_progress(3, 3, true))
	hud.strike_midnight()
	assert_true(stamp.is_blooming(), "midnight_reached pulses the moonlit halo")
	await wait_seconds(stamp.FLIP_TIME + 0.2)
	assert_false(badge.visible)
	assert_eq(stamp.size.x, stamp.width_for(true), "the stamp widened for the Full Moon emblem")
	assert_gt(stamp.size.x, dusk_width)
	assert_almost_eq(_row_center(hud), hud.size.x * 0.5, 1.0, "the row stays centred")
	await wait_seconds(stamp.BLOOM_TIME)
	assert_false(stamp.is_blooming(), "the pulse is brief")
	assert_true(stamp.is_midnight(), "the stamp stays moonlit after the pulse")


func test_midnight_with_matching_numbers_never_flashes_the_countdown():
	var hud := _hud(1, _progress(1))
	hud.set_arriving(0)
	hud.set_night_progress(_progress(0))
	assert_false(hud.is_countdown_shown())
	assert_false(hud.get_midnight_badge().visible)
	assert_true(hud.get_night_stamp().is_midnight())


func test_new_night_snaps_the_stamp_back_to_dusk():
	var hud := _hud(5, _progress(5))
	var stamp := hud.get_night_stamp()
	var dusk_width := stamp.size.x
	hud.set_arriving(0)
	hud.set_night_progress(_progress(0, 0, true))
	hud.strike_midnight()
	hud.set_arriving(7)
	hud.reset_night(_progress(7))
	assert_false(stamp.is_midnight())
	assert_false(stamp.is_blooming())
	assert_eq(stamp.size.x, dusk_width, "no flip animation into a new night")
	assert_false(hud.get_midnight_badge().visible)


func test_night_tooltip_on_the_stamp_and_the_countdown():
	var hud := _hud(6, _progress(6, 3, false, 4))
	hud.set_night(2)
	hud.get_night_stamp().hover_changed.emit(true)
	var rows := hud.get_tooltip_rows()
	assert_eq(rows, [
		["Night 2 · Turn 4", "3 guests until Midnight"],
		["Midnight", "Midnight effects trigger; the Parade's Beasts arrive each turn."],
	])
	hud.get_night_stamp().hover_changed.emit(false)
	assert_eq(hud.get_tooltip_rows(), [])
	hud.get_midnight_badge().hover_changed.emit(true)
	assert_eq(hud.get_tooltip_rows(), rows, "the countdown shows the same tooltip")
	hud.set_night_progress(_progress(4, 3, false, 5))
	assert_eq(hud.get_tooltip_rows()[0][1], "1 guest until Midnight")
	hud.get_midnight_badge().hover_changed.emit(false)
	hud.get_night_stamp().hover_changed.emit(true)
	hud.set_night_progress(_progress(3, 3, true, 6))
	assert_eq(hud.get_tooltip_rows()[0], ["Night 2 · Turn 6", "Midnight active"])
	assert_eq(hud.get_tooltip_rows()[1][1], "Midnight effects trigger; the Parade's Beasts arrive each turn.")


func test_tooltip_drops_when_the_countdown_hides_under_the_mouse():
	var hud := _hud(6, _progress(6, 3))
	hud.get_midnight_badge().hover_changed.emit(true)
	assert_false(hud.get_tooltip_rows().is_empty())
	hud.set_arriving(3)
	hud.set_night_progress(_progress(3, 3, true))
	await wait_seconds(TopHud.COUNTDOWN_FADE + 0.1)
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


func test_centre_row_shares_the_charms_midline_and_stays_centred():
	var hud := _hud(5, _progress(5, 2))
	var mid := hud.get_reputation_control().get_rect().get_center().y
	var stamp := hud.get_night_stamp().get_rect()
	var arriving := hud.get_arriving_control().get_rect()
	var badge := hud.get_midnight_badge().get_rect()
	for piece: Rect2 in [stamp, arriving, badge]:
		assert_almost_eq(piece.get_center().y, mid, 1.0, "centred on the charms' midline")
	assert_lt(stamp.end.x, arriving.position.x, "[Night N] [Arriving] [Midnight], left to right")
	assert_lt(arriving.end.x, badge.position.x)
	assert_lte(badge.end.y, TopHud.SAFE_HEIGHT, "inside the camera's safe band")
	assert_almost_eq(_row_center(hud), hud.size.x * 0.5, 1.0, "three pieces, centred")
	var two := _hud(5, _progress(5))
	assert_almost_eq(_row_center(two), two.size.x * 0.5, 1.0, "two pieces, centred")


class TestMidnightFollowsTheRealMidnight:
	extends "res://test/helpers/turn_test_base.gd"

	var _hud: TopHud
	var _at_start: int = -1
	var _shown_at_start: bool = false
	var _at_spawn: Array[int] = []
	var _zero_turn: int = -1
	var _midnight_turn: int = -1
	## Countdown number on screen after each core arrival before Midnight (-1 = hidden).
	var _shown_before_midnight: Array[int] = []

	func before_each():
		super.before_each()
		_hud = TopHud.new()
		add_child_autofree(_hud)
		_at_start = -1
		_shown_at_start = false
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

	## game.gd's feed: Arriving is BoardSystem.guest_queue, then the night progress.
	func _feed(progress: NightProgress) -> void:
		_hud.set_arriving(BoardSystem.guest_queue.size())
		_hud.set_night_progress(progress)

	func _on_level_started() -> void:
		_at_start = TurnSystem.get_night_progress().guests_until_midnight()
		_hud.set_arriving(BoardSystem.guest_queue.size())
		_hud.reset_night(TurnSystem.get_night_progress())
		_shown_at_start = _hud.is_countdown_shown()

	func _on_midnight() -> void:
		_midnight_turn = TurnSystem.current_turn
		var p := TurnSystem.get_night_progress()
		assert_true(p.after_midnight)
		assert_eq(p.guests_until_midnight(), 0)
		_feed(p)
		_hud.strike_midnight()

	func _on_spawned(guest: GuestInstance) -> void:
		if not guest.is_core_guest() or TurnSystem.is_after_midnight():
			return
		var p := TurnSystem.get_night_progress()
		_at_spawn.append(p.guests_until_midnight())
		if p.guests_until_midnight() == 0 and _zero_turn < 0:
			_zero_turn = TurnSystem.current_turn
		_feed(p)
		_shown_before_midnight.append(_hud.get_midnight_badge().value if _hud.is_countdown_shown() else -1)

	func test_default_night_never_shows_the_countdown():
		# level_1 / hungry_crowd: 6 core guests, midnight when the last one arrives.
		setup_level("level_1", "hungry_crowd")
		await run_level()
		assert_no_violations()
		assert_eq(_at_start, 6)
		assert_false(_shown_at_start, "6 arriving, 6 until Midnight: one number is enough")
		assert_eq(_at_spawn, [5, 4, 3, 2, 1, 0] as Array[int])
		assert_eq(_zero_turn, _midnight_turn, "0 left means midnight fires in that same arrival phase")
		assert_eq(_shown_before_midnight, [-1, -1, -1, -1, -1, -1] as Array[int])
		assert_true(_hud.get_night_stamp().is_midnight(), "the Night N stamp turned moonlit")

	func test_midnight_bell_shows_its_early_countdown():
		# Midnight Bell: midnight once 3 of 6 core guests have arrived.
		BoardSystem.relics[Vector2i(1, 1)] = create_relic("midnight_bell")
		BoardSystem.relics[Vector2i(1, 1)].board_position = Vector2i(1, 1)
		setup_level("level_1", "hungry_crowd")
		await run_level()
		BoardSystem.relics.clear()
		assert_no_violations()
		assert_eq(_at_start, 3, "the bell's threshold is set before the night's first read")
		assert_true(_shown_at_start, "6 arriving but 3 until Midnight: [crescent 3] shows")
		assert_eq(_at_spawn, [2, 1, 0] as Array[int], "the 3rd arrival is the midnight one")
		assert_eq(_zero_turn, _midnight_turn)
		assert_eq(_shown_before_midnight, [2, 1, -1] as Array[int], "never a 0: the Midnight arrival hides it")
		assert_true(_hud.get_night_stamp().is_midnight())
		assert_false(_hud.is_countdown_shown())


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


func test_boss_pill_sits_top_right_clear_of_the_centre_row():
	var hud := _hud(6, _progress(6))
	hud.set_boss(_boss("monkey_king"), 5)
	var pill := hud.get_boss_badge().get_rect()
	assert_gt(hud.size.x, 0.0, "the HUD spans the viewport")
	assert_almost_eq(pill.end.x, hud.size.x - TopHud.RIGHT_MARGIN, 1.0, "right-aligned")
	assert_lt(pill.end.y, TopHud.SAFE_HEIGHT, "inside the HUD band")
	var row := hud.get_night_stamp().get_rect().merge(hud.get_arriving_control().get_rect())
	assert_false(pill.intersects(row), "never over [Night N] [Arriving]")


func test_boss_tooltip_shows_needs_and_ability():
	var rows := BossBadge.tooltip_rows(_boss("tengu"), 5)
	assert_eq(rows[0], ["Tengu · Night 5 Boss", "Joy 10 · 8 Coins"])
	assert_eq(rows[1], ["Ability", "Joy fulfilled: Remaining Joy becomes Food."])
	assert_eq(rows[2], ["Ability", "Food fulfilled: Remaining Food becomes Joy."])
	assert_eq(rows.back()[0], "Draft for it")
	assert_true(rows.back()[1].contains("Night 5"))
	var monkey := BossBadge.tooltip_rows(_boss("monkey_king"), 5)
	assert_eq(monkey[0], ["Monkey King · Night 5 Boss", "Food 3 · Joy 3 · 8 Coins"])
	assert_true(monkey[1][1].begins_with("Need fulfilled: Clone self"))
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

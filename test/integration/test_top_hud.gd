# test/integration/test_top_hud.gd
extends "res://test/helpers/test_base.gd"

## The floating Top HUD and the End gong: NightProgress (the Moon Arc's mapping of the
## midnight rule), the Moon staying in sync with TurnSystem's real midnight, the gong's turn
## states, and the HUD widgets' behaviour.

const Gong = preload("res://src/ui/hanafuda/hanafuda_gong.gd")
const TopHud = preload("res://src/ui/hanafuda/hanafuda_top_hud.gd")


func _progress(total: int, arrived: int, midnight_arrivals: int, left: int = 0, left_at_midnight: int = 0,
		after: bool = false) -> NightProgress:
	var p := NightProgress.new()
	p.core_total = total
	p.core_arrived = arrived
	p.midnight_arrivals = midnight_arrivals
	p.core_left = left
	p.core_left_at_midnight = left_at_midnight
	p.after_midnight = after
	return p


func test_moon_reaches_the_notch_exactly_at_the_midnight_arrival():
	assert_eq(_progress(6, 0, 6).moon_progress(), 0.0, "Dusk before anyone arrives")
	assert_almost_eq(_progress(6, 3, 6).moon_progress(), 0.25, 0.0001, "halfway to midnight")
	assert_eq(_progress(6, 6, 6).moon_progress(), NightProgress.MIDNIGHT, "notch on the midnight arrival")
	assert_eq(_progress(6, 3, 3).moon_progress(), NightProgress.MIDNIGHT, "early midnight (threshold 50%)")
	assert_eq(_progress(6, 2, 6).guests_until_midnight(), 4)


func test_moon_travels_to_dawn_as_the_last_guests_go():
	assert_eq(_progress(6, 6, 6, 4, 4, true).moon_progress(), NightProgress.MIDNIGHT)
	assert_almost_eq(_progress(6, 6, 6, 2, 4, true).moon_progress(), 0.75, 0.0001)
	assert_eq(_progress(6, 6, 6, 0, 4, true).moon_progress(), 1.0, "Dawn once every core guest is gone")
	assert_eq(_progress(6, 6, 6, 0, 4, true).guests_until_midnight(), 0)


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


func test_moon_never_slides_back_within_a_night():
	var hud: TopHud = TopHud.new()
	add_child_autofree(hud)
	hud.reset_night(_progress(6, 0, 6))
	hud.set_night_progress(_progress(6, 4, 6))
	hud.set_night_progress(_progress(6, 4, 8))  # threshold moved later: hold, don't rewind
	var arc := hud.get_moon_arc()
	await wait_frames(120)
	assert_almost_eq(arc.displayed_progress(), 4.0 / 6.0 * 0.5, 0.01)
	hud.reset_night(_progress(5, 0, 5))
	assert_eq(arc.displayed_progress(), 0.0, "a new night snaps back to Dusk")


class TestMoonFollowsTheRealMidnight:
	extends "res://test/helpers/turn_test_base.gd"

	var _at_spawn: Array[float] = []
	var _at_midnight: float = -1.0
	var _after_midnight_at_signal: bool = false

	func before_each():
		super.before_each()
		_at_spawn.clear()
		_at_midnight = -1.0
		_after_midnight_at_signal = false
		EventBus.midnight_reached.connect(_on_midnight)
		EventBus.guest_spawned.connect(_on_spawned)

	func after_each():
		EventBus.midnight_reached.disconnect(_on_midnight)
		EventBus.guest_spawned.disconnect(_on_spawned)
		await super.after_each()

	func _on_midnight() -> void:
		var p := TurnSystem.get_night_progress()
		_at_midnight = p.moon_progress()
		_after_midnight_at_signal = p.after_midnight

	func _on_spawned(guest: GuestInstance) -> void:
		if guest.is_core_guest() and not TurnSystem.is_after_midnight():
			_at_spawn.append(TurnSystem.get_night_progress().moon_progress())

	func test_moon_hits_the_notch_on_the_midnight_turn_and_dawn_at_the_end():
		# level_1 / hungry_crowd: 6 core guests, midnight when the last one arrives.
		setup_level("level_1", "hungry_crowd")
		await run_level()
		assert_no_violations()
		assert_eq(_at_midnight, NightProgress.MIDNIGHT, "the Moon is on the notch when midnight fires")
		assert_true(_after_midnight_at_signal)
		assert_eq(_at_spawn.size(), 6)
		for i in _at_spawn.size():
			assert_almost_eq(_at_spawn[i], 0.5 * (i + 1) / 6.0, 0.0001, "arrival %d" % (i + 1))
		assert_eq(TurnSystem.get_night_progress().moon_progress(), 1.0, "Dawn once the night is over")

	func test_early_midnight_moves_the_notch_arrival():
		# Ox Hour Bell: midnight once 3 of 6 core guests have arrived.
		BoardSystem.relics[Vector2i(1, 1)] = create_relic("ox_hour_bell")
		BoardSystem.relics[Vector2i(1, 1)].board_position = Vector2i(1, 1)
		setup_level("level_1", "hungry_crowd")
		await run_level()
		BoardSystem.relics.clear()
		assert_no_violations()
		assert_eq(_at_midnight, NightProgress.MIDNIGHT, "notch on the 3rd arrival")
		assert_eq(_at_spawn.size(), 3, "the 3rd arrival is the midnight one")
		if _at_spawn.size() == 3:
			assert_almost_eq(_at_spawn[0], 0.5 / 3.0, 0.0001)
			assert_almost_eq(_at_spawn[1], 1.0 / 3.0, 0.0001)
			assert_eq(_at_spawn[2], NightProgress.MIDNIGHT)

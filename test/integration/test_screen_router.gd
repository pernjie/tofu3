extends GutTest

## ScreenRouter + ScreenTransitionOverlay + backdrops: swap at the midpoint, hook signal
## order, skipping, settings (skip / speed), previews and the backdrop registry.

const Router = preload("res://src/ui/routing/screen_router.gd")
const Settings = preload("res://src/systems/settings_store.gd")
const K = ScreenTransition.TransitionKind

var router: Node
var store: Node
var swaps: int = 0
var events: Array[String] = []


func before_each() -> void:
	swaps = 0
	events.clear()
	store = Settings.new()
	store.config_path = "user://test_screen_router.cfg"
	store.autosave = false
	add_child_autofree(store)
	router = Router.new()
	router.settings = store
	router.enable_pause_gate = false
	add_child_autofree(router)
	router.set_process(false)
	router.transition_started.connect(func(k: int, from: StringName, to: StringName) -> void:
		events.append("started %s %s>%s" % [ScreenTransition.kind_name(k), from, to]))
	router.transition_midpoint.connect(func(_k: int, to: StringName) -> void: events.append("midpoint %s" % to))
	router.transition_finished.connect(func(_k: int, to: StringName) -> void: events.append("finished %s" % to))
	router.screen_changed.connect(func(id: StringName) -> void: events.append("screen %s" % id))


func _swap() -> void:
	swaps += 1
	events.append("swap")


func _go(kind: int = K.FADE, to: StringName = &"hub") -> void:
	router.go_to(to, kind, _swap)


func test_every_kind_has_a_duration() -> void:
	for kind: int in K.values():
		if kind == K.NONE:
			assert_eq(ScreenTransition.duration(kind), 0.0)
		else:
			assert_gt(ScreenTransition.duration(kind), 0.5, ScreenTransition.kind_name(kind))


func test_swaps_at_midpoint_then_finishes() -> void:
	router.set_current_screen(&"title")
	events.clear()
	_go(K.FADE, &"hero_select")
	assert_true(router.is_transitioning())
	assert_true(router.overlay.is_showing())
	router.advance(0.3)
	assert_eq(swaps, 0, "still covering")
	router.advance(0.1)
	assert_eq(swaps, 1, "swapped at the midpoint")
	assert_eq(router.current_screen, &"hero_select")
	router.advance(1.0)
	assert_false(router.is_transitioning())
	assert_false(router.overlay.is_showing())
	assert_eq(events, ["started FADE title>hero_select", "swap", "screen hero_select", "midpoint hero_select",
			"finished hero_select"] as Array[String])


func test_skip_swaps_once_and_cleans_up() -> void:
	_go(K.TO_RUN_END_WIN)
	router.advance(0.1)
	router.skip()
	assert_eq(swaps, 1)
	assert_false(router.is_transitioning())
	assert_false(router.overlay.is_showing())
	router.advance(5.0)
	router.skip()
	assert_eq(swaps, 1, "nothing runs twice")


func test_skip_after_swap_only_finishes() -> void:
	_go(K.NIGHT_TO_HUB)
	router.advance(0.9)
	assert_eq(swaps, 1)
	router.skip()
	assert_eq(swaps, 1)
	assert_eq(events[-1], "finished hub")


func test_input_skips() -> void:
	for keycode: Key in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
		_go()
		var key := InputEventKey.new()
		key.keycode = keycode
		key.pressed = true
		router._input(key)
		assert_false(router.is_transitioning(), "key %d skips" % keycode)
	_go()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	router._input(click)
	assert_false(router.is_transitioning(), "a click skips")
	assert_eq(swaps, 4)
	var other := InputEventKey.new()
	other.keycode = KEY_A
	other.pressed = true
	assert_false(Router.is_skip_event(other), "other keys don't skip")


func test_skip_transitions_setting_is_instant() -> void:
	store.skip_transitions = true
	_go(K.HUB_TO_NIGHT, &"night")
	assert_false(router.is_transitioning())
	assert_eq(swaps, 1)
	assert_eq(events, ["started HUB_TO_NIGHT >night", "swap", "screen night", "midpoint night", "finished night"]
			as Array[String])


func test_force_instant_and_none() -> void:
	router.force_instant = true
	_go(K.FADE)
	assert_eq(swaps, 1)
	router.force_instant = false
	_go(K.NONE, &"night")
	assert_eq(swaps, 2)
	assert_false(router.is_transitioning())


func test_transition_speed_scales_duration() -> void:
	store.transition_speed = Settings.SPEED_FAST
	assert_almost_eq(router.effective_duration(K.FADE), 0.7 / 1.5, 0.0001)
	_go(K.FADE)
	router.advance(0.7 / 1.5 + 0.01)
	assert_false(router.is_transitioning())


func test_new_transition_finishes_the_running_one() -> void:
	_go(K.TITLE_TO_HERO, &"hero_select")
	_go(K.HERO_TO_NIGHT, &"hub")
	assert_eq(swaps, 1, "the first swap ran before the second transition began")
	assert_eq(router.current_screen, &"hero_select")
	assert_true(router.is_transitioning())
	router.skip()
	assert_eq(swaps, 2)
	assert_eq(router.current_screen, &"hub")


func test_overlay_preview_paints_every_kind() -> void:
	var overlay: ScreenTransitionOverlay = router.overlay
	for kind: int in K.values():
		for p: float in [0.0, 0.2, 0.5, 0.8, 1.0]:
			overlay.set_preview_progress(kind, p)
			assert_eq(overlay.is_showing(), kind != K.NONE)
			assert_eq(overlay.progress, p)
		await wait_physics_frames(1)
	overlay.clear_preview()
	assert_false(overlay.is_showing())
	assert_eq(overlay.get_draw_canvas().mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_cover_curve_is_full_at_the_swap() -> void:
	assert_eq(TransitionPainter.cover(0.0), 0.0)
	assert_eq(TransitionPainter.cover(ScreenTransition.SWAP_PROGRESS), 1.0)
	assert_eq(TransitionPainter.cover(1.0), 0.0)


func test_backdrop_registry_defaults_to_painted() -> void:
	var backdrop: ScreenBackdropProvider = router.create_backdrop(&"dawn", {"show_archway": true,
			"archway_title": "Tofu", "not_a_property": 1})
	assert_true(backdrop is PaintedStreetBackdrop)
	assert_eq(backdrop.get_mood(), &"dawn")
	assert_true(backdrop.show_archway)
	assert_eq(backdrop.archway_title, "Tofu")
	backdrop.free()


func test_registered_provider_replaces_painted() -> void:
	router.register_backdrop_provider(func() -> ScreenBackdropProvider:
		var b := PaintedStreetBackdrop.new()
		b.name = "Custom"
		return b)
	var backdrop: ScreenBackdropProvider = router.create_backdrop(&"run_end_win")
	assert_eq(String(backdrop.name), "Custom")
	assert_eq(backdrop.get_mood(), &"run_end_win")
	backdrop.free()
	router.clear_backdrop_provider()
	assert_false(router.backdrops.has_custom_provider())


func test_painted_backdrop_moods_draw_and_blend() -> void:
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	add_child_autofree(holder)
	var backdrop := PaintedStreetBackdrop.new()
	backdrop.show_archway = true
	backdrop.archway_title = "Tofu"
	holder.add_child(backdrop)
	assert_eq(backdrop.size, Vector2(1280, 720), "fills its parent")
	watch_signals(backdrop)
	for mood: StringName in ScreenBackdropProvider.MOODS:
		backdrop.set_mood(mood)
		assert_eq(backdrop.get_mood(), mood)
		await wait_physics_frames(1)
	assert_signal_emit_count(backdrop, "mood_changed", 3, "dusk -> dusk is not a change")
	backdrop.snap()
	assert_eq(backdrop.palette(), BackdropPalettes.RUN_END_LOSS, "the last mood set")
	backdrop.pulse_lanterns(1.0)
	backdrop.archway_zoom = 0.6
	holder.size = Vector2(1920, 1080)
	await wait_physics_frames(1)
	assert_true(BackdropPalettes.blend(BackdropPalettes.DUSK, BackdropPalettes.DAWN, 0.5)["sky_top"] is Color)

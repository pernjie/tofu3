extends GutTest

## PauseGate / PauseOverlay / SettingsOverlay: when Esc may pause, the menu's requests and
## settings written straight to the store. Uses its own router and store (no autoloads
## touched, the tree is never paused).

const Router = preload("res://src/ui/routing/screen_router.gd")
const Settings = preload("res://src/systems/settings_store.gd")

var router: Node
var store: Node
var gate: PauseGate


func before_each() -> void:
	store = Settings.new()
	store.config_path = "user://test_pause_settings.cfg"
	store.autosave = false
	add_child_autofree(store)
	router = Router.new()
	router.settings = store
	add_child_autofree(router)
	router.set_process(false)
	gate = router.pause_gate
	gate.pause_tree = false


func after_each() -> void:
	gate.close()


func test_pause_only_on_night_and_hub() -> void:
	for screen: StringName in [&"title", &"hero_select", &"run_end", &""]:
		router.set_current_screen(screen)
		assert_false(gate.can_open(), "no pause on '%s'" % screen)
	for screen: StringName in [&"night", &"hub"]:
		router.set_current_screen(screen)
		assert_true(gate.can_open(), "pause on '%s'" % screen)


func test_no_pause_during_transition_or_modal() -> void:
	router.set_current_screen(&"night")
	router.go_to(&"hub", ScreenTransition.TransitionKind.FADE)
	assert_false(gate.can_open())
	router.skip()
	assert_true(gate.can_open())
	var modal := Control.new()
	modal.add_to_group(PauseGate.MODAL_GROUP)
	add_child_autofree(modal)
	assert_false(gate.can_open(), "a visible modal owns Esc")
	modal.hide()
	assert_true(gate.can_open(), "a hidden one doesn't")


func test_esc_opens_and_resume_closes() -> void:
	router.set_current_screen(&"hub")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	gate._unhandled_input(esc)
	assert_true(gate.is_open())
	gate.pause_overlay.resume_button.pressed.emit()
	assert_false(gate.is_open())


func test_abandon_and_quit_are_requests() -> void:
	router.set_current_screen(&"night")
	watch_signals(gate)
	gate.open()
	gate.pause_overlay.abandon_button.pressed.emit()
	assert_signal_emitted(gate, "abandon_requested")
	assert_false(gate.is_open())
	gate.open()
	gate.pause_overlay.quit_button.pressed.emit()
	assert_signal_emitted(gate, "quit_requested")
	assert_false(gate.is_open())


func test_settings_overlay_writes_the_store() -> void:
	router.set_current_screen(&"night")
	gate.open()
	var pause := gate.pause_overlay
	pause.settings_button.pressed.emit()
	assert_true(pause.is_settings_open())
	var settings: SettingsOverlay = pause.settings_overlay
	assert_eq(settings.store, store)
	(settings.sliders[Settings.MUSIC_VOLUME] as HSlider).value = 35.0
	assert_almost_eq(store.music_volume, 0.35, 0.0001)
	assert_eq((settings.percent_labels[Settings.MUSIC_VOLUME] as Label).text, "35%")
	settings.skip_toggle.button_pressed = true
	assert_true(store.skip_transitions)
	settings.fullscreen_toggle.button_pressed = true
	assert_true(store.fullscreen)
	settings.speed_option.item_selected.emit(1)
	assert_eq(store.transition_speed, Settings.SPEED_FAST)
	store.sfx_volume = 0.5
	assert_eq((settings.sliders[Settings.SFX_VOLUME] as HSlider).value, 50.0, "reflects outside changes")
	settings.close_button.pressed.emit()
	assert_false(pause.is_settings_open())


func test_speed_index_and_percent_text() -> void:
	assert_eq(SettingsOverlay.speed_index(1.0), 0)
	assert_eq(SettingsOverlay.speed_index(1.6), 1)
	assert_eq(SettingsOverlay.percent_text(0.8), "80%")


func test_screen_ids_for_flow_scenes() -> void:
	assert_eq(LevelFlowManager.screen_id_for_scene("res://scenes/game.tscn"), &"night")
	assert_eq(LevelFlowManager.screen_id_for_scene("res://src/ui/screens/interlude/interlude_screen.tscn"), &"hub")
	assert_eq(LevelFlowManager.screen_id_for_scene("res://src/ui/screens/start/start_screen.tscn"), &"title")
	assert_eq(LevelFlowManager.screen_id_for_scene("res://src/ui/screens/run_end/run_end_screen.tscn"), &"run_end")
	assert_true(ScreenRouter.pause_gate != null, "the autoload router has a pause gate")

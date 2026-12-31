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
	assert_signal_not_emitted(gate, "abandon_requested", "Abandon Run asks first")
	gate.pause_overlay.abandon_confirm.confirm_button.pressed.emit()
	assert_signal_emitted(gate, "abandon_requested")
	assert_false(gate.is_open())
	gate.open()
	gate.pause_overlay.quit_button.pressed.emit()
	assert_signal_emitted(gate, "quit_requested")
	assert_false(gate.is_open())


func test_abandon_confirmation_cancel_and_esc_keep_the_menu_open() -> void:
	router.set_current_screen(&"hub")
	watch_signals(gate)
	gate.open()
	var pause := gate.pause_overlay
	pause.abandon_button.pressed.emit()
	assert_true(pause.is_abandon_confirm_open())
	var dialog: ConfirmDialog = pause.abandon_confirm
	assert_eq(dialog.title_label.text, "Abandon this run?")
	assert_eq(dialog.confirm_button.text, "Abandon Run")
	assert_eq(dialog.cancel_button.text, "Cancel")
	dialog.cancel_button.pressed.emit()
	assert_false(pause.is_abandon_confirm_open(), "Cancel closes the question")
	assert_true(gate.is_open(), "and leaves the pause menu up")
	assert_signal_not_emitted(gate, "abandon_requested")
	pause.abandon_button.pressed.emit()
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	pause.abandon_confirm._input(esc)
	assert_false(pause.is_abandon_confirm_open(), "Esc cancels the question")
	assert_true(gate.is_open(), "Esc on the question never closes the pause menu")
	await wait_physics_frames(1)
	pause.abandon_button.pressed.emit()
	pause.abandon_button.pressed.emit()
	assert_eq(pause.get_children().filter(func(n: Node) -> bool: return n is ConfirmDialog).size(), 1,
			"one question at a time")
	pause.abandon_confirm.cancel()
	assert_signal_not_emitted(gate, "abandon_requested")


func test_menu_button_opens_the_pause_menu_like_esc() -> void:
	router.set_current_screen(&"title")
	assert_false(router.open_pause_menu(), "no pause menu on the Title")
	router.set_current_screen(&"night")
	var gear := SystemMenuButton.new()
	add_child_autofree(gear)
	gear.pressed.connect(router.open_pause_menu)
	gear.pressed.emit()
	assert_true(gate.is_open())
	assert_false(router.open_pause_menu(), "already open")
	assert_eq(gear.tooltip_text, "Menu (Esc)")
	assert_eq(gear.focus_mode, Control.FOCUS_NONE, "system UI never steals keyboard focus")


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

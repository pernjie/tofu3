class_name PauseOverlay
extends Control

## Pause menu (opened by PauseGate on Esc during a Night or in the Hub): Resume, Settings,
## Abandon Run, Quit on a Hanafuda lacquer panel over a night tint. Settings opens a
## SettingsOverlay on top; Esc closes the top-most of the two. The overlay only emits
## requests; PauseGate / LevelFlowManager act on them. Runs while the tree is paused.

signal resume_pressed
signal abandon_pressed
signal quit_pressed

var resume_button: Button
var settings_button: Button
var abandon_button: Button
var quit_button: Button
var settings_overlay: SettingsOverlay = null
## Store the Settings overlay edits (null = the SettingsStore autoload).
var settings_store: Node = null


func _init() -> void:
	name = "PauseOverlay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = OverlayTheme.get_theme()
	add_child(OverlayTheme.make_dim())
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(360.0, 0.0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	column.add_child(OverlayTheme.make_title(tr("UI_PAUSE_TITLE")))
	column.add_child(HSeparator.new())
	resume_button = _add_button(column, "ResumeButton", "UI_PAUSE_RESUME", OverlayTheme.ButtonKind.JADE)
	settings_button = _add_button(column, "SettingsButton", "UI_PAUSE_SETTINGS", OverlayTheme.ButtonKind.LACQUER)
	abandon_button = _add_button(column, "AbandonButton", "UI_PAUSE_ABANDON", OverlayTheme.ButtonKind.CRIMSON)
	quit_button = _add_button(column, "QuitButton", "UI_PAUSE_QUIT", OverlayTheme.ButtonKind.CRIMSON)
	resume_button.pressed.connect(func() -> void: resume_pressed.emit())
	settings_button.pressed.connect(open_settings)
	abandon_button.pressed.connect(func() -> void: abandon_pressed.emit())
	quit_button.pressed.connect(func() -> void: quit_pressed.emit())


func _ready() -> void:
	_focus.call_deferred(resume_button)


func open_settings() -> void:
	if settings_overlay != null:
		return
	settings_overlay = SettingsOverlay.new()
	settings_overlay.store = settings_store
	settings_overlay.closed.connect(_on_settings_closed)
	add_child(settings_overlay)


func is_settings_open() -> bool:
	return settings_overlay != null


func _input(event: InputEvent) -> void:
	# The settings overlay is a later child, so it sees Esc first and closes itself.
	if event.is_action_pressed("ui_cancel") and not event.is_echo() and settings_overlay == null:
		resume_pressed.emit()
		get_viewport().set_input_as_handled()


## Deferred focus that tolerates the menu closing in the same frame it opened.
static func _focus(control: Control) -> void:
	if is_instance_valid(control) and control.is_inside_tree():
		control.grab_focus()


func _on_settings_closed() -> void:
	settings_overlay = null
	if is_inside_tree():
		settings_button.grab_focus()


func _add_button(parent: Control, node_name: String, key: String, kind: OverlayTheme.ButtonKind) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = tr(key)
	button.custom_minimum_size = Vector2(0.0, 46.0)
	OverlayTheme.style_button(button, kind)
	parent.add_child(button)
	return button

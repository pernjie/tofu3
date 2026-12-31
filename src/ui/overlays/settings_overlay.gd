class_name SettingsOverlay
extends Control

## Settings menu: Master / Music / SFX volume sliders with percentage labels, Fullscreen and
## Skip Transitions toggles, Transition Speed (Normal / Fast) and Close, on the Hanafuda
## lacquer panel (OverlayTheme). Every change is written straight to the settings store
## (SettingsStore autoload unless `store` is set before the node enters the tree), which
## persists and applies it. Esc or Close emits `closed` and frees the overlay.

signal closed

const Settings = preload("res://src/systems/settings_store.gd")

const VOLUME_ROWS: Array[Array] = [
	[Settings.MASTER_VOLUME, "UI_SETTINGS_MASTER_VOLUME"],
	[Settings.MUSIC_VOLUME, "UI_SETTINGS_MUSIC_VOLUME"],
	[Settings.SFX_VOLUME, "UI_SETTINGS_SFX_VOLUME"],
]
## Transition Speed choices, in OptionButton order: [label key, speed].
const SPEEDS: Array[Array] = [
	["UI_SETTINGS_SPEED_NORMAL", Settings.SPEED_NORMAL],
	["UI_SETTINGS_SPEED_FAST", Settings.SPEED_FAST],
]

## The settings store to edit; null = the SettingsStore autoload.
var store: Node = null

## Setting key -> HSlider / its percentage Label.
var sliders: Dictionary = {}
var percent_labels: Dictionary = {}
var fullscreen_toggle: CheckButton
var skip_toggle: CheckButton
var speed_option: OptionButton
var close_button: Button


func _init() -> void:
	name = "SettingsOverlay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = OverlayTheme.get_theme()


func _ready() -> void:
	if store == null:
		store = get_node_or_null("/root/SettingsStore")
	_build()
	refresh()
	if store:
		store.settings_changed.connect(_on_store_changed)
	PauseOverlay._focus.call_deferred(sliders[Settings.MASTER_VOLUME])


func refresh() -> void:
	if store == null:
		return
	for key: StringName in sliders:
		var value := float(store.get_value(key))
		(sliders[key] as HSlider).set_value_no_signal(round(value * 100.0))
		(percent_labels[key] as Label).text = percent_text(value)
	fullscreen_toggle.set_pressed_no_signal(bool(store.get_value(Settings.FULLSCREEN)))
	skip_toggle.set_pressed_no_signal(bool(store.get_value(Settings.SKIP_TRANSITIONS)))
	speed_option.select(speed_index(float(store.get_value(Settings.TRANSITION_SPEED))))


func close() -> void:
	closed.emit()
	queue_free()


## "80%" for 0.8 (locales/en.csv UI_SETTINGS_PERCENT).
static func percent_text(value: float) -> String:
	return String(TranslationServer.translate("UI_SETTINGS_PERCENT")).format({"value": int(round(value * 100.0))})


## The SPEEDS entry closest to `speed`.
static func speed_index(speed: float) -> int:
	var best := 0
	for i in SPEEDS.size():
		if absf(float(SPEEDS[i][1]) - speed) < absf(float(SPEEDS[best][1]) - speed):
			best = i
	return best


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		close()
		get_viewport().set_input_as_handled()


func _build() -> void:
	add_child(OverlayTheme.make_dim())
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(560.0, 0.0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	column.add_child(OverlayTheme.make_title(tr("UI_SETTINGS_TITLE")))
	column.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 14)
	column.add_child(grid)
	for row: Array in VOLUME_ROWS:
		_add_volume_row(grid, row[0], row[1])
	fullscreen_toggle = _add_toggle(column, "FullscreenToggle", "UI_SETTINGS_FULLSCREEN", Settings.FULLSCREEN)
	skip_toggle = _add_toggle(column, "SkipTransitionsToggle", "UI_SETTINGS_SKIP_TRANSITIONS",
			Settings.SKIP_TRANSITIONS)
	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 18)
	column.add_child(speed_row)
	var speed_label := Label.new()
	speed_label.text = tr("UI_SETTINGS_TRANSITION_SPEED")
	speed_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_row.add_child(speed_label)
	speed_option = OptionButton.new()
	speed_option.name = "TransitionSpeedOption"
	speed_option.custom_minimum_size = Vector2(170.0, 0.0)
	for i in SPEEDS.size():
		speed_option.add_item(tr(SPEEDS[i][0]), i)
	speed_option.item_selected.connect(func(index: int) -> void:
		_write_setting(Settings.TRANSITION_SPEED, float(SPEEDS[index][1])))
	speed_row.add_child(speed_option)
	column.add_child(HSeparator.new())
	close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.text = tr("UI_SETTINGS_CLOSE")
	close_button.custom_minimum_size = Vector2(0.0, 46.0)
	OverlayTheme.style_button(close_button, OverlayTheme.ButtonKind.JADE)
	close_button.pressed.connect(close)
	column.add_child(close_button)


func _add_volume_row(grid: GridContainer, key: StringName, label_key: String) -> void:
	var label := Label.new()
	label.text = tr(label_key)
	grid.add_child(label)
	var slider := HSlider.new()
	slider.name = "%sSlider" % String(key).to_pascal_case()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.custom_minimum_size = Vector2(240.0, 24.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(value: float) -> void:
		_write_setting(key, value / 100.0)
		(percent_labels[key] as Label).text = percent_text(value / 100.0))
	grid.add_child(slider)
	var percent := Label.new()
	percent.custom_minimum_size = Vector2(64.0, 0.0)
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percent.add_theme_color_override("font_color", OverlayTheme.TEXT_MUTED)
	grid.add_child(percent)
	sliders[key] = slider
	percent_labels[key] = percent


func _add_toggle(parent: Control, node_name: String, label_key: String, key: StringName) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.name = node_name
	toggle.text = tr(label_key)
	toggle.toggled.connect(func(on: bool) -> void: _write_setting(key, on))
	parent.add_child(toggle)
	return toggle


func _write_setting(key: StringName, value: Variant) -> void:
	if store:
		store.set_value(key, value)


func _on_store_changed(_key: StringName, _value: Variant) -> void:
	refresh()


func _exit_tree() -> void:
	if store and store.settings_changed.is_connected(_on_store_changed):
		store.settings_changed.disconnect(_on_store_changed)

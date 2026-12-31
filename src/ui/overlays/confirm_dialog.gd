class_name ConfirmDialog
extends Control

## A small yes / no question on the Hanafuda lacquer panel (OverlayTheme) over a night tint:
## a title, one line of body text, then the confirm button (crimson: it does something you
## can't take back) and Cancel. Esc, Cancel or a click on the tint cancels; the dialog emits
## `confirmed` or `cancelled` once and frees itself. Runs while the tree is paused (the pause
## menu's Abandon Run uses it). Focus starts on Cancel, so Enter never confirms by accident.

signal confirmed
signal cancelled

var title_label: Label
var body_label: Label
var confirm_button: Button
var cancel_button: Button

var _done: bool = false


func _init() -> void:
	name = "ConfirmDialog"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = OverlayTheme.get_theme()
	var dim := OverlayTheme.make_dim()
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(420.0, 0.0)
	panel.add_theme_stylebox_override("panel", OverlayTheme.tinted_panel_style(OverlayTheme.PANEL, OverlayTheme.CRIMSON))
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	title_label = OverlayTheme.make_title("")
	title_label.name = "Title"
	column.add_child(title_label)
	body_label = OverlayTheme.make_label("", "body", 19, OverlayTheme.TEXT)
	body_label.name = "Body"
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.custom_minimum_size = Vector2(360.0, 0.0)
	column.add_child(body_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	confirm_button = OverlayTheme.make_button("ConfirmButton", "", OverlayTheme.ButtonKind.CRIMSON, Vector2(170.0, 46.0))
	cancel_button = OverlayTheme.make_button("CancelButton", "", OverlayTheme.ButtonKind.LACQUER, Vector2(170.0, 46.0))
	row.add_child(confirm_button)
	row.add_child(cancel_button)
	confirm_button.pressed.connect(confirm)
	cancel_button.pressed.connect(cancel)


## Sets the text (already translated) before or after the dialog enters the tree.
func setup(title: String, body: String, confirm_text: String, cancel_text: String) -> void:
	title_label.text = title
	body_label.text = body
	confirm_button.text = confirm_text
	cancel_button.text = cancel_text


func _ready() -> void:
	PauseOverlay._focus.call_deferred(cancel_button)


func confirm() -> void:
	_finish(true)


func cancel() -> void:
	_finish(false)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		cancel()


func _on_dim_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		cancel()


func _finish(ok: bool) -> void:
	if _done:
		return
	_done = true
	if ok:
		confirmed.emit()
	else:
		cancelled.emit()
	queue_free()

class_name GuestInfoModal
extends Control

## The GuestInfoPanel on its own, without the 3D lineup: a soft night dim over the screen and the
## panel centred on it (the Hub's kōsatsu boss notice opens this). In PauseGate.MODAL_GROUP, so Esc
## never pauses over it; Esc, the panel's × or a click on the dim closes it.

signal closed

var panel: GuestInfoPanel
var _dim: ColorRect


func _init() -> void:
	name = "GuestInfoModal"
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(PauseGate.MODAL_GROUP)
	_dim = OverlayTheme.make_dim()
	_dim.name = "Dim"
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_dim_input)
	add_child(_dim)
	var centre := CenterContainer.new()
	centre.name = "Centre"
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	panel = GuestInfoPanel.new()
	panel.close_requested.connect(close)
	centre.add_child(panel)


## Shows `entry` (a boss: its arrival Night from `boss_night`).
func open_entry(entry: GuestLineupEntry, boss_night: int = 0) -> void:
	panel.show_entry(entry, boss_night)
	show()


func close() -> void:
	if visible:
		hide()
		closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()


func _on_dim_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		close()

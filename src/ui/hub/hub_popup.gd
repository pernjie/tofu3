class_name HubPopup
extends Panel

## Base for the Dawn Hub's centred popups (the deck view, the upcoming guests): the lacquer
## panel (OverlayTheme), a champagne title, a scrolling flow of entries and a footer row of
## themed buttons. Hidden until open(); in PauseGate.MODAL_GROUP, so Esc never pauses over it
## and instead reaches on_cancel() (close, unless a subclass backs out of a mode first).

signal closed

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const POPUP_SIZE: Vector2 = Vector2(1024.0, 576.0)

var title_label: Label
## The entries (cards, guests), laid out left to right and wrapped.
var flow: HFlowContainer
var footer: HBoxContainer
var scroll: ScrollContainer
var _column: VBoxContainer


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_CENTER)
	set_popup_size(POPUP_SIZE)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	add_theme_stylebox_override("panel", OverlayTheme.panel_style())
	add_to_group(PauseGate.MODAL_GROUP)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	title_label = OverlayTheme.make_label("", "display", 26, Style.CHAMPAGNE)
	title_label.name = "Title"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title_label)
	_column = column
	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	flow = HFlowContainer.new()
	flow.name = "Flow"
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 14)
	scroll.add_child(flow)
	footer = HBoxContainer.new()
	footer.name = "Footer"
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 18)
	column.add_child(footer)


## Centred size of the popup (a subclass with a bigger body asks for more room).
func set_popup_size(popup_size: Vector2) -> void:
	offset_left = -popup_size.x * 0.5
	offset_right = popup_size.x * 0.5
	offset_top = -popup_size.y * 0.5
	offset_bottom = popup_size.y * 0.5


## Replaces the scrolling entry flow with a body of the subclass's own (it fills the space
## between the title and the footer).
func set_body(body: Control) -> void:
	scroll.visible = false
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.add_child(body)
	_column.move_child(body, scroll.get_index())


## A row under the title (a subtitle or caption) of the subclass's own.
func add_header_row(row: Control) -> void:
	_column.add_child(row)
	_column.move_child(row, title_label.get_index() + 1)


func open() -> void:
	show()


func close() -> void:
	if visible:
		hide()
		closed.emit()


## Esc while open: closes (subclasses may back out of a mode first).
func on_cancel() -> void:
	close()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		on_cancel()


## A themed footer button (Hub popups share one size and face).
func add_footer_button(node_name: String, kind: OverlayTheme.ButtonKind) -> Button:
	var button := OverlayTheme.make_button(node_name, "", kind, Vector2(200.0, 42.0))
	button.add_theme_font_size_override("font_size", 18)
	footer.add_child(button)
	return button


func clear_entries() -> void:
	for child in flow.get_children():
		flow.remove_child(child)
		child.queue_free()

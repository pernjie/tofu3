extends CanvasLayer
## Look-dev HUD: title pill (top-left), orbit hint (top-right) and the bottom control dock.
##
## Mirrors the study's 08_ui.js / styles.css (warm twilight-indigo glass + parchment chips).
## Nothing is placed over the stalls. Emits option_selected(group, value); the sandbox
## calls sync() with its current state so the chips always reflect it (also after drags).
## Other look-dev scenes reuse it by setting groups / title_text / subtitle_text / actions
## before adding it to the tree (actions are one-shot buttons -> action_pressed(id)).

signal option_selected(group: String, value: String)
signal action_pressed(id: String)

const GROUPS: Array[Dictionary] = [
	{"id": "view", "label": "View",
		"items": [["both", "Both Stalls"], ["tofu", "Solo Tofu"], ["theatre", "Solo Theatre"]]},
	{"id": "tier", "label": "Tier", "items": [["1", "T1"], ["2", "T2"], ["3", "T3"]]},
	{"id": "state", "label": "State", "items": [["full", "Full / Active"], ["half", "Half / Busy"], ["empty", "Empty"]]},
	{"id": "lanterns", "label": "Lanterns", "items": [["0", "0"], ["1", "1"], ["2", "2"]]},
	{"id": "camera", "label": "Camera",
		"items": [["front", "Front Compare"], ["game", "2.5D Game View"], ["side", "3/4 Side"]]},
	{"id": "lighting", "label": "Lighting", "items": [["dusk", "Dusk Lantern"], ["midnight", "Midnight"]]},
]
const INK: Color = Color(0.965, 0.918, 0.831)
const INK_SOFT: Color = Color(0.965, 0.918, 0.831, 0.62)
const AMBER: Color = Color(1.0, 0.718, 0.4)
const CHIP_TEXT_ON: Color = Color(0.165, 0.114, 0.094)
const GLASS: Color = Color(0.135, 0.108, 0.255, 0.9)
const EDGE: Color = Color(1.0, 0.894, 0.745, 0.14)

var groups: Array[Dictionary] = GROUPS
var title_text: String = "Stall Baseline Study"
var subtitle_text: String = "Product vs. Service · Godot Look-dev"
## [[id, label], ...] one-shot buttons appended to the dock.
var actions: Array = []

var _buttons: Dictionary = {}


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.name = "HudRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.add_child(_build_badge())
	root.add_child(_build_hint())
	root.add_child(_build_dock())


## state: {view, tier, state, lanterns, camera, lighting} (values as strings or ints).
func sync(state: Dictionary) -> void:
	for group in _buttons:
		var active := str(state.get(group, ""))
		var row: Dictionary = _buttons[group]
		for key in row:
			(row[key] as Button).set_pressed_no_signal(key == active)


func _build_badge() -> Control:
	var badge := PanelContainer.new()
	badge.name = "Badge"
	badge.position = Vector2(18, 18)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", _glass(999, Vector4(8, 8, 18, 8)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	badge.add_child(row)
	var mark := BadgeMark.new()
	mark.custom_minimum_size = Vector2(38, 38)
	row.add_child(mark)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_child(_label(title_text, 15, INK, true))
	text.add_child(_label(subtitle_text, 11, INK_SOFT))
	row.add_child(text)
	return badge


func _build_hint() -> Control:
	var hint := PanelContainer.new()
	hint.name = "Hint"
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.094, 0.075, 0.188, 0.42)
	box.border_color = Color(1.0, 0.894, 0.745, 0.08)
	box.set_border_width_all(1)
	box.set_corner_radius_all(999)
	box.content_margin_left = 11
	box.content_margin_right = 11
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	hint.add_theme_stylebox_override("panel", box)
	hint.add_child(_label("Drag to orbit · Scroll to zoom", 11, INK_SOFT))
	hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.offset_right = -22
	hint.offset_top = 24
	return hint


func _build_dock() -> Control:
	var dock := PanelContainer.new()
	dock.name = "Dock"
	dock.add_theme_stylebox_override("panel", _glass(18, Vector4(11, 8, 11, 9)))
	dock.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dock.offset_bottom = -16
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	dock.add_child(row)
	for i in groups.size():
		if i > 0:
			row.add_child(_separator())
		row.add_child(_build_group(groups[i]))
	for action in actions:
		row.add_child(_separator())
		row.add_child(_build_action(action[0], action[1]))
	return dock


func _separator() -> ColorRect:
	var sep := ColorRect.new()
	sep.color = Color(1.0, 0.894, 0.745, 0.14)
	sep.custom_minimum_size = Vector2(1, 0)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sep


func _build_action(action_id: String, text: String) -> Control:
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_END
	var chip := _chip(text)
	chip.toggle_mode = false
	chip.add_theme_color_override("font_color", INK)
	chip.add_theme_stylebox_override("normal", _chip_box(Color(1.0, 0.894, 0.745, 0.08), Color(1.0, 0.894, 0.745, 0.18)))
	chip.pressed.connect(func() -> void: action_pressed.emit(action_id))
	col.add_child(chip)
	return col


func _build_group(spec: Dictionary) -> Control:
	var group_id: String = spec["id"]
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var title := _label(String(spec["label"]).to_upper(), 9, INK_SOFT)
	title.add_theme_constant_override("outline_size", 0)
	var title_pad := MarginContainer.new()
	title_pad.add_theme_constant_override("margin_left", 4)
	title_pad.add_child(title)
	col.add_child(title_pad)
	var seg := PanelContainer.new()
	var seg_box := StyleBoxFlat.new()
	seg_box.bg_color = Color(0.055, 0.043, 0.125, 0.45)
	seg_box.border_color = Color(1.0, 0.894, 0.745, 0.06)
	seg_box.set_border_width_all(1)
	seg_box.set_corner_radius_all(12)
	seg_box.set_content_margin_all(2)
	seg.add_theme_stylebox_override("panel", seg_box)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 2)
	seg.add_child(chips)
	col.add_child(seg)
	var button_group := ButtonGroup.new()
	var row: Dictionary = {}
	for item in spec["items"]:
		var key: String = item[0]
		var chip := _chip(item[1])
		chip.button_group = button_group
		chip.pressed.connect(func() -> void: option_selected.emit(group_id, key))
		chips.add_child(chip)
		row[key] = chip
	_buttons[group_id] = row
	return col


func _chip(text: String) -> Button:
	var chip := Button.new()
	chip.text = text
	chip.toggle_mode = true
	chip.focus_mode = Control.FOCUS_NONE
	chip.add_theme_font_size_override("font_size", 11)
	chip.add_theme_color_override("font_color", INK_SOFT)
	chip.add_theme_color_override("font_hover_color", INK)
	chip.add_theme_color_override("font_pressed_color", CHIP_TEXT_ON)
	chip.add_theme_color_override("font_hover_pressed_color", CHIP_TEXT_ON)
	var off := _chip_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0))
	var hover := _chip_box(Color(1.0, 0.894, 0.745, 0.07), Color(0, 0, 0, 0))
	var on := _chip_box(Color(0.988, 0.855, 0.66), Color(1.0, 0.84, 0.63, 0.9))
	on.shadow_color = Color(1.0, 0.667, 0.353, 0.28)
	on.shadow_size = 4
	on.shadow_offset = Vector2(0, 2)
	chip.add_theme_stylebox_override("normal", off)
	chip.add_theme_stylebox_override("hover", hover)
	chip.add_theme_stylebox_override("pressed", on)
	chip.add_theme_stylebox_override("hover_pressed", on)
	chip.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return chip


func _chip_box(bg: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(9)
	box.content_margin_left = 9
	box.content_margin_right = 9
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	box.anti_aliasing = true
	return box


func _glass(radius: int, margins: Vector4) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = GLASS
	box.border_color = EDGE
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = margins.x
	box.content_margin_top = margins.y
	box.content_margin_right = margins.z
	box.content_margin_bottom = margins.w
	box.shadow_color = Color(0.031, 0.024, 0.086, 0.4)
	box.shadow_size = 14
	box.shadow_offset = Vector2(0, 8)
	return box


func _label(text: String, size: int, color: Color, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if bold:
		var font := SystemFont.new()
		font.font_weight = 700
		label.add_theme_font_override("font", font)
	return label


## Little yatai glyph in the title pill (the study's SVG mark, drawn with primitives).
class BadgeMark:
	extends Control

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, 19.0, Color(0.07, 0.055, 0.157, 0.55))
		draw_circle(c, 13.0, Color(1.0, 0.745, 0.43, 0.16))
		draw_arc(c, 18.5, 0.0, TAU, 48, Color(1.0, 0.784, 0.55, 0.18), 1.0, true)
		var s := 28.0 / 32.0
		var o := c - Vector2(14, 14)
		var p := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
		draw_rect(Rect2(p.call(9.5, 15.0), Vector2(13, 8) * s), Color(1.0, 0.7, 0.29, 0.9))
		draw_line(p.call(7, 13), p.call(7, 25), Color(0.79, 0.553, 0.353), 2.4 * s, true)
		draw_line(p.call(25, 13), p.call(25, 25), Color(0.79, 0.553, 0.353), 2.4 * s, true)
		draw_line(p.call(6, 25.5), p.call(26, 25.5), Color(0.79, 0.553, 0.353), 2.4 * s, true)
		draw_polyline(PackedVector2Array([p.call(4, 13.5), p.call(16, 6), p.call(28, 13.5)]),
				Color(1.0, 0.81, 0.54), 2.2 * s, true)
		for i in 3:
			draw_circle(p.call(12 + 4 * i, 27.6), 1.1 * s, Color(1.0, 0.9, 0.66, 0.35 if i == 2 else 1.0))

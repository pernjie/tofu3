class_name OverlayTheme
extends RefCounted

## Shared Hanafuda-styled Theme for modal menus (PauseOverlay, SettingsOverlay): a deep
## lacquer-indigo panel with an antique-gold border, cream / washi text in the Hanafuda
## fonts, cinnabar buttons (jade for the primary action) and lacquer sliders and toggles.
## Built once and cached; style_button() picks a button's colour family. The menu screens
## (Title, Hero Select, Hub, Run End) build their buttons, labels and panels with
## make_button(), make_label() and tinted_panel_style() so every screen shares one look.

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")

enum ButtonKind { CRIMSON, JADE, LACQUER }

## The night tint behind every modal menu (docs/art-direction.md: overlays dim with a clean
## night tint).
const DIM: Color = Color(0.05, 0.04, 0.11, 0.72)
const PANEL: Color = Color("1b1530")
const PANEL_BORDER: Color = Style.BRONZE_GOLD
const TEXT: Color = Style.CREAM
const TEXT_MUTED: Color = Color("b9aa95")
const TITLE: Color = Style.CHAMPAGNE
const CRIMSON: Color = Color("a62c22")
const JADE: Color = Color("2f7a5f")
const LACQUER: Color = Color("2c2445")
const BODY_SIZE: int = 20
const TITLE_SIZE: int = 34

static var _theme: Theme = null


static func get_theme() -> Theme:
	if _theme == null:
		_theme = _build()
	return _theme


static func panel_style() -> StyleBoxFlat:
	var box := _box(PANEL, PANEL_BORDER, 3, 10)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	box.shadow_size = 18
	box.set_content_margin_all(28.0)
	return box


## Colours a button with one of the ButtonKind families (normal, hover, pressed, focus).
static func style_button(button: Button, kind: ButtonKind) -> void:
	var base: Color = {ButtonKind.CRIMSON: CRIMSON, ButtonKind.JADE: JADE, ButtonKind.LACQUER: LACQUER}[kind]
	button.add_theme_stylebox_override("normal", _button_box(base, Style.ANTIQUE_BRONZE))
	button.add_theme_stylebox_override("hover", _button_box(base.lightened(0.14), Style.BRONZE_GOLD))
	button.add_theme_stylebox_override("pressed", _button_box(base.darkened(0.2), Style.BRONZE_GOLD))
	button.add_theme_stylebox_override("focus", _focus_box())
	button.add_theme_stylebox_override("disabled", _button_box(base.darkened(0.45), Color(Style.ANTIQUE_BRONZE, 0.5)))


static func make_title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Style.font("display"))
	label.add_theme_font_size_override("font_size", TITLE_SIZE)
	label.add_theme_color_override("font_color", TITLE)
	return label


## A themed Button named `node_name` in a ButtonKind family (menu screens and overlays).
static func make_button(node_name: String, text: String, kind: ButtonKind,
		min_size: Vector2 = Vector2(0.0, 46.0)) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = min_size
	button.add_theme_font_override("font", Style.font("bold"))
	button.add_theme_font_size_override("font_size", BODY_SIZE)
	for state: String in ["font_color", "font_focus_color"]:
		button.add_theme_color_override(state, TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", TITLE)
	button.add_theme_color_override("font_disabled_color", Color(TEXT_MUTED, 0.6))
	style_button(button, kind)
	return button


## A Label in a Hanafuda face ("display", "title", "body", "bold", "num", "caps").
static func make_label(text: String, face: String, font_size: int, color: Color, shadow: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	style_label(label, face, font_size, color, shadow)
	return label


## Restyles an existing Label (scene-built screens); `shadow` adds a soft ink drop shadow so
## headers read over a busy backdrop.
static func style_label(label: Label, face: String, font_size: int, color: Color, shadow: bool = false) -> void:
	label.add_theme_font_override("font", Style.font(face))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if shadow:
		label.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.05, 0.75))
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", 3)
		label.add_theme_constant_override("shadow_outline_size", 6)


## A lacquer panel box in any fill / border (panel_style() is the indigo + gold one).
static func tinted_panel_style(fill: Color, border: Color, border_w: int = 3, margin: float = 28.0) -> StyleBoxFlat:
	var box := _box(fill, border, border_w, 10)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	box.shadow_size = 18
	box.set_content_margin_all(margin)
	return box


## A full-rect night tint that swallows clicks to the screen underneath.
static func make_dim() -> ColorRect:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	return dim


static func _build() -> Theme:
	var theme := Theme.new()
	theme.default_font = Style.font("body")
	theme.default_font_size = BODY_SIZE
	theme.set_stylebox("panel", "PanelContainer", panel_style())
	theme.set_color("font_color", "Label", TEXT)
	for type: String in ["Button", "CheckButton", "OptionButton"]:
		theme.set_font("font", type, Style.font("bold"))
		theme.set_color("font_color", type, TEXT)
		theme.set_color("font_hover_color", type, Color.WHITE)
		theme.set_color("font_pressed_color", type, TITLE)
		theme.set_color("font_focus_color", type, Color.WHITE)
		theme.set_stylebox("focus", type, _focus_box())
	theme.set_stylebox("normal", "Button", _button_box(CRIMSON, Style.ANTIQUE_BRONZE))
	theme.set_stylebox("hover", "Button", _button_box(CRIMSON.lightened(0.14), Style.BRONZE_GOLD))
	theme.set_stylebox("pressed", "Button", _button_box(CRIMSON.darkened(0.2), Style.BRONZE_GOLD))
	theme.set_font("font", "CheckButton", Style.font("body"))
	theme.set_icon("checked", "CheckButton", toggle_icon(true))
	theme.set_icon("unchecked", "CheckButton", toggle_icon(false))
	for state: String in ["normal", "hover", "pressed"]:
		theme.set_stylebox(state, "OptionButton", _button_box(LACQUER.lightened(0.08 if state == "hover" else 0.0),
				Style.ANTIQUE_BRONZE))
		theme.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())
	var track := _box(Color("120e22"), Style.ANTIQUE_BRONZE, 1, 4)
	track.content_margin_top = 4.0
	track.content_margin_bottom = 4.0
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", _box(Style.AMBER.darkened(0.15), Style.AMBER.darkened(0.15), 0, 4))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _box(Style.AMBER, Style.AMBER, 0, 4))
	theme.set_stylebox("panel", "PopupMenu", _box(PANEL, PANEL_BORDER, 2, 6))
	theme.set_color("font_color", "PopupMenu", TEXT)
	theme.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	theme.set_font("font", "PopupMenu", Style.font("body"))
	return theme


## A lacquer pill switch drawn per pixel (no image assets): jade track when on, dark lacquer
## when off, an antique-bronze rim and a cream knob.
static func toggle_icon(on: bool) -> ImageTexture:
	var w := 46
	var h := 24
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var r := h * 0.5 - 1.0
	var a := Vector2(h * 0.5, h * 0.5)
	var b := Vector2(w - h * 0.5, h * 0.5)
	var knob := b if on else a
	var track := JADE if on else Color("120e22")
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) - r
			var col := Color(0.0, 0.0, 0.0, 0.0)
			var cover := clampf(0.5 - d, 0.0, 1.0)
			if cover > 0.0:
				var rim := clampf(d + 2.5, 0.0, 1.0)
				col = track.lerp(Style.ANTIQUE_BRONZE, rim)
				col.a = cover
			var k := clampf(0.5 - (p.distance_to(knob) - (r - 3.5)), 0.0, 1.0)
			if k > 0.0:
				col = col.lerp(Style.CREAM, k)
				col.a = maxf(col.a, k)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _box(fill: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(border_w)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	return box


static func _button_box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := _box(fill, border, 2, 6)
	box.content_margin_left = 22.0
	box.content_margin_right = 22.0
	box.content_margin_top = 9.0
	box.content_margin_bottom = 9.0
	return box


static func _focus_box() -> StyleBoxFlat:
	var box := _box(Color(0.0, 0.0, 0.0, 0.0), Style.CHAMPAGNE, 2, 7)
	box.draw_center = false
	box.expand_margin_left = 3.0
	box.expand_margin_right = 3.0
	box.expand_margin_top = 3.0
	box.expand_margin_bottom = 3.0
	return box

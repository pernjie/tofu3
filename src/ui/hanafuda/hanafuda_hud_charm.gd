extends Control
## One floating Top HUD charm: a vector icon on a small dark-lacquer tag plus one crisp
## Fraunces number, no text label (docs/art-direction.md, "Floating Top HUD").
##
## Kinds:
##   reputation  glowing vermilion shrine lantern; flash() flickers it when Reputation drops
##   jade        carved deep-green jade teardrop (player currency)
##   arriving    miniature spirit (guests still to come); `clickable` makes it a button
##   midnight    silver crescent moon (guests still to arrive before Midnight); the Top HUD
##               shows it only while it adds information (see hanafuda_top_hud.gd)
##
## The charm sizes itself (custom_minimum_size) to fit its number. Hovering emits
## hover_changed so the Top HUD can show its Hanafuda tooltip stack; clicking a clickable
## charm emits `pressed`.

signal pressed
signal hover_changed(hovered: bool)

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const Icons = preload("res://src/ui/hanafuda/hanafuda_icons.gd")
const PLAQUE_FILL: Color = Color(0.098, 0.071, 0.094, 0.88)
const NUMBER_INK: Color = Color("f6e7c8")
const FLASH_TIME: float = 0.9

var kind: String = "jade"
var clickable: bool = false
## Tag height; every other metric scales from it (charms 38, the centre-row badges 30).
var plaque_height: float = 38.0
var value: int = 0:
	set(v):
		if value != v:
			value = v
			_resize()

var _hover: float = 0.0
var _flash_t: float = -1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	set_process(false)
	_resize()


## Reputation dropped: the lantern flickers and the tag pulses vermilion.
func flash() -> void:
	_flash_t = 0.0
	set_process(true)


func is_flashing() -> bool:
	return _flash_t >= 0.0


func _process(delta: float) -> void:
	_flash_t += delta
	if _flash_t > FLASH_TIME:
		_flash_t = -1.0
		set_process(false)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if clickable and mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()
		accept_event()


func _on_hover(on: bool) -> void:
	_hover = 1.0 if on else 0.0
	hover_changed.emit(on)
	queue_redraw()


func _number_size() -> int:
	return roundi(plaque_height * 0.58)


func _icon_box() -> float:
	return plaque_height * 0.95


func _resize() -> void:
	custom_minimum_size = Vector2(_width_for(str(value)), ceilf(plaque_height + 4.0))
	size = custom_minimum_size
	queue_redraw()


## Width of the charm showing `text` (never narrower than one digit).
func _width_for(text: String) -> float:
	var text_w := maxf(Style.text_width("display", text, _number_size()),
			Style.text_width("display", "0", _number_size()))
	return ceilf(_icon_box() + text_w + plaque_height * 0.3 * 1.6)


func _icon_center() -> Vector2:
	return Vector2(plaque_height * 0.5, 2.0 + plaque_height * 0.5)


func _draw() -> void:
	var h := plaque_height
	var flash := 0.0
	if _flash_t >= 0.0:
		flash = sin(_flash_t / FLASH_TIME * PI)
	var hair := Color(Style.ANTIQUE_BRONZE, 0.95).lerp(Style.CHAMPAGNE, _hover * 0.5)
	_draw_plaque(Rect2(h * 0.42, 2.0, size.x - h * 0.42, h),
			PLAQUE_FILL.lerp(Color(0.35, 0.07, 0.05, 0.92), flash * 0.6), hair.lerp(Color("ff6a45"), flash))
	var icon_c := _icon_center()
	match kind:
		"reputation":
			# Flicker: the lit paper gutters, then flares back.
			var glow := 1.0 - flash * (0.55 + 0.45 * sin(_flash_t * 46.0))
			Icons.shrine_lantern(self, icon_c + Vector2(0.0, -0.03 * h), h / 19.0, glow)
		"jade":
			Icons.jade_tablet(self, icon_c, h / 16.0)
		"arriving":
			Icons.spirit(self, icon_c + Vector2(0.0, -0.04 * h), h / 13.5)
		"midnight":
			Icons.crescent_moon(self, icon_c, h / 13.5)
	_draw_number(str(value), NUMBER_INK.lerp(Color("ffb59a"), flash), size.x)


## The dark-lacquer tag: drop shadow, sumi edge, `hair` inner hairline.
func _draw_plaque(plaque: Rect2, fill: Color, hair: Color) -> void:
	var chamfer := plaque_height * 0.12
	var shadow := Style.chamfer_points(Rect2(plaque.position + Vector2(0.0, 2.0), plaque.size), chamfer)
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.3))
	Style.draw_cartouche(self, plaque, chamfer, fill, Style.SUMI, hair, 1.5, 1.0, 2.6)


## The crisp Fraunces number, centred in the tag right of the icon of a charm `width` wide.
func _draw_number(text: String, ink: Color, width: float) -> void:
	var pad := plaque_height * 0.3
	var text_c := Vector2(_icon_box() + pad * 0.1 + (width - _icon_box() - pad * 0.5) * 0.5, _icon_center().y)
	var ns := _number_size()
	Style.draw_centered(self, "display", text, text_c + Vector2(0.0, 1.5), ns, Color(0.0, 0.0, 0.0, 0.55 * ink.a))
	Style.draw_centered(self, "display", text, text_c, ns, ink)

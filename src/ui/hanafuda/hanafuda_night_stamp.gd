extends Control
## Top HUD "Night N" woodblock stamp (docs/art-direction.md, "Floating Top HUD"): a vermilion
## chamfered cartouche with a crisp Fraunces title. Sizes itself to its text; hovering emits
## hover_changed so the Top HUD can show the night's tooltip.

signal hover_changed(hovered: bool)

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const TEXT: Color = Color("fbefd9")
## Stamp height; the control adds 2 px above and below for the drop shadow, so the stamp sits
## centred in its rect like the charms' tags.
const HEIGHT: float = 24.0
const FONT_SIZE: int = 15

var night: int = 1:
	set(v):
		night = v
		_resize()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void: hover_changed.emit(true))
	mouse_exited.connect(func() -> void: hover_changed.emit(false))
	_resize()


func _text() -> String:
	return "Night %d" % night


func _resize() -> void:
	custom_minimum_size = Vector2(ceilf(Style.text_width("title", _text(), FONT_SIZE) + 22.0), HEIGHT + 4.0)
	size = custom_minimum_size
	queue_redraw()


func _draw() -> void:
	var r := Rect2(0.0, 2.0, size.x, HEIGHT)
	var shadow := Style.chamfer_points(Rect2(r.position + Vector2(0.0, 2.0), r.size), 3.5)
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.35))
	Style.draw_cartouche(self, r, 3.5, Style.CINNABAR, Style.SUMI, Color(TEXT, 0.55), 1.6, 0.9, 2.6)
	Style.draw_centered(self, "title", _text(), r.get_center() + Vector2(0.0, -0.5), FONT_SIZE, TEXT)

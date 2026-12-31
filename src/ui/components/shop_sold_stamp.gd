extends Control

## The "Sold" hanko stamp pressed over a bought shop card: a tilted vermilion double-ruled
## seal with the word in crisp Fraunces, slightly translucent so the card still shows. It is
## centred on `center_y` (the slot puts it on the art field, so the card's name stays clear).

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const INK: Color = Color(0.82, 0.2, 0.14, 0.92)
const TILT: float = -0.22

var text: String = "":
	set(value):
		text = value
		queue_redraw()
## Vertical centre of the stamp in px from the top (< 0 = the middle of the control).
var center_y: float = -1.0:
	set(value):
		center_y = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	var c := Vector2(size.x * 0.5, center_y if center_y >= 0.0 else size.y * 0.5)
	var seal := Vector2(size.x * 0.78, size.x * 0.34)
	draw_set_transform(c, TILT, Vector2.ONE)
	var rect := Rect2(-seal * 0.5, seal)
	draw_rect(rect, Color(0.98, 0.93, 0.85, 0.82))
	draw_rect(rect, INK, false, 3.0)
	draw_rect(rect.grow(-5.0), INK, false, 1.2)
	var font_size := roundi(seal.y * 0.5)
	var w := Style.text_width("display", text, font_size)
	if w > seal.x * 0.8:
		font_size = floori(font_size * seal.x * 0.8 / w)
	Style.draw_centered(self, "display", text, Vector2.ZERO, font_size, INK)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

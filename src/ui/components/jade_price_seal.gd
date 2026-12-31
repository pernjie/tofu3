class_name JadePriceSeal
extends Control

## A shop Price in Jade as a small carved jade seal (hanko-like): a slightly tilted rounded
## square of deep-green jade with a lit bevel, a carved inner border and the number cut into
## its face. Pressed on a shop card's corner and on the Reroll button. `affordable` false
## greys the stone and inks the number vermilion. Ignores the mouse (its host takes clicks).

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const JADE_DEEP: Color = Color("1f5a45")
const JADE: Color = Color("3f8a6e")
const JADE_LIGHT: Color = Color("8fd0b0")
const CARVE: Color = Color(0.85, 1.0, 0.92, 0.55)
const NUMBER: Color = Color("f3fbf2")
const NUMBER_SHORT: Color = Color("ffb59e")
const TILT: float = -0.09

var value: int = 0:
	set(v):
		value = v
		queue_redraw()
var affordable: bool = true:
	set(v):
		affordable = v
		queue_redraw()
## Side of the seal in px (the control adds room for its shadow).
var seal_size: float = 30.0:
	set(v):
		seal_size = v
		custom_minimum_size = Vector2(v + 4.0, v + 5.0)
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(seal_size + 4.0, seal_size + 5.0)


func _draw() -> void:
	var s := seal_size
	var c := Vector2(s * 0.5 + 2.0, s * 0.5 + 2.0)
	draw_set_transform(c, TILT, Vector2.ONE)
	var rect := Rect2(-Vector2(s, s) * 0.5, Vector2(s, s))
	var deep := JADE_DEEP if affordable else Color("3d4542")
	var face := JADE if affordable else Color("66706b")
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color(0.0, 0.0, 0.0, 0.4)
	shadow.set_corner_radius_all(roundi(s * 0.18))
	draw_style_box(shadow, Rect2(rect.position + Vector2(1.0, 2.5), rect.size))
	var stone := StyleBoxFlat.new()
	stone.bg_color = deep
	stone.set_corner_radius_all(roundi(s * 0.18))
	stone.anti_aliasing = true
	draw_style_box(stone, rect)
	stone.bg_color = face
	stone.set_corner_radius_all(roundi(s * 0.15))
	draw_style_box(stone, Rect2(rect.position + Vector2(s * 0.06, s * 0.05), rect.size - Vector2(s * 0.12, s * 0.14)))
	var bevel := Color(JADE_LIGHT if affordable else Color("b5bdb9"), 0.7)
	draw_line(rect.position + Vector2(s * 0.2, s * 0.09), Vector2(rect.end.x - s * 0.2, rect.position.y + s * 0.09), bevel,
			maxf(1.0, s * 0.04), true)
	var carve := rect.grow(-s * 0.17)
	draw_rect(carve, Color(CARVE, CARVE.a if affordable else 0.35), false, maxf(1.0, s * 0.035))
	var text := str(value)
	var font_size := roundi(s * 0.56)
	var w := Style.text_width("display", text, font_size)
	if w > carve.size.x * 0.92:
		font_size = maxi(8, floori(font_size * carve.size.x * 0.92 / w))
	var ink := NUMBER if affordable else NUMBER_SHORT
	Style.draw_centered(self, "display", text, Vector2(0.0, s * 0.05), font_size, Color(0.0, 0.08, 0.05, 0.55))
	Style.draw_centered(self, "display", text, Vector2(0.0, -s * 0.01), font_size, ink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

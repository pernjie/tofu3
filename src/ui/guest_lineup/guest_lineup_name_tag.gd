class_name GuestLineupNameTag
extends Control

## The hovered (or inspected) lineup guest's name, in a chamfered lacquer cartouche floating just
## above its head (screen-projected by GuestLineupView). A boss's tag has a vermilion hairline.

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const FONT_SIZE: int = 19
const PAD_X: float = 12.0
const HEIGHT: float = 30.0
const FILL: Color = Color(0.098, 0.071, 0.094, 0.94)
const BOSS_HAIR: Color = Color("d9543c")

var text: String = ""
var is_boss: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Shows `p_text` with the tag's bottom centre on `anchor` (parent coordinates).
func show_name(p_text: String, anchor: Vector2, p_is_boss: bool = false) -> void:
	if p_text != text or p_is_boss != is_boss:
		text = p_text
		is_boss = p_is_boss
		size = Vector2(ceilf(Style.text_width("display", text, FONT_SIZE) + PAD_X * 2.0), HEIGHT + 3.0)
		queue_redraw()
	position = (anchor - Vector2(size.x * 0.5, size.y)).round()
	visible = true


func _draw() -> void:
	var plaque := Rect2(0.0, 0.0, size.x, HEIGHT)
	draw_colored_polygon(Style.chamfer_points(Rect2(0.0, 2.0, size.x, HEIGHT), 4.0), Color(0.0, 0.0, 0.0, 0.3))
	Style.draw_cartouche(self, plaque, 4.0, FILL, Style.SUMI, BOSS_HAIR if is_boss else Style.BRONZE_GOLD, 1.5, 1.0,
			2.6)
	var w := Style.text_width("display", text, FONT_SIZE)
	var base := Vector2((size.x - w) * 0.5, Style.cap_baseline(HEIGHT * 0.5, FONT_SIZE))
	draw_string(Style.font("display"), base + Vector2(0.0, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE,
			Color(0.0, 0.0, 0.0, 0.55))
	draw_string(Style.font("display"), base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Style.CHAMPAGNE)

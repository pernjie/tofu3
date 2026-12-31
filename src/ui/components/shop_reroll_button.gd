class_name ShopRerollButton
extends Button

## The shop's Reroll as a compact lacquer token on a corner of the merchant's cloth: a round
## sumi-lacquer disc with a bronze rim and a circular arrow, its Price as a small jade seal on
## its lower-right edge. The tooltip names it ("Reroll · 1 Jade"); disabled (can't afford) it
## dims.

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const DIAMETER: float = 48.0
const LACQUER: Color = Color("2a1d2c")
const LACQUER_HOVER: Color = Color("3a2a3e")
const RIM: Color = Color("9a7438")
const RIM_HOVER: Color = Color("f0d28c")
const ARROW: Color = Color("f0d28c")

## The Price seal on the token's edge.
var price_seal: JadePriceSeal


func _init() -> void:
	name = "RerollButton"
	custom_minimum_size = Vector2(DIAMETER, DIAMETER)
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	price_seal = JadePriceSeal.new()
	price_seal.name = "PriceSeal"
	price_seal.seal_size = 22.0
	price_seal.position = Vector2(DIAMETER - 16.0, DIAMETER - 18.0)
	add_child(price_seal)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func set_price(price: int, can_afford: bool) -> void:
	price_seal.value = price
	price_seal.affordable = can_afford
	disabled = not can_afford
	tooltip_text = String(TranslationServer.translate("UI_SHOP_REROLL")).format({"price": price})
	queue_redraw()


func get_price() -> int:
	return price_seal.value


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 2.0
	var hot := is_hovered() and not disabled
	var dim := 0.45 if disabled else 1.0
	draw_circle(c + Vector2(0.0, 3.0), r, Color(0.0, 0.0, 0.0, 0.4), true, -1.0, true)
	draw_circle(c, r, Color(RIM_HOVER if hot else RIM, dim), true, -1.0, true)
	draw_circle(c, r - 3.0, (LACQUER_HOVER if hot else LACQUER).lerp(Color("3a3440"), 1.0 - dim), true, -1.0, true)
	draw_arc(c, r - 4.5, PI * 1.1, PI * 1.6, 12, Color(1.0, 0.9, 0.7, 0.25 * dim), 1.2, true)
	draw_reroll_arrow(self, c + Vector2(0.0, -1.0), r * 0.5, Color(ARROW, 0.95 if not disabled else 0.45))


## A circular arrow (an open ring with one arrowhead), drawn in code.
static func draw_reroll_arrow(ci: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	var width := maxf(2.0, r * 0.22)
	var start := -PI * 0.3
	var sweep := PI * 1.45
	ci.draw_arc(c, r, start, start + sweep, 28, color, width, true)
	var end := start + sweep
	var tip := c + Vector2.from_angle(end) * r
	var tangent := Vector2.from_angle(end + PI * 0.5)
	var normal := Vector2.from_angle(end)
	var head := r * 0.7
	ci.draw_colored_polygon(PackedVector2Array([tip + tangent * head * 0.8, tip - normal * head * 0.62,
			tip + normal * head * 0.62]), color)

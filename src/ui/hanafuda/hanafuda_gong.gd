extends Control
## Right hand anchor: a hanging bronze festival gong that ends the turn (custom-drawn).
##
## Dark lacquered wooden stand with an upturned top beam, rope hangers, a hammered bronze disc
## with an incised ring carrying "End Turn", and a washi slip below with the plays left.
## Hover warms a lantern halo behind the disc; a click swings it and sends ripple rings out.

signal pressed

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const WOOD: Color = Color("3b2419")
const WOOD_LIGHT: Color = Color("6a4128")
const ROPE: Color = Color("cfa66a")
const BRONZE_DARK: Color = Color("6e4420")
const BRONZE: Color = Color("b47b34")
const BRONZE_LIGHT: Color = Color("e7b866")
const SLIP: Color = Color("f1e3c6")
const DISC_R: float = 47.0

var plays_left: int = 1:
	set(value):
		plays_left = value
		queue_redraw()
var hover: float = 0.0:
	set(value):
		if not is_equal_approx(hover, value):
			hover = value
			queue_redraw()
## Seconds since the last strike (drives the swing and ripples); < 0 = idle.
var strike_t: float = -1.0


func _ready() -> void:
	custom_minimum_size = Vector2(172.0, 176.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void: create_tween().tween_property(self, "hover", 1.0, 0.15))
	mouse_exited.connect(func() -> void: create_tween().tween_property(self, "hover", 0.0, 0.2))


func _process(delta: float) -> void:
	if strike_t >= 0.0:
		strike_t += delta
		if strike_t > 1.6:
			strike_t = -1.0
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		strike_t = 0.0
		pressed.emit()
		accept_event()


func _draw() -> void:
	var cx := size.x * 0.5
	var disc_c := Vector2(cx, 88.0)
	draw_set_transform(Vector2(cx, size.y - 8.0), 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 74.0, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_stand(cx)
	if hover > 0.01:
		for i in 8:
			draw_circle(disc_c, DISC_R + 4.0 + i * 3.0, Color(1.0, 0.7, 0.35, 0.05 * hover), true, -1.0, true)
	var swing := 0.0
	if strike_t >= 0.0:
		swing = sin(strike_t * 11.0) * exp(-strike_t * 3.0) * 0.07
	var pivot := Vector2(cx, 34.0)
	draw_set_transform(pivot, swing, Vector2.ONE)
	_draw_ropes(disc_c - pivot)
	_draw_disc(disc_c - pivot)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if strike_t >= 0.0:
		for i in 3:
			var k := clampf(strike_t * 1.4 - i * 0.22, 0.0, 1.0)
			if k > 0.0 and k < 1.0:
				draw_circle(disc_c, DISC_R + k * 40.0, Color(1.0, 0.82, 0.5, (1.0 - k) * 0.6), false, 2.0, true)
	_draw_slip(cx)


func _draw_stand(cx: float) -> void:
	for side: float in [-1.0, 1.0]:
		var x := cx + side * 70.0
		draw_rect(Rect2(x - 4.0, 22.0, 8.0, 136.0), WOOD)
		draw_line(Vector2(x - side * 2.5, 24.0), Vector2(x - side * 2.5, 156.0), WOOD_LIGHT, 1.0, true)
		draw_rect(Rect2(x - 9.0, 154.0, 18.0, 6.0), WOOD)
	var beam := PackedVector2Array([Vector2(cx - 84.0, 12.0), Vector2(cx - 74.0, 17.0), Vector2(cx + 74.0, 17.0),
			Vector2(cx + 84.0, 12.0), Vector2(cx + 80.0, 24.0), Vector2(cx - 80.0, 24.0)])
	draw_colored_polygon(beam, WOOD)
	var edge := beam.duplicate()
	edge.append(beam[0])
	draw_polyline(edge, Color(0.06, 0.03, 0.03), 1.0, true)
	draw_line(Vector2(cx - 74.0, 18.5), Vector2(cx + 74.0, 18.5), WOOD_LIGHT, 1.0, true)
	draw_rect(Rect2(cx - 74.0, 30.0, 148.0, 5.0), WOOD)
	draw_rect(Rect2(cx - 9.0, 24.0, 18.0, 6.0), Style.CINNABAR)


func _draw_ropes(c: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var top := Vector2(side * 24.0, 1.0)
		var rim := c + Vector2(side * sin(0.6), -cos(0.6)) * DISC_R
		draw_line(top, rim, ROPE, 1.6, true)
		draw_circle(rim, 2.2, ROPE, true, -1.0, true)


func _draw_disc(c: Vector2) -> void:
	var steps := 18
	for i in steps:
		var k := float(i) / float(steps - 1)
		var r := lerpf(DISC_R, 3.0, k)
		var col := BRONZE_DARK.lerp(BRONZE, smoothstep(0.0, 0.25, k)).lerp(BRONZE_LIGHT, smoothstep(0.45, 1.0, k) * 0.7)
		col = col.lerp(Color(1.0, 0.86, 0.55), hover * 0.08)
		draw_circle(c + Vector2(-7.0, -8.0) * k, r, col, true, -1.0, true)
	draw_circle(c, DISC_R, Color(0.1, 0.05, 0.02, 0.95), false, 1.6, true)
	draw_circle(c, DISC_R - 5.0, Color(0.35, 0.2, 0.08, 0.7), false, 1.0, true)
	draw_circle(c, DISC_R - 6.4, Color(1.0, 0.86, 0.6, 0.35), false, 0.8, true)
	for i in 7:
		var a := 0.4 + i * 0.83
		var p := c + Vector2(cos(a), sin(a)) * (18.0 + (i % 3) * 7.0)
		draw_arc(p, 4.5, a + 1.0, a + 2.6, 8, Color(1.0, 0.9, 0.7, 0.18), 1.0, true)
	draw_arc(c, 31.0, PI * 1.12, PI * 1.88, 24, Color(1.0, 0.92, 0.72, 0.5), 1.2, true)
	draw_arc(c, 31.0, PI * 0.12, PI * 0.88, 24, Color(0.3, 0.16, 0.06, 0.55), 1.2, true)
	Style.draw_centered(self, "title", "End", c + Vector2(0.0, -8.0), 16, Color("2a170b"))
	Style.draw_centered(self, "title", "Turn", c + Vector2(0.0, 10.0), 16, Color("2a170b"))


func _draw_slip(cx: float) -> void:
	var label := "%d Play%s Left" % [plays_left, "" if plays_left == 1 else "s"]
	var w := Style.text_width("bold", label, 12) + 20.0
	var r := Rect2(cx - w * 0.5, 141.0, w, 19.0)
	draw_rect(Rect2(r.position + Vector2(0.0, 2.0), r.size), Color(0.0, 0.0, 0.0, 0.3))
	Style.draw_cartouche(self, r, 3.0, SLIP, Style.SUMI, Color(Style.CINNABAR, 0.7), 1.0, 0.8, 2.2)
	Style.draw_centered(self, "bold", label, r.get_center(), 12, Style.INK)

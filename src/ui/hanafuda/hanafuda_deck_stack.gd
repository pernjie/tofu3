extends Control
## Left hand anchor: a tied-slip draw pile (custom-drawn, no textures).
##
## Three fanned hanafuda backs (sumi lacquer, cinnabar hairline, bronze-gold mon) bound by a
## washi paper slip with a red-and-gold mizuhiki cord. The slip carries the pile count.
## With `clickable` (the Hub's deck icon) it takes a pointing-hand cursor and a click emits
## `pressed`.
##
## Cards flying in (CardFlightLayer) are `incoming`: already in `count` (the deck's real size)
## but not shown on the slip until each lands, where receive_card() ticks the shown count up and
## gives the stack a small bump().

signal pressed

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const BACK_SIZE: Vector2 = Vector2(74.0, 118.4)
const BACK_FIELD: Color = Color("2a1b2e")
const SLIP: Color = Color("f1e3c6")
const SLIP_SHADE: Color = Color("d9c39c")
const CORD_RED: Color = Color("b8322a")
const CORD_GOLD: Color = Color("d9b062")
## The top back's tilt (a card flying in turns to it).
const TOP_TILT: float = 0.025
## The three fanned backs, bottom to top: tilt (radians) and shift from the stack's foot.
const TILTS: Array[float] = [-0.12, -0.05, TOP_TILT]
const SHIFTS: Array[Vector2] = [Vector2(-7.0, 1.0), Vector2(-3.0, -1.5), Vector2(1.5, -3.0)]

## Bump: how far the stack swells on a landing card, and how long the bump takes.
const BUMP_SCALE: float = 1.12
const BUMP_TIME: float = 0.24

## The deck's real size.
var count: int = 14:
	set(value):
		count = value
		queue_redraw()
## Cards counted in `count` that are still on their way (not yet shown on the slip).
var incoming: int = 0:
	set(value):
		incoming = maxi(value, 0)
		queue_redraw()
var clickable: bool = false:
	set(value):
		clickable = value
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if value else Control.CURSOR_ARROW
var hover: float = 0.0:
	set(value):
		if not is_equal_approx(hover, value):
			hover = value
			queue_redraw()
var _bump_tween: Tween


func _ready() -> void:
	custom_minimum_size = Vector2(124.0, 150.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void: _hover_to(1.0))
	mouse_exited.connect(func() -> void: _hover_to(0.0))


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if clickable and mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()
		accept_event()


## The count on the slip: the deck's size less the cards still flying in.
func get_shown_count() -> int:
	return maxi(count - incoming, 0)


## A card is on its way here (CardFlightLayer): it stays off the slip until receive_card().
func expect_card() -> void:
	incoming += 1


## A card that was on its way landed (or its flight ended early): the slip shows it, and the
## stack bumps when `bump_stack`.
func receive_card(bump_stack: bool = true) -> void:
	incoming -= 1
	if bump_stack:
		bump()


## A small swell from the stack's foot, restarted (never stacked) by back-to-back landings.
func bump() -> void:
	pivot_offset = Vector2(size.x * 0.5, size.y)
	if _bump_tween and _bump_tween.is_valid():
		_bump_tween.kill()
	if not is_inside_tree():
		scale = Vector2.ONE
		return
	# from wherever a running bump left it, so back-to-back landings never jump
	_bump_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_bump_tween.tween_property(self, "scale", Vector2(BUMP_SCALE, BUMP_SCALE), BUMP_TIME * 0.3)
	_bump_tween.tween_property(self, "scale", Vector2.ONE, BUMP_TIME * 0.7).set_trans(Tween.TRANS_BACK)


func is_bumping() -> bool:
	return _bump_tween != null and _bump_tween.is_valid() and _bump_tween.is_running()


func _hover_to(target: float) -> void:
	create_tween().tween_property(self, "hover", target, 0.15)


## The top card back on screen (untilted; a card flying in lands on it).
func get_top_card_global_rect() -> Rect2:
	var foot := _foot() + SHIFTS[SHIFTS.size() - 1]
	var centre := foot + Vector2(0.0, -BACK_SIZE.y * 0.5).rotated(TOP_TILT)
	var xf := get_global_transform()
	var back := xf.basis_xform(BACK_SIZE)
	return Rect2(xf * centre - back * 0.5, back)


## The stack's foot (bottom centre of the backs), raised a little while hovered.
func _foot() -> Vector2:
	return Vector2(size.x * 0.5, size.y - 8.0 - hover * 4.0)


func _draw() -> void:
	var base := _foot()
	draw_set_transform(Vector2(base.x, size.y - 6.0), 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, 46.0, Color(0.0, 0.0, 0.0, 0.32), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in TILTS.size():
		draw_set_transform(base + SHIFTS[i], TILTS[i], Vector2.ONE)
		_draw_back(i == TILTS.size() - 1)
	draw_set_transform(base + SHIFTS[SHIFTS.size() - 1], TOP_TILT, Vector2.ONE)
	_draw_slip()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## One card back, drawn with its bottom centre at the local origin.
func _draw_back(top: bool) -> void:
	var r := Rect2(Vector2(-BACK_SIZE.x * 0.5, -BACK_SIZE.y), BACK_SIZE)
	draw_colored_polygon(Style.chamfer_points(r.grow(1.0), 3.0), Color(0.0, 0.0, 0.0, 0.35))
	Style.draw_cartouche(self, r, 2.6, Style.SUMI, Color(0.05, 0.03, 0.04), Style.CINNABAR, 1.0, 1.2, 4.6)
	var field := r.grow(-6.6)
	draw_colored_polygon(Style.chamfer_points(field, 1.5), BACK_FIELD)
	if not top:
		return
	var c := r.get_center()
	var gold := Color(Style.BRONZE_GOLD, 0.9)
	draw_circle(c, 15.0, gold, false, 1.1, true)
	draw_circle(c, 11.5, Color(gold, 0.5), false, 0.7, true)
	for i in 8:
		var a := TAU * float(i) / 8.0 + PI / 8.0
		draw_line(c + Vector2(cos(a), sin(a)) * 4.0, c + Vector2(cos(a), sin(a)) * 11.0, Color(gold, 0.6), 0.8, true)
	var petal := PackedVector2Array()
	for i in 8:
		var rr := 6.0 if i % 2 == 0 else 2.2
		var a := -PI * 0.5 + PI * float(i) / 4.0
		petal.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(petal, gold)
	for corner: Vector2 in [field.position, Vector2(field.end.x, field.position.y), field.end, Vector2(field.position.x,
			field.end.y)]:
		var d := Vector2(signf(c.x - corner.x), signf(c.y - corner.y))
		Style.draw_bracket(self, corner + d * 3.0, d, 4.0, Color(gold, 0.55), 0.8)


func _draw_slip() -> void:
	var band := Rect2(Vector2(-BACK_SIZE.x * 0.5 - 3.0, -BACK_SIZE.y * 0.5 - 22.0), Vector2(BACK_SIZE.x + 6.0, 40.0))
	draw_rect(Rect2(band.position + Vector2(0.0, 2.0), band.size), Color(0.0, 0.0, 0.0, 0.3))
	draw_rect(band, SLIP)
	draw_rect(Rect2(band.position, Vector2(band.size.x, 2.0)), SLIP_SHADE)
	draw_rect(Rect2(Vector2(band.position.x, band.end.y - 2.0), Vector2(band.size.x, 2.0)), SLIP_SHADE)
	for x: float in [band.position.x + 3.0, band.end.x - 3.0]:
		draw_line(Vector2(x, band.position.y + 4.0), Vector2(x, band.end.y - 4.0), Color(Style.CINNABAR, 0.55), 0.8, true)
	# mizuhiki cord crossing the slip, knotted on its right edge
	var cx := band.end.x - 13.0
	for i in 2:
		var col := CORD_RED if i == 0 else CORD_GOLD
		var x := cx + (i - 0.5) * 2.2
		draw_line(Vector2(x, -BACK_SIZE.y - 1.0), Vector2(x, 1.0), col, 1.3, true)
	draw_circle(Vector2(cx, band.get_center().y), 3.4, CORD_RED, true, -1.0, true)
	draw_circle(Vector2(cx, band.get_center().y), 3.4, Style.SUMI, false, 0.8, true)
	draw_arc(Vector2(cx - 4.6, band.get_center().y), 3.0, 0.0, TAU, 16, CORD_GOLD, 1.0, true)
	draw_arc(Vector2(cx + 4.6, band.get_center().y), 3.0, 0.0, TAU, 16, CORD_GOLD, 1.0, true)
	var text_x := band.position.x + (band.size.x - 16.0) * 0.5
	Style.draw_centered(self, "caps", "DECK", Vector2(text_x, band.position.y + 10.0), 8, Color(Style.INK, 0.72))
	Style.draw_centered(self, "title", str(get_shown_count()), Vector2(text_x, band.position.y + 26.0), 20, Style.INK)

class_name MerchantCloth
extends MarginContainer

## The Dawn Hub's foreground merchant's cloth: a woven indigo cloth spread at the bottom of the
## screen, where the shop's offerings lie face-up (its child is the ShopPanel). Drawn in
## _draw behind the children, no textures: a soft drop shadow, the indigo field with a faint
## plain-weave crosshatch, a linen border band, a running-stitch hem and a folded-back
## bottom-right corner showing the cloth's linen underside. Redraws only on resize.

const INDIGO: Color = Color("232a4f")
const INDIGO_DEEP: Color = Color("1a1f3d")
const LINEN: Color = Color("d9ccb4")
const LINEN_SHADE: Color = Color("b3a588")
const WEAVE: Color = Color(0.78, 0.8, 0.95, 0.05)
const STITCH: Color = Color(0.93, 0.88, 0.78, 0.7)
const BAND: float = 7.0
const HEM_INSET: float = 13.0
const WEAVE_STEP: float = 5.0
const FOLD: float = 30.0
const STITCH_LEN: float = 7.0
const STITCH_GAP: float = 5.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		add_theme_constant_override("margin_" + side, 36)
	add_theme_constant_override("margin_top", 24)
	add_theme_constant_override("margin_bottom", 22)
	resized.connect(queue_redraw)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if rect.size.x < FOLD * 3.0 or rect.size.y < FOLD * 3.0:
		return
	var body := _cloth_outline(rect)
	draw_colored_polygon(_cloth_outline(Rect2(rect.position + Vector2(0.0, 8.0), rect.size).grow(4.0)),
			Color(0.02, 0.02, 0.06, 0.32))
	draw_colored_polygon(body, LINEN)
	var field := _cloth_outline(rect.grow(-BAND))
	draw_colored_polygon(field, INDIGO)
	_draw_weave(rect.grow(-BAND))
	# Deeper indigo dyed band just inside the linen border.
	_closed(_cloth_outline(rect.grow(-BAND - 2.0)), INDIGO_DEEP, 3.0)
	_draw_hem(rect.grow(-HEM_INSET))
	_draw_fold(rect)


## Plain weave: faint warp and weft threads over the indigo field.
func _draw_weave(field: Rect2) -> void:
	var x := field.position.x + WEAVE_STEP
	while x < field.end.x - FOLD:
		draw_line(Vector2(x, field.position.y), Vector2(x, field.end.y), WEAVE, 1.0)
		x += WEAVE_STEP
	var y := field.position.y + WEAVE_STEP
	while y < field.end.y:
		draw_line(Vector2(field.position.x, y), Vector2(field.end.x, y), Color(WEAVE, WEAVE.a * 0.8), 1.0)
		y += WEAVE_STEP


## Running-stitch hem: short linen dashes around the field, stopping at the fold.
func _draw_hem(hem: Rect2) -> void:
	var corners: Array[Vector2] = [hem.position, Vector2(hem.end.x, hem.position.y),
			Vector2(hem.end.x, hem.end.y - FOLD + 4.0)]
	var bottom_end := Vector2(hem.end.x - FOLD + 4.0, hem.end.y)
	_dashes(corners[0], corners[1])
	_dashes(corners[1], corners[2])
	_dashes(bottom_end, Vector2(hem.position.x, hem.end.y))
	_dashes(Vector2(hem.position.x, hem.end.y), hem.position)


func _dashes(from: Vector2, to: Vector2) -> void:
	var length := from.distance_to(to)
	var dir := (to - from) / maxf(length, 0.001)
	var t := 0.0
	while t < length:
		var end := minf(t + STITCH_LEN, length)
		draw_line(from + dir * t, from + dir * end, STITCH, 1.4, true)
		t += STITCH_LEN + STITCH_GAP


## The bottom-right corner folded back over the cloth: its linen underside and crease.
func _draw_fold(rect: Rect2) -> void:
	var corner := rect.end
	var a := Vector2(corner.x, corner.y - FOLD)
	var b := Vector2(corner.x - FOLD, corner.y)
	var tip := Vector2(corner.x - FOLD, corner.y - FOLD)
	draw_colored_polygon(PackedVector2Array([a + Vector2(-3.0, 4.0), b + Vector2(4.0, -3.0), tip + Vector2(4.0, 4.0)]),
			Color(0.0, 0.0, 0.0, 0.3))
	draw_colored_polygon(PackedVector2Array([a, b, tip]), LINEN_SHADE)
	draw_colored_polygon(PackedVector2Array([a.lerp(tip, 0.18), b.lerp(tip, 0.18), tip]), LINEN)
	draw_line(a, b, Color(0.3, 0.24, 0.18, 0.6), 1.4, true)


## The cloth's outline: the rect with its bottom-right corner cut where it folds.
func _cloth_outline(rect: Rect2) -> PackedVector2Array:
	var e := rect.end
	return PackedVector2Array([rect.position, Vector2(e.x, rect.position.y), Vector2(e.x, e.y - FOLD),
			Vector2(e.x - FOLD, e.y), Vector2(rect.position.x, e.y)])


func _closed(pts: PackedVector2Array, color: Color, width: float) -> void:
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, color, width, true)

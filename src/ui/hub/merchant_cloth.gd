class_name MerchantCloth
extends MarginContainer

## The Dawn Hub's foreground merchant's cloth: a woven indigo cloth spread at the bottom of the
## screen, where the shop's offerings lie face-up (its child is the ShopPanel). Drawn in
## _draw behind the children, no textures: a soft drop shadow, the indigo field with a faint
## plain-weave crosshatch, a linen border band, a running-stitch hem and a folded-back
## bottom-right corner showing the cloth's linen underside. Redraws only on resize.
##
## Under the cloth a wide soft shade dims the street behind it, so the cards on it pop.
## pin_to_corner() sets a small control (the Reroll token) on the cloth's top-right corner,
## over the hem, outside the offerings' layout.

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
## The soft shade under the cloth: how far it spreads past the cloth, and its darkness.
const SHADE_SPREAD: Vector2 = Vector2(260.0, 170.0)
const SHADE: Color = Color(0.03, 0.02, 0.07, 0.72)
## A pinned control's centre sits this far in from the cloth's top-right corner.
const CORNER_INSET: float = 12.0

var _corner_layer: Control = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		add_theme_constant_override("margin_" + side, 36)
	add_theme_constant_override("margin_top", 24)
	add_theme_constant_override("margin_bottom", 22)
	resized.connect(queue_redraw)


## Puts `control` on the cloth's top-right corner (its own size; drawn above the offerings).
func pin_to_corner(control: Control) -> void:
	if _corner_layer == null:
		_corner_layer = Control.new()
		_corner_layer.name = "CornerLayer"
		_corner_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_corner_layer)
	move_child(_corner_layer, -1)
	if control.get_parent():
		control.reparent(_corner_layer, false)
	else:
		_corner_layer.add_child(control)
	var box := control.get_combined_minimum_size()
	var centre := Vector2(get_theme_constant("margin_right") - CORNER_INSET,
			-(get_theme_constant("margin_top") - CORNER_INSET))
	control.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	control.offset_left = centre.x - box.x * 0.5
	control.offset_right = centre.x + box.x * 0.5
	control.offset_top = centre.y - box.y * 0.5
	control.offset_bottom = centre.y + box.y * 0.5


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if rect.size.x < FOLD * 3.0 or rect.size.y < FOLD * 3.0:
		return
	PaperLantern.draw_glow_rect(self, Rect2(rect.position - SHADE_SPREAD, rect.size + SHADE_SPREAD * 2.0), SHADE)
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

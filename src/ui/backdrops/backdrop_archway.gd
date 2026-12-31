class_name BackdropArchway
extends RefCounted

## The curved-eave market entrance archway of the painted backdrop: paifang-style timber
## posts on stone plinths, two tie beams with bracket sets, a lacquer signboard plaque, an
## upturned two-tier tiled roof and two hanging paper lanterns (docs/art-direction.md, the
## entry archway of the street). Sized from the viewport height so it keeps its proportions
## on any aspect ratio; `zoom` 0..1 glides the camera through the opening (it grows about
## the opening's centre and fades out), for Hero Select and TITLE_TO_HERO.

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")

const TIMBER: Color = Color("2b1b25")
const TIMBER_LIGHT: Color = Color("4a2f36")
const TILE: Color = Color("1c1a31")
const TILE_SEAM: Color = Color(0.42, 0.38, 0.6, 0.35)
const PLINTH: Color = Color("3a3650")
const RIM: Color = Color(1.0, 0.7, 0.4)
const ZOOM_SCALE: float = 2.6


## Point the archway zooms about: the middle of its opening.
static func pivot(size: Vector2) -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.62)


## lit: lantern glow 0..1 (per lantern flicker comes from `flicker`, two values).
static func draw(ci: CanvasItem, size: Vector2, title: String, zoom: float, lit: float,
		flicker: Vector2 = Vector2.ONE) -> void:
	var alpha := 1.0 - smoothstep(0.55, 1.0, zoom)
	if alpha <= 0.001:
		return
	var s := 1.0 + zoom * zoom * ZOOM_SCALE
	var p := pivot(size)
	ci.draw_set_transform(p - p * s, 0.0, Vector2(s, s))
	var h := size.y
	var cx := size.x * 0.5
	_draw_posts(ci, cx, h, lit, alpha)
	_draw_beams(ci, cx, h, alpha)
	_draw_roof(ci, cx, h, alpha)
	_draw_plaque(ci, cx, h, title, alpha)
	for side: float in [-1.0, 1.0]:
		var f: float = flicker.x if side < 0.0 else flicker.y
		PaperLantern.draw_lantern(ci, Vector2(cx + side * h * 0.205, h * 0.378), h * 0.085, lit * f, alpha)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_posts(ci: CanvasItem, cx: float, h: float, lit: float, alpha: float) -> void:
	var pw := h * 0.036
	for side: float in [-1.0, 1.0]:
		var x := cx + side * h * 0.3
		ci.draw_rect(Rect2(x - pw * 0.5, h * 0.29, pw, h * 0.66), Color(TIMBER, alpha))
		# Warm lantern rim on the inner edge, a cool hairline on the outer.
		var inner_x := x - side * pw * 0.5
		ci.draw_line(Vector2(inner_x, h * 0.4), Vector2(inner_x, h * 0.93), Color(RIM, 0.35 * lit * alpha),
				maxf(1.0, h * 0.004), true)
		ci.draw_rect(Rect2(x - pw * 0.95, h * 0.925, pw * 1.9, h * 0.05), Color(PLINTH, alpha))
		ci.draw_rect(Rect2(x - pw * 0.75, h * 0.905, pw * 1.5, h * 0.025), Color(TIMBER_LIGHT, alpha))


static func _draw_beams(ci: CanvasItem, cx: float, h: float, alpha: float) -> void:
	var col := Color(TIMBER, alpha)
	ci.draw_rect(Rect2(cx - h * 0.37, h * 0.355, h * 0.74, h * 0.024), col)
	var top := PackedVector2Array([
		Vector2(cx - h * 0.43, h * 0.288), Vector2(cx + h * 0.43, h * 0.288),
		Vector2(cx + h * 0.4, h * 0.318), Vector2(cx - h * 0.4, h * 0.318)])
	ci.draw_colored_polygon(top, col)
	ci.draw_line(Vector2(cx - h * 0.42, h * 0.292), Vector2(cx + h * 0.42, h * 0.292),
			Color(TIMBER_LIGHT, alpha), maxf(1.0, h * 0.003), true)
	# Bracket sets: little stacked blocks on the lintel.
	for i in 7:
		var bx := cx + (float(i) - 3.0) * h * 0.105
		ci.draw_rect(Rect2(bx - h * 0.012, h * 0.274, h * 0.024, h * 0.016), col)
		ci.draw_rect(Rect2(bx - h * 0.02, h * 0.266, h * 0.04, h * 0.01), col)


static func _draw_roof(ci: CanvasItem, cx: float, h: float, alpha: float) -> void:
	_roof_tier(ci, cx, h * 0.5, h * 0.268, h * 0.205, h * 0.05, h, alpha)
	_roof_tier(ci, cx, h * 0.31, h * 0.2, h * 0.152, h * 0.036, h, alpha)
	var ridge := Color(TIMBER, alpha)
	ci.draw_rect(Rect2(cx - h * 0.2, h * 0.145, h * 0.4, h * 0.012), ridge)
	for side: float in [-1.0, 1.0]:
		var end := Vector2(cx + side * h * 0.2, h * 0.151)
		ci.draw_colored_polygon(PackedVector2Array([end + Vector2(0.0, -h * 0.006),
				end + Vector2(side * h * 0.03, -h * 0.03), end + Vector2(side * h * 0.012, h * 0.006)]), ridge)


## One upturned tier: eave line from tip to tip, sagging in the middle, up to a straight ridge.
static func _roof_tier(ci: CanvasItem, cx: float, half_w: float, eave_y: float, ridge_y: float,
		lift: float, h: float, alpha: float) -> void:
	var pts := PackedVector2Array()
	var steps := 16
	for i in steps + 1:
		var t := float(i) / float(steps)
		var k := 2.0 * t - 1.0
		pts.append(Vector2(cx + k * half_w * 0.72, ridge_y + (eave_y - ridge_y) * 0.15 * k * k))
	for i in range(steps, -1, -1):
		var t := float(i) / float(steps)
		var k := 2.0 * t - 1.0
		pts.append(Vector2(cx + k * half_w, eave_y - lift * pow(absf(k), 4.0)))
	ci.draw_colored_polygon(pts, Color(TILE, alpha))
	for i in 13:
		var k := (float(i) - 6.0) / 6.5
		var bottom := Vector2(cx + k * half_w * 0.96, eave_y - lift * pow(absf(k), 4.0) - h * 0.004)
		var top := Vector2(cx + k * half_w * 0.7, ridge_y + h * 0.006)
		ci.draw_line(top, bottom, Color(TILE_SEAM, TILE_SEAM.a * alpha), maxf(1.0, h * 0.0025), true)
	var eave := PackedVector2Array()
	for i in steps + 1:
		var k := 2.0 * float(i) / float(steps) - 1.0
		eave.append(Vector2(cx + k * half_w, eave_y - lift * pow(absf(k), 4.0)))
	ci.draw_polyline(eave, Color(TIMBER_LIGHT, alpha), maxf(1.5, h * 0.006), true)


static func _draw_plaque(ci: CanvasItem, cx: float, h: float, title: String, alpha: float) -> void:
	var rect := Rect2(cx - h * 0.105, h * 0.296, h * 0.21, h * 0.078)
	Style.draw_cartouche(ci, rect, h * 0.012, Color(Style.MIDNIGHT, alpha),
			Color(Style.SUMI, alpha), Color(Style.BRONZE_GOLD, alpha), maxf(1.5, h * 0.004),
			maxf(1.0, h * 0.0022), h * 0.008)
	if title.is_empty():
		return
	var font_size := int(round(h * 0.044))
	var fit := Style.text_width("display", title, font_size)
	if fit > rect.size.x * 0.86:
		font_size = int(floor(font_size * rect.size.x * 0.86 / fit))
	Style.draw_centered(ci, "display", title, rect.get_center(), font_size,
			Color(Style.CHAMPAGNE, alpha))

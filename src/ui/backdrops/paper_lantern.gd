class_name PaperLantern
extends RefCounted

## Procedural 2D chōchin (hanging paper lantern) and soft-glow helpers shared by the painted
## backdrops and the screen transitions. Everything is size-relative: pass the lantern height
## in pixels. `lit` 0..1 blends a quiet dark-crimson lantern into a glowing vermilion one
## with a warm radial halo (docs/art-direction.md: warm lantern light against cool indigo).

const UNLIT_BODY: Color = Color("5a1d22")
const LIT_BODY: Color = Color("e2552f")
const LIT_CORE: Color = Color("ffd88a")
const HALO: Color = Color("ffb45a")
const CAP: Color = Color("1e1422")
const CORD: Color = Color("2a1f2e")
const RIB_DARK: Color = Color(0.2, 0.06, 0.06, 0.45)
const RIB_LIT: Color = Color(1.0, 0.86, 0.6, 0.35)
const TASSEL: Color = Color("b8862f")

static var _glow_texture: GradientTexture2D = null


## Soft radial white -> transparent texture; tint it with a modulate colour.
static func glow_texture() -> GradientTexture2D:
	if _glow_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		gradient.add_point(0.35, Color(1.0, 1.0, 1.0, 0.55))
		gradient.add_point(0.7, Color(1.0, 1.0, 1.0, 0.12))
		var tex := GradientTexture2D.new()
		tex.gradient = gradient
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 128
		tex.height = 128
		_glow_texture = tex
	return _glow_texture


## A soft round glow (or, with a dark colour, a soft ink blot) of `radius` around `center`.
static func draw_glow(ci: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	if color.a <= 0.001 or radius <= 0.0:
		return
	ci.draw_texture_rect(glow_texture(), Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0),
			false, color)


## Same glow stretched over any rect (elliptical halos, sunrise washes).
static func draw_glow_rect(ci: CanvasItem, rect: Rect2, color: Color) -> void:
	if color.a > 0.001:
		ci.draw_texture_rect(glow_texture(), rect, false, color)


static func ellipse(center: Vector2, radius: Vector2, segments: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments:
		var a := TAU * float(i) / float(segments)
		pts.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	return pts


## Points along a sagging cord from `from` to `to` (a parabola `sag` px deep at the middle);
## `count` lanterns hang evenly between the ends.
static func string_points(from: Vector2, to: Vector2, sag: float, count: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in count:
		var t := (float(i) + 0.5) / float(count)
		pts.append(from.lerp(to, t) + Vector2(0.0, sag * 4.0 * t * (1.0 - t)))
	return pts


static func draw_cord(ci: CanvasItem, from: Vector2, to: Vector2, sag: float, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var t := float(i) / 16.0
		pts.append(from.lerp(to, t) + Vector2(0.0, sag * 4.0 * t * (1.0 - t)))
	ci.draw_polyline(pts, color, width, true)


## One hanging lantern whose cord knot is at `top`; `height` is the paper body height.
## `lit` 0 = quiet dark crimson, 1 = glowing; `alpha` fades the whole lantern.
static func draw_lantern(ci: CanvasItem, top: Vector2, height: float, lit: float, alpha: float = 1.0) -> void:
	if alpha <= 0.001:
		return
	var h := height
	var w := h * 0.8
	var c := top + Vector2(0.0, h * 0.62)
	var line_w := maxf(1.0, h * 0.035)
	ci.draw_line(top, c - Vector2(0.0, h * 0.5), Color(CORD, alpha), line_w, true)
	if lit > 0.01:
		draw_glow(ci, c, h * 1.9, Color(HALO, 0.5 * lit * alpha))
		draw_glow(ci, c, h * 0.95, Color(LIT_CORE, 0.35 * lit * alpha))
	var body := UNLIT_BODY.lerp(LIT_BODY, clampf(lit, 0.0, 1.0))
	var rx := w * 0.5
	var ry := h * 0.44
	ci.draw_colored_polygon(ellipse(c, Vector2(rx, ry)), Color(body, alpha))
	if lit > 0.01:
		ci.draw_colored_polygon(ellipse(c + Vector2(0.0, h * 0.02), Vector2(rx * 0.58, ry * 0.7)),
				Color(LIT_CORE, 0.55 * lit * alpha))
	var rib := RIB_DARK.lerp(RIB_LIT, clampf(lit, 0.0, 1.0))
	for i in range(1, 5):
		var y := -ry + float(i) * ry * 2.0 / 5.0
		var half := rx * sqrt(maxf(0.0, 1.0 - (y * y) / (ry * ry)))
		ci.draw_line(c + Vector2(-half, y), c + Vector2(half, y), Color(rib, rib.a * alpha), maxf(1.0, h * 0.02), true)
	var cap := Color(CAP, alpha)
	ci.draw_rect(Rect2(c.x - w * 0.27, c.y - ry - h * 0.08, w * 0.54, h * 0.11), cap)
	ci.draw_rect(Rect2(c.x - w * 0.27, c.y + ry - h * 0.03, w * 0.54, h * 0.11), cap)
	ci.draw_line(Vector2(c.x, c.y + ry + h * 0.08), Vector2(c.x, c.y + ry + h * 0.34),
			Color(TASSEL, 0.85 * alpha), maxf(1.0, h * 0.05), true)

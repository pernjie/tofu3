class_name BossInkPortrait
extends RefCounted

## A boss drawn in sumi ink for paper notices (the Hub's kōsatsu, the Night HUD's mini notice):
## a soft grey ink wash, then the legend's silhouette in one flat sumi tone (the boss body of
## docs/art-direction.md "Legends": round head, broad shoulders, wide flared sleeves, a long robe
## ending in five rounded hem lobes) with paper-coloured glaring eyes left unpainted, then the
## boss's own signature strokes (ACCENTS, by guest id). A boss without accents gets a pair of
## floating hitodama wisps. Pure drawing, vector, crisp at any size.
##
## Coordinates: `c` is the figure's centre, `h` its height (head top to hem); y grows downward.

const INK: Color = Color("241b33")
const WASH: Color = Color(0.14, 0.11, 0.2, 0.07)
## Bosses with signature strokes of their own (by guest id); any other boss gets the wisps.
const ACCENTED: Array[String] = ["monkey_king", "tengu"]


static func draw(ci: CanvasItem, c: Vector2, h: float, boss_id: String, paper: Color, ink: Color = INK) -> void:
	ci.draw_circle(c + Vector2(0.0, 0.02) * h, 0.5 * h, WASH, true, -1.0, true)
	ci.draw_circle(c + Vector2(0.05, -0.08) * h, 0.34 * h, WASH, true, -1.0, true)
	var accent := boss_id if boss_id in ACCENTED else "wisps"
	# parts behind the body first
	if accent == "tengu":
		_tengu_wings(ci, c, h, ink)
	elif accent == "monkey_king":
		_monkey_tail(ci, c, h, ink)
	_body(ci, c, h, ink)
	_eyes(ci, c, h, paper)
	match accent:
		"monkey_king":
			_monkey_king(ci, c, h, ink, paper)
		"tengu":
			_tengu(ci, c, h, ink, paper)
		_:
			_wisps(ci, c, h, ink)


## A small vermilion hanko seal with abstract cream strokes (never a real glyph).
static func draw_seal(ci: CanvasItem, rect: Rect2, seal: Color, paper: Color) -> void:
	ci.draw_rect(rect, seal)
	ci.draw_rect(rect.grow(-rect.size.x * 0.1), Color(paper, 0.9), false, maxf(rect.size.x * 0.05, 0.8), true)
	var a := rect.position + rect.size * 0.28
	var b := rect.end - rect.size * 0.28
	var w := maxf(rect.size.x * 0.07, 0.8)
	ci.draw_line(Vector2(a.x, a.y), Vector2(b.x, a.y), paper, w, true)
	ci.draw_line(Vector2(rect.get_center().x, a.y), Vector2(rect.get_center().x, b.y), paper, w, true)
	ci.draw_line(Vector2(a.x, b.y), Vector2(b.x, b.y - rect.size.y * 0.1), paper, w, true)


# =============================================================================
# The legend's body
# =============================================================================

static func _body(ci: CanvasItem, c: Vector2, h: float, ink: Color) -> void:
	var robe := PackedVector2Array([c + Vector2(-0.07, -0.13) * h, c + Vector2(-0.25, -0.05) * h])
	var lobes := 5
	var steps := 6
	for i in lobes * steps + 1:
		var t := float(i) / float(lobes * steps)
		var frac := fmod(t * lobes, 1.0) if i < lobes * steps else 1.0
		var x := lerpf(-0.3, 0.3, t)
		robe.append(c + Vector2(x, 0.36 + 0.055 * sin(PI * frac)) * h)
	robe.append_array([c + Vector2(0.25, -0.05) * h, c + Vector2(0.07, -0.13) * h])
	ci.draw_colored_polygon(robe, ink)
	_edge(ci, robe, h, ink)
	for side: float in [-1.0, 1.0]:
		var sleeve := PackedVector2Array([c + Vector2(0.2 * side, -0.05) * h, c + Vector2(0.39 * side, 0.13) * h,
				c + Vector2(0.36 * side, 0.23) * h, c + Vector2(0.15 * side, 0.17) * h])
		ci.draw_colored_polygon(sleeve, ink)
		_edge(ci, sleeve, h, ink)
	ci.draw_circle(c + Vector2(0.0, -0.25) * h, 0.17 * h, ink, true, -1.0, true)


## Glaring eyes left as bare paper: slits cut on a slant toward the nose.
static func _eyes(ci: CanvasItem, c: Vector2, h: float, paper: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var eye := PackedVector2Array([c + Vector2(0.03 * side, -0.245) * h, c + Vector2(0.11 * side, -0.275) * h,
				c + Vector2(0.115 * side, -0.235) * h, c + Vector2(0.04 * side, -0.222) * h])
		ci.draw_colored_polygon(eye, paper)


static func _edge(ci: CanvasItem, pts: PackedVector2Array, h: float, ink: Color) -> void:
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, ink.darkened(0.25), maxf(0.012 * h, 0.8), true)


## A tapering brush stroke along `pts` (full width at the start, a quarter at the end).
static func _stroke(ci: CanvasItem, pts: PackedVector2Array, width: float, color: Color) -> void:
	for i in pts.size() - 1:
		var t := float(i) / maxf(pts.size() - 2, 1.0)
		ci.draw_line(pts[i], pts[i + 1], color, maxf(width * lerpf(1.0, 0.25, t), 0.6), true)


static func _curve(c: Vector2, h: float, from: Vector2, ctrl: Vector2, to: Vector2,
		steps: int = 10) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		var p := from.lerp(ctrl, t).lerp(ctrl.lerp(to, t), t)
		pts.append(c + p * h)
	return pts


# =============================================================================
# Accents
# =============================================================================

## The Monkey King: round ears, his circlet left as bare paper, two long pheasant plumes and his
## staff held upright.
static func _monkey_king(ci: CanvasItem, c: Vector2, h: float, ink: Color, paper: Color) -> void:
	for side: float in [-1.0, 1.0]:
		ci.draw_circle(c + Vector2(0.175 * side, -0.24) * h, 0.065 * h, ink, true, -1.0, true)
		ci.draw_circle(c + Vector2(0.175 * side, -0.24) * h, 0.03 * h, Color(paper, 0.5), true, -1.0, true)
		_stroke(ci, _curve(c, h, Vector2(0.05 * side, -0.38), Vector2(0.12 * side, -0.62),
				Vector2(0.42 * side, -0.58)), 0.035 * h, ink)
	ci.draw_arc(c + Vector2(0.0, -0.2) * h, 0.15 * h, PI * 1.18, PI * 1.82, 16, paper, maxf(0.022 * h, 0.8), true)
	ci.draw_circle(c + Vector2(0.0, -0.355) * h, 0.022 * h, paper, true, -1.0, true)
	var staff_x := 0.43
	ci.draw_line(c + Vector2(staff_x, -0.5) * h, c + Vector2(staff_x - 0.04, 0.46) * h, ink, maxf(0.04 * h, 1.0), true)
	for y: float in [-0.5, 0.46]:
		var x := staff_x - 0.04 * (y + 0.5) / 0.96
		ci.draw_rect(Rect2(c + Vector2(x - 0.035, y - 0.04) * h, Vector2(0.07, 0.08) * h), ink)


static func _monkey_tail(ci: CanvasItem, c: Vector2, h: float, ink: Color) -> void:
	_stroke(ci, _curve(c, h, Vector2(-0.2, 0.3), Vector2(-0.55, 0.32), Vector2(-0.44, 0.02)), 0.045 * h, ink)


## The Tengu: a small mountain monk's cap, a long nose, the feather fan raised beside its head.
static func _tengu(ci: CanvasItem, c: Vector2, h: float, ink: Color, paper: Color) -> void:
	var cap := PackedVector2Array([c + Vector2(-0.07, -0.39) * h, c + Vector2(-0.045, -0.47) * h,
			c + Vector2(0.045, -0.47) * h, c + Vector2(0.07, -0.39) * h, c + Vector2(0.0, -0.36) * h])
	ci.draw_colored_polygon(cap, ink)
	_edge(ci, cap, h, ink)
	var nose := PackedVector2Array([c + Vector2(0.0, -0.215) * h, c + Vector2(0.3, -0.25) * h,
			c + Vector2(0.31, -0.225) * h, c + Vector2(0.0, -0.17) * h])
	ci.draw_colored_polygon(nose, ink)
	_edge(ci, nose, h, ink)
	var hub := c + Vector2(0.38, -0.12) * h
	var fan := PackedVector2Array([hub])
	for i in 10:
		var a := lerpf(-PI * 0.92, -PI * 0.25, float(i) / 9.0)
		fan.append(hub + Vector2(cos(a), sin(a)) * 0.24 * h)
	ci.draw_colored_polygon(fan, ink)
	for i in 5:
		var a := lerpf(-PI * 0.85, -PI * 0.32, float(i) / 4.0)
		ci.draw_line(hub, hub + Vector2(cos(a), sin(a)) * 0.2 * h, Color(paper, 0.55), maxf(0.01 * h, 0.6), true)
	ci.draw_line(hub, hub + Vector2(-0.06, 0.14) * h, ink, maxf(0.03 * h, 0.8), true)


static func _tengu_wings(ci: CanvasItem, c: Vector2, h: float, ink: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var wing := PackedVector2Array([c + Vector2(0.12 * side, -0.08) * h, c + Vector2(0.44 * side, -0.3) * h,
				c + Vector2(0.4 * side, -0.16) * h, c + Vector2(0.47 * side, -0.12) * h,
				c + Vector2(0.38 * side, -0.02) * h, c + Vector2(0.42 * side, 0.04) * h, c + Vector2(0.2 * side, 0.06) * h])
		ci.draw_colored_polygon(wing, Color(ink, 0.82))


## Fallback: two hitodama wisps (the elites' and legends' floating spirit flames).
static func _wisps(ci: CanvasItem, c: Vector2, h: float, ink: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var base := c + Vector2(0.34 * side, -0.32) * h
		var flame := PackedVector2Array()
		for i in 13:
			var a := PI * float(i) / 12.0
			flame.append(base + Vector2(cos(a) * 0.07, sin(a) * 0.07) * h)
		flame.append(base + Vector2(-0.02 * side, -0.2) * h)
		ci.draw_colored_polygon(flame, Color(ink, 0.75))

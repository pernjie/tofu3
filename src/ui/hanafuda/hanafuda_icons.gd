extends RefCounted
## Crisp vector icons for the hanafuda stat row, enhancement charms and hand props.
##
## Every icon is drawn into a CanvasItem around `c` at unit scale `u` (1.0 = a 12 px icon on
## the 150-unit design card). Fills are polygons (not antialiased in Godot), so each one is
## closed with an antialiased sumi outline: crisp edges at any card size.

const OUTLINE: Color = Color(0.11, 0.078, 0.086, 0.92)
const BOWL: Color = Color("c2452f")
const BOWL_RIM: Color = Color("e7b27a")
const STAR: Color = Color("2f7f73")
const COIN: Color = Color("b07a3a")
const COIN_LIGHT: Color = Color("d9a75e")
const CRATE: Color = Color("9a6638")
const CRATE_DARK: Color = Color("6e4524")
const GUEST: Color = Color("4f4a7e")
const GUEST_LIGHT: Color = Color("8c86bd")
const SAND: Color = Color("e0a447")
const GLASS: Color = Color("f3e6cf")
const AMBER_BODY: Color = Color("e6963a")
const SUMI_LACQUER: Color = Color("171014")


static func draw_stat(ci: CanvasItem, icon: String, c: Vector2, u: float, hole: Color) -> void:
	match icon:
		"food": bowl(ci, c, u)
		"joy": star(ci, c, u)
		"any":
			# any need: a small bowl and star side by side
			bowl(ci, c + Vector2(-2.4, 1.2) * u, u * 0.62)
			star(ci, c + Vector2(3.0, -1.6) * u, u * 0.6)
		"coin": coin(ci, c, u, hole)
		"stock": crate(ci, c, u)
		"capacity": guests(ci, c, u)
		"turns": hourglass(ci, c, u)


## Food: a rice / noodle bowl with a pair of chopsticks.
static func bowl(ci: CanvasItem, c: Vector2, u: float) -> void:
	var lw := 0.85 * u
	ci.draw_line(c + Vector2(-1.5, -5.6) * u, c + Vector2(4.8, -0.6) * u, OUTLINE, lw * 1.1, true)
	ci.draw_line(c + Vector2(0.4, -6.2) * u, c + Vector2(5.8, -1.6) * u, OUTLINE, lw * 1.1, true)
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI * float(i) / 12.0
		pts.append(c + Vector2(cos(a) * 6.0, -0.6 + sin(a) * 5.2) * u)
	ci.draw_colored_polygon(pts, BOWL)
	_outline(ci, pts, lw)
	ci.draw_line(c + Vector2(-2.0, 4.6) * u, c + Vector2(2.0, 4.6) * u, OUTLINE, lw * 1.4, true)
	ci.draw_rect(Rect2(c + Vector2(-6.4, -1.4) * u, Vector2(12.8, 1.5) * u), BOWL_RIM)
	_outline(ci, _rect_pts(Rect2(c + Vector2(-6.4, -1.4) * u, Vector2(12.8, 1.5) * u)), lw)


## Joy: a five-point festival star.
static func star(ci: CanvasItem, c: Vector2, u: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var r := 6.4 if i % 2 == 0 else 2.75
		var a := -PI * 0.5 + PI * float(i) / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * r * u + Vector2(0.0, 0.5) * u)
	ci.draw_colored_polygon(pts, STAR)
	_outline(ci, pts, 0.85 * u)


## Guest price: a square-hole bronze mon coin.
static func coin(ci: CanvasItem, c: Vector2, u: float, hole: Color) -> void:
	ci.draw_circle(c, 6.3 * u, COIN, true, -1.0, true)
	ci.draw_circle(c, 4.9 * u, COIN_LIGHT, false, 0.8 * u, true)
	ci.draw_circle(c, 6.3 * u, OUTLINE, false, 0.85 * u, true)
	var hole_rect := Rect2(c - Vector2(1.75, 1.75) * u, Vector2(3.5, 3.5) * u)
	ci.draw_rect(hole_rect, hole)
	_outline(ci, _rect_pts(hole_rect), 0.8 * u)


## Stock: a slatted wooden produce crate.
static func crate(ci: CanvasItem, c: Vector2, u: float) -> void:
	var body := Rect2(c + Vector2(-6.0, -4.6) * u, Vector2(12.0, 9.6) * u)
	ci.draw_rect(body, CRATE)
	for y in [-1.6, 1.6]:
		ci.draw_line(c + Vector2(-6.0, y) * u, c + Vector2(6.0, y) * u, CRATE_DARK, 0.8 * u, true)
	ci.draw_line(c + Vector2(-6.0, -4.6) * u, c + Vector2(6.0, 5.0) * u, CRATE_DARK, 0.8 * u, true)
	_outline(ci, _rect_pts(body), 0.85 * u)


## Capacity: two seated guests (round head, rounded shoulders).
static func guests(ci: CanvasItem, c: Vector2, u: float) -> void:
	for side: float in [1.0, -1.0]:
		var col := GUEST_LIGHT if side > 0.0 else GUEST
		var o := c + Vector2(side * 3.0, side * -0.4) * u
		var body := PackedVector2Array()
		for i in 9:
			var a := PI + PI * float(i) / 8.0
			body.append(o + Vector2(cos(a) * 3.6, 5.2 + sin(a) * 4.6) * u)
		ci.draw_colored_polygon(body, col)
		_outline(ci, body, 0.8 * u)
		ci.draw_circle(o + Vector2(0.0, -2.6) * u, 2.3 * u, col, true, -1.0, true)
		ci.draw_circle(o + Vector2(0.0, -2.6) * u, 2.3 * u, OUTLINE, false, 0.8 * u, true)


## Turns: an hourglass with amber sand.
static func hourglass(ci: CanvasItem, c: Vector2, u: float) -> void:
	var top := PackedVector2Array([c + Vector2(-4.2, -5.0) * u, c + Vector2(4.2, -5.0) * u, c + Vector2(0.6, 0.0) * u,
			c + Vector2(-0.6, 0.0) * u])
	var bottom := PackedVector2Array([c + Vector2(-0.6, 0.0) * u, c + Vector2(0.6, 0.0) * u, c + Vector2(4.2, 5.0) * u,
			c + Vector2(-4.2, 5.0) * u])
	ci.draw_colored_polygon(top, GLASS)
	ci.draw_colored_polygon(bottom, GLASS)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-3.4, 5.0) * u, c + Vector2(3.4, 5.0) * u,
			c + Vector2(1.6, 2.6) * u, c + Vector2(-1.6, 2.6) * u]), SAND)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-2.2, -2.4) * u, c + Vector2(2.2, -2.4) * u,
			c + Vector2(0.4, -0.3) * u, c + Vector2(-0.4, -0.3) * u]), SAND)
	_outline(ci, top, 0.8 * u)
	_outline(ci, bottom, 0.8 * u)
	for y: float in [-5.6, 5.6]:
		ci.draw_line(c + Vector2(-5.2, y) * u, c + Vector2(5.2, y) * u, OUTLINE, 1.5 * u, true)


## Hanging lantern-tag charm: cord from `hook`, tiny top ring + knot, then the tag body.
## kind "fresh" = jade tag with a gold leaf, "exotic" = amber chochin with a gold 4-point star.
static func charm(ci: CanvasItem, hook: Vector2, u: float, kind: String) -> void:
	var cord := Color(0.12, 0.08, 0.09, 0.9)
	var ring := hook + Vector2(0.0, 4.4) * u
	ci.draw_line(hook, ring - Vector2(0.0, 1.3) * u, cord, 0.75 * u, true)
	ci.draw_circle(ring, 1.3 * u, Color("d9b062"), false, 0.75 * u, true)
	var knot := ring + Vector2(0.0, 2.2) * u
	ci.draw_circle(knot, 0.85 * u, Color("b8322a"), true, -1.0, true)
	var top := knot + Vector2(0.0, 1.1) * u
	if kind == "fresh":
		_jade_tag(ci, top, u)
	else:
		_amber_lantern(ci, top, u)


static func _jade_tag(ci: CanvasItem, top: Vector2, u: float) -> void:
	var body := Rect2(top + Vector2(-4.2, 0.0) * u, Vector2(8.4, 12.0) * u)
	var pts := PackedVector2Array([body.position + Vector2(1.6, 0.0) * u, Vector2(body.end.x - 1.6 * u, body.position.y),
			Vector2(body.end.x, body.position.y + 1.6 * u), Vector2(body.end.x, body.end.y - 1.6 * u),
			body.end - Vector2(1.6, 0.0) * u, Vector2(body.position.x + 1.6 * u, body.end.y),
			Vector2(body.position.x, body.end.y - 1.6 * u), body.position + Vector2(0.0, 1.6) * u])
	ci.draw_colored_polygon(pts, Color("4d9b7c"))
	_outline(ci, pts, 0.75 * u)
	var lc := body.get_center()
	var leaf := PackedVector2Array()
	for i in 13:
		var tt := float(i) / 12.0
		var y := lerpf(-3.9, 3.9, tt)
		leaf.append(lc + Vector2(sin(tt * PI) * 2.3, y) * u)
	for i in range(11, 0, -1):
		var tt := float(i) / 12.0
		leaf.append(lc + Vector2(-sin(tt * PI) * 2.3, lerpf(-3.9, 3.9, tt)) * u)
	ci.draw_colored_polygon(leaf, Color("e8c66a"))
	ci.draw_line(lc + Vector2(0.0, -3.4) * u, lc + Vector2(0.0, 3.4) * u, Color("8f6a2a"), 0.55 * u, true)
	ci.draw_line(body.get_center() + Vector2(0.0, 6.0) * u, body.get_center() + Vector2(0.0, 8.6) * u,
			Color("b8322a"), 0.9 * u, true)


static func _amber_lantern(ci: CanvasItem, top: Vector2, u: float) -> void:
	var cap := Rect2(top + Vector2(-2.6, 0.0) * u, Vector2(5.2, 1.4) * u)
	var body := PackedVector2Array()
	var bc := top + Vector2(0.0, 7.4) * u
	for i in 20:
		var a := TAU * float(i) / 20.0
		body.append(bc + Vector2(cos(a) * 4.6, sin(a) * 5.8) * u)
	ci.draw_colored_polygon(body, AMBER_BODY)
	for x: float in [-2.4, 0.0, 2.4]:
		var rib := PackedVector2Array()
		for i in 7:
			var y := lerpf(-5.2, 5.2, float(i) / 6.0)
			rib.append(bc + Vector2(x * sqrt(maxf(1.0 - pow(y / 5.8, 2.0), 0.0)), y) * u)
		ci.draw_polyline(rib, Color(0.66, 0.36, 0.12, 0.55), 0.5 * u, true)
	_outline(ci, body, 0.75 * u)
	ci.draw_rect(cap, SUMI_LACQUER)
	ci.draw_rect(Rect2(cap.position + Vector2(0.0, 13.2) * u, cap.size), SUMI_LACQUER)
	_four_star(ci, bc, 2.9 * u, Color("fff0b8"))
	ci.draw_line(bc + Vector2(0.0, 7.2) * u, bc + Vector2(0.0, 9.4) * u, Color("b8322a"), 0.9 * u, true)


static func _four_star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var rr := r if i % 2 == 0 else r * 0.36
		var a := -PI * 0.5 + PI * float(i) / 4.0
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, col)
	_outline(ci, pts, maxf(r * 0.12, 0.5), Color(0.55, 0.32, 0.1, 0.8))


static func _outline(ci: CanvasItem, pts: PackedVector2Array, width: float, col: Color = OUTLINE) -> void:
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, col, width, true)


static func _rect_pts(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


class_name TransitionPainter
extends RefCounted

## Paints one frame of a ScreenTransition kind at `progress` 0..1 on any CanvasItem.
##
## A pure function of (kind, progress, size): no clock and no RNG, so a frame can be
## reproduced exactly (ScreenTransitionOverlay.set_preview_progress) and every kind is fully
## opaque at ScreenTransition.SWAP_PROGRESS, when the screen behind it swaps. Sizes come from
## the viewport height, so every kind reads the same at 720p and 1080p.

const K = ScreenTransition.TransitionKind
const SWAP: float = ScreenTransition.SWAP_PROGRESS

const SUMI: Color = Color("140f1c")
const INK_BLOT: Color = Color("0a0710")
const NIGHT_TOP: Color = Color("17173a")
const NIGHT: Color = Color("221c40")
const DUSK_INDIGO: Color = Color("1f1a3a")
const DAWN_LAVENDER: Color = Color("cdb8d6")
const DAWN_PEACH: Color = Color("f6cba8")
const NOREN: Color = Color("3b4472")
const NOREN_HEM: Color = Color("27305a")
const NOREN_CREST: Color = Color("e9ddc6")
const BRONZE: Color = Color("e7b866")
const LANTERN_GLOW: Color = Color("ffb45a")
const SUNRISE: Color = Color("ffc56e")
const SUNRISE_WASH: Color = Color("f4b46a")
const FIREWORK_COLORS: Array[Color] = [Color("ffd27a"), Color("ff7a4a"), Color("7fd0b0"), Color("fff1d6")]

const LANTERN_COUNT: int = 9
const FIREWORKS: int = 6
const SPARKS: int = 16
const NOREN_STRIPS: int = 5
const NOREN_CREST_STRIP: int = 2


static func paint(ci: CanvasItem, kind: int, progress: float, size: Vector2) -> void:
	var p := clampf(progress, 0.0, 1.0)
	match kind:
		K.FADE:
			_paint_fade(ci, p, size)
		K.TITLE_TO_HERO:
			_paint_archway_glide(ci, p, size)
		K.HERO_TO_NIGHT:
			_paint_gong_lanterns(ci, p, size, false)
		K.HUB_TO_NIGHT:
			_paint_gong_lanterns(ci, p, size, true)
		K.NIGHT_TO_HUB:
			_paint_dawn(ci, p, size)
		K.TO_RUN_END_LOSS:
			_paint_gutter_out(ci, p, size)
		K.TO_RUN_END_WIN:
			_paint_sunrise(ci, p, size)


## 0..1 through the covering half, 0 after it.
static func cover_phase(p: float) -> float:
	return clampf(p / SWAP, 0.0, 1.0)


## 0 before the swap, 0..1 through the revealing half.
static func reveal_phase(p: float) -> float:
	return clampf((p - SWAP) / (1.0 - SWAP), 0.0, 1.0)


## Opacity of a plain full-screen cover: rises to 1 at the swap, falls back to 0.
static func cover(p: float) -> float:
	return smoothstep(0.0, 1.0, cover_phase(p)) if p < SWAP else 1.0 - smoothstep(0.0, 1.0, reveal_phase(p))


# =============================================================================
# Kinds
# =============================================================================

## Clean sumi-ink crossfade: soft ink blots bloom, merge into a wash, then lift.
static func _paint_fade(ci: CanvasItem, p: float, size: Vector2) -> void:
	var a := cover(p)
	_ink_blots(ci, size, a)
	_fill(ci, size, Color(SUMI, smoothstep(0.25, 1.0, a)))


## Glide through the archway: it swells past the camera, the opening glows warm, then an
## indigo iris opens on the new screen.
static func _paint_archway_glide(ci: CanvasItem, p: float, size: Vector2) -> void:
	var h := size.y
	if p < SWAP:
		var q := cover_phase(p)
		var s := 1.0 + 7.0 * q * q
		var centre := Vector2(size.x * 0.5, h * 0.62)
		var half := Vector2(h * 0.2, h * 0.26) * s
		var opening := Rect2(centre - half, half * 2.0)
		_fill_outside(ci, size, opening, Color(DUSK_INDIGO, 0.55 + 0.45 * smoothstep(0.0, 0.8, q)))
		PaperLantern.draw_glow_rect(ci, opening.grow(h * 0.1 * s), Color(LANTERN_GLOW, 0.2 + 0.4 * q))
		ci.draw_rect(opening, Color(DUSK_INDIGO, smoothstep(0.55, 1.0, q)))
		_archway_frame(ci, centre, half, h * s, 1.0 - smoothstep(0.6, 1.0, q))
	else:
		var r := reveal_phase(p)
		var centre := size * 0.5
		var far := size.length() * 0.6
		var hole := far * smoothstep(0.0, 1.0, r)
		_ring(ci, centre, hole, far + 4.0, DUSK_INDIGO)
		_ring(ci, centre, hole * 0.94, hole, Color(DUSK_INDIGO, 0.5))
		var spill := smoothstep(0.0, 0.15, r) * (1.0 - r)
		_ring(ci, centre, hole, hole + h * 0.05, Color(LANTERN_GLOW, 0.25 * spill))


## Timber posts, lintel, upturned roof and two lanterns round an opening (`unit` = scaled h).
static func _archway_frame(ci: CanvasItem, centre: Vector2, half: Vector2, unit: float, lantern_alpha: float) -> void:
	var timber := Color("1a1226")
	var post_w := unit * 0.04
	var top := centre.y - half.y
	for side: float in [-1.0, 1.0]:
		var x := centre.x + side * (half.x + post_w * 0.5)
		ci.draw_rect(Rect2(x - post_w * 0.5, top - unit * 0.08, post_w, half.y * 2.0 + unit * 0.2), timber)
		PaperLantern.draw_lantern(ci, Vector2(centre.x + side * half.x * 0.6, top), unit * 0.08, 1.0, lantern_alpha)
	var beam_half := half.x + post_w * 2.5
	ci.draw_rect(Rect2(centre.x - beam_half, top - unit * 0.07, beam_half * 2.0, unit * 0.045), timber)
	var eave_y := top - unit * 0.085
	var roof_half := beam_half + unit * 0.08
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(centre.x - roof_half, eave_y - unit * 0.05), Vector2(centre.x - beam_half * 0.7, eave_y - unit * 0.1),
		Vector2(centre.x + beam_half * 0.7, eave_y - unit * 0.1), Vector2(centre.x + roof_half, eave_y - unit * 0.05),
		Vector2(centre.x + beam_half, eave_y), Vector2(centre.x - beam_half, eave_y)]), Color("161229"))


## Gong strike: bronze ripples, night falls (HUB: from the top down) and lanterns light one
## by one across the screen; after the swap the night lifts and the lanterns float away.
static func _paint_gong_lanterns(ci: CanvasItem, p: float, size: Vector2, sky_from_top: bool) -> void:
	var h := size.y
	if p < SWAP:
		var q := cover_phase(p)
		if sky_from_top:
			_sky_descend(ci, size, smoothstep(0.0, 0.85, q))
		else:
			_fill(ci, size, Color(NIGHT, smoothstep(0.05, 0.85, q)))
		_ripples(ci, size, q)
		_lantern_row(ci, size, q, 0.0, 1.0)
	else:
		var r := reveal_phase(p)
		_fill(ci, size, Color(NIGHT, 1.0 - smoothstep(0.0, 0.9, r)))
		_lantern_row(ci, size, 1.0, -h * 0.1 * r, 1.0 - smoothstep(0.2, 1.0, r))


## Dawn: a pale lavender-peach wash rises, the lantern glow fades, a noren cloth slides across
## the swap and off again.
static func _paint_dawn(ci: CanvasItem, p: float, size: Vector2) -> void:
	if p < SWAP:
		var q := cover_phase(p)
		_lantern_row(ci, size, 1.0, 0.0, 1.0 - smoothstep(0.0, 0.7, q))
		_dawn_wash(ci, size, smoothstep(0.0, 0.85, q), 1.0)
		_noren(ci, size, 1.0 - smoothstep(0.55, 1.0, q))
	else:
		var r := reveal_phase(p)
		_dawn_wash(ci, size, 1.0, 1.0 - smoothstep(0.25, 1.0, r))
		_noren(ci, size, -smoothstep(0.0, 0.65, r))


## Lanterns gutter and flicker out, a sumi ink wash closes in, then lifts slowly.
static func _paint_gutter_out(ci: CanvasItem, p: float, size: Vector2) -> void:
	if p < SWAP:
		var q := cover_phase(p)
		var dim := 1.0 - smoothstep(0.05, 0.75, q)
		_lantern_row(ci, size, 1.0, 0.0, 1.0, func(i: int) -> float:
			return dim * (0.55 + 0.45 * absf(sin(q * 38.0 + float(i) * 1.7))))
		_ink_blots(ci, size, smoothstep(0.0, 0.8, q))
		_fill(ci, size, Color(SUMI, smoothstep(0.35, 1.0, q)))
	else:
		var r := reveal_phase(p)
		_ink_blots(ci, size, 1.0 - smoothstep(0.3, 1.0, r))
		_fill(ci, size, Color(SUMI, 1.0 - smoothstep(0.0, 0.85, r)))


## Golden sunrise wash with fireworks bursting over both halves.
static func _paint_sunrise(ci: CanvasItem, p: float, size: Vector2) -> void:
	var h := size.y
	var a := cover(p)
	var bloom := smoothstep(0.0, 1.0, cover_phase(p)) if p < SWAP else 1.0
	var radius := Vector2(size.x * (0.3 + 1.1 * bloom), h * (0.3 + 1.4 * bloom))
	var centre := Vector2(size.x * 0.5, h * 1.05)
	PaperLantern.draw_glow_rect(ci, Rect2(centre - radius, radius * 2.0), Color(SUNRISE, 0.9 * a))
	_fill(ci, size, Color(SUNRISE_WASH, smoothstep(0.45, 1.0, a)))
	_fireworks(ci, size, p)


# =============================================================================
# Pieces
# =============================================================================

static func _fill(ci: CanvasItem, size: Vector2, color: Color) -> void:
	if color.a > 0.001:
		ci.draw_rect(Rect2(Vector2.ZERO, size), color)


## Everything but `hole` (four rects round it).
static func _fill_outside(ci: CanvasItem, size: Vector2, hole: Rect2, color: Color) -> void:
	if color.a <= 0.001:
		return
	var h := hole.intersection(Rect2(Vector2.ZERO, size))
	if h.size.x <= 0.0 or h.size.y <= 0.0:
		_fill(ci, size, color)
		return
	ci.draw_rect(Rect2(0.0, 0.0, size.x, h.position.y), color)
	ci.draw_rect(Rect2(0.0, h.end.y, size.x, size.y - h.end.y), color)
	ci.draw_rect(Rect2(0.0, h.position.y, h.position.x, h.size.y), color)
	ci.draw_rect(Rect2(h.end.x, h.position.y, size.x - h.end.x, h.size.y), color)


## A filled annulus from r_in to r_out (an iris with a round hole).
static func _ring(ci: CanvasItem, centre: Vector2, r_in: float, r_out: float, color: Color) -> void:
	if color.a <= 0.001 or r_out <= r_in:
		return
	var segments := 72
	for i in segments:
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		ci.draw_colored_polygon(PackedVector2Array([centre + d0 * r_in, centre + d0 * r_out,
				centre + d1 * r_out, centre + d1 * r_in]), color)


static func _ink_blots(ci: CanvasItem, size: Vector2, amount: float) -> void:
	if amount <= 0.001:
		return
	var diag := size.length()
	for i in 9:
		var c := Vector2(_hash(i, 1) * size.x, _hash(i, 2) * size.y)
		var r := diag * (0.12 + 0.5 * amount) * (0.6 + 0.5 * _hash(i, 3))
		PaperLantern.draw_glow(ci, c, r, Color(INK_BLOT, 0.85 * amount))


static func _ripples(ci: CanvasItem, size: Vector2, q: float) -> void:
	var h := size.y
	var centre := size * 0.5
	var flash := 1.0 - smoothstep(0.0, 0.3, q)
	if flash > 0.0:
		PaperLantern.draw_glow(ci, centre, h * 0.25, Color(BRONZE, 0.5 * flash))
	for i in 4:
		var k := clampf(q * 1.5 - float(i) * 0.18, 0.0, 1.0)
		if k > 0.0 and k < 1.0:
			ci.draw_arc(centre, h * 0.06 + k * size.length() * 0.55, 0.0, TAU, 96,
					Color(BRONZE, (1.0 - k) * 0.65), maxf(1.5, h * 0.005 * (1.0 - k * 0.5)), true)


## A string of lanterns across the upper screen, lighting left to right as `q` goes 0.15..0.8.
## `lit_override(i) -> float` replaces the sequential lighting (guttering).
static func _lantern_row(ci: CanvasItem, size: Vector2, q: float, lift: float, alpha: float,
		lit_override: Callable = Callable()) -> void:
	if alpha <= 0.001:
		return
	var h := size.y
	var a := Vector2(-size.x * 0.02, h * 0.2 + lift)
	var b := Vector2(size.x * 1.02, h * 0.2 + lift)
	PaperLantern.draw_cord(ci, a, b, h * 0.09, Color(PaperLantern.CORD, 0.8 * alpha), maxf(1.0, h * 0.003))
	var pts := PaperLantern.string_points(a, b, h * 0.09, LANTERN_COUNT)
	for i in pts.size():
		var lit: float
		if lit_override.is_valid():
			lit = lit_override.call(i)
		else:
			var start := 0.15 + 0.55 * float(i) / float(LANTERN_COUNT - 1)
			lit = smoothstep(start, start + 0.12, q)
		PaperLantern.draw_lantern(ci, pts[i], h * 0.06, lit, alpha)


## Night sky drawn from the top down to `amount` (1 = the whole screen), soft leading edge.
static func _sky_descend(ci: CanvasItem, size: Vector2, amount: float) -> void:
	if amount <= 0.001:
		return
	var edge := size.y * (amount * 1.25)
	var feather := size.y * 0.25
	var solid := maxf(edge - feather, 0.0)
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), Vector2(size.x, solid),
			Vector2(0.0, solid)]), PackedColorArray([NIGHT_TOP, NIGHT_TOP, NIGHT, NIGHT]))
	ci.draw_polygon(PackedVector2Array([Vector2(0.0, solid), Vector2(size.x, solid), Vector2(size.x, edge),
			Vector2(0.0, edge)]), PackedColorArray([NIGHT, NIGHT, Color(NIGHT, 0.0), Color(NIGHT, 0.0)]))


## Dawn wash rising from the bottom to `amount` (1 = the whole screen) with a wavy top.
static func _dawn_wash(ci: CanvasItem, size: Vector2, amount: float, alpha: float) -> void:
	if amount <= 0.001 or alpha <= 0.001:
		return
	var h := size.y
	var top_y := h - h * amount * 1.15
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var steps := 24
	for i in steps + 1:
		var x := size.x * float(i) / float(steps)
		pts.append(Vector2(x, top_y + sin(float(i) * 0.9) * h * 0.02))
		cols.append(Color(DAWN_LAVENDER, alpha))
	pts.append(Vector2(size.x, h))
	cols.append(Color(DAWN_PEACH, alpha))
	pts.append(Vector2(0.0, h))
	cols.append(Color(DAWN_PEACH, alpha))
	ci.draw_polygon(pts, cols)
	PaperLantern.draw_glow_rect(ci, Rect2(size.x * 0.2, h * 0.55, size.x * 0.6, h * 0.6),
			Color(1.0, 0.92, 0.8, 0.5 * alpha))


## Noren curtain strips; offset 1 = fully off to the right, 0 = covering, -1 = off to the left.
## Each strip lags a little behind its neighbour, like cloth.
static func _noren(ci: CanvasItem, size: Vector2, offset: float) -> void:
	var strips := NOREN_STRIPS
	var sw := size.x / float(strips)
	var h := size.y
	for i in strips:
		var lag := (float(i) / float(strips - 1) - 0.5) * 0.18 * signf(offset)
		var o := clampf(offset * 1.1 + lag, -1.0, 1.0)
		if absf(o) >= 1.0:
			continue
		var x := float(i) * sw + o * size.x * 1.05
		ci.draw_rect(Rect2(x - 1.0, 0.0, sw + 2.0, h), NOREN)
		ci.draw_rect(Rect2(x - 1.0, h * 0.9, sw + 2.0, h * 0.1), NOREN_HEM)
		ci.draw_line(Vector2(x, 0.0), Vector2(x, h), Color(NOREN_HEM, 0.8), maxf(1.0, h * 0.004), true)
		if i == NOREN_CREST_STRIP:
			ci.draw_arc(Vector2(x + sw * 0.5, h * 0.42), h * 0.08, 0.0, TAU, 48, NOREN_CREST, maxf(2.0, h * 0.01), true)
	ci.draw_rect(Rect2(offset * 1.1 * size.x * 1.05 - size.x * 0.02, 0.0, size.x * 1.04, h * 0.03), Color("1c1422"))


static func _fireworks(ci: CanvasItem, size: Vector2, p: float) -> void:
	var h := size.y
	for k in FIREWORKS:
		var start := 0.04 + 0.13 * float(k)
		var t := (p - start) / 0.32
		if t <= 0.0 or t >= 1.0:
			continue
		var centre := Vector2(size.x * (0.15 + 0.7 * _hash(k, 21)), h * (0.15 + 0.35 * _hash(k, 22)))
		var col: Color = FIREWORK_COLORS[k % FIREWORK_COLORS.size()]
		var spread := h * (0.12 + 0.08 * _hash(k, 23)) * (1.0 - pow(1.0 - t, 3.0))
		var fade := 1.0 - t * t
		PaperLantern.draw_glow(ci, centre, spread * 0.9, Color(col, 0.25 * fade))
		for s in SPARKS:
			var dir := Vector2.from_angle(TAU * float(s) / float(SPARKS) + float(k))
			var tip := centre + dir * spread + Vector2(0.0, h * 0.04 * t * t)
			ci.draw_line(centre + dir * spread * 0.7 + Vector2(0.0, h * 0.03 * t * t), tip, Color(col, fade),
					maxf(1.0, h * 0.003), true)
			ci.draw_circle(tip, maxf(1.0, h * 0.003), Color(col.lightened(0.3), fade), true, -1.0, true)


static func _hash(i: int, salt: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)

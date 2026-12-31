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
const NOREN_FOLD: Color = Color("2f3862")
const NOREN_LIGHT: Color = Color("4a5488")
const NOREN_HEM: Color = Color("27305a")
const NOREN_CREST: Color = Color("e9ddc6")
const NOREN_ROD: Color = Color("2a1a12")
const NOREN_ROD_LIGHT: Color = Color("6a4128")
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
## Slit between two noren panels, as a fraction of the screen width.
const NOREN_SLIT: float = 0.006
## How far the curtain travels past the screen edge (its trailing hem must clear it too).
const NOREN_TRAVEL: float = 1.2
## The time-of-day dial shown over the Dawn and Hub -> Night transitions (radius / height).
const DIAL_RADIUS: float = 0.11
## The Dawn wash's wavy top: crest height (fraction of the screen height) and segments.
const DAWN_WAVE: float = 0.02
const DAWN_WAVE_STEPS: int = 24
## _ring's segments: at most RING_SEGMENTS, never with chords shorter than RING_MIN_CHORD
## pixels (sub-pixel quads at screen coordinates are too thin for the triangulator). A ring
## too small for RING_MIN_SEGMENTS of them (under 2 px in radius) isn't drawn.
const RING_SEGMENTS: int = 72
const RING_MIN_SEGMENTS: int = 6
const RING_MIN_CHORD: float = 2.0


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
		_archway_frame(ci, centre, half, h * s, 1.0 - smoothstep(0.45, 0.9, q))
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
## The whole frame fades with `alpha` as it swells past the camera, so its posts never linger
## as flat bands at the screen edges.
static func _archway_frame(ci: CanvasItem, centre: Vector2, half: Vector2, unit: float, alpha: float) -> void:
	if alpha <= 0.001:
		return
	var timber := Color("1a1226", alpha)
	var post_w := unit * 0.04
	var top := centre.y - half.y
	for side: float in [-1.0, 1.0]:
		var x := centre.x + side * (half.x + post_w * 0.5)
		ci.draw_rect(Rect2(x - post_w * 0.5, top - unit * 0.08, post_w, half.y * 2.0 + unit * 0.2), timber)
		PaperLantern.draw_lantern(ci, Vector2(centre.x + side * half.x * 0.6, top), unit * 0.08, 1.0, alpha)
	var beam_half := half.x + post_w * 2.5
	ci.draw_rect(Rect2(centre.x - beam_half, top - unit * 0.07, beam_half * 2.0, unit * 0.045), timber)
	var eave_y := top - unit * 0.085
	var roof_half := beam_half + unit * 0.08
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(centre.x - roof_half, eave_y - unit * 0.05), Vector2(centre.x - beam_half * 0.7, eave_y - unit * 0.1),
		Vector2(centre.x + beam_half * 0.7, eave_y - unit * 0.1), Vector2(centre.x + roof_half, eave_y - unit * 0.05),
		Vector2(centre.x + beam_half, eave_y), Vector2(centre.x - beam_half, eave_y)]), Color("161229", alpha))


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
	if sky_from_top:
		# The day passes on the dial: Dawn, round through noon, to Dusk.
		_dial(ci, size, p, 1.0 + smoothstep(0.08, 0.7, p))


## Dawn: a pale lavender-peach wash rises, the lantern glow fades, a noren curtain slides in
## across the swap and off again, and the time-of-day dial's pointer reaches Dawn.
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
	_dial(ci, size, p, lerpf(0.72, 1.0, smoothstep(0.1, 0.6, p)))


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
	var segments := mini(RING_SEGMENTS, floori(TAU * r_out / RING_MIN_CHORD))
	if segments < RING_MIN_SEGMENTS:
		return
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
	var pts := dawn_wash_outline(size, amount)
	var cols := PackedColorArray()
	cols.resize(pts.size())
	cols.fill(Color(DAWN_LAVENDER, alpha))
	# The last two points are the base corners.
	cols[pts.size() - 1] = Color(DAWN_PEACH, alpha)
	cols[pts.size() - 2] = Color(DAWN_PEACH, alpha)
	ci.draw_polygon(pts, cols)
	PaperLantern.draw_glow_rect(ci, Rect2(size.x * 0.2, h * 0.55, size.x * 0.6, h * 0.6),
			Color(1.0, 0.92, 0.8, 0.5 * alpha))


## The Dawn wash's outline at `amount` (> 0): the wavy top left to right, then the base's
## right and left corners. The base sits one crest below the screen's bottom edge, so even
## a barely risen wash's troughs stay above it and the outline never crosses itself.
static func dawn_wash_outline(size: Vector2, amount: float) -> PackedVector2Array:
	var h := size.y
	var top_y := h - h * amount * 1.15
	var wave := h * DAWN_WAVE
	var pts := PackedVector2Array()
	for i in DAWN_WAVE_STEPS + 1:
		pts.append(Vector2(size.x * float(i) / float(DAWN_WAVE_STEPS), top_y + sin(float(i) * 0.9) * wave))
	pts.append(Vector2(size.x, h + wave))
	pts.append(Vector2(0.0, h + wave))
	return pts


## The noren: NOREN_STRIPS cloth panels hanging side by side from one wooden rod, with narrow
## slits between them. `offset` 1 = fully off to the right, 0 = covering, -1 = off to the
## left. The curtain moves as one piece (the rod carries every panel, so nothing detaches);
## while it slides, each panel's hem trails behind the rod like dragged cloth, a little more
## for some panels than others, and settles straight when it covers the screen.
static func _noren(ci: CanvasItem, size: Vector2, offset: float) -> void:
	var travel := clampf(offset, -1.0, 1.0)
	if absf(travel) >= 1.0:
		return
	var h := size.y
	var left := travel * size.x * NOREN_TRAVEL
	var slit := size.x * NOREN_SLIT
	var pitch := size.x / float(NOREN_STRIPS)
	var rod_y := h * 0.025
	# The curtain always slides right to left, so the hems trail to the right; most at
	# mid-slide, none while it covers the screen.
	var drag := size.x * 0.07 * sin(absf(travel) * PI)
	for i in NOREN_STRIPS:
		var x0 := left + float(i) * pitch + (slit * 0.5 if i > 0 else -2.0)
		var x1 := left + float(i + 1) * pitch - (slit * 0.5 if i < NOREN_STRIPS - 1 else -2.0)
		var trail := drag * (0.75 + 0.5 * _hash(i, 31))
		_noren_panel(ci, x0, x1, rod_y, h, trail, i == NOREN_CREST_STRIP)
	_noren_rod(ci, left - size.x * 0.01, left + size.x * 1.01, rod_y, h)


## One cloth panel from the rod (y `top`) to below the screen; `trail` shifts its hem sideways.
static func _noren_panel(ci: CanvasItem, x0: float, x1: float, top: float, h: float, trail: float,
		crest: bool) -> void:
	var bottom := h + 2.0
	var hem := h * 0.9
	var w := x1 - x0
	var at := func(u: float, y: float) -> Vector2:
		var k := (y - top) / (bottom - top)
		return Vector2(x0 + u * w + trail * k * k, y)
	ci.draw_colored_polygon(PackedVector2Array([at.call(0.0, top), at.call(1.0, top), at.call(1.0, bottom),
			at.call(0.0, bottom)]), NOREN)
	# Soft vertical folds: a lit crest and a shaded trough per panel.
	for fold: Array in [[0.18, 0.34, NOREN_LIGHT], [0.62, 0.8, NOREN_FOLD]]:
		ci.draw_colored_polygon(PackedVector2Array([at.call(fold[0], top), at.call(fold[1], top),
				at.call(fold[1], bottom), at.call(fold[0], bottom)]), Color(fold[2], 0.55))
	ci.draw_colored_polygon(PackedVector2Array([at.call(0.0, hem), at.call(1.0, hem), at.call(1.0, bottom),
			at.call(0.0, bottom)]), NOREN_HEM)
	ci.draw_line(at.call(0.0, top), at.call(0.0, bottom), Color(NOREN_HEM, 0.9), maxf(1.0, h * 0.003), true)
	ci.draw_line(at.call(1.0, top), at.call(1.0, bottom), Color(NOREN_HEM, 0.9), maxf(1.0, h * 0.003), true)
	if crest:
		# High on the panel, clear of the time-of-day dial drawn mid-screen over the Dawn noren.
		var c: Vector2 = at.call(0.5, h * 0.2)
		ci.draw_arc(c, h * 0.06, 0.0, TAU, 48, NOREN_CREST, maxf(2.0, h * 0.008), true)
		ci.draw_circle(c, h * 0.018, NOREN_CREST, true, -1.0, true)


## The wooden rod the panels hang from, with a highlight and round end caps.
static func _noren_rod(ci: CanvasItem, x0: float, x1: float, y: float, h: float) -> void:
	var r := h * 0.014
	ci.draw_rect(Rect2(x0, 0.0, x1 - x0, y + r), Color(NOREN_HEM, 0.95))
	ci.draw_rect(Rect2(x0, y - r, x1 - x0, r * 2.0), NOREN_ROD)
	ci.draw_line(Vector2(x0, y - r * 0.4), Vector2(x1, y - r * 0.4), Color(NOREN_ROD_LIGHT, 0.8), maxf(1.0, r * 0.4),
			true)
	for x: float in [x0, x1]:
		ci.draw_circle(Vector2(x, y), r * 1.5, NOREN_ROD, true, -1.0, true)


## The time-of-day dial in the middle of the screen at pointer `hand` (TimeOfDayDial's full
## turn), fading in through the cover and out through the reveal.
static func _dial(ci: CanvasItem, size: Vector2, p: float, hand: float) -> void:
	var alpha := smoothstep(0.08, 0.4, p) * (1.0 - smoothstep(0.62, 0.9, p))
	TimeOfDayDial.paint_dial(ci, size * 0.5, size.y * DIAL_RADIUS, hand, 0, alpha)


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

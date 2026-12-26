extends Control
## Top HUD centrepiece: the Night & Midnight Moon Arc (docs/art-direction.md, "Floating Top HUD").
##
## A slim lacquered Dusk -> Midnight -> Dawn sky arc. A glowing Moon travels along it, driven
## by NightProgress.moon_progress() (0 Dusk, 0.5 the Midnight notch at the apex, 1 Dawn), so it
## reaches the notch exactly when TurnSystem fires midnight. Small beads before the notch mark
## each core arrival still needed for midnight. Under the apex hangs a bronze temple bell; on
## strike_midnight() (EventBus.midnight_reached) the bell lights and the Moon blooms
## silver-gold, in step with the street's midnight shift.
##
## Inside the arc's bowl: a vermilion "Night N" woodblock stamp and the clickable Arriving
## badge (a hud charm). Only the ribbon, the moon and the stamp take the mouse (_has_point);
## the rest of the rect lets clicks through.

signal hover_changed(hovered: bool)

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const Charm = preload("res://src/ui/hanafuda/hanafuda_hud_charm.gd")
const ARC_SIZE: Vector2 = Vector2(272.0, 64.0)
const RADII: Vector2 = Vector2(118.0, 40.0)
const BASE_Y: float = 55.0
const ROW_Y: float = 46.0
const ROW_GAP: float = 8.0
const MOON_R: float = 8.5
const DUSK: Color = Color("e0773f")
const MIDNIGHT_SKY: Color = Color("6c6fc0")
const DAWN: Color = Color("eeb0a0")
const MOON: Color = Color("ece7d6")
const MOON_GOLD: Color = Color("fff0c2")
const BRONZE: Color = Color("b47b34")
const STAMP_TEXT: Color = Color("fbefd9")
const MOON_EASE: float = 2.6
const BLOOM_TIME: float = 1.8
## Most beads drawn before the notch; longer nights show a plain ribbon.
const MAX_BEADS: int = 16
## The Moon travels the arc inside these ends, clear of the Dusk and Dawn suns.
const TRAVEL_MARGIN: float = 0.075

var night: int = 1:
	set(v):
		night = v
		_layout_row()
		queue_redraw()

var _target: float = 0.0
var _progress: float = 0.0
var _after_midnight: bool = false
var _midnight_arrivals: int = 0
var _arrived: int = 0
## Seconds since midnight struck (drives the bloom); < 0 = idle.
var _bloom_t: float = -1.0
var _badge: Charm


func _ready() -> void:
	custom_minimum_size = ARC_SIZE
	size = ARC_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	_badge = Charm.new()
	_badge.name = "ArrivingBadge"
	_badge.kind = "arriving"
	_badge.clickable = true
	_badge.plaque_height = 26.0
	add_child(_badge)
	_badge.minimum_size_changed.connect(_layout_row)
	_layout_row()
	set_process(false)


func get_arriving_badge() -> Charm:
	return _badge


## Live progress (monotonic within a night: the Moon never slides back toward Dusk).
func set_progress(progress: NightProgress) -> void:
	_target = maxf(_target, progress.moon_progress())
	_after_midnight = _after_midnight or progress.after_midnight
	_midnight_arrivals = progress.midnight_arrivals
	_arrived = progress.core_arrived
	set_process(true)
	queue_redraw()


## New night: the Moon jumps to the start of its arc (no slide back from Dawn).
func reset(progress: NightProgress) -> void:
	_target = progress.moon_progress()
	_progress = _target
	_after_midnight = progress.after_midnight
	_midnight_arrivals = progress.midnight_arrivals
	_arrived = progress.core_arrived
	_bloom_t = -1.0
	queue_redraw()


## Midnight struck: the bell lights and the Moon blooms silver-gold.
func strike_midnight() -> void:
	_after_midnight = true
	_target = maxf(_target, NightProgress.MIDNIGHT)
	_bloom_t = 0.0
	set_process(true)


func displayed_progress() -> float:
	return _progress


func is_after_midnight() -> bool:
	return _after_midnight


## Point on the arc at s (0 left end, 0.5 apex / Midnight, 1 right end), in local coordinates.
func arc_point(s: float) -> Vector2:
	var a := PI + clampf(s, 0.0, 1.0) * PI
	return Vector2(size.x * 0.5 + cos(a) * RADII.x, BASE_Y + sin(a) * RADII.y)


## Night progress (0 Dusk, 0.5 Midnight, 1 Dawn) -> arc position, inset from the end suns.
static func travel(progress: float) -> float:
	return TRAVEL_MARGIN + (1.0 - 2.0 * TRAVEL_MARGIN) * clampf(progress, 0.0, 1.0)


func _process(delta: float) -> void:
	_progress = lerpf(_progress, _target, 1.0 - exp(-delta * MOON_EASE))
	if _bloom_t >= 0.0:
		_bloom_t += delta
		if _bloom_t > BLOOM_TIME:
			_bloom_t = -1.0
	if absf(_progress - _target) < 0.0005 and _bloom_t < 0.0:
		_progress = _target
		set_process(false)
	queue_redraw()


func _has_point(point: Vector2) -> bool:
	if _stamp_rect().grow(2.0).has_point(point):
		return true
	if point.distance_to(arc_point(travel(_progress))) <= MOON_R + 6.0:
		return true
	var q := (point - Vector2(size.x * 0.5, BASE_Y)) / RADII
	return point.y <= BASE_Y + 6.0 and absf(q.length() - 1.0) * RADII.y <= 9.0


func _set_hover(on: bool) -> void:
	hover_changed.emit(on)


func _stamp_width() -> float:
	return ceilf(Style.text_width("title", _stamp_text(), 14) + 20.0)


func _stamp_text() -> String:
	return "Night %d" % night


func _stamp_rect() -> Rect2:
	var total := _stamp_width() + ROW_GAP + (_badge.size.x if _badge else 0.0)
	return Rect2(roundf(size.x * 0.5 - total * 0.5), ROW_Y - 11.0, _stamp_width(), 22.0)


func _layout_row() -> void:
	if _badge == null:
		return
	var stamp := _stamp_rect()
	_badge.position = Vector2(stamp.end.x + ROW_GAP, roundf(ROW_Y - 2.0 - _badge.plaque_height * 0.5))


func _bloom() -> float:
	## 0..1 swell right after midnight, easing out.
	if _bloom_t < 0.0:
		return 0.0
	var k := _bloom_t / BLOOM_TIME
	return sin(minf(k * 3.0, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.35, 1.0, k))


func _draw() -> void:
	var bloom := _bloom()
	_draw_ribbon()
	_draw_beads()
	_draw_ends()
	_draw_bell(bloom)
	_draw_moon(bloom)
	_draw_stamp()


func _sky_color(s: float) -> Color:
	if s < 0.5:
		return DUSK.lerp(MIDNIGHT_SKY, smoothstep(0.0, 0.5, s))
	return MIDNIGHT_SKY.lerp(DAWN, smoothstep(0.5, 1.0, s))


func _draw_ribbon() -> void:
	var steps := 72
	var moon_s := travel(_progress)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in steps + 1:
		var s := float(i) / steps
		pts.append(arc_point(s))
		var col := _sky_color(s)
		if s > moon_s:
			col = col.darkened(0.3).lerp(Color(0.42, 0.38, 0.5), 0.25)
		cols.append(col)
	draw_polyline(pts, Color(0.02, 0.01, 0.04, 0.25), 16.0, true)
	draw_polyline(pts, Style.SUMI, 7.6, true)
	draw_polyline_colors(pts, cols, 4.4, true)
	# lacquer sheen along the travelled stretch
	var sheen := PackedVector2Array()
	for i in steps + 1:
		var s := float(i) / steps
		if s <= moon_s:
			sheen.append(arc_point(s) + Vector2(0.0, -1.2))
	if sheen.size() > 1:
		draw_polyline(sheen, Color(1.0, 0.95, 0.82, 0.45), 0.8, true)


## One bead per core arrival before midnight (the last one is the notch itself).
func _draw_beads() -> void:
	if _midnight_arrivals < 2 or _midnight_arrivals > MAX_BEADS:
		return
	for i in range(1, _midnight_arrivals):
		var p := arc_point(travel(NightProgress.MIDNIGHT * float(i) / _midnight_arrivals))
		var passed := _after_midnight or _arrived >= i
		draw_circle(p, 3.0, Style.SUMI, true, -1.0, true)
		draw_circle(p, 1.9, Style.CHAMPAGNE if passed else Color(0.62, 0.56, 0.6), true, -1.0, true)


## Dusk: a setting vermilion sun on its horizon. Dawn: a pale rose-gold sun with rays.
func _draw_ends() -> void:
	var dusk := arc_point(0.0) + Vector2(-1.0, 2.0)
	var dawn := arc_point(1.0) + Vector2(1.0, 2.0)
	for end: Array in [[dusk, DUSK, false], [dawn, Color("f4c79a"), true]]:
		var c: Vector2 = end[0]
		draw_circle(c, 6.6, Style.SUMI, true, -1.0, true)
		draw_circle(c, 5.0, end[1], true, -1.0, true)
		if end[2]:
			for k in 5:
				var a := PI + PI * (k + 0.5) / 5.0
				draw_line(c + Vector2(cos(a), sin(a)) * 7.6, c + Vector2(cos(a), sin(a)) * 10.0,
						Color(0.96, 0.8, 0.62, 0.85), 1.2, true)
		draw_line(c + Vector2(-8.5, 0.6), c + Vector2(8.5, 0.6), Style.SUMI, 2.4, true)
		draw_line(c + Vector2(-7.0, 0.6), c + Vector2(7.0, 0.6), Color(Style.BRONZE_GOLD, 0.8), 0.9, true)


## Midnight notch: a crisp tick across the apex and a small bronze bell hanging under it.
func _draw_bell(bloom: float) -> void:
	var apex := arc_point(NightProgress.MIDNIGHT)
	draw_line(apex + Vector2(0.0, -6.0), apex + Vector2(0.0, 6.0), Style.SUMI, 3.6, true)
	draw_line(apex + Vector2(0.0, -5.0), apex + Vector2(0.0, 5.0), Style.BRONZE_GOLD, 1.2, true)
	var lit := 1.0 if _after_midnight else 0.0
	var swing := sin((_bloom_t if _bloom_t >= 0.0 else 0.0) * 9.0) * 0.35 * bloom
	draw_set_transform(apex + Vector2(0.0, 6.0), swing, Vector2(1.25, 1.25))
	if lit > 0.0:
		for i in 4:
			draw_circle(Vector2(0.0, 7.0), 7.0 + i * 2.5 + bloom * 6.0, Color(1.0, 0.82, 0.45, 0.07 + bloom * 0.05),
					true, -1.0, true)
	var bell := PackedVector2Array([Vector2(-1.2, 0.0), Vector2(1.2, 0.0), Vector2(3.4, 2.2), Vector2(3.8, 7.6),
			Vector2(5.4, 10.6), Vector2(-5.4, 10.6), Vector2(-3.8, 7.6), Vector2(-3.4, 2.2)])
	var body := BRONZE.darkened(0.25).lerp(Color("ffd27a"), lit * 0.85)
	draw_colored_polygon(bell, body)
	draw_line(Vector2(-3.6, 5.4), Vector2(3.6, 5.4), Color(0.2, 0.1, 0.04, 0.7), 0.8, true)
	var loop := bell.duplicate()
	loop.append(bell[0])
	draw_polyline(loop, Style.SUMI, 1.2, true)
	draw_circle(Vector2(0.0, 11.6), 1.3, Style.SUMI, true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_moon(bloom: float) -> void:
	var c := arc_point(travel(_progress))
	var gold := 1.0 if _after_midnight else 0.0
	var halo := MOON.lerp(MOON_GOLD, gold)
	for i in 7:
		var r := MOON_R + 2.0 + i * 2.4 + bloom * (8.0 + i * 2.0)
		draw_circle(c, r, Color(halo, (0.07 + gold * 0.025 + bloom * 0.06) * (1.0 - i / 7.5)), true, -1.0, true)
	draw_circle(c, MOON_R + 1.4, Style.SUMI, true, -1.0, true)
	draw_circle(c, MOON_R, MOON.lerp(MOON_GOLD, gold * 0.8 + bloom * 0.2), true, -1.0, true)
	# soft maria and a top-lit rim
	draw_circle(c + Vector2(2.4, 1.6), 2.6, Color(0.62, 0.6, 0.66, 0.28), true, -1.0, true)
	draw_circle(c + Vector2(-2.6, 2.8), 1.5, Color(0.62, 0.6, 0.66, 0.24), true, -1.0, true)
	draw_circle(c + Vector2(-1.4, -3.2), 1.2, Color(0.62, 0.6, 0.66, 0.2), true, -1.0, true)
	draw_arc(c, MOON_R - 1.4, PI * 1.05, PI * 1.6, 10, Color(1.0, 1.0, 1.0, 0.65), 1.0, true)
	if bloom > 0.01:
		draw_circle(c, MOON_R + 3.0 + bloom * 5.0, Color(1.0, 0.92, 0.7, 0.6 * bloom), false, 1.5, true)


func _draw_stamp() -> void:
	var r := _stamp_rect()
	var shadow := Style.chamfer_points(Rect2(r.position + Vector2(0.0, 2.0), r.size), 3.5)
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.35))
	Style.draw_cartouche(self, r, 3.5, Style.CINNABAR, Style.SUMI, Color(STAMP_TEXT, 0.55), 1.6, 0.9, 2.6)
	Style.draw_centered(self, "title", _stamp_text(), r.get_center() + Vector2(0.0, -0.5), 14, STAMP_TEXT)

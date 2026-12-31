class_name PaintedStreetBackdrop
extends ScreenBackdropProvider

## Default menu backdrop: a procedural 2D painting of the night-market street (no textures).
##
## Back to front: bokashi sky (with moon / stars or a dawn sun), two flat distance planes of
## hills with a kasumi mist band, a tiled-roof skyline with a pagoda and lit windows, the
## receding market street (perspective seams) between two framing townhouse walls, stalls
## along both sides, two strings of paper lanterns across the street, the optional entrance
## archway, embers and a vignette. Every coordinate is relative to the rect (heights from
## size.y), so it holds its proportions at 1280x720, 1920x1080 and ultrawide.
##
## Moods (ScreenBackdropProvider) ease into each other over `mood_blend_seconds` (palettes in
## BackdropPalettes). It only redraws every frame while something moves (a blend, a lantern
## pulse, flickering lanterns, twinkling stars, embers); `animate = false` freezes the clock
## for deterministic screenshots (see set_clock()).

## Show the entrance archway (Title: true; Hero Select may hide it or glide through it).
@export var show_archway: bool = false:
	set(value):
		show_archway = value
		queue_redraw()
## Text on the archway's signboard plaque ("" = a blank plaque).
@export var archway_title: String = "":
	set(value):
		archway_title = value
		queue_redraw()
## 0 = the archway in place, 1 = glided all the way through it (it grows and fades out).
@export_range(0.0, 1.0) var archway_zoom: float = 0.0:
	set(value):
		archway_zoom = clampf(value, 0.0, 1.0)
		queue_redraw()
## Seconds set_mood() takes to ease from one mood to the next (0 = instant).
@export var mood_blend_seconds: float = 0.8
## false: no per-frame animation (static frame at the current clock).
@export var animate: bool = true:
	set(value):
		animate = value
		_update_processing()

const LANTERNS_NEAR: int = 9
const LANTERNS_FAR: int = 7
const STARS: int = 42
const EMBERS: int = 28
const PULSE_DECAY: float = 2.4
const STALL_TIMBER: Color = Color("4a3038")

var _mood: StringName = MOOD_DUSK
var _from: Dictionary = BackdropPalettes.DUSK
var _to: Dictionary = BackdropPalettes.DUSK
var _blend: float = 1.0
var _pulse: float = 0.0
var _clock: float = 0.0

static var _vignette_texture: GradientTexture2D = null


func _ready() -> void:
	_update_processing()


func set_mood(mood: StringName) -> void:
	if not is_valid_mood(mood):
		push_warning("PaintedStreetBackdrop: unknown mood '%s'" % mood)
		return
	if mood == _mood and _blend >= 1.0:
		return
	_from = palette()
	_to = BackdropPalettes.for_mood(mood)
	_mood = mood
	_blend = 0.0 if mood_blend_seconds > 0.0 else 1.0
	_update_processing()
	queue_redraw()
	mood_changed.emit(mood)


func get_mood() -> StringName:
	return _mood


func pulse_lanterns(intensity: float) -> void:
	_pulse = clampf(maxf(_pulse, intensity), 0.0, 1.0)
	_update_processing()
	queue_redraw()


func snap() -> void:
	_blend = 1.0
	_from = _to
	_pulse = 0.0
	_update_processing()
	queue_redraw()


## Fixes the animation clock (flicker, twinkle, embers) for a reproducible frame.
func set_clock(seconds: float) -> void:
	_clock = seconds
	queue_redraw()


## The palette being drawn right now (mid-blend between two moods).
func palette() -> Dictionary:
	return BackdropPalettes.blend(_from, _to, smoothstep(0.0, 1.0, _blend))


func _process(delta: float) -> void:
	_clock += delta
	if _blend < 1.0:
		_blend = minf(1.0, _blend + delta / maxf(mood_blend_seconds, 0.001))
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * PULSE_DECAY)
	queue_redraw()
	_update_processing()


func _update_processing() -> void:
	if not is_inside_tree():
		return
	var pal := _to
	var moving := float(pal["lantern_lit"]) > 0.02 or float(pal["embers"]) > 0.0 or float(pal["stars"]) > 0.0
	set_process(_blend < 1.0 or _pulse > 0.0 or (animate and moving))


func _draw() -> void:
	var pal := palette()
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return
	var horizon := h * 0.56
	_draw_sky(pal, w, h, horizon)
	_draw_hills(pal, w, h, horizon)
	_draw_skyline(pal, w, h, horizon)
	_draw_street(pal, w, h, horizon)
	_draw_side_walls(pal, w, h, horizon)
	_draw_stalls(pal, w, h, horizon)
	var lit := clampf(float(pal["lantern_lit"]) + _pulse * 0.5, 0.0, 1.0)
	_draw_lantern_strings(w, h, lit)
	if show_archway:
		var flicker := Vector2(_flicker(0.3), _flicker(1.9))
		BackdropArchway.draw(self, size, archway_title, archway_zoom, lit, flicker)
	_draw_embers(pal, w, h)
	_draw_vignette(pal, w, h)


# =============================================================================
# Layers
# =============================================================================

func _draw_sky(pal: Dictionary, w: float, h: float, horizon: float) -> void:
	var top: Color = pal["sky_top"]
	var mid: Color = pal["sky_mid"]
	var low: Color = pal["sky_horizon"]
	var mid_y := h * 0.3
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, mid_y), Vector2(0, mid_y)]),
			PackedColorArray([top, top, mid, mid]))
	draw_polygon(PackedVector2Array([Vector2(0, mid_y), Vector2(w, mid_y), Vector2(w, horizon + 2.0),
			Vector2(0, horizon + 2.0)]), PackedColorArray([mid, mid, low, low]))
	var sun: Color = pal["sun"]
	PaperLantern.draw_glow_rect(self, Rect2(w * 0.5 - w * 0.62, horizon - h * 0.42, w * 1.24, h * 0.84), sun)
	var moon := float(pal["moon"])
	if moon > 0.01:
		var mc := Vector2(w * 0.8, h * 0.15)
		PaperLantern.draw_glow(self, mc, h * 0.14, Color(0.85, 0.82, 1.0, 0.18 * moon))
		draw_circle(mc, h * 0.036, Color(0.97, 0.93, 0.84, moon), true, -1.0, true)
	var stars := float(pal["stars"])
	if stars > 0.01:
		for i in STARS:
			var p := Vector2(_hash(i, 1) * w, _hash(i, 2) * h * 0.42)
			var twinkle := 0.65 + 0.35 * sin(_clock * (1.0 + _hash(i, 3) * 2.0) + float(i))
			draw_circle(p, maxf(0.8, h * 0.0016 * (1.0 + _hash(i, 4))),
					Color(0.95, 0.92, 1.0, stars * twinkle * (0.3 + 0.7 * _hash(i, 5))), true, -1.0, true)


func _draw_hills(pal: Dictionary, w: float, h: float, horizon: float) -> void:
	_ridge(w, horizon - h * 0.07, h * 0.1, horizon + h * 0.02, pal["hills_far"], 0.0)
	var mist: Color = pal["mist"]
	for i in 5:
		var x := w * float(i) / 4.0
		PaperLantern.draw_glow_rect(self, Rect2(x - w * 0.3, horizon - h * 0.085 + sin(float(i) * 1.7) * h * 0.01,
				w * 0.6, h * 0.1), mist)
	_ridge(w, horizon - h * 0.02, h * 0.055, horizon + h * 0.02, pal["hills_near"], 2.3)


func _ridge(w: float, base: float, amp: float, bottom: float, color: Color, phase: float) -> void:
	var pts := PackedVector2Array()
	var steps := 48
	for i in steps + 1:
		var t := float(i) / float(steps)
		var y := base - amp * (0.5 * sin(t * 7.1 + phase) + 0.32 * sin(t * 15.3 + phase * 1.9)
				+ 0.18 * sin(t * 31.0 + phase * 0.7))
		pts.append(Vector2(t * w, y))
	pts.append(Vector2(w, bottom))
	pts.append(Vector2(0.0, bottom))
	draw_colored_polygon(pts, color)


func _draw_skyline(pal: Dictionary, w: float, h: float, horizon: float) -> void:
	var roof: Color = pal["roofs"]
	var windows: Color = pal["windows"]
	var count := 16
	var bw := w / float(count)
	for i in count:
		var x0 := float(i) * bw + (_hash(i, 7) - 0.5) * bw * 0.3
		var body_h := h * (0.025 + 0.035 * _hash(i, 8))
		var body := Rect2(x0, horizon - body_h, bw * (0.78 + 0.25 * _hash(i, 9)), body_h + 2.0)
		_house(body, h * 0.022, roof)
		if windows.a > 0.01 and _hash(i, 10) > 0.35:
			var win := Rect2(body.position + Vector2(body.size.x * 0.3, body.size.y * 0.3),
					Vector2(body.size.x * 0.16, body.size.y * 0.3))
			PaperLantern.draw_glow(self, win.get_center(), h * 0.025, Color(windows, windows.a * 0.35))
			draw_rect(win, windows)
	# A distant pagoda breaks the roofline, in the gap between the framing walls.
	var px := w * 0.5 + h * 0.19
	for tier in 4:
		var tw := h * (0.075 - tier * 0.013)
		var ty := horizon - h * (0.055 + tier * 0.034)
		_house(Rect2(px - tw * 0.35, ty, tw * 0.7, h * 0.034), h * 0.018, roof)
	draw_line(Vector2(px, horizon - h * 0.17), Vector2(px, horizon - h * 0.215), roof, maxf(1.0, h * 0.004), true)


## A body rect under an upturned tiled roof of height `roof_h`.
func _house(body: Rect2, roof_h: float, color: Color) -> void:
	draw_rect(body, color)
	var x0 := body.position.x
	var x1 := body.end.x
	var top := body.position.y
	var over := body.size.x * 0.14
	draw_colored_polygon(PackedVector2Array([
		Vector2(x0 - over, top - roof_h * 0.35), Vector2(x0 + body.size.x * 0.12, top - roof_h),
		Vector2(x1 - body.size.x * 0.12, top - roof_h), Vector2(x1 + over, top - roof_h * 0.35),
		Vector2(x1, top + 1.0), Vector2(x0, top + 1.0)]), color)


func _draw_street(pal: Dictionary, w: float, h: float, horizon: float) -> void:
	var edge: Color = pal["street_edge"]
	var street: Color = pal["street"]
	var mist: Color = pal["mist"]
	draw_rect(Rect2(0.0, horizon, w, h - horizon), edge)
	var vp := Vector2(w * 0.5, horizon)
	var far_l := Vector2(vp.x - h * 0.05, horizon)
	var far_r := Vector2(vp.x + h * 0.05, horizon)
	var near_l := Vector2(w * 0.5 - h * 0.95, h)
	var near_r := Vector2(w * 0.5 + h * 0.95, h)
	var hazy := street.lerp(Color(mist, 1.0), mist.a * 0.6)
	draw_polygon(PackedVector2Array([far_l, far_r, near_r, near_l]), PackedColorArray([hazy, hazy, street, street]))
	var seams: Color = pal["seams"]
	var lw := maxf(1.0, h * 0.0018)
	for k in 13:
		var bottom := near_l.lerp(near_r, float(k) / 12.0)
		draw_line(vp.lerp(bottom, 0.06), bottom, seams, lw, true)
	for j in range(1, 10):
		var t := pow(float(j) / 10.0, 2.0)
		draw_line(far_l.lerp(near_l, t), far_r.lerp(near_r, t), seams, lw, true)
	PaperLantern.draw_glow_rect(self, Rect2(-w * 0.1, horizon - h * 0.03, w * 1.2, h * 0.09), Color(mist, mist.a * 0.8))


## Quiet closed townhouses framing the street on both sides, receding to the vanishing point.
func _draw_side_walls(pal: Dictionary, w: float, h: float, horizon: float) -> void:
	var houses: Color = pal["houses"]
	var roof: Color = pal["roofs"]
	var windows: Color = pal["windows"]
	for side: float in [-1.0, 1.0]:
		var outer_x := w * 0.5 + side * (w * 0.5 + h * 0.02)
		var inner_x := w * 0.5 + side * h * 0.34
		var near_top := h * 0.2
		var far_top := horizon - h * 0.11
		var near_bottom := h * 0.84
		var far_bottom := horizon + h * 0.03
		draw_colored_polygon(PackedVector2Array([Vector2(outer_x, near_top), Vector2(inner_x, far_top),
				Vector2(inner_x, far_bottom), Vector2(outer_x, near_bottom)]), houses)
		draw_colored_polygon(PackedVector2Array([Vector2(outer_x, near_top - h * 0.07),
				Vector2(inner_x, far_top - h * 0.03), Vector2(inner_x - side * h * 0.01, far_top + h * 0.012),
				Vector2(outer_x, near_top + h * 0.035)]), roof)
		for k in 5:
			var t0 := 1.0 - pow(1.0 - float(k) / 5.0, 1.6)
			var t1 := 1.0 - pow(1.0 - (float(k) + 0.62) / 5.0, 1.6)
			var x0 := lerpf(outer_x, inner_x, t0)
			var x1 := lerpf(outer_x, inner_x, t1)
			var post := Color(roof, 0.9)
			draw_line(Vector2(x0, lerpf(near_top, far_top, t0)), Vector2(x0, lerpf(near_bottom, far_bottom, t0)),
					post, maxf(1.0, h * 0.006 * (1.0 - t0 * 0.7)), true)
			if windows.a > 0.01 and k % 2 == 1:
				var wy0 := lerpf(near_top, far_top, t0) + (lerpf(near_bottom, far_bottom, t0)
						- lerpf(near_top, far_top, t0)) * 0.22
				var wy1 := lerpf(near_top, far_top, t1) + (lerpf(near_bottom, far_bottom, t1)
						- lerpf(near_top, far_top, t1)) * 0.22
				var span := (lerpf(near_bottom, far_bottom, t0) - lerpf(near_top, far_top, t0)) * 0.2
				var lattice := Color(windows, windows.a * 0.55)
				draw_colored_polygon(PackedVector2Array([Vector2(x0, wy0), Vector2(x1, wy1),
						Vector2(x1, wy1 + span * (1.0 - (t1 - t0))), Vector2(x0, wy0 + span)]), lattice)


func _draw_stalls(pal: Dictionary, w: float, h: float, horizon: float) -> void:
	var open := float(pal["stalls_open"])
	var lit := float(pal["lantern_lit"])
	var body := Color(pal["houses"]).lerp(STALL_TIMBER, 0.45)
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var t := 0.32 + 0.12 * float(i >> 1)
		var y := horizon + (h - horizon) * t * t * 1.25
		var s := h * 0.16 * (0.35 + t)
		var x := w * 0.5 + side * (h * 0.05 + (h * 0.95 - h * 0.05) * t * t * 1.25 + s * 0.2)
		var awning: Color = pal["awning_a"] if i % 3 != 1 else pal["awning_b"]
		var counter := Rect2(x - s * 0.5, y - s * 0.42, s, s * 0.42)
		draw_rect(counter, body)
		draw_rect(Rect2(counter.position.x, counter.position.y, s, s * 0.06), body.lerp(STALL_TIMBER, 0.5))
		for post: float in [-0.46, 0.46]:
			draw_line(Vector2(x + post * s, y - s * 0.42), Vector2(x + post * s, y - s * 0.95),
					body.darkened(0.2), maxf(1.0, s * 0.03), true)
		# Open stalls spread their awning; at dawn it is rolled up tight under the eave.
		var drop := lerpf(s * 0.05, s * 0.22, open)
		var top_y := y - s * 0.98
		draw_colored_polygon(PackedVector2Array([Vector2(x - s * 0.58, top_y + drop), Vector2(x - s * 0.44, top_y),
				Vector2(x + s * 0.44, top_y), Vector2(x + s * 0.58, top_y + drop)]), awning)
		if open < 0.5:
			draw_rect(Rect2(x - s * 0.3, y - s * 0.16, s * 0.22, s * 0.16), body.lerp(STALL_TIMBER, 0.7))
		PaperLantern.draw_lantern(self, Vector2(x + side * -s * 0.36, top_y + drop), s * 0.16, lit * _flicker(i))


func _draw_lantern_strings(w: float, h: float, lit: float) -> void:
	var cord := Color(PaperLantern.CORD, 0.9)
	var near_a := Vector2(-w * 0.02, h * 0.17)
	var near_b := Vector2(w * 1.02, h * 0.17)
	var far_a := Vector2(w * 0.5 - h * 0.33, h * 0.43)
	var far_b := Vector2(w * 0.5 + h * 0.33, h * 0.43)
	PaperLantern.draw_cord(self, far_a, far_b, h * 0.03, cord, maxf(1.0, h * 0.0018))
	var far := PaperLantern.string_points(far_a, far_b, h * 0.03, LANTERNS_FAR)
	for i in far.size():
		PaperLantern.draw_lantern(self, far[i], h * 0.022, lit * _flicker(i + 20), 0.9)
	PaperLantern.draw_cord(self, near_a, near_b, h * 0.09, cord, maxf(1.0, h * 0.003))
	var near := PaperLantern.string_points(near_a, near_b, h * 0.09, LANTERNS_NEAR)
	for i in near.size():
		PaperLantern.draw_lantern(self, near[i], h * 0.052, lit * _flicker(i + 40))


func _draw_embers(pal: Dictionary, w: float, h: float) -> void:
	var embers := float(pal["embers"])
	if embers <= 0.01:
		return
	for i in EMBERS:
		var speed := h * (0.03 + 0.05 * _hash(i, 11))
		var rise := fposmod(_clock * speed + _hash(i, 12) * h, h * 0.85)
		var p := Vector2(_hash(i, 13) * w + sin(_clock * 0.8 + float(i)) * h * 0.012, h * 0.95 - rise)
		var fade := (1.0 - rise / (h * 0.85)) * embers
		var col := Color("ffc764").lerp(Color("e0472e"), _hash(i, 14))
		PaperLantern.draw_glow(self, p, h * 0.012, Color(col, 0.45 * fade))
		draw_circle(p, maxf(1.0, h * 0.0022), Color(col, fade), true, -1.0, true)


func _draw_vignette(pal: Dictionary, w: float, h: float) -> void:
	var blots := float(pal["ink_blots"])
	if blots > 0.01:
		for i in 8:
			var edge := Vector2(_hash(i, 15) * w, (0.0 if i % 2 == 0 else h))
			if i % 4 >= 2:
				edge = Vector2((0.0 if i % 2 == 0 else w), _hash(i, 16) * h)
			PaperLantern.draw_glow(self, edge, h * (0.3 + 0.2 * _hash(i, 17)), Color(0.03, 0.02, 0.05, 0.55 * blots))
	var vignette: Color = pal["vignette"]
	if vignette.a > 0.01:
		draw_texture_rect(vignette_texture(), Rect2(Vector2.ZERO, Vector2(w, h)), false, vignette)


# =============================================================================
# Helpers
# =============================================================================

## Transparent centre -> opaque edges; tint with the mood's vignette colour.
static func vignette_texture() -> GradientTexture2D:
	if _vignette_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 1.0))
		gradient.add_point(0.55, Color(1.0, 1.0, 1.0, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = gradient
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.08, 0.5)
		tex.width = 128
		tex.height = 128
		_vignette_texture = tex
	return _vignette_texture


## Gentle per-lantern flicker around 1.0 (static when the clock is frozen).
func _flicker(i: int) -> float:
	return 0.9 + 0.1 * sin(_clock * (2.3 + _hash(i, 18) * 1.7) + float(i) * 1.3)


## Deterministic 0..1 hash of (i, salt): layout jitter without touching any RNG.
static func _hash(i: int, salt: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)

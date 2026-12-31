class_name TimeOfDayDial
extends Control

## A bronze-and-lacquer time-of-day dial (a round temple-clock face), drawn in code.
##
## The face is read like a sundial turned to the night: the upper half is the Night, from Dusk
## (left, a sinking vermilion sun) over Midnight (top, a full moon) to Dawn (right, a rising
## gold sun); the lower half is the day. Twelve ticks mark the traditional double-hours, the
## Dusk / Midnight / Dawn / noon ticks long. A bronze pointer shows the progress, a gold arc
## traces the part of the Night already gone, and a small cinnabar seal carries the Night
## number.
##
## API: set_progress(0..1, Dusk -> Midnight -> Dawn) or set_phase(Phase), set_night_number(n),
## pulse() (a moonlit halo, e.g. when Midnight strikes). With `title_text` / `caption_text`
## set, a small lacquer tag beside the dial carries them ("Night 3" / "4 to Midnight"). The
## pointer eases to its target unless animate is false. Hovering emits hover_changed (hosts
## show their own tooltip stack).
##
## paint_dial() is static and pure (no clock), so TransitionPainter draws the same dial with
## the pointer anywhere on the full turn: `hand` 0 = Dusk, 0.5 = Midnight, 1 = Dawn,
## 1.5 = noon, 2 = Dusk again.

signal hover_changed(hovered: bool)

enum Phase { DUSK, MIDNIGHT, DAWN }

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const Icons = preload("res://src/ui/hanafuda/hanafuda_icons.gd")

const PHASE_PROGRESS: Dictionary = {Phase.DUSK: 0.0, Phase.MIDNIGHT: 0.5, Phase.DAWN: 1.0}
const BRONZE_DARK: Color = Color("5a3818")
const BRONZE: Color = Color("a8722f")
const BRONZE_LIGHT: Color = Color("e7b866")
const FACE: Color = Color("151026")
const DAY_FACE: Color = Color("2a2030")
const DUSK_BAND: Color = Color("b8503a")
const NIGHT_BAND: Color = Color("2d2a6a")
const DAWN_BAND: Color = Color("e6a868")
const TICK: Color = Color("f0d28c")
const TRACE: Color = Color("ffd27a")
const SEAL: Color = Color("a62c22")
const SEAL_INK: Color = Color("fbefd9")
const TAG_FILL: Color = Color(0.098, 0.071, 0.094, 0.9)
const TICKS: int = 12
const BAND_SEGMENTS: int = 36
const EASE_RATE: float = 6.0
const PULSE_TIME: float = 1.6

## Dial radius in px; every metric scales from it.
var radius: float = 24.0:
	set(value):
		radius = maxf(value, 8.0)
		_resize()
## Text on the tag beside the dial (empty title and caption = no tag).
var title_text: String = "":
	set(value):
		title_text = value
		_resize()
var caption_text: String = "":
	set(value):
		caption_text = value
		_resize()
## Draw the Night number seal on the face.
var show_night_seal: bool = true:
	set(value):
		show_night_seal = value
		queue_redraw()

var _target: float = 0.0
var _shown: float = 0.0
var _night: int = 0
var _hover: float = 0.0
## Seconds since pulse(); < 0 = idle.
var _pulse_t: float = -1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)
	_resize()


func _ready() -> void:
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))


# =============================================================================
# API
# =============================================================================

## Night progress 0..1: 0 = Dusk, 0.5 = Midnight, 1 = Dawn. Eases there unless !animate.
func set_progress(value: float, animate: bool = true) -> void:
	_target = clampf(value, 0.0, 1.0)
	if not animate or not is_inside_tree():
		_shown = _target
	_update_processing()
	queue_redraw()


func set_phase(phase: Phase, animate: bool = true) -> void:
	set_progress(PHASE_PROGRESS[phase], animate)


## The progress the pointer is heading to (0..1).
func get_progress() -> float:
	return _target


## Where the pointer is drawn right now (eases toward get_progress()).
func get_displayed_progress() -> float:
	return _shown


func get_phase() -> Phase:
	return phase_for(_target)


func set_night_number(night: int) -> void:
	_night = maxi(night, 0)
	queue_redraw()


func get_night_number() -> int:
	return _night


## A moonlit halo blooms round the dial once.
func pulse() -> void:
	_pulse_t = 0.0
	_update_processing()


func is_pulsing() -> bool:
	return _pulse_t >= 0.0


## Dusk before Midnight, Midnight until Dawn, Dawn at 1.
static func phase_for(progress: float) -> Phase:
	if progress >= 1.0:
		return Phase.DAWN
	return Phase.MIDNIGHT if progress >= 0.5 else Phase.DUSK


## The dial's centre in local coordinates.
func get_dial_center() -> Vector2:
	return Vector2(radius + 2.0, radius + 2.0)


# =============================================================================
# Drawing
# =============================================================================

## One dial face at `center`; `hand` is the pointer on the full turn (see the header).
static func paint_dial(ci: CanvasItem, center: Vector2, r: float, hand: float, night: int = 0,
		alpha: float = 1.0, seal: bool = true) -> void:
	if alpha <= 0.001 or r <= 0.0:
		return
	ci.draw_circle(center + Vector2(0.0, r * 0.08), r * 1.02, Color(0.0, 0.0, 0.0, 0.35 * alpha), true, -1.0, true)
	_paint_rim(ci, center, r, alpha)
	ci.draw_circle(center, r * 0.84, Color(FACE, alpha), true, -1.0, true)
	_paint_bands(ci, center, r, alpha)
	_paint_trace(ci, center, r, hand, alpha)
	_paint_ticks(ci, center, r, alpha)
	_paint_glyphs(ci, center, r, alpha)
	if seal and night > 0:
		_paint_seal(ci, center + Vector2(0.0, r * 0.4), r, night, alpha)
	_paint_pointer(ci, center, r, hand, alpha)


## Screen angle of `hand` (0 = Dusk on the left, 0.5 = Midnight at the top, 1 = Dawn).
static func hand_angle(hand: float) -> float:
	return PI + hand * PI


func _draw() -> void:
	var c := get_dial_center()
	if _pulse_t >= 0.0:
		var k := _pulse_t / PULSE_TIME
		var glow := sin(minf(k, 1.0) * PI)
		for i in 6:
			draw_circle(c, radius * (1.05 + 0.1 * i + 0.25 * k), Color(1.0, 0.86, 0.55, 0.07 * glow), true, -1.0, true)
	if _has_tag():
		_draw_tag(c)
	paint_dial(self, c, radius, _shown, _night, 1.0, show_night_seal)
	if _hover > 0.0:
		draw_circle(c, radius, Color(Style.CHAMPAGNE, 0.6), false, maxf(1.0, radius * 0.05), true)


static func _paint_rim(ci: CanvasItem, c: Vector2, r: float, alpha: float) -> void:
	var steps := 6
	for i in steps:
		var k := float(i) / float(steps - 1)
		var col := BRONZE_DARK.lerp(BRONZE, k).lerp(BRONZE_LIGHT, k * k * 0.6)
		ci.draw_circle(c + Vector2(-0.6, -0.6) * k * r * 0.05, r * (1.0 - 0.025 * i), Color(col, alpha), true, -1.0,
				true)
	ci.draw_circle(c, r, Color(0.08, 0.04, 0.02, 0.9 * alpha), false, maxf(1.0, r * 0.045), true)
	ci.draw_arc(c, r * 0.92, PI * 1.1, PI * 1.6, 16, Color(1.0, 0.92, 0.7, 0.5 * alpha), maxf(0.8, r * 0.035), true)
	ci.draw_circle(c, r * 0.845, Color(0.08, 0.04, 0.02, 0.85 * alpha), false, maxf(0.8, r * 0.035), true)


## The Night band (upper half: Dusk vermilion -> Midnight indigo -> Dawn peach) and the dim day.
static func _paint_bands(ci: CanvasItem, c: Vector2, r: float, alpha: float) -> void:
	var r_in := r * 0.6
	var r_out := r * 0.8
	for i in BAND_SEGMENTS:
		var t0 := float(i) / float(BAND_SEGMENTS)
		var t1 := float(i + 1) / float(BAND_SEGMENTS)
		var a0 := hand_angle(t0 * 2.0)
		var a1 := hand_angle(t1 * 2.0)
		var mid := (t0 + t1)
		var col: Color
		if mid <= 1.0:
			col = DUSK_BAND.lerp(NIGHT_BAND, smoothstep(0.0, 0.5, mid)) if mid < 0.5 \
				else NIGHT_BAND.lerp(DAWN_BAND, smoothstep(0.5, 1.0, mid))
		else:
			col = DAY_FACE
		var d0 := Vector2.from_angle(a0)
		var d1 := Vector2.from_angle(a1)
		ci.draw_colored_polygon(PackedVector2Array([c + d0 * r_in, c + d0 * r_out, c + d1 * r_out, c + d1 * r_in]),
				Color(col, alpha))


## The gold trace along the Night band from Dusk to the pointer.
static func _paint_trace(ci: CanvasItem, c: Vector2, r: float, hand: float, alpha: float) -> void:
	var to := clampf(hand, 0.0, 1.0)
	if to <= 0.005:
		return
	var segments := maxi(4, roundi(24.0 * to))
	ci.draw_arc(c, r * 0.7, hand_angle(0.0), hand_angle(to), segments, Color(TRACE, 0.75 * alpha),
			maxf(1.0, r * 0.07), true)


static func _paint_ticks(ci: CanvasItem, c: Vector2, r: float, alpha: float) -> void:
	for i in TICKS:
		var a := hand_angle(float(i) * 2.0 / float(TICKS))
		var major := i % 3 == 0
		var d := Vector2.from_angle(a)
		var inner := r * (0.6 if major else 0.68)
		ci.draw_line(c + d * inner, c + d * r * 0.8, Color(TICK, (0.95 if major else 0.6) * alpha),
				maxf(0.8, r * (0.06 if major else 0.04)), true)


## Dusk: a vermilion sun sinking into its line; Midnight: the full moon; Dawn: a gold sun
## rising with rays.
static func _paint_glyphs(ci: CanvasItem, c: Vector2, r: float, alpha: float) -> void:
	var g := r * 0.13
	var dusk := c + Vector2(-r * 0.4, -r * 0.08)
	ci.draw_arc(dusk, g, PI, TAU, 10, Color("ff8a5c", alpha), maxf(1.0, g * 0.55), true)
	ci.draw_line(dusk + Vector2(-g * 1.5, 0.0), dusk + Vector2(g * 1.5, 0.0), Color(TICK, 0.8 * alpha),
			maxf(0.7, g * 0.3), true)
	Icons.full_moon(ci, c + Vector2(0.0, -r * 0.4), g / 5.0 * 1.25, alpha)
	var dawn := c + Vector2(r * 0.4, -r * 0.08)
	ci.draw_circle(dawn + Vector2(0.0, -g * 0.15), g * 0.75, Color("ffd27a", alpha), true, -1.0, true)
	for k in 5:
		var d := Vector2.from_angle(PI + PI * (0.1 + 0.2 * float(k)))
		ci.draw_line(dawn + d * g * 1.05, dawn + d * g * 1.6, Color("ffd27a", 0.85 * alpha), maxf(0.7, g * 0.22), true)
	ci.draw_line(dawn + Vector2(-g * 1.5, g * 0.25), dawn + Vector2(g * 1.5, g * 0.25), Color(TICK, 0.8 * alpha),
			maxf(0.7, g * 0.3), true)


static func _paint_seal(ci: CanvasItem, at: Vector2, r: float, night: int, alpha: float) -> void:
	var text := str(night)
	var font_size := maxi(7, roundi(r * 0.36))
	var w := maxf(Style.text_width("num", text, font_size) + r * 0.16, r * 0.38)
	var rect := Rect2(at - Vector2(w, r * 0.38) * 0.5, Vector2(w, r * 0.38))
	Style.draw_cartouche(ci, rect, r * 0.05, Color(SEAL, alpha), Color(0.1, 0.03, 0.02, alpha),
			Color(SEAL_INK, 0.5 * alpha), maxf(0.7, r * 0.03), maxf(0.5, r * 0.02), maxf(1.0, r * 0.05))
	Style.draw_centered(ci, "num", text, rect.get_center(), font_size, Color(SEAL_INK, alpha))


static func _paint_pointer(ci: CanvasItem, c: Vector2, r: float, hand: float, alpha: float) -> void:
	var d := Vector2.from_angle(hand_angle(hand))
	var n := d.orthogonal()
	var tip := c + d * r * 0.84
	var base := c - d * r * 0.18
	var shoulder := tip - d * r * 0.2
	var blade := PackedVector2Array([base + n * r * 0.06, shoulder + n * r * 0.11, tip, shoulder - n * r * 0.11,
			base - n * r * 0.06])
	ci.draw_colored_polygon(_shifted(blade, Vector2(0.0, r * 0.05)), Color(0.0, 0.0, 0.0, 0.45 * alpha))
	ci.draw_colored_polygon(blade, Color(BRONZE_LIGHT.lightened(0.15), alpha))
	var outline := blade.duplicate()
	outline.append(blade[0])
	ci.draw_polyline(outline, Color(0.16, 0.08, 0.03, 0.9 * alpha), maxf(0.8, r * 0.035), true)
	ci.draw_circle(c, r * 0.13, Color(BRONZE_DARK, alpha), true, -1.0, true)
	ci.draw_circle(c, r * 0.08, Color(BRONZE_LIGHT, alpha), true, -1.0, true)


static func _shifted(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + by)
	return out


# =============================================================================
# Tag, size, animation
# =============================================================================

func _has_tag() -> bool:
	return not title_text.is_empty() or not caption_text.is_empty()


func _title_size() -> int:
	return roundi(radius * 0.68)


func _caption_size() -> int:
	return maxi(9, roundi(radius * 0.4))


func _tag_text_x() -> float:
	return radius * 2.0 + 2.0 + radius * 0.35


func _resize() -> void:
	var w := radius * 2.0 + 4.0
	if _has_tag():
		var text_w := maxf(Style.text_width("display", title_text, _title_size()),
				Style.text_width("caps", caption_text.to_upper(), _caption_size()))
		w = _tag_text_x() + text_w + radius * 0.6
	custom_minimum_size = Vector2(ceilf(w), ceilf(radius * 2.0 + 4.0))
	size = custom_minimum_size
	queue_redraw()


func _draw_tag(c: Vector2) -> void:
	var h := radius * 1.3
	var tag := Rect2(c.x, c.y - h * 0.5, size.x - c.x, h)
	var shadow := Style.chamfer_points(Rect2(tag.position + Vector2(0.0, 2.0), tag.size), h * 0.12)
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.3))
	var hair := Color(Style.ANTIQUE_BRONZE, 0.95).lerp(Style.CHAMPAGNE, _hover * 0.5)
	Style.draw_cartouche(self, tag, h * 0.12, TAG_FILL, Style.SUMI, hair, 1.5, 1.0, 2.6)
	var x := _tag_text_x()
	var has_caption := not caption_text.is_empty()
	var title_y := c.y - (h * 0.14 if has_caption else 0.0)
	draw_string(Style.font("display"), Vector2(x, Style.cap_baseline(title_y, _title_size())), title_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, _title_size(), Style.CREAM)
	if has_caption:
		draw_string(Style.font("caps"), Vector2(x, Style.cap_baseline(c.y + h * 0.26, _caption_size())),
				caption_text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, _caption_size(), Color(Style.CHAMPAGNE, 0.85))


func _on_hover(on: bool) -> void:
	_hover = 1.0 if on else 0.0
	hover_changed.emit(on)
	queue_redraw()


func _process(delta: float) -> void:
	_shown = move_toward(_shown, _target, maxf(absf(_target - _shown), 0.02) * minf(delta * EASE_RATE, 1.0))
	if absf(_shown - _target) < 0.001:
		_shown = _target
	if _pulse_t >= 0.0:
		_pulse_t += delta
		if _pulse_t > PULSE_TIME:
			_pulse_t = -1.0
	_update_processing()
	queue_redraw()


func _update_processing() -> void:
	set_process(not is_equal_approx(_shown, _target) or _pulse_t >= 0.0)

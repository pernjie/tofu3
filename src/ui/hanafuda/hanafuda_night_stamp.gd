extends Control
## Top HUD "Night N" woodblock stamp (docs/art-direction.md, "Floating Top HUD"). It also
## carries Midnight, so the HUD never needs a lone moon icon:
##
##   Dusk      a warm vermilion chamfered cartouche with a crisp Fraunces "Night N"
##   Midnight  a luminous midnight-indigo plaque with a silver-gold rim and a glowing Full Moon
##             emblem left of "Night N"; strike_midnight() (EventBus.midnight_reached) sends a
##             warm moonlit halo pulse around it once
##
## The stamp eases between the two (it widens for the moon, so the Top HUD's centre row glides),
## sizes itself to its text and emits hover_changed so the Top HUD can show the night's tooltip.

signal hover_changed(hovered: bool)

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const Icons = preload("res://src/ui/hanafuda/hanafuda_icons.gd")
const TEXT: Color = Color("fbefd9")
## Moonlit title ink: a cooler silver-cream.
const MOON_TEXT: Color = Color("f4f0e6")
## Luminous midnight-indigo lacquer (a lift of Style.MIDNIGHT so it reads lit, not black).
const MOON_FILL: Color = Color("2a2864")
const MOON_RIM: Color = Color("e9d6a0")
const HALO: Color = Color("ffd98a")
## Stamp height; the control adds 2 px above and below for the drop shadow, so the stamp sits
## centred in its rect like the charms' tags.
const HEIGHT: float = 24.0
const FONT_SIZE: int = 15
## Side padding of the title (the Dusk stamp is title + 2 * PAD wide).
const PAD: float = 11.0
## Full Moon emblem radius (Icons.full_moon draws 5 u), its left margin and the gap before the title.
const MOON_R: float = 5.6
const MOON_LEFT: float = 7.5
const MOON_GAP: float = 4.5
const FLIP_TIME: float = 0.5
const BLOOM_TIME: float = 1.6

var night: int = 1:
	set(v):
		night = v
		_resize()

var _midnight: bool = false
## 0 = Dusk stamp, 1 = moonlit Midnight plaque; eases toward _midnight.
var _flip: float = 0.0
## Seconds since Midnight struck (drives the halo pulse); < 0 = idle.
var _bloom_t: float = -1.0
var _hover: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	set_process(false)
	_resize()


## Dusk or Midnight. `animate` eases the flip; false snaps (a new night) and stops any pulse.
func set_midnight(on: bool, animate: bool = true) -> void:
	_midnight = on
	if animate:
		set_process(true)
		return
	_flip = 1.0 if on else 0.0
	_bloom_t = -1.0
	set_process(false)
	_resize()


## Midnight struck: turn moonlit and pulse the halo once.
func strike_midnight() -> void:
	_midnight = true
	_bloom_t = 0.0
	set_process(true)


func is_midnight() -> bool:
	return _midnight


func is_blooming() -> bool:
	return _bloom_t >= 0.0


## Width of the settled stamp in the given state (tests, layout checks).
func width_for(midnight: bool) -> float:
	return ceilf(_title_width() + PAD * 2.0 + (_moon_slot() if midnight else 0.0))


func _on_hover(on: bool) -> void:
	_hover = 1.0 if on else 0.0
	hover_changed.emit(on)
	queue_redraw()


func _process(delta: float) -> void:
	_flip = move_toward(_flip, 1.0 if _midnight else 0.0, delta / FLIP_TIME)
	if _bloom_t >= 0.0:
		_bloom_t += delta
		if _bloom_t > BLOOM_TIME:
			_bloom_t = -1.0
	_resize()
	if _flip == (1.0 if _midnight else 0.0) and _bloom_t < 0.0:
		set_process(false)


func _text() -> String:
	return "Night %d" % night


func _title_width() -> float:
	return Style.text_width("title", _text(), FONT_SIZE)


## Extra width the Full Moon emblem takes left of the title.
func _moon_slot() -> float:
	return MOON_LEFT + MOON_R * 2.0 + MOON_GAP - PAD


func _eased() -> float:
	return smoothstep(0.0, 1.0, _flip)


func _resize() -> void:
	var target := Vector2(ceilf(_title_width() + PAD * 2.0 + _moon_slot() * _eased()), HEIGHT + 4.0)
	if custom_minimum_size != target:
		custom_minimum_size = target
		size = target
	queue_redraw()


func _bloom() -> float:
	## 0..1 swell right after Midnight, easing out.
	if _bloom_t < 0.0:
		return 0.0
	var k := _bloom_t / BLOOM_TIME
	return sin(minf(k * 3.0, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.3, 1.0, k))


func _draw() -> void:
	var e := _eased()
	var bloom := _bloom()
	var r := Rect2(0.0, 2.0, size.x, HEIGHT)
	if e > 0.0:
		# Warm moonlit halo hugging the plaque: faint at rest, a soft pulse when Midnight strikes.
		for i in 7:
			var grow := 1.0 + i * 1.0 + bloom * (1.5 + i * 0.9)
			var a := (0.028 + bloom * 0.06) * (1.0 - i / 7.5) * e
			draw_colored_polygon(Style.chamfer_points(r.grow(grow), 3.5 + grow), Color(HALO, a))
	var shadow := Style.chamfer_points(Rect2(r.position + Vector2(0.0, 2.0), r.size), 3.5)
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.35))
	var fill := Style.CINNABAR.lerp(MOON_FILL, e)
	var hair := Color(TEXT, 0.55).lerp(Color(MOON_RIM, 0.95), e).lerp(Color(1.0, 0.97, 0.88, 1.0), _hover * 0.45)
	Style.draw_cartouche(self, r, 3.5, fill, Style.SUMI, hair, 1.6, 0.9, 2.6)
	if e > 0.0:
		# A faint silver sheen across the upper half, so the indigo reads lacquered and moonlit.
		var sheen := Rect2(r.position + Vector2(3.0, 3.2), Vector2(r.size.x - 6.0, r.size.y * 0.34))
		draw_colored_polygon(Style.chamfer_points(sheen, 1.5), Color(0.75, 0.78, 1.0, 0.07 * e))
		_draw_moon(r, e, bloom)
	var title_x := PAD + _moon_slot() * e + _title_width() * 0.5
	Style.draw_centered(self, "title", _text(), Vector2(title_x, r.get_center().y - 0.5), FONT_SIZE,
			TEXT.lerp(MOON_TEXT, e))


func _draw_moon(r: Rect2, e: float, bloom: float) -> void:
	var c := Vector2(MOON_LEFT + MOON_R, r.get_center().y)
	# The emblem rises into place: it grows from a small disc as the plaque turns indigo.
	var u := MOON_R / 5.0 * lerpf(0.55, 1.0, e) * (1.0 + bloom * 0.06)
	draw_circle(c, 5.0 * u + 2.2 + bloom * 1.5, Color(HALO, (0.2 + bloom * 0.25) * e), true, -1.0, true)
	Icons.full_moon(self, c, u, e, 0.35 + bloom * 0.65)
	if bloom > 0.01:
		draw_circle(c, 5.0 * u + 2.5 + bloom * 4.0, Color(1.0, 0.92, 0.7, 0.5 * bloom), false, 1.2, true)

extends Control
## Right hand anchor: a hanging bronze festival gong that ends the turn (custom-drawn).
##
## Dark lacquered wooden stand with an upturned top beam, rope hangers and a hammered bronze
## disc carrying one crisp Fraunces word, "End". The turn state reads with zero text
## (Hearthstone-style), see docs/art-direction.md, "End gong":
##   PLAYABLE    a card can still be played (a play left, or a play that uses none): calm,
##               muted aged bronze that recedes while the player thinks; tiny glowing brass
##               pips on the top beam when more than one play is left (bonus plays)
##   DONE        nothing left to play: warm lantern-gold / vermilion rim glow with a gentle
##               breathing pulse ("strike the gong!")
##   RESOLVING   the market is resolving (not the player's action): dim, desaturated, and the
##               disc sways gently on its ropes
## Hover warms a lantern halo behind the disc; a click swings it and sends ripple rings out.
## The gong always emits `pressed`; the game decides whether the turn may end.
## `face_text` is the word on the disc ("End" in the Night): it shrinks to fit the disc and
## breaks onto one line per word when it is too wide. The Hub's Next Night gong leaves its face
## blank, stays lit and breathing, and names itself with `hover_label`: a small lacquer tag
## that fades in above the stand while the gong is hovered.

signal pressed

enum State { PLAYABLE, DONE, RESOLVING }

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const WOOD: Color = Color("3b2419")
const WOOD_LIGHT: Color = Color("6a4128")
const ROPE: Color = Color("cfa66a")
const BRONZE_DARK: Color = Color("6e4420")
const BRONZE: Color = Color("b47b34")
const BRONZE_LIGHT: Color = Color("e7b866")
const LANTERN_GOLD: Color = Color("ffc764")
const VERMILION: Color = Color("e0472e")
const BRASS_PIP: Color = Color("f3cf7a")
const TEXT_INK: Color = Color("2a170b")
const DISC_R: float = 47.0
const PIVOT_Y: float = 34.0
const DISC_Y: float = 88.0
const MAX_PIPS: int = 5
## Tone per state: [desaturate, darken]. Playable recedes a little; resolving dims hard.
const TONE: Dictionary = {
	State.PLAYABLE: Vector2(0.34, 0.18),
	State.DONE: Vector2(0.0, 0.0),
	State.RESOLVING: Vector2(0.62, 0.38),
}
const BLEND_RATE: float = 7.0
const BREATH_SPEED: float = 2.6
const SWAY_SPEED: float = 1.5
const SWAY_ANGLE: float = 0.04
const FACE_SIZE: int = 22
const FACE_MIN: int = 13
## Widest a face line may be (inside the disc's inner ring).
const FACE_MAX_W: float = 72.0

## The word(s) on the disc.
var face_text: String = "End":
	set(value):
		face_text = value
		queue_redraw()
## Shown on a tag above the stand while hovered ("" = none).
var hover_label: String = "":
	set(value):
		hover_label = value
		queue_redraw()
## Read-only: set through set_turn_state().
var plays_left: int = 1
var can_act: bool = true
var state: State = State.PLAYABLE
var hover: float = 0.0:
	set(value):
		if not is_equal_approx(hover, value):
			hover = value
			queue_redraw()
## Seconds since the last strike (drives the swing and ripples); < 0 = idle.
var strike_t: float = -1.0

## Eased presentation values (approach the state's targets every frame).
var _tone: Vector2 = TONE[State.PLAYABLE]
var _glow: float = 0.0
var _sway: float = 0.0
## Free-running clock for the breathing pulse and the sway.
var _clock: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(172.0, 176.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void: create_tween().tween_property(self, "hover", 1.0, 0.15))
	mouse_exited.connect(func() -> void: create_tween().tween_property(self, "hover", 0.0, 0.2))
	_update_processing()


## plays: plays the player has left this turn (the pips); playable: whether a card can still
## be played (GameSession.has_playable_card); acting: whether it's the player's action phase.
func set_turn_state(plays: int, playable: bool, acting: bool) -> void:
	plays_left = maxi(plays, 0)
	can_act = acting
	state = state_for(playable, can_act)
	_update_processing()
	queue_redraw()


static func state_for(playable: bool, acting: bool) -> State:
	if not acting:
		return State.RESOLVING
	return State.PLAYABLE if playable else State.DONE


## Brass pips on the top beam: one per play, only when bonus plays are up (> 1 play left).
func pip_count() -> int:
	return mini(plays_left, MAX_PIPS) if state == State.PLAYABLE and plays_left > 1 else 0


## Jump every eased value to its state's target (deterministic screenshots).
func snap() -> void:
	_tone = TONE[state]
	_glow = 1.0 if state == State.DONE else 0.0
	_sway = 1.0 if state == State.RESOLVING else 0.0
	_update_processing()
	queue_redraw()


## Fixes the pulse / sway clock (reproducible screenshots; pair with set_process(false)).
func set_clock(seconds: float) -> void:
	_clock = seconds
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	var k := 1.0 - exp(-delta * BLEND_RATE)
	_tone = _tone.lerp(TONE[state], k)
	_glow = lerpf(_glow, 1.0 if state == State.DONE else 0.0, k)
	_sway = lerpf(_sway, 1.0 if state == State.RESOLVING else 0.0, k)
	if strike_t >= 0.0:
		strike_t += delta
		if strike_t > 1.6:
			strike_t = -1.0
	queue_redraw()
	_update_processing()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		if state != State.RESOLVING:
			strike_t = 0.0
			_update_processing()
		pressed.emit()
		accept_event()


## Redraw every frame only while something moves: the pulse, the sway, a strike or a blend.
func _update_processing() -> void:
	var settled := _tone.is_equal_approx(TONE[state]) \
		and is_equal_approx(_glow, 1.0 if state == State.DONE else 0.0) \
		and is_equal_approx(_sway, 1.0 if state == State.RESOLVING else 0.0)
	set_process(state != State.PLAYABLE or strike_t >= 0.0 or not settled)


func _draw() -> void:
	var cx := size.x * 0.5
	var disc_c := Vector2(cx, DISC_Y)
	draw_set_transform(Vector2(cx, size.y - 8.0), 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 74.0, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var breath := 0.5 + 0.5 * sin(_clock * BREATH_SPEED)
	_draw_lantern_glow(disc_c, breath)
	_draw_stand(cx)
	_draw_pips(cx)
	if hover > 0.01:
		for i in 8:
			draw_circle(disc_c, DISC_R + 4.0 + i * 3.0, Color(1.0, 0.7, 0.35, 0.05 * hover), true, -1.0, true)
	var swing := sin(_clock * SWAY_SPEED) * SWAY_ANGLE * _sway
	if strike_t >= 0.0:
		swing += sin(strike_t * 11.0) * exp(-strike_t * 3.0) * 0.07
	var pivot := Vector2(cx, PIVOT_Y)
	draw_set_transform(pivot, swing, Vector2.ONE)
	_draw_ropes(disc_c - pivot)
	_draw_disc(disc_c - pivot, breath)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if strike_t >= 0.0:
		for i in 3:
			var k := clampf(strike_t * 1.4 - i * 0.22, 0.0, 1.0)
			if k > 0.0 and k < 1.0:
				draw_circle(disc_c, DISC_R + k * 40.0, Color(1.0, 0.82, 0.5, (1.0 - k) * 0.6), false, 2.0, true)
	_draw_hover_label(cx)


## The hover tag above the stand's beam: dark lacquer, bronze hairline, the label in Fraunces.
func _draw_hover_label(cx: float) -> void:
	if hover_label.is_empty() or hover <= 0.01:
		return
	var font_size := 17
	var w := Style.text_width("display", hover_label, font_size) + 26.0
	var tag := Rect2(cx - w * 0.5, -30.0, w, 28.0)
	var a := hover
	draw_colored_polygon(Style.chamfer_points(Rect2(tag.position + Vector2(0.0, 2.0), tag.size), 4.0),
			Color(0.0, 0.0, 0.0, 0.3 * a))
	Style.draw_cartouche(self, tag, 4.0, Color(0.098, 0.071, 0.094, 0.92 * a), Color(Style.SUMI, a),
			Color(Style.ANTIQUE_BRONZE, a), 1.5, 1.0, 2.6)
	Style.draw_centered(self, "display", hover_label, tag.get_center(), font_size, Color(Style.CHAMPAGNE, a))


## Applies the state's tone (desaturate, then darken) to a palette colour.
func _toned(col: Color) -> Color:
	var grey := col.get_luminance()
	var out := col.lerp(Color(grey, grey, grey, col.a), _tone.x)
	return out.darkened(_tone.y)


## DONE: a warm lantern halo blooms behind the disc and breathes.
func _draw_lantern_glow(disc_c: Vector2, breath: float) -> void:
	if _glow < 0.01:
		return
	var strength := _glow * (0.7 + 0.3 * breath)
	for i in 10:
		var r := DISC_R + 2.0 + i * 3.4 + breath * 3.0
		var col := LANTERN_GOLD.lerp(VERMILION, float(i) / 12.0)
		draw_circle(disc_c, r, Color(col, 0.095 * strength * (1.0 - i / 11.0)), true, -1.0, true)


func _draw_stand(cx: float) -> void:
	var wood := _toned(WOOD)
	var wood_light := _toned(WOOD_LIGHT)
	for side: float in [-1.0, 1.0]:
		var x := cx + side * 70.0
		draw_rect(Rect2(x - 4.0, 22.0, 8.0, 136.0), wood)
		draw_line(Vector2(x - side * 2.5, 24.0), Vector2(x - side * 2.5, 156.0), wood_light, 1.0, true)
		draw_rect(Rect2(x - 9.0, 154.0, 18.0, 6.0), wood)
	var beam := PackedVector2Array([Vector2(cx - 84.0, 12.0), Vector2(cx - 74.0, 17.0), Vector2(cx + 74.0, 17.0),
			Vector2(cx + 84.0, 12.0), Vector2(cx + 80.0, 24.0), Vector2(cx - 80.0, 24.0)])
	draw_colored_polygon(beam, wood)
	var edge := beam.duplicate()
	edge.append(beam[0])
	draw_polyline(edge, Color(0.06, 0.03, 0.03), 1.0, true)
	draw_line(Vector2(cx - 74.0, 18.5), Vector2(cx + 74.0, 18.5), wood_light, 1.0, true)
	draw_rect(Rect2(cx - 74.0, 30.0, 148.0, 5.0), wood)
	draw_rect(Rect2(cx - 9.0, 24.0, 18.0, 6.0), _toned(Style.CINNABAR))


## Bonus plays: tiny glowing brass studs along the top beam, centred.
func _draw_pips(cx: float) -> void:
	var count := pip_count()
	if count == 0:
		return
	var spacing := 13.0
	var x0 := cx - spacing * (count - 1) * 0.5
	for i in count:
		var p := Vector2(x0 + i * spacing, 19.5)
		for g in 3:
			draw_circle(p, 3.6 + g * 2.0, Color(BRASS_PIP, 0.18 - g * 0.05), true, -1.0, true)
		draw_circle(p, 3.2, BRASS_PIP, true, -1.0, true)
		draw_circle(p + Vector2(-0.9, -1.0), 1.2, Color(1.0, 0.97, 0.85), true, -1.0, true)
		draw_circle(p, 3.2, Color(0.12, 0.06, 0.03, 0.95), false, 1.0, true)


func _draw_ropes(c: Vector2) -> void:
	var rope := _toned(ROPE)
	for side: float in [-1.0, 1.0]:
		var top := Vector2(side * 24.0, 1.0)
		var rim := c + Vector2(side * sin(0.6), -cos(0.6)) * DISC_R
		draw_line(top, rim, rope, 1.6, true)
		draw_circle(rim, 2.2, rope, true, -1.0, true)


func _draw_disc(c: Vector2, breath: float) -> void:
	var warm := _glow * (0.12 + 0.1 * breath)
	var steps := 18
	for i in steps:
		var k := float(i) / float(steps - 1)
		var r := lerpf(DISC_R, 3.0, k)
		var col := BRONZE_DARK.lerp(BRONZE, smoothstep(0.0, 0.25, k)).lerp(BRONZE_LIGHT, smoothstep(0.45, 1.0, k) * 0.7)
		col = _toned(col).lerp(Color(1.0, 0.86, 0.55), hover * 0.08 + warm)
		draw_circle(c + Vector2(-7.0, -8.0) * k, r, col, true, -1.0, true)
	draw_circle(c, DISC_R, Color(0.1, 0.05, 0.02, 0.95), false, 1.6, true)
	draw_circle(c, DISC_R - 5.0, Color(0.35, 0.2, 0.08, 0.7), false, 1.0, true)
	draw_circle(c, DISC_R - 6.4, Color(1.0, 0.86, 0.6, 0.35 * (1.0 - _tone.y)), false, 0.8, true)
	for i in 7:
		var a := 0.4 + i * 0.83
		var p := c + Vector2(cos(a), sin(a)) * (18.0 + (i % 3) * 7.0)
		draw_arc(p, 4.5, a + 1.0, a + 2.6, 8, Color(1.0, 0.9, 0.7, 0.18 * (1.0 - _tone.y)), 1.0, true)
	draw_arc(c, 31.0, PI * 1.12, PI * 1.88, 24, Color(1.0, 0.92, 0.72, 0.5 * (1.0 - _tone.y)), 1.2, true)
	draw_arc(c, 31.0, PI * 0.12, PI * 0.88, 24, Color(0.3, 0.16, 0.06, 0.55), 1.2, true)
	_draw_rim_glow(c, breath)
	_draw_face(c + Vector2(0.0, -1.0))


## face_text in crisp Fraunces: one line when it fits, else one line per word, shrunk to fit.
func _draw_face(c: Vector2) -> void:
	var lines: PackedStringArray = [face_text]
	if Style.text_width("display", face_text, FACE_SIZE) > FACE_MAX_W and face_text.contains(" "):
		lines = face_text.split(" ", false)
	var font_size := FACE_SIZE
	for line in lines:
		var w := Style.text_width("display", line, font_size)
		if w > FACE_MAX_W:
			font_size = maxi(FACE_MIN, floori(font_size * FACE_MAX_W / w))
	var line_h := font_size * 1.05
	var top := c.y - (lines.size() - 1) * line_h * 0.5
	for i in lines.size():
		Style.draw_centered(self, "display", lines[i], Vector2(c.x, top + i * line_h), font_size, _toned(TEXT_INK))


## DONE: a lantern-gold rim with a vermilion edge, breathing with the halo.
func _draw_rim_glow(c: Vector2, breath: float) -> void:
	if _glow < 0.01:
		return
	var a := _glow * (0.65 + 0.35 * breath)
	draw_circle(c, DISC_R + 2.2, Color(VERMILION, 0.75 * a), false, 2.4, true)
	draw_circle(c, DISC_R - 0.6, Color(LANTERN_GOLD, 0.95 * a), false, 2.2, true)
	draw_circle(c, DISC_R - 3.4, Color(1.0, 0.93, 0.7, 0.35 * a), false, 1.2, true)

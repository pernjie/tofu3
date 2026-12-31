class_name KosatsuBoard
extends Control

## The Hub's kōsatsu: an Edo wooden notice board on two posts under a small gabled roof, with a
## washi paper notice pinned to it announcing the act's boss: an ink portrait (BossInkPortrait),
## the boss's name and its notice wording (BossNotice.notice_text, data-driven per boss).
##
## Posted only on Nights before the boss's Night (BossNotice.is_shown); on its Night the boss
## stands at the end of the Guests lineup instead, so the board is taken down (hidden). Hovering
## lifts the paper a touch; clicking it emits `pressed` (the Hub opens the boss's info panel).
## Drawn entirely in code at its own size (BOARD_SIZE), crisp under canvas_items stretch.

signal pressed

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const BOARD_SIZE: Vector2 = Vector2(214.0, 292.0)
const ROOF: Color = Color("2c2a40")
const ROOF_LINE: Color = Color("4c4866")
const ROOF_RIDGE: Color = Color("1c1a2a")
const POST: Color = Color("5c4232")
const POST_DARK: Color = Color("3a2a22")
const PANEL: Color = Color("6e4f39")
const PANEL_LINE: Color = Color("553b2b")
const STONE: Color = Color("5a5668")
const PAPER: Color = Color("f3e6cc")
const PAPER_EDGE: Color = Color("dccaa6")
const PAPER_INK: Color = Color("241b25")
const PAPER_INK_SOFT: Color = Color("4a3a3c")
const SEAL: Color = Color("b8392a")
const KICKER: Color = Color("a8301f")
const NAME_SIZE: int = 18
const TEXT_SIZE: int = 12
## The wording keeps to three lines above the seal (the font steps down for long notices).
const TEXT_LINES: int = 3
const TEXT_LINE_H: float = 13.0
const FIBRES: int = 40
## The paper's rect on the board and its slight tilt.
const PAPER_RECT: Rect2 = Rect2(36.0, 48.0, 142.0, 176.0)
const PAPER_TILT: float = -0.022

var _boss: GuestDefinition = null
var _boss_night: int = 0
var _text: String = ""
var _hover: float = 0.0


func _init() -> void:
	name = "KosatsuBoard"
	custom_minimum_size = BOARD_SIZE
	size = BOARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	visible = false
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))


func _ready() -> void:
	tooltip_text = tr("UI_BOSS_NOTICE_HINT")


## The act's boss, its Night and the Night coming next: posted only before the boss's Night.
func set_notice(boss: GuestDefinition, boss_night: int, night: int) -> void:
	_boss = boss
	_boss_night = boss_night
	_text = BossNotice.notice_text(boss, boss_night)
	visible = BossNotice.is_shown(boss, night, boss_night)
	queue_redraw()


func get_boss() -> GuestDefinition:
	return _boss


func get_boss_night() -> int:
	return _boss_night


func get_notice_text() -> String:
	return _text


## True while the notice is up.
func is_posted() -> bool:
	return visible


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


func _on_hover(on: bool) -> void:
	_hover = 1.0 if on else 0.0
	queue_redraw()


# =============================================================================
# Drawing
# =============================================================================

func _draw() -> void:
	if _boss == null:
		return
	var w := BOARD_SIZE.x
	var h := BOARD_SIZE.y
	# ground shadow, footing stones and posts
	draw_colored_polygon(_ellipse(Vector2(w * 0.5, h - 6.0), Vector2(w * 0.46, 7.0)), Color(0.0, 0.0, 0.0, 0.28))
	for x: float in [16.0, w - 36.0]:
		draw_rect(Rect2(x - 3.0, h - 16.0, 26.0, 12.0), STONE)
		draw_rect(Rect2(x, 30.0, 20.0, h - 44.0), POST)
		draw_rect(Rect2(x + 14.0, 30.0, 6.0, h - 44.0), POST_DARK)
		draw_line(Vector2(x + 6.0, 50.0), Vector2(x + 6.0, h - 30.0), Color(POST_DARK, 0.5), 1.0, true)
	# board panel and the lower tie beam
	var panel := Rect2(30.0, 42.0, w - 60.0, 184.0)
	draw_rect(panel.grow(2.0), POST_DARK)
	draw_rect(panel, PANEL)
	for i in range(1, 6):
		var y := panel.position.y + panel.size.y * float(i) / 6.0
		draw_line(Vector2(panel.position.x, y), Vector2(panel.end.x, y), PANEL_LINE, 1.2, true)
	draw_rect(Rect2(24.0, 236.0, w - 48.0, 10.0), POST_DARK)
	draw_rect(Rect2(24.0, 236.0, w - 48.0, 3.0), POST)
	_draw_roof(w)
	_draw_paper()


func _draw_roof(w: float) -> void:
	var roof := PackedVector2Array([Vector2(0.0, 27.0), Vector2(8.0, 38.0), Vector2(w - 8.0, 38.0), Vector2(w, 27.0),
			Vector2(w - 30.0, 9.0), Vector2(30.0, 9.0)])
	draw_colored_polygon(PackedVector2Array([Vector2(4.0, 32.0), Vector2(10.0, 42.0), Vector2(w - 10.0, 42.0),
			Vector2(w - 4.0, 32.0)]), Color(0.0, 0.0, 0.0, 0.25))
	draw_colored_polygon(roof, ROOF)
	for i in range(1, 14):
		var t := float(i) / 14.0
		draw_line(Vector2(lerpf(30.0, w - 30.0, t), 10.0), Vector2(lerpf(8.0, w - 8.0, t), 37.0), ROOF_LINE, 1.0, true)
	var loop := roof.duplicate()
	loop.append(roof[0])
	draw_polyline(loop, ROOF_RIDGE, 1.5, true)
	draw_rect(Rect2(24.0, 3.0, w - 48.0, 8.0), ROOF_RIDGE)
	draw_rect(Rect2(24.0, 3.0, w - 48.0, 2.0), ROOF_LINE)
	for x: float in [20.0, w - 28.0]:
		draw_rect(Rect2(x, 1.0, 8.0, 12.0), ROOF_RIDGE)


func _draw_paper() -> void:
	var lift := Vector2(0.0, -2.5 * _hover)
	var rect := PAPER_RECT
	var pivot := rect.get_center() + lift
	draw_set_transform(pivot, PAPER_TILT, Vector2.ONE)
	var local := Rect2(-rect.size * 0.5, rect.size)
	draw_rect(Rect2(local.position + Vector2(2.0, 3.0 + 2.0 * _hover), local.size), Color(0.0, 0.0, 0.0, 0.3))
	draw_rect(local, PAPER_EDGE)
	draw_rect(local.grow(-2.0), PAPER.lerp(Color.WHITE, 0.06 * _hover))
	var fibre := Color(0.45, 0.33, 0.2, 0.1)
	for i in FIBRES:
		var p := local.position + Vector2(_hash(i, 1) * local.size.x, _hash(i, 2) * local.size.y)
		draw_line(p, p + Vector2.from_angle(_hash(i, 3) * TAU) * (5.0 + 9.0 * _hash(i, 4)), fibre, 0.8, true)
	for x: float in [local.position.x + 9.0, local.end.x - 9.0]:
		draw_circle(Vector2(x, local.position.y + 8.0), 2.6, POST_DARK, true, -1.0, true)
	var top := local.position.y
	Style.draw_centered(self, "caps", tr("UI_BOSS_NOTICE_TITLE").to_upper(), Vector2(0.0, top + 13.0), 10, KICKER)
	draw_line(Vector2(-38.0, top + 22.0), Vector2(38.0, top + 22.0), Color(KICKER, 0.6), 1.0, true)
	BossInkPortrait.draw(self, Vector2(0.0, top + 64.0), 66.0, _boss.id, PAPER)
	var boss_name := _boss.get_display_name()
	var name_size := NAME_SIZE
	while name_size > 11 and Style.text_width("display", boss_name, name_size) > local.size.x - 16.0:
		name_size -= 1
	Style.draw_centered(self, "display", boss_name, Vector2(0.0, top + 108.0), name_size, PAPER_INK)
	var runs := [[_no_widow(_text), "body"]]
	var text_w := local.size.x - 26.0
	var text_size := TEXT_SIZE
	var lines := Style.wrap_runs(runs, text_w, text_size).size()
	while text_size > 9 and lines > TEXT_LINES:
		text_size -= 1
		lines = Style.wrap_runs(runs, text_w, text_size).size()
	# first line centred just under the name; the block grows downward, clear of the seal row
	Style.draw_runs(self, runs, 0.0, top + 125.0 + float(lines - 1) * TEXT_LINE_H * 0.5, text_w, text_size,
			TEXT_LINE_H, PAPER_INK_SOFT)
	BossInkPortrait.draw_seal(self, Rect2(local.end - Vector2(21.0, 19.0), Vector2(14.0, 14.0)), SEAL, PAPER)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The text with its last two words glued (a no-break space), so a line never ends up holding
## just the Night number.
static func _no_widow(text: String) -> String:
	var cut := text.rfind(" ")
	return text if cut <= 0 else text.substr(0, cut) + "\u00a0" + text.substr(cut + 1)


static func _ellipse(c: Vector2, radii: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return pts


static func _hash(i: int, salt: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)

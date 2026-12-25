extends Control
## Slay the Spire-style keyword stack shown beside a hovered hanafuda card.
##
## Uniform dark-lacquer boxes (all the same width), each with 1 bold champagne-gold header and
## 1 plain warm-cream line, a crisp sumi edge and an antique-bronze hairline inner border with
## small chamfered corners (the cartouche language). The control sizes itself to fit every row
## on one line, so nothing ever clips; place_beside() keeps the whole stack on screen.

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const PAD: Vector2 = Vector2(12.0, 9.0)
const HEADER: float = 13.0
const LINE: float = 12.0
const ROW_GAP: float = 4.0
const BOX_GAP: float = 6.0
const MIN_W: float = 168.0
const CHAMFER: float = 3.5
const MARGIN: float = 10.0

## Multiplies every metric (hand = 1.0; the anatomy close-up uses a larger stack).
var ui_scale: float = 1.0

var _rows: Array = []
var _box_h: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## rows: [[header, line], ...]; resizes the control to the stack's exact bounds.
func set_rows(rows: Array) -> void:
	_rows = rows
	var k := ui_scale
	var w := MIN_W * k
	for row: Array in rows:
		w = maxf(w, Style.text_width("bold", row[0], roundi(HEADER * k)) + PAD.x * 2.0 * k)
		w = maxf(w, Style.text_width("body", row[1], roundi(LINE * k)) + PAD.x * 2.0 * k)
	_box_h = (PAD.y * 2.0 + HEADER * 0.72 + ROW_GAP + LINE * 0.72 + 6.0) * k
	var h := 0.0
	if not rows.is_empty():
		h = rows.size() * _box_h + (rows.size() - 1) * BOX_GAP * k
	size = Vector2(ceilf(w), ceilf(h))
	queue_redraw()


func rows() -> Array:
	return _rows


## Positions the stack beside `card_rect` (right side first, else left), top-aligned and
## clamped inside `bounds` with a margin.
func place_beside(card_rect: Rect2, bounds: Rect2) -> void:
	var gap := MARGIN * ui_scale
	var x := card_rect.end.x + gap
	if x + size.x > bounds.end.x - gap:
		x = card_rect.position.x - gap - size.x
	var y := clampf(card_rect.position.y, bounds.position.y + gap, bounds.end.y - gap - size.y)
	position = Vector2(roundf(x), roundf(y))


## Positions the stack centred under `card_rect`.
func place_below(card_rect: Rect2, bounds: Rect2) -> void:
	var gap := 14.0 * ui_scale
	var x := clampf(card_rect.get_center().x - size.x * 0.5, bounds.position.x + gap, bounds.end.x - gap - size.x)
	position = Vector2(roundf(x), roundf(card_rect.end.y + gap))


func _draw() -> void:
	var k := ui_scale
	var y := 0.0
	for row: Array in _rows:
		var rect := Rect2(0.0, y, size.x, _box_h)
		var shadow := Style.chamfer_points(Rect2(rect.position + Vector2(0.0, 2.0 * k), rect.size), CHAMFER * k)
		draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.3))
		Style.draw_cartouche(self, rect, CHAMFER * k, Style.TIP_FILL, Style.SUMI, Color(Style.ANTIQUE_BRONZE, 0.95),
				1.5 * k, 1.0 * k, 2.6 * k)
		var header_c := y + PAD.y * k + HEADER * 0.36 * k + 1.0 * k
		var line_c := header_c + (HEADER * 0.36 + ROW_GAP + LINE * 0.36 + 4.0) * k
		draw_string(Style.font("bold"), Vector2(PAD.x * k, Style.cap_baseline(header_c, roundi(HEADER * k))), row[0],
				HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(HEADER * k), Style.CHAMPAGNE)
		draw_string(Style.font("body"), Vector2(PAD.x * k, Style.cap_baseline(line_c, roundi(LINE * k))), row[1],
				HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(LINE * k), Style.CREAM)
		y += _box_h + BOX_GAP * k

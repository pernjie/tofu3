extends Control
## "Card Anatomy Close-Up": a clean dark-sumi studio backdrop with the 5 representative cards
## (Product with charms, Service with "*", Relic, Spell, Spell with Instant.) side by side at
## 1:1 design scale (150 x 240), an annotated legend, and an enlarged inspect preview with its
## keyword stack centred below it. Hovering a row card switches the preview.
## Content is laid out on a 1280 x 720 frame centred in the view (wider screens add margin).

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const HanafudaCard = preload("res://src/ui/hanafuda/hanafuda_card.gd")
const HanafudaCards = preload("res://src/art_test/hanafuda_cards.gd")
const TooltipStack = preload("res://src/ui/hanafuda/hanafuda_tooltip_stack.gd")
const FRAME: Vector2 = Vector2(1280.0, 720.0)
const ROW_ORIGIN: Vector2 = Vector2(52.0, 166.0)
const ROW_CARD: Vector2 = Vector2(150.0, 240.0)
const ROW_STEP: float = 166.0
const PANEL: Rect2 = Rect2(900.0, 64.0, 352.0, 634.0)
const PREVIEW_W: float = 216.0
const BACKDROP: Color = Color("110d13")
const SPOT: Color = Color("2b2130")
const LEGEND: Array[Array] = [
	["Frames", ""],
	["Grid", "Art 55%  ·  Seam: lacquer cartouche, serif title, double rule  ·  Plate 35%"],
	["Plate", "Stalls: Need · Coin price · Stock / Capacity · Turns, then 1-2 plain lines"],
	["Surfaces", "Washi fibre grain  ·  lantern-lit edge warmth  ·  Relic asanoha  ·  Spell hanko"],
]
const SWATCHES: Array[Array] = [
	["stall", "Stall", "cinnabar rule, ivory plate"],
	["relic", "Relic", "bronze-gold rule, indigo plate"],
	["spell", "Spell", "wisteria rule, parchment plate"],
]

## Hand index of the card shown in the enlarged preview.
var preview_index: int = 0

var _row: Array = []
var _preview: HanafudaCard
var _tip: TooltipStack
var _spot: GradientTexture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_spot = GradientTexture2D.new()
	_spot.fill = GradientTexture2D.FILL_RADIAL
	_spot.fill_from = Vector2(0.5, 0.42)
	_spot.fill_to = Vector2(1.05, 0.95)
	var grad := Gradient.new()
	grad.set_color(0, SPOT)
	grad.set_color(1, Color(SPOT, 0.0))
	_spot.gradient = grad
	for i in HanafudaCards.ANATOMY.size():
		var card := HanafudaCard.new()
		card.name = "Row%d" % i
		add_child(card)
		card.setup(HanafudaCards.HAND[HanafudaCards.ANATOMY[i]], 2.0 + i * 1.618)
		_row.append(card)
	_preview = HanafudaCard.new()
	_preview.name = "Preview"
	add_child(_preview)
	_tip = TooltipStack.new()
	_tip.name = "PreviewStack"
	add_child(_tip)
	resized.connect(_layout)
	select(preview_index)


func select(hand_index: int) -> void:
	preview_index = clampi(hand_index, 0, HanafudaCards.HAND.size() - 1)
	if _preview == null:
		return
	_preview.setup(HanafudaCards.HAND[preview_index], 0.77)
	_tip.set_rows(HanafudaCards.tooltip_rows(HanafudaCards.HAND[preview_index]))
	_layout()


func _origin() -> Vector2:
	return ((size - FRAME) * 0.5).floor()


func _layout() -> void:
	var o := _origin()
	for i in _row.size():
		var card: Control = _row[i]
		card.position = o + ROW_ORIGIN + Vector2(i * ROW_STEP, 0.0)
		card.size = ROW_CARD
		(card as HanafudaCard).glow = 1.0 if HanafudaCards.ANATOMY[i] == preview_index else 0.0
	var pw := PREVIEW_W
	_preview.size = Vector2(pw, pw * 1.6)
	_preview.position = o + Vector2(PANEL.position.x + (PANEL.size.x - pw) * 0.5, PANEL.position.y + 28.0)
	_preview.lift = 1.0
	_tip.place_below(Rect2(_preview.position, _preview.size), Rect2(o + PANEL.position, PANEL.size))
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var p := get_local_mouse_position()
		for i in _row.size():
			var card: Control = _row[i]
			if Rect2(card.position, card.size).has_point(p) and HanafudaCards.ANATOMY[i] != preview_index:
				select(HanafudaCards.ANATOMY[i])
				return


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)
	draw_texture_rect(_spot, Rect2(Vector2.ZERO, size), false)
	var o := _origin()
	draw_string(Style.font("display"), o + Vector2(52.0, 58.0), "Card Anatomy Close-Up", HORIZONTAL_ALIGNMENT_LEFT, -1,
			26, Style.CHAMPAGNE)
	draw_string(Style.font("body"), o + Vector2(53.0, 84.0),
			"Tall Hanafuda  ·  5:8  ·  fixed 3-zone grid  ·  hover a card to inspect it", HORIZONTAL_ALIGNMENT_LEFT, -1,
			14, Color(Style.CREAM, 0.62))
	_draw_zone_guides(o)
	_draw_captions(o)
	_draw_panel(o)
	_draw_legend(o + Vector2(52.0, 522.0))


## Faint dashed guides through the row at the zone seams: identical Y on every card.
func _draw_zone_guides(o: Vector2) -> void:
	var x0 := o.x + ROW_ORIGIN.x - 14.0
	var x1 := o.x + ROW_ORIGIN.x + (_row.size() - 1) * ROW_STEP + ROW_CARD.x + 14.0
	for y_unit: float in [Style.ART_BOTTOM, Style.RULE_Y + 1.2]:
		var y := o.y + ROW_ORIGIN.y + y_unit * ROW_CARD.y / Style.DESIGN_H
		var x := x0
		while x < x1:
			draw_line(Vector2(x, y), Vector2(minf(x + 5.0, x1), y), Color(Style.BRONZE_GOLD, 0.28), 1.0)
			x += 9.0


func _draw_captions(o: Vector2) -> void:
	for i in _row.size():
		var cx := o.x + ROW_ORIGIN.x + i * ROW_STEP + ROW_CARD.x * 0.5
		var y := o.y + ROW_ORIGIN.y + ROW_CARD.y + 26.0
		var on := HanafudaCards.ANATOMY[i] == preview_index
		Style.draw_centered(self, "body", HanafudaCards.ANATOMY_CAPTIONS[i], Vector2(cx, y), 14,
				Style.CHAMPAGNE if on else Color(Style.CREAM, 0.7))
		if on:
			draw_line(Vector2(cx - 18.0, y + 14.0), Vector2(cx + 18.0, y + 14.0), Color(Style.BRONZE_GOLD, 0.9), 1.5, true)


func _draw_panel(o: Vector2) -> void:
	var r := Rect2(o + PANEL.position, PANEL.size)
	var pts := Style.chamfer_points(r, 6.0)
	draw_colored_polygon(pts, Color(0.0, 0.0, 0.0, 0.22))
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, Color(Style.BRONZE_GOLD, 0.22), 1.0, true)
	Style.draw_centered(self, "caps", "INSPECT  ·  HOVER PREVIEW", Vector2(r.get_center().x, r.position.y + 14.0), 9,
			Color(Style.BRONZE_GOLD, 0.7))


func _draw_legend(at: Vector2) -> void:
	var y := at.y
	for row: Array in LEGEND:
		draw_string(Style.font("caps"), Vector2(at.x, Style.cap_baseline(y, 10)), (row[0] as String).to_upper(),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(Style.BRONZE_GOLD, 0.85))
		if row[0] == "Frames":
			_draw_swatches(Vector2(at.x + 84.0, y))
		else:
			draw_string(Style.font("body"), Vector2(at.x + 84.0, Style.cap_baseline(y, 14)), row[1],
					HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Style.CREAM, 0.72))
		y += 42.0


func _draw_swatches(at: Vector2) -> void:
	var x := at.x
	for sw: Array in SWATCHES:
		var frame := Style.frame_for(sw[0])
		var r := Rect2(Vector2(x, at.y - 13.0), Vector2(17.0, 26.0))
		draw_rect(r, Style.SUMI)
		draw_rect(r.grow(-3.0), frame["rule"])
		draw_rect(r.grow(-4.2), frame["plate"])
		draw_string(Style.font("bold"), Vector2(x + 26.0, Style.cap_baseline(at.y, 14)), sw[1], HORIZONTAL_ALIGNMENT_LEFT,
				-1, 14, Style.CHAMPAGNE)
		var lw := Style.text_width("bold", sw[1], 14) + 6.0
		draw_string(Style.font("body"), Vector2(x + 26.0 + lw, Style.cap_baseline(at.y, 13)), sw[2],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(Style.CREAM, 0.68))
		x += 26.0 + lw + Style.text_width("body", sw[2], 13) + 26.0

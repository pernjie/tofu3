extends Control
## One Tall Hanafuda card (5:8) on the locked fixed 3-zone grid (docs/art-direction.md):
##
##   Zone 1  Illustration  0-55%   blank handmade-paper art field + "2D ART" label; only the
##                                 top-right hanging lantern-tag charms (enhancements) overlay it
##   Zone 2  Seam                  chamfered lacquer type cartouche on the art edge, single-line
##                                 serif title banner, double-hairline woodblock rule
##   Zone 3  Info plate  ~35%      Stalls: fixed 4-slot stat row + 1-2 plain lines; Relics and
##                                 Spells: 1-2 plain lines centred in the same plate
##
## Layers: drop shadow / hover glow (this node's _draw), the lacquer + paper surface
## (ColorRect with assets/shaders/hanafuda_card.gdshader) and the ink layer (a child Control
## drawn by _draw_ink). Everything is laid out on the 150 x 240 design grid and scaled to
## `size`, so text is rasterised at the card's real on-screen size (crisp at every scale).
## Rotation pivots on the bottom centre (the hand fans around it).

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const Icons = preload("res://src/ui/hanafuda/hanafuda_icons.gd")
const CARD_SHADER: Shader = preload("res://assets/shaders/hanafuda_card.gdshader")
## Every stall reads plain "Stall"; Product vs Service is read from slot 3's icon (crate / guests).
const TYPE_LABELS: Dictionary = {
	"product": "Stall", "service": "Stall", "relic": "Relic", "spell": "Spell", "imp": "Imp",
}
const AMOUNT_ICONS: Dictionary = {"product": "stock", "service": "capacity"}
## Stat row slot values, left to right: Fulfillment, guest price (Fee), stock / capacity, turns.
const STAT_KEYS: Array[String] = ["fulfillment", "price", "amount", "turns"]
const TITLE_SIZE: float = 14.5
const TITLE_MIN: float = 9.0
const TITLE_MAX_W: float = 120.0
const TITLE_Y: float = 146.6
const BADGE_SIZE: Vector2 = Vector2(44.0, 12.5)
const BADGE_TEXT: float = 7.8
const STAT_Y: float = 171.0
const STAT_NUM: float = 13.5
const STALL_TEXT_Y: float = 203.5
const PLATE_TEXT_Y: float = 194.5
const BODY_SIZE: float = 10.25
const BODY_LINE: float = 12.0
const BODY_W: float = 120.0
const BODY_MIN: float = 7.5
## Body lines that fit under the stat row (stalls) / in the plate (relics, spells).
const STALL_TEXT_LINES: int = 3
const PLATE_TEXT_LINES: int = 4
## Nothing is drawn below this width (the first frame, before the owner lays the card out).
const MIN_DRAW_W: float = 24.0
const GLOW: Color = Color(1.0, 0.74, 0.38, 0.7)
const SOFT_LAYERS: int = 8
const CHARM_SCALE: float = 1.15
## Most charms hung along the card's top edge (a future relic may let a card hold more
## enhancements); the hover rows list every one.
const MAX_CHARMS: int = 5

## Card spec (see hanafuda_cards.gd).
var card: Dictionary = {}
## 0..1: deeper drop shadow while lifted (hover / drag).
var lift: float = 0.0:
	set(value):
		if not is_equal_approx(lift, value):
			lift = value
			queue_redraw()
## 0..1: warm lantern glow around the card (hovered / selected).
var glow: float = 0.0:
	set(value):
		if not is_equal_approx(glow, value):
			glow = value
			queue_redraw()

var _surface: ColorRect
var _ink: Control
var _material: ShaderMaterial
## Paper-grain seed (stable per card, so grain never jumps when the spec changes).
var card_seed: float = 0.0


func setup(spec: Dictionary, p_seed: float) -> void:
	card = spec
	card_seed = p_seed
	if _material:
		_apply_frame()
		_ink.queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = CARD_SHADER
	_surface = ColorRect.new()
	_surface.name = "Surface"
	_surface.material = _material
	_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_surface)
	_ink = Control.new()
	_ink.name = "Ink"
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ink.draw.connect(_draw_ink)
	add_child(_ink)
	resized.connect(_on_resized)
	_apply_frame()
	_on_resized()


func _on_resized() -> void:
	pivot_offset = Vector2(size.x * 0.5, size.y)
	if _material:
		_material.set_shader_parameter("card_size", size)
		_ink.queue_redraw()
	queue_redraw()


func _apply_frame() -> void:
	var frame := Style.frame_for(card.get("kind", "product"))
	_material.set_shader_parameter("rule_color", frame["rule"])
	_material.set_shader_parameter("plate_color", frame["plate"])
	_material.set_shader_parameter("art_color", frame["art"])
	_material.set_shader_parameter("wrap_color", Style.SUMI)
	_material.set_shader_parameter("kind", frame["kind"])
	_material.set_shader_parameter("seed", card_seed)
	_material.set_shader_parameter("wrap_w", Style.WRAP)
	_material.set_shader_parameter("hair_w", Style.HAIR)
	_material.set_shader_parameter("radius", Style.RADIUS)
	_material.set_shader_parameter("art_bottom", Style.ART_BOTTOM)
	_material.set_shader_parameter("banner_bottom", Style.BANNER_BOTTOM)


# ---------------------------------------------------------------- shadow / glow

func _draw() -> void:
	if size.x < MIN_DRAW_W:
		return
	var s := size.x / Style.DESIGN_W
	var rect := Rect2(Vector2.ZERO, size)
	var drop := Rect2(rect.position + Vector2(0.0, (4.0 + 8.0 * lift) * s), rect.size).grow(-3.0 * s)
	_soft_rect(drop, (7.0 + 10.0 * lift) * s, Color(0.02, 0.012, 0.04, 0.42 + 0.12 * lift), s)
	if glow > 0.01:
		_soft_rect(rect.grow(-1.0 * s), 12.0 * s, Color(GLOW, GLOW.a * glow), s)


## Soft falloff: SOFT_LAYERS stacked fills, each grown a little further, sum to `color`.
func _soft_rect(rect: Rect2, spread: float, color: Color, s: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color, color.a / SOFT_LAYERS)
	for i in SOFT_LAYERS:
		var grow := spread * float(i + 1) / SOFT_LAYERS
		box.set_corner_radius_all(roundi(Style.RADIUS * s + grow))
		draw_style_box(box, rect.grow(grow))


# ---------------------------------------------------------------- ink layer

func _draw_ink() -> void:
	if card.is_empty() or size.x < MIN_DRAW_W:
		return
	var s := size.x / Style.DESIGN_W
	var frame := Style.frame_for(card.get("kind", "product"))
	_draw_art_field(s, frame)
	_draw_seam(s, frame)
	if card.get("kind", "") in ["product", "service"]:
		_draw_stat_row(s, frame)
		_draw_text(s, frame, STALL_TEXT_Y, BODY_SIZE, STALL_TEXT_LINES)
	else:
		_draw_text(s, frame, PLATE_TEXT_Y, BODY_SIZE + 0.75, PLATE_TEXT_LINES)
	var bracket := Color(frame["rule"], 0.85)
	var bw := maxf(0.8 * s, 0.75)
	Style.draw_bracket(_ink, Vector2(13.0, 226.75) * s, Vector2(1.0, -1.0), 3.75 * s, bracket, bw)
	Style.draw_bracket(_ink, Vector2(137.0, 226.75) * s, Vector2(-1.0, -1.0), 3.75 * s, bracket, bw)


func _draw_art_field(s: float, frame: Dictionary) -> void:
	var label_col := Color(frame["title"], 0.26 if frame["kind"] == 1 else 0.3)
	Style.draw_centered(_ink, "caps", "2D ART", Vector2(75.0, 70.0) * s, roundi(7.5 * s), label_col)
	var tick := Color(label_col, label_col.a * 0.8)
	for side: float in [-1.0, 1.0]:
		var x := 75.0 + side * 22.0
		_ink.draw_line(Vector2(x, 70.0) * s, Vector2(x + side * 9.0, 70.0) * s, tick, maxf(0.6 * s, 0.6), true)
	var charms: Array = card.get("charms", [])
	for i in mini(charms.size(), MAX_CHARMS):
		Icons.charm(_ink, Vector2(129.5 - i * 14.5, Style.WRAP + Style.HAIR) * s, s * CHARM_SCALE, charms[i])


func _draw_seam(s: float, frame: Dictionary) -> void:
	# single-line title: shrink-to-fit, never wraps
	var title: String = card.get("name", "")
	var size_f := TITLE_SIZE * s
	var width := Style.text_width("title", title, roundi(size_f))
	if width > TITLE_MAX_W * s:
		size_f = maxf(size_f * TITLE_MAX_W * s / width, TITLE_MIN * s)
	Style.draw_centered(_ink, "title", title, Vector2(75.0, TITLE_Y) * s, roundi(size_f), frame["title"])
	# double-hairline woodblock rule with tiny diamond terminals
	var rule := Color(frame["title"], 0.5)
	_ink.draw_line(Vector2(17.0, Style.RULE_Y) * s, Vector2(133.0, Style.RULE_Y) * s, rule, maxf(0.9 * s, 0.8), true)
	_ink.draw_line(Vector2(21.0, Style.RULE_Y + 2.4) * s, Vector2(129.0, Style.RULE_Y + 2.4) * s, Color(rule, 0.34),
			maxf(0.55 * s, 0.5), true)
	for x: float in [14.0, 136.0]:
		var c := Vector2(x, Style.RULE_Y + 1.2) * s
		var r := 1.6 * s
		_ink.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r),
				c + Vector2(-r, 0)]), rule)
	# chamfered lacquer cartouche centred on the art / seam edge
	var badge := Rect2((Vector2(75.0, Style.ART_BOTTOM) - BADGE_SIZE * 0.5) * s, BADGE_SIZE * s)
	var edge: Color = Style.ANTIQUE_BRONZE if frame["kind"] == 1 else Style.SUMI
	Style.draw_cartouche(_ink, badge, 3.6 * s, frame["badge"], edge, frame["badge_hair"], maxf(1.1 * s, 1.0),
			maxf(0.7 * s, 0.6), 2.0 * s)
	Style.draw_centered(_ink, "caps", TYPE_LABELS.get(card.get("kind", ""), ""), badge.get_center() + Vector2(0, 0.2 * s),
			roundi(BADGE_TEXT * s), frame["badge_text"])


## Fixed 4 slots: [need + fulfillment] [coin + price] [stock / capacity] [turns].
func _draw_stat_row(s: float, frame: Dictionary) -> void:
	var inner_l := Style.WRAP + Style.HAIR
	var slot_w := (Style.DESIGN_W - 2.0 * inner_l) / 4.0
	var icons: Array[String] = [card.get("need", "food"), "coin", AMOUNT_ICONS.get(card.get("kind", ""), "stock"), "turns"]
	var values: Array[String] = []
	for key: String in STAT_KEYS:
		values.append(str(card.get(key, "")))
	var num_size := roundi(STAT_NUM * s)
	var sep := Color(frame["title"], 0.16)
	for i in 4:
		var cx := inner_l + slot_w * (i + 0.5)
		if i > 0:
			var x := (inner_l + slot_w * i) * s
			_ink.draw_line(Vector2(x, (STAT_Y - 6.0) * s), Vector2(x, (STAT_Y + 6.0) * s), sep, maxf(0.7 * s, 0.6), true)
		var text := values[i]
		var tw := Style.text_width("num", text, num_size) / s
		var pair := 12.6 + 2.6 + tw
		var icon_c := Vector2(cx - pair * 0.5 + 6.3, STAT_Y)
		Icons.draw_stat(_ink, icons[i], icon_c * s, s * 0.96, frame["plate"])
		var base := Vector2((cx - pair * 0.5 + 12.6 + 2.6) * s, Style.cap_baseline(STAT_Y * s, num_size))
		_ink.draw_string(Style.font("num"), base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, num_size, frame["title"])


func _draw_text(s: float, frame: Dictionary, center_y: float, body: float, max_lines: int) -> void:
	var runs: Array = []
	var bold: String = card.get("bold", "")
	if not bold.is_empty():
		runs.append([bold, "bold"])
	var text: String = card.get("text", "")
	if not text.is_empty():
		runs.append([text, "body"])
	if runs.is_empty():
		return
	# shrink-to-fit: long live descriptions step the body size down until they fit the plate
	var size_f := body
	while size_f > BODY_MIN and Style.wrap_runs(runs, BODY_W * s, roundi(size_f * s)).size() > max_lines:
		size_f -= 0.5
	Style.draw_runs(_ink, runs, 75.0 * s, center_y * s, BODY_W * s, roundi(size_f * s), BODY_LINE * s * size_f / BODY_SIZE,
			frame["body"])

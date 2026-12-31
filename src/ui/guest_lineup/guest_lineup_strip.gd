class_name GuestLineupStrip
extends Control

## The small 2D strip under one lineup guest (screen-projected from its spot on the dock by
## GuestLineupView): a chamfered dark-lacquer Hanafuda tag with its need pips (Food bowl / Joy
## star + values) and bronze Coins, a vermilion "Boss" seal on a boss, and a round washi "×N"
## badge when the entry stands for more than one guest. Mouse-transparent; it scales down as a
## whole (Control.scale about its top centre) when the row gets crowded.

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const HEIGHT: float = 30.0
const PAD: float = 9.0
const STAT_GAP: float = 9.0
const ICON_U: float = 1.0
const NUM_SIZE: int = 16
const FILL: Color = Color(0.098, 0.071, 0.094, 0.92)
const SEAL: Color = Color("b8392a")
const SEAL_INK: Color = Color("fbeee0")
const SEAL_SIZE: int = 11
const BADGE_R: float = 13.0
const BADGE_PAPER: Color = Color("f5e8ce")

var entry: GuestLineupEntry
## 0..1: hovered or inspected (the hairline warms to champagne).
var highlight: float = 0.0
var _row: Array = []
var _plaque_w: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_entry: GuestLineupEntry) -> void:
	entry = p_entry
	_row = GuestStatIcons.items(entry.guest if entry else null)
	_resize()


func get_count_text() -> String:
	return String(TranslationServer.translate("UI_GUEST_INFO_COUNT")).format({"count": entry.count}) \
			if entry and entry.count > 1 else ""


func has_boss_seal() -> bool:
	return entry != null and entry.is_boss


func set_highlight(value: float) -> void:
	if not is_equal_approx(value, highlight):
		highlight = value
		queue_redraw()


## Centres the strip's top edge on `anchor` (parent coordinates), on whole pixels.
func place_at(anchor: Vector2) -> void:
	pivot_offset = Vector2(_plaque_w * 0.5, 0.0)
	position = (anchor - pivot_offset).round()


## The plaque's natural width (before Control.scale), for crowding the row.
func get_plaque_width() -> float:
	return _plaque_w


func _seal_width() -> float:
	return Style.text_width("caps", _seal_text(), SEAL_SIZE) + 10.0


func _seal_text() -> String:
	return String(TranslationServer.translate("UI_GUEST_INFO_TAG_BOSS")).to_upper()


func _resize() -> void:
	_plaque_w = PAD * 2.0 + GuestStatIcons.row_width(_row, ICON_U, NUM_SIZE, STAT_GAP)
	if has_boss_seal():
		_plaque_w += _seal_width() + 6.0
	var overhang := BADGE_R + 2.0 if not get_count_text().is_empty() else 0.0
	custom_minimum_size = Vector2(ceilf(_plaque_w + overhang), HEIGHT + 4.0)
	size = custom_minimum_size
	queue_redraw()


func _draw() -> void:
	if entry == null:
		return
	var plaque := Rect2(0.0, 2.0, _plaque_w, HEIGHT)
	var shadow := Style.chamfer_points(Rect2(plaque.position + Vector2(0.0, 2.0), plaque.size), 4.0)
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.3))
	var hair := Style.BRONZE_GOLD.lerp(Style.CHAMPAGNE, highlight)
	if entry.is_boss:
		hair = SEAL.lerp(Style.CHAMPAGNE, 0.35 + 0.4 * highlight)
	Style.draw_cartouche(self, plaque, 4.0, FILL, Style.SUMI, hair, 1.5, 1.0 + highlight * 0.4, 2.6)
	var mid := plaque.get_center().y
	var x := PAD
	if entry.is_boss:
		var seal := Rect2(x, mid - 8.0, _seal_width(), 16.0)
		draw_colored_polygon(Style.chamfer_points(seal, 2.5), SEAL)
		Style.draw_centered(self, "caps", _seal_text(), seal.get_center(), SEAL_SIZE, SEAL_INK)
		x += seal.size.x + 6.0
	GuestStatIcons.draw_row(self, _row, x, mid, ICON_U, NUM_SIZE, Style.CREAM, FILL, STAT_GAP)
	var count := get_count_text()
	if not count.is_empty():
		var c := Vector2(_plaque_w + 1.0, plaque.position.y + 3.0)
		draw_circle(c + Vector2(0.0, 1.5), BADGE_R, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
		draw_circle(c, BADGE_R, BADGE_PAPER, true, -1.0, true)
		draw_circle(c, BADGE_R, Style.SUMI, false, 1.5, true)
		draw_circle(c, BADGE_R - 2.6, Style.CINNABAR, false, 0.9, true)
		var size_px := 13 if count.length() <= 2 else 11
		Style.draw_centered(self, "num", count, c, size_px, Style.INK)

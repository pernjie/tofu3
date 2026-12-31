class_name GuestStatIcons
extends RefCounted

## A guest's needs and Coins as a row of Hanafuda stat icons with bold numerals (the Food bowl,
## Joy star and bronze coin of the cards' stat row), shared by the lineup strips and the guest
## info panel. Pure drawing: callers pass the CanvasItem to draw into.

const Icons = preload("res://src/ui/hanafuda/hanafuda_icons.gd")
const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
## Need type -> its locales/en.csv name (other need types fall back to the capitalized id).
const NEED_KEYS: Dictionary = {"food": "UI_NEED_FOOD", "joy": "UI_NEED_JOY", "interact": "UI_NEED_ENCOUNTERS"}
## Icon width at u = 1 (Hanafuda icons are drawn on a 12-unit box) and the icon-numeral gap.
const ICON_W: float = 13.0
const ICON_GAP: float = 3.0


## [[icon, value], ...]: each base need in data order ("food", "joy", "interact"), then
## ["coin", Coins]. Empty without a guest.
static func items(guest: GuestDefinition) -> Array:
	var out: Array = []
	if guest == null:
		return out
	for need_type: String in guest.base_needs:
		out.append([need_type, int(guest.base_needs[need_type])])
	out.append(["coin", guest.base_money])
	return out


## "Food" / "Joy" / "Encounters" (or the capitalized id).
static func need_name(need_type: String) -> String:
	if NEED_KEYS.has(need_type):
		return String(TranslationServer.translate(NEED_KEYS[need_type]))
	return need_type.capitalize()


## Width of draw_row()'s output.
static func row_width(row: Array, u: float, font_size: int, gap: float) -> float:
	var w := 0.0
	for i in row.size():
		w += ICON_W * u + ICON_GAP * u + Style.text_width("num", str(row[i][1]), font_size)
		if i < row.size() - 1:
			w += gap
	return w


## Draws the row with its left end at `left` and every piece centred on `mid_y`.
static func draw_row(ci: CanvasItem, row: Array, left: float, mid_y: float, u: float, font_size: int,
		ink: Color, hole: Color, gap: float) -> void:
	var x := left
	for i in row.size():
		var icon: String = row[i][0]
		draw_icon(ci, icon, Vector2(x + ICON_W * u * 0.5, mid_y), u, hole)
		x += ICON_W * u + ICON_GAP * u
		var text := str(row[i][1])
		ci.draw_string(Style.font("num"), Vector2(x, Style.cap_baseline(mid_y, font_size)), text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
		x += Style.text_width("num", text, font_size) + gap


## One stat icon: the Food bowl, Joy star, bronze coin, or a small spirit for Encounters.
static func draw_icon(ci: CanvasItem, icon: String, c: Vector2, u: float, hole: Color) -> void:
	match icon:
		"food", "joy", "coin":
			Icons.draw_stat(ci, icon, c, u, hole)
		_:
			Icons.spirit(ci, c, u * 1.1)

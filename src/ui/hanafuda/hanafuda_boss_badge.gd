extends Control
## Boss preview: a tiny version of the Hub's kōsatsu notice (KosatsuBoard) in the Night's Top HUD.
## A strip of washi paper hanging from a small dark wooden roof bar, with the boss's sumi-ink
## portrait (BossInkPortrait), a vermilion "Night N Boss" kicker over the boss's name, and a
## vermilion hanko seal. The act's boss is rolled at run start (RunProgression.roll_act_bosses).
##
## Shown only on Nights BEFORE the boss's Night (BossNotice.is_shown, fed set_boss() and the
## current Night): on its Night the boss is on the street, and afterwards the notice is gone.
## Hovering emits hover_changed so the host shows tooltip_rows() in its Hanafuda tooltip stack;
## clicking (or tapping) emits `pressed`, and the host opens the boss's full guest card
## (EventBus.unit_preview_requested).

signal pressed
signal hover_changed(hovered: bool)

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const ROOF: Color = Color("2c2a40")
const ROOF_EDGE: Color = Color("1c1a2a")
const WOOD: Color = Color("5c4232")
const PAPER: Color = Color("f3e6cc")
const PAPER_EDGE: Color = Color("cdb894")
const INK: Color = Color("241b25")
const VERMILION: Color = Color("b8392a")
## Need type -> its locales/en.csv name (other need types fall back to the capitalized id).
const NEED_KEYS: Dictionary = {"food": "UI_NEED_FOOD", "joy": "UI_NEED_JOY"}

## Notice height (the Top HUD charms are 38); every other metric scales from it.
var plaque_height: float = 38.0

var _boss: GuestDefinition = null
var _night: int = 0
## The Night being played (the notice comes down on the boss's Night).
var _current_night: int = 1
var _hover: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	_resize()


## The boss to preview and the Night it comes (null hides the notice).
func set_boss(boss: GuestDefinition, night: int) -> void:
	_boss = boss
	_night = night
	_refresh_visibility()
	_resize()


## The Night being played (default 1): the notice shows only while it is before the boss's.
func set_current_night(night: int) -> void:
	_current_night = night
	_refresh_visibility()


func get_current_night() -> int:
	return _current_night


func get_boss() -> GuestDefinition:
	return _boss


func get_boss_night() -> int:
	return _night


func get_boss_name() -> String:
	return _boss.get_display_name() if _boss else ""


## "NIGHT 5 BOSS" (the line above the name).
func get_kicker() -> String:
	return _t("UI_BOSS_BADGE_KICKER").format({"night": _night}).to_upper()


func get_tooltip_rows() -> Array:
	return tooltip_rows(_boss, _night)


func _refresh_visibility() -> void:
	visible = BossNotice.is_shown(_boss, _current_night, _night)


# =============================================================================
# Text (static: hosts and tests read the same rows)
# =============================================================================

## Hover rows ([[header, line], ...]): name and Night, needs and Coins, one row per ability
## line of the boss's description, then the drafting hint. Empty without a boss.
static func tooltip_rows(boss: GuestDefinition, night: int) -> Array:
	if boss == null:
		return []
	var rows: Array = [[
		_t("UI_BOSS_TOOLTIP_HEADER").format({"name": boss.get_display_name(), "night": night}),
		needs_text(boss),
	]]
	for line in boss.get_description().split("\n", false):
		rows.append([_t("UI_BOSS_ABILITY"), line.strip_edges()])
	rows.append([
		_t("UI_BOSS_PLAN_HEADER"),
		_t("UI_BOSS_PLAN_LINE").format({"night": night}),
	])
	return rows


## "Joy 10 · 8 Coins": each base need (in data order), then the boss's Coins.
static func needs_text(boss: GuestDefinition) -> String:
	var parts: PackedStringArray = []
	for need_type: String in boss.base_needs:
		var need_name := need_type.capitalize()
		if NEED_KEYS.has(need_type):
			need_name = _t(NEED_KEYS[need_type])
		parts.append("%s %d" % [need_name, int(boss.base_needs[need_type])])
	parts.append(_t("UI_COINS").format({"count": boss.base_money}))
	return " · ".join(parts)


# =============================================================================
# Drawing
# =============================================================================

func _gui_input(event: InputEvent) -> void:
	# A tap arrives as a left click (Godot emulates the mouse from touch by default).
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()
		accept_event()


func _on_hover(on: bool) -> void:
	_hover = 1.0 if on else 0.0
	hover_changed.emit(on)
	queue_redraw()


func _name_size() -> int:
	return roundi(plaque_height * 0.4)


func _kicker_size() -> int:
	return roundi(plaque_height * 0.24)


## The roof bar's height, and the portrait's and seal's boxes.
func _roof_h() -> float:
	return plaque_height * 0.2


func _portrait_box() -> float:
	return plaque_height * 0.9


func _seal_box() -> float:
	return plaque_height * 0.34


func _resize() -> void:
	var text_w := maxf(Style.text_width("display", get_boss_name(), _name_size()),
			Style.text_width("caps", get_kicker(), _kicker_size()))
	var w := _portrait_box() + text_w + _seal_box() + plaque_height * 0.55
	custom_minimum_size = Vector2(ceilf(w), ceilf(plaque_height + 4.0))
	size = custom_minimum_size
	queue_redraw()


func _draw() -> void:
	if _boss == null:
		return
	var h := plaque_height
	var w := size.x
	var roof_h := _roof_h()
	# the washi strip hangs from the roof bar
	var paper := Rect2(h * 0.12, 2.0 + roof_h * 0.6, w - h * 0.24, h - roof_h * 0.6)
	draw_rect(Rect2(paper.position + Vector2(1.0, 2.0), paper.size), Color(0.0, 0.0, 0.0, 0.3))
	draw_rect(paper, PAPER_EDGE.lerp(VERMILION, _hover * 0.7))
	draw_rect(paper.grow(-1.2), PAPER.lerp(Color.WHITE, 0.08 * _hover))
	var fibre := Color(0.45, 0.33, 0.2, 0.1)
	for i in 10:
		var p := paper.position + Vector2(_hash(i, 1) * paper.size.x, _hash(i, 2) * paper.size.y)
		draw_line(p, p + Vector2.from_angle(_hash(i, 3) * TAU) * h * 0.18, fibre, 0.7, true)
	var roof := PackedVector2Array([Vector2(0.0, 2.0 + roof_h), Vector2(h * 0.18, 2.0), Vector2(w - h * 0.18, 2.0),
			Vector2(w, 2.0 + roof_h)])
	draw_colored_polygon(roof, ROOF)
	draw_line(Vector2(h * 0.18, 2.6), Vector2(w - h * 0.18, 2.6), Color("4c4866"), 1.0, true)
	draw_line(Vector2(0.0, 2.0 + roof_h), Vector2(w, 2.0 + roof_h), ROOF_EDGE, 1.4, true)
	draw_rect(Rect2(h * 0.14, 2.0 + roof_h, w - h * 0.28, 1.6), WOOD)
	var mid_y := paper.get_center().y
	BossInkPortrait.draw(self, Vector2(paper.position.x + _portrait_box() * 0.5, mid_y + h * 0.04), h * 0.62,
			_boss.id, PAPER)
	var text_x := paper.position.x + _portrait_box() + h * 0.02
	var kicker_y := mid_y - h * 0.17
	var name_y := mid_y + h * 0.13
	draw_string(Style.font("caps"), Vector2(text_x, Style.cap_baseline(kicker_y, _kicker_size())), get_kicker(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, _kicker_size(), VERMILION)
	draw_string(Style.font("display"), Vector2(text_x, Style.cap_baseline(name_y, _name_size())), get_boss_name(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, _name_size(), INK)
	var seal := _seal_box()
	BossInkPortrait.draw_seal(self, Rect2(paper.end.x - seal - h * 0.14, mid_y - seal * 0.5 + h * 0.06,
			seal, seal), VERMILION, PAPER)


static func _hash(i: int, salt: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)


static func _t(key: String) -> String:
	## locales/en.csv text for key (TranslationServer returns a StringName).
	return String(TranslationServer.translate(key))

extends Control
## Boss preview pill (Slay the Spire-style): the act's boss, rolled at run start
## (RunProgression.roll_act_bosses), shown from the act's first Night so the player can draft
## around it. A dark-lacquer tag with a vermilion edge, a vermilion spirit, a small
## "Night N Boss" kicker and the boss's name.
##
## Used by the Top HUD (top-right, game.gd) and the Between-Night shop header (interlude).
## Hovering emits hover_changed so the host shows tooltip_rows() in its Hanafuda tooltip stack;
## clicking (or tapping) emits `pressed`, and the hosts open the boss's full guest card
## (EventBus.unit_preview_requested). Hidden while no boss is set.

signal pressed
signal hover_changed(hovered: bool)

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const Icons = preload("res://src/ui/hanafuda/hanafuda_icons.gd")
const PLAQUE_FILL: Color = Color(0.098, 0.071, 0.094, 0.88)
const ACCENT: Color = Color("d9543c")
const SPIRIT_BODY: Color = Color("f4b3a2")
## Need type -> its locales/en.csv name (other need types fall back to the capitalized id).
const NEED_KEYS: Dictionary = {"food": "UI_NEED_FOOD", "joy": "UI_NEED_JOY"}

## Tag height (the Top HUD charms are 38); every other metric scales from it.
var plaque_height: float = 38.0

var _boss: GuestDefinition = null
var _night: int = 0
var _hover: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	_resize()


## The boss to preview and the Night it comes (null hides the pill).
func set_boss(boss: GuestDefinition, night: int) -> void:
	_boss = boss
	_night = night
	visible = boss != null
	_resize()


func get_boss() -> GuestDefinition:
	return _boss


func get_boss_name() -> String:
	return _boss.get_display_name() if _boss else ""


## "NIGHT 5 BOSS" (the line above the name).
func get_kicker() -> String:
	return _t("UI_BOSS_BADGE_KICKER").format({"night": _night}).to_upper()


func get_tooltip_rows() -> Array:
	return tooltip_rows(_boss, _night)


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
	return roundi(plaque_height * 0.42)


func _kicker_size() -> int:
	return roundi(plaque_height * 0.26)


func _icon_box() -> float:
	return plaque_height * 0.95


func _resize() -> void:
	var text_w := maxf(Style.text_width("display", get_boss_name(), _name_size()),
			Style.text_width("caps", get_kicker(), _kicker_size()))
	custom_minimum_size = Vector2(ceilf(_icon_box() + text_w + plaque_height * 0.5), ceilf(plaque_height + 4.0))
	size = custom_minimum_size
	queue_redraw()


func _draw() -> void:
	if _boss == null:
		return
	var h := plaque_height
	var plaque := Rect2(h * 0.42, 2.0, size.x - h * 0.42, h)
	var chamfer := h * 0.12
	var shadow := Style.chamfer_points(Rect2(plaque.position + Vector2(0.0, 2.0), plaque.size), chamfer)
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.3))
	var hair := Color(ACCENT, 0.95).lerp(Style.CHAMPAGNE, _hover * 0.5)
	Style.draw_cartouche(self, plaque, chamfer, PLAQUE_FILL, Style.SUMI, hair, 1.5, 1.0, 2.6)
	var icon_c := Vector2(h * 0.5, 2.0 + h * 0.5)
	Icons.spirit(self, icon_c + Vector2(0.0, -0.04 * h), h / 13.5, SPIRIT_BODY)
	var text_x := _icon_box() + h * 0.1
	var kicker_y := 2.0 + h * 0.3
	var name_y := 2.0 + h * 0.66
	draw_string(Style.font("caps"), Vector2(text_x, Style.cap_baseline(kicker_y, _kicker_size())), get_kicker(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, _kicker_size(), ACCENT.lerp(Style.CHAMPAGNE, 0.35))
	var name_base := Vector2(text_x, Style.cap_baseline(name_y, _name_size()))
	draw_string(Style.font("display"), name_base + Vector2(0.0, 1.5), get_boss_name(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, _name_size(), Color(0.0, 0.0, 0.0, 0.55))
	draw_string(Style.font("display"), name_base, get_boss_name(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, _name_size(), Style.CREAM)


static func _t(key: String) -> String:
	## locales/en.csv text for key (TranslationServer returns a StringName).
	return String(TranslationServer.translate(key))

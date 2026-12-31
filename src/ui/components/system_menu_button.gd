class_name SystemMenuButton
extends Button

## The corner gear that opens the pause menu (Resume, Settings, Abandon Run, Quit). Deliberately
## non-diegetic: a flat, muted slate square with a light gear, no lacquer, bronze or paper, so it
## reads as system UI apart from the market's objects. Hosts put it in the top-right corner and
## connect `pressed` to ScreenRouter.open_pause_menu(); Esc opens the same menu.

const SIZE: float = 40.0
const FILL: Color = Color(0.13, 0.14, 0.17, 0.62)
const FILL_HOVER: Color = Color(0.2, 0.21, 0.25, 0.8)
const FILL_PRESSED: Color = Color(0.09, 0.1, 0.12, 0.85)
const EDGE: Color = Color(1.0, 1.0, 1.0, 0.16)
const ICON: Color = Color(0.86, 0.87, 0.9, 0.92)
const TEETH: int = 8


func _init() -> void:
	name = "MenuButton"
	custom_minimum_size = Vector2(SIZE, SIZE)
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = String(TranslationServer.translate("UI_MENU_BUTTON_TOOLTIP"))
	add_theme_stylebox_override("normal", _box(FILL))
	add_theme_stylebox_override("hover", _box(FILL_HOVER))
	add_theme_stylebox_override("pressed", _box(FILL_PRESSED))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _draw() -> void:
	draw_gear(self, size * 0.5, minf(size.x, size.y) * 0.3, ICON)


## A flat gear: a ring (open hole, so the button shows through) with TEETH square teeth.
static func draw_gear(ci: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	ci.draw_arc(c, r * 0.56, 0.0, TAU, 32, color, r * 0.36, true)
	var half := PI / float(TEETH) * 0.42
	for i in TEETH:
		var a := TAU * float(i) / float(TEETH)
		ci.draw_colored_polygon(PackedVector2Array([
			c + Vector2.from_angle(a - half * 1.25) * r * 0.7, c + Vector2.from_angle(a - half) * r,
			c + Vector2.from_angle(a + half) * r, c + Vector2.from_angle(a + half * 1.25) * r * 0.7]), color)


static func _box(fill: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = EDGE
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	box.anti_aliasing = true
	return box

class_name WashiPanel
extends PanelContainer

## A sheet of warm washi paper mounted in a lacquer frame, drawn in code (no textures): a soft
## drop shadow, the lacquer frame with a fine metal trim line, the paper with a faint warm
## vignette and deterministic kozo fibres, and small corner brackets in the trim colour. Ink
## text reads on it at full contrast. Content sits inside `PAPER_MARGIN`.
##
## Two looks (Run End): LACQUER_WIN (vermilion lacquer, gold trim, warm cream paper) and
## LACQUER_LOSS (sumi-indigo lacquer, pewter trim, a cooler paper), set with set_look().

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const FRAME_W: float = 14.0
const PAPER_MARGIN: float = 34.0
const RADIUS: int = 10
const FIBRES: int = 90
const LOOKS: Dictionary = {
	&"win": {"frame": Color("7a1f17"), "frame_light": Color("a8392a"), "trim": Color("e0b25a"),
			"paper": Color("f5e8ce"), "paper_edge": Color("e6d2ad")},
	&"loss": {"frame": Color("1b1828"), "frame_light": Color("2e2a40"), "trim": Color("a9a3b5"),
			"paper": Color("ece4d6"), "paper_edge": Color("d6cbb8")},
}

var _look: Dictionary = LOOKS[&"win"]


func _init() -> void:
	var box := StyleBoxEmpty.new()
	box.set_content_margin_all(PAPER_MARGIN)
	add_theme_stylebox_override("panel", box)
	resized.connect(queue_redraw)


## &"win" or &"loss".
func set_look(look: StringName) -> void:
	_look = LOOKS.get(look, LOOKS[&"win"])
	queue_redraw()


func get_trim_color() -> Color:
	return _look["trim"]


func get_paper_color() -> Color:
	return _look["paper"]


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if rect.size.x < FRAME_W * 4.0 or rect.size.y < FRAME_W * 4.0:
		return
	for i in 6:
		_rounded(rect.grow(2.0 + i * 3.0).grow_individual(0.0, -4.0, 0.0, 6.0), Color(0.0, 0.0, 0.0, 0.07),
				RADIUS + 2 + i * 3)
	_rounded(rect, _look["frame"], RADIUS)
	_rounded(rect.grow(-2.0), _look["frame_light"].lerp(_look["frame"], 0.4), RADIUS - 1, false, 1.5)
	var trim: Color = _look["trim"]
	_rounded(rect.grow(-FRAME_W * 0.45), trim, RADIUS - 3, false, 1.4)
	var paper := rect.grow(-FRAME_W)
	_rounded(paper, _look["paper_edge"], 3)
	_rounded(paper.grow(-3.0), _look["paper"], 3)
	_draw_fibres(paper.grow(-6.0))
	for corner: Vector2 in [paper.position, Vector2(paper.end.x, paper.position.y), paper.end,
			Vector2(paper.position.x, paper.end.y)]:
		var d := Vector2(signf(paper.get_center().x - corner.x), signf(paper.get_center().y - corner.y))
		Style.draw_bracket(self, corner + d * 9.0, d, 12.0, Color(trim.darkened(0.25), 0.85), 1.4)


## Kozo fibres: short faint strokes scattered by a fixed hash (the same paper every time).
func _draw_fibres(area: Rect2) -> void:
	var ink := Color(0.45, 0.33, 0.2, 0.09)
	for i in FIBRES:
		var p := area.position + Vector2(_hash(i, 1) * area.size.x, _hash(i, 2) * area.size.y)
		var dir := Vector2.from_angle(_hash(i, 3) * TAU)
		var length := 6.0 + 14.0 * _hash(i, 4)
		draw_line(p, p + dir * length, ink, 0.8, true)


func _rounded(rect: Rect2, color: Color, radius: int, filled: bool = true, width: float = 1.0) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.draw_center = filled
	box.anti_aliasing = true
	box.set_corner_radius_all(maxi(radius, 0))
	if not filled:
		box.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		box.border_color = color
		box.set_border_width_all(maxi(roundi(width), 1))
	draw_style_box(box, rect)


static func _hash(i: int, salt: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)

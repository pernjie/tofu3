extends Control
## Screen-space layer over the 3D street (Street3DView), under the HUD and the hand:
##
## - "Merge → Tier N" cartouches pulsing over matching stalls while a stall card is placed
## - transient feedback popups (need fulfilled, blocked, status changes) that rise from a 3D
##   anchor and fade; the board never shows persistent floating labels
## - the hover info stack for the guest / stall / relic under the mouse (the hanafuda
##   tooltip boxes: 1 bold header + 1 plain line each)
##
## Anchors are world positions projected through the view's Camera3D every frame.

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const TooltipStack = preload("res://src/ui/hanafuda/hanafuda_tooltip_stack.gd")
const POPUP_TIME: float = 1.1
const POPUP_RISE: float = 34.0
const POPUP_SIZE: int = 15
const CHIP_TEXT: int = 13
const MAX_POPUPS: int = 24

var camera: Camera3D

## [{"world": Vector3, "text": String}] Merge cartouches (set every frame by the view).
var chips: Array = []
var _popups: Array = []
var _t: float = 0.0
var _tip: TooltipStack
var _tip_anchor: Vector3 = Vector3.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip = TooltipStack.new()
	_tip.name = "InfoStack"
	_tip.visible = false
	add_child(_tip)


## A rising, fading line of feedback text over `world`. `follow` (optional) returns the
## anchor's current world position each frame (e.g. a walking guest's head).
func popup(world: Vector3, text: String, color: Color, follow: Callable = Callable()) -> void:
	if _popups.size() >= MAX_POPUPS:
		_popups.pop_front()
	# stack popups that start on the same anchor so they never overprint
	var stacked := 0
	for p: Dictionary in _popups:
		if (p["world"] as Vector3).distance_to(world) < 0.6 and float(p["age"]) < 0.4:
			stacked += 1
	_popups.append({"world": world, "text": text, "color": color, "age": -0.18 * stacked, "follow": follow})


func clear_popups() -> void:
	_popups.clear()


## Hover info rows beside `world` ([[header, line], ...]); empty rows hide it.
func show_info(world: Vector3, rows: Array) -> void:
	if rows.is_empty():
		_tip.visible = false
		return
	if rows != _tip.rows():
		_tip.set_rows(rows)
	_tip_anchor = world
	_tip.visible = true
	_place_tip()


func hide_info() -> void:
	_tip.visible = false


func is_info_visible() -> bool:
	return _tip.visible


func info_rows() -> Array:
	return _tip.rows() if _tip.visible else []


func _process(delta: float) -> void:
	_t += delta
	var alive: Array = []
	for p: Dictionary in _popups:
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) < POPUP_TIME:
			alive.append(p)
	_popups = alive
	if _tip.visible:
		_place_tip()
	queue_redraw()


func _place_tip() -> void:
	if camera == null or camera.is_position_behind(_tip_anchor):
		return
	var at := camera.unproject_position(_tip_anchor)
	_tip.place_beside(Rect2(at - Vector2(0.0, 20.0), Vector2(1.0, 40.0)), Rect2(Vector2.ZERO, size))


func _draw() -> void:
	if camera == null:
		return
	var pulse := 0.5 + 0.5 * sin(_t * 4.2)
	for chip: Dictionary in chips:
		var world: Vector3 = chip["world"]
		if not camera.is_position_behind(world):
			_draw_chip(chip["text"], camera.unproject_position(world), 0.78 + 0.22 * pulse)
	var font := Style.font("bold")
	for p: Dictionary in _popups:
		var age: float = p["age"]
		if age < 0.0:
			continue
		var world: Vector3 = p["world"]
		var follow: Callable = p["follow"]
		if follow.is_valid():
			var at: Variant = follow.call()
			if at is Vector3:
				world = at
				p["world"] = at
		if camera.is_position_behind(world):
			continue
		var k := age / POPUP_TIME
		var alpha := smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.6, 1.0, k))
		var text: String = p["text"]
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, POPUP_SIZE).x
		var base := camera.unproject_position(world) + Vector2(-w * 0.5, -POPUP_RISE * smoothstep(0.0, 1.0, k))
		draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, POPUP_SIZE, 5,
				Color(Style.SUMI, 0.85 * alpha))
		draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, POPUP_SIZE, Color(p["color"], alpha))


func _draw_chip(text: String, center: Vector2, alpha: float) -> void:
	var w := Style.text_width("bold", text, CHIP_TEXT) + 24.0
	var r := Rect2(center - Vector2(w * 0.5, 12.0), Vector2(w, 24.0))
	var a := clampf(alpha, 0.0, 1.0)
	draw_colored_polygon(Style.chamfer_points(Rect2(r.position + Vector2(0.0, 2.0), r.size), 4.0), Color(0, 0, 0, 0.3 * a))
	Style.draw_cartouche(self, r, 4.0, Color(Style.TIP_FILL, 0.96 * a), Color(Style.SUMI, a), Color(Style.BRONZE_GOLD, a),
			1.4, 1.0, 2.6)
	Style.draw_centered(self, "bold", text, r.get_center(), CHIP_TEXT, Color(Style.CHAMPAGNE, a))

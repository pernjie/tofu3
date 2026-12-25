extends Control
## Interactive fanned hand of Tall Hanafuda cards (full-rect control on a CanvasLayer).
##
## - Gentle fanned arc tucked into the bottom HUD safe zone (over the dark-indigo river).
## - Hover: the card straightens, scales up and lifts fully on screen, its neighbours part,
##   and the uniform keyword stack (hanafuda_tooltip_stack.gd) appears beside it.
## - Click-drag: the card follows the cursor and shrinks into a ghost once it leaves the hand
##   zone; drag_moved / drag_released let the sandbox highlight street slots and Merge targets.
## Hover is hit-tested against the cards' resting shapes (plus the lifted card's rect), so the
## lift never makes a card flicker out from under the cursor. Every motion eases with
## frame-rate independent exponential smoothing; snap() jumps to the targets (captures).

signal drag_started(index: int)
signal drag_moved(index: int, at: Vector2)
signal drag_released(index: int, at: Vector2)

const Style = preload("res://src/art_test/hanafuda_style.gd")
const HanafudaCard = preload("res://src/art_test/hanafuda_card.gd")
const HanafudaCards = preload("res://src/art_test/hanafuda_cards.gd")
const TooltipStack = preload("res://src/art_test/hanafuda_tooltip_stack.gd")
const REST_W: float = 113.0
## Hovered card width = REST_W * HOVER_SCALE (~180 px, the same inspect size as before).
const HOVER_SCALE: float = 1.6
const GHOST_SCALE: float = 0.6
## A ghost floats up and to the right of the cursor, so the slot / stall (and its Merge
## cartouche) under the cursor stays visible.
const GHOST_OFFSET: Vector2 = Vector2(22.0, -6.0)
## The fan spreads across the open river between the Deck and the Gong.
const SPACING: float = 96.0
const MAX_SPAN: float = 680.0
## Tilt and arc stay gentle: a tilted card is taller than an upright one, and the resting fan
## has to fit between Lane 1's walkway (spirits' feet, ~y 532 at 720p) and the screen edge.
const TILT_DEG: float = 1.2
const ARC_DROP: float = 0.25
## Resting cards sit this far above the screen edge, so their bottom sumi-lacquer wrap stays
## visible and the fan stays inside the bottom HUD safe zone of the Fit Safe Board camera.
const REST_BOTTOM: float = -4.0
const HOVER_BOTTOM: float = -16.0
const PART: Array[float] = [0.0, 38.0, 20.0, 10.0, 5.0]
const EASE: float = 16.0
const DRAG_THRESHOLD: float = 6.0
## Above this height (px from the bottom) a dragged card turns into a street ghost.
const HAND_ZONE: float = 190.0

## When false the hand ignores input (e.g. while the anatomy close-up covers it).
var active: bool = true
## Hover forced by the sandbox (--hover=N); mouse hover is ignored while >= 0.
var forced_hover: int = -1

var _cards: Array = []
var _state: Array = []
var _hovered: int = -1
var _shown_tip: int = -1
var _pressed: int = -1
var _press_pos: Vector2 = Vector2.ZERO
var _dragging: int = -1
var _drag_pos: Vector2 = Vector2.ZERO
var _grab: Vector2 = Vector2.ZERO
var _tip: TooltipStack


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in HanafudaCards.HAND.size():
		var card := HanafudaCard.new()
		card.name = "Card%d" % i
		add_child(card)
		card.setup(HanafudaCards.HAND[i], float(i) * 1.618)
		_cards.append(card)
		_state.append({"pos": Vector2.ZERO, "rot": 0.0, "w": REST_W, "alpha": 1.0})
	_tip = TooltipStack.new()
	_tip.name = "TooltipStack"
	_tip.z_index = 50
	_tip.modulate.a = 0.0
	add_child(_tip)
	resized.connect(snap)
	snap.call_deferred()


func hovered_index() -> int:
	return _hovered


func is_dragging() -> bool:
	return _dragging >= 0


## Jump every card (and the tooltip) to its target: deterministic captures.
func snap() -> void:
	_update_hover_target()
	for i in _cards.size():
		var target := _target(i)
		_state[i] = target
		_apply(i)
	_update_tip(1.0)


## Drags card `index` to `at` programmatically (captures / tests); index < 0 ends the drag.
func simulate_drag(index: int, at: Vector2) -> void:
	if index < 0:
		_dragging = -1
		return
	_dragging = index
	_grab = Vector2(0.0, REST_W * 0.8)
	_drag_pos = at
	drag_started.emit(index)
	drag_moved.emit(index, at)


func card_rect(index: int) -> Rect2:
	var card: Control = _cards[index]
	return Rect2(card.position, card.size)


func _process(delta: float) -> void:
	_update_hover_target()
	var k := 1.0 - exp(-minf(delta, 0.1) * EASE)
	for i in _cards.size():
		var target := _target(i)
		var s: Dictionary = _state[i]
		s["pos"] = (s["pos"] as Vector2).lerp(target["pos"], k)
		s["rot"] = lerpf(s["rot"], target["rot"], k)
		s["w"] = lerpf(s["w"], target["w"], k)
		s["alpha"] = lerpf(s["alpha"], target["alpha"], k)
		_apply(i)
	_update_tip(1.0 - exp(-minf(delta, 0.1) * 12.0))


func _input(event: InputEvent) -> void:
	if not active or not is_visible_in_tree():
		return
	var mouse := get_local_mouse_position()
	if event is InputEventMouseMotion:
		if _pressed >= 0 and _dragging < 0 and mouse.distance_to(_press_pos) > DRAG_THRESHOLD:
			_dragging = _pressed
			_grab = _bottom_center(_pressed) - _press_pos
			drag_started.emit(_dragging)
		if _dragging >= 0:
			_drag_pos = mouse
			drag_moved.emit(_dragging, mouse)
			get_viewport().set_input_as_handled()
		elif forced_hover < 0:
			_hovered = _hit(mouse)
		return
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		var hit := _hit(mouse)
		if hit >= 0:
			_pressed = hit
			_press_pos = mouse
			get_viewport().set_input_as_handled()
	elif _pressed >= 0 or _dragging >= 0:
		if _dragging >= 0:
			drag_released.emit(_dragging, mouse)
		_pressed = -1
		_dragging = -1
		_hovered = _hit(mouse) if forced_hover < 0 else forced_hover
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- layout

func _update_hover_target() -> void:
	if forced_hover >= 0:
		_hovered = forced_hover if _dragging < 0 else -1
	elif _dragging >= 0:
		_hovered = -1


func _spacing() -> float:
	return minf(SPACING, MAX_SPAN / maxf(_cards.size() - 1, 1))


func _rest(i: int) -> Dictionary:
	var mid := (_cards.size() - 1) * 0.5
	var d := i - mid
	var x := size.x * 0.5 + d * _spacing()
	var y := size.y + REST_BOTTOM + ARC_DROP * d * d
	return {"pos": Vector2(x, y), "rot": deg_to_rad(d * TILT_DEG), "w": REST_W, "alpha": 1.0}


func _target(i: int) -> Dictionary:
	var t := _rest(i)
	if i == _dragging:
		var ghost := _drag_pos.y < size.y - HAND_ZONE
		var w := REST_W * (GHOST_SCALE if ghost else 1.0)
		var anchor := _drag_pos + (GHOST_OFFSET + Vector2(w * 0.5, 0.0) if ghost else _grab)
		return {"pos": anchor, "rot": 0.0, "w": w, "alpha": 0.92 if ghost else 1.0}
	if _hovered < 0:
		return t
	if i == _hovered:
		var w := REST_W * HOVER_SCALE
		var x := clampf(t["pos"].x, w * 0.5 + 8.0, size.x - w * 0.5 - 8.0)
		return {"pos": Vector2(x, size.y + HOVER_BOTTOM), "rot": 0.0, "w": w, "alpha": 1.0}
	var gap := absi(i - _hovered)
	var push: float = PART[mini(gap, PART.size() - 1)]
	t["pos"] = t["pos"] + Vector2(signf(i - _hovered) * push, 0.0)
	return t


func _bottom_center(i: int) -> Vector2:
	return _state[i]["pos"]


func _apply(i: int) -> void:
	var card: Control = _cards[i]
	var s: Dictionary = _state[i]
	var w: float = s["w"]
	var card_size := Vector2(roundf(w), roundf(w * 1.6))
	card.size = card_size
	card.pivot_offset = Vector2(card_size.x * 0.5, card_size.y)
	card.position = (s["pos"] as Vector2) - card.pivot_offset
	card.rotation = s["rot"]
	card.modulate.a = s["alpha"]
	var lifted := i == _hovered or i == _dragging
	card.z_index = 20 if i == _dragging else (10 if i == _hovered else 0)
	card.lift = clampf((w - REST_W) / (REST_W * (HOVER_SCALE - 1.0)), 0.0, 1.0) if i != _dragging else 1.0
	card.glow = 1.0 if lifted else 0.0


## Topmost card whose resting shape (or lifted rect, for the hovered card) contains `p`.
func _hit(p: Vector2) -> int:
	if _hovered >= 0:
		var lifted := _target(_hovered)
		var w: float = lifted["w"]
		var r := Rect2(lifted["pos"] - Vector2(w * 0.5, w * 1.6), Vector2(w, w * 1.6 - HOVER_BOTTOM))
		if r.has_point(p):
			return _hovered
	for i in range(_cards.size() - 1, -1, -1):
		var rest := _rest(i)
		var local: Vector2 = (p - rest["pos"]).rotated(-rest["rot"])
		if local.x >= -REST_W * 0.5 and local.x <= REST_W * 0.5 and local.y <= 0.0 and local.y >= -REST_W * 1.6:
			return i
	return -1


func _update_tip(k: float) -> void:
	var show := _hovered >= 0 and _dragging < 0
	if show and _shown_tip != _hovered:
		_shown_tip = _hovered
		_tip.set_rows(HanafudaCards.tooltip_rows(HanafudaCards.HAND[_hovered]))
		_tip.modulate.a = 0.0
	if show:
		var t := _target(_hovered)
		var w: float = t["w"]
		var rect := Rect2(t["pos"] - Vector2(w * 0.5, w * 1.6), Vector2(w, w * 1.6))
		_tip.place_beside(rect, Rect2(Vector2.ZERO, size))
	_tip.modulate.a = lerpf(_tip.modulate.a, 1.0 if show else 0.0, k)
	_tip.visible = _tip.modulate.a > 0.01

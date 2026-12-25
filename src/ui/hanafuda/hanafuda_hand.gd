extends Control
## Interactive fanned hand of Tall Hanafuda cards (full-rect control on a CanvasLayer).
##
## - Gentle fanned arc tucked into the bottom HUD safe zone (over the dark-indigo river).
## - Hover: the card straightens, scales up and lifts fully on screen, its neighbours part,
##   and the uniform keyword stack (hanafuda_tooltip_stack.gd) appears beside it.
## - Click (press + release without moving): card_clicked. Right click: card_right_clicked.
## - Click-drag: the card follows the cursor and shrinks into a ghost once it leaves the hand
##   zone; drag_moved / drag_released let the owner highlight street slots and drop the card.
## - Owner state: selected_id raises and lights one card (click-card-then-click-slot flow);
##   set_dimmed() darkens unplayable cards, playable ones keep a faint lantern rim.
##
## Cards are keyed by an owner id (the sandbox uses indices, the game CardInstance ids) and
## described by a card spec dictionary (hanafuda_card.gd). set_cards() diffs the hand: new
## cards fly in from `spawn_point` (the Deck), removed ones leave.
##
## Picking goes through the GUI (_has_point is true only on a card's resting shape, or the
## lifted card's rect), so overlays drawn above the hand get their clicks first and clicks
## between cards fall through to the 3D street (_unhandled_input). Every motion eases with
## frame-rate independent exponential smoothing; snap() jumps to the targets (captures).

signal card_clicked(id: Variant)
signal card_right_clicked(id: Variant)
signal drag_started(id: Variant)
signal drag_moved(id: Variant, at: Vector2)
signal drag_released(id: Variant, at: Vector2)

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const HanafudaCard = preload("res://src/ui/hanafuda/hanafuda_card.gd")
const TooltipStack = preload("res://src/ui/hanafuda/hanafuda_tooltip_stack.gd")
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
## A selected card (waiting for its street target) rises this far out of the fan.
const SELECT_RISE: float = 26.0
const PART: Array[float] = [0.0, 38.0, 20.0, 10.0, 5.0]
const EASE: float = 16.0
const DRAG_THRESHOLD: float = 6.0
## Above this height (px from the bottom) a dragged card turns into a street ghost.
const HAND_ZONE: float = 190.0
## Faint warm lantern rim on playable cards; hovered / selected cards glow fully.
const PLAYABLE_GLOW: float = 0.32
const DIM_TINT: Color = Color(0.56, 0.53, 0.64)

## When false the hand ignores input (e.g. while the anatomy close-up covers it).
var active: bool = true
## Hover forced by the owner (captures / --hover=N); mouse hover is ignored while not null.
var forced_hover: Variant = null
## The card waiting for its board target (raised and lit), or null.
var selected_id: Variant = null
## Where newly drawn cards fly in from (local coordinates); defaults to the bottom-left.
var spawn_point: Vector2 = Vector2(-1.0, -1.0)
## (id, spec) -> [[header, line], ...] for the hovered card's keyword stack. Defaults to the
## spec's "tooltip" rows.
var tooltip_provider: Callable

var _ids: Array = []
var _cards: Array = []
var _state: Array = []
var _dimmed: Dictionary = {}
var _hovered: int = -1
var _shown_tip: Variant = null
var _pressed: int = -1
var _press_pos: Vector2 = Vector2.ZERO
var _dragging: int = -1
var _drag_pos: Vector2 = Vector2.ZERO
var _grab: Vector2 = Vector2.ZERO
var _tip: TooltipStack


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_tip = TooltipStack.new()
	_tip.name = "TooltipStack"
	_tip.z_index = 50
	_tip.modulate.a = 0.0
	add_child(_tip)
	mouse_exited.connect(_on_mouse_exited)
	resized.connect(snap)
	snap.call_deferred()


# ---------------------------------------------------------------- cards

## entries: [{"id": Variant, "spec": Dictionary}, ...] in hand order. Existing cards keep
## their node (and ease to their new slot), new ones fly in from spawn_point, missing ones go.
func set_cards(entries: Array) -> void:
	var hovered_id: Variant = _ids[_hovered] if _hovered >= 0 else null
	var dragging_id: Variant = _ids[_dragging] if _dragging >= 0 else null
	var old := {}
	for i in _ids.size():
		old[_ids[i]] = [_cards[i], _state[i]]
	var ids: Array = []
	var cards: Array = []
	var states: Array = []
	for entry: Dictionary in entries:
		var id: Variant = entry["id"]
		var spec: Dictionary = entry["spec"]
		ids.append(id)
		if old.has(id):
			var kept: Array = old[id]
			old.erase(id)
			(kept[0] as HanafudaCard).setup(spec, (kept[0] as HanafudaCard).card_seed)
			cards.append(kept[0])
			states.append(kept[1])
			continue
		var card := HanafudaCard.new()
		card.name = "Card_%s" % str(id)
		add_child(card)
		card.setup(spec, float(_seed_for(id)) * 1.618)
		cards.append(card)
		states.append(_spawn_state())
	for id: Variant in old:
		(old[id][0] as Node).queue_free()
	_ids = ids
	_cards = cards
	_state = states
	_hovered = _ids.find(hovered_id) if hovered_id != null else -1
	_dragging = _ids.find(dragging_id) if dragging_id != null else -1
	_pressed = -1 if _dragging < 0 else _pressed
	if not _dimmed.is_empty():
		for id: Variant in _dimmed.keys():
			if id not in _ids:
				_dimmed.erase(id)
	if _shown_tip != null and _shown_tip not in _ids:
		_shown_tip = null


## Re-reads one card's spec (e.g. a live stat changed) without touching the layout.
func update_spec(id: Variant, spec: Dictionary) -> void:
	var i := _ids.find(id)
	if i >= 0:
		(_cards[i] as HanafudaCard).setup(spec, (_cards[i] as HanafudaCard).card_seed)
		if _shown_tip == id:
			_shown_tip = null


func ids() -> Array:
	return _ids.duplicate()


func set_dimmed(dimmed_ids: Array) -> void:
	_dimmed.clear()
	for id: Variant in dimmed_ids:
		_dimmed[id] = true


func is_dimmed(id: Variant) -> bool:
	return _dimmed.has(id)


func hovered_id() -> Variant:
	return _ids[_hovered] if _hovered >= 0 else null


func is_dragging() -> bool:
	return _dragging >= 0


## The card's control (for anchoring and UI tests), or null.
func card_control(id: Variant) -> Control:
	var i := _ids.find(id)
	return _cards[i] if i >= 0 else null


func card_rect(id: Variant) -> Rect2:
	var card := card_control(id)
	return Rect2(card.position, card.size) if card else Rect2()


## Rows currently shown in the hover keyword stack (empty when hidden).
func tooltip_rows() -> Array:
	return _tip.rows() if _tip.visible else []


func tooltip_rect() -> Rect2:
	return _tip.get_global_rect() if _tip.visible else Rect2()


## Jump every card (and the tooltip) to its target: deterministic captures.
func snap() -> void:
	_update_hover_target()
	for i in _cards.size():
		_state[i] = _target(i)
		_apply(i)
	_update_tip(1.0)


## Drags card `id` to `at` programmatically (captures / tests); null ends the drag.
func simulate_drag(id: Variant, at: Vector2) -> void:
	var i := _ids.find(id) if id != null else -1
	if i < 0:
		_dragging = -1
		return
	_dragging = i
	_grab = Vector2(0.0, REST_W * 0.8)
	_drag_pos = at
	drag_started.emit(id)
	drag_moved.emit(id, at)


# ---------------------------------------------------------------- frame / input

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
	if _dragging >= 0:
		queue_redraw()


func _has_point(point: Vector2) -> bool:
	return active and is_visible_in_tree() and (_dragging >= 0 or _pressed >= 0 or _hit(point) >= 0)


func _gui_input(event: InputEvent) -> void:
	if not active:
		return
	var mouse := get_local_mouse_position()
	if event is InputEventMouseMotion:
		mouse = (event as InputEventMouseMotion).position
		if _pressed >= 0 and _dragging < 0 and mouse.distance_to(_press_pos) > DRAG_THRESHOLD:
			_dragging = _pressed
			_grab = _bottom_center(_pressed) - _press_pos
			_hovered = -1
			drag_started.emit(_ids[_dragging])
		if _dragging >= 0:
			_drag_pos = mouse
			drag_moved.emit(_ids[_dragging], mouse)
		elif forced_hover == null:
			_hovered = _hit(mouse)
		accept_event()
		return
	var mb := event as InputEventMouseButton
	if mb == null:
		return
	mouse = mb.position
	if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		var hit := _hit(mouse)
		if hit >= 0 and _dragging < 0:
			card_right_clicked.emit(_ids[hit])
			accept_event()
		return
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		var hit := _hit(mouse)
		if hit >= 0:
			_pressed = hit
			_press_pos = mouse
			accept_event()
	elif _pressed >= 0 or _dragging >= 0:
		var clicked := _pressed if _dragging < 0 else -1
		var released := _dragging
		_pressed = -1
		_dragging = -1
		_hovered = _hit(mouse) if forced_hover == null else _ids.find(forced_hover)
		accept_event()
		queue_redraw()
		# emit last: handlers may rebuild the hand (play the card)
		if released >= 0:
			drag_released.emit(_ids[released], mouse)
		elif clicked >= 0 and clicked == _hit(mouse):
			card_clicked.emit(_ids[clicked])


func _on_mouse_exited() -> void:
	if _dragging < 0 and _pressed < 0 and forced_hover == null:
		_hovered = -1


func _draw() -> void:
	# drag hint chip (e.g. "Release to cast") beside a ghost that left the hand zone
	if _dragging < 0 or _drag_pos.y >= size.y - HAND_ZONE:
		return
	var hint: String = (_cards[_dragging] as HanafudaCard).card.get("drag_hint", "")
	if hint.is_empty():
		return
	var w := Style.text_width("bold", hint, 13) + 24.0
	var r := Rect2(_drag_pos + Vector2(-w - 10.0, -34.0), Vector2(w, 24.0))
	draw_colored_polygon(Style.chamfer_points(Rect2(r.position + Vector2(0.0, 2.0), r.size), 4.0), Color(0, 0, 0, 0.3))
	Style.draw_cartouche(self, r, 4.0, Color(Style.TIP_FILL, 0.96), Style.SUMI, Style.BRONZE_GOLD, 1.4, 1.0, 2.6)
	Style.draw_centered(self, "bold", hint, r.get_center(), 13, Style.CHAMPAGNE)


# ---------------------------------------------------------------- layout

func _update_hover_target() -> void:
	if forced_hover != null:
		_hovered = _ids.find(forced_hover) if _dragging < 0 else -1
	elif _dragging >= 0:
		_hovered = -1


func _spacing() -> float:
	return minf(SPACING, MAX_SPAN / maxf(_cards.size() - 1, 1))


func _rest(i: int) -> Dictionary:
	var mid := (_cards.size() - 1) * 0.5
	var d := i - mid
	var x := size.x * 0.5 + d * _spacing()
	var y := size.y + REST_BOTTOM + ARC_DROP * d * d
	if _ids[i] == selected_id and selected_id != null:
		return {"pos": Vector2(x, y - SELECT_RISE), "rot": 0.0, "w": REST_W, "alpha": 1.0}
	return {"pos": Vector2(x, y), "rot": deg_to_rad(d * TILT_DEG), "w": REST_W, "alpha": 1.0}


func _spawn_state() -> Dictionary:
	var at := spawn_point if spawn_point.x >= 0.0 else Vector2(84.0, size.y - 40.0)
	return {"pos": at, "rot": -0.12, "w": REST_W * 0.62, "alpha": 0.0}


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
	var card: HanafudaCard = _cards[i]
	var s: Dictionary = _state[i]
	var w: float = s["w"]
	var card_size := Vector2(roundf(w), roundf(w * 1.6))
	card.size = card_size
	card.pivot_offset = Vector2(card_size.x * 0.5, card_size.y)
	card.position = (s["pos"] as Vector2) - card.pivot_offset
	card.rotation = s["rot"]
	var id: Variant = _ids[i]
	var selected: bool = selected_id != null and id == selected_id
	var lifted: bool = i == _hovered or i == _dragging or selected
	var dim: bool = _dimmed.has(id) and not lifted
	var tint := DIM_TINT if dim else Color.WHITE
	card.modulate = Color(tint, s["alpha"])
	card.z_index = 20 if i == _dragging else (10 if i == _hovered else (5 if selected else 0))
	card.lift = clampf((w - REST_W) / (REST_W * (HOVER_SCALE - 1.0)), 0.0, 1.0) if i != _dragging else 1.0
	if selected and i != _hovered:
		card.lift = maxf(card.lift, 0.5)
	card.glow = 1.0 if lifted else (0.0 if dim else PLAYABLE_GLOW)


## Topmost card whose resting shape (or lifted rect, for the hovered card) contains `p`.
func _hit(p: Vector2) -> int:
	if _hovered >= 0 and _hovered < _cards.size():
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
	if show and _shown_tip != _ids[_hovered]:
		_shown_tip = _ids[_hovered]
		_tip.set_rows(_rows_for(_hovered))
		_tip.modulate.a = 0.0
	if show:
		var t := _target(_hovered)
		var w: float = t["w"]
		var rect := Rect2(t["pos"] - Vector2(w * 0.5, w * 1.6), Vector2(w, w * 1.6))
		_tip.place_beside(rect, Rect2(Vector2.ZERO, size))
	_tip.modulate.a = lerpf(_tip.modulate.a, 1.0 if show else 0.0, k)
	_tip.visible = _tip.modulate.a > 0.01 and not _tip.rows().is_empty()


func _rows_for(i: int) -> Array:
	var spec: Dictionary = (_cards[i] as HanafudaCard).card
	if tooltip_provider.is_valid():
		return tooltip_provider.call(_ids[i], spec)
	return spec.get("tooltip", [])


static func _seed_for(id: Variant) -> int:
	if id is int:
		return id
	return absi(hash(str(id))) % 997

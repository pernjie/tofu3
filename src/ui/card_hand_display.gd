class_name CardHandDisplay
extends Control

## The level's bottom HUD: the Tall Hanafuda hand of live CardInstances fanned over the
## river, the tied-slip Deck (draw pile count) on the left and the hanging bronze "End"
## gong on the right, whose look tells the turn state without text (a card still playable /
## nothing left to play / market resolving). See docs/art-direction.md, "Hand framing" and "End gong".
##
## Pure view: game.gd owns the rules. It feeds cards in (add_card / remove_card), marks the
## selected card and the playable ones, and listens for clicks, drags and the gong.
## Right-clicking a card asks for its preview through EventBus (tier preview for stalls).

signal card_clicked(card: CardInstance)
signal card_drag_started(card: CardInstance)
signal card_drag_moved(card: CardInstance, at: Vector2)
signal card_drag_released(card: CardInstance, at: Vector2)
signal end_turn_pressed

const HanafudaHand = preload("res://src/ui/hanafuda/hanafuda_hand.gd")
const DeckStack = preload("res://src/ui/hanafuda/hanafuda_deck_stack.gd")
const Gong = preload("res://src/ui/hanafuda/hanafuda_gong.gd")
const DECK_SIZE: Vector2 = Vector2(124.0, 150.0)
const GONG_SIZE: Vector2 = Vector2(172.0, 176.0)
const DECK_MARGIN: float = 20.0
const GONG_MARGIN: float = 14.0
const BOTTOM_MARGIN: float = 6.0

## Height of the bottom safe zone the street camera keeps clear (resting fan + Deck + Gong).
const SAFE_HEIGHT: float = 190.0

var _hand: HanafudaHand
var _deck: DeckStack
var _gong: Gong
var _cards: Array[CardInstance] = []
var _by_id: Dictionary = {}  # instance_id -> CardInstance


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deck = DeckStack.new()
	_deck.name = "Deck"
	add_child(_deck)
	_anchor_bottom(_deck, DECK_SIZE, DECK_MARGIN, true)
	_deck.count = 0
	_gong = Gong.new()
	_gong.name = "Gong"
	add_child(_gong)
	_anchor_bottom(_gong, GONG_SIZE, GONG_MARGIN, false)
	_gong.pressed.connect(func() -> void: end_turn_pressed.emit())
	_hand = HanafudaHand.new()
	_hand.name = "Hand"
	add_child(_hand)
	_hand.tooltip_provider = _tooltip_rows
	_hand.card_clicked.connect(func(id: Variant) -> void: _emit_for(id, card_clicked))
	_hand.card_right_clicked.connect(_on_card_right_clicked)
	_hand.drag_started.connect(func(id: Variant) -> void: _emit_for(id, card_drag_started))
	# drag positions leave in viewport coordinates (the board view picks with them)
	_hand.drag_moved.connect(func(id: Variant, at: Vector2) -> void:
		if _by_id.has(id):
			card_drag_moved.emit(_by_id[id], _hand.get_global_transform_with_canvas() * at))
	_hand.drag_released.connect(func(id: Variant, at: Vector2) -> void:
		if _by_id.has(id):
			card_drag_released.emit(_by_id[id], _hand.get_global_transform_with_canvas() * at))
	resized.connect(_place_spawn_point)
	_place_spawn_point()


# =============================================================================
# Cards
# =============================================================================

func add_card(card: CardInstance) -> void:
	if _by_id.has(card.instance_id):
		return
	_cards.append(card)
	_by_id[card.instance_id] = card
	_sync()


func remove_card(card: CardInstance) -> void:
	if not _by_id.has(card.instance_id):
		return
	_cards.erase(_by_id[card.instance_id])
	_by_id.erase(card.instance_id)
	if _hand.selected_id == card.instance_id:
		_hand.selected_id = null
	_sync()


## Re-read every card's spec (enhancements or stats changed).
func refresh_cards() -> void:
	for card in _cards:
		_hand.update_spec(card.instance_id, HanafudaCardAdapter.spec_for(card))


func get_cards() -> Array[CardInstance]:
	return _cards.duplicate()


## The selected card rises out of the fan and glows (click-card-then-click-slot flow).
func set_selected(card: CardInstance) -> void:
	_hand.selected_id = card.instance_id if card else null


## Dims every card `is_playable` rejects; playable cards keep their lantern rim.
func refresh_playable(is_playable: Callable) -> void:
	var dimmed: Array = []
	for card in _cards:
		if not is_playable.call(card):
			dimmed.append(card.instance_id)
	_hand.set_dimmed(dimmed)


func is_card_dimmed(card: CardInstance) -> bool:
	return _hand.is_dimmed(card.instance_id)


## Feeds the End gong: `plays_left` this turn, whether a card can still be played and
## whether it's the player's action phase. Calm aged bronze while a card can be played
## (brass pips for bonus plays), lantern-gold glow once nothing is left to play, dim and
## swaying while the market resolves.
func set_turn_state(plays_left: int, playable: bool, can_act: bool) -> void:
	_gong.set_turn_state(plays_left, playable, can_act)


## The gong's current state (Gong.State: PLAYABLE, DONE or RESOLVING).
func get_gong_state() -> int:
	return _gong.state


func set_deck_count(count: int) -> void:
	_deck.count = count


func is_dragging() -> bool:
	return _hand.is_dragging()


## Whether a viewport point is over the resting hand (dropping there cancels a drag).
func is_in_hand_zone(viewport_pos: Vector2) -> bool:
	var local := _hand.get_global_transform_with_canvas().affine_inverse() * viewport_pos
	return local.y >= _hand.size.y - HanafudaHand.HAND_ZONE


## Drag `card` to a viewport point as if by mouse (UI smoke run / tests); null card ends it.
func simulate_drag(card: CardInstance, viewport_pos: Vector2) -> void:
	var local := _hand.get_global_transform_with_canvas().affine_inverse() * viewport_pos
	_hand.simulate_drag(card.instance_id if card else null, local)


# =============================================================================
# Queries (anchoring, tests, UI smoke run)
# =============================================================================

func get_card_click_target(card: CardInstance) -> Control:
	## The control a player clicks (left: select, right: preview) for `card`,
	## or null when it isn't in the hand.
	return _hand.card_control(card.instance_id) if card else null


func get_card_viewport_rect(card: CardInstance) -> Rect2:
	## On-screen rect of `card` in viewport coordinates (empty if not in hand).
	var target := get_card_click_target(card)
	return target.get_global_rect() if target else Rect2()


func get_end_turn_control() -> Control:
	return _gong


func get_deck_control() -> Control:
	return _deck


func get_hovered_card() -> CardInstance:
	return _by_id.get(_hand.hovered_id(), null)


## Rows of the hover keyword stack currently on screen ([[header, line], ...]).
func get_tooltip_rows() -> Array:
	return _hand.tooltip_rows()


func get_tooltip_rect() -> Rect2:
	return _hand.tooltip_rect()


## Jump every card to its resting place and the gong to its state's look (screenshots).
func snap() -> void:
	_hand.snap()
	_gong.snap()


# =============================================================================
# Internals
# =============================================================================

func _sync() -> void:
	var entries: Array = []
	for card in _cards:
		entries.append({"id": card.instance_id, "spec": HanafudaCardAdapter.spec_for(card)})
	_hand.set_cards(entries)


func _tooltip_rows(id: Variant, _spec: Dictionary) -> Array:
	var card: CardInstance = _by_id.get(id, null)
	return HanafudaCardAdapter.tooltip_rows(card, BoardSystem.get_all_stalls()) if card else []


func _emit_for(id: Variant, sig: Signal) -> void:
	if _by_id.has(id):
		sig.emit(_by_id[id])


func _on_card_right_clicked(id: Variant) -> void:
	var card: CardInstance = _by_id.get(id, null)
	if card == null:
		return
	if card.definition is StallDefinition:
		EventBus.tier_preview_requested.emit(card.definition as StallDefinition, card.get_placement_tier())
	else:
		EventBus.card_preview_requested.emit(card)


func _place_spawn_point() -> void:
	if _hand and _deck:
		_hand.spawn_point = Vector2(DECK_MARGIN + DECK_SIZE.x * 0.5, size.y - BOTTOM_MARGIN - DECK_SIZE.y * 0.55)


func _anchor_bottom(control: Control, control_size: Vector2, margin: float, left: bool) -> void:
	control.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if left else Control.PRESET_BOTTOM_RIGHT)
	control.offset_left = margin if left else -margin - control_size.x
	control.offset_right = control.offset_left + control_size.x
	control.offset_bottom = -BOTTOM_MARGIN
	control.offset_top = -BOTTOM_MARGIN - control_size.y

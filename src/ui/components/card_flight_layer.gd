class_name CardFlightLayer
extends Control

## A screen's layer for cards flying into a deck icon (the hanafuda DeckStack): a card gained
## into the deck (bought in the Hub's shop, or any other source that adds one) lifts off its
## face-up spot as a copy of its Tall Hanafuda face and dives along a short arc into the stack,
## shrinking to a card back's size and turning to the stack's tilt. On landing the stack bumps
## and its slip counts the card (DeckStack.expect_card / receive_card): the deck itself is
## already changed, the flight only shows it.
##
##   fly_card(card, from_global_rect, stack)   one flight; returns its node (null when skipped)
##   land_all()                                lands every flight now
##
## Non-blocking and skippable: the layer never takes the mouse and nothing waits on a flight, so
## the player keeps shopping while cards fly; flights run side by side (rapid purchases each get
## their own and land in order, each with its own bump); AnimationCoordinator.skip_animations
## lands a card at once. A flight cut short (its layer or the stack leaves the tree, e.g. the
## player leaves the Hub mid-flight) still releases its card to the stack, so the shown count
## never stays short.

signal card_landed(card: CardInstance)

const HanafudaCard = preload("res://src/ui/hanafuda/hanafuda_card.gd")
const DeckStack = preload("res://src/ui/hanafuda/hanafuda_deck_stack.gd")

## Seconds from lift-off to landing.
const FLIGHT_TIME: float = 0.55
## How far (px) the arc rises above the straight line from the card to the stack, at its middle.
const ARC_HEIGHT: float = 110.0
## The lift-off swell (scale at the start of the arc) before the card shrinks into the stack.
const LIFT_SCALE: float = 1.06
## How much of the card's face is left as it reaches the stack (it fades into the stack's back).
const END_ALPHA: float = 0.2

var _flights: Array[Flight] = []


func _init() -> void:
	name = "CardFlights"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Flies `card` from `from_global_rect` (the card's face on screen) into `stack`. Returns the
## flight (null when it landed at once: animations skipped, or the layer or stack not in a tree).
func fly_card(card: CardInstance, from_global_rect: Rect2, stack: DeckStack) -> Flight:
	if stack == null:
		return null
	stack.expect_card()
	if AnimationCoordinator.skip_animations or not is_inside_tree() or not stack.is_inside_tree():
		stack.receive_card()
		card_landed.emit(card)
		return null
	var to_rect := _to_local_rect(stack.get_top_card_global_rect())
	var flight := Flight.new(card, stack, _to_local_rect(from_global_rect), to_rect)
	flight.landed.connect(_on_flight_landed.bind(flight))
	_flights.append(flight)
	add_child(flight)
	flight.launch()
	return flight


## Lands every flight now (each stack counts its cards and bumps).
func land_all() -> void:
	for flight: Flight in _flights.duplicate():
		flight.land()


func get_flight_count() -> int:
	return _flights.size()


func _on_flight_landed(flight: Flight) -> void:
	_flights.erase(flight)
	card_landed.emit(flight.card)


func _to_local_rect(global_rect: Rect2) -> Rect2:
	var inv := get_global_transform().affine_inverse()
	return Rect2(inv * global_rect.position, inv.basis_xform(global_rect.size))


## One card on its way into a stack: a copy of its face, flown by one tween along the arc.
class Flight:
	extends Control

	signal landed

	var card: CardInstance
	var stack: DeckStack
	var _view: HanafudaCard
	var _from: Rect2
	var _to: Rect2
	var _tween: Tween
	var _landed: bool = false

	func _init(p_card: CardInstance, p_stack: DeckStack, from_rect: Rect2, to_rect: Rect2) -> void:
		name = "Flight_%s" % p_card.instance_id
		card = p_card
		stack = p_stack
		_from = from_rect
		_to = to_rect
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = from_rect.size
		pivot_offset = size * 0.5
		_view = HanafudaCard.new()
		_view.name = "Card"
		_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_view)
		_view.setup(HanafudaCardAdapter.spec_for(card), float(hash(card.definition.id) % 997) / 997.0)
		_view.lift = 1.0
		tree_exiting.connect(_release)
		_place(0.0)

	func launch() -> void:
		_tween = create_tween()
		_tween.tween_method(_place, 0.0, 1.0, CardFlightLayer.FLIGHT_TIME) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_tween.tween_callback(land)

	## Where the card is at `t` (0 lift-off .. 1 in the stack).
	func _place(t: float) -> void:
		var start := _from.get_center()
		var end := _to.get_center()
		var control := (start + end) * 0.5 + Vector2(0.0, -CardFlightLayer.ARC_HEIGHT)
		var centre := start.lerp(control, t).lerp(control.lerp(end, t), t)
		var end_scale := _to.size.x / maxf(_from.size.x, 1.0)
		var swell := sin(minf(t / 0.3, 1.0) * PI) * (CardFlightLayer.LIFT_SCALE - 1.0)
		var s := lerpf(1.0, end_scale, t * t) + swell * (1.0 - t)
		scale = Vector2(s, s)
		rotation = lerpf(0.0, DeckStack.TOP_TILT, t)
		position = centre - pivot_offset
		modulate.a = lerpf(1.0, CardFlightLayer.END_ALPHA, smoothstep(0.7, 1.0, t))

	## Ends the flight now: the stack counts the card and bumps; the copy goes.
	func land() -> void:
		if _landed:
			return
		if _tween and _tween.is_valid():
			_tween.kill()
		_place(1.0)
		_release(true)
		queue_free()

	func is_landed() -> bool:
		return _landed

	## Hands the card to the stack once (a flight cut short gives it over without a bump).
	func _release(bump_stack: bool = false) -> void:
		if _landed:
			return
		_landed = true
		if is_instance_valid(stack):
			stack.receive_card(bump_stack and stack.is_inside_tree())
		landed.emit()

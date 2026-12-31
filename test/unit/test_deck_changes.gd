# test/unit/test_deck_changes.gd
extends GutTest

## The run deck's mutators (RunState.add_card / add_cards / remove_card) and EventBus.deck_changed,
## the hanafuda deck stack's incoming count and bump, and CardFlightLayer (cards flying into a
## deck stack: rapid flights, skipping, flights cut short).

const DeckStack = preload("res://src/ui/hanafuda/hanafuda_deck_stack.gd")

var _saved_run
var _saved_skip: bool
var _changes: Array = []


func before_each() -> void:
	_saved_run = GameManager.current_run
	_saved_skip = AnimationCoordinator.skip_animations
	AnimationCoordinator.skip_animations = false
	GameManager.current_run = GameManager.RunState.new(ContentRegistry.get_definition("runs", "standard_run"),
			ContentRegistry.get_definition("heroes", "hustler"))
	_changes.clear()
	EventBus.deck_changed.connect(_on_deck_changed)


func after_each() -> void:
	EventBus.deck_changed.disconnect(_on_deck_changed)
	GameManager.current_run = _saved_run
	AnimationCoordinator.skip_animations = _saved_skip


func _on_deck_changed(deck: Array[CardInstance]) -> void:
	_changes.append(deck.size())


func _card(id: String = "barley_tea") -> CardInstance:
	return CardInstance.new(ContentRegistry.get_card_definition(id))


func _stack() -> DeckStack:
	var stack := DeckStack.new()
	stack.size = Vector2(124.0, 150.0)
	stack.position = Vector2(40.0, 500.0)
	add_child_autofree(stack)
	return stack


func _layer() -> CardFlightLayer:
	var layer := CardFlightLayer.new()
	add_child_autofree(layer)
	return layer


# =============================================================================
# RunState mutators
# =============================================================================

func test_add_card_puts_it_in_the_deck_and_reports_it() -> void:
	var run: GameManager.RunState = GameManager.current_run
	var card := _card()
	card.location = CardInstance.Location.HAND
	run.add_card(card)
	assert_true(card in run.deck)
	assert_eq(card.location, CardInstance.Location.DECK)
	assert_eq(_changes, [1], "one deck_changed with the deck")


func test_add_cards_reports_once_and_nothing_for_none() -> void:
	var run: GameManager.RunState = GameManager.current_run
	var cards: Array[CardInstance] = [_card(), _card(), _card()]
	run.add_cards(cards)
	assert_eq(run.deck.size(), 3)
	assert_eq(_changes, [3], "a batch is one change")
	var none: Array[CardInstance] = []
	run.add_cards(none)
	assert_eq(_changes, [3], "no cards, no change")


func test_remove_card_takes_it_out_for_good() -> void:
	var run: GameManager.RunState = GameManager.current_run
	var card := _card()
	run.add_card(card)
	assert_true(run.remove_card(card))
	assert_false(card in run.deck)
	assert_eq(card.location, CardInstance.Location.REMOVED)
	assert_eq(_changes, [1, 0])
	assert_false(run.remove_card(card), "not in the deck: nothing to remove")
	assert_eq(_changes, [1, 0], "and no change reported")


func test_starting_a_run_reports_the_starting_deck() -> void:
	GameManager.start_run("hustler", "standard_run")
	assert_eq(_changes, [GameManager.current_run.deck.size()], "the starting deck is one change")
	for card in GameManager.current_run.deck:
		assert_eq(card.location, CardInstance.Location.DECK)


func test_shop_purchase_and_removal_report_deck_changes() -> void:
	GameManager.start_run("hustler", "standard_run")
	_changes.clear()
	GameManager.tokens = 100
	var shop := ShopSystem.new()
	shop.setup("hustler")
	var slot := -1
	for i in shop.get_offerings().size():
		var offering: ShopOffering = shop.get_offering(i)
		if offering and not offering.is_enhancement():
			slot = i
			break
	assert_gte(slot, 0, "the shop offers a card")
	var size_before: int = GameManager.current_run.deck.size()
	assert_true(shop.purchase_card(slot))
	assert_eq(_changes, [size_before + 1], "buying adds the card through the run's deck")
	assert_true(shop.remove_card(GameManager.current_run.deck[0]))
	assert_eq(_changes, [size_before + 1, size_before], "removing too")


# =============================================================================
# Deck stack
# =============================================================================

func test_deck_stack_shows_incoming_cards_only_once_they_land() -> void:
	var stack := _stack()
	stack.count = 7
	stack.expect_card()
	stack.expect_card()
	assert_eq(stack.count, 7, "the real size stays the deck's")
	assert_eq(stack.get_shown_count(), 5, "two cards still on their way")
	stack.receive_card()
	assert_eq(stack.get_shown_count(), 6)
	assert_true(stack.is_bumping(), "a landing card bumps the stack")
	stack.receive_card(false)
	assert_eq(stack.get_shown_count(), 7)
	stack.receive_card(false)
	assert_eq(stack.incoming, 0, "never below zero")


func test_deck_stack_bump_restarts_and_settles() -> void:
	var stack := _stack()
	stack.bump()
	stack._bump_tween.custom_step(DeckStack.BUMP_TIME * 0.3)
	assert_almost_eq(stack.scale.x, DeckStack.BUMP_SCALE, 0.001, "swells")
	stack.bump()
	assert_true(stack.is_bumping())
	await wait_seconds(DeckStack.BUMP_TIME + 0.15)
	assert_false(stack.is_bumping())
	assert_almost_eq(stack.scale.x, 1.0, 0.001, "back to its size")
	assert_eq(stack.pivot_offset, Vector2(stack.size.x * 0.5, stack.size.y), "it swells from its foot")


func test_deck_stack_top_card_rect_is_a_card_back_inside_the_stack() -> void:
	var stack := _stack()
	var rect := stack.get_top_card_global_rect()
	assert_almost_eq(rect.size.x, DeckStack.BACK_SIZE.x, 0.01)
	assert_true(stack.get_global_rect().grow(4.0).encloses(rect))


# =============================================================================
# Card flights
# =============================================================================

func test_a_flight_lands_in_the_stack_and_bumps_it() -> void:
	var stack := _stack()
	stack.count = 4
	var layer := _layer()
	var card := _card()
	watch_signals(layer)
	var flight := layer.fly_card(card, Rect2(Vector2(500.0, 200.0), Vector2(150.0, 240.0)), stack)
	assert_not_null(flight)
	assert_eq(layer.get_flight_count(), 1)
	assert_eq(stack.get_shown_count(), 3, "not counted until it lands")
	assert_eq(flight.mouse_filter, Control.MOUSE_FILTER_IGNORE, "non-blocking: clicks pass through")
	assert_eq(layer.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	var start := flight.position
	await wait_frames(3)
	assert_ne(flight.position, start, "it moves")
	await wait_seconds(CardFlightLayer.FLIGHT_TIME + 0.2)
	assert_eq(layer.get_flight_count(), 0)
	assert_eq(stack.get_shown_count(), 4, "counted on landing")
	assert_signal_emitted_with_parameters(layer, "card_landed", [card])


func test_rapid_flights_overlap_and_each_lands() -> void:
	var stack := _stack()
	stack.count = 10
	var layer := _layer()
	for i in 3:
		layer.fly_card(_card(), Rect2(Vector2(400.0 + i * 170.0, 200.0), Vector2(150.0, 240.0)), stack)
	assert_eq(layer.get_flight_count(), 3, "side by side")
	assert_eq(stack.get_shown_count(), 7)
	await wait_seconds(CardFlightLayer.FLIGHT_TIME + 0.2)
	assert_eq(layer.get_flight_count(), 0)
	assert_eq(stack.get_shown_count(), 10)


func test_land_all_and_skipped_animations_land_at_once() -> void:
	var stack := _stack()
	stack.count = 5
	var layer := _layer()
	var flight := layer.fly_card(_card(), Rect2(Vector2(500.0, 200.0), Vector2(150.0, 240.0)), stack)
	layer.fly_card(_card(), Rect2(Vector2(700.0, 200.0), Vector2(150.0, 240.0)), stack)
	layer.land_all()
	assert_true(flight.is_landed())
	assert_eq(layer.get_flight_count(), 0)
	assert_eq(stack.get_shown_count(), 5)
	AnimationCoordinator.skip_animations = true
	assert_null(layer.fly_card(_card(), Rect2(Vector2(500.0, 200.0), Vector2(150.0, 240.0)), stack),
			"skipped: no flight")
	assert_eq(stack.incoming, 0, "landed at once")


func test_a_flight_cut_short_still_hands_its_card_over() -> void:
	var stack := _stack()
	stack.count = 3
	var layer := CardFlightLayer.new()
	add_child(layer)
	layer.fly_card(_card(), Rect2(Vector2(500.0, 200.0), Vector2(150.0, 240.0)), stack)
	assert_eq(stack.get_shown_count(), 2)
	layer.free()  # the screen left mid-flight
	assert_eq(stack.get_shown_count(), 3, "the count can't stay short")
	assert_false(stack.is_bumping(), "no bump for a card that never landed")

class_name DeckSystem
extends Node

## Manages the player's deck and hand.
## Hearthstone-style: draw opening hand, draw 1/turn, no reshuffle,
## cards persist in hand, 1 play per turn (a card may use none: Pop-up).

const DEFAULT_OPENING_HAND_SIZE: int = 4
const DRAW_PER_TURN: int = 1

var opening_hand_size: int = DEFAULT_OPENING_HAND_SIZE
const MAX_HAND_SIZE: int = 10

var draw_pile: Array[CardInstance] = []
var hand: Array[CardInstance] = []

## Plays of the turn used so far. A play uses its card's play cost (CardInstance.get_play_cost,
## 1 unless a card stat says otherwise), so a card that uses no play (a Pop-up placed as a new
## stall) leaves it unchanged.
var plays_used_this_turn: int = 0

## Plays the turn has (can be modified by skills: bonus plays).
var max_plays_per_turn: int = 1


func setup_deck(starting_deck: Array) -> void:
	## Initialize deck from hero's starting deck definition.
	## starting_deck: Array of {card_id: String, count: int}
	draw_pile.clear()
	hand.clear()
	for entry in starting_deck:
		var card_id: String = entry.get("card_id", "")
		var count: int = entry.get("count", 1)

		var card_def = ContentRegistry.get_card_definition(card_id)
		if card_def:
			for i in count:
				var instance = CardInstance.new(card_def)
				instance.location = CardInstance.Location.DECK
				draw_pile.append(instance)
		else:
			push_warning("DeckSystem: Card not found: " + card_id)

	_shuffle_draw_pile()
	draw_cards(opening_hand_size)
	print("DeckSystem: Deck initialized with %d cards (%d in hand)" % [draw_pile.size() + hand.size(), hand.size()])


func setup_from_instances(cards: Array[CardInstance]) -> void:
	## Initialize deck from existing CardInstance objects (for persistent deck).
	## Skips removed cards (e.g. played relics).
	draw_pile.clear()
	hand.clear()

	for card in cards:
		if card.location == CardInstance.Location.REMOVED:
			continue
		card.location = CardInstance.Location.DECK
		draw_pile.append(card)

	_shuffle_draw_pile()
	draw_cards(opening_hand_size)
	print("DeckSystem: Deck initialized from %d persistent cards (%d in hand)"
			% [draw_pile.size() + hand.size(), hand.size()])


func draw_cards(count: int = DRAW_PER_TURN) -> int:
	## Draw cards from draw pile to hand. Stops at MAX_HAND_SIZE or when the
	## draw pile is empty (no reshuffle). Returns how many cards were drawn.
	var drawn: int = 0
	for i in count:
		if hand.size() >= MAX_HAND_SIZE:
			break
		if draw_pile.is_empty():
			break

		var card = draw_pile.pop_back()
		card.location = CardInstance.Location.HAND
		hand.append(card)
		drawn += 1
		EventBus.card_drawn.emit(card)
	return drawn


func get_plays_left() -> int:
	## Plays of the turn not used yet (the End gong shows them).
	return maxi(max_plays_per_turn - plays_used_this_turn, 0)


func can_play_card(card: CardInstance, play_cost: int = CardInstance.DEFAULT_PLAY_COST) -> bool:
	## Whether the card is in hand and the turn has play_cost plays left (a 0-cost play
	## always fits, even once every play is spent).
	if card not in hand:
		return false
	return play_cost <= get_plays_left()


func play_card(card: CardInstance, play_cost: int = CardInstance.DEFAULT_PLAY_COST) -> bool:
	## Play a card from hand (moves it to its post-play location), using play_cost plays
	## of the turn (GameSession.get_play_cost). Returns true if successful.
	if not can_play_card(card, play_cost):
		return false

	hand.erase(card)

	var card_type: String = card.get_card_type()
	if card_type == "relic":
		card.location = CardInstance.Location.REMOVED
	elif card_type == "spell":
		card.location = CardInstance.Location.DISCARD
	else:
		# Stalls, and Imps while they are on their stall (ImpSystem discards a removed one)
		card.location = CardInstance.Location.PLAYED

	plays_used_this_turn += play_cost

	EventBus.card_played.emit(card)
	return true


func start_turn() -> void:
	## Called at the start of each turn: draw a card and reset play limit.
	plays_used_this_turn = 0
	max_plays_per_turn = 1
	draw_cards(DRAW_PER_TURN)


func _shuffle_draw_pile() -> void:
	GameRng.shuffle(GameRng.DECK, draw_pile)


func get_hand_size() -> int:
	return hand.size()


func get_draw_pile_size() -> int:
	return draw_pile.size()


func get_all_cards() -> Array[CardInstance]:
	## Returns all cards across draw_pile and hand.
	var all_cards: Array[CardInstance] = []
	all_cards.append_array(draw_pile)
	all_cards.append_array(hand)
	return all_cards

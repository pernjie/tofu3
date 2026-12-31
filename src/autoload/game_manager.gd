extends Node

## Global game state manager.
## Tracks current run state including hero, tokens, reputation.

var current_hero: HeroDefinition
var tokens: int = 0
var reputation: int = 0
var current_level_number: int = 0
var persistent_data: Dictionary = {}  # Run-scoped persistent state for skills (e.g. cross-level growth)
var reputation_lost_this_level: bool = false  # True if reputation decreased at any point during this level

# Run state
var current_run: RunState = null

# Run statistics (for end screens)
var run_stats: Dictionary = {
	"guests_ascended": 0,
	"guests_descended": 0,
	"levels_completed": 0
}


class RunState:
	var run_definition: RunDefinition
	var hero: HeroDefinition
	var current_act: int = 1
	var current_level_index: int = 0
	var is_boss_level: bool = false
	## The run's persistent deck. Change it only through add_card / add_cards / remove_card, which
	## emit EventBus.deck_changed (views of the deck never refresh it by hand).
	var deck: Array[CardInstance] = []
	var relics_on_board: Dictionary = {}  # Vector2i -> { "definition": RelicDefinition, "persistent_state": Dictionary }
	## Guest group / boss chosen for the upcoming level (RunProgression.prepare_level):
	## { "level_id": String, "group_index": int, "boss_id": String }
	var level_plan: Dictionary = {}
	## Each act's boss, rolled once at run start (RunProgression.roll_act_bosses) so the
	## UI can preview it from Night 1: { act number (int): boss guest id (String) }.
	var act_bosses: Dictionary = {}
	var run_seed: int = 0

	func _init(run_def: RunDefinition, hero_def: HeroDefinition) -> void:
		run_definition = run_def
		hero = hero_def
		current_act = 1
		current_level_index = 0
		is_boss_level = false

	func get_current_level_id() -> String:
		return run_definition.get_level_id(current_act, current_level_index, is_boss_level)

	func advance_to_next_level() -> void:
		## Move to the next level in the run.
		if is_boss_level:
			# Move to next act
			current_act += 1
			current_level_index = 0
			is_boss_level = false
		else:
			current_level_index += 1
			var levels_in_act = run_definition.get_levels_in_act(current_act)
			if current_level_index >= levels_in_act:
				# Completed all regular levels, boss is next
				is_boss_level = true

	func is_final_boss() -> bool:
		return is_boss_level and current_act >= run_definition.get_total_acts()

	## Puts `card` in the persistent deck (location DECK) and emits EventBus.deck_changed.
	func add_card(card: CardInstance) -> void:
		var cards: Array[CardInstance] = [card]
		add_cards(cards)

	## Puts every card in the persistent deck (location DECK), emitting EventBus.deck_changed once.
	func add_cards(cards: Array[CardInstance]) -> void:
		if cards.is_empty():
			return
		for card in cards:
			card.location = CardInstance.Location.DECK
			deck.append(card)
		EventBus.deck_changed.emit(deck)

	## Takes `card` out of the persistent deck for good (location REMOVED) and emits
	## EventBus.deck_changed. False (and no signal) when the card isn't in the deck.
	func remove_card(card: CardInstance) -> bool:
		if not card in deck:
			return false
		deck.erase(card)
		card.location = CardInstance.Location.REMOVED
		EventBus.deck_changed.emit(deck)
		return true

	func owns_card(card_id: String) -> bool:
		## Whether the player owns a card with this id: in the run's deck (draw
		## pile, hand, discard; a placed relic's card stays in the deck as REMOVED)
		## or placed on the street (relics_on_board).
		for card in deck:
			if card.definition and card.definition.id == card_id:
				return true
		for pos in relics_on_board:
			var saved: Variant = relics_on_board[pos]
			var def: Variant = saved.get("definition") if saved is Dictionary else null
			if def is CardDefinition and (def as CardDefinition).id == card_id:
				return true
		return false

	func can_gain_card(card_def: CardDefinition) -> bool:
		## Whether card_def may be offered to or given to the player. Unique cards
		## (relics, CardDefinition.is_unique) only while not owned. Every relic
		## offer source (the shop, future rewards and events) filters through here.
		return card_def != null and (not card_def.is_unique() or not owns_card(card_def.id))


func start_run(hero_id: String, run_id: String = "standard_run") -> void:
	## Initialize a new run with the given hero.
	current_hero = ContentRegistry.get_definition("heroes", hero_id)
	if not current_hero:
		push_error("Hero not found: " + hero_id)
		return

	var run_def = ContentRegistry.get_definition("runs", run_id)
	if not run_def:
		push_error("Run not found: " + run_id)
		return

	current_run = RunState.new(run_def, current_hero)

	tokens = current_hero.starting_stats.get("tokens", 10)
	reputation = current_hero.starting_stats.get("reputation", 10)
	current_level_number = 1

	# Reset persistent data and stats
	persistent_data = {}
	run_stats = {
		"guests_ascended": 0,
		"guests_descended": 0,
		"levels_completed": 0
	}

	print("GameManager: Started run with hero '%s' (Tokens: %d, Reputation: %d)" % [hero_id, tokens, reputation])

	# Initialize persistent deck from hero's starting deck
	var starting: Array[CardInstance] = []
	for entry in current_hero.starting_deck:
		var card_id: String = entry.get("card_id", "")
		var count: int = entry.get("count", 1)

		var card_def = ContentRegistry.get_card_definition(card_id)
		if card_def:
			for i in count:
				starting.append(CardInstance.new(card_def))
		else:
			push_warning("GameManager: Card not found for deck: " + card_id)
	current_run.add_cards(starting)

	print("GameManager: Initialized persistent deck with %d cards" % current_run.deck.size())


func add_tokens(amount: int) -> void:
	## Add tokens to the player.
	var old_val = tokens
	tokens += amount
	EventBus.tokens_changed.emit(old_val, tokens)


func spend_tokens(amount: int) -> bool:
	## Spend tokens. Returns true if player had enough.
	if tokens < amount:
		return false
	var old_val = tokens
	tokens -= amount
	EventBus.tokens_changed.emit(old_val, tokens)
	return true


func change_reputation(amount: int) -> void:
	## Change reputation by amount (can be negative).
	var old_val = reputation
	reputation += amount
	reputation = max(0, reputation)
	if reputation < old_val:
		reputation_lost_this_level = true
	EventBus.reputation_changed.emit(old_val, reputation)

	# Emit only when reputation first reaches 0, so several losses resolved in
	# the same phase (e.g. two descents) end the level once.
	if reputation <= 0 and old_val > 0:
		EventBus.level_lost.emit()


func is_game_over() -> bool:
	## Check if the game is over (reputation reached 0).
	return reputation <= 0


func record_guest_ascended() -> void:
	run_stats.guests_ascended += 1


func record_guest_descended() -> void:
	run_stats.guests_descended += 1


func reset_level_state() -> void:
	## Reset per-level tracking. Called when a new level begins.
	reputation_lost_this_level = false


func record_level_completed() -> void:
	run_stats.levels_completed += 1

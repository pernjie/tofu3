extends RefCounted

## Bot policies for the headless simulator.
##
##   greedy        plays the highest-scoring legal card every time it can
##                 (upgrades > new stalls covering demanded needs > Imps on the
##                 best-serving stall without one > relics > spells; a play that
##                 uses none of the turn's plays, a Pop-up placed new, before
##                 any that uses one), buys the
##                 best affordable shop cards, first option
##                 on every choice. Marked slots (SlotStatusSystem, the Hustler's
##                 spots) count by the Fulfillment their statuses give a stall
##                 there: stalls and Merges go to good spots, relics to bad ones.
##   random_legal  uniformly random legal play (ends the turn 20% of the
##                 time), random shop actions, random choices.
##
## All randomness comes from the bot's own RandomNumberGenerator, seeded from
## the run seed, so bot decisions never consume GameRng streams.

const POLICIES: Array[String] = ["greedy", "random_legal"]
const RARITY_SCORE: Dictionary = {"common": 1, "rare": 2, "epic": 3, "legendary": 4}
const RANDOM_END_TURN_CHANCE: float = 0.2
const RANDOM_SHOP_STOP_CHANCE: float = 0.35
const MAX_SHOP_STEPS: int = 12
## Score per point of Fulfillment a marked slot gives the stall on it.
const SPOT_FULFILLMENT_WEIGHT: float = 1.5
## An Imp play (_imp_score): the base, the score per point of Fulfillment of the stall it
## goes on, and the score of one that would replace an Imp already there.
const IMP_SCORE: float = 9.5
const IMP_FULFILLMENT_WEIGHT: float = 0.75
const IMP_REPLACE_SCORE: float = 0.5
## Added to a play that uses none of the turn's plays (GameSession.get_play_cost 0: a Pop-up
## placed on an empty slot), so it goes before every play that uses one: it never takes the
## play another card needs, and once the play is spent it is the only kind left.
const FREE_PLAY_BONUS: float = 100.0

var name: String
var rng := RandomNumberGenerator.new()


func _init(policy_name: String, run_seed: int) -> void:
	assert(policy_name in POLICIES, "unknown policy " + policy_name)
	name = policy_name
	rng.seed = ("bot/%s/%d" % [policy_name, run_seed]).hash()


func make_choice_provider() -> BotChoiceProvider:
	if name == "greedy":
		return BotChoiceProvider.new(BotChoiceProvider.Policy.FIRST)
	return BotChoiceProvider.new(BotChoiceProvider.Policy.RANDOM, rng.randi())


# =============================================================================
# Level play
# =============================================================================

func choose_action(session: GameSession, actions: Array[Dictionary]) -> Dictionary:
	## Pick one of session.get_legal_actions(), or {} to end the turn.
	if actions.is_empty():
		return {}
	if name == "random_legal":
		if rng.randf() < RANDOM_END_TURN_CHANCE:
			return {}
		return actions[rng.randi_range(0, actions.size() - 1)]
	var best: Dictionary = {}
	var best_score := -INF
	for action in actions:
		var score := _score(session, action)
		if session.get_play_cost(action.card, action.target) == 0:
			score += FREE_PLAY_BONUS
		if score > best_score:
			best_score = score
			best = action
	return best


func _score(session: GameSession, action: Dictionary) -> float:
	var card: CardInstance = action.card
	var def := card.definition
	if def is StallDefinition:
		var pos: Vector2i = action.target
		var spot := _spot_fulfillment(session, pos) * SPOT_FULFILLMENT_WEIGHT
		if BoardSystem.get_stall_at(pos):
			return 20.0 + spot
		# Prefer slots whose walkway tile guests reach early on the route.
		var front := BoardSystem.board.get_tile_in_front_of(pos)
		var earliest := 999
		if front:
			for path in BoardSystem.board.paths:
				var idx := path.get_tile_index(front)
				if idx >= 0:
					earliest = mini(earliest, idx)
		return 11.0 + _need_demand(def.need_type) * 0.5 - earliest * 0.1 + spot
	if def is RelicDefinition:
		return 9.0 - _spot_fulfillment(session, action.target) * SPOT_FULFILLMENT_WEIGHT
	if def is ImpDefinition:
		return _imp_score(session, BoardSystem.get_stall_at(action.target))
	if def is SpellDefinition:
		return 6.0
	return 0.0


func _imp_score(session: GameSession, stall: StallInstance) -> float:
	## An Imp goes on the stall that serves the most (Fulfillment, a good spot included),
	## after the turn's best stall play: it makes a built stall meet more guests, so building
	## comes first (500 Hustler seeds: 2.836 Nights won, against 2.738 ranking it with new
	## stalls and 2.816 playing it only as a last resort). Replacing an Imp wastes the play:
	## barely better than ending the turn.
	if session.imp_system.get_imps(stall).size() >= stall.get_max_imps():
		return IMP_REPLACE_SCORE
	return IMP_SCORE + stall.get_fulfillment() * IMP_FULFILLMENT_WEIGHT


static func _spot_fulfillment(session: GameSession, pos: Vector2i) -> float:
	## The flat Fulfillment the statuses marked on `pos` give a stall there (their
	## "fulfillment" add modifiers, per initial stack), read from the data, never by id.
	var total := 0.0
	for status_def: StatusEffectDefinition in session.slot_status_system.get_marks().get(pos, []):
		for mod: Dictionary in status_def.stat_modifiers:
			if mod.get("stat") == "fulfillment" and mod.get("operation", "add") == "add":
				total += float(mod.get("value_per_stack", mod.get("value", 0))) * status_def.initial_stacks
	return total


func _need_demand(need_type: String) -> int:
	var demand := 0
	for guest in BoardSystem.active_guests:
		if need_type == "any" or guest.get_remaining_need(need_type) > 0:
			demand += 1
	for guest_def in BoardSystem.guest_queue:
		if need_type == "any" or guest_def.base_needs.has(need_type):
			demand += 1
	return demand


# =============================================================================
# Shop (interlude)
# =============================================================================

func do_shop(shop: ShopSystem) -> Array[String]:
	## Spend tokens in the interlude shop. Returns a log of actions taken.
	var entries: Array[String] = []
	if name == "greedy":
		_greedy_shop(shop, entries)
	else:
		_random_shop(shop, entries)
	return entries


func _greedy_shop(shop: ShopSystem, entries: Array[String]) -> void:
	while true:
		var best := -1
		var best_score := -INF
		for i in shop.get_offerings().size():
			var offering: ShopOffering = shop.get_offering(i)
			if offering == null or offering.is_enhancement() or not shop.can_afford_offering(i):
				continue
			var score: float = RARITY_SCORE.get(offering.card.definition.rarity, 0) * 10.0 - offering.get_price()
			if offering.card.definition is StallDefinition:
				score += 5.0
			if score > best_score:
				best_score = score
				best = i
		if best < 0:
			break
		var card_id: String = shop.get_offering(best).card.definition.id
		if not shop.purchase_card(best):
			break
		entries.append("buy:%s" % card_id)
	for i in shop.get_offerings().size():
		var offering: ShopOffering = shop.get_offering(i)
		if offering and offering.is_enhancement() and shop.can_afford_offering(i):
			_buy_enhancement(shop, i, 0, entries)


func _random_shop(shop: ShopSystem, entries: Array[String]) -> void:
	for _step in MAX_SHOP_STEPS:
		if rng.randf() < RANDOM_SHOP_STOP_CHANCE:
			return
		var options: Array[Array] = []  # [kind, slot]
		for i in shop.get_offerings().size():
			if shop.can_afford_offering(i):
				options.append(["enhance" if shop.get_offering(i).is_enhancement() else "buy", i])
		if shop.can_afford_reroll():
			options.append(["reroll", -1])
		if shop.can_remove_card() and GameManager.current_run.deck.size() > 1:
			options.append(["remove", -1])
		if options.is_empty():
			return
		var pick: Array = options[rng.randi_range(0, options.size() - 1)]
		match pick[0]:
			"buy":
				var card_id: String = shop.get_offering(pick[1]).card.definition.id
				if shop.purchase_card(pick[1]):
					entries.append("buy:%s" % card_id)
			"enhance":
				_buy_enhancement(shop, pick[1], -1, entries)
			"reroll":
				if shop.reroll():
					entries.append("reroll")
			"remove":
				var deck: Array[CardInstance] = GameManager.current_run.deck
				var card: CardInstance = deck[rng.randi_range(0, deck.size() - 1)]
				var card_id := card.definition.id
				if shop.remove_card(card):
					entries.append("remove:%s" % card_id)


func _buy_enhancement(shop: ShopSystem, slot: int, card_index: int, entries: Array[String]) -> void:
	## card_index -1 = random eligible card.
	var enhancement := shop.begin_enhancement_purchase(slot)
	if enhancement == null:
		return
	var eligible := shop.get_eligible_cards(enhancement)
	if eligible.is_empty():
		shop.cancel_enhancement_purchase()
		return
	var index := card_index if card_index >= 0 else rng.randi_range(0, eligible.size() - 1)
	var card := eligible[index]
	if shop.complete_enhancement_purchase(card):
		entries.append("enhance:%s>%s" % [enhancement.id, card.definition.id])

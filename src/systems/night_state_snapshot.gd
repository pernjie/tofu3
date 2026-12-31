# src/systems/night_state_snapshot.gd
class_name NightStateSnapshot
extends RefCounted

## A canonical text snapshot of the gameplay state that carries from one turn of a Night
## to the next, taken at the end of a turn (after TURN_END). Two equal snapshots mean the
## street is in the same state, with the same future, at both turns: NightLoopDetector
## uses this for TurnSystem's fast-forward to Dawn.
##
## Equal snapshots must imply an equal future (no false positives); a field that differs
## without mattering only delays a fast-forward, so when in doubt a field is included.
##
## Built generically where the state lives on objects: every script variable of every
## guest, stall and relic on the street (BaseInstance and its subclasses) is encoded by
## reflection (_Encoder), recursively through what it owns (modifier stacks and their
## modifiers, status effect instances with stacks and decay grace, skill instances with
## their state, is_active and parameter overrides) plus its metadata (exit_type). A new
## field on an instance class is therefore covered without touching this file. References
## to other entities are encoded as their instance ids, definitions as their ids and tiles
## as their positions.
##
## System state that is not on an instance is listed here, one entry per system:
##   - TurnSystem: whether Midnight has struck, the Midnight threshold fraction.
##   - BoardSystem: the guest queue and the Parade (beast queue), in order; the street's
##     guests in arrival order (processing order), stalls in placement order, relics.
##   - GameManager: Jade (tokens), Reputation, whether Reputation was lost this Night (the
##     flawless bonus) and the run's persistent skill data.
##   - TriggerSystem: whether each skill of each entity is registered (it fires).
##   - DeckSystem: the hand and the draw pile, in order (a turn draws from the pile).
##   - AuraSystem: Midnight-only auras' dormancy and every aura's holds (which source holds
##     which status on which target: a hold outlives its source's neighbours moving).
##   - The turn number, as far as skills read it: each skill condition that reads it gives
##     a turn signature (SkillCondition.get_turn_signature), e.g. the turn modulo an
##     every_n_turns period, so a periodic skill only matches a turn in the same phase.
##
## Left out, on purpose:
##   - The turn number itself (TurnSystem.current_turn): only the turn signatures above.
##     Likewise the turn Midnight struck on (DawnCutoff.midnight_turn): only the turn cap
##     reads it, and it no longer changes once snapshots are compared (after Midnight).
##   - Instance fields in _LEFT_OUT_FIELDS: per-turn flags that the next turn clears before
##     anything reads them, so they never change the future. GuestInstance.arrived_this_turn
##     (the arrival rule) is cleared first thing in the next turn (TurnSystem._settle_arrivals);
##     keeping it would hold off the fast-forward one turn after every arrival.
##   - GameRng's stream states: NightLoopDetector instead discards earlier snapshots
##     whenever a turn drew from a stream, since a repeat after a dice roll proves nothing.
##   - IdGenerator's counters: ids of entities still on the street are in the snapshot;
##     ids yet to be handed out never change how the street plays.
##   - DeckSystem's per-turn play count and play limit: start_turn() resets both before
##     anything reads them. The run's played and discarded cards: they never return during
##     a Night (no reshuffle).
##   - TriggerSystem's pending deferred requests (cleared by the next top-level trigger,
##     read only right after a card play) and its depth bookkeeping (empty between turns).
##   - StatusEffectSystem's tracked entities: derived from the entities' statuses.
##   - The board (lanes, tiles, route): fixed for the Night.
##   - Run statistics (guests ascended / drifted back): end-screen counters only.
##   - Visual state (BoardView, AnimationCoordinator, TileOccupancyManager).


## Class name -> script variables the encoder skips (see "Left out, on purpose" above).
const _LEFT_OUT_FIELDS: Dictionary = {
	"GuestInstance": ["arrived_this_turn"],
}


static func capture(board_system, turn: int) -> String:
	## The snapshot of the Night at the end of turn `turn`, as canonical text.
	var encoder := _Encoder.new()
	var entities: Array[BaseInstance] = []
	entities.append_array(board_system.active_guests)
	entities.append_array(board_system.get_all_stalls())
	entities.append_array(board_system.get_all_relics())

	var guests: Array = []
	for guest in board_system.active_guests:
		guests.append(encoder.encode_entity(guest))
	var stalls: Array = []
	for pos in board_system.stalls:
		stalls.append([pos, encoder.encode_entity(board_system.stalls[pos])])
	var relics: Array = []
	var relic_positions: Array = board_system.relics.keys()
	relic_positions.sort()
	for pos in relic_positions:
		relics.append([pos, encoder.encode_entity(board_system.relics[pos])])

	var state: Array = [
		["night", TurnSystem.is_after_midnight(), TurnSystem.midnight_threshold_fraction],
		["queue", _definition_ids(board_system.guest_queue)],
		["parade", _definition_ids(board_system.beast_queue)],
		["economy", GameManager.tokens, GameManager.reputation, GameManager.reputation_lost_this_level,
			encoder.encode(GameManager.persistent_data)],
		["turn_signatures", _turn_signatures(entities, turn)],
		["guests", guests],
		["stalls", stalls],
		["relics", relics],
		["deck", _deck(board_system.deck_system, encoder)],
		["auras", board_system.aura_system.get_state_snapshot() if board_system.aura_system else []],
	]
	return var_to_str(state)


static func _definition_ids(queue: Array) -> Array:
	var ids: Array = []
	for def in queue:
		ids.append(def.id if def else "")
	return ids


static func _turn_signatures(entities: Array[BaseInstance], turn: int) -> Array:
	## [entity id, skill id, condition index, signature] for every skill condition on the
	## street that reads the turn number (SkillCondition.get_turn_signature not null).
	var signatures: Array = []
	for entity in entities:
		for skill: SkillInstance in entity.skill_instances:
			if not skill.definition:
				continue
			var conditions := skill.definition.get_condition_objects()
			for i in conditions.size():
				var signature: Variant = conditions[i].get_turn_signature(skill, turn)
				if signature != null:
					signatures.append([entity.instance_id, skill.definition.id, i, signature])
	return signatures


static func _deck(deck_system: DeckSystem, encoder: _Encoder) -> Array:
	if not deck_system:
		return []
	var hand: Array = []
	for card in deck_system.hand:
		hand.append(encoder.encode_card(card))
	var draw_pile: Array = []
	for card in deck_system.draw_pile:
		draw_pile.append(encoder.encode_card(card))
	return [hand, draw_pile]


class _Encoder:
	## Turns live objects into plain, comparable values (arrays, ints, strings...).
	## Entities and cards are encoded where they are listed (encode_entity, encode_card)
	## and referenced by id everywhere else. Any other object (status effect instances,
	## skill instances, modifiers, modifier stacks) is encoded in full the first time it is
	## met and as ["obj", n] (its order of first encounter) after that, so shared and
	## cyclic references (a modifier's source status) stay finite and deterministic.

	var _seen: Dictionary = {}  # Object -> index of first encounter

	func encode_entity(entity: BaseInstance) -> Array:
		var registered: Array = []
		for skill: SkillInstance in entity.skill_instances:
			registered.append(TriggerSystem.is_registered(skill))
		return [_class_name(entity), _fields(entity), ["registered", registered]]

	func encode_card(card: CardInstance) -> Array:
		return [_class_name(card), _fields(card)]

	func encode(value: Variant) -> Variant:
		match typeof(value):
			TYPE_ARRAY:
				var items: Array = []
				for item in value:
					items.append(encode(item))
				return items
			TYPE_DICTIONARY:
				# Iteration order is kept: game code iterates dictionaries in it.
				var pairs: Array = []
				for key in value:
					pairs.append([encode(key), encode(value[key])])
				return ["dict", pairs]
			TYPE_CALLABLE:
				return null if (value as Callable).is_null() else ["callable", str(value)]
			TYPE_OBJECT:
				return _encode_object(value)
			_:
				return value

	func _encode_object(obj: Object) -> Variant:
		if obj == null or not is_instance_valid(obj):
			return null
		if obj is BaseInstance:
			return ["ref", (obj as BaseInstance).instance_id]
		if obj is CardInstance:
			return ["card", (obj as CardInstance).instance_id]
		if obj is BaseDefinition:
			return ["def", _class_name(obj), (obj as BaseDefinition).id]
		if obj is Resource:
			return ["res", (obj as Resource).resource_path]
		if obj is Tile:
			return ["tile", (obj as Tile).position]
		if obj is Node:
			return ["node", str((obj as Node).name)]
		if _seen.has(obj):
			return ["obj", _seen[obj]]
		_seen[obj] = _seen.size()
		return [_class_name(obj), _fields(obj)]

	func _fields(obj: Object) -> Array:
		## Every script variable of obj (inherited ones included) and its metadata.
		var fields: Array = []
		var left_out: Array = NightStateSnapshot._LEFT_OUT_FIELDS.get(_class_name(obj), [])
		for prop in obj.get_property_list():
			if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and prop.name not in left_out:
				fields.append([prop.name, encode(obj.get(prop.name))])
		var metas: Array = obj.get_meta_list()
		metas.sort()
		for meta in metas:
			fields.append(["meta:" + str(meta), encode(obj.get_meta(meta))])
		return fields

	static func _class_name(obj: Object) -> String:
		var script: Script = obj.get_script()
		if script and not script.get_global_name().is_empty():
			return script.get_global_name()
		return obj.get_class()

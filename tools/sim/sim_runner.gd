extends RefCounted

## Plays full seeded runs headlessly: interlude shop -> level -> shop -> ...
## until victory or defeat, through RunProgression + GameSession with a bot
## policy, checking Layer 2 invariants every phase.
##
## Every run produces a deterministic run hash: SHA-256 over a trace of
## per-turn state snapshots (tokens, reputation, guests with instance ids,
## needs, money and statuses, stalls, relics, hand, queue), every play, choice
## and shop action, each level result and the GameRng stream states. Same seed
## + same policy => same hash, or something is nondeterministic.
##
## Usage (from a coroutine, with a Node in the tree to host GameSession):
##   var runner = SimRunner.new(host_node)
##   var result: Dictionary = await runner.run(seed, "greedy")

const InvariantChecker = preload("res://test/helpers/invariant_checker.gd")
const BotPolicy = preload("res://tools/sim/bot_policy.gd")
const ErrorCounter = preload("res://tools/sim/error_counter.gd")

## Plays per turn are bounded by DeckSystem's limit; this only guards loops.
const MAX_PLAYS_PER_TURN: int = 10
## Headless Godot sleeps every frame because it cannot draw; turn processing
## yields once per play_batch(), so drop the sleep while simulating.
const FAST_FRAME_SLEEP_USEC: int = 1

var hero_id: String = "tamer"
var run_id: String = "standard_run"
var max_turns_per_level: int = 60
var max_levels: int = 50
## Keep the human-readable trace lines in the result (for diffing runs).
var keep_trace: bool = false

var _host: Node
var _hash: HashingContext
var _trace: PackedStringArray = []


func _init(host: Node) -> void:
	_host = host


func run(run_seed: int, policy_name: String) -> Dictionary:
	## Play one full run. Returns a result dictionary (see _new_result()).
	var started_usec := Time.get_ticks_usec()
	var saved_sleep := OS.low_processor_usage_mode_sleep_usec
	OS.low_processor_usage_mode_sleep_usec = FAST_FRAME_SLEEP_USEC
	var saved_skip := AnimationCoordinator.skip_animations
	AnimationCoordinator.skip_animations = true
	AnimationCoordinator.clear_batch()
	TriggerSystem.clear_all()
	var errors := ErrorCounter.new()
	OS.add_logger(errors)

	_hash = HashingContext.new()
	_hash.start(HashingContext.HASH_SHA256)
	_trace = PackedStringArray()

	var result := _new_result(run_seed, policy_name)
	var bot = BotPolicy.new(policy_name, run_seed)
	var choices: BotChoiceProvider = bot.make_choice_provider()

	if not RunProgression.start_run(hero_id, run_id, run_seed):
		result.outcome = "error"
		result.notes.append("could not start run")
	else:
		_record("run seed=%d policy=%s hero=%s run=%s" % [run_seed, policy_name, hero_id, run_id])
		while result.outcome == "":
			if result.levels.size() >= max_levels:
				result.outcome = "error"
				result.notes.append("run did not end within %d levels" % max_levels)
				break
			_shop(bot, result)
			var level := await _play_level(bot, choices, result)
			result.levels.append(level)
			if level.result == "":
				result.outcome = "error"
				break
			var outcome := RunProgression.complete_level(level.result == "won")
			_record("level_end %s %s -> %s tokens=%d rep=%d rng=%s" % [
				level.level_id, level.result, RunProgression.outcome_name(outcome),
				GameManager.tokens, GameManager.reputation, GameRng.get_state()])
			match outcome:
				RunProgression.Outcome.VICTORY:
					result.outcome = "victory"
				RunProgression.Outcome.DEFEAT:
					result.outcome = "defeat"

	OS.remove_logger(errors)
	AnimationCoordinator.skip_animations = saved_skip
	OS.low_processor_usage_mode_sleep_usec = saved_sleep
	BoardSystem.clear_level()
	BoardSystem.relics.clear()
	TriggerSystem.clear_all()

	result.choices = choices.history.size()
	result.errors = errors.errors
	result.warnings = errors.warnings
	result.error_samples = errors.error_samples
	result.warning_samples = errors.warning_samples
	result.final_tokens = GameManager.tokens
	result.final_reputation = GameManager.reputation
	for level in result.levels:
		result.turns += level.turns
		result.cards_played += level.cards_played
		result.invariant_violations += level.violations.size()
		if level.result == "won":
			result.levels_won += 1
		if level.hung:
			result.hangs += 1
	result.hash = _hash.finish().hex_encode()
	if keep_trace:
		result.trace = _trace
	result.elapsed_sec = (Time.get_ticks_usec() - started_usec) / 1000000.0
	return result


static func is_clean(result: Dictionary) -> bool:
	## No errors, invariant violations, hangs or driver failures.
	return result.errors == 0 and result.invariant_violations == 0 and result.hangs == 0 \
		and result.outcome in ["victory", "defeat"]


# =============================================================================
# Shop
# =============================================================================

func _shop(bot, result: Dictionary) -> void:
	var shop := ShopSystem.new()
	shop.setup(GameManager.current_run.hero.id)
	var offered: Array[String] = []
	for offering in shop.get_offerings():
		if offering == null:
			offered.append("-")
		elif offering.is_enhancement():
			offered.append("enh:%s:%d" % [offering.enhancement.id, offering.get_price()])
		else:
			offered.append("%s:%d" % [offering.card.definition.id, offering.get_price()])
	var actions: Array[String] = bot.do_shop(shop)
	result.shop_actions += actions.size()
	_record("shop level=%s offered=%s actions=%s tokens=%d deck=%d" % [
		GameManager.current_run.get_current_level_id(), ",".join(offered), ",".join(actions),
		GameManager.tokens, GameManager.current_run.deck.size()])


# =============================================================================
# Level
# =============================================================================

func _play_level(bot, choices: BotChoiceProvider, run_result: Dictionary) -> Dictionary:
	var run: GameManager.RunState = GameManager.current_run
	var level := {
		"level_id": run.get_current_level_id(), "group_id": _planned_group_id(run), "result": "",
		"turns": 0, "cards_played": 0, "violations": [], "hung": false, "tokens_end": 0, "reputation_end": 0,
	}
	var session := GameSession.new()
	session.name = "SimSession"
	session.choice_provider = choices
	_host.add_child(session)
	if not session.setup_level(null):
		run_result.notes.append("setup_level failed for %s" % level.level_id)
		_host.remove_child(session)
		session.free()
		return level

	var checker := InvariantChecker.new()
	# Full runs include every skill: token grants, reputation changes and
	# money-moving beasts are legitimate, so only the structural and
	# bookkeeping invariants apply.
	checker.strict_reputation = false
	checker.strict_tokens = false
	checker.strict_guest_money = false
	checker.attach()
	var choices_before := choices.history.size()
	session.start_level()

	while not session.is_level_over():
		if not await session.wait_for_player_action():
			level.hung = true
			checker.add_violation("driver", "TurnSystem did not reach PLAYER_ACTION")
			break
		if session.is_level_over():
			break
		if level.turns >= max_turns_per_level:
			checker.add_violation("driver", "level did not end within %d turns" % max_turns_per_level)
			break
		checker.check("player_action")
		_record(_snapshot("turn"))
		for _i in MAX_PLAYS_PER_TURN:
			var actions := session.get_legal_actions()
			var action: Dictionary = bot.choose_action(session, actions)
			if action.is_empty():
				break
			var card: CardInstance = action.card
			var played: bool = await session.play_card(card, action.target)
			_record("play %s -> %s ok=%s" % [card.definition.id, action.target, played])
			if not played:
				checker.add_violation("driver", "legal play rejected: %s -> %s" % [card.definition.id, action.target])
				break
			level.cards_played += 1
			if session.is_level_over():
				break
		for i in range(choices_before, choices.history.size()):
			var c: Dictionary = choices.history[i]
			_record("choice %s offered=%s chosen=%s" % [c.kind, ",".join(c.offered), c.chosen])
		choices_before = choices.history.size()
		checker.check("after player action")
		level.turns += 1
		if session.is_level_over():
			break
		session.end_turn()

	if not await session.settle():
		level.hung = true
		checker.add_violation("driver", "turn coroutine did not settle after the level ended")
	level.result = session.level_result
	checker.check_final()
	checker.detach()
	level.violations = checker.violations.duplicate()
	level.tokens_end = GameManager.tokens
	level.reputation_end = GameManager.reputation
	_record(_snapshot("final"))
	for v in checker.violations:
		_record("violation " + v)

	session.teardown()
	_host.remove_child(session)
	session.free()
	return level


static func _planned_group_id(run: GameManager.RunState) -> String:
	## Id of the guest group RunProgression planned for the current level ("" if none).
	## Reporting only: it is not part of the run hash.
	var plan := RunProgression.get_level_plan(run)
	var level_def: LevelDefinition = ContentRegistry.get_definition("levels", plan.get("level_id", ""))
	var index: int = plan.get("group_index", -1)
	if level_def == null or index < 0 or index >= level_def.guest_groups.size():
		return ""
	return level_def.guest_groups[index].get("id", "group_%d" % index)


# =============================================================================
# Hashing
# =============================================================================

func _record(line: String) -> void:
	_hash.update((line + "\n").to_utf8_buffer())
	if keep_trace:
		_trace.append(line)


func _snapshot(label: String) -> String:
	var parts: PackedStringArray = [
		label, "t%d" % TurnSystem.current_turn, "tok%d" % GameManager.tokens, "rep%d" % GameManager.reputation,
	]
	for guest in BoardSystem.active_guests:
		var statuses: PackedStringArray = []
		for effect in guest.status_effects:
			statuses.append("%s*%d" % [effect.definition.id, effect.stacks])
		parts.append("G[%s %s i%d m%d %s %s%s]" % [
			guest.instance_id, guest.definition.id, guest.path_index, guest.current_money,
			_dict_str(guest.current_needs), ",".join(statuses), " S" if guest.is_in_stall else ""])
	var stall_keys: Array = BoardSystem.stalls.keys()
	stall_keys.sort()
	for pos in stall_keys:
		var stall: StallInstance = BoardSystem.stalls[pos]
		parts.append("S[%s %s t%d s%d o%d]" % [
			pos, stall.definition.id, stall.current_tier, stall.current_stock, stall.current_occupants.size()])
	var relic_keys: Array = BoardSystem.relics.keys()
	relic_keys.sort()
	for pos in relic_keys:
		var relic: RelicInstance = BoardSystem.relics[pos]
		parts.append("R[%s %s %s]" % [pos, relic.definition.id, _dict_str(relic.persistent_state)])
	var hand: PackedStringArray = []
	var session_hand: Array = BoardSystem.deck_system.hand if BoardSystem.deck_system else []
	for card in session_hand:
		hand.append("%s#%s" % [card.definition.id, card.instance_id])
	var draw_pile_size: int = BoardSystem.deck_system.draw_pile.size() if BoardSystem.deck_system else -1
	parts.append("H[%s] D%d" % [",".join(hand), draw_pile_size])
	var queue: PackedStringArray = []
	for guest_def in BoardSystem.guest_queue + BoardSystem.beast_queue:
		queue.append(guest_def.id)
	parts.append("Q[%s]" % ",".join(queue))
	return " ".join(parts)


static func _dict_str(d: Dictionary) -> String:
	var keys := d.keys()
	keys.sort()
	var items: PackedStringArray = []
	for k in keys:
		items.append("%s=%s" % [k, d[k]])
	return "{%s}" % ",".join(items)


func _new_result(run_seed: int, policy_name: String) -> Dictionary:
	return {
		"seed": run_seed, "policy": policy_name, "hero": hero_id, "run": run_id,
		"outcome": "",  # victory | defeat | error
		"levels": [], "levels_won": 0, "turns": 0, "cards_played": 0, "choices": 0, "shop_actions": 0,
		"final_tokens": 0, "final_reputation": 0,
		"errors": 0, "warnings": 0, "error_samples": [], "warning_samples": [],
		"invariant_violations": 0, "hangs": 0, "notes": [],
		"hash": "", "elapsed_sec": 0.0,
	}

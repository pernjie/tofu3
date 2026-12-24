class_name BotChoiceProvider
extends ChoiceProvider

## Deterministic choices for tests and the headless simulator.
##
## Policies:
##   FIRST   always the first option
##   RANDOM  uniform pick from a private RandomNumberGenerator (seeded via
##           the constructor), so bot choices never consume GameRng streams
## scripted_choices: optional queue of option ids (GuestDefinition/CardDefinition id,
##   or the raw data for other values) consumed before the policy applies.
##   An id that is not offered is recorded as a script miss and falls back to
##   the policy.
## Every call is appended to history for assertions and run hashing.

enum Policy { FIRST, RANDOM }

var policy: Policy = Policy.FIRST
var scripted_choices: Array = []
var history: Array[Dictionary] = []  # { kind, offered: Array[String], chosen: String, scripted: bool }
var script_misses: int = 0

var _rng := RandomNumberGenerator.new()


func _init(p_policy: Policy = Policy.FIRST, rng_seed: int = 0) -> void:
	policy = p_policy
	_rng.seed = rng_seed


func choose(kind: String, prompt: String, options: Array[Dictionary]) -> Variant:
	var offered: Array[String] = []
	for option in options:
		offered.append(option_id(option.get("data")))
	var index := -1
	var scripted := false
	if not scripted_choices.is_empty():
		var wanted = scripted_choices.pop_front()
		index = offered.find(str(wanted))
		scripted = index >= 0
		if not scripted:
			script_misses += 1
	if index < 0 and not options.is_empty():
		index = 0 if policy == Policy.FIRST else _rng.randi_range(0, options.size() - 1)
	var chosen = options[index].get("data") if index >= 0 else null
	history.append({
		"kind": kind, "offered": offered, "chosen": option_id(chosen) if chosen != null else "",
		"scripted": scripted,
	})
	return chosen


static func option_id(data: Variant) -> String:
	if data is BaseDefinition:
		return data.id
	if data is CardInstance:
		return data.definition.id
	return str(data)

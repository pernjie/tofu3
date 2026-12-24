class_name ChoiceProvider
extends RefCounted

## Resolves player choices raised mid-action by deferred effects, e.g. a
## relic's on_place "discover" or the beast_call spell's "summon_beast_choice".
##
## GameSession awaits choose() during card play, so implementations may be
## coroutines (UiChoiceProvider waits for an overlay click) or return at once
## (BotChoiceProvider for tests and the simulator).
##
## options: Array of { "title": String, "description": String, "data": Variant }
## where data is already resolved (e.g. a GuestDefinition). choose() returns
## the chosen option's data, or null to pick nothing.

const KIND_DISCOVER: String = "discover"
const KIND_SUMMON_BEAST: String = "summon_beast_choice"


func choose(kind: String, prompt: String, options: Array[Dictionary]) -> Variant:
	push_error("ChoiceProvider.choose() not implemented by %s" % get_script().resource_path)
	return null

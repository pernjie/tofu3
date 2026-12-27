class_name NightProgress
extends RefCounted

## Read-only snapshot of the night's progress toward Midnight, for the Top HUD's Midnight state
## (TurnSystem.get_night_progress()). Built from the same counts TurnSystem's midnight check
## uses, so the HUD never re-implements the rule:
##
##   Midnight fires (in GUEST_SPAWN) once the core guests still queued drop to
##   midnight_threshold = floor(initial core guests * midnight_threshold_fraction).
##
## guests_until_midnight() is how many more core arrivals that takes. It reaches 0 only when
## Midnight has fired or fires at the coming midnight check (the core arrival that crossed the
## threshold has just spawned), so the HUD shows Midnight, never a 0 countdown.

var turn: int = 0
## Core guests still queued (not yet arrived).
var core_queued: int = 0
## Midnight fires once core_queued drops to this many (0 by default; the Midnight Bell raises it).
var midnight_threshold: int = 0
var after_midnight: bool = false


## Core guests still to arrive before Midnight fires (0 once it has, or is firing).
func guests_until_midnight() -> int:
	return 0 if after_midnight else maxi(core_queued - midnight_threshold, 0)


## Midnight has fired, or no core arrival is left before it fires.
func is_midnight() -> bool:
	return guests_until_midnight() == 0

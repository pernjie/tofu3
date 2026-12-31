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
## Core guests the night started with, and core guests still queued or on the street (the
## Night ends at Dawn once none is left). Presentation only: the time-of-day dial.
var core_total: int = 0
var core_left: int = 0


## Core guests still to arrive before Midnight fires (0 once it has, or is firing).
func guests_until_midnight() -> int:
	return 0 if after_midnight else maxi(core_queued - midnight_threshold, 0)


## Midnight has fired, or no core arrival is left before it fires.
func is_midnight() -> bool:
	return guests_until_midnight() == 0


## Where the night stands for the time-of-day dial: 0 at Dusk, 0.5 at Midnight, 1 at Dawn.
## Before Midnight it follows the core arrivals still needed to strike it; after, the core
## guests still out, against `core_left_at_midnight` (how many were out when it struck; the
## caller remembers it, <= 0 = use core_left, so the pointer sits on Midnight).
func night_fraction(core_left_at_midnight: int = 0) -> float:
	if not is_midnight():
		var span := maxi(core_total - midnight_threshold, 1)
		return 0.5 * clampf(1.0 - float(guests_until_midnight()) / float(span), 0.0, 1.0)
	var at_midnight := maxi(core_left_at_midnight, core_left)
	if at_midnight <= 0:
		return 1.0
	return 0.5 + 0.5 * clampf(1.0 - float(core_left) / float(at_midnight), 0.0, 1.0)

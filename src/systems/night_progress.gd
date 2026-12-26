class_name NightProgress
extends RefCounted

## Read-only snapshot of how far the night has gone, for the Top HUD's Moon Arc
## (TurnSystem.get_night_progress()). Built from the same counts TurnSystem's midnight check
## uses, so the HUD never re-implements the rule:
##
##   Midnight fires (in GUEST_SPAWN) once the core guests still queued drop to
##   floor(core_total * midnight_threshold_fraction), i.e. once `midnight_arrivals` core
##   guests have arrived. Dawn is the end of the night: no core guest left anywhere.
##
## moon_progress() maps that onto the arc: 0 = Dusk, 0.5 = the Midnight notch (reached exactly
## when midnight fires), 1 = Dawn. Before midnight the Moon tracks core arrivals against
## `midnight_arrivals`; after it, the share of the core guests left at midnight (queued or on
## the street) who have since arrived and gone.

const MIDNIGHT: float = 0.5

var turn: int = 0
## Core guests queued at level start.
var core_total: int = 0
## Core guests that have left the queue (spawned onto the street).
var core_arrived: int = 0
## Core arrivals that trigger midnight (core_total minus the threshold count).
var midnight_arrivals: int = 0
## Core guests not yet gone: still queued or on the street.
var core_left: int = 0
## core_left when midnight fired (0 before midnight).
var core_left_at_midnight: int = 0
var after_midnight: bool = false


## Core guests still to arrive before midnight fires (0 once it has).
func guests_until_midnight() -> int:
	return 0 if after_midnight else maxi(midnight_arrivals - core_arrived, 0)


## Position along the Dusk -> Midnight -> Dawn arc, in [0, 1].
func moon_progress() -> float:
	if after_midnight:
		if core_left_at_midnight <= 0:
			return 1.0
		var gone := 1.0 - float(core_left) / float(core_left_at_midnight)
		return MIDNIGHT + (1.0 - MIDNIGHT) * clampf(gone, 0.0, 1.0)
	if core_total <= 0:
		return 0.0
	if midnight_arrivals <= 0:
		return MIDNIGHT
	return MIDNIGHT * clampf(float(core_arrived) / float(midnight_arrivals), 0.0, 1.0)

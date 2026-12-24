class_name IdGenerator
extends RefCounted

## Deterministic, counter-based instance ids ("guest_12", "card_3", ...).
##
## One counter is shared by every entity type, so ids are unique across
## types (AuraSystem and BoardVisual key dictionaries by instance_id). The
## counter restarts on GameRng.seed_run(), i.e. at the start of every run, so
## the same seed and choices produce the same ids.

static var _next: int = 1


static func next_id(prefix: String) -> String:
	var id := "%s_%d" % [prefix, _next]
	_next += 1
	return id


static func reset() -> void:
	_next = 1


static func peek_next() -> int:
	## The number the next id will use (for tests/diagnostics).
	return _next

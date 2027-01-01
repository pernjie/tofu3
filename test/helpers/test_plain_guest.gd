# test/helpers/test_plain_guest.gd
extends RefCounted

## A test-only guest with no ability of its own: Food 3, Joy 3, 5 Coins, speed 1, a core
## Tier 1 guest (the Pilgrim's stats, without its first-serve bonus). For tests of stall,
## status and course mechanics that need a guest whose own skills add nothing, so a
## shipped guest gaining an ability never changes them. Registered straight into
## ContentRegistry; always pair register() with unregister().

const ID: String = "test_plain_guest"


static func definition() -> GuestDefinition:
	return GuestDefinition.from_dict({
		"id": ID,
		"tier": 1,
		"is_core_guest": true,
		"base_stats": {"needs": {"food": 3, "joy": 3}, "money": 5, "movement_speed": 1},
		"skills": [],
	})


static func register() -> void:
	ContentRegistry.guests[ID] = definition()


static func unregister() -> void:
	ContentRegistry.guests.erase(ID)

# test/integration/test_on_enter_stall_skills.gd
extends "res://test/helpers/test_base.gd"


class TestDrunkardDisruptiveEntrance:
	extends "res://test/helpers/test_base.gd"

	func test_resets_service_durations_for_other_guests():
		var drunkard = create_guest("drunkard")
		var other = create_guest("playful_child")
		var stall = create_stall("stone_stacking")
		register_guest(drunkard, Vector2i(2, 0))
		register_guest(other, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		# Simulate other guest mid-service
		other.is_in_stall = true
		other.current_stall = stall
		stall.add_occupant(other)
		other.service_turns_remaining = 1  # almost done

		fire_for("on_enter_stall", TriggerContext.create("on_enter_stall") \
			.with_guest(drunkard).with_stall(stall).with_source(drunkard),
			[drunkard, stall])

		# Service timer should be reset to full duration (base * multiplier)
		var base_duration = stall.get_service_duration()
		var multiplier = other.get_stat("service_duration_multiplier", 1)
		var expected = int(base_duration * multiplier)
		assert_eq(other.service_turns_remaining, expected,
			"Drunkard should reset other guests' service timers")

	func test_does_not_reset_guests_in_other_stalls():
		var drunkard = create_guest("drunkard")
		var same_stall_guest = create_guest("playful_child")
		var other_stall_guest = create_guest("playful_child")
		var stall = create_stall("footbath")
		var other_stall = create_stall("stone_stacking")
		register_guest(drunkard, Vector2i(2, 0))
		register_guest(same_stall_guest, Vector2i(2, 0))
		register_guest(other_stall_guest, Vector2i(4, 0))
		register_stall(stall, Vector2i(2, 1))
		register_stall(other_stall, Vector2i(4, 1))
		same_stall_guest.is_in_stall = true
		same_stall_guest.current_stall = stall
		stall.add_occupant(same_stall_guest)
		same_stall_guest.service_turns_remaining = 1
		other_stall_guest.is_in_stall = true
		other_stall_guest.current_stall = other_stall
		other_stall.add_occupant(other_stall_guest)
		other_stall_guest.service_turns_remaining = 1

		fire_for("on_enter_stall", TriggerContext.create("on_enter_stall") \
			.with_guest(drunkard).with_stall(stall).with_source(drunkard),
			[drunkard, stall])

		assert_eq(same_stall_guest.service_turns_remaining,
			int(stall.get_service_duration() * same_stall_guest.get_stat("service_duration_multiplier", 1)),
			"Guest in the Drunkard's stall should be reset")
		assert_eq(other_stall_guest.service_turns_remaining, 1,
			"Guest in another stall on the street should be untouched")

	func test_does_not_reset_triggering_guest():
		var drunkard = create_guest("drunkard")
		var stall = create_stall("stone_stacking")
		register_guest(drunkard, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		# Drunkard is the one entering — should not be affected
		drunkard.is_in_stall = true
		drunkard.current_stall = stall
		stall.add_occupant(drunkard)
		drunkard.service_turns_remaining = 1

		fire_for("on_enter_stall", TriggerContext.create("on_enter_stall") \
			.with_guest(drunkard).with_stall(stall).with_source(drunkard),
			[drunkard, stall])

		# Drunkard's timer should NOT be reset (the effect skips context.guest)
		assert_eq(drunkard.service_turns_remaining, 1,
			"Drunkard should not reset own service timer")


class TestBlockEntry:
	extends "res://test/helpers/test_base.gd"

	func test_block_entry_effect_sets_blocked():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("barley_tea")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		# Apply wet status to guest (grants wet_block_entry skill)
		BoardSystem.inflict_status(guest, "wet", 1)

		var context = TriggerContext.create("on_pre_enter_stall") \
			.with_guest(guest).with_stall(stall).with_source(guest) \
			.with_target(guest).with_entry_result()
		fire_for("on_pre_enter_stall", context, [guest, stall])

		assert_true(context.entry_result["blocked"],
			"Wet guest should have entry blocked")

	func test_non_wet_guest_not_blocked():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("barley_tea")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))
		# No wet status

		var context = TriggerContext.create("on_pre_enter_stall") \
			.with_guest(guest).with_stall(stall).with_source(guest) \
			.with_target(guest).with_entry_result()
		fire_for("on_pre_enter_stall", context, [guest, stall])

		assert_false(context.entry_result["blocked"],
			"Non-wet guest should not have entry blocked")

	func test_wet_guest_can_enter_after_expiry():
		var guest = create_guest("hungry_traveler")
		var stall = create_stall("barley_tea")
		register_guest(guest, Vector2i(2, 0))
		register_stall(stall, Vector2i(2, 1))

		# Apply wet with 1 stack
		BoardSystem.inflict_status(guest, "wet", 1)

		# Revoke to simulate expiry (status removed, granted skill revoked)
		BoardSystem.revoke_status(guest, "wet")

		# After expiry, entry should NOT be blocked
		var context = TriggerContext.create("on_pre_enter_stall") \
			.with_guest(guest).with_stall(stall).with_source(guest) \
			.with_target(guest).with_entry_result()
		fire_for("on_pre_enter_stall", context, [guest, stall])

		assert_false(context.entry_result.get("blocked", false),
			"Guest should enter stall after wet expires")

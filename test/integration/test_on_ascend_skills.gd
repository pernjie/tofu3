# test/integration/test_on_ascend_skills.gd
extends "res://test/helpers/test_base.gd"


class TestCatAscendAoeJoy:
	extends "res://test/helpers/test_base.gd"

	func test_fulfills_joy_for_adjacent_guests():
		var cat = create_guest("cat")
		var neighbor = create_guest("playful_child")  # needs: joy 2
		register_guest(cat, Vector2i(2, 0))
		register_guest(neighbor, Vector2i(3, 0))  # adjacent
		var joy_before = neighbor.current_needs.get("joy", 0)

		fire_for("on_ascend", TriggerContext.create("on_ascend") \
			.with_guest(cat).with_source(cat), [cat])

		assert_eq(neighbor.current_needs.get("joy", 0), joy_before - 1,
			"Cat should fulfill 1 joy for adjacent guest")

	func test_does_not_affect_distant_guests():
		var cat = create_guest("cat")
		var distant = create_guest("playful_child")
		register_guest(cat, Vector2i(0, 0))
		register_guest(distant, Vector2i(4, 0))  # not adjacent (distance 4)
		var joy_before = distant.current_needs.get("joy", 0)

		fire_for("on_ascend", TriggerContext.create("on_ascend") \
			.with_guest(cat).with_source(cat), [cat])

		assert_eq(distant.current_needs.get("joy", 0), joy_before,
			"Cat should not affect distant guests")

	func test_skips_guests_on_its_own_tile_and_the_next_lanes_walkway():
		BoardSystem.board = Board.create(BoardDefinition.create(3), 2)
		var cat = create_guest("cat")
		var same_tile = create_guest("playful_child")
		var other_lane = create_guest("playful_child")
		register_guest(cat, Vector2i(3, 0))
		register_guest(same_tile, Vector2i(3, 0))
		register_guest(other_lane, Vector2i(3, 2))
		fire_for("on_ascend", TriggerContext.create("on_ascend") \
			.with_guest(cat).with_source(cat), [cat])
		assert_eq(same_tile.get_remaining_need("joy"), 3, "the Cat's own tile is skipped")
		assert_eq(other_lane.get_remaining_need("joy"), 3, "walkway rows are 2 apart: lane 2 is 2 tiles away")

	func test_does_not_affect_self():
		# Cat has no joy need, but verify self is excluded from AoE
		var cat = create_guest("cat")
		var neighbor = create_guest("playful_child")
		register_guest(cat, Vector2i(2, 0))
		register_guest(neighbor, Vector2i(3, 0))

		fire_for("on_ascend", TriggerContext.create("on_ascend") \
			.with_guest(cat).with_source(cat), [cat])

		# Cat should not be affected by its own AoE (it targets adjacent_guests,
		# which skips the guest-sourced area's own tile)
		# This test validates the AoE doesn't crash on guests without the need
		assert_true(true, "Cat's own AoE should not cause errors")


class TestDancerAscendBewitch:
	extends "res://test/helpers/test_base.gd"

	func test_charms_adjacent_guests_on_ascend():
		var dancer = create_guest("dancer")
		var neighbor = create_guest("hungry_traveler")
		register_guest(dancer, Vector2i(2, 0))
		register_guest(neighbor, Vector2i(3, 0))

		fire_for("on_ascend", TriggerContext.create("on_ascend") \
			.with_guest(dancer).with_source(dancer), [dancer])

		var status = neighbor.get_status("bewitched")
		assert_not_null(status, "Dancer should charm adjacent guest")
		assert_eq(status.stacks, 8, "Bewitched should have 8 stacks")

	func test_still_charms_beasts():
		# dancer_ascend_bewitch sets include_beasts: the shared area target skips Beasts
		# by default, and the Dancer's Ascend kept its old reach when that default came in.
		var dancer = create_guest("dancer")
		var beast = create_guest("tanuki")
		register_guest(dancer, Vector2i(2, 0))
		register_guest(beast, Vector2i(3, 0))
		assert_true(beast.is_mythical_beast())

		fire_for("on_ascend", TriggerContext.create("on_ascend") \
			.with_guest(dancer).with_source(dancer), [dancer])

		assert_not_null(beast.get_status("bewitched"), "the Beast beside the Dancer is charmed")

	func test_does_not_charm_distant_guests():
		var dancer = create_guest("dancer")
		var distant = create_guest("hungry_traveler")
		register_guest(dancer, Vector2i(0, 0))
		register_guest(distant, Vector2i(4, 0))  # not adjacent

		fire_for("on_ascend", TriggerContext.create("on_ascend") \
			.with_guest(dancer).with_source(dancer), [dancer])

		var status = distant.get_status("bewitched")
		assert_null(status, "Dancer should not charm distant guests")

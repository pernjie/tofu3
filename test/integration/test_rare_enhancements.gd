# test/integration/test_rare_enhancements.gd
extends "res://test/helpers/enhancement_test_base.gd"

## The 2027-01-02 set's Rares (pass 2): Premium (+2 Fulfillment, +1 Fee), Lively (-1
## Fulfillment; Serve: 1 of the served need for one other guest within 1 tile) and Fusion
## (Serve: 1 of one of the guest's other needs, at random). Serves are raised through
## EventBus.guest_served (the real on_serve path, with the served need); the last class
## runs full Nights for Stocked and Service stalls. Their text, set and fit rules are in
## test_enhancements.gd.

const SLOT := Vector2i(3, 1)  # walkway (3, 0) in front; range 1 covers (2..4, 0)


class RareBase:
	extends "res://test/helpers/enhancement_test_base.gd"

	func stall_with(stall_id: String, enhancement_ids: Array, pos: Vector2i = SLOT) -> StallInstance:
		## stall_id deployed once per enhancement id (the first placed, the rest Merged), each
		## card carrying that one enhancement ("" = a plain card).
		var stall: StallInstance = null
		for id: String in enhancement_ids:
			stall = BoardSystem.deploy_stall(stall_def(stall_id), pos, enhanced_card(stall_id, id))
		return stall

	func guest_at(pos: Vector2i, needs: Dictionary) -> GuestInstance:
		var guest := create_guest("matchmaker")  # no skills
		guest.current_needs = needs.duplicate()
		guest.initial_needs = needs.duplicate()
		register_guest(guest, pos)
		return guest

	func serve(guest: GuestInstance, stall: StallInstance, need_type: String) -> void:
		## The stall's Serve: as ServeResolver.emit_serve_events raises it.
		EventBus.guest_served.emit(guest, stall, need_type)


class TestPremium:
	extends RareBase

	func test_plus_2_fulfillment_and_plus_1_fee():
		var stall := stall_with("smelly_tofu", ["premium"])
		assert_eq(stall.get_fulfillment(), 5, "3 + 2")
		assert_eq(stall.get_cost_to_guest(), 3, "2 + 1")

	func test_a_free_stall_gets_a_fee():
		var stall := stall_with("barley_tea", ["premium"])
		assert_eq(stall.get_fulfillment(), 3, "1 + 2")
		assert_eq(stall.get_cost_to_guest(), 1, "Free + 1: the Noble enters it now")

	func test_copies_stack():
		var stall := stall_with("smelly_tofu", ["premium", "premium", "premium"])
		assert_eq(stall.current_tier, 3)
		assert_eq(stall.get_fulfillment(), 11, "T3 5 + 3 x 2")
		assert_eq(stall.get_cost_to_guest(), 5, "2 + 3 x 1")

	func test_lands_on_top_of_becomes_the_average():
		## add_final: Shadow Puppets' "becomes the average" (a SET) doesn't erase the +2.
		stall_with("stone_stacking", [""], Vector2i(2, 1))
		stall_with("stone_stacking", [""], Vector2i(4, 1))
		var puppets := stall_with("shadow_puppets", ["premium"])
		fire("on_turn_start", TriggerContext.create("on_turn_start").with_amount(1))
		assert_eq(puppets.get_fulfillment(), 4, "average 2, + 2")

	func test_after_midnight_feast_the_fee_is_free_and_the_2_is_not_doubled():
		var stall := stall_with("mooncakes", ["premium"])
		fire("on_midnight", TriggerContext.create("on_midnight"))
		assert_eq(stall.get_fulfillment(), 4, "1 x 2, then + 2")
		assert_eq(stall.get_cost_to_guest(), 0, "becomes Free overrides the +1 Fee")


class TestLively:
	extends RareBase

	var served: GuestInstance

	func before_each():
		super.before_each()
		served = guest_at(Vector2i(3, 0), {"food": 5, "joy": 5})

	func test_minus_1_fulfillment():
		assert_eq(stall_with("stone_stacking", ["lively"]).get_fulfillment(), 1, "2 - 1")
		assert_eq(stall_with("ghost_stories", ["lively"], Vector2i(5, 1)).get_fulfillment(), 3, "4 - 1")

	func test_one_other_guest_gets_1_of_the_served_need():
		var stall := stall_with("stone_stacking", ["lively"])
		var behind := guest_at(Vector2i(2, 0), {"food": 3, "joy": 3})
		var ahead := guest_at(Vector2i(4, 0), {"food": 3, "joy": 3})
		serve(served, stall, "joy")
		assert_eq(behind.current_needs, {"food": 3, "joy": 2}, "the first guest in route order")
		assert_eq(ahead.current_needs, {"food": 3, "joy": 3}, "only one guest")
		assert_eq(served.current_needs, {"food": 5, "joy": 5}, "never the served guest")

	func test_it_picks_a_guest_with_that_need():
		var stall := stall_with("stone_stacking", ["lively"])
		var fed := guest_at(Vector2i(2, 0), {"food": 3, "joy": 0})
		var ahead := guest_at(Vector2i(4, 0), {"food": 3, "joy": 3})
		serve(served, stall, "joy")
		assert_eq(fed.current_needs, {"food": 3, "joy": 0}, "no Joy left: skipped, its Food untouched")
		assert_eq(ahead.get_remaining_need("joy"), 2)

	func test_a_seat_mate_counts():
		## Guests inside a stall stand on its walkway tile, so they are within 1 tile.
		var stall := stall_with("stone_stacking", ["lively"])
		var mate := guest_at(Vector2i(3, 0), {"food": 3, "joy": 3})
		serve(served, stall, "joy")
		assert_eq(mate.get_remaining_need("joy"), 2)

	func test_nobody_in_range_does_nothing():
		var stall := stall_with("stone_stacking", ["lively"])
		var far := guest_at(Vector2i(5, 0), {"food": 3, "joy": 3})
		serve(served, stall, "joy")
		assert_eq(far.get_remaining_need("joy"), 3)
		assert_push_error_count(0)

	func test_conch_widens_it_and_the_nearest_guest_goes_first():
		register_relic(create_relic("conch"), Vector2i(6, 1))
		var stall := stall_with("stone_stacking", ["lively"])
		var far := guest_at(Vector2i(1, 0), {"food": 3, "joy": 3})  # 2 tiles, first in route order
		var near := guest_at(Vector2i(4, 0), {"food": 3, "joy": 3})  # 1 tile
		serve(served, stall, "joy")
		assert_eq(near.get_remaining_need("joy"), 2, "nearest first")
		assert_eq(far.get_remaining_need("joy"), 3)
		near.current_needs["joy"] = 0
		serve(served, stall, "joy")
		assert_eq(far.get_remaining_need("joy"), 2, "2 tiles away is in reach with Conch")
		assert_eq(enhancement("lively").get_description(),
				"-1 Fulfillment. Serve: Fulfill 1 of the same need for another guest within 2 tiles.",
				"the card text shows the live reach")

	func test_an_any_stall_shares_the_need_it_served():
		var stall := stall_with("paper_offerings", ["lively"])
		var other := guest_at(Vector2i(2, 0), {"food": 3, "joy": 3})
		serve(served, stall, "food")
		assert_eq(other.current_needs, {"food": 2, "joy": 3}, "the need this visit served, not a new pick")

	func test_copies_each_pick_the_nearest_guest_still_in_need():
		var stall := stall_with("stone_stacking", ["lively", "lively"])
		assert_eq(stall.get_fulfillment(), 0, "T2 2 - 2: stacked copies can reach 0 (never below)")
		var behind := guest_at(Vector2i(2, 0), {"food": 3, "joy": 1})
		var ahead := guest_at(Vector2i(4, 0), {"food": 3, "joy": 3})
		serve(served, stall, "joy")
		assert_eq(behind.get_remaining_need("joy"), 0, "the first copy meets its Joy")
		assert_eq(ahead.get_remaining_need("joy"), 2, "so the second copy picks the next guest")

	func test_the_targets_statuses_apply():
		var stall := stall_with("stone_stacking", ["lively"])
		var other := guest_at(Vector2i(2, 0), {"food": 3, "joy": 5})
		BoardSystem.inflict_status(other, "warm", 1)
		serve(served, stall, "joy")
		assert_eq(other.get_remaining_need("joy"), 3, "1 + Warm's 1: a real fulfillment")
		assert_false(other.has_status("warm"), "Warm spent")

	func test_a_splash_is_not_a_serve():
		## Two Lively stalls side by side: a fulfillment never raises Serve:, so no chain.
		var left := stall_with("stone_stacking", ["lively"], Vector2i(2, 1))
		stall_with("stone_stacking", ["lively"], Vector2i(3, 1))
		var other := guest_at(Vector2i(2, 0), {"food": 3, "joy": 5})
		serve(served, left, "joy")
		assert_eq(other.get_remaining_need("joy"), 4, "one splash, from the serving stall only")
		assert_eq(served.get_remaining_need("joy"), 5)
		assert_push_error_count(0)


class TestFusion:
	extends RareBase

	func test_fulfills_1_of_the_other_need():
		var stall := stall_with("barley_tea", ["fusion"])
		var guest := guest_at(Vector2i(3, 0), {"food": 2, "joy": 2})
		serve(guest, stall, "food")
		assert_eq(guest.current_needs, {"food": 2, "joy": 1}, "Joy, never the Food it served")

	func test_nothing_without_another_need_and_no_draw():
		var stall := stall_with("barley_tea", ["fusion"])
		var single := guest_at(Vector2i(3, 0), {"food": 3})
		var met := guest_at(Vector2i(3, 0), {"food": 3, "joy": 0})
		var rng_state := GameRng.stream(GameRng.EFFECTS).state
		serve(single, stall, "food")
		serve(met, stall, "food")
		assert_eq(single.current_needs, {"food": 3})
		assert_eq(met.current_needs, {"food": 3, "joy": 0})
		assert_eq(GameRng.stream(GameRng.EFFECTS).state, rng_state, "no random draw when there is nothing to pick")

	func test_the_pick_is_seeded_and_never_the_served_need():
		var picks := {}
		for run_seed in range(1, 21):
			var first := _pick_after_seed(run_seed)
			assert_eq(_pick_after_seed(run_seed), first, "seed %d replays the same pick" % run_seed)
			assert_ne(first, "food", "the served need is never picked")
			picks[first] = true
		assert_eq(picks.size(), 2, "both other needs come up across seeds: %s" % [picks.keys()])

	func _pick_after_seed(run_seed: int) -> String:
		GameRng.seed_run(run_seed)
		TriggerSystem.clear_all()
		BoardSystem.clear_level()
		_setup_default_board()
		var stall := stall_with("barley_tea", ["fusion"])
		var guest := guest_at(Vector2i(3, 0), {"food": 3, "joy": 3, "spirit": 3})
		serve(guest, stall, "food")
		for need: String in guest.current_needs:
			if guest.current_needs[need] == 2:
				return need
		return ""

	func test_an_any_stall_never_repeats_the_need_it_served():
		var stall := stall_with("paper_offerings", ["fusion"])
		var guest := guest_at(Vector2i(3, 0), {"food": 3, "joy": 3})
		serve(guest, stall, "joy")
		assert_eq(guest.current_needs, {"food": 2, "joy": 3})

	func test_copies_stack_and_warm_adds_to_it():
		var stall := stall_with("barley_tea", ["fusion", "fusion"])
		var guest := guest_at(Vector2i(3, 0), {"food": 3, "joy": 9})
		BoardSystem.inflict_status(guest, "warm", 1)
		serve(guest, stall, "food")
		assert_eq(guest.get_remaining_need("joy"), 6, "two separate fulfillments: (1 + Warm 1) + 1")

	func test_a_banished_guest_gets_nothing():
		## Pufferfish's own Serve: Banishes when it is out of Stock; Fusion then skips the guest.
		var stall := stall_with("pufferfish", ["fusion"])
		stall.current_stock = 0
		var guest := guest_at(Vector2i(3, 0), {"food": 3, "joy": 3})
		serve(guest, stall, "food")
		assert_true(guest.is_banished)
		assert_eq(guest.get_remaining_need("joy"), 3)


class TestServeOrder:
	## A stall's Serve: statuses land after its serve's fulfillments, whatever order the
	## cards were placed and Merged in (trigger_order, TriggerSystem header).
	extends RareBase

	func test_cozys_warm_is_never_spent_by_fusion_on_the_same_serve():
		for order: Array in [["cozy", "fusion"], ["fusion", "cozy"]]:
			BoardSystem.clear_level()
			TriggerSystem.clear_all()
			_setup_default_board()
			var stall := stall_with("barley_tea", order)
			var guest := guest_at(Vector2i(3, 0), {"food": 3, "joy": 3})
			serve(guest, stall, "food")
			assert_eq(guest.get_remaining_need("joy"), 2, "%s: Fusion fulfills a plain 1" % [order])
			assert_eq(status_stacks(guest, "warm"), 1, "%s: the Warm waits for the next stall" % [order])

	func test_teahouses_refreshed_does_not_double_fusion_on_the_same_serve():
		var stall := stall_with("teahouse", ["fusion"])
		var guest := guest_at(Vector2i(3, 0), {"food": 3, "joy": 3})
		serve(guest, stall, "joy")
		assert_eq(guest.get_remaining_need("food"), 2, "1, not 2")
		assert_true(guest.has_status("refreshed"), "Refreshed lands for the next stall")

	func test_every_stall_serve_status_is_late():
		## The data rule: a stall's Serve: skill that applies a status to the served guest
		## resolves after the stall's other Serve: skills.
		var late: Array[String] = []
		for skill_id: String in ContentRegistry.skills:
			var skill := ContentRegistry.get_definition("skills", skill_id) as SkillDefinition
			if skill.trigger_type != SkillTriggers.ON_SERVE or "stall" not in skill.owner_types:
				continue
			var applies := skill.effects.any(func(e: Dictionary) -> bool:
				return e.get("type", "") == "apply_status" and e.get("target", "") == "guest")
			assert_eq(skill.trigger_order, SkillDefinition.LATE_TRIGGER_ORDER if applies else 0, skill_id)
			if applies:
				late.append(skill_id)
		assert_has(late, "cozy_apply_warm")
		assert_has(late, "teahouse_grant_refreshed")


class TestRaresOnTheStreet:
	## Full Nights through the real TurnSystem (Act 1, 1 lane; guests arrive one a turn and
	## walk 1 tile a turn, so they bunch up around a stall). A ledger checks every serve at
	## the enhanced stall: Lively gives at most 1 other guest (within 1 tile, not a Beast)
	## 1 of the served need; Fusion gives the served guest 1 of its other need.
	extends "res://test/helpers/turn_test_base.gd"

	var stall: StallInstance = null
	var _pending: Array = []  # [guest, need_type, amount] by the stall since its last serve
	var splashes: Array = []  # [need_type, amount] Lively gave another guest
	var extra_needs: Array = []  # need_type Fusion fulfilled on the served guest
	var errors: Array[String] = []
	var serves: int = 0

	func before_each():
		super.before_each()
		stall = null
		_pending.clear()
		splashes.clear()
		extra_needs.clear()
		errors.clear()
		serves = 0
		EventBus.guest_need_fulfilled.connect(_on_fulfilled)
		EventBus.guest_served.connect(_on_served)

	func after_each():
		EventBus.guest_need_fulfilled.disconnect(_on_fulfilled)
		EventBus.guest_served.disconnect(_on_served)
		await super.after_each()

	func _place(stall_id: String, enhancement_id: String) -> void:
		var card := CardInstance.new(ContentRegistry.get_definition("stalls", stall_id))
		assert_true(card.apply_enhancement(ContentRegistry.get_definition("enhancements", enhancement_id)))
		stall = BoardSystem.deploy_stall(card.definition, slot_behind_path(3), card)
		await AnimationCoordinator.play_batch()

	func _on_fulfilled(guest, need_type, amount, source) -> void:
		if stall and source == stall:
			_pending.append([guest, need_type, amount])

	func _on_served(guest, served_at, need_type) -> void:
		# Connected after TriggerSystem: the stall's Serve: skills have run.
		if served_at != stall:
			return
		serves += 1
		var splashed := 0
		for entry: Array in _pending:
			var other: GuestInstance = entry[0]
			if other == guest:
				if entry[1] != need_type:
					extra_needs.append(entry[1])
				continue
			splashed += 1
			splashes.append([entry[1], entry[2]])
			if entry[1] != need_type:
				errors.append("serve %d: splash of %s, served %s" % [serves, entry[1], need_type])
			if other.is_mythical_beast() or not BoardSystem.board.is_in_range(
					stall.board_position, other.current_tile.position, 1):
				errors.append("serve %d: splash on %s at %s" % [serves, other.instance_id, other.current_tile.position])
		if splashed > 1:
			errors.append("serve %d: %d splashes" % [serves, splashed])
		_pending.clear()

	func _lively_night(stall_id: String) -> void:
		setup_custom_queue(["matchmaker", "matchmaker", "matchmaker", "matchmaker", "matchmaker"])
		await _place(stall_id, "lively")
		await run_level()
		assert_gt(serves, 1, "the stall serves several guests")
		assert_eq(errors, [] as Array[String])
		assert_gt(splashes.size(), 0, "a guest nearby got a splash")
		assert_lte(splashes.size(), serves, "at most one per serve")
		assert_no_violations()

	func test_lively_on_a_stocked_food_stall():
		await _lively_night("smelly_tofu")
		for entry: Array in splashes:
			assert_eq(entry[0], "food")

	func test_lively_on_a_service_joy_stall():
		await _lively_night("stone_stacking")
		for entry: Array in splashes:
			assert_eq(entry[0], "joy")

	func _fusion_night(stall_id: String, other_need: String) -> void:
		setup_custom_queue(["matchmaker", "matchmaker", "matchmaker"])  # Food 2, Joy 2
		await _place(stall_id, "fusion")
		await run_level()
		assert_gt(serves, 0)
		assert_eq(extra_needs.size(), serves, "each serve fulfills 1 of the other need: %s" % [extra_needs])
		for need: String in extra_needs:
			assert_eq(need, other_need)
		assert_eq(splashes, [], "Fusion never touches another guest")
		assert_no_violations()

	func test_fusion_on_a_stocked_food_stall():
		await _fusion_night("barley_tea", "joy")

	func test_fusion_on_a_service_joy_stall():
		await _fusion_night("stone_stacking", "food")

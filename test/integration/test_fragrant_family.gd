# test/integration/test_fragrant_family.gd
extends "res://test/helpers/enhancement_test_base.gd"

## The Rares Fragrant and Family (approved 2027-01-02; text, set and fit rules are in
## test_enhancements.gd, the shop line in test_shop_enhancements.gd).
##
## Fragrant (Food stalls): "Guests 1 tile away can enter this stall too." The shared reach
## (EntryReach, the entry_reach skill the Barker's status grants too): same lane, tiles along
## the path, not an area (Conch doesn't widen it). Reaches add up: copies and other sources
## (a Barker) give the stall their sum. The reach's shape and entry order are covered by
## test_barker_reach.gd; these tests pin that an enhancement grants the same rule.
##
## Family (Joy stalls): "Serve: If the guest isn't alone here, fulfill 1 more." On each serve
## (on_pre_serve), +1 to that serve when another guest is inside the stall: a seat-mate, one
## finishing the same turn, the rest of a Crowd. Once per serve (a course's first hit only),
## read afresh at every serve (each Hotpot-style round), never scaled by the head count;
## copies stack.

const PlainGuest = preload("res://test/helpers/test_plain_guest.gd")
const SLOT := Vector2i(3, 1)  # behind walkway tile (3, 0)


class EnhancedStreetBase:
	extends "res://test/helpers/turn_test_base.gd"

	func before_each():
		super.before_each()
		PlainGuest.register()

	func after_each():
		PlainGuest.unregister()
		await super.after_each()

	func stall_with(stall_id: String, enhancement_ids: Array, pos: Vector2i = SLOT) -> StallInstance:
		## stall_id deployed once per id (the first placed, the rest Merged), each card
		## carrying that one enhancement ("" = a plain card).
		var stall: StallInstance = null
		for id: String in enhancement_ids:
			var card := CardInstance.new(ContentRegistry.get_definition("stalls", stall_id))
			if not id.is_empty():
				assert_true(card.apply_enhancement(ContentRegistry.get_definition("enhancements", id)))
			stall = BoardSystem.deploy_stall(card.definition, pos, card)
		return stall

	func guest_at(x: int, joy: int = 3) -> GuestInstance:
		var guest := create_guest(PlainGuest.ID)
		guest.current_needs["joy"] = joy
		guest.initial_needs["joy"] = joy
		register_guest(guest, Vector2i(x, 0))
		return guest

	func stall_entry() -> void:
		await TurnSystem._execute_stall_entry()
		TurnSystem.current_phase = TurnSystem.Phase.IDLE

	func service_resolution() -> void:
		await TurnSystem._execute_service_resolution()
		TurnSystem.current_phase = TurnSystem.Phase.IDLE


class TestFragrant:
	extends EnhancedStreetBase

	var imps: ImpSystem

	func before_each():
		super.before_each()
		imps = ImpSystem.new()
		add_child(imps)

	func after_each():
		remove_child(imps)
		imps.free()
		await super.after_each()

	func test_the_enhancement_grants_the_shared_reach_without_any_imp():
		var plain := stall_with("barley_tea", [""], Vector2i(1, 1))
		var tea := stall_with("barley_tea", ["fragrant"])
		assert_eq(EntryReach.get_reach(plain), 0)
		assert_eq(EntryReach.get_reach(tea), 1, "Fragrant: 1 tile")
		var skill_ids: Array = tea.skill_instances.map(func(s: SkillInstance) -> String: return s.definition.id)
		assert_has(skill_ids, "entry_reach", "the same skill the Barker's status grants")

	func test_a_guest_1_tile_away_enters_and_walks_to_the_stall():
		var tea := stall_with("barley_tea", ["fragrant"])
		var guest := guest_at(4)
		await stall_entry()
		assert_eq(guest.current_stall, tea, "called in from 1 tile ahead")
		assert_eq(guest.current_tile.position, Vector2i(3, 0), "it walked to the stall's tile")

	func test_2_tiles_away_is_out_of_reach():
		stall_with("barley_tea", ["fragrant"])
		var guest := guest_at(5)
		await stall_entry()
		assert_false(guest.is_in_stall)

	func test_conch_widens_neither_the_reach_nor_the_text():
		var tea := stall_with("barley_tea", ["fragrant"])
		register_relic(create_relic("conch"), Vector2i(6, 1))
		assert_eq(AreaOfEffect.get_range_bonus(), 1, "Conch is on")
		assert_eq(EntryReach.get_reach(tea), 1, "a reach is not an area")
		assert_eq(ContentRegistry.get_definition("enhancements", "fragrant").get_description(),
				"Guests 1 tile away can enter this stall too.")
		var guest := guest_at(5)
		await stall_entry()
		assert_false(guest.is_in_stall, "2 tiles away: not reached, even with Conch")

	func test_a_merge_keeps_it():
		var tea := stall_with("barley_tea", ["fragrant", ""])
		assert_eq(tea.current_tier, 2)
		assert_eq(EntryReach.get_reach(tea), 1)

	func test_copies_add_up():
		var tea := stall_with("barley_tea", ["fragrant", "fragrant"])
		assert_eq(EntryReach.get_reach(tea), 2, "two Fragrant cards Merged: 2 tiles")
		var guest := guest_at(5)
		await stall_entry()
		assert_eq(guest.current_stall, tea, "2 tiles away is in reach now")

	func test_a_barker_adds_to_it():
		var tea := stall_with("barley_tea", ["fragrant"])
		var barker := CardInstance.new(ContentRegistry.get_card_definition("barker"))
		assert_true(imps.attach(barker, tea))
		assert_eq(EntryReach.get_reach(tea), 2, "Fragrant 1 + Barker 1")
		imps.remove(tea, barker, "test")
		assert_eq(EntryReach.get_reach(tea), 1, "the Barker leaves, Fragrant stays")

	func test_the_stall_hover_row():
		var tea := stall_with("barley_tea", ["fragrant"])
		assert_has(HanafudaCardAdapter.enhancement_rows(tea.enhancements),
				["Fragrant", "Guests 1 tile away can enter this stall too."])


class TestFamily:
	extends EnhancedStreetBase

	func seat(guest: GuestInstance, stall: StallInstance) -> void:
		assert_true(TurnSystem._try_enter_stall(guest, stall), "%s takes a seat" % guest.instance_id)

	func serve(guest: GuestInstance, stall: StallInstance) -> int:
		## The Service serve's settle step (SERVICE_RESOLUTION Phase 1): what its first hit fulfilled.
		return TurnSystem.serve_resolver.resolve_service_for_guest(guest, stall).fulfilled

	func test_alone_it_serves_the_usual_fulfillment():
		var bath := stall_with("footbath", ["family"])
		var guest := guest_at(3, 5)
		seat(guest, bath)
		assert_eq(serve(guest, bath), 2, "Footbath 2, nobody else inside")

	func test_with_a_seat_mate_it_fulfills_1_more():
		var bath := stall_with("footbath", ["family"])
		var guest := guest_at(3, 5)
		seat(guest, bath)
		seat(guest_at(3, 5), bath)
		assert_eq(serve(guest, bath), 3, "2 + 1")

	func test_it_does_not_scale_with_the_head_count():
		var medium := stall_with("spirit_medium", ["family"])
		var guest := guest_at(3, 5)
		for g: GuestInstance in [guest, guest_at(3, 5), guest_at(3, 5)]:
			seat(g, medium)
		assert_eq(serve(guest, medium), 2, "Spirit Medium 1 + 1, with two others inside")

	func test_company_is_read_at_each_serve():
		## Another round (Hotpot) is a new serve: it checks again who is inside.
		var bath := stall_with("footbath", ["family"])
		var guest := guest_at(3, 9)
		var mate := guest_at(3, 9)
		seat(guest, bath)
		seat(mate, bath)
		assert_eq(serve(guest, bath), 3)
		bath.remove_occupant(mate)
		mate.is_in_stall = false
		mate.current_stall = null
		assert_eq(serve(guest, bath), 2, "alone for this serve")

	func test_once_per_serve_not_per_hit():
		## A multi-hit course (Sushi) gets the 1 on its first hit only (serve_bonus).
		var bath := stall_with("footbath", ["family"])
		var guest := guest_at(3, 5)
		seat(guest, bath)
		seat(guest_at(3, 5), bath)
		var result: Dictionary = TurnSystem.serve_resolver._resolve_pre_serve(guest, bath)
		assert_eq(result.get(InterceptResult.SERVE_BONUS, 0), 1, "once per serve")
		assert_eq(result.get(InterceptResult.FULFILLMENT_BONUS, 0), 0, "not on every hit")

	func test_copies_stack():
		var bath := stall_with("footbath", ["family", "family"])
		var guest := guest_at(3, 9)
		seat(guest, bath)
		seat(guest_at(3, 9), bath)
		assert_eq(serve(guest, bath), 4, "2 + 1 per copy")

	func test_two_guests_finishing_the_same_turn_both_get_it():
		## Guests leave only after every serve of the phase, so each still has company.
		var bath := stall_with("footbath", ["family"])
		var a := guest_at(3, 5)
		var b := guest_at(3, 5)
		seat(a, bath)
		seat(b, bath)
		a.service_turns_remaining = 1
		b.service_turns_remaining = 1
		await service_resolution()
		assert_eq(a.current_needs["joy"], 2, "5 - 3")
		assert_eq(b.current_needs["joy"], 2, "5 - 3: its mate was still inside")

	func test_a_crowd_is_never_alone():
		var ring := stall_with("sumo_ring", ["family"])
		var a := guest_at(3, 5)
		var b := guest_at(3, 5)
		await stall_entry()
		assert_eq(ring.current_occupants, [a, b], "the Crowd is full and serving")
		a.service_turns_remaining = 1
		b.service_turns_remaining = 1
		await service_resolution()
		assert_eq(a.current_needs["joy"], 2, "Sumo Ring 2 + 1")
		assert_eq(b.current_needs["joy"], 2)

	func test_a_blocked_serve_gets_nothing():
		## Bewitched's "fulfill nothing" (multiplier 0) zeroes the 1 too.
		var bath := stall_with("footbath", ["family"])
		var guest := guest_at(3, 5)
		seat(guest, bath)
		seat(guest_at(3, 5), bath)
		var result: Dictionary = TurnSystem.serve_resolver._resolve_pre_serve(guest, bath)
		result[InterceptResult.FULFILLMENT_MULTIPLIER] = 0.0
		assert_eq(TurnSystem.serve_resolver._apply_fulfillment_modifiers(bath.get_fulfillment(), result, true), 0)


class TestOtherGuestsInStallCondition:
	extends EnhancedStreetBase

	func test_counts_the_other_guests_inside():
		var bath := stall_with("footbath", [""])
		var guest := guest_at(3)
		assert_true(TurnSystem._try_enter_stall(guest, bath))
		var context := TriggerContext.for_pre_serve(guest, bath)
		var company := OtherGuestsInStallCondition.new({"type": OtherGuestsInStallCondition.TYPE})
		var alone := OtherGuestsInStallCondition.new({"type": OtherGuestsInStallCondition.TYPE, "invert": true})
		var crowd := OtherGuestsInStallCondition.new({"type": OtherGuestsInStallCondition.TYPE, "min": 2})
		assert_false(company.evaluate(context, null), "the guest itself doesn't count")
		assert_true(alone.evaluate(context, null))
		assert_true(TurnSystem._try_enter_stall(guest_at(3), bath))
		assert_true(company.evaluate(context, null))
		assert_false(alone.evaluate(context, null))
		assert_false(crowd.evaluate(context, null), "1 other, not 2")


class TestFamilyOnTheStreet:
	## A full Night through the real TurnSystem (Act 1, 1 lane; guests arrive one a turn, so
	## they bunch up at a 3-turn, 2-seat Footbath). Each serve's first hit is the Footbath's 2,
	## plus 1 when another guest was inside for it (the guests are still seated when the
	## serve's events fire, SERVICE_RESOLUTION Phase 2). Plain guests need 3 Joy, so the 3
	## is never capped.
	extends "res://test/helpers/turn_test_base.gd"

	var stall: StallInstance = null
	var hits: Array = []  # [amount, others inside]

	func before_each():
		super.before_each()
		PlainGuest.register()
		stall = null
		hits.clear()
		EventBus.guest_need_fulfilled.connect(_on_fulfilled)

	func after_each():
		EventBus.guest_need_fulfilled.disconnect(_on_fulfilled)
		PlainGuest.unregister()
		await super.after_each()

	func _on_fulfilled(guest, _need_type, amount, source) -> void:
		if stall and source == stall:
			hits.append([amount, stall.current_occupants.filter(func(g) -> bool: return g != guest).size()])

	func test_family_on_a_footbath():
		var queue: Array = []
		queue.resize(5)
		queue.fill(PlainGuest.ID)
		setup_custom_queue(queue)
		var card := CardInstance.new(ContentRegistry.get_definition("stalls", "footbath"))
		assert_true(card.apply_enhancement(ContentRegistry.get_definition("enhancements", "family")))
		stall = BoardSystem.deploy_stall(card.definition, slot_behind_path(3), card)
		await AnimationCoordinator.play_batch()
		await run_level()
		assert_gt(hits.size(), 1, "the Footbath serves several guests")
		var with_company := 0
		for hit: Array in hits:
			assert_eq(hit[0], 3 if hit[1] > 0 else 2, "2, +1 with company: %s" % [hit])
			if hit[1] > 0:
				with_company += 1
		assert_gt(with_company, 0, "some serves had company")
		assert_no_violations()

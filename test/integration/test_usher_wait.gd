# test/integration/test_usher_wait.gd
extends GutTest

## The Usher (Imp, Hustler starter): "When a guest can't enter its stall because it's full or
## out of Stock, the guest waits there for up to 2 turns. It enters if the stall can take it.
## While waiting, the guest doesn't pass its stall." Its status grants the shared entry_wait
## skill (EntryWait, EntryWaitEffect); the wait holds the guest with the "waiting" status (the
## generic "hold" skill, GuestHold). Rulings (Pern Jie, 2027-01-02), see EntryWait's header:
## - Only a guest at its own stall's tile whose try fails only for room waits; waiting turns
##   are no passes; the final failed try passes (on_pass_stall fires then).
## - Each waiting turn counts once, tried or not; waiters try first, earliest wait first.
## - A wait that ran out can't restart on that tile until the guest walks.
## - Replacement Usher keeps waiters; a different Imp, a need change or a visit releases them
##   without a pass. A refusal or the Fee once there is room ends the wait with a pass.
##
## Phase tests run on a 1-lane street: walkway (1..6, 0), slot (x, 1) behind walkway tile
## (x, 0). _turn() runs one turn's phases (no arrivals, no player action). The tests share
## UsherStreetBase (the helpers) in three groups: the card and the wait, who waits and what
## holds it, how a wait ends.

const PlainGuest = preload("res://test/helpers/test_plain_guest.gd")
const RecordingBoardView = preload("res://test/helpers/recording_board_view.gd")
const TEXT := "When a guest can't enter its stall because it's full or out of Stock, the guest waits there " \
	+ "for up to 2 turns. It enters if the stall can take it. While waiting, the guest doesn't pass its stall."
const OTHER_IMP: String = "test_other_imp"

class UsherStreetBase:
	extends "res://test/helpers/turn_test_base.gd"

	var imps: ImpSystem
	var passes: Array = []  # [[guest, stall]] from EventBus.guest_passed_stall
	var entries: Array = []  # [[guest, stall]] from EventBus.guest_entered_stall
	var moves: Array = []  # [guest] from EventBus.guest_moved
	var _saved_max_imps: Dictionary = {}  # stall id -> max_imps


	func before_each():
		super.before_each()
		PlainGuest.register()
		imps = ImpSystem.new()
		add_child(imps)
		passes.clear()
		entries.clear()
		moves.clear()
		TurnSystem.current_turn = 0
		EventBus.guest_passed_stall.connect(_on_passed)
		EventBus.guest_entered_stall.connect(_on_entered)
		EventBus.guest_moved.connect(_on_moved)


	func after_each():
		EventBus.guest_passed_stall.disconnect(_on_passed)
		EventBus.guest_entered_stall.disconnect(_on_entered)
		EventBus.guest_moved.disconnect(_on_moved)
		for stall_id: String in _saved_max_imps:
			(ContentRegistry.get_definition("stalls", stall_id) as StallDefinition).max_imps = _saved_max_imps[stall_id]
		_saved_max_imps.clear()
		ContentRegistry.imps.erase(OTHER_IMP)
		ContentRegistry.status_effects.erase(OTHER_IMP)
		remove_child(imps)
		imps.free()
		PlainGuest.unregister()
		await super.after_each()


	func _on_passed(guest, stall) -> void:
		passes.append([guest, stall])


	func _on_entered(guest, stall) -> void:
		entries.append([guest, stall])


	func _on_moved(guest, _from, _to) -> void:
		moves.append(guest)


	# =============================================================================
	# Helpers
	# =============================================================================

	func _place(stall_id: String, x: int) -> StallInstance:
		var stall := create_stall(stall_id)
		register_stall(stall, Vector2i(x, 1))
		return stall


	func _usher(stall: StallInstance) -> StallInstance:
		var card := CardInstance.new(ContentRegistry.get_card_definition("usher"))
		assert_true(imps.attach(card, stall), "the Usher goes on the stall")
		return stall


	func _empty(stall: StallInstance, restock_in: int = 10) -> StallInstance:
		## Out of Stock, Restocking: its countdown reaches 0 at the TURN_START `restock_in` turns on.
		stall.current_stock = 0
		stall.restock_cooldown = restock_in
		return stall


	func _guest(x: int, guest_id: String = PlainGuest.ID) -> GuestInstance:
		var guest := create_guest(guest_id)
		register_guest(guest, Vector2i(x, 0))
		return guest


	func _seat(guest: GuestInstance, stall: StallInstance, turns: int) -> void:
		## Seat the guest in the stall for `turns` more service ticks.
		guest.is_in_stall = true
		guest.current_stall = stall
		stall.add_occupant(guest)
		guest.record_stall_entry(stall)
		guest.service_turns_remaining = turns


	func _sitters(stall: StallInstance, turns: Array) -> Array[GuestInstance]:
		## Fill the stall's seats with guests standing at its tile.
		var out: Array[GuestInstance] = []
		for t: int in turns:
			var sitter := _guest(stall.board_position.x)
			_seat(sitter, stall, t)
			out.append(sitter)
		return out


	func _allow_imps(stall_id: String, count: int) -> void:
		var def := ContentRegistry.get_definition("stalls", stall_id) as StallDefinition
		if not _saved_max_imps.has(stall_id):
			_saved_max_imps[stall_id] = def.max_imps
		def.max_imps = count


	func _stall_entry() -> void:
		await TurnSystem._execute_stall_entry()
		TurnSystem.current_phase = TurnSystem.Phase.IDLE


	func _turn(play: Callable = Callable()) -> void:
		## One turn's phases that matter here, in order: Restocks, service, movement, entry, then
		## `play` (the player's action, if any), then the turn's end (status ticks). No arrivals,
		## no Beasts.
		TurnSystem.current_turn += 1
		await TurnSystem._execute_turn_start()
		await TurnSystem._execute_service_resolution()
		await TurnSystem._execute_guest_movement()
		await TurnSystem._execute_stall_entry()
		if play.is_valid():
			play.call()
		await TurnSystem._execute_turn_end()
		TurnSystem.current_phase = TurnSystem.Phase.IDLE


	func _tile(guest: GuestInstance) -> Vector2i:
		return guest.current_tile.position


	func _waiting_stacks(guest: GuestInstance) -> int:
		var status: StatusEffectInstance = guest.get_status("waiting")
		return status.stacks if status else 0


class TestTheUsherAndItsWait:
	extends UsherStreetBase

	# =============================================================================
	# The card and the Imp contract
	# =============================================================================

	func test_card_text_is_the_decided_wording():
		var def := ContentRegistry.get_card_definition("usher")
		assert_true(def is ImpDefinition, "the Usher is an Imp")
		assert_eq(def.get_display_name(), "Usher")
		assert_eq(def.get_description(), TEXT)
		assert_eq((def as ImpDefinition).get_status_definition().get_description(), TEXT, "its status says the same")


	func test_the_shared_skill_speaks_as_the_stall_and_fills_its_turns():
		var skill := ContentRegistry.get_definition("skills", "entry_wait") as SkillDefinition
		assert_eq(skill.trigger_type, SkillTriggers.PASSIVE)
		assert_eq(skill.format_description(), "When a guest can't enter this stall because it's full or out of Stock, "
				+ "the guest waits there for up to 2 turns. It enters if this stall can take it. "
				+ "While waiting, the guest doesn't pass this stall.")
		assert_string_contains(skill.format_description({"turns": 1}), "up to 1 turn.")


	func test_the_stall_hover_shows_the_usher_as_a_row():
		var tea := _usher(_place("barley_tea", 3))
		assert_has(HanafudaCardAdapter.active_status_rows(tea), ["Usher", TEXT])


	func test_the_hustler_starts_with_one_usher():
		var hero := ContentRegistry.get_definition("heroes", "hustler") as HeroDefinition
		var counts: Dictionary = {}
		for entry: Dictionary in hero.starting_deck:
			counts[entry.get("card_id")] = int(entry.get("count", 1))
		assert_eq(counts, {"barley_tea": 3, "stone_stacking": 3, "usher": 1})


	func test_the_usher_is_empty_handed_with_its_own_colour():
		var def := ContentRegistry.get_card_definition("usher") as ImpDefinition
		assert_eq(def.prop, "", "no prop yet")
		assert_ne(def.body_color, ImpDefinition.DEFAULT_BODY_COLOR, "its own colour")


	func test_the_wait_is_read_from_the_stall_own_skills():
		var tea := _place("barley_tea", 3)
		var other := _place("barley_tea", 4)
		assert_eq(EntryWait.get_turns(tea), 0, "no Usher: no wait")
		_usher(tea)
		assert_eq(EntryWait.get_turns(tea), 2, "Usher: 2 turns")
		assert_eq(EntryWait.get_hold_status_id(tea), "waiting")
		assert_eq(EntryWait.get_turns(other), 0, "only its own stall")
		assert_eq(EntryReach.get_reach(tea), 0, "no reach")


	func test_two_ushers_on_one_stall_add_up():
		_allow_imps("barley_tea", 2)
		var tea := _usher(_usher(_empty(_place("barley_tea", 3))))
		assert_eq(tea.get_status("usher").stacks, 2)
		assert_eq(EntryWait.get_turns(tea), 4, "2 + 2 turns, like reaches add up")
		var guest := _guest(2)
		await _turn()
		assert_eq(guest.entry_wait_turns_left, 4)
		assert_eq(_waiting_stacks(guest), 4, "held 4 turns")
		for i in 3:
			await _turn()
			assert_true(guest.is_waiting(), "still waiting on turn %d" % (i + 2))
		await _turn()
		assert_false(guest.is_waiting(), "the 4th retry was its last")
		assert_eq(passes, [[guest, tea]])


	# =============================================================================
	# The cap: 2 turns, counted from the failed try; no passes while waiting
	# =============================================================================

	func test_a_guest_at_a_full_stall_waits_two_turns_then_passes():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(2)
		await _turn()
		assert_eq(_tile(guest), Vector2i(3, 0), "walked up to the Tea")
		assert_true(guest.is_waiting(), "out of Stock: it waits")
		assert_same(guest.entry_wait_stall, tea)
		assert_eq(guest.entry_wait_turns_left, 2)
		assert_eq(_waiting_stacks(guest), 2, "held for 2 turns")
		assert_true(passes.is_empty(), "waiting is not passing")
		await _turn()
		assert_eq(_tile(guest), Vector2i(3, 0), "held")
		assert_true(guest.is_waiting())
		assert_eq(guest.entry_wait_turns_left, 1)
		assert_eq(_waiting_stacks(guest), 1)
		assert_true(passes.is_empty(), "a waiting turn is no pass")
		await _turn()
		assert_eq(_tile(guest), Vector2i(3, 0), "held for its last try")
		assert_false(guest.is_waiting(), "the wait ran out")
		assert_null(guest.get_status("waiting"), "the hold is gone")
		assert_eq(passes, [[guest, tea]], "the final failed try passes the stall")
		assert_eq(moves.size(), 1, "it moved only onto the Tea's tile")
		await _turn()
		assert_eq(_tile(guest), Vector2i(4, 0), "then walks on")
		assert_eq(passes.size(), 1, "one pass in all")


	func test_hungry_traveler_grows_only_on_the_final_try():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var traveler := _guest(2, "hungry_traveler")
		var food := traveler.get_remaining_need("food")
		await _turn()
		await _turn()
		assert_true(traveler.is_waiting())
		assert_eq(traveler.get_remaining_need("food"), food, "no +1 Food while waiting")
		await _turn()
		assert_eq(passes, [[traveler, tea]])
		assert_eq(traveler.get_remaining_need("food"), food + 1, "+1 Food on the final failed try")


	# =============================================================================
	# Entering once there is room
	# =============================================================================

	func test_it_enters_on_the_turn_stock_returns():
		var tea := _empty(_usher(_place("barley_tea", 3)), 2)
		var guest := _guest(2)
		await _turn()
		assert_true(guest.is_waiting())
		await _turn()
		assert_eq(entries, [[guest, tea]], "Restocked at TURN_START, then in at STALL_ENTRY")
		assert_false(guest.is_waiting(), "entering ends the wait")
		assert_null(guest.get_status("waiting"))
		assert_true(passes.is_empty(), "never passed")
		assert_eq(guest.get_remaining_need("food"), 2, "served")


	func test_it_enters_on_its_last_try():
		var tea := _empty(_usher(_place("barley_tea", 3)), 3)
		var guest := _guest(2)
		await _turn()
		await _turn()
		assert_true(guest.is_waiting())
		await _turn()
		assert_eq(entries, [[guest, tea]], "the Restock came on its last waiting turn")
		assert_true(passes.is_empty())


	func test_it_enters_when_a_seat_frees():
		var stone := _usher(_place("stone_stacking", 3))
		var sitter: GuestInstance = _sitters(stone, [3])[0]
		var guest := _guest(2)
		await _turn()
		assert_true(guest.is_waiting(), "the one seat is taken")
		await _turn()
		assert_true(guest.is_waiting())
		await _turn()
		assert_false(sitter.is_in_stall, "the sitter left in SERVICE_RESOLUTION")
		assert_eq(entries, [[guest, stone]], "the freed seat takes the waiter on its last try")
		assert_true(passes.is_empty())


	func test_a_crowd_mid_serve_holds_a_waiter_until_it_finishes():
		var ring := _usher(_place("sumo_ring", 3))
		var fighter: GuestInstance = _sitters(ring, [2])[0]
		ring.bulk_phase = StallInstance.BulkPhase.SERVING
		var guest := _guest(2)
		await _turn()
		assert_true(ring.has_seat_for(guest), "a seat is free")
		assert_true(guest.is_waiting(), "but the Crowd is mid-serve")
		await _turn()
		assert_false(fighter.is_in_stall, "the Crowd was served")
		assert_eq(entries, [[guest, ring]], "the waiter joins the next Crowd")


	func test_a_multi_seat_stall_takes_waiters_first_come_first_served():
		var silk := _usher(_place("silk_market", 3))
		_sitters(silk, [2, 9])
		var first := _guest(2)
		var second := _guest(2)
		await _turn()
		assert_true(first.is_waiting() and second.is_waiting(), "both wait at the full Silk Market")
		await _turn()
		assert_eq(entries, [[first, silk]], "one seat freed: the first waiter")
		assert_true(second.is_waiting(), "the second waits on")
		assert_true(passes.is_empty())


	func test_the_earliest_wait_goes_first_whatever_the_arrival_order():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var late := _guest(1)  # arrived first, reaches the Tea a turn later
		var early := _guest(2)
		await _turn()
		assert_true(early.is_waiting())
		assert_false(late.is_waiting())
		await _turn()
		assert_true(late.is_waiting(), "it starts waiting a turn later")
		assert_eq(late.entry_wait_started_turn, early.entry_wait_started_turn + 1)
		tea.current_stock = 1
		tea.restock_cooldown = 0
		await _turn()
		assert_eq(entries, [[early, tea]], "the earlier wait gets the one Stock")
		assert_true(late.is_waiting(), "the later waiter waits on")
		assert_true(passes.is_empty())


	func test_a_waiter_goes_before_a_guest_that_arrived_earlier_but_came_later():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var newcomer := _guest(1)
		var waiter := _guest(2)
		await _turn()
		assert_true(waiter.is_waiting())
		tea.current_stock = 1
		tea.restock_cooldown = 0
		await _turn()
		assert_eq(_tile(newcomer), Vector2i(3, 0))
		assert_eq(entries, [[waiter, tea]], "the waiter tries first")
		assert_true(newcomer.is_waiting(), "the newcomer finds it empty and waits in turn")
		assert_true(passes.is_empty())


	func test_a_restock_during_stall_entry_lets_the_next_waiter_in():
		## The Peddler restocks the stall it empties ("After this is served, if the stall is out
		## of Stock, Restock it."): the waiter after it gets in the same STALL_ENTRY.
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var peddler := _guest(2, "peddler")
		var waiter := _guest(1)
		await _turn()
		await _turn()
		assert_true(peddler.is_waiting() and waiter.is_waiting())
		tea.current_stock = 1
		tea.restock_cooldown = 0
		await _turn()
		assert_eq(entries, [[peddler, tea], [waiter, tea]], "Stock is read live, one waiter at a time")
		assert_true(passes.is_empty())


class TestWhoWaitsAndWhileWaiting:
	extends UsherStreetBase

	# =============================================================================
	# Who waits
	# =============================================================================

	func _assert_passes_without_waiting(guest: GuestInstance, stall: StallInstance, why: String) -> void:
		await _stall_entry()
		assert_false(guest.is_waiting(), "%s: no wait" % why)
		assert_null(guest.get_status("waiting"), "%s: no hold" % why)
		assert_eq(passes, [[guest, stall]], "%s: it passes as usual" % why)


	func test_a_guest_that_cannot_pay_the_fee_does_not_wait():
		var silk := _usher(_place("silk_market", 3))
		_sitters(silk, [9, 9])
		var guest := _guest(3)
		guest.current_money = 0
		await _assert_passes_without_waiting(guest, silk, "Fee 1, 0 Coins")


	func test_the_fee_is_read_plainly_no_money_toad_top_up():
		register_relic(create_relic("money_toad"), Vector2i(6, 1))
		var silk := _usher(_place("silk_market", 3))
		_sitters(silk, [9, 9])
		var guest := _guest(3)
		guest.current_money = 0
		await _assert_passes_without_waiting(guest, silk, "1 Coin short")
		assert_eq(guest.current_money, 0, "no Fee check fired: no top-up")


	func test_a_wet_guest_does_not_wait_and_keeps_its_wet():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(3)
		BoardSystem.inflict_status(guest, "wet", 1)
		await _assert_passes_without_waiting(guest, tea, "Wet")
		assert_eq(guest.get_status("wet").stacks, 1, "the Wet was not spent")


	func test_a_trance_guest_does_not_wait():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(3)
		BoardSystem.inflict_status(guest, "trance", 1)
		await _assert_passes_without_waiting(guest, tea, "Trance")


	func test_a_closed_stall_holds_no_waiter():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		BoardSystem.apply_status_effect(tea, "closed", 1)
		var guest := _guest(3)
		await _assert_passes_without_waiting(guest, tea, "Closed")


	func test_a_noble_at_a_free_stall_does_not_wait():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var noble := _guest(3, "noble")
		await _assert_passes_without_waiting(noble, tea, "Noble at a Free stall")


	func test_a_guest_that_visited_the_stall_does_not_wait():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(3)
		guest.record_stall_entry(tea)
		await _assert_passes_without_waiting(guest, tea, "visited")


	func test_a_guest_that_does_not_need_it_does_not_wait():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(3)
		guest.current_needs["food"] = 0
		await _assert_passes_without_waiting(guest, tea, "no Food need")


	func test_a_guest_immune_to_statuses_cannot_be_held():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var samurai := _guest(3, "samurai")
		await _assert_passes_without_waiting(samurai, tea, "Ignores all statuses")


	func test_an_arrival_does_not_try_so_does_not_wait():
		_empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(3)
		guest.arrived_this_turn = true
		await _stall_entry()
		assert_false(guest.is_waiting())
		assert_true(passes.is_empty(), "it made no try")


	func test_a_stall_with_room_needs_no_wait():
		var tea := _usher(_place("barley_tea", 3))
		var guest := _guest(3)
		await _stall_entry()
		assert_eq(entries, [[guest, tea]])
		assert_false(guest.is_waiting())


	func test_a_sold_out_stall_with_no_restock_still_holds_waiters():
		var offerings := _usher(_place("paper_offerings", 3))
		offerings.current_stock = 0
		assert_false(offerings.is_restocking(), "sold out, not Restocking")
		var guest := _guest(2)
		await _turn()
		assert_true(guest.is_waiting())
		await _turn()
		await _turn()
		assert_eq(passes, [[guest, offerings]], "nothing came back: it passes after 2 turns")


	func test_only_a_guest_at_its_own_stall_waits_not_one_a_reach_lets_try():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		tea.add_enhancements([ContentRegistry.get_definition("enhancements", "fragrant")], true)
		var in_front := _guest(3)
		var reached := _guest(4)
		await _stall_entry()
		assert_true(in_front.is_waiting(), "its own stall: it waits")
		assert_false(reached.is_waiting(), "1 tile away through Fragrant: no wait")
		assert_true(passes.is_empty(), "a reaching stall is never passed, a waited one neither")


	func test_a_waiter_that_a_reaching_stall_takes_stops_waiting():
		_empty(_usher(_place("barley_tea", 3)))
		var fragrant := _empty(_place("barley_tea", 4), 2)
		fragrant.add_enhancements([ContentRegistry.get_definition("enhancements", "fragrant")], true)
		var guest := _guest(2)
		await _turn()
		assert_true(guest.is_waiting(), "both Teas empty: it waits at its own")
		await _turn()
		assert_eq(entries, [[guest, fragrant]], "the Fragrant Tea Restocked and called it in")
		assert_false(guest.is_waiting())
		assert_null(guest.get_status("waiting"))
		assert_true(passes.is_empty(), "its own stall was waited at, not passed")


	func test_a_guest_a_reaching_stall_takes_at_once_never_waits():
		_empty(_usher(_place("barley_tea", 3)))
		var fragrant := _place("barley_tea", 4)
		fragrant.add_enhancements([ContentRegistry.get_definition("enhancements", "fragrant")], true)
		var guest := _guest(3)
		await _stall_entry()
		assert_eq(entries, [[guest, fragrant]])
		assert_false(guest.is_waiting())
		assert_null(guest.get_status("waiting"), "no hold put on and taken off")
		assert_true(passes.is_empty())


	# =============================================================================
	# While waiting: on the street, held, nothing blocked
	# =============================================================================

	func test_a_waiter_stays_on_the_street_and_keeps_the_night_open():
		_empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(3)
		await _stall_entry()
		assert_true(guest.is_waiting())
		assert_has(BoardSystem.active_guests, guest)
		assert_has(BoardSystem.get_present_guests(), guest)
		assert_has(BoardSystem.get_guests_at(Vector2i(3, 0)), guest, "on its tile")
		assert_false(guest.is_in_stall, "not seated")
		assert_true(TurnSystem._has_core_guests_remaining(), "it holds the Night open")


	func test_waiters_do_not_block_the_tile_or_the_path():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var waiter := _guest(2)
		var walker := _guest(2)
		walker.current_needs["food"] = 0
		await _turn()
		assert_true(waiter.is_waiting())
		assert_eq(_tile(walker), Vector2i(3, 0), "shares the tile")
		await _turn()
		assert_eq(_tile(walker), Vector2i(4, 0), "and walks past")
		assert_eq(passes, [[walker, tea]], "the walker passed the Tea; the waiter didn't")


	func test_a_held_guest_rolls_no_lost_and_spends_no_stack():
		_empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(3)
		await _stall_entry()
		BoardSystem.inflict_status(guest, "lost", 3)
		moves.clear()
		await TurnSystem._execute_guest_movement()
		assert_eq(_tile(guest), Vector2i(3, 0), "held")
		assert_eq(guest.get_status("lost").stacks, 3, "no move, no Lost stack spent")
		assert_true(moves.is_empty(), "no Moved")


	func test_a_pending_hopscotch_skip_is_kept_for_the_next_real_move():
		_empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(2)
		await _turn()
		BoardSystem.inflict_status(guest, "hopscotch", 1)
		await _turn()
		await _turn()
		assert_false(guest.is_waiting(), "the wait ran out")
		assert_eq(guest.get_status("hopscotch").stacks, 1, "kept through the held turns")
		await _turn()
		assert_eq(_tile(guest), Vector2i(5, 0), "its next move skips a tile")
		assert_null(guest.get_status("hopscotch"), "spent on that move")


	func test_an_encounter_on_the_last_waiting_turn_ends_the_wait_without_a_pass():
		_empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(2)
		await _turn()
		await _turn()
		assert_eq(guest.entry_wait_turns_left, 1)
		guest.interacted_this_turn = true  # a Beast stopped it this turn: no try
		await _stall_entry()
		assert_false(guest.is_waiting(), "the turn counted: the wait is over")
		assert_null(guest.get_status("waiting"))
		assert_true(passes.is_empty(), "no try, no pass")
		assert_eq(guest.entry_wait_spent_at, guest.current_tile, "spent on this tile")


	func test_an_encounter_on_a_middle_turn_still_counts():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(2)
		await _turn()
		guest.interacted_this_turn = true
		await _stall_entry()
		assert_true(guest.is_waiting())
		assert_eq(guest.entry_wait_turns_left, 1, "the turn counted though it made no try")
		guest.interacted_this_turn = false
		await _stall_entry()
		assert_eq(passes, [[guest, tea]], "its next try was its last")


class TestEndingAWait:
	extends UsherStreetBase

	# =============================================================================
	# Ending a wait
	# =============================================================================

	func test_a_waiter_refused_once_there_is_room_passes():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(2)
		await _turn()
		tea.current_stock = 2
		tea.restock_cooldown = 0
		BoardSystem.inflict_status(guest, "wet", 1)
		await _turn()
		assert_true(entries.is_empty(), "Wet turned it away")
		assert_null(guest.get_status("wet"), "its Wet was spent on the real try")
		assert_false(guest.is_waiting(), "a refusal ends the wait")
		assert_eq(passes, [[guest, tea]], "and passes the stall")


	func test_a_waiter_that_can_no_longer_pay_passes():
		var silk := _usher(_place("silk_market", 3))
		_sitters(silk, [9, 9])
		var guest := _guest(2)
		await _turn()
		assert_true(guest.is_waiting())
		guest.current_money = 0
		await _turn()
		assert_false(guest.is_waiting(), "it no longer lacks only a seat")
		assert_eq(passes, [[guest, silk]])


	func test_a_midnight_need_change_releases_the_waiter_without_a_pass():
		var silk := _usher(_place("silk_market", 3))
		_sitters(silk, [9, 9])
		var guest := _guest(2)
		guest.current_needs["food"] = 0  # Joy only
		await _turn()
		assert_true(guest.is_waiting())
		await _turn(func() -> void: EventBus.midnight_reached.emit())
		assert_eq(silk.get_need_type(), "food", "the Silk Market serves Food now")
		assert_false(guest.is_waiting(), "released at the turn's end")
		assert_null(guest.get_status("waiting"))
		assert_true(passes.is_empty(), "without a pass")
		await _turn()
		assert_eq(_tile(guest), Vector2i(4, 0), "it walks on")
		assert_true(passes.is_empty())


	func test_a_replacement_usher_keeps_the_waiters_and_their_turns():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(2)
		await _turn()
		var first: CardInstance = imps.get_imps(tea)[0]
		await _turn(func() -> void: _usher(tea))
		assert_false(first in imps.get_imps(tea), "replaced by another Usher")
		assert_true(guest.is_waiting(), "the stall still has a wait")
		assert_eq(guest.entry_wait_turns_left, 1, "its turns are kept")
		assert_eq(_waiting_stacks(guest), 1, "and so is its hold")
		assert_true(passes.is_empty())
		await _turn()
		assert_eq(passes, [[guest, tea]], "the same 2 turns")


	func test_a_different_imp_releases_the_waiters():
		ContentRegistry.status_effects[OTHER_IMP] = StatusEffectDefinition.from_dict({
			"id": OTHER_IMP, "effect_type": "buff", "stack_type": "passive", "max_stacks": "unlimited",
			"cleansable": false, "applicable_to": ["stall"], "granted_skills": []})
		ContentRegistry.imps[OTHER_IMP] = ImpDefinition.from_dict({
			"id": OTHER_IMP, "card_type": "imp", "status": OTHER_IMP})
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(2)
		await _turn()
		await _turn(func() -> void:
			assert_true(imps.attach(CardInstance.new(ContentRegistry.get_card_definition(OTHER_IMP)), tea)))
		assert_eq(EntryWait.get_turns(tea), 0, "the Usher is gone")
		assert_false(guest.is_waiting(), "released")
		assert_null(guest.get_status("waiting"))
		assert_true(passes.is_empty(), "without a pass")
		await _turn()
		assert_eq(_tile(guest), Vector2i(4, 0), "it walks on")


	func test_a_merge_keeps_the_waiter_and_its_fresh_stock_lets_it_in():
		var tea := BoardSystem.deploy_stall(ContentRegistry.get_definition("stalls", "barley_tea"), Vector2i(3, 1))
		_empty(_usher(tea))
		var guest := _guest(2)
		await _turn()
		assert_true(guest.is_waiting())
		await _turn(func() -> void:
			BoardSystem.deploy_stall(ContentRegistry.get_definition("stalls", "barley_tea"), Vector2i(3, 1)))
		assert_eq(tea.current_tier, 2, "Merged")
		assert_gt(tea.current_stock, 0, "a Merge refills Stock")
		assert_eq(EntryWait.get_turns(tea), 2, "the Usher stayed")
		assert_true(guest.is_waiting(), "and so did its waiter")
		await _turn()
		assert_eq(entries, [[guest, tea]], "it gets in at the next STALL_ENTRY")


	func test_a_spent_wait_does_not_restart_until_the_guest_walks():
		var tea := _empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(2)
		for i in 3:
			await _turn()
		assert_eq(passes, [[guest, tea]], "the wait ran out")
		# Something keeps it on the tile (an Encounter stops a move); its next try there:
		await _stall_entry()
		assert_false(guest.is_waiting(), "no second wait on the same tile")
		assert_eq(passes, [[guest, tea], [guest, tea]], "it just passes again")
		assert_false(EntryWait.can_start(guest, tea))
		# It walks off (GUEST_MOVEMENT) and comes back (a Lost step back): it may wait again.
		await TurnSystem._execute_guest_movement()
		assert_eq(_tile(guest), Vector2i(4, 0))
		assert_null(guest.entry_wait_spent_at, "walking clears the spent wait")
		guest.step_to(BoardSystem.board.paths[0], 3)
		await _stall_entry()
		assert_true(guest.is_waiting(), "back at the Tea after a walk: it waits again")


	# =============================================================================
	# The Night's end, the view, a full Night
	# =============================================================================

	func test_dawn_drifts_a_waiter_back_as_usual():
		_empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(3)
		await _stall_entry()
		assert_true(guest.is_waiting())
		var reputation := GameManager.reputation
		TurnSystem.is_running = true
		await TurnSystem._bring_dawn(TurnSystem.DawnReason.REPEATED_STATE)
		assert_false(guest in BoardSystem.active_guests, "it drifted back")
		assert_eq(GameManager.reputation, reputation - 1, "at the usual cost")
		TurnSystem.stop_level()


	func test_the_night_snapshot_sees_the_wait():
		_empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(2)
		await _turn()
		var waiting := NightStateSnapshot.capture(BoardSystem, TurnSystem.current_turn)
		await _turn()
		var later := NightStateSnapshot.capture(BoardSystem, TurnSystem.current_turn)
		assert_true(guest.is_waiting())
		assert_ne(waiting, later, "a wait that ticks is a new state")


	func test_the_view_shows_the_hold_and_the_turns_left():
		var view := RecordingBoardView.new()
		add_child(view)
		TurnSystem.set_board_view(view)
		BoardSystem.set_board_view(view)
		TileOccupancyManager.set_board_view(view)
		_empty(_usher(_place("barley_tea", 3)))
		var guest := _guest(2)
		var waiting_def := ContentRegistry.get_definition("status_effects", "waiting")
		view.calls.clear()
		await _turn()
		var applied := view.calls_to("queue_status_applied").filter(func(c: Dictionary) -> bool:
				return c.args[0] == guest)
		assert_eq(applied.size(), 1, "the Waiting status shows as it starts")
		assert_eq(applied[0].args[1], waiting_def)
		assert_eq(applied[0].args[2], 2)
		view.calls.clear()
		await _turn()
		var ticks := view.calls_to("queue_wait_tick")
		assert_eq(ticks.size(), 1, "the Crowd's Waiting popup, with the turns left")
		assert_eq(ticks[0].args, [guest, 1])
		view.calls.clear()
		await _turn()
		var removed := view.calls_to("queue_status_removed").filter(func(c: Dictionary) -> bool:
				return c.args[0] == guest)
		assert_eq(removed.size(), 1, "the hold goes with the final try")
		TurnSystem.set_board_view(null)
		BoardSystem.set_board_view(null)
		TileOccupancyManager.set_board_view(null)
		remove_child(view)
		view.free()


	func test_a_full_night_with_an_usher_ends_cleanly():
		var waits: Array = []
		var on_applied := func(target, status) -> void:
			if status.definition.id == "waiting":
				waits.append(target)
		EventBus.status_applied.connect(on_applied)
		setup_custom_queue(["hungry_traveler", "pilgrim", "hungry_traveler", "peddler", "hungry_traveler",
				"pilgrim", "hungry_traveler", "noble"])
		var tea := await place_stall("barley_tea", slot_behind_path(3))
		_usher(tea)
		await place_stall("stone_stacking", slot_behind_path(4))
		await run_level()
		EventBus.status_applied.disconnect(on_applied)
		assert_no_violations()
		assert_true(checker.is_level_ended(), "the Night ended")
		assert_false(waits.is_empty(), "guests waited at the Usher's Tea")
		for guest: GuestInstance in BoardSystem.active_guests:
			assert_false(guest.is_waiting(), "no waiter left behind")

# test/integration/test_one_visit_per_night.gd
extends "res://test/helpers/turn_test_base.gd"

## Core rule (Pern Jie, 2027-01-01): each guest enters each stall at most once per Night.
## Rulings:
## - What counts: a successful entry (TurnSystem._try_enter_stall seats the guest), served
##   or not: a serve that fulfills 0 (Dark Star) or a Crowd wait that times out still used
##   the visit. A refusal (no need the stall serves, no Stock, no seat, the Fee, an entry
##   refusal such as Wet) does not.
## - Kept per stall instance (GuestInstance.entered_stalls): a Merge keeps the stall, so it
##   stays visited; another stall of the same kind is a different stall.
## - A visited stall refuses the guest in the normal entry check, first, before the Fee step
##   and entry refusals: the guest passes it (on_pass_stall fires, e.g. walking back while
##   Lost), and no Fee or refusal skill fires (no Wet spent).
## - A multi-hit course (Sushi) is one entry; another round (Hotpot) is the same visit.
## - Clones and other summons are new guests: they start with no visits.
##
## Phase tests run STALL_ENTRY on guests placed on walkway tile (1, 0), in front of slot
## (1, 1); register_guest puts guests on the street settled (they can act).

const PlainGuest = preload("res://test/helpers/test_plain_guest.gd")
const Street3DViewScene = preload("res://src/ui/street_3d_view.tscn")
const FRONT: Vector2i = Vector2i(1, 0)
const SLOT: Vector2i = Vector2i(1, 1)

var passes: Array = []  # [[guest, stall]] from EventBus.guest_passed_stall
var entries: Array = []  # [[guest, stall]] from EventBus.guest_entered_stall


func before_each():
	super.before_each()
	PlainGuest.register()
	passes.clear()
	entries.clear()
	EventBus.guest_passed_stall.connect(_on_passed)
	EventBus.guest_entered_stall.connect(_on_entered)


func after_each():
	EventBus.guest_passed_stall.disconnect(_on_passed)
	EventBus.guest_entered_stall.disconnect(_on_entered)
	PlainGuest.unregister()
	await super.after_each()


func _on_passed(guest, stall) -> void:
	passes.append([guest, stall])


func _on_entered(guest, stall) -> void:
	entries.append([guest, stall])


func _place(stall_id: String, pos: Vector2i = SLOT) -> StallInstance:
	var stall := create_stall(stall_id)
	register_stall(stall, pos)
	return stall


func _guest(pos: Vector2i = FRONT, guest_id: String = PlainGuest.ID) -> GuestInstance:
	var guest := create_guest(guest_id)
	register_guest(guest, pos)
	return guest


func _stall_entry() -> void:
	await TurnSystem._execute_stall_entry()
	TurnSystem.current_phase = TurnSystem.Phase.IDLE


func _leave_stall(guest: GuestInstance) -> void:
	## Finish the guest's stay the usual way: its timer runs out in SERVICE_RESOLUTION.
	guest.service_turns_remaining = 1
	guest.wait_turns_remaining = 1
	await TurnSystem._execute_service_resolution()
	TurnSystem.current_phase = TurnSystem.Phase.IDLE
	assert_false(guest.is_in_stall, "left the stall")


# =============================================================================
# What counts as a visit
# =============================================================================

func test_a_stocked_stall_takes_a_guest_once():
	var tea := _place("barley_tea")
	var guest := _guest()
	await _stall_entry()
	assert_eq(entries, [[guest, tea]], "first visit: entered")
	assert_eq(guest.entered_stalls, [tea])
	assert_eq(guest.get_remaining_need("food"), 2, "served 1")
	await _leave_stall(guest)
	# Still in front of it (it didn't move) with Food left and the Tea stocked
	assert_true(tea.can_serve_guest(guest), "the stall itself could serve it")
	await _stall_entry()
	assert_false(guest.is_in_stall, "visited: refused")
	assert_eq(entries.size(), 1, "no second entry")
	assert_eq(passes, [[guest, tea]], "it passes the stall instead")
	assert_eq(guest.get_remaining_need("food"), 2, "not served again")


func test_a_refusal_is_not_a_visit():
	## No Stock: the guest passes, unvisited, and gets in once the stall has Stock again.
	var tea := _place("barley_tea")
	tea.current_stock = 0
	tea.restock_cooldown = 2
	var guest := _guest()
	await _stall_entry()
	assert_eq(passes, [[guest, tea]], "no Stock: passed")
	assert_true(guest.entered_stalls.is_empty(), "a refusal is not a visit")
	tea.current_stock = 2
	await _stall_entry()
	assert_true(guest.is_in_stall and guest.current_stall == tea, "entered once stocked")
	assert_eq(guest.entered_stalls, [tea])


func test_a_need_the_stall_does_not_serve_is_not_a_visit():
	var tea := _place("barley_tea")
	var guest := _guest()
	guest.current_needs["food"] = 0
	await _stall_entry()
	assert_eq(passes, [[guest, tea]])
	assert_true(guest.entered_stalls.is_empty())


func test_an_entry_refusal_is_not_a_visit_and_a_visit_spends_no_wet():
	## Wet turns the guest away at a Joy stall (its on_pre_enter_stall refusal, spending a
	## stack): not a visit. Once visited, the visit check comes first: Wet is not spent.
	var garden := _place("zen_garden")
	var guest := _guest()
	BoardSystem.inflict_status(guest, "wet", 1)
	await _stall_entry()
	assert_false(guest.is_in_stall, "Wet: refused")
	assert_true(guest.entered_stalls.is_empty(), "a refusal is not a visit")
	await _stall_entry()
	assert_true(guest.is_in_stall and guest.current_stall == garden, "dry: it gets in")
	await _leave_stall(guest)
	BoardSystem.inflict_status(guest, "wet", 1)
	await _stall_entry()
	assert_false(guest.is_in_stall, "visited")
	assert_eq(guest.get_status("wet").stacks, 1, "the visit check ran first: no Wet spent")


func test_a_serve_of_zero_still_uses_the_visit():
	## A Tea on the Dark Star spot (Fulfillment 1 - 1 = 0) still seats and serves the guest:
	## it entered, so it has had its visit.
	var tea := _place("barley_tea")
	BoardSystem.apply_status_effect(tea, "dark_star", 1)
	assert_eq(tea.get_fulfillment(), 0)
	var guest := _guest()
	await _stall_entry()
	assert_eq(entries, [[guest, tea]], "entered")
	assert_eq(guest.get_remaining_need("food"), 3, "served 0")
	assert_eq(tea.current_stock, 1, "the Stock was spent")
	await _leave_stall(guest)
	await _stall_entry()
	assert_eq(entries.size(), 1, "no second visit")
	assert_eq(passes, [[guest, tea]])


# =============================================================================
# Which stall: per instance
# =============================================================================

func test_another_stall_of_the_same_kind_is_a_new_stall():
	var first := _place("barley_tea")
	var second := _place("barley_tea", Vector2i(2, 1))
	var guest := _guest()
	await _stall_entry()
	await _leave_stall(guest)
	guest.current_tile = BoardSystem.board.get_tile_at(Vector2i(2, 0))
	await _stall_entry()
	assert_eq(entries, [[guest, first], [guest, second]], "two stalls, one visit each")
	assert_eq(guest.entered_stalls, [first, second], "in entry order")


func test_a_merge_keeps_the_stall_visited():
	var tea := BoardSystem.deploy_stall(ContentRegistry.get_definition("stalls", "barley_tea"), SLOT)
	var guest := _guest()
	await _stall_entry()
	await _leave_stall(guest)
	var merged := BoardSystem.deploy_stall(ContentRegistry.get_definition("stalls", "barley_tea"), SLOT)
	assert_same(merged, tea, "a Merge upgrades the same stall")
	assert_eq(merged.current_tier, 2)
	await _stall_entry()
	assert_false(guest.is_in_stall, "still visited after the Merge")
	assert_eq(passes, [[guest, tea]])


func test_each_guest_has_its_own_visits():
	var tea := _place("barley_tea")
	var first := _guest()
	await _stall_entry()
	await _leave_stall(first)
	var second := _guest()
	await _stall_entry()
	assert_true(second.is_in_stall and second.current_stall == tea, "a new guest gets in")
	assert_false(first.is_in_stall, "the first one does not")


func test_a_clone_starts_with_no_visits():
	## Monkey King clones copy needs, Coins and statuses, not visits: a clone is a new guest.
	var tea := _place("barley_tea")
	var king := _guest(FRONT, "monkey_king")
	await _stall_entry()
	await _leave_stall(king)
	var clone := BoardSystem.clone_guest(king)
	assert_eq(king.entered_stalls, [tea])
	assert_true(clone.entered_stalls.is_empty(), "the clone has not been anywhere")
	clone.arrived_this_turn = false  # next turn: it may act
	await _stall_entry()
	assert_true(clone.is_in_stall and clone.current_stall == tea, "the clone gets its own visit")
	assert_false(king.is_in_stall, "the original has had its visit")


# =============================================================================
# Stall kinds
# =============================================================================

func test_a_sushi_course_is_one_visit():
	var sushi := _place("sushi")
	var guest := _guest()
	await _stall_entry()
	assert_eq(entries, [[guest, sushi]], "one entry")
	assert_eq(guest.get_remaining_need("food"), 0, "three pieces, one visit")
	assert_eq(guest.entered_stalls, [sushi])


func test_a_service_stall_takes_a_guest_once():
	var garden := _place("zen_garden")
	var guest := _guest()
	await _stall_entry()
	assert_true(guest.is_in_stall and guest.current_stall == garden)
	await _leave_stall(guest)
	assert_gt(guest.get_remaining_need("joy"), 0, "Joy left to serve")
	assert_true(garden.can_serve_guest(guest), "a free seat it could use")
	await _stall_entry()
	assert_false(guest.is_in_stall, "visited: refused")
	assert_eq(passes, [[guest, garden]])


func test_a_crowd_wait_that_times_out_used_the_visit():
	## Crowd (Sumo Ring, 2 seats): one guest sits down, nobody joins, the wait times out.
	var ring := _place("sumo_ring")
	var guest := _guest()
	await _stall_entry()
	assert_true(guest.is_in_stall and guest.current_stall == ring, "seated to wait")
	await _leave_stall(guest)
	assert_eq(guest.get_remaining_need("joy"), 3, "timed out unserved")
	await _stall_entry()
	assert_false(guest.is_in_stall, "it sat down once: visited")
	assert_eq(passes, [[guest, ring]])


func test_another_round_is_the_same_visit():
	## Hotpot offers another round to a guest it fed: it stays seated (not a new entry).
	var hotpot := _place("hotpot")
	var guest := _guest()
	await _stall_entry()
	assert_true(guest.is_in_stall and guest.current_stall == hotpot)
	guest.service_turns_remaining = 1
	await TurnSystem._execute_service_resolution()
	TurnSystem.current_phase = TurnSystem.Phase.IDLE
	assert_true(guest.is_in_stall and guest.current_stall == hotpot, "seated for another round")
	assert_eq(guest.entered_stalls, [hotpot], "still the one visit")


# =============================================================================
# Lost: walking back past a stall it used
# =============================================================================

func test_a_lost_guest_walking_back_passes_a_stall_it_used():
	var tea := _place("barley_tea")
	var guest := _guest()
	await _stall_entry()
	await _leave_stall(guest)
	# It walks on to the next tile, then turns back while Lost
	await TurnSystem._execute_guest_movement()
	assert_eq(guest.current_tile.position, Vector2i(2, 0))
	BoardSystem.inflict_status(guest, "lost", 1)
	for skill in guest.skill_instances:
		if skill.definition.id == "lost_reverse_movement":
			skill.parameter_overrides["chance"] = 1.0
	await TurnSystem._execute_guest_movement()
	TurnSystem.current_phase = TurnSystem.Phase.IDLE
	assert_eq(guest.current_tile.position, FRONT, "walked back in front of the Tea")
	await _stall_entry()
	assert_false(guest.is_in_stall, "not served there again")
	assert_eq(passes, [[guest, tea]], "it passes the Tea (pass triggers fire)")
	assert_eq(guest.get_remaining_need("food"), 2)


# =============================================================================
# State and visibility
# =============================================================================

func test_the_night_snapshot_includes_visits():
	## A guest's visits change its future, so they are part of the loop-detection snapshot.
	var tea := _place("barley_tea")
	var guest := _guest()
	var before := NightStateSnapshot.capture(BoardSystem, 1)
	guest.record_stall_entry(tea)
	assert_ne(NightStateSnapshot.capture(BoardSystem, 1), before)


func test_the_guest_hover_lists_the_stalls_it_visited():
	var tea := _place("barley_tea")
	var garden := _place("zen_garden", Vector2i(2, 1))
	var guest := _guest()
	var street: Street3DView = Street3DViewScene.instantiate()
	add_child_autofree(street)
	for row: Array in street._info_rows({"guest": guest}):
		assert_ne(row[0], tr("UI_GUEST_VISITED"), "no Visited row before any visit")
	guest.record_stall_entry(tea)
	guest.record_stall_entry(garden)
	var rows: Array = street._info_rows({"guest": guest})
	assert_has(rows, [tr("UI_GUEST_VISITED"), "Barley Tea, Zen Garden"], "in entry order")

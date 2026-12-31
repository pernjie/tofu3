# test/integration/test_guest_summoned_flag.gd
extends "res://test/helpers/test_base.gd"

## GuestInstance.summoned / is_summoned(): true for a guest a skill or spell created out of
## thin air, false for a guest Arriving from the night's queues. Set only by BoardSystem:
##   - summon_guest (summon_guest effect: Cat Lady's Cat; Beast Call; debug console) -> true
##   - summon_guest_with_overrides (Lantern copies, Monkey King clones) -> true
##   - spawn_next_from_queue / spawn_next_beast_from_queue (TurnSystem waves, Parade) -> false
##   - arrive_next_from_queue (spawn_next_from_queue effect: Red Bean) -> false
## guest_flag_check reads it by name ("is_summoned") through GuestInstance.has_flag.


func before_each():
	super.before_each()
	BoardSystem.guest_queue.clear()
	BoardSystem.beast_queue.clear()


func after_each():
	BoardSystem.guest_queue.clear()
	BoardSystem.beast_queue.clear()
	super.after_each()


func _def(guest_id: String) -> GuestDefinition:
	return ContentRegistry.get_definition("guests", guest_id) as GuestDefinition


func _arrivals_since(before: Array) -> Array:
	return BoardSystem.active_guests.filter(func(g: GuestInstance) -> bool: return g not in before)


func _check(guest: GuestInstance, invert: bool) -> bool:
	var condition := SkillConditionFactory.create(
		{"type": "guest_flag_check", "flag": "is_summoned", "invert": invert, "target": "guest"})
	return condition.evaluate(TriggerContext.create("on_spawn").with_guest(guest), null)


# --- Spawn paths -------------------------------------------------------------------

func test_a_new_instance_is_not_summoned():
	assert_false(GuestInstance.new(_def("hungry_traveler")).is_summoned())


func test_queued_spawns_are_not_summoned():
	BoardSystem.guest_queue.append(_def("hungry_traveler"))
	BoardSystem.beast_queue.append(_def("kappa"))
	assert_false(BoardSystem.spawn_next_from_queue().is_summoned(), "wave guest")
	assert_false(BoardSystem.spawn_next_beast_from_queue().is_summoned(), "Parade Beast")


func test_arrive_next_from_queue_pops_emits_and_is_not_summoned():
	BoardSystem.guest_queue.append(_def("hungry_traveler"))
	BoardSystem.guest_queue.append(_def("peddler"))
	watch_signals(EventBus)
	var guest := BoardSystem.arrive_next_from_queue()
	assert_eq(guest.definition.id, "hungry_traveler")
	assert_false(guest.is_summoned(), "a queued guest Arriving early")
	assert_signal_emitted_with_parameters(EventBus, "guest_spawned", [guest])
	assert_eq(BoardSystem.guest_queue.size(), 1)
	assert_has(BoardSystem.active_guests, guest)


func test_arrive_next_from_an_empty_queue_is_null():
	assert_null(BoardSystem.arrive_next_from_queue())


func test_summon_guest_is_summoned():
	assert_true(BoardSystem.summon_guest(_def("hungry_traveler")).is_summoned())
	assert_true(BoardSystem.summon_guest(_def("kappa")).is_summoned(), "Beast Call path")


func test_summon_guest_with_overrides_is_summoned():
	var copy := BoardSystem.summon_guest_with_overrides(_def("hungry_traveler"), "", -1, {"food": 1}, 1)
	assert_true(copy.is_summoned())
	assert_eq(copy.current_money, 1)


func test_red_bean_pull_is_not_summoned():
	var red_bean := BoardSystem.deploy_stall(_def_stall("red_bean"), Vector2i(2, 1))
	BoardSystem.guest_queue.append(_def("peddler"))
	EventBus.stall_restocked.emit(red_bean)
	assert_eq(BoardSystem.active_guests.size(), 1)
	assert_false(BoardSystem.active_guests[0].is_summoned())


func test_cat_ladys_cat_is_summoned_and_she_is_not():
	BoardSystem.guest_queue.append(_def("cat_lady"))
	var before: Array = BoardSystem.active_guests.duplicate()
	var lady := BoardSystem.arrive_next_from_queue()
	var cat: GuestInstance = _arrivals_since(before).filter(func(g: GuestInstance) -> bool: return g != lady)[0]
	assert_false(lady.is_summoned())
	assert_eq(cat.definition.id, "cat")
	assert_true(cat.is_summoned())


func test_lantern_copies_are_summoned():
	BoardSystem.guest_queue.append(_def("lantern_bearer"))
	BoardSystem.guest_queue.append(_def("hungry_traveler"))
	var before: Array = BoardSystem.active_guests.duplicate()
	var bearer := BoardSystem.arrive_next_from_queue()
	var copies: Array = _arrivals_since(before).filter(func(g: GuestInstance) -> bool: return g != bearer)
	assert_eq(copies.size(), 2)
	for copy: GuestInstance in copies:
		assert_true(copy.is_summoned())


func test_monkey_king_clone_is_summoned():
	var king := BoardSystem.summon_guest(_def("monkey_king"))
	king.summoned = false  # as if it came from the wave
	var before: Array = BoardSystem.active_guests.duplicate()
	fire_for("on_need_fulfilled", TriggerContext.create("on_need_fulfilled") \
		.with_guest(king).with_source(king), [king])
	var clones := _arrivals_since(before)
	assert_eq(clones.size(), 1)
	assert_true(clones[0].is_summoned())
	assert_false(king.is_summoned())


# --- guest_flag_check ----------------------------------------------------------------

func test_flags_list_has_every_supported_flag():
	assert_eq(GuestInstance.FLAGS,
		["is_mythical_beast", "is_boss", "is_core_guest", "is_summoned", "arrived_this_turn"] as Array[String])


func test_has_flag_matches_the_queries():
	var guest := GuestInstance.new(_def("monkey_king"))
	guest.summoned = true
	assert_eq(guest.has_flag("is_boss"), guest.is_boss())
	assert_eq(guest.has_flag("is_mythical_beast"), guest.is_mythical_beast())
	assert_eq(guest.has_flag("is_core_guest"), guest.is_core_guest())
	assert_true(guest.has_flag("is_summoned"))
	assert_false(guest.has_flag("no_such_flag"))


func test_guest_flag_check_reads_is_summoned():
	var queued := GuestInstance.new(_def("hungry_traveler"))
	var summoned := GuestInstance.new(_def("hungry_traveler"))
	summoned.summoned = true
	assert_false(_check(queued, false))
	assert_true(_check(queued, true), "invert: not summoned")
	assert_true(_check(summoned, false))
	assert_false(_check(summoned, true))


func _def_stall(stall_id: String) -> StallDefinition:
	return ContentRegistry.get_definition("stalls", stall_id) as StallDefinition

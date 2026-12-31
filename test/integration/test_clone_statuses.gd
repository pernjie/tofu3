# test/integration/test_clone_statuses.gd
extends "res://test/helpers/test_base.gd"

## A clone copies every status the original guest has, with the same stacks and
## remaining duration, debuffs included (Pern Jie 2026-12-31). BoardSystem.clone_guest
## through StatusEffectSystem.copy_statuses: an exact copy, not an application (no
## on_pre_status, no status_applied / status_stack_changed, no fresh-application
## grace; skip_next_decay is copied as it is). Each copy has its own modifiers and
## granted SkillInstances on the clone and is independent afterwards. Aura statuses
## are not copied: the clone gains its own aura holds when it Arrives. The clone has
## its statuses before guest_spawned.

const RecordingBoardView = preload("res://test/helpers/recording_board_view.gd")
const TimeStatus = preload("res://test/helpers/test_time_status.gd")

## A test-only passive status with a stat modifier (no shipped guest status has one).
const COINS_STATUS: String = "test_clone_coins"

var guest: GuestInstance
var applied: Array = []
var stack_changes: Array = []


func before_each():
	super.before_each()
	TimeStatus.register()
	ContentRegistry.status_effects[COINS_STATUS] = StatusEffectDefinition.from_dict({
		"id": COINS_STATUS,
		"effect_type": "buff",
		"stack_type": "passive",
		"max_stacks": 10,
		"applicable_to": ["guest"],
		"stat_modifiers": [{"stat": "money", "operation": "add", "value_per_stack": 2}],
	})
	guest = _pilgrim(Vector2i(2, 0))
	applied.clear()
	stack_changes.clear()
	EventBus.status_applied.connect(_on_applied)
	EventBus.status_stack_changed.connect(_on_stack_changed)


func after_each():
	EventBus.status_applied.disconnect(_on_applied)
	EventBus.status_stack_changed.disconnect(_on_stack_changed)
	ContentRegistry.status_effects.erase(COINS_STATUS)
	TimeStatus.unregister()
	super.after_each()


func _on_applied(target, status) -> void:
	applied.append([target, status.definition.id])


func _on_stack_changed(status, old_stacks, new_stacks) -> void:
	stack_changes.append([status.target, status.definition.id, old_stacks, new_stacks])


func _pilgrim(pos: Vector2i, needs: Dictionary = {"food": 20, "joy": 20}) -> GuestInstance:
	var pilgrim := create_guest("pilgrim")
	pilgrim.current_needs = needs.duplicate()
	pilgrim.initial_needs = needs.duplicate()
	register_guest(pilgrim, pos)
	return pilgrim


func _statuses(who: GuestInstance) -> Dictionary:
	## status id -> [stacks, skip_next_decay], in the guest's order.
	var found: Dictionary = {}
	for status in who.status_effects:
		found[status.definition.id] = [status.stacks, status.skip_next_decay]
	return found


func _granted(who: GuestInstance, status_id: String) -> Array[SkillInstance]:
	var skills: Array[SkillInstance] = []
	for skill in who.skill_instances:
		if skill.granted_by_status_id == status_id:
			skills.append(skill)
	return skills


func _end_turn() -> void:
	status_effect_system._on_turn_ended(1)


# --- Same statuses, stacks and duration ---------------------------------------

func test_a_clone_copies_every_status_with_its_stacks_debuffs_included():
	BoardSystem.inflict_status(guest, "numb", 3)
	BoardSystem.inflict_status(guest, "spooked", 2)
	BoardSystem.inflict_status(guest, "bewitched", 4)
	BoardSystem.inflict_status(guest, "refreshed")
	BoardSystem.inflict_status(guest, "snacking", 5)
	var clone := BoardSystem.clone_guest(guest)
	assert_not_null(clone)
	assert_ne(clone, guest)
	assert_eq(_statuses(clone), _statuses(guest), "same statuses, stacks and grace, same order")
	assert_eq(clone.status_effects.map(func(s): return s.definition.id),
			["numb", "spooked", "bewitched", "refreshed", "snacking"])
	for status in clone.status_effects:
		assert_eq(status.target, clone, "%s is the clone's" % status.definition.id)
		assert_false(status in guest.status_effects, "%s is a separate instance" % status.definition.id)


func test_a_clone_copies_no_statuses_when_there_are_none():
	var clone := BoardSystem.clone_guest(guest)
	assert_eq(clone.status_effects.size(), 0)
	assert_eq(clone.skill_instances.size(), guest.skill_instances.size(), "only its own skills")


func test_a_fresh_time_status_copies_its_grace_and_expires_with_the_original():
	BoardSystem.inflict_status(guest, TimeStatus.ID, 1)
	var clone := BoardSystem.clone_guest(guest)
	assert_true(clone.get_status(TimeStatus.ID).skip_next_decay, "the grace is copied, not re-armed")
	_end_turn()
	assert_true(clone.has_status(TimeStatus.ID) and guest.has_status(TimeStatus.ID), "both live through the grace tick")
	_end_turn()
	assert_false(guest.has_status(TimeStatus.ID), "the original expires")
	assert_false(clone.has_status(TimeStatus.ID), "the clone expires on the same TURN_END")


func test_a_time_status_past_its_grace_is_not_given_a_new_one():
	BoardSystem.inflict_status(guest, TimeStatus.ID, 2)
	_end_turn()  # grace tick: 2 stacks, no grace left
	var clone := BoardSystem.clone_guest(guest)
	assert_eq(_statuses(clone)[TimeStatus.ID], [2, false], "same stacks, no fresh grace")
	_end_turn()
	assert_eq(clone.get_status(TimeStatus.ID).stacks, 1, "decays on the next TURN_END like the original")
	assert_eq(guest.get_status(TimeStatus.ID).stacks, 1)
	_end_turn()
	assert_false(clone.has_status(TimeStatus.ID))
	assert_false(guest.has_status(TimeStatus.ID))


# --- Not an application -------------------------------------------------------

func test_copying_fires_no_status_application_events():
	BoardSystem.inflict_status(guest, "numb", 2)
	BoardSystem.inflict_status(guest, "snacking", 1)
	applied.clear()
	stack_changes.clear()
	var clone := BoardSystem.clone_guest(guest)
	assert_eq(applied, [], "no status_applied for copies")
	assert_eq(stack_changes, [], "no status_stack_changed for copies")
	assert_eq(clone.get_status("numb").stacks, 2)


func test_the_clone_has_its_statuses_when_it_arrives():
	BoardSystem.inflict_status(guest, "numb", 2)
	BoardSystem.inflict_status(guest, "snacking", 3)
	var seen: Array = []
	var on_spawned := func(spawned: GuestInstance) -> void:
		seen.append(_statuses(spawned))
		seen.append(_granted(spawned, "snacking").map(func(s): return TriggerSystem.is_registered(s)))
	EventBus.guest_spawned.connect(on_spawned)
	BoardSystem.clone_guest(guest)
	EventBus.guest_spawned.disconnect(on_spawned)
	assert_eq(seen, [{"numb": [2, false], "snacking": [3, false]}, [true]],
			"guest_spawned sees the copied statuses and their registered skills")


func test_the_clone_still_cannot_act_on_its_arrival_turn():
	BoardSystem.inflict_status(guest, "refreshed")
	var clone := BoardSystem.clone_guest(guest)
	assert_true(clone.summoned)
	assert_false(clone.can_act())


# --- Granted skills and modifiers ---------------------------------------------

func test_granted_skills_are_the_clones_own_and_work():
	## Snacking 2: the clone's Joy also gives it 2 Food, from its own Snacking skill.
	BoardSystem.inflict_status(guest, "snacking", 2)
	var clone := BoardSystem.clone_guest(guest)
	var clone_skills := _granted(clone, "snacking")
	assert_eq(clone_skills.size(), 1)
	assert_eq(clone_skills[0].owner, clone)
	assert_false(clone_skills[0] in guest.skill_instances, "a separate SkillInstance")
	assert_true(TriggerSystem.is_registered(clone_skills[0]))
	BoardSystem.fulfill_and_notify(clone, "joy", 1, null)
	assert_eq(clone.get_remaining_need("food"), 18, "the clone's Snacking fed it 2 Food")
	assert_eq(clone.get_remaining_need("joy"), 19)
	assert_eq(guest.get_remaining_need("food"), 20, "the original's Snacking didn't fire")


func test_copied_debuff_skills_work_on_the_clone():
	## Numb lowers the clone's Food fulfillment and spends the clone's own stack.
	BoardSystem.inflict_status(guest, "numb", 2)
	var clone := BoardSystem.clone_guest(guest)
	var fed := BoardSystem.fulfill_and_notify(clone, "food", 3, null)
	assert_lt(fed, 3, "Numb lowered the clone's Food")
	assert_eq(clone.get_status("numb").stacks, 1, "the clone spent its own stack")
	assert_eq(guest.get_status("numb").stacks, 2, "the original's charges are untouched")


func test_stat_modifiers_apply_to_the_clone():
	BoardSystem.inflict_status(guest, COINS_STATUS, 3)
	var clone := BoardSystem.clone_guest(guest)
	assert_eq(clone.current_money, guest.current_money)
	assert_eq(clone.get_effective_money(), guest.current_money + 6, "3 stacks x +2 Coins on the clone")
	BoardSystem.revoke_status(guest, COINS_STATUS)
	assert_eq(guest.get_effective_money(), guest.current_money, "the original's modifier is gone")
	assert_eq(clone.get_effective_money(), clone.current_money + 6, "the clone's stays")


# --- Independence -------------------------------------------------------------

func test_statuses_are_independent_after_the_clone():
	BoardSystem.inflict_status(guest, "numb", 3)
	BoardSystem.inflict_status(guest, "snacking", 1)
	var clone := BoardSystem.clone_guest(guest)

	BoardSystem.consume_status_stacks(clone, clone.get_status("numb"), 2)
	assert_eq(clone.get_status("numb").stacks, 1)
	assert_eq(guest.get_status("numb").stacks, 3, "spending the clone's charges leaves the original's")

	BoardSystem.inflict_status(guest, "snacking", 2)
	assert_eq(guest.get_status("snacking").stacks, 3)
	assert_eq(clone.get_status("snacking").stacks, 1, "stacks gained later are the original's only")

	var original_skill: SkillInstance = _granted(guest, "snacking")[0]
	BoardSystem.revoke_status(guest, "snacking")
	assert_false(TriggerSystem.is_registered(original_skill))
	assert_true(clone.has_status("snacking"), "removing the original's leaves the clone's")
	assert_true(TriggerSystem.is_registered(_granted(clone, "snacking")[0]))

	BoardSystem.revoke_status(clone, "numb")
	assert_eq(guest.get_status("numb").stacks, 3, "and the other way round")


func test_the_clones_statuses_leave_with_it():
	BoardSystem.inflict_status(guest, "numb", 2)
	var clone := BoardSystem.clone_guest(guest)
	var clone_skill: SkillInstance = _granted(clone, "numb")[0]
	EventBus.guest_banished.emit(clone)
	assert_eq(clone.status_effects.size(), 0)
	assert_false(TriggerSystem.is_registered(clone_skill))
	assert_eq(guest.get_status("numb").stacks, 2)


func test_a_clone_of_a_clone_copies_the_clones_statuses():
	BoardSystem.inflict_status(guest, "numb", 3)
	BoardSystem.inflict_status(guest, "snacking", 2)
	var clone := BoardSystem.clone_guest(guest)
	BoardSystem.consume_status_stacks(clone, clone.get_status("numb"), 1)
	var second := BoardSystem.clone_guest(clone)
	assert_eq(_statuses(second), _statuses(clone), "the clone as it is now: Numb 2, Snacking 2")
	assert_eq(second.get_status("numb").stacks, 2)
	for skill in _granted(second, "snacking"):
		assert_eq(skill.owner, second)
	BoardSystem.fulfill_and_notify(second, "joy", 1, null)
	assert_eq(second.get_remaining_need("food"), 19, "its Snacking gives 2 Food, its Numb takes 1")
	assert_eq(second.get_status("numb").stacks, 1, "and spends its own Numb")
	assert_eq(clone.get_status("numb").stacks, 2)


# --- Monkey King --------------------------------------------------------------

func test_monkey_king_clones_carry_its_statuses():
	var king := create_guest("monkey_king")  # Food 3, Joy 3
	register_guest(king, Vector2i(3, 0))
	BoardSystem.inflict_status(king, "spooked", 2)
	BoardSystem.inflict_status(king, "bewitched", 1)
	king.current_needs["food"] -= 1
	applied.clear()
	fire_for("on_need_fulfilled", TriggerContext.create("on_need_fulfilled") \
		.with_guest(king).with_source(king).with_need_type("food").with_amount(1), [king])
	var clone: GuestInstance = BoardSystem.active_guests.back()
	assert_ne(clone, king)
	assert_eq(clone.definition.id, "monkey_king")
	assert_eq(_statuses(clone), {"spooked": [2, false], "bewitched": [1, false]})
	assert_eq(clone.current_needs, king.current_needs)
	assert_eq(applied, [], "a copy, not a new application")


# --- Auras --------------------------------------------------------------------

class TestCloneAuraStatuses:
	extends "res://test/helpers/test_base.gd"

	## A guest-targeting aura: Smelly Tofu's aura, overridden to give guests within 1
	## tile Refreshed (no shipped aura targets guests).
	var aura_system: AuraSystem
	var stall: StallInstance
	var guest: GuestInstance

	func before_each():
		super.before_each()
		aura_system = AuraSystem.new()
		add_child(aura_system)
		aura_system.set_board_system(BoardSystem)
		aura_system.set_status_effect_system(status_effect_system)
		BoardSystem.set_aura_system(aura_system)
		guest = create_guest("pilgrim")
		register_guest(guest, Vector2i(2, 0))
		stall = create_stall("smelly_tofu")
		register_stall(stall, Vector2i(2, 1))
		for skill in stall.skill_instances:
			if skill.definition.trigger_type == "aura":
				skill.parameter_overrides["target_type"] = "guest"
				skill.parameter_overrides["status_effect_id"] = "refreshed"
		aura_system.register_entity_auras(stall)

	func after_each():
		BoardSystem.set_aura_system(null)
		aura_system.clear_all()
		remove_child(aura_system)
		aura_system.free()
		super.after_each()

	func test_aura_statuses_are_held_by_the_aura_not_copied():
		BoardSystem.inflict_status(guest, "numb", 2)
		assert_true(guest.has_status("refreshed"), "the aura holds Refreshed on the original")
		var clone := BoardSystem.clone_guest(guest)
		assert_eq(clone.get_status("numb").stacks, 2, "a non-aura status is copied")
		assert_eq(clone.get_status("refreshed").stacks, 1, "the aura status once, not doubled")
		assert_eq(aura_system.get_held_status_ids(clone), ["refreshed"], "the aura holds it on the clone")

	func test_a_clone_out_of_range_loses_the_aura_status_and_the_original_keeps_it():
		var clone := BoardSystem.clone_guest(guest)
		var from_tile = clone.current_tile
		clone.current_tile = BoardSystem.board.get_tile_at(Vector2i(5, 0))
		EventBus.guest_moved.emit(clone, from_tile, clone.current_tile)
		assert_false(clone.has_status("refreshed"), "out of range: no stuck aura status")
		assert_true(guest.has_status("refreshed"))

	func test_removing_the_aura_revokes_it_from_both():
		var clone := BoardSystem.clone_guest(guest)
		aura_system.unregister_auras(stall)
		assert_false(guest.has_status("refreshed"))
		assert_false(clone.has_status("refreshed"))


# --- Board view ---------------------------------------------------------------

func test_the_board_view_shows_the_clones_statuses():
	var view := RecordingBoardView.new()
	BoardSystem.set_board_view(view)
	BoardSystem.inflict_status(guest, "numb", 3)
	BoardSystem.inflict_status(guest, "refreshed")
	view.calls.clear()
	var clone := BoardSystem.clone_guest(guest)
	var shown: Array = []
	for call in view.calls_to("queue_status_applied"):
		assert_eq(call.args[0], clone)
		shown.append([call.args[1].id, call.args[2]])
	assert_eq(shown, [["numb", 3], ["refreshed", 1]], "each copied status shows on the clone")
	var refreshed := view.calls_to("refresh").filter(func(c): return c.args[0] == clone)
	assert_false(refreshed.is_empty(), "the clone's entity is refreshed")
	var rows: Array = HanafudaCardAdapter.active_status_rows(clone).map(func(r): return r[0])
	assert_eq(rows, ["Numb 3", "Refreshed"], "the hover rows list the copies")
	BoardSystem.set_board_view(null)
	view.free()

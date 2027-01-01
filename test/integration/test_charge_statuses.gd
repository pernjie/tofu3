# test/integration/test_charge_statuses.gd
extends "res://test/helpers/test_base.gd"

## Trigger-consumed ("trigger") statuses: the five guest debuffs are charges. Each
## stack is one trigger of the granted skill, spent by its consume_status_stacks
## effect after the trigger resolves; TURN_END never touches them.
##   Wet        1 per stall entry it blocks (kept if something else also blocked it)
##   Lost       1 per movement check (once per GUEST_MOVEMENT, whatever the speed),
##              reversed or not
##   Bewitched  1 per serve checked (on_pre_serve), blocked or not
##   Spooked    1 per Joy fulfillment it lowers
##   Numb   1 per Food fulfillment it lowers

const RecordingBoardView = preload("res://test/helpers/recording_board_view.gd")
const CHARGES: Array[String] = ["wet", "lost", "bewitched", "spooked", "numb"]
const PlainGuest = preload("res://test/helpers/test_plain_guest.gd")


class TestChargeRules:
	extends "res://test/helpers/test_base.gd"

	var guest: GuestInstance
	var stall: StallInstance

	static func _set_chance(who: GuestInstance, skill_id: String, value: float) -> void:
		for skill in who.skill_instances:
			if skill.definition.id == skill_id:
				skill.parameter_overrides["chance"] = value

	func before_each():
		super.before_each()
		guest = create_guest("pilgrim")
		register_guest(guest, Vector2i(2, 0))
		stall = create_stall("barley_tea")
		register_stall(stall, Vector2i(2, 1))

	func _stacks(status_id: String, who: BaseInstance = null) -> int:
		var status = (who if who else guest).get_status(status_id)
		return status.stacks if status else 0

	func _pre_enter(who: GuestInstance = null, at: StallInstance = null) -> bool:
		var g: GuestInstance = who if who else guest
		var s: StallInstance = at if at else stall
		var context = TriggerContext.create("on_pre_enter_stall") \
			.with_guest(g).with_stall(s).with_source(g).with_target(g).with_entry_result()
		fire_for("on_pre_enter_stall", context, [g, s])
		return context.entry_result.get("blocked", false)

	func _pre_move() -> int:
		var context = TriggerContext.create("on_pre_move") \
			.with_guest(guest).with_source(guest).with_target(guest).with_movement_result()
		fire_for("on_pre_move", context, [guest])
		return context.movement_result.get("direction", 1)

	func _pre_serve(at: StallInstance = null) -> Dictionary:
		var s: StallInstance = at if at else stall
		var context = TriggerContext.create("on_pre_serve") \
			.with_guest(guest).with_stall(s).with_source(guest).with_target(guest).with_service_result()
		fire_for("on_pre_serve", context, [guest, s])
		return context.service_result

	func _registered(skill_id: String) -> bool:
		for skill in guest.skill_instances:
			if skill.definition.id == skill_id:
				return TriggerSystem.is_registered(skill)
		return false

	# --- Data shape --------------------------------------------------------

	func test_the_five_debuffs_are_trigger_statuses_without_turn_decay():
		for status_id in CHARGES:
			var def := ContentRegistry.get_definition("status_effects", status_id) as StatusEffectDefinition
			assert_eq(def.stack_type, "trigger", "%s is a charge status" % status_id)
			assert_eq(def.on_turn_end_effects.size(), 0, "%s has no turn decay" % status_id)

	func test_turn_end_never_spends_charges():
		for status_id in CHARGES:
			BoardSystem.inflict_status(guest, status_id, 3)
		for i in 4:
			status_effect_system._on_turn_ended(i + 1)
		for status_id in CHARGES:
			assert_eq(_stacks(status_id), 3, "%s keeps its stacks across turn ends" % status_id)

	# --- Wet ---------------------------------------------------------------

	func test_wet_spends_one_per_blocked_entry_and_clears_at_zero():
		BoardSystem.inflict_status(guest, "wet", 2)
		assert_true(_pre_enter(), "blocked")
		assert_eq(_stacks("wet"), 1)
		assert_true(_pre_enter(), "the last stack still blocks")
		assert_false(guest.has_status("wet"), "spent: removed at 0")
		assert_false(_registered("wet_block_entry"), "its granted skill is unregistered")
		assert_false(guest.skill_instances.any(func(s): return s.definition.id == "wet_block_entry"))
		assert_false(_pre_enter(), "dry: enters")

	func test_wet_is_kept_when_a_closed_stall_also_blocks_in_either_order():
		# Closed first (its skill registered before Wet's)
		BoardSystem.inflict_status(stall, "closed", 1)
		BoardSystem.inflict_status(guest, "wet", 1)
		assert_true(_pre_enter())
		assert_eq(_stacks("wet"), 1, "Closed stopped it anyway: Wet not spent")
		# Wet first (Closed applied to a second stall afterwards)
		var other := create_stall("barley_tea")
		register_stall(other, Vector2i(3, 1))
		BoardSystem.inflict_status(other, "closed", 1)
		assert_true(_pre_enter(guest, other))
		assert_eq(_stacks("wet"), 1, "order doesn't matter")
		BoardSystem.revoke_status(stall, "closed")
		assert_true(_pre_enter())
		assert_false(guest.has_status("wet"), "spent on the first stall only Wet blocked")

	func test_wet_is_kept_when_the_noble_refuses_a_free_stall():
		var noble := create_guest("noble")
		register_guest(noble, Vector2i(2, 0))
		BoardSystem.inflict_status(noble, "wet", 1)
		assert_true(_pre_enter(noble), "barley_tea is Free: the Noble refuses it")
		assert_eq(_stacks("wet", noble), 1, "Wet kept for a stall he would enter")

	func test_reapplying_wet_adds_charges_up_to_max():
		BoardSystem.inflict_status(guest, "wet", 1)
		BoardSystem.inflict_status(guest, "wet", 1)
		assert_eq(_stacks("wet"), 2, "1 Wet + 1 Wet = 2 stalls skipped")
		BoardSystem.inflict_status(guest, "wet", 20)
		assert_eq(_stacks("wet"), 10, "capped at max_stacks")

	# --- Lost --------------------------------------------------------------

	func test_lost_spends_one_per_movement_check_even_without_reversal():
		BoardSystem.inflict_status(guest, "lost", 2)
		_set_chance(guest, "lost_reverse_movement", 0.0)
		assert_eq(_pre_move(), 1, "the 25% roll failed: forward")
		assert_eq(_stacks("lost"), 1, "the movement at risk is spent anyway")
		_set_chance(guest, "lost_reverse_movement", 1.0)
		assert_eq(_pre_move(), -1, "the last stack still reverses")
		assert_false(guest.has_status("lost"))
		assert_eq(_pre_move(), 1, "found its way")

	# --- Bewitched ---------------------------------------------------------

	func test_bewitched_spends_one_per_serve_checked_blocked_or_not():
		BoardSystem.inflict_status(guest, "bewitched", 2)
		_set_chance(guest, "bewitched_block_fulfillment", 0.0)
		assert_eq(_pre_serve().get("fulfillment_multiplier", 1.0), 1.0, "roll failed: fulfills")
		assert_eq(_stacks("bewitched"), 1, "spent on the serve checked")
		_set_chance(guest, "bewitched_block_fulfillment", 1.0)
		assert_eq(_pre_serve().get("fulfillment_multiplier", 1.0), 0.0, "the last stack still blocks")
		assert_false(guest.has_status("bewitched"))

	func test_zen_garden_sees_bewitched_on_the_serve_that_spends_it_in_either_order():
		# Zen Garden registered before the Bewitched skill
		var garden := create_stall("zen_garden")
		register_stall(garden, Vector2i(3, 1))
		BoardSystem.inflict_status(guest, "bewitched", 1)
		_set_chance(guest, "bewitched_block_fulfillment", 0.0)
		assert_eq(_pre_serve(garden).get("fulfillment_bonus", 0), 1, "garden first: +1 for the debuff")
		assert_false(guest.has_status("bewitched"))
		# Zen Garden registered after the Bewitched skill
		TriggerSystem.unregister_entity_skills(garden)
		BoardSystem.inflict_status(guest, "bewitched", 1)
		_set_chance(guest, "bewitched_block_fulfillment", 0.0)
		TriggerSystem.register_entity_skills(garden)
		assert_eq(_pre_serve(garden).get("fulfillment_bonus", 0), 1, "garden last: still +1")
		assert_false(guest.has_status("bewitched"), "spent after every skill on the serve fired")

	# --- Spooked / Numb ------------------------------------------------

	func test_spooked_spends_only_when_it_lowers_joy():
		BoardSystem.inflict_status(guest, "spooked", 2)
		assert_eq(BoardSystem.fulfill_guest_need(guest, "food", 1, stall), 1, "Food is untouched")
		assert_eq(_stacks("spooked"), 2, "no Joy, no spend")
		assert_eq(BoardSystem.fulfill_guest_need(guest, "joy", 0, stall), 0)
		assert_eq(_stacks("spooked"), 2, "nothing to lower (e.g. a Bewitched-zeroed serve): no spend")
		assert_eq(BoardSystem.fulfill_guest_need(guest, "joy", 1, stall), 0, "1 Joy -1 = 0")
		assert_eq(_stacks("spooked"), 1)
		assert_eq(BoardSystem.fulfill_guest_need(guest, "joy", 2, stall), 1, "the last stack still lowers")
		assert_false(guest.has_status("spooked"))
		assert_eq(BoardSystem.fulfill_guest_need(guest, "joy", 1, stall), 1, "full Joy again")

	func test_spooked_is_not_spent_when_joy_is_already_full():
		guest.fulfill_need("joy", guest.get_remaining_need("joy"))
		BoardSystem.inflict_status(guest, "spooked", 1)
		BoardSystem.fulfill_guest_need(guest, "joy", 2, stall)
		assert_eq(_stacks("spooked"), 1, "no Joy left to lower")

	func test_numb_spends_only_when_it_lowers_food():
		BoardSystem.inflict_status(guest, "numb", 1)
		assert_eq(BoardSystem.fulfill_guest_need(guest, "joy", 1, stall), 1)
		assert_eq(_stacks("numb"), 1, "Joy is untouched")
		assert_eq(BoardSystem.fulfill_guest_need(guest, "food", 2, stall), 1, "2 Food -1")
		assert_false(guest.has_status("numb"))
		assert_eq(BoardSystem.fulfill_guest_need(guest, "food", 1, stall), 1, "the next Food is full")

	func test_each_lowered_fulfillment_is_one_trigger():
		## Two Food fulfillments for one serve (Candied Fruit's finisher is a second
		## fulfill): each one Numb lowers spends a stack, so the badge always
		## counts the reductions left.
		BoardSystem.inflict_status(guest, "numb", 2)
		BoardSystem.fulfill_guest_need(guest, "food", 1, stall)
		BoardSystem.fulfill_guest_need(guest, "food", 1, stall)
		assert_false(guest.has_status("numb"), "2 reductions, 2 stacks")

	# --- Events and visuals --------------------------------------------------

	func test_spending_emits_stack_change_then_removal_and_queues_visuals():
		var view := RecordingBoardView.new()
		BoardSystem.set_board_view(view)
		var changed: Array = []
		var removed: Array = []
		var on_changed := func(status, old_stacks, new_stacks): changed.append([status.definition.id, old_stacks, new_stacks])
		var on_removed := func(target, status): removed.append([target, status.definition.id])
		EventBus.status_stack_changed.connect(on_changed)
		EventBus.status_removed.connect(on_removed)

		BoardSystem.inflict_status(guest, "wet", 2)
		_pre_enter()
		assert_eq(changed, [["wet", 2, 1]], "2 -> 1 emits status_stack_changed")
		var deltas := view.calls_to("queue_status_stacks_changed")
		assert_eq(deltas.size(), 1)
		assert_eq(deltas[0].args[2], -1, "the badge shows -1")
		_pre_enter()
		assert_eq(removed, [[guest, "wet"]], "the last stack emits status_removed")
		assert_eq(view.calls_to("queue_status_removed").size(), 1)

		EventBus.status_stack_changed.disconnect(on_changed)
		EventBus.status_removed.disconnect(on_removed)
		BoardSystem.set_board_view(null)
		view.free()

	# --- Cleanses and stale spends -------------------------------------------

	func test_spending_a_cleansed_or_replaced_instance_is_a_no_op():
		var old_wet = BoardSystem.inflict_status(guest, "wet", 2)
		BoardSystem.revoke_status(guest, "wet")  # Baku / Footbath cleansed it
		assert_eq(BoardSystem.consume_status_stacks(guest, old_wet, 1), 0, "gone: nothing to spend")
		var new_wet = BoardSystem.inflict_status(guest, "wet", 2)
		assert_eq(BoardSystem.consume_status_stacks(guest, old_wet, 1), 0, "a stale instance never spends the new one")
		assert_eq(new_wet.stacks, 2)

	func test_footbath_cleanse_removes_charges_whole():
		var footbath := create_stall("footbath")
		register_stall(footbath, Vector2i(3, 1))
		BoardSystem.inflict_status(guest, "bewitched", 5)
		BoardSystem.inflict_status(guest, "wet", 3)
		fire_for("on_serve", TriggerContext.create("on_serve").with_guest(guest).with_stall(footbath) \
			.with_source(footbath).with_target(guest), [guest, footbath])
		assert_false(guest.has_status("bewitched"))
		assert_false(guest.has_status("wet"))
		assert_false(_pre_enter(), "no Wet skill left")

	# --- consume_status_stacks effect --------------------------------------

	func test_effect_spends_a_named_status_immediately_outside_a_trigger():
		BoardSystem.inflict_status(guest, "spooked", 3)
		var skill := SkillInstance.new(ContentRegistry.get_definition("skills", "wet_block_entry"), guest)
		var effect := SkillEffectFactory.create({"type": "consume_status_stacks", "status_id": "spooked", "amount": 2})
		assert_true(effect is ConsumeStatusStacksEffect)
		assert_true(effect.execute(TriggerContext.create("test"), skill).success)
		assert_eq(_stacks("spooked"), 1, "no trigger running: spent at once")
		effect.execute(TriggerContext.create("test"), skill)
		assert_false(guest.has_status("spooked"), "amount past the stacks removes it")

	func test_effect_without_a_status_to_spend_fails_cleanly():
		var skill := SkillInstance.new(ContentRegistry.get_definition("skills", "wet_block_entry"), guest)
		var effect := SkillEffectFactory.create({"type": "consume_status_stacks"})
		assert_false(effect.execute(TriggerContext.create("test"), skill).success, "not granted by a status")
		skill.granted_by_status_id = "wet"
		assert_false(effect.execute(TriggerContext.create("test"), skill).success, "guest has no Wet")

	func test_granted_skills_remember_their_status():
		BoardSystem.inflict_status(guest, "lost", 1)
		var granted = guest.skill_instances.filter(func(s): return s.definition.id == "lost_reverse_movement")
		assert_eq(granted.size(), 1)
		assert_eq(granted[0].granted_by_status_id, "lost")

	# --- TriggerSystem safety ----------------------------------------------

	func test_one_broadcast_spends_every_holders_last_stack():
		## Several charge holders on one trigger call, each losing its last stack
		## (unregistering its skill): every skill fires exactly once, none skipped.
		var holders: Array[GuestInstance] = [guest]
		for x in [3, 4]:
			var g := create_guest("pilgrim")
			register_guest(g, Vector2i(x, 0))
			holders.append(g)
		for g in holders:
			BoardSystem.inflict_status(g, "lost", 1)
			_set_chance(g, "lost_reverse_movement", 0.0)
		var context = TriggerContext.create("on_pre_move") \
			.with_guest(guest).with_source(guest).with_target(guest).with_movement_result()
		var results := TriggerSystem.trigger_skills("on_pre_move", context)
		assert_eq(results.size(), 6, "3 Lost skills x (roll + consume), none skipped")
		for g in holders:
			assert_false(g.has_status("lost"), "every holder spent its Lost")
		assert_eq(TriggerSystem._skills_by_trigger.get("on_pre_move", []).size(), 0,
			"registry clean after the call")

	func test_unregistering_during_a_trigger_call_is_deferred():
		BoardSystem.inflict_status(guest, "wet", 1)
		var skill = guest.skill_instances.filter(func(s): return s.definition.id == "wet_block_entry")[0]
		var live: Array = TriggerSystem._skills_by_trigger["on_pre_enter_stall"]
		TriggerSystem._trigger_depth = 1  # as if inside a trigger call
		TriggerSystem.unregister_skill(skill)
		assert_false(TriggerSystem.is_registered(skill), "stops firing at once")
		assert_has(live, skill, "but the list being iterated is untouched")
		TriggerSystem._finish_trigger_call()
		assert_eq(TriggerSystem._trigger_depth, 0)
		assert_does_not_have(live, skill, "erased once the outermost call returns")

	func test_reregistering_a_pending_skill_keeps_it():
		BoardSystem.inflict_status(guest, "wet", 1)
		var skill = guest.skill_instances.filter(func(s): return s.definition.id == "wet_block_entry")[0]
		TriggerSystem._trigger_depth = 1
		TriggerSystem.unregister_skill(skill)
		TriggerSystem.register_skill(skill)
		TriggerSystem._finish_trigger_call()
		assert_true(TriggerSystem.is_registered(skill))
		assert_eq(TriggerSystem._skills_by_trigger["on_pre_enter_stall"].count(skill), 1, "no duplicate")


class TestChargesThroughTurns:
	## Real turns through TurnSystem. A plain guest (PlainGuest: F3 J3, no ability) spawns
	## on turn 1 at route index 0 and walks 1 tile a turn, so on turn t it stands on index t - 1 and
	## tries the stall behind it in STALL_ENTRY.
	extends "res://test/helpers/turn_test_base.gd"

	var plain: GuestInstance = null
	var watched: String = ""
	var apply_on_turn_one: Dictionary = {}  # status id -> stacks, applied on turn apply_turn
	var apply_turn: int = 1
	var chance: float = -1.0  # >= 0: override the watched status's 25% chance
	var after_turn_end: Dictionary = {}  # turn -> {stacks, index, food, joy}
	var entries: Array = []  # [turn, stall id, route index]

	func before_each():
		super.before_each()
		PlainGuest.register()
		plain = null
		watched = ""
		apply_on_turn_one = {}
		apply_turn = 1
		chance = -1.0
		after_turn_end = {}
		entries = []
		EventBus.turn_ended.connect(_on_turn_ended)
		EventBus.guest_entered_stall.connect(_on_entered)

	func after_each():
		PlainGuest.unregister()
		EventBus.turn_ended.disconnect(_on_turn_ended)
		EventBus.guest_entered_stall.disconnect(_on_entered)
		await super.after_each()

	func _stacks() -> int:
		var status = plain.get_status(watched) if plain else null
		return status.stacks if status else 0

	func _on_turn_ended(turn: int) -> void:
		if plain:
			after_turn_end[turn] = {
				"stacks": _stacks(), "index": plain.path_index,
				"food": plain.get_remaining_need("food"), "joy": plain.get_remaining_need("joy"),
			}

	func _on_entered(_guest, stall) -> void:
		entries.append([TurnSystem.current_turn, stall.definition.id, stall.board_position.x])

	func _player_action(turn: int) -> void:
		if turn == 1:
			plain = BoardSystem.active_guests[0]
		if turn != apply_turn:
			return
		for status_id in apply_on_turn_one:
			BoardSystem.inflict_status(plain, status_id, apply_on_turn_one[status_id])
		if chance >= 0.0:
			_set_chance(plain, "lost_reverse_movement", chance)
			_set_chance(plain, "bewitched_block_fulfillment", chance)

	func _grab_guest(turn: int) -> void:
		if turn == 1:
			plain = BoardSystem.active_guests[0]

	static func _set_chance(who: GuestInstance, skill_id: String, value: float) -> void:
		for skill in who.skill_instances:
			if skill.definition.id == skill_id:
				skill.parameter_overrides["chance"] = value

	# --- Paper Boats ---------------------------------------------------------

	func test_paper_boats_one_wet_skips_exactly_the_next_stall():
		## Serve lands in SERVICE_RESOLUTION of turn 5, the guest walks to index 2
		## that turn: the Barley Tea there is skipped, the next one is entered.
		watched = "wet"
		setup_custom_queue([PlainGuest.ID])
		await place_stall("paper_boats", slot_behind_path(1))
		for i in [2, 3, 4]:
			await place_stall("barley_tea", slot_behind_path(i))
		await run_level(_grab_guest)

		assert_eq(entries.size(), 3, "Paper Boats, then the Barley Teas at 3 and 4: %s" % [entries])
		assert_eq(entries[0].slice(1), ["paper_boats", 1])
		assert_eq(entries[1].slice(1), ["barley_tea", 3], "only index 2 was skipped")
		assert_eq(entries[2].slice(1), ["barley_tea", 4])
		assert_eq(after_turn_end[5].stacks, 0, "the 1 Wet was spent on index 2 the turn it landed")
		assert_no_violations()

	func test_paper_boats_wet_persists_across_empty_tiles_until_a_stall():
		watched = "wet"
		setup_custom_queue([PlainGuest.ID])
		await place_stall("paper_boats", slot_behind_path(1))
		await place_stall("barley_tea", slot_behind_path(4))
		await place_stall("barley_tea", slot_behind_path(5))
		await play_turns(8, _grab_guest)

		assert_eq(after_turn_end[5].stacks, 1, "turn 5: Wet lands, index 2 is empty")
		assert_eq(after_turn_end[6].stacks, 1, "turn 6: index 3 empty, still Wet")
		assert_eq(after_turn_end[7].stacks, 0, "turn 7: spent skipping the Barley Tea at 4")
		assert_eq(entries.slice(1), [[8, "barley_tea", 5]], "turn 8 enters the next one")
		assert_no_violations()

	# --- Multi-stack ---------------------------------------------------------

	func test_two_wet_skip_two_stalls_then_the_guest_enters():
		watched = "wet"
		apply_on_turn_one = {"wet": 2}
		setup_custom_queue([PlainGuest.ID])
		for i in [2, 3, 4]:
			await place_stall("barley_tea", slot_behind_path(i))
		await play_turns(6, _player_action)

		assert_eq([after_turn_end[2].stacks, after_turn_end[3].stacks, after_turn_end[4].stacks],
			[2, 1, 0], "index 1 empty, then 1 per skipped stall")
		assert_eq(entries, [[5, "barley_tea", 4]])
		assert_no_violations()

	# --- Lost ----------------------------------------------------------------

	func test_lost_without_reversal_is_spent_on_the_first_move():
		watched = "lost"
		apply_on_turn_one = {"lost": 1}
		chance = 0.0
		setup_custom_queue([PlainGuest.ID])
		await play_turns(4, _player_action)
		assert_eq(after_turn_end[1].stacks, 1, "applied after turn 1's move")
		assert_eq(after_turn_end[2].index, 1, "turn 2: forward")
		assert_eq(after_turn_end[2].stacks, 0, "the movement checked spent it")
		assert_no_violations()

	func test_fast_guest_spends_one_lost_per_movement_not_per_tile():
		watched = "lost"
		apply_on_turn_one = {"lost": 2}
		chance = 0.0
		setup_custom_queue(["ninja"])
		await play_turns(4, _player_action)
		assert_eq(after_turn_end[2].index - after_turn_end[1].index, 2, "the Ninja walks 2 tiles")
		assert_eq(after_turn_end[2].stacks, 1, "one movement, one stack")
		assert_eq(after_turn_end[3].stacks, 0)
		assert_no_violations()

	func test_lost_keeps_while_in_a_stall_and_is_spent_on_leaving():
		watched = "lost"
		apply_on_turn_one = {"lost": 1}
		apply_turn = 2  # after entering on turn 2
		chance = 0.0
		setup_custom_queue([PlainGuest.ID])
		await place_stall("stone_stacking", slot_behind_path(1))  # Service, duration 3
		await play_turns(7, _player_action)
		assert_eq(entries, [[2, "stone_stacking", 1]])
		for turn in [2, 3, 4]:
			assert_eq(after_turn_end[turn].stacks, 1, "turn %d: in the stall, no movement check" % turn)
		assert_eq(after_turn_end[5].index, 2, "turn 5: served, walks on")
		assert_eq(after_turn_end[5].stacks, 0, "spent on that move")
		assert_no_violations()

	# --- Bewitched -----------------------------------------------------------

	func test_bewitched_waits_across_empty_tiles_and_is_spent_by_a_stocked_serve():
		watched = "bewitched"
		apply_on_turn_one = {"bewitched": 1}
		chance = 1.0
		setup_custom_queue([PlainGuest.ID])
		await place_stall("barley_tea", slot_behind_path(4))
		await place_stall("barley_tea", slot_behind_path(5))
		await play_turns(7, _player_action)
		for turn in [1, 2, 3, 4]:
			assert_eq(after_turn_end[turn].stacks, 1, "turn %d: no serve yet" % turn)
		assert_eq(after_turn_end[5].stacks, 0, "spent by the Barley Tea serve at 4")
		var food := base_need(PlainGuest.ID, "food")
		assert_eq(after_turn_end[5].food, food, "and that serve fulfilled nothing")
		assert_eq(after_turn_end[6].food, food - 1, "the next serve fulfills normally")
		assert_no_violations()

	func test_bewitched_is_spent_when_a_service_stall_serves_not_on_entry():
		watched = "bewitched"
		apply_on_turn_one = {"bewitched": 2}
		chance = 0.0
		setup_custom_queue([PlainGuest.ID])
		await place_stall("stone_stacking", slot_behind_path(1))  # Service, duration 3
		await play_turns(6, _player_action)
		assert_eq(entries, [[2, "stone_stacking", 1]])
		assert_eq(after_turn_end[4].stacks, 2, "entered turn 2, still being served")
		assert_eq(after_turn_end[5].stacks, 1, "served on turn 5: 1 serve checked")
		assert_no_violations()

	# --- Spooked / Numb --------------------------------------------------

	func test_spooked_waits_through_food_serves_and_is_spent_by_joy():
		watched = "spooked"
		apply_on_turn_one = {"spooked": 2}
		setup_custom_queue([PlainGuest.ID])
		await place_stall("barley_tea", slot_behind_path(2))
		await place_stall("stone_stacking", slot_behind_path(3))  # Joy 2, duration 3
		await play_turns(8, _player_action)
		assert_eq(after_turn_end[3].food, base_need(PlainGuest.ID, "food") - 1, "turn 3: Food served")
		assert_eq(after_turn_end[3].stacks, 2, "Food doesn't spend Spooked")
		assert_eq(after_turn_end[6].stacks, 2, "still in Stone Stacking")
		assert_eq(after_turn_end[7].joy, base_need(PlainGuest.ID, "joy") - 1, "turn 7: Joy 2 - 1 Spooked")
		assert_eq(after_turn_end[7].stacks, 1, "one lowered Joy, one stack")
		assert_no_violations()

	func test_numb_lowers_one_food_serve_then_is_gone():
		watched = "numb"
		apply_on_turn_one = {"numb": 1}
		setup_custom_queue([PlainGuest.ID])
		await place_stall("barley_tea", slot_behind_path(2))
		await place_stall("barley_tea", slot_behind_path(3))
		await play_turns(5, _player_action)
		assert_eq(after_turn_end[2].stacks, 1, "turn 2: nothing served yet")
		var food := base_need(PlainGuest.ID, "food")
		assert_eq(after_turn_end[3].food, food, "turn 3: 1 Food - 1 = 0")
		assert_eq(after_turn_end[3].stacks, 0)
		assert_eq(after_turn_end[4].food, food - 1, "turn 4: full Food")
		assert_no_violations()


class TestEncounterCharges:
	## Beast Encounters through TurnSystem. On turn 2 a beast is summoned at index
	## 3; on turn 3 it steps to 2, the Pilgrim steps to 2, and they meet in
	## BEAST_INTERACTION (an Encountered guest sits out that turn).
	extends "res://test/helpers/turn_test_base.gd"

	var pilgrim: GuestInstance = null
	var beast: GuestInstance = null
	var beast_id: String = ""
	var watched: String = ""
	var lost_chance: float = -1.0
	var after_turn_end: Dictionary = {}  # turn -> {stacks, index}
	var at_movement: Dictionary = {}  # turn -> watched stacks when GUEST_MOVEMENT starts
	var entries: Array = []  # [turn, slot]

	func before_each():
		super.before_each()
		pilgrim = null
		beast = null
		lost_chance = -1.0
		after_turn_end = {}
		at_movement = {}
		entries = []
		EventBus.turn_ended.connect(_on_turn_ended)
		EventBus.phase_changed.connect(_on_phase)
		EventBus.guest_entered_stall.connect(_on_entered)

	func after_each():
		EventBus.turn_ended.disconnect(_on_turn_ended)
		EventBus.phase_changed.disconnect(_on_phase)
		EventBus.guest_entered_stall.disconnect(_on_entered)
		await super.after_each()

	func _stacks() -> int:
		if not pilgrim:
			return -1
		var status = pilgrim.get_status(watched)
		return status.stacks if status else 0

	func _on_turn_ended(turn: int) -> void:
		if pilgrim:
			after_turn_end[turn] = {"stacks": _stacks(), "index": pilgrim.path_index}

	func _on_phase(phase: String) -> void:
		if phase == "guest_movement":
			at_movement[TurnSystem.current_turn] = _stacks()

	func _on_entered(guest, stall) -> void:
		if guest == pilgrim:
			entries.append([TurnSystem.current_turn, stall.board_position])

	func _player_action(turn: int) -> void:
		if turn == 1:
			pilgrim = BoardSystem.active_guests[0]
		elif turn == 2:
			assert_eq(pilgrim.path_index, 1)
			beast = BoardSystem.summon_guest(ContentRegistry.get_definition("guests", beast_id), "", 3)
			if beast_id == "baku":
				BoardSystem.inflict_status(pilgrim, "spooked", 1)  # Baku needs a debuff to eat
		elif turn == 3:
			assert_true(pilgrim.interacted_this_turn, "met the beast this turn")
			assert_eq(_stacks(), 1, "1 %s from the Encounter" % watched)
			# Off the board, so it can't meet the Pilgrim again
			BoardSystem.remove_guest(beast)
			if lost_chance >= 0.0:
				for skill in pilgrim.skill_instances:
					if skill.definition.id == "lost_reverse_movement":
						skill.parameter_overrides["chance"] = lost_chance

	func _run_wet_case(id: String, stall_indexes: Array, blocked_turn: int) -> void:
		beast_id = id
		watched = "wet"
		setup_custom_queue(["pilgrim"])
		for i in stall_indexes:
			await place_stall("barley_tea", slot_behind_path(i))
		await play_turns(blocked_turn + 2, _player_action)

		for turn in range(3, blocked_turn):
			assert_eq(after_turn_end[turn].stacks, 1, "turn %d: no stall tried yet, still Wet" % turn)
		assert_eq(after_turn_end[blocked_turn].index, stall_indexes[0], "walked onto the first stall's tile")
		assert_eq(after_turn_end[blocked_turn].stacks, 0, "spent skipping it")
		assert_eq(entries, [[blocked_turn + 1, slot_behind_path(stall_indexes[1])]],
			"exactly one stall skipped; the next one is entered")
		assert_no_violations()

	func test_hanzaki_failed_banish_wet_skips_one_stall():
		await _run_wet_case("hanzaki", [3, 4], 4)

	func test_akashita_wet_skips_one_stall():
		await _run_wet_case("akashita", [3, 4], 4)

	func test_hanzaki_wet_crosses_empty_tiles_then_skips_one_stall():
		await _run_wet_case("hanzaki", [5, 6], 6)

	func test_akashita_wet_crosses_empty_tiles_then_skips_one_stall():
		await _run_wet_case("akashita", [5, 6], 6)

	func test_baku_lost_affects_one_movement_then_expires():
		beast_id = "baku"
		watched = "lost"
		lost_chance = 1.0
		setup_custom_queue(["pilgrim"])
		await play_turns(6, _player_action)

		assert_false(pilgrim.has_status("spooked"), "Baku ate the Spooked")
		assert_eq(after_turn_end[3].stacks, 1, "the Encountered guest sat out its move: Lost unspent")
		assert_eq(at_movement[4], 1, "still Lost when turn 4's GUEST_MOVEMENT starts")
		assert_eq(after_turn_end[4].index, 1, "turn 4: walked backwards (2 -> 1)")
		assert_eq(after_turn_end[4].stacks, 0, "that movement check spent it")
		assert_eq(after_turn_end[5].index, 2, "turn 5: forward again")
		assert_no_violations()

	func test_baku_lost_is_spent_even_when_the_roll_fails():
		beast_id = "baku"
		watched = "lost"
		lost_chance = 0.0
		setup_custom_queue(["pilgrim"])
		await play_turns(5, _player_action)
		assert_eq(after_turn_end[4].index, 3, "turn 4: forward (2 -> 3)")
		assert_eq(after_turn_end[4].stacks, 0, "1 Lost = 1 movement at risk")
		assert_no_violations()

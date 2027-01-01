# test/integration/test_feng_shui.gd
extends "res://test/helpers/test_base.gd"

## The Hustler's feng shui (FengShuiMechanic + SlotStatusSystem): each Night one slot is the
## Bright Star (+1 Fulfillment to the stall on it) and another the Dark Star (-1), rolled in
## RunProgression.prepare_level from the mechanic's own GameRng stream.

const MECHANIC_ID: String = "feng_shui"
const BRIGHT: String = "bright_star"
const DARK: String = "dark_star"
const Street3DViewScene = preload("res://src/ui/street_3d_view.tscn")
const RecordingBoardView = preload("res://test/helpers/recording_board_view.gd")


class TestRoll:
	extends "res://test/helpers/test_base.gd"

	var _hustler: HeroDefinition
	var _saved_mechanics: Array[Dictionary] = []

	func before_each():
		super.before_each()
		_hustler = ContentRegistry.get_definition("heroes", "hustler")
		_saved_mechanics = _hustler.mechanics

	func after_each():
		_hustler.mechanics = _saved_mechanics
		GameManager.current_run = null
		super.after_each()

	func _spots() -> Array:
		return GameManager.current_run.level_plan.mechanics[MECHANIC_ID].spots

	func _queue_ids() -> Array:
		return RunProgression.build_guest_queue(GameManager.current_run).map(func(d): return d.id)

	func test_one_bright_and_one_dark_spot_on_distinct_slots():
		for run_seed in range(1, 41):
			RunProgression.start_run("hustler", "standard_run", run_seed)
			var slots := RunProgression.build_board(GameManager.current_run).get_valid_stall_positions()
			var spots := _spots()
			assert_eq(spots.map(func(s): return s.status_effect_id), [BRIGHT, DARK])
			assert_ne(spots[0].pos, spots[1].pos, "seed %d: distinct slots" % run_seed)
			for spot in spots:
				assert_has(slots, spot.pos, "seed %d: on a placement slot" % run_seed)

	func test_the_roll_is_deterministic_per_seed():
		RunProgression.start_run("hustler", "standard_run", 99)
		var first := _spots().duplicate(true)
		RunProgression.complete_level(true)
		var second := _spots().duplicate(true)
		RunProgression.start_run("hustler", "standard_run", 99)
		assert_eq(_spots(), first)
		RunProgression.complete_level(true)
		assert_eq(_spots(), second)
		var differs := false
		for run_seed in range(1, 20):
			RunProgression.start_run("hustler", "standard_run", run_seed)
			differs = differs or _spots() != first
		assert_true(differs, "other seeds roll other spots")

	func test_guest_queues_are_the_same_with_or_without_the_mechanic():
		for run_seed in [3, 17, 256]:
			RunProgression.start_run("hustler", "standard_run", run_seed)
			var with_spots := [GameManager.current_run.level_plan.group_index, _queue_ids()]
			_hustler.mechanics = [] as Array[Dictionary]
			RunProgression.start_run("hustler", "standard_run", run_seed)
			assert_eq(GameManager.current_run.level_plan.mechanics, {})
			assert_eq([GameManager.current_run.level_plan.group_index, _queue_ids()], with_spots,
				"seed %d" % run_seed)
			_hustler.mechanics = _saved_mechanics

	func test_the_tamer_rolls_nothing():
		RunProgression.start_run("tamer", "standard_run", 5)
		assert_eq(GameManager.current_run.level_plan.mechanics, {})
		for domain: String in GameRng.get_state():
			assert_false(domain.begins_with(HeroMechanic.RNG_DOMAIN_PREFIX), "no mechanic stream drawn")

	func test_a_spot_never_repeats_last_nights_slot():
		RunProgression.start_run("hustler", "standard_run", 8)
		var run: GameManager.RunState = GameManager.current_run
		for night in 200:
			var last := {}
			for spot in _spots():
				last[spot.status_effect_id] = spot.pos
			RunProgression.prepare_level(run)
			for spot in _spots():
				assert_ne(spot.pos, last[spot.status_effect_id], "roll %d: %s moved" % [night, spot.status_effect_id])

	func test_spots_never_land_under_a_kept_relic():
		RunProgression.start_run("hustler", "standard_run", 12)
		var run: GameManager.RunState = GameManager.current_run
		var toad := ContentRegistry.get_definition("relics", "money_toad")
		for pos in [Vector2i(2, 1), Vector2i(4, 1), Vector2i(5, 1)]:
			run.relics_on_board[pos] = {"definition": toad, "persistent_state": {}}
		for night in 100:
			RunProgression.prepare_level(run)
			for spot in _spots():
				assert_false(run.relics_on_board.has(spot.pos), "roll %d: %s free of relics" % [night, spot.pos])

	func _mechanic() -> FengShuiMechanic:
		return HeroMechanic.create(_hustler.mechanics[0]) as FengShuiMechanic

	func _keep_relics_except(run: GameManager.RunState, free: Array) -> void:
		var toad := ContentRegistry.get_definition("relics", "money_toad")
		for pos in RunProgression.build_board(run).get_valid_stall_positions():
			if pos not in free:
				run.relics_on_board[pos] = {"definition": toad, "persistent_state": {}}

	func test_backstop_drops_the_move_rule_before_a_spot():
		## Two free slots, and the Dark Star's only other choice is the one the Bright Star
		## just took: it stays on last Night's slot rather than vanish.
		RunProgression.start_run("hustler", "standard_run", 1)
		var run: GameManager.RunState = GameManager.current_run
		var a := Vector2i(1, 1)
		var b := Vector2i(6, 1)
		_keep_relics_except(run, [a, b])
		var previous := {"spots": [{"status_effect_id": BRIGHT, "pos": a},
			{"status_effect_id": DARK, "pos": a}]}
		var mechanic := _mechanic()
		var plan := mechanic.plan_night(run, previous)
		mechanic.free()
		assert_eq(plan.spots, [{"status_effect_id": BRIGHT, "pos": b},
			{"status_effect_id": DARK, "pos": a}])

	func test_backstop_skips_a_spot_with_no_free_slot():
		RunProgression.start_run("hustler", "standard_run", 1)
		var run: GameManager.RunState = GameManager.current_run
		_keep_relics_except(run, [Vector2i(3, 1)])
		var mechanic := _mechanic()
		var plan := mechanic.plan_night(run, {})
		mechanic.free()
		assert_eq(plan.spots, [{"status_effect_id": BRIGHT, "pos": Vector2i(3, 1)}],
			"the Bright Star takes the last slot, the Dark Star has none")


class TestInNight:
	extends "res://test/helpers/session_test_base.gd"

	var bright: Vector2i
	var dark: Vector2i

	func before_each():
		super.before_each()
		RunProgression.start_run("hustler", "standard_run", RUN_SEED)
		bright = spot_pos(BRIGHT)
		dark = spot_pos(DARK)

	func spot_pos(status_id: String) -> Variant:
		## Where the current plan put `status_id`'s spot, or null.
		for spot: Dictionary in GameManager.current_run.level_plan.mechanics[MECHANIC_ID].spots:
			if spot.status_effect_id == status_id:
				return spot.pos
		return null

	func _plain_slot() -> Vector2i:
		for pos in BoardSystem.board.get_valid_stall_positions():
			if pos != bright and pos != dark and session.is_valid_relic_placement(pos):
				return pos
		fail_test("no plain slot")
		return Vector2i.ZERO

	func _status_ids(entity: BaseInstance) -> Array:
		return entity.status_effects.map(func(s): return s.definition.id)

	func test_the_slots_are_marked_before_the_first_turn():
		await start_session(false)
		assert_eq(session.slot_status_system.get_status_ids_at(bright), [BRIGHT] as Array[String])
		assert_eq(session.slot_status_system.get_status_ids_at(dark), [DARK] as Array[String])
		assert_eq(session.slot_status_system.get_marks().size(), 2)

	func test_plus_and_minus_one_fulfillment():
		await start_session()
		assert_true(await session.play_card(give_card("barley_tea"), _plain_slot()))
		var plain: int = BoardSystem.stalls.values()[0].get_fulfillment()
		await next_turn()
		assert_true(await session.play_card(give_card("barley_tea"), bright))
		await next_turn()
		assert_true(await session.play_card(give_card("barley_tea"), dark))
		var on_bright: StallInstance = BoardSystem.stalls[bright]
		var on_dark: StallInstance = BoardSystem.stalls[dark]
		assert_eq(_status_ids(on_bright), [BRIGHT])
		assert_eq(_status_ids(on_dark), [DARK])
		assert_eq(on_bright.get_fulfillment(), plain + 1)
		assert_eq(on_dark.get_fulfillment(), plain - 1)

	func test_fulfillment_never_goes_below_zero():
		## Roasted Chestnuts has Fulfillment 0: the Dark Star keeps it at 0, the Bright Star lifts it to 1.
		await start_session()
		assert_true(await session.play_card(give_card("roasted_chestnuts"), dark))
		await next_turn()
		assert_true(await session.play_card(give_card("roasted_chestnuts"), bright))
		assert_eq(BoardSystem.stalls[dark].get_fulfillment(), 0)
		assert_eq(BoardSystem.stalls[bright].get_fulfillment(), 1)

	func test_a_merge_keeps_the_spot():
		await start_session()
		assert_true(await session.play_card(give_card("barley_tea"), bright))
		var t1: int = BoardSystem.stalls[bright].get_fulfillment()
		await next_turn()
		assert_true(await session.play_card(give_card("barley_tea"), bright), "Merge")
		var stall: StallInstance = BoardSystem.stalls[bright]
		assert_eq(stall.current_tier, 2)
		assert_eq(_status_ids(stall), [BRIGHT], "still on the Bright Star, once")
		assert_eq(stall.get_fulfillment(), stall.get_current_tier_data().fulfillment + 1)
		assert_gt(stall.get_fulfillment(), t1)

	func test_a_relic_on_a_spot_gets_no_status():
		await start_session()
		assert_true(await session.play_card(give_card("money_toad"), bright))
		assert_eq(BoardSystem.relics[bright].status_effects.size(), 0)

	func test_spot_statuses_cannot_be_cleansed():
		await start_session()
		assert_true(await session.play_card(give_card("barley_tea"), bright))
		var stall: StallInstance = BoardSystem.stalls[bright]
		var context := TriggerContext.create(SkillTriggers.ON_SERVE)
		context.target = stall
		for status_filter in ["buff", BRIGHT]:
			var cleanse := SkillEffectFactory.create({"type": "remove_status", "target": "target",
				"status_filter": status_filter, "count": -1})
			assert_false(cleanse.execute(context, null).success, "nothing to remove (%s)" % status_filter)
		assert_eq(_status_ids(stall), [BRIGHT])

	func test_the_tamer_gets_no_spots():
		RunProgression.start_run("tamer", "standard_run", RUN_SEED)
		await start_session()
		assert_eq(session.hero_mechanics.size(), 0)
		assert_eq(session.slot_status_system.get_marks(), {})
		for pos in BoardSystem.board.get_valid_stall_positions():
			if session.is_valid_relic_placement(pos):
				assert_true(await session.play_card(give_card("barley_tea"), pos))
				assert_eq(BoardSystem.stalls[pos].status_effects.size(), 0)
				break

	func test_the_view_is_told_the_marks_before_the_night_starts():
		var view := RecordingBoardView.new()
		add_child_autofree(view)
		await start_session(false, view)
		var marks: Dictionary = view.slot_marks
		assert_eq(marks.size(), 2)
		assert_eq(marks[bright].map(func(d): return d.id), [BRIGHT])
		assert_eq(marks[dark].map(func(d): return d.id), [DARK])
		assert_eq(view.calls_to("add_stall").size(), 0, "shown before anything is built")

	func test_street_hover_names_the_spot_and_its_number():
		var view: Street3DView = Street3DViewScene.instantiate()
		add_child_autofree(view)
		await start_session(true, view)
		assert_eq(view._info_rows({"cell": bright}), [["Bright Star", "A stall on this spot: +1 Fulfillment."]])
		assert_eq(view._info_rows({"cell": dark}), [["Dark Star", "A stall on this spot: -1 Fulfillment."]])
		assert_eq(view._info_rows({"cell": _plain_slot()}), [], "an unmarked pad has no info")
		assert_true(await session.play_card(give_card("barley_tea"), bright))
		var stall: StallInstance = BoardSystem.stalls[bright]
		var rows := view._info_rows({"cell": bright, "stall": stall})
		assert_has(rows, ["Bright Star", "+1 Fulfillment."], "the stall hover names the spot")
		assert_string_contains(rows[0][1], "%d food" % stall.get_fulfillment())

	func test_street_paints_each_spot_on_its_pad():
		var view: Street3DView = Street3DViewScene.instantiate()
		add_child_autofree(view)
		await start_session(true, view)
		var marks := view._pad_marks
		var spots: Array = marks._root.get_children()
		assert_eq(spots.size(), 2, "one mark per spot")
		var modes: Array = []
		for mark: Node3D in spots:
			var mode: int = (mark.get_node("Ground").material_override as ShaderMaterial).get_shader_parameter("mode")
			var particles: GPUParticles3D = mark.get_node("Particles")
			assert_eq(particles.amount, marks.PARTICLES[mode]["amount"], "each mark has its look's particles")
			modes.append(mode)
		modes.sort()
		assert_eq(modes, [marks.MODE_GLOW, marks.MODE_POOL], "each spot in its own look")
		assert_true(await session.play_card(give_card("barley_tea"), bright))
		assert_eq(marks._root.get_child_count(), 2, "a stall on a spot keeps its mark")

	func test_a_slot_status_without_a_look_of_its_own_takes_its_effect_types():
		var own := StatusEffectDefinition.new()
		own.id = DARK
		own.effect_type = "buff"
		assert_eq(Street3DView.StreetSlotMarks.style_id(own), DARK, "an entry of its own wins")
		var other := StatusEffectDefinition.new()
		other.id = "some_new_spot"
		for effect_type in ["buff", "debuff"]:
			other.effect_type = effect_type
			assert_eq(Street3DView.StreetSlotMarks.style_id(other), BRIGHT if effect_type == "buff" else DARK)


class TestSushi:
	extends "res://test/helpers/turn_test_base.gd"

	## Sushi's Fulfillment is per piece, so a spot changes every piece of the course.

	var slot_statuses: SlotStatusSystem
	var pieces: Array = []
	var sushi: StallInstance = null

	func before_each():
		super.before_each()
		slot_statuses = SlotStatusSystem.new()
		add_child_autofree(slot_statuses)
		pieces.clear()
		EventBus.guest_spawned.connect(_on_spawned)
		EventBus.guest_need_fulfilled.connect(_on_fulfilled)

	func after_each():
		EventBus.guest_spawned.disconnect(_on_spawned)
		EventBus.guest_need_fulfilled.disconnect(_on_fulfilled)
		await super.after_each()

	func _on_spawned(guest) -> void:
		guest.current_needs = {"food": 9, "joy": 2}
		guest.initial_needs = guest.current_needs.duplicate()
		guest.current_money = 5

	func _on_fulfilled(_guest, _need_type, amount, source = null) -> void:
		if source == sushi:
			pieces.append(amount)

	func _serve_one_course(status_id: String) -> void:
		setup_custom_queue(["samurai"])
		var pos := slot_behind_path(1)
		slot_statuses.mark_slot(pos, status_id)
		sushi = await place_stall("sushi", pos)
		assert_true(sushi.has_status(status_id))
		await run_level()

	func test_the_bright_star_adds_one_per_piece():
		await _serve_one_course("bright_star")
		assert_eq(pieces, [2, 2, 2], "3 pieces of 1 + 1")
		assert_no_violations()

	func test_the_dark_star_empties_every_piece():
		await _serve_one_course("dark_star")
		assert_eq(pieces, [], "3 pieces of 0 fulfill nothing")
		assert_lt(sushi.current_stock, sushi.get_restock_amount(), "the course still used Stock")
		assert_no_violations()

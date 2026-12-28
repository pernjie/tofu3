# test/integration/test_run_progression.gd
extends "res://test/helpers/test_base.gd"

## RunProgression (headless run flow) and full seeded runs through the
## simulator: multi-level progression, invariants, and run-hash determinism.

const SimRunner = preload("res://tools/sim/sim_runner.gd")


class TestRunFlowRules:
	extends "res://test/helpers/test_base.gd"

	var _run_won: int = 0
	var _run_lost: int = 0

	func before_each():
		super.before_each()
		_run_won = 0
		_run_lost = 0
		EventBus.run_won.connect(_on_run_won)
		EventBus.run_lost.connect(_on_run_lost)
		RunProgression.start_run("tamer", "standard_run", 77)

	func after_each():
		EventBus.run_won.disconnect(_on_run_won)
		EventBus.run_lost.disconnect(_on_run_lost)
		GameManager.current_run = null
		super.after_each()

	func _on_run_won() -> void:
		_run_won += 1

	func _on_run_lost() -> void:
		_run_lost += 1

	func test_start_run_seeds_and_plans_the_first_level():
		var run: GameManager.RunState = GameManager.current_run
		assert_eq(run.run_seed, 77)
		assert_eq(GameRng.get_run_seed(), 77)
		assert_eq(run.level_plan.level_id, "level_1")
		assert_between(run.level_plan.group_index, 0,
			ContentRegistry.get_definition("levels", "level_1").guest_groups.size() - 1)

	func test_same_seed_same_plans_queues_and_shop():
		var first := _capture()
		RunProgression.start_run("tamer", "standard_run", 77)
		assert_eq(_capture(), first)

	func _capture() -> Dictionary:
		var run: GameManager.RunState = GameManager.current_run
		var shop := ShopSystem.new()
		shop.setup("tamer")
		var offers: Array = []
		for o in shop.get_offerings():
			offers.append(o.enhancement.id if o.is_enhancement() else "%s:%d" % [o.card.definition.id, o.get_price()])
		return {
			"plan": run.level_plan.duplicate(),
			"queue": RunProgression.build_guest_queue(run).map(func(d): return d.id),
			"shop": offers,
		}

	func test_win_grants_tokens_with_flawless_bonus_and_advances():
		var run: GameManager.RunState = GameManager.current_run
		var tokens := GameManager.tokens
		GameManager.reputation_lost_this_level = false
		run.deck[0].location = CardInstance.Location.PLAYED
		run.deck[0].temporary_state["x"] = 1
		var outcome := RunProgression.complete_level(true)
		assert_eq(outcome, RunProgression.Outcome.NEXT_LEVEL)
		assert_eq(GameManager.tokens, tokens + RunProgression.LEVEL_COMPLETION_TOKENS + RunProgression.FLAWLESS_BONUS_TOKENS)
		assert_eq(run.get_current_level_id(), "level_2")
		assert_eq(run.level_plan.level_id, "level_2", "next level planned")
		assert_eq(run.deck[0].location, CardInstance.Location.DECK, "cards back in the deck")
		assert_true(run.deck[0].temporary_state.is_empty())

	func test_win_after_losing_reputation_has_no_bonus():
		var tokens := GameManager.tokens
		GameManager.reputation_lost_this_level = true
		RunProgression.complete_level(true)
		assert_eq(GameManager.tokens, tokens + RunProgression.LEVEL_COMPLETION_TOKENS)

	func test_full_act_ends_in_victory_after_the_boss():
		var visited: Array[String] = [GameManager.current_run.get_current_level_id()]
		var outcome := RunProgression.Outcome.NEXT_LEVEL
		while outcome == RunProgression.Outcome.NEXT_LEVEL:
			outcome = RunProgression.complete_level(true)
			if outcome == RunProgression.Outcome.NEXT_LEVEL:
				visited.append(GameManager.current_run.get_current_level_id())
		assert_eq(visited, ["level_1", "level_2", "level_3", "level_4", "level_5"] as Array[String])
		assert_eq(outcome, RunProgression.Outcome.VICTORY)
		assert_eq(_run_won, 1)
		assert_ne(GameManager.current_run.level_plan.boss_id, "", "boss level plans a boss")

	func test_loss_is_defeat():
		assert_eq(RunProgression.complete_level(false), RunProgression.Outcome.DEFEAT)
		assert_eq(_run_lost, 1)

	func test_new_run_clears_relics_from_the_previous_run():
		# Regression: BoardSystem.relics persisted across runs (e.g. hold-R restart).
		register_relic(create_relic("gourd"), Vector2i(1, 1))
		RunProgression.start_run("tamer", "standard_run", 78)
		assert_eq(BoardSystem.relics.size(), 0)
		assert_false(TriggerSystem._skills_by_trigger.values().any(
			func(skills): return skills.any(func(s): return s.owner is RelicInstance)),
			"relic skills unregistered")


class TestActBossRoll:
	extends "res://test/helpers/test_base.gd"

	## Each act's boss is rolled once at run start (RUN stream), previewed from Night 1, and
	## the boss Night brings exactly that boss.

	const BOSSES: Array[String] = ["tengu", "monkey_king"]

	func after_each():
		GameManager.current_run = null
		super.after_each()

	func _boss_for(run_seed: int, hero_id: String = "hustler") -> String:
		RunProgression.start_run(hero_id, "standard_run", run_seed)
		return GameManager.current_run.act_bosses.get(1, "")

	func _advance_to_boss_night() -> void:
		for i in 4:
			assert_eq(RunProgression.complete_level(true), RunProgression.Outcome.NEXT_LEVEL)
		assert_true(GameManager.current_run.is_boss_level, "Night 5 is the act's boss Night")

	func test_boss_is_rolled_at_run_start_from_level_5s_bosses():
		var boss := _boss_for(31)
		assert_has(BOSSES, boss, "Act 1's boss comes from level_5's boss_guests")
		var run: GameManager.RunState = GameManager.current_run
		assert_eq(run.level_plan.level_id, "level_1")
		assert_eq(run.level_plan.boss_id, "", "Night 1 itself has no boss")
		assert_eq(RunProgression.get_act_boss(run).id, boss, "previewable from Night 1")
		assert_eq(RunProgression.get_act_boss_night(run), 5)

	func test_same_seed_same_boss_and_both_bosses_occur():
		var seen := {}
		for run_seed in range(1, 41):
			var boss := _boss_for(run_seed)
			assert_eq(_boss_for(run_seed), boss, "seed %d rolls the same boss again" % run_seed)
			assert_eq(_boss_for(run_seed, "tamer"), boss, "the hero doesn't change seed %d's boss" % run_seed)
			seen[boss] = true
		assert_eq(seen.size(), 2, "both Tengu and the Monkey King are rolled across seeds")

	func test_boss_roll_does_not_shift_the_nights_guest_groups():
		# The RUN stream is separate from LEVEL: rerolling the bosses leaves Night 1's plan alone.
		RunProgression.start_run("hustler", "standard_run", 9)
		var plan: Dictionary = GameManager.current_run.level_plan.duplicate()
		var level_state: int = GameRng.stream(GameRng.LEVEL).state
		RunProgression.roll_act_bosses(GameManager.current_run)
		assert_eq(GameRng.stream(GameRng.LEVEL).state, level_state, "the roll draws nothing from LEVEL")
		RunProgression.prepare_level(GameManager.current_run)
		assert_ne(GameRng.stream(GameRng.LEVEL).state, level_state)
		RunProgression.start_run("hustler", "standard_run", 9)
		assert_eq(GameManager.current_run.level_plan, plan)

	func test_boss_night_plans_and_spawns_first_the_prerolled_boss():
		for run_seed: int in [3, 4, 5, 6, 7, 8]:
			var boss := _boss_for(run_seed)
			_advance_to_boss_night()
			var run: GameManager.RunState = GameManager.current_run
			assert_eq(run.level_plan.level_id, "level_5")
			assert_eq(run.level_plan.boss_id, boss, "seed %d: Night 5 plans the pre-rolled boss" % run_seed)
			assert_eq(RunProgression.get_guest_preview(run).back().id, boss, "the interlude previews it")
			var queue := RunProgression.build_guest_queue(run)
			assert_eq(queue[0].id, boss, "seed %d: the pre-rolled boss spawns first" % run_seed)
			assert_eq(queue.filter(func(d: GuestDefinition) -> bool: return d.is_boss).size(), 1, "one boss")

	func test_shop_and_level_rng_never_change_the_boss():
		var boss := _boss_for(12)
		for i in 50:
			GameRng.randf(GameRng.LEVEL)
			GameRng.randf(GameRng.SHOP)
		_advance_to_boss_night()
		assert_eq(GameManager.current_run.level_plan.boss_id, boss)

	func test_boss_night_without_a_preroll_still_picks_a_boss():
		# A run state built by hand (tests, custom tools) has no roll: Night 5 picks fresh.
		_boss_for(3)
		_advance_to_boss_night()
		var run: GameManager.RunState = GameManager.current_run
		run.act_bosses.clear()
		var plan := RunProgression.prepare_level(run)
		assert_has(BOSSES, plan.boss_id)
		assert_null(RunProgression.get_act_boss(run), "nothing to preview")
		assert_eq(RunProgression.get_act_boss_night(run), 5, "the boss Night is still known")

	func test_no_run_previews_no_boss():
		assert_null(RunProgression.get_act_boss(null))
		assert_eq(RunProgression.get_act_boss_night(null), 0)


class TestBossNightSession:
	extends "res://test/helpers/session_test_base.gd"

	## A real GameSession on Night 5 spawns the boss rolled at run start.

	func test_night_5_spawns_the_prerolled_boss():
		RunProgression.start_run("hustler", "standard_run", 21)
		var boss: String = GameManager.current_run.act_bosses[1]
		for i in 4:
			RunProgression.complete_level(true)
		var spawned: Array[String] = []
		var on_spawn := func(guest: GuestInstance) -> void: spawned.append(guest.definition.id)
		EventBus.guest_spawned.connect(on_spawn)
		await start_session()
		EventBus.guest_spawned.disconnect(on_spawn)
		assert_gt(spawned.size(), 0, "a guest spawned before the first player action")
		assert_eq(spawned[0], boss, "the first guest of Night 5 is the pre-rolled boss")


class TestHeadlessRuns:
	extends "res://test/helpers/test_base.gd"

	## Fixed seeds known to clear level 1 under both bots (see tools/sim).
	const SMOKE_SEED: int = 3

	func after_each():
		GameManager.current_run = null
		super.after_each()

	func _run(run_seed: int, policy: String) -> Dictionary:
		var runner = SimRunner.new(self)
		return await runner.run(run_seed, policy)

	func _assert_clean(result: Dictionary) -> void:
		var issues: Array = result.error_samples.duplicate()
		for level in result.levels:
			issues.append_array(level.violations.slice(0, 10))
		assert_true(SimRunner.is_clean(result), "clean run: %s %s" % [result.outcome, issues])

	func test_greedy_run_plays_multiple_levels_cleanly():
		var result := await _run(SMOKE_SEED, "greedy")
		_assert_clean(result)
		assert_gt(result.levels.size(), 1, "progressed past level 1 (shop -> level -> shop -> level)")
		assert_eq(result.levels[0].level_id, "level_1")
		assert_eq(result.levels[1].level_id, "level_2")
		assert_gt(result.cards_played, 0)
		assert_gt(result.shop_actions, 0)

	func test_random_legal_run_plays_cleanly():
		_assert_clean(await _run(SMOKE_SEED, "random_legal"))

	func test_same_seed_same_run_hash():
		var a := await _run(SMOKE_SEED, "greedy")
		var b := await _run(SMOKE_SEED, "greedy")
		assert_eq(b.hash, a.hash, "run hash is reproducible")
		assert_eq(b.turns, a.turns)
		assert_eq(b.final_tokens, a.final_tokens)

	func test_different_seeds_diverge():
		var a := await _run(SMOKE_SEED, "random_legal")
		var b := await _run(SMOKE_SEED + 1, "random_legal")
		assert_ne(a.hash, b.hash)

	func test_unrelated_global_rng_use_does_not_change_the_run():
		var a := await _run(SMOKE_SEED, "random_legal")
		randomize()
		for i in 100:
			randi()
		var b := await _run(SMOKE_SEED, "random_legal")
		assert_eq(b.hash, a.hash, "gameplay never reads the global RNG")

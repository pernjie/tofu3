# test/integration/test_game_session.gd
extends "res://test/helpers/test_base.gd"

## GameSession: headless level setup, card-play rules, deferred choices
## through ChoiceProvider, and turn driving.


class TestLevelSetup:
	extends "res://test/helpers/session_test_base.gd"

	func test_builds_the_runs_current_level():
		await start_session(false)
		var run: GameManager.RunState = GameManager.current_run
		assert_eq(session.level_definition.id, "level_1")
		assert_eq(BoardSystem.board.get_lane_count(), run.run_definition.get_active_lanes(run.current_act),
			"board from the run, with the act's lanes open")
		assert_eq(BoardSystem.board.get_valid_stall_positions().size(), run.run_definition.board.slots_per_lane)
		# Queue = planned group (shuffled); compare as multisets.
		var queued: Array = BoardSystem.guest_queue.map(func(d): return d.id)
		var planned: Array = RunProgression.get_guest_preview(run).map(func(d): return d.id)
		queued.sort()
		planned.sort()
		assert_eq(queued, planned, "spawn queue matches the interlude preview")
		assert_eq(session.deck_system.hand.size(), GameManager.current_hero.opening_hand_size, "opening hand")
		assert_eq(BoardSystem.deck_system, session.deck_system, "BoardSystem wired to the session's deck")

	func test_cannot_act_before_the_level_starts():
		await start_session(false)
		var card: CardInstance = session.deck_system.hand[0]
		assert_false(session.can_act())
		assert_false(await session.play_card(card, free_slot()))
		assert_false(session.end_turn())

	func test_teardown_unwires_autoloads():
		await start_session()
		TurnSystem.stop_level()
		await session.settle()
		session.teardown()
		assert_null(BoardSystem.deck_system)
		assert_null(BoardSystem.aura_system)
		assert_null(TurnSystem.board_system)
		assert_false(TurnSystem.is_running)


class TestCardPlayRules:
	extends "res://test/helpers/session_test_base.gd"

	func test_one_play_per_turn():
		await start_session()
		var first := give_card("barley_tea")
		var second := give_card("stone_stacking")
		assert_true(await session.play_card(first, free_slot()), "first play")
		assert_false(session.can_play_card(second), "play limit reached")
		assert_false(await session.play_card(second, free_slot()), "second play rejected")
		assert_has(session.deck_system.hand, second, "rejected card stays in hand")
		assert_eq(session.get_legal_actions().size(), 0, "no legal actions left this turn")
		await next_turn()
		assert_true(await session.play_card(second, free_slot()), "limit resets next turn")

	func test_bonus_play_allows_a_second_card():
		await start_session()
		BoardSystem.grant_bonus_plays(1)
		assert_true(await session.play_card(give_card("barley_tea"), free_slot()))
		assert_true(await session.play_card(give_card("stone_stacking"), free_slot()), "bonus play")
		assert_false(await session.play_card(give_card("barley_tea"), free_slot()), "then the limit holds")

	func test_rejects_invalid_targets():
		await start_session()
		var stall := give_card("barley_tea")
		var path_pos: Vector2i = BoardSystem.board.paths[0].get_tile_at_index(2).position
		assert_false(await session.play_card(stall, path_pos), "stalls cannot go on the path")
		assert_false(await session.play_card(stall, Vector2i(40, 40)), "or off the board")
		assert_false(await session.play_card(stall, null), "or without a target")
		assert_has(session.deck_system.hand, stall)
		assert_eq(session.deck_system.plays_used_this_turn, 0, "rejections do not use the play")

	func test_same_stall_upgrades_and_other_stall_is_rejected():
		await start_session()
		var pos := free_slot()
		assert_true(await session.play_card(give_card("barley_tea"), pos))
		await next_turn()
		assert_false(session.is_valid_target(give_card("stone_stacking"), pos), "different stall type")
		assert_false(session.is_valid_target(give_card("gourd"), pos), "relic on a stall")
		assert_true(await session.play_card(give_card("barley_tea"), pos), "same type upgrades")
		assert_eq(BoardSystem.get_stall_at(pos).current_tier, 2)

	func test_legal_actions_are_all_playable():
		await start_session()
		var actions := session.get_legal_actions()
		assert_gt(actions.size(), 0)
		for action in actions:
			assert_true(session.is_valid_target(action.card, action.target),
				"%s -> %s" % [action.card.definition.id, action.target])
		var action: Dictionary = actions[actions.size() - 1]
		assert_true(await session.play_card(action.card, action.target))

	func test_has_playable_card_follows_the_legal_actions():
		await start_session()
		assert_true(session.has_playable_card(), "the opening hand has a play")
		assert_true(await session.play_card(give_card("barley_tea"), free_slot()))
		assert_true(session.get_legal_actions().is_empty())
		assert_false(session.has_playable_card(), "the play is spent: nothing left to play")
		await next_turn()
		assert_true(session.has_playable_card(), "a new turn, a new play")

	func test_a_spare_play_with_no_card_to_use_it_is_not_playable():
		await start_session()
		session.deck_system.hand.clear()
		assert_eq(session.deck_system.get_plays_left(), 1)
		assert_false(session.has_playable_card(), "an empty hand")
		var stall_def := ContentRegistry.get_card_definition("stone_stacking") as StallDefinition
		for pos in BoardSystem.board.get_valid_stall_positions():
			BoardSystem.deploy_stall(stall_def, pos)
		give_card("barley_tea")
		assert_false(session.has_playable_card(), "a stall card with no empty slot or stall of its own")
		give_card("stone_stacking")
		assert_true(session.has_playable_card(), "a Merge")

	func test_has_playable_card_does_not_wait_for_a_card_resolving():
		await start_session()
		give_card("barley_tea")
		var seen: Array[bool] = []
		var on_played := func(_card: CardInstance) -> void:
			seen.append_array([session.can_act(), session.has_playable_card()])
		EventBus.card_played.connect(on_played)
		BoardSystem.grant_bonus_plays(1)
		assert_true(await session.play_card(give_card("stone_stacking"), free_slot()))
		EventBus.card_played.disconnect(on_played)
		assert_eq(seen, [false, true], "mid-resolution no card may be played, but the bonus play is not done")

	func test_relic_play_removes_card_and_persists_to_run():
		await start_session()
		var card := give_card("gourd")
		var pos := free_slot()
		assert_true(await session.play_card(card, pos))
		assert_eq(card.location, CardInstance.Location.REMOVED)
		assert_not_null(BoardSystem.get_relic_at(pos))
		assert_true(GameManager.current_run.relics_on_board.has(pos))


class TestChoices:
	extends "res://test/helpers/session_test_base.gd"

	func test_relic_discover_asks_the_choice_provider_and_stores_the_pick():
		# Regression: play_card() fires on_play at trigger depth 0, which used to
		# clear the relic's on_place discover request before it was shown.
		await start_session()
		var pos := free_slot()
		assert_true(await session.play_card(give_card("parade_scroll"), pos))
		assert_eq(choices.history.size(), 1, "one discover choice")
		var choice: Dictionary = choices.history[0]
		assert_eq(choice.kind, ChoiceProvider.KIND_DISCOVER)
		assert_eq(choice.offered.size(), 3, "3 options from the pool")
		assert_eq(choice.chosen, choice.offered[0], "FIRST policy")
		var relic := BoardSystem.get_relic_at(pos)
		assert_eq(relic.persistent_state.get("chosen_beast_id"), choice.chosen)
		assert_eq(GameManager.current_run.relics_on_board[pos].persistent_state.get("chosen_beast_id"),
			choice.chosen, "persisted to the run")
		# Mid-level catch-up on_level_start queues the chosen beast.
		assert_has(BoardSystem.beast_queue.map(func(d): return d.id), choice.chosen)

	func test_scripted_choice_picks_the_named_option():
		await start_session()
		# Discover options are a seeded shuffle of the pool; script every pool
		# id in turn so one of them is offered.
		choices.scripted_choices = ["qilin"]
		assert_true(await session.play_card(give_card("parade_scroll"), free_slot()))
		var choice: Dictionary = choices.history[0]
		if "qilin" in choice.offered:
			assert_true(choice.scripted)
			assert_eq(choice.chosen, "qilin")
		else:
			assert_false(choice.scripted, "unoffered id falls back to the policy")
			assert_eq(choices.script_misses, 1)
			assert_eq(choice.chosen, choice.offered[0])

	func test_beast_call_summons_the_chosen_beast_on_the_target_tile():
		await start_session()
		var spell := give_card("beast_call")
		var tile_pos: Vector2i = BoardSystem.board.paths[0].get_tile_at_index(3).position
		choices.policy = BotChoiceProvider.Policy.RANDOM
		assert_true(session.is_valid_target(spell, tile_pos))
		assert_true(await session.play_card(spell, tile_pos))
		assert_eq(choices.history.size(), 1)
		var choice: Dictionary = choices.history[0]
		assert_eq(choice.kind, ChoiceProvider.KIND_SUMMON_BEAST)
		var summoned := BoardSystem.active_guests.filter(func(g): return g.definition.id == choice.chosen)
		assert_eq(summoned.size(), 1, "chosen beast summoned")
		if summoned.size() == 1:
			assert_eq(summoned[0].path_index, 3, "on the target tile")
		assert_eq(spell.location, CardInstance.Location.DISCARD)

	func test_beast_call_needs_a_path_tile():
		await start_session()
		var spell := give_card("beast_call")
		assert_false(session.is_valid_target(spell, free_slot()), "stall slot is not on the path")
		assert_false(await session.play_card(spell, free_slot()))
		assert_eq(choices.history.size(), 0)


class TestTurnDriving:
	extends "res://test/helpers/session_test_base.gd"

	func test_level_runs_to_an_end_with_no_plays():
		await start_session()
		var turns := 0
		while not session.is_level_over() and turns < 60:
			session.end_turn()
			assert_true(await session.wait_for_player_action(), "no hang")
			turns += 1
		assert_true(session.is_level_over(), "level ends")
		assert_true(await session.settle(), "turn coroutines settle")
		assert_false(TurnSystem.is_busy())

	func test_level_ended_signal_fires_once():
		await start_session()
		var results: Array = []
		session.level_ended.connect(func(won): results.append(won))
		while not session.is_level_over():
			session.end_turn()
			await session.wait_for_player_action()
		await session.settle()
		EventBus.level_won.emit()  # late duplicate emission is ignored
		assert_eq(results.size(), 1)
		assert_eq(results[0], session.level_result == "won")

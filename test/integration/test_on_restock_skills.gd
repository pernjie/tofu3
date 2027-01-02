# test/integration/test_on_restock_skills.gd
extends "res://test/helpers/test_base.gd"


class TestGourdDoubleRestock:
	extends "res://test/helpers/test_base.gd"

	func test_doubles_first_restock():
		var gourd = create_relic("gourd")
		register_relic(gourd, Vector2i(1, 1))
		var stall = create_stall("barley_tea")
		register_stall(stall, Vector2i(2, 1))
		var tier_data = stall.get_current_tier_data()
		var restock_amount = tier_data.restock_amount
		stall.current_stock = restock_amount  # as if just restocked

		# on_restock is global, so fire() works. Context needs the stall.
		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))

		# bonus_restock adds tier_data.restock_amount again
		assert_eq(stall.current_stock, restock_amount * 2,
			"Gourd should double the first restock")

	func test_does_not_double_second_restock():
		var gourd = create_relic("gourd")
		register_relic(gourd, Vector2i(1, 1))
		var stall = create_stall("barley_tea")
		register_stall(stall, Vector2i(2, 1))
		var tier_data = stall.get_current_tier_data()
		var restock_amount = tier_data.restock_amount

		# First restock — doubles
		stall.current_stock = restock_amount
		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))
		assert_eq(stall.current_stock, restock_amount * 2,
			"First restock should be doubled")

		# Second restock — state_less_than(restock_count < 1) fails
		stall.current_stock = restock_amount
		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))
		assert_eq(stall.current_stock, restock_amount,
			"Second restock should NOT be doubled")

	func test_skill_state_tracks_restock_count():
		var gourd = create_relic("gourd")
		register_relic(gourd, Vector2i(1, 1))
		var stall = create_stall("barley_tea")
		register_stall(stall, Vector2i(2, 1))

		# Verify initial state
		var skill = gourd.skill_instances[0]
		assert_eq(skill.get_state("restock_count", -1), 0,
			"Restock count should start at 0")

		# Fire once
		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))

		assert_eq(skill.get_state("restock_count", -1), 1,
			"Restock count should be 1 after first trigger")


class TestPicklesSummonKappa:
	extends "res://test/helpers/test_base.gd"

	func test_adds_kappa_to_beast_queue_on_restock():
		var stall = create_stall("pickles")
		register_stall(stall, Vector2i(2, 1))

		assert_eq(BoardSystem.beast_queue.size(), 0,
			"Beast queue should start empty")

		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))

		assert_eq(BoardSystem.beast_queue.size(), 1,
			"Beast queue should have one entry after restock")
		assert_eq(BoardSystem.beast_queue[0].id, "kappa",
			"Queued beast should be a kappa")

	func test_does_not_add_kappa_when_other_stall_restocks():
		var pickle = create_stall("pickles")
		register_stall(pickle, Vector2i(2, 1))
		var noodle = create_stall("barley_tea")
		register_stall(noodle, Vector2i(3, 1))

		# Fire restock for the noodle stand — pickle's skill should not fire
		# because on_restock is entity-filtered to the stall's own skills
		fire_for("on_restock", TriggerContext.create("on_restock") \
			.with_stall(noodle).with_source(noodle), [noodle])

		assert_eq(BoardSystem.beast_queue.size(), 0,
			"Pickle stand skill should not fire for other stalls")


class TestRedBeanSpawnBewitched:
	extends "res://test/helpers/test_base.gd"

	func test_spawns_next_guest_from_queue_on_restock():
		var stall = create_stall("red_bean")
		register_stall(stall, Vector2i(2, 1))

		# Seed the guest queue
		var ghost_def = ContentRegistry.get_definition("guests", "hungry_traveler")
		BoardSystem.guest_queue.append(ghost_def)
		assert_eq(BoardSystem.guest_queue.size(), 1, "Queue should have one guest")
		var guests_before = BoardSystem.active_guests.size()

		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))

		assert_eq(BoardSystem.guest_queue.size(), 0,
			"Guest should be popped from queue")
		assert_eq(BoardSystem.active_guests.size(), guests_before + 1,
			"Spawned guest should be on the board")

	func test_spawned_guest_has_bewitched_status():
		var stall = create_stall("red_bean")
		register_stall(stall, Vector2i(2, 1))

		var ghost_def = ContentRegistry.get_definition("guests", "hungry_traveler")
		BoardSystem.guest_queue.append(ghost_def)

		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))

		var spawned = BoardSystem.active_guests.back()
		assert_true(spawned.has_status("bewitched"),
			"Spawned guest should have bewitched status")
		assert_eq(spawned.get_status("bewitched").stacks, 3,
			"Bewitched should have 3 stacks (T1 default)")

	func test_does_nothing_when_queue_is_empty():
		var stall = create_stall("red_bean")
		register_stall(stall, Vector2i(2, 1))

		assert_eq(BoardSystem.guest_queue.size(), 0, "Queue should be empty")
		var guests_before = BoardSystem.active_guests.size()

		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))

		assert_eq(BoardSystem.active_guests.size(), guests_before,
			"No guest should be spawned from empty queue")

	func test_does_not_fire_when_other_stall_restocks():
		var red_bean = create_stall("red_bean")
		register_stall(red_bean, Vector2i(2, 1))
		var noodle = create_stall("barley_tea")
		register_stall(noodle, Vector2i(3, 1))

		var ghost_def = ContentRegistry.get_definition("guests", "hungry_traveler")
		BoardSystem.guest_queue.append(ghost_def)

		# Fire restock for the noodle stand only
		fire_for("on_restock", TriggerContext.create("on_restock") \
			.with_stall(noodle).with_source(noodle), [noodle])

		assert_eq(BoardSystem.guest_queue.size(), 1,
			"Red bean skill should not fire for other stalls")


class TestUnagiEscalatingRestock:
	extends "res://test/helpers/test_base.gd"

	func test_first_restock_gives_no_bonus():
		var stall = create_stall("unagi")
		register_stall(stall, Vector2i(2, 1))
		stall.current_stock = 1  # as if just restocked (base amount)

		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))

		# State starts at 0, so bonus is 0 — stock unchanged
		assert_eq(stall.current_stock, 1,
			"First restock should add no bonus (state starts at 0)")

	func test_second_restock_adds_one_bonus():
		var stall = create_stall("unagi")
		register_stall(stall, Vector2i(2, 1))

		# First restock — primes state to 1
		stall.current_stock = 1
		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))

		# Second restock — state is 1, so +1 bonus
		stall.current_stock = 1
		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))

		assert_eq(stall.current_stock, 2,
			"Second restock should add 1 bonus stock (base 1 + bonus 1)")

	func test_escalates_over_multiple_restocks():
		var stall = create_stall("unagi")
		register_stall(stall, Vector2i(2, 1))

		# Simulate 4 restocks and check stock after each
		var expected_stocks = [1, 2, 3, 4]  # base 1 + bonus 0, 1, 2, 3
		for i in range(4):
			stall.current_stock = 1  # base restock
			fire("on_restock", TriggerContext.create("on_restock") \
				.with_stall(stall).with_source(stall))
			assert_eq(stall.current_stock, expected_stocks[i],
				"Restock %d should yield %d stock" % [i + 1, expected_stocks[i]])

	func test_state_tracks_restock_count():
		var stall = create_stall("unagi")
		register_stall(stall, Vector2i(2, 1))

		var skill = stall.skill_instances[0]
		assert_eq(skill.get_state("restock_count", -1), 0,
			"Restock count should start at 0")

		stall.current_stock = 1
		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))

		assert_eq(skill.get_state("restock_count", -1), 1,
			"Restock count should be 1 after first trigger")

		stall.current_stock = 1
		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))

		assert_eq(skill.get_state("restock_count", -1), 2,
			"Restock count should be 2 after second trigger")

	func test_does_not_fire_for_other_stalls():
		var unagi = create_stall("unagi")
		register_stall(unagi, Vector2i(2, 1))
		var noodle = create_stall("barley_tea")
		register_stall(noodle, Vector2i(3, 1))

		noodle.current_stock = 2

		fire_for("on_restock", TriggerContext.create("on_restock") \
			.with_stall(noodle).with_source(noodle), [noodle])

		# Unagi's state should be untouched
		var skill = unagi.skill_instances[0]
		assert_eq(skill.get_state("restock_count", -1), 0,
			"Unagi skill should not fire for other stalls")


class TestMagicBrushDraw:
	## Magic Brush: "The first time a stall Restocks each turn, draw 1 card." The draw
	## goes through DeckSystem.draw_cards, so the hand limit and an empty draw
	## pile behave as the turn-start draw does.
	extends "res://test/helpers/test_base.gd"

	var magic_brush: RelicInstance
	var stall_a: StallInstance
	var stall_b: StallInstance

	func before_each():
		super.before_each()
		magic_brush = create_relic("magic_brush")
		register_relic(magic_brush, Vector2i(1, 1))
		stall_a = create_stall("barley_tea")
		register_stall(stall_a, Vector2i(2, 1))
		stall_b = create_stall("barley_tea")
		register_stall(stall_b, Vector2i(3, 1))
		_fill_draw_pile(3)

	func _fill_draw_pile(count: int) -> void:
		var card_def = ContentRegistry.get_card_definition("barley_tea")
		for i in count:
			var card := CardInstance.new(card_def)
			card.location = CardInstance.Location.DECK
			deck_system.draw_pile.append(card)

	func _restock(stall: StallInstance) -> void:
		fire("on_restock", TriggerContext.create("on_restock") \
			.with_stall(stall).with_source(stall))

	func _new_turn() -> void:
		# Mirrors TurnSystem's turn start: DeckSystem draws and resets plays,
		# then turn_started fires the on_turn_start reset.
		deck_system.start_turn()
		fire("on_turn_start", TriggerContext.create("on_turn_start"))

	func test_first_restock_draws_one_card():
		watch_signals(EventBus)
		_restock(stall_a)

		assert_eq(deck_system.get_hand_size(), 1, "First Restock draws 1 card")
		assert_eq(deck_system.get_draw_pile_size(), 2, "The card comes off the draw pile")
		assert_eq(deck_system.hand[0].location, CardInstance.Location.HAND)
		assert_signal_emit_count(EventBus, "card_drawn", 1,
			"Drawn through the normal path (card_drawn updates the hand UI)")

	func test_no_bonus_play_any_more():
		_restock(stall_a)
		assert_eq(deck_system.max_plays_per_turn, 1, "Magic Brush no longer grants a card play")

	func test_second_restock_same_turn_does_not_draw():
		_restock(stall_a)
		_restock(stall_b)
		_restock(stall_a)

		assert_eq(deck_system.get_hand_size(), 1, "Only the first Restock of the turn draws")
		assert_eq(magic_brush.skill_instances[0].get_state("restocks_this_turn", -1), 1,
			"The once-per-turn gate stays closed until the next turn")

	func test_resets_on_the_next_turn():
		_restock(stall_a)
		assert_eq(deck_system.get_hand_size(), 1)

		_new_turn()
		assert_eq(deck_system.get_hand_size(), 2, "The turn-start draw")
		assert_eq(magic_brush.skill_instances[0].get_state("restocks_this_turn", -1), 0,
			"on_turn_start resets the once-per-turn counter")

		_restock(stall_b)
		assert_eq(deck_system.get_hand_size(), 3, "The next turn's first Restock draws again")
		_restock(stall_b)
		assert_eq(deck_system.get_hand_size(), 3, "...and only that one")

	func test_no_draw_without_restock():
		_new_turn()
		assert_eq(deck_system.get_hand_size(), 1, "Only the turn-start draw")

	func test_empty_draw_pile_draws_nothing():
		deck_system.draw_pile.clear()
		_restock(stall_a)

		assert_eq(deck_system.get_hand_size(), 0, "Nothing to draw: no reshuffle, no error")
		_fill_draw_pile(1)
		_restock(stall_b)
		assert_eq(deck_system.get_hand_size(), 0,
			"The fizzled draw still used up this turn's first Restock")

	func test_full_hand_draws_nothing():
		_fill_draw_pile(DeckSystem.MAX_HAND_SIZE)
		deck_system.draw_cards(DeckSystem.MAX_HAND_SIZE)
		var pile_before := deck_system.get_draw_pile_size()

		_restock(stall_a)

		assert_eq(deck_system.get_hand_size(), DeckSystem.MAX_HAND_SIZE, "Hand stays at the limit")
		assert_eq(deck_system.get_draw_pile_size(), pile_before, "The card stays in the draw pile")

	func test_timer_restock_at_turn_start_draws_after_the_reset():
		# TurnSystem's turn start: DeckSystem.start_turn, turn_started (the reset),
		# then stall_restocked for timer restocks, so that restock is this turn's first.
		_restock(stall_a)
		_new_turn()
		var hand_before := deck_system.get_hand_size()
		BoardSystem.restock_and_notify(stall_b)
		assert_eq(deck_system.get_hand_size(), hand_before + 1)


class TestDrawCardsEffect:
	extends "res://test/helpers/test_base.gd"

	func _fill_draw_pile(count: int) -> void:
		var card_def = ContentRegistry.get_card_definition("barley_tea")
		for i in count:
			var card := CardInstance.new(card_def)
			card.location = CardInstance.Location.DECK
			deck_system.draw_pile.append(card)

	func test_draws_the_amount():
		_fill_draw_pile(3)
		var result := DrawCardsEffect.new({"type": "draw_cards", "amount": 2}) \
			.execute(TriggerContext.create("on_restock"), null)
		assert_true(result.success)
		assert_eq(deck_system.get_hand_size(), 2)
		assert_eq(result.values_changed["hand_size"], {"old": 0, "new": 2})

	func test_stops_at_an_empty_draw_pile():
		_fill_draw_pile(1)
		var result := DrawCardsEffect.new({"type": "draw_cards", "amount": 3}) \
			.execute(TriggerContext.create("on_restock"), null)
		assert_true(result.success, "Drew what it could")
		assert_eq(deck_system.get_hand_size(), 1)

	func test_fails_when_nothing_drawn():
		var result := DrawCardsEffect.new({"type": "draw_cards", "amount": 1}) \
			.execute(TriggerContext.create("on_restock"), null)
		assert_false(result.success, "Empty draw pile: nothing drawn")

	func test_factory_registers_draw_cards():
		assert_true(SkillEffectFactory.create({"type": "draw_cards"}) is DrawCardsEffect)


class TestGourdFiresRestockSkills:
	## The Gourd's bonus restock is a real restock: it emits stall_restocked, so
	## "Restock:" skills fire for it, and it must not re-trigger itself.
	extends "res://test/helpers/test_base.gd"

	func _timer_restock(stall: StallInstance) -> void:
		# Mirrors TurnSystem's timer restock: refill, then emit the event.
		BoardSystem.restock_and_notify(stall)

	func test_bonus_restock_fires_pickles_restock_skill():
		register_relic(create_relic("gourd"), Vector2i(1, 1))
		var pickle = create_stall("pickles")
		register_stall(pickle, Vector2i(2, 1))

		_timer_restock(pickle)

		assert_eq(BoardSystem.beast_queue.size(), 2,
			"Pickles' Restock: skill fires for the timer restock and the Gourd's bonus")
		assert_eq(pickle.current_stock, pickle.get_restock_amount() * 2,
			"Gourd still doubles the restock exactly once")

	func test_bonus_restock_counts_for_unagi():
		register_relic(create_relic("gourd"), Vector2i(1, 1))
		var unagi = create_stall("unagi")
		register_stall(unagi, Vector2i(2, 1))

		_timer_restock(unagi)

		var unagi_skill = unagi.skill_instances[0]
		assert_eq(unagi_skill.get_state("restock_count", -1), 2,
			"Unagi counts the Gourd's bonus as a restock")

	func test_bonus_restock_fires_dango_after_midnight():
		register_relic(create_relic("gourd"), Vector2i(1, 1))
		var dango = create_stall("dango")
		register_stall(dango, Vector2i(2, 1))
		TurnSystem._midnight_emitted = true
		var saved: Dictionary = GameManager.persistent_data.duplicate(true)
		GameManager.persistent_data = {}

		_timer_restock(dango)

		var store: Dictionary = GameManager.persistent_data.get("dango", {})
		assert_eq(store.get("bonus_fulfillment", 0), 2,
			"Dango grows for the timer restock and the Gourd's bonus")
		GameManager.persistent_data = saved

	func test_no_infinite_loop_gourd_fires_once():
		var gourd = create_relic("gourd")
		register_relic(gourd, Vector2i(1, 1))
		var brush = create_relic("magic_brush")
		register_relic(brush, Vector2i(3, 1))
		var stall = create_stall("barley_tea")
		register_stall(stall, Vector2i(2, 1))
		var amount = stall.get_restock_amount()
		for i in 3:
			deck_system.draw_pile.append(CardInstance.new(ContentRegistry.get_card_definition("barley_tea")))

		_timer_restock(stall)

		assert_eq(stall.current_stock, amount * 2,
			"Gourd adds exactly one bonus restock, not one per nested trigger")
		assert_eq(gourd.skill_instances[0].get_state("restock_count", -1), 1,
			"Gourd is spent after one bonus")
		assert_eq(deck_system.get_hand_size(), 1,
			"Magic Brush still draws only its once-per-turn card")

		# A later restock the same night is not doubled again
		stall.current_stock = 0
		_timer_restock(stall)
		assert_eq(stall.current_stock, amount, "Second restock is not doubled")

	func test_two_gourds_each_add_one_bonus():
		var gourd_a = create_relic("gourd")
		var gourd_b = create_relic("gourd")
		register_relic(gourd_a, Vector2i(1, 1))
		register_relic(gourd_b, Vector2i(3, 1))
		var stall = create_stall("barley_tea")
		register_stall(stall, Vector2i(2, 1))

		_timer_restock(stall)

		assert_eq(stall.current_stock, stall.get_restock_amount() * 3,
			"Each Gourd adds one bonus; their bonus restocks don't chain")
		assert_eq(gourd_a.skill_instances[0].get_state("restock_count", -1), 1)
		assert_eq(gourd_b.skill_instances[0].get_state("restock_count", -1), 1)

	func test_reentrancy_guard_blocks_self_retrigger():
		# A skill that restocks before marking itself spent would re-trigger on
		# its own bonus; the effect's guard stops it at one bonus.
		var relic = create_relic("gourd")
		register_relic(relic, Vector2i(1, 1))
		TriggerSystem.unregister_entity_skills(relic)
		var def := SkillDefinition.from_dict({
			"id": "test_bonus_first",
			"trigger_type": "on_restock",
			"global": true,
			"state_template": {"count": 0},
			"conditions": [{"type": "state_less_than", "state_key": "count", "value": 1}],
			"effects": [
				{"type": "bonus_restock"},
				{"type": "increment_state", "state_key": "count"},
			],
		})
		TriggerSystem.register_skill(SkillInstance.new(def, relic))
		var stall = create_stall("barley_tea")
		register_stall(stall, Vector2i(2, 1))

		_timer_restock(stall)

		assert_eq(stall.current_stock, stall.get_restock_amount() * 2,
			"Guard limits a self-triggering bonus_restock to one bonus")

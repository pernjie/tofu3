# test/integration/test_turn_invariants.gd
extends "res://test/helpers/turn_test_base.gd"

## Headless multi-turn / full-level tests through the real TurnSystem.
## Every test drives turns with player_action_complete(), and the
## InvariantChecker (test/helpers/invariant_checker.gd) verifies occupancy,
## stall capacity/stock, economy and level-outcome invariants at every phase
## boundary. Scenario assertions sit on top of that.


class TestLevelLoss:
	extends "res://test/helpers/turn_test_base.gd"

	func test_empty_board_everyone_descends_and_level_completes():
		# level_1 / hungry_crowd with no stalls: all 6 core guests walk off.
		# Starting reputation 10 survives 6 descents, so the level completes.
		setup_level("level_1", "hungry_crowd")

		await run_level()

		assert_no_violations()
		assert_eq(checker.core_descended_count(), 6, "all 6 core guests descend")
		assert_eq(checker.ascended.size(), 0, "nobody ascends on an empty board")
		assert_eq(GameManager.reputation, 4, "10 - 6 descents")
		assert_true(GameManager.reputation_lost_this_level, "reputation loss is tracked")
		assert_eq(checker.level_won_count, 1, "level completes once no core guests remain")
		assert_eq(checker.level_lost_count, 0)

	func test_empty_board_low_reputation_loses_level():
		GameManager.reputation = 3
		setup_level("level_1", "hungry_crowd")

		await run_level()

		assert_no_violations()
		assert_eq(checker.level_lost_count, 1, "level lost once")
		assert_eq(checker.level_won_count, 0)
		assert_eq(GameManager.reputation, 0)
		assert_eq(checker.core_descended_count(), 3, "third descent ends the run")
		assert_false(TurnSystem.is_running, "turn processing stops on loss")

	func test_simultaneous_descents_at_last_reputation_emit_one_loss():
		# level_5 / samurai_ninja: speed-2 ninjas catch up with speed-1 samurai,
		# so two core guests leave in the same movement phase (turn 8).
		GameManager.reputation = 1
		setup_level("level_5", "samurai_ninja")

		await run_level()

		assert_no_violations()
		assert_eq(checker.level_lost_count, 1, "level_lost emitted exactly once")
		assert_eq(GameManager.reputation, 0)
		assert_false(TurnSystem.is_running)


class TestLevelWin:
	extends "res://test/helpers/turn_test_base.gd"

	func _build_market(turn: int) -> void:
		# Starter stalls only (barley tea = food product, stone stacking = joy
		# service), one per slot (behind route tiles 1-6): four T2 waters (stock
		# 3) for the five hungry ghosts (food 3 each), then two stone stackings
		# (joy 2 each) for the playful spirit's 3 joy.
		if turn == 1:
			for i in [1, 2, 3, 4]:
				await place_stall("barley_tea", slot_behind_path(i))
				await place_stall("barley_tea", slot_behind_path(i))
			for i in [5, 6]:
				await place_stall("stone_stacking", slot_behind_path(i))
			return
		# Like a player, upgrade a water to T3 once it sells out: upgrading
		# restocks it (stock 4), so the last ghosts are fed before the 2-turn
		# auto-restock would kick in.
		for i in [1, 2, 3, 4]:
			var water := BoardSystem.get_stall_at(slot_behind_path(i))
			if water.current_stock == 0 and water.can_upgrade():
				await place_stall("barley_tea", slot_behind_path(i))

	func test_market_serves_level_to_win():
		setup_level("level_1", "hungry_crowd")

		await run_level(_build_market)

		assert_no_violations()
		assert_eq(checker.level_won_count, 1, "level won")
		assert_eq(checker.level_lost_count, 0)
		assert_eq(checker.core_ascended_count(), 6, "every guest ascends")
		assert_eq(checker.descended.size(), 0, "nobody descends")
		assert_eq(GameManager.reputation, 10, "no reputation lost")
		assert_false(GameManager.reputation_lost_this_level)


class TestBulkServiceAndRestock:
	extends "res://test/helpers/turn_test_base.gd"

	var _bulk_phases: Array[String] = []
	var _stock_samples: Array[int] = []
	var _sumo_ring: StallInstance
	var _water: StallInstance
	var _restocked: Array[StallInstance] = []
	var _bulk_serves: int = 0

	func before_each():
		super.before_each()
		_bulk_phases.clear()
		_stock_samples.clear()
		_restocked.clear()
		_bulk_serves = 0
		_sumo_ring = null
		_water = null
		EventBus.stall_restocked.connect(_on_restocked)
		EventBus.phase_changed.connect(_sample)

	func after_each():
		EventBus.stall_restocked.disconnect(_on_restocked)
		EventBus.phase_changed.disconnect(_sample)
		await super.after_each()

	func _on_restocked(stall: StallInstance) -> void:
		_restocked.append(stall)

	func _sample(_phase: String) -> void:
		if _sumo_ring:
			var name: String = StallInstance.BulkPhase.keys()[_sumo_ring.bulk_phase]
			if _bulk_phases.is_empty() or _bulk_phases.back() != name:
				_bulk_phases.append(name)
		if _water:
			_stock_samples.append(_water.current_stock)

	func _build(turn: int) -> void:
		if turn != 1:
			return
		# Sumo Ring (bulk_service, capacity 2) behind tile 1; barley tea (stock 2,
		# restock after 2 turns) behind tile 2 for the hungry traveler.
		_sumo_ring = await place_stall("sumo_ring", slot_behind_path(1))
		_water = await place_stall("barley_tea", slot_behind_path(2))

	func test_sumo_ring_fills_serves_banishes_and_water_restocks():
		# level_1 / mixed: 2 playful spirits (joy) fill the sumo_ring together, then
		# 2 hungry travelers drain the barley tea and a pilgrim (food + joy).
		setup_level("level_1", "mixed")
		EventBus.guest_banished.connect(_count_bulk_banish)

		await run_level(_build)

		EventBus.guest_banished.disconnect(_count_bulk_banish)
		assert_no_violations()
		assert_eq(checker.level_won_count + checker.level_lost_count, 1, "level terminates")
		# Bulk lifecycle: wait for a second guest, serve together, reset.
		assert_has(_bulk_phases, "WAITING", "sumo_ring waited for a full group")
		assert_has(_bulk_phases, "SERVING", "sumo_ring served a full group")
		assert_eq(_bulk_phases.back(), "IDLE", "sumo_ring ends idle")
		assert_gt(_bulk_serves, 0, "sumo_ring's on_bulk_serve banished the weakest guest")
		# Restock cycle on the product stall.
		var depleted_at := _stock_samples.find(0)
		assert_gt(depleted_at, -1, "barley tea ran out")
		assert_has(_restocked, _water, "barley tea auto-restocked")
		assert_gt(_stock_samples.rfind(_water.get_restock_amount()), depleted_at,
			"barley tea was back to full stock after running out")

	func _count_bulk_banish(_guest: GuestInstance) -> void:
		_bulk_serves += 1

	func test_lone_bulk_guest_times_out_and_moves_on():
		# One joy guest reaches the sumo_ring; the next guest only wants food, so the
		# sumo_ring never fills and the waiting guest times out after 3 turns.
		setup_custom_queue(["playful_child", "hungry_traveler"])
		var exits: Array = []
		var on_exit := func(guest, stall): exits.append([guest.definition.id, stall.definition.id])
		EventBus.guest_exited_stall.connect(on_exit)

		await run_level(_build)

		EventBus.guest_exited_stall.disconnect(on_exit)
		assert_no_violations()
		assert_has(exits, ["playful_child", "sumo_ring"], "waiting guest left the sumo_ring")
		assert_false(_bulk_phases.has("SERVING"), "sumo_ring never served")
		assert_eq(_sumo_ring.current_occupants.size(), 0)


class TestMidnightAndBeasts:
	extends "res://test/helpers/turn_test_base.gd"

	var _midnight_turn: int = -1
	var _beast_positions: Array[int] = []
	var _interactions: Array = []
	var _kappa: GuestInstance = null
	var _kappa_spawn_index: int = -1
	var _kappa_spawn_turn: int = -1

	func before_each():
		super.before_each()
		_midnight_turn = -1
		_beast_positions.clear()
		_interactions.clear()
		_kappa = null
		_kappa_spawn_index = -1
		_kappa_spawn_turn = -1
		EventBus.midnight_reached.connect(_on_midnight)
		EventBus.guest_spawned.connect(_on_spawned)
		EventBus.beast_interacted.connect(_on_interacted)
		EventBus.turn_ended.connect(_on_turn_ended)

	func after_each():
		EventBus.midnight_reached.disconnect(_on_midnight)
		EventBus.guest_spawned.disconnect(_on_spawned)
		EventBus.beast_interacted.disconnect(_on_interacted)
		EventBus.turn_ended.disconnect(_on_turn_ended)
		await super.after_each()

	func _on_midnight() -> void:
		_midnight_turn = TurnSystem.current_turn

	func _on_spawned(guest: GuestInstance) -> void:
		if guest.definition.id == "kappa":
			_kappa = guest
			_kappa_spawn_index = guest.path_index
			_kappa_spawn_turn = TurnSystem.current_turn

	func _on_interacted(beast: GuestInstance, guest: GuestInstance) -> void:
		_interactions.append({
			"beast": beast, "guest": guest, "money": guest.current_money,
			"guest_index": guest.path_index, "beast_index": beast.path_index,
			"turn": TurnSystem.current_turn,
		})

	func _on_turn_ended(turn: int) -> void:
		# Sample once per turn after the spawn turn.
		if _kappa and turn > _kappa_spawn_turn and _kappa in BoardSystem.active_guests:
			_beast_positions.append(_kappa.path_index)

	func test_midnight_spawns_kappa_that_walks_backwards_and_steals():
		# level_1 / hungry_crowd (6 core guests, one per turn) with a Kappa queued.
		# Midnight fires once the last core guest spawns (turn 6); the Kappa then
		# spawns at the exit and walks against traffic.
		setup_level("level_1", "hungry_crowd")
		BoardSystem.beast_queue.append(ContentRegistry.get_definition("guests", "kappa"))

		await run_level()

		assert_no_violations()
		assert_eq(checker.midnight_count, 1, "midnight fires once")
		assert_eq(_midnight_turn, 6, "midnight when the last core guest spawns")
		assert_not_null(_kappa, "kappa spawned after midnight")
		assert_eq(_kappa_spawn_turn, 6, "kappa spawns on the midnight turn")
		assert_eq(_kappa_spawn_index, 7, "kappa spawns at the path exit (index 7 of 8)")
		# Turn 7: kappa steps back to index 6, where the first ghost (spawned
		# turn 1) is standing, and interacts there.
		assert_eq(_beast_positions.size(), 0, "kappa ascended in its first move turn")
		assert_eq(_interactions.size(), 1, "kappa interacts once (interact need 1)")
		if _interactions.size() == 1:
			var victim: GuestInstance = _interactions[0].guest
			assert_eq(victim.definition.id, "hungry_traveler")
			assert_eq(victim, checker.spawned[0], "kappa met the first guest head-on")
			assert_eq(_interactions[0].turn, 7, "interaction on the kappa's first move")
			assert_eq(_interactions[0].beast_index, 6, "kappa moved one tile in reverse")
			assert_eq(_interactions[0].guest_index, 6, "met the ghost on its tile")
			assert_eq(_interactions[0].money, checker.spawn_money[victim] - 1, "kappa stole 1 money")
		assert_has(checker.ascended, _kappa, "kappa ascends once its interact need is met")
		assert_does_not_have(BoardSystem.active_guests, _kappa)

	func test_midnight_bell_brings_midnight_forward():
		# Midnight Bell (relic, on_level_start) sets the midnight threshold to 50%:
		# midnight fires once only 3 of 6 core guests are left in the queue.
		BoardSystem.relics[Vector2i(1, 1)] = create_relic("midnight_bell")
		BoardSystem.relics[Vector2i(1, 1)].board_position = Vector2i(1, 1)
		setup_level("level_1", "hungry_crowd")
		BoardSystem.beast_queue.append(ContentRegistry.get_definition("guests", "kappa"))

		await run_level()

		assert_no_violations()
		assert_eq(checker.midnight_count, 1, "midnight fires once")
		assert_eq(_midnight_turn, 3, "midnight after 3 of 6 core guests spawned")
		assert_not_null(_kappa, "beast spawns after early midnight")
		BoardSystem.relics.clear()


class TestBossLevel:
	extends "res://test/helpers/turn_test_base.gd"

	func _build(turn: int) -> void:
		if turn != 1:
			return
		# One slot behind each walkway tile (route tiles 1-6; entry and exit
		# have none): food and joy alternate along the lane.
		for i in [1, 3, 5]:
			await place_stall("barley_tea", slot_behind_path(i))
		for i in [2, 6]:
			await place_stall("stone_stacking", slot_behind_path(i))
		await place_stall("zen_garden", slot_behind_path(4))

	func _run_boss(boss_id: String, group_id: String) -> void:
		setup_level("level_5", group_id, boss_id)
		await run_level(_build, 60)
		assert_no_violations()
		assert_eq(checker.level_won_count + checker.level_lost_count, 1, "boss level terminates")
		var bosses := checker.spawned.filter(func(g): return g.is_boss())
		assert_gt(bosses.size(), 0, "boss spawned")
		assert_eq(BoardSystem.guest_queue.filter(func(d): return d.is_core_guest).size(), 0,
			"core queue drained")

	func test_tengu_boss_level_terminates_cleanly():
		await _run_boss("tengu", "samurai_ninja")

	func test_monkey_king_boss_level_terminates_cleanly():
		# Monkey King clones itself when fulfilled: mid-phase summons stress
		# occupancy and termination.
		await _run_boss("monkey_king", "samurai_ninja")

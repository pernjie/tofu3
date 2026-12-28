# test/integration/test_midnight_late_arrival.gd
extends "res://test/helpers/test_base.gd"

## "Midnight:" skills fire once per guest. A guest already on the street fires
## at Midnight; one arriving after Midnight (queue arrival, Red Bean pull,
## summon, clone) fires its own Midnight: skills once, on arrival, after its
## Arrive (on_spawn) skills (TriggerSystem._catch_up_midnight).


class TestLateMidnightArrival:
	extends "res://test/helpers/test_base.gd"

	func _reach_midnight() -> void:
		# Mirrors TurnSystem: set the flag, then emit the event.
		TurnSystem._midnight_emitted = true
		EventBus.midnight_reached.emit()

	func _summon(guest_id: String) -> GuestInstance:
		var def = ContentRegistry.get_definition("guests", guest_id)
		return BoardSystem.summon_guest(def)

	func after_each():
		TurnSystem._midnight_emitted = false
		super.after_each()

	func test_spider_lady_arriving_after_midnight_switches_once():
		_reach_midnight()
		var spider = _summon("spider_lady")
		assert_eq(spider.get_remaining_need("joy"), 0, "Late Spider Lady has no Joy left")
		assert_eq(spider.get_remaining_need("food"), 8, "All 8 Joy became Food on arrival")
		assert_eq(int(spider.initial_needs.get("food", 0)), 8, "Display total follows the switch")
		assert_eq(int(spider.initial_needs.get("joy", 0)), 0)

		# Joy gained later stays Joy: later arrivals and placements never re-fire her.
		spider.current_needs["joy"] = 3
		_summon("hungry_traveler")
		BoardSystem.deploy_stall(ContentRegistry.get_definition("stalls", "teahouse"), Vector2i(2, 1))
		assert_eq(spider.get_remaining_need("joy"), 3, "Midnight fired once, on arrival")
		assert_eq(spider.get_remaining_need("food"), 8)

	func test_spider_lady_on_street_at_midnight_switches_exactly_once():
		var spider = _summon("spider_lady")
		assert_eq(spider.get_remaining_need("joy"), 8, "Arrived before Midnight: no early switch")
		assert_eq(spider.get_remaining_need("food"), 0)

		_reach_midnight()
		assert_eq(spider.get_remaining_need("joy"), 0, "Switches at Midnight")
		assert_eq(spider.get_remaining_need("food"), 8)

		# A second Spider Lady arriving late catches up herself only.
		spider.current_needs["joy"] = 3
		var late = _summon("spider_lady")
		assert_eq(spider.get_remaining_need("joy"), 3,
			"A late arrival must not re-fire the Spider Lady already on the street")
		assert_eq(spider.get_remaining_need("food"), 8, "No double switch")
		assert_eq(late.get_remaining_need("food"), 8, "The late one switches on arrival")

	func test_spider_lady_takes_her_midnight_form_once():
		var recorder = load("res://test/helpers/recording_board_view.gd").new()
		add_child_autofree(recorder)
		var before = BoardSystem.board_view
		BoardSystem.board_view = recorder
		var spider = _summon("spider_lady")
		assert_eq(spider.form, "", "Before Midnight she is in her day form")
		_reach_midnight()
		assert_eq(spider.form, "midnight", "At Midnight she turns into her spider form")
		var late = _summon("spider_lady")
		assert_eq(late.form, "midnight", "A late Spider Lady arrives changed")
		var calls: Array = recorder.calls_to("queue_guest_form_changed")
		BoardSystem.board_view = before
		assert_eq(calls.size(), 2, "The view hears of each change once")
		assert_eq(calls[0].args, [spider, "midnight"])
		var ghost = _summon("hungry_traveler")
		assert_eq(ghost.form, "", "Guests without the skill keep their one form")

	func test_guest_without_midnight_skill_is_unchanged_after_midnight():
		_reach_midnight()
		var ghost = _summon("hungry_traveler")
		var def: GuestDefinition = ContentRegistry.get_definition("guests", "hungry_traveler")
		assert_eq(ghost.current_needs, def.base_needs, "Catch-up only runs Midnight: skills")

	func test_red_bean_pull_after_midnight_switches_with_bewitched():
		var red_bean = BoardSystem.deploy_stall(
			ContentRegistry.get_definition("stalls", "red_bean"), Vector2i(2, 1))
		BoardSystem.guest_queue.append(ContentRegistry.get_definition("guests", "spider_lady"))
		_reach_midnight()

		EventBus.stall_restocked.emit(red_bean)

		assert_eq(BoardSystem.active_guests.size(), 1, "Red Bean pulled the queued guest")
		var spider: GuestInstance = BoardSystem.active_guests[0]
		assert_eq(spider.definition.id, "spider_lady")
		assert_eq(spider.get_remaining_need("food"), 8, "Pulled after Midnight: Food at once")
		assert_eq(spider.get_remaining_need("joy"), 0)
		assert_true(spider.has_status("bewitched"), "Still arrives Bewitched")

	func test_lantern_bearer_minis_after_midnight_switch():
		# Lantern Bearer's Arrive summons two 1-need minis of a queued guest.
		BoardSystem.guest_queue.append(ContentRegistry.get_definition("guests", "spider_lady"))
		_reach_midnight()

		var bearer = _summon("lantern_bearer")

		var minis: Array[GuestInstance] = []
		for guest in BoardSystem.active_guests:
			if guest.definition.id == "spider_lady":
				minis.append(guest)
		assert_eq(minis.size(), 2, "Two Spider Lady minis arrive")
		for mini in minis:
			assert_eq(mini.current_needs.get("joy", 0), 0, "Mini's Joy switched on arrival")
			assert_eq(mini.current_needs.get("food", 0), 1, "Mini wants 1 Food")
		assert_eq(bearer.get_remaining_need("joy"), 5, "The Bearer has no Midnight: skill")

	func test_clone_of_switched_spider_lady_does_not_double_food():
		# Clones copy the owner's remaining needs; a clone of a switched Spider
		# Lady arrives with Food already, and its catch-up has no Joy to move.
		var spider = _summon("spider_lady")
		_reach_midnight()
		spider.current_needs["food"] = 5  # partly served

		var clone_effect := CloneSelfEffect.new({"type": "clone_self"})
		var result := clone_effect.execute(TriggerContext.create("test"), SkillInstance.new(null, spider))
		assert_true(result.success, "Clone spawned")
		var clone: GuestInstance = result.modified_targets[0]

		assert_eq(clone.get_remaining_need("food"), 5, "Clone keeps the copied Food, not doubled")
		assert_eq(clone.get_remaining_need("joy"), 0)
		assert_eq(spider.get_remaining_need("food"), 5, "The original is not re-fired")

	func test_guest_summoned_during_midnight_broadcast_fires_once():
		# A Midnight: skill that summons a guest: the newcomer is already after
		# Midnight, so it catches up on arrival, and the broadcast (a snapshot of
		# skills on the street when Midnight struck) must not fire it again.
		var summoner = _summon("hungry_traveler")
		var def := SkillDefinition.from_dict({
			"id": "test_midnight_summon",
			"trigger_type": "on_midnight",
			"effects": [{"type": "summon_guest", "guest_id": "spider_lady"}],
		})
		TriggerSystem.register_skill(SkillInstance.new(def, summoner))
		var spiders: Array[GuestInstance] = []
		var on_spawned := func(guest: GuestInstance) -> void:
			if guest.definition.id == "spider_lady":
				# Runs after TriggerSystem's catch-up: Joy gained right after arrival.
				guest.current_needs["joy"] = 2
				spiders.append(guest)
		EventBus.guest_spawned.connect(on_spawned)

		_reach_midnight()
		EventBus.guest_spawned.disconnect(on_spawned)

		assert_eq(spiders.size(), 1, "Midnight summon spawned one Spider Lady")
		if spiders.size() == 1:
			assert_eq(spiders[0].get_remaining_need("food"), 8, "Caught up once on arrival")
			assert_eq(spiders[0].get_remaining_need("joy"), 2,
				"The Midnight broadcast must not fire the newcomer a second time")


class TestLateArrivalThroughTurns:
	## The real GUEST_SPAWN phase with the Midnight Bell: Midnight comes once half
	## the core guests have arrived, and later queue arrivals catch up.
	extends "res://test/helpers/turn_test_base.gd"

	var _spiders: Array[GuestInstance] = []
	var _food_at_spawn: Array[int] = []
	var _midnight_turn: int = -1

	func before_each():
		super.before_each()
		_spiders.clear()
		_food_at_spawn.clear()
		_midnight_turn = -1
		EventBus.guest_spawned.connect(_on_spawned)
		EventBus.midnight_reached.connect(_on_midnight)

	func after_each():
		EventBus.guest_spawned.disconnect(_on_spawned)
		EventBus.midnight_reached.disconnect(_on_midnight)
		BoardSystem.relics.clear()
		await super.after_each()

	func _on_spawned(guest: GuestInstance) -> void:
		# Connected after TriggerSystem, so this sees needs after the catch-up.
		if guest.definition.id == "spider_lady":
			_spiders.append(guest)
			_food_at_spawn.append(guest.get_remaining_need("food"))

	func _on_midnight() -> void:
		_midnight_turn = TurnSystem.current_turn

	func test_midnight_bell_late_spider_lady_switches_on_arrival():
		# 4 core guests, threshold 50%: Midnight fires right after the 2nd arrival
		# (a Spider Lady, who switches at Midnight); the 4th (a Spider Lady)
		# arrives after Midnight and switches on arrival.
		var bell = create_relic("midnight_bell")
		bell.board_position = Vector2i(1, 1)
		BoardSystem.relics[Vector2i(1, 1)] = bell
		setup_custom_queue(["hungry_traveler", "spider_lady", "hungry_traveler", "spider_lady"])

		await play_turns(4)

		assert_no_violations()
		assert_eq(checker.midnight_count, 1, "Midnight fires once")
		assert_eq(_midnight_turn, 2, "Midnight right after the 2nd core arrival")
		assert_eq(_spiders.size(), 2, "Both Spider Ladies arrived")
		if _spiders.size() != 2:
			return
		var on_time: GuestInstance = _spiders[0]
		var late: GuestInstance = _spiders[1]
		assert_eq(_food_at_spawn[0], 0, "The threshold Spider Lady arrives with Joy (pre-Midnight)")
		assert_eq(_food_at_spawn[1], 8, "The late Spider Lady switches on arrival")
		for spider in [on_time, late]:
			assert_eq(int(spider.initial_needs.get("food", 0)), 8, "Switched exactly once")
			assert_eq(int(spider.initial_needs.get("joy", 0)), 0)
			assert_eq(spider.form, "midnight", "Both show their spider form after Midnight")

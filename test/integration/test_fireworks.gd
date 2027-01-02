# test/integration/test_fireworks.gd
extends "res://test/helpers/test_base.gd"

## Fireworks (Hustler Rare relic): "Every 3 turns, fulfill 1 Joy for guests within 1 tile."
## (Pern Jie, 2026-12-30). One skill, fireworks_burst, built only from shared blocks
## (no engine code names the relic):
##   - trigger on_turn_end (turn end; TriggerSystem dispatches it to every skill)
##   - condition every_n_turns, period "{period}" = 3: passes on the Night's turns 3, 6,
##     9..., counted from the Night's own turn number, so it restarts every Night
##   - effect fulfill_need with the shared area target "adjacent_guests", Joy "{joy}" = 1,
##     range "{range}" = 1 read through AreaOfEffect.get_range: every guest within grid
##     radius 1 of the relic's own slot, across lanes (the 3 walkway tiles in front and,
##     on a multi-lane street, the 3 walkway tiles of the next lane behind). Beasts and
##     guests leaving this sweep are skipped
##   - each guest hit is its own fulfillment through BoardSystem.fulfill_and_notify:
##     on_pre_fulfill per guest (Refreshed x2, Spooked -1), then its own Need fulfilled
##     (Monkey King clone, Tengu shift). Guests with no Joy left get nothing
##
## Countdown: SkillInstance.get_turns_until_trigger() (0 on a burst turn), shown on the
## relic's hover row by HanafudaCardAdapter.countdown_text().

const RELIC_ID: String = "fireworks"
const SKILL_ID: String = "fireworks_burst"
const TEXT: String = "Every 3 turns, fulfill 1 Joy for guests within 1 tile."
const HeroSelectScreen = preload("res://src/ui/screens/hero_select/hero_select_screen.gd")


class TestFireworksData:
	extends "res://test/helpers/test_base.gd"

	var _saved_run

	func before_each():
		super.before_each()
		_saved_run = GameManager.current_run

	func after_each():
		GameManager.current_run = _saved_run
		super.after_each()

	func _def() -> RelicDefinition:
		return ContentRegistry.get_definition("relics", RELIC_ID) as RelicDefinition

	func test_relic_definition():
		var def := _def()
		assert_not_null(def, "fireworks is loaded")
		assert_eq(def.card_type, "relic")
		assert_eq(def.hero_id, "hustler")
		assert_eq(def.rarity, "rare")
		assert_eq(def.get_price(), BaseDefinition.RARITY_PRICES["rare"], "Rare price")
		assert_true(def.shopable)
		assert_eq(def.get_display_name(), "Fireworks")
		assert_eq(def.skill_data.map(func(e: Dictionary) -> String: return e.skill_id), [SKILL_ID])

	func test_card_text():
		assert_eq(_def().get_description(), TEXT)

	func test_card_text_follows_the_parameters():
		var skill := ContentRegistry.get_definition("skills", SKILL_ID) as SkillDefinition
		assert_eq(skill.format_description({"period": 2, "range": 2, "joy": 2}),
			"Every 2 turns, fulfill 2 Joy for guests within 2 tiles.")

	func test_skill_is_built_from_shared_blocks():
		var skill := ContentRegistry.get_definition("skills", SKILL_ID) as SkillDefinition
		assert_eq(skill.trigger_type, "on_turn_end", "fires at turn end")
		assert_false(skill.global, "on_turn_end already reaches every skill")
		assert_eq(skill.owner_types, ["relic"] as Array[String])
		assert_eq(int(skill.get_parameter_default("period")), 3)
		assert_eq(int(skill.get_parameter_default("joy")), 1)
		assert_eq(int(skill.get_parameter_default("range")), 1)
		assert_eq(skill.conditions, [{"type": "every_n_turns", "period": "{period}"}] as Array[Dictionary])
		assert_eq(skill.effects.size(), 1)
		var effect: Dictionary = skill.effects[0]
		assert_eq(effect.get("type"), "fulfill_need")
		assert_eq(effect.get("target"), SkillEffect.AREA_TARGET)
		assert_eq(effect.get("need_type"), "joy")
		assert_eq(effect.get("amount"), "{joy}")
		assert_eq(effect.get("range"), "{range}", "range read through resolve_area_range / AreaOfEffect")
		assert_false(effect.get("include_beasts"), "Beasts are not guests")

	func test_in_the_hustler_rare_relic_pool_only():
		for hero_id: String in ["hustler", "tamer"]:
			GameManager.current_run = GameManager.RunState.new(
				ContentRegistry.get_definition("runs", "standard_run"),
				ContentRegistry.get_definition("heroes", hero_id))
			GameManager.current_run.deck = []
			var shop := ShopSystem.new()
			shop.setup(hero_id)
			var rare_relics: Array = shop._relic_pool.filter(
				func(d: CardDefinition) -> bool: return d.rarity == "rare").map(
				func(d: CardDefinition) -> String: return d.id)
			assert_eq(RELIC_ID in rare_relics, hero_id == "hustler",
				"%s Rare relic pool has Fireworks: %s" % [hero_id, hero_id == "hustler"])
			var other_ids: Array = (shop._stall_pool + shop._spell_pool).map(
				func(d: CardDefinition) -> String: return d.id)
			assert_false(RELIC_ID in other_ids, "only in the relic pool")

	func test_listed_as_a_hustler_card():
		var ids: Array = ShopSystem.get_hero_cards("hustler").map(func(d: CardDefinition) -> String: return d.id)
		assert_has(ids, RELIC_ID)
		var tamer_ids: Array = ShopSystem.get_hero_cards("tamer").map(func(d: CardDefinition) -> String: return d.id)
		assert_does_not_have(tamer_ids, RELIC_ID)
		assert_has(HeroSelectScreen.hero_card_names("hustler"), "Fireworks")
		assert_does_not_have(HeroSelectScreen.hero_card_names("tamer"), "Fireworks")


class TestEveryNTurnsCondition:
	## The generic periodic building block on its own: every_n_turns passes on the Night's
	## turns N, 2N, 3N... and exposes the countdown. No card involved.
	extends "res://test/helpers/test_base.gd"

	var _saved_turn: int

	func before_each():
		super.before_each()
		_saved_turn = TurnSystem.current_turn

	func after_each():
		TurnSystem.current_turn = _saved_turn
		super.after_each()

	func _skill(trigger_type: String, period: Variant, owner: BaseInstance = null) -> SkillInstance:
		var def := SkillDefinition.from_dict({
			"id": "test_every_n_turns",
			"owner_types": ["relic"],
			"trigger_type": trigger_type,
			"parameters": {"period": {"type": "int", "default": 2}},
			"conditions": [{"type": "every_n_turns", "period": period}],
			"effects": [{"type": "grant_tokens", "target": "player", "amount": 1}],
		})
		return SkillInstance.new(def, owner)

	func _passes(period: Variant, turn: int) -> bool:
		TurnSystem.current_turn = turn
		var skill := _skill("on_turn_end", period)
		return SkillConditionFactory.create(skill.definition.conditions[0]).evaluate(
			TriggerContext.create("on_turn_end"), skill)

	func test_factory_builds_it():
		var condition := SkillConditionFactory.create({"type": "every_n_turns", "period": 3})
		assert_true(condition is EveryNTurnsCondition)

	func test_period_3_passes_on_turns_3_6_9():
		var passing: Array[int] = []
		for turn in range(0, 13):
			if _passes(3, turn):
				passing.append(turn)
		assert_eq(passing, [3, 6, 9, 12] as Array[int])

	func test_period_1_passes_every_turn_but_not_before_the_night():
		assert_false(_passes(1, 0), "turn 0: the Night has not started")
		for turn in range(1, 6):
			assert_true(_passes(1, turn), "turn %d" % turn)

	func test_period_reads_a_parameter():
		assert_false(_passes("{period}", 1), "{period} = 2")
		assert_true(_passes("{period}", 2))
		assert_true(_passes("{period}", 4))

	func test_period_below_1_counts_as_1():
		assert_true(_passes(0, 2))
		assert_true(_passes(-3, 5))

	func test_turns_until():
		var expected := {0: 3, 1: 2, 2: 1, 3: 0, 4: 2, 5: 1, 6: 0, 7: 2}
		for turn: int in expected:
			assert_eq(EveryNTurnsCondition.turns_until(3, turn), expected[turn], "period 3, turn %d" % turn)
		assert_eq(EveryNTurnsCondition.turns_until(1, 0), 1)
		assert_eq(EveryNTurnsCondition.turns_until(1, 4), 0)

	func test_countdown_from_the_skill_instance():
		var skill := _skill("on_turn_end", 3)
		var countdown: Array[int] = []
		for turn in range(0, 8):
			TurnSystem.current_turn = turn
			countdown.append(skill.get_turns_until_trigger())
		assert_eq(countdown, [3, 2, 1, 0, 2, 1, 0, 2] as Array[int])

	func test_no_countdown_without_a_periodic_condition():
		var def := ContentRegistry.get_definition("skills", "magic_brush_draw") as SkillDefinition
		assert_eq(SkillInstance.new(def, null).get_turns_until_trigger(), -1)
		assert_eq(SkillCondition.new({}).get_turns_until_met(null), -1, "base conditions are not countdowns")

	func test_countdown_text():
		var relic := RelicInstance.new(ContentRegistry.get_definition("relics", "magic_brush"))
		assert_eq(HanafudaCardAdapter.countdown_text(relic), "", "no periodic skill")
		relic.skill_instances = [_skill("on_turn_end", 3, relic)]
		var texts: Array[String] = []
		for turn in [1, 2, 3]:
			TurnSystem.current_turn = turn
			texts.append(HanafudaCardAdapter.countdown_text(relic))
		assert_eq(texts, ["next in 2 turns", "next in 1 turn", "next this turn"] as Array[String])

	func test_works_on_any_turn_trigger():
		## Not tied to on_turn_end or to Fireworks: the same condition on on_turn_start.
		var relic := create_relic("magic_brush")
		register_relic(relic, Vector2i(2, 1))
		TriggerSystem.unregister_entity_skills(relic)
		var skill := _skill("on_turn_start", "{period}", relic)
		TriggerSystem.register_skill(skill)
		var granted_on: Array[int] = []
		for turn in range(1, 7):
			TurnSystem.current_turn = turn
			var before := GameManager.tokens
			fire("on_turn_start", TriggerContext.create("on_turn_start").with_amount(turn))
			if GameManager.tokens > before:
				granted_on.append(turn)
		assert_eq(granted_on, [2, 4, 6] as Array[int])


class TestFireworksBurst:
	## The burst through TriggerSystem, like TurnSystem's turn_ended, on the Act 1 street
	## (1 lane): relic at slot (3, 1), so radius 1 is walkway tiles (2..4, 0).
	extends "res://test/helpers/test_base.gd"

	const RELIC_SLOT := Vector2i(3, 1)

	var relic: RelicInstance
	var fulfilled: Array = []  # [guest, need_type, amount, source] per Need fulfilled
	var _saved_turn: int

	func before_each():
		super.before_each()
		_saved_turn = TurnSystem.current_turn
		fulfilled.clear()
		EventBus.guest_need_fulfilled.connect(_on_need_fulfilled)
		relic = _relic_at(RELIC_SLOT)

	func after_each():
		EventBus.guest_need_fulfilled.disconnect(_on_need_fulfilled)
		TurnSystem.current_turn = _saved_turn
		super.after_each()

	func _on_need_fulfilled(guest, need_type, amount, source = null) -> void:
		fulfilled.append([guest, need_type, amount, source])

	func _relic_at(pos: Vector2i) -> RelicInstance:
		var placed := create_relic(RELIC_ID)
		register_relic(placed, pos)
		return placed

	func _guest_at(guest_id: String, pos: Vector2i) -> GuestInstance:
		var guest := create_guest(guest_id)
		register_guest(guest, pos)
		return guest

	func _burst(turn: int = 3) -> void:
		TurnSystem.current_turn = turn
		fire("on_turn_end", TriggerContext.create("on_turn_end").with_amount(turn))

	func _joy(guest: GuestInstance) -> int:
		return guest.get_remaining_need("joy")

	func _hits_on(guest: GuestInstance) -> Array:
		return fulfilled.filter(func(e: Array) -> bool: return e[0] == guest)

	func test_guests_within_1_tile_gain_1_joy():
		var left := _guest_at("playful_child", Vector2i(2, 0))
		var front := _guest_at("playful_child", Vector2i(3, 0))
		var right := _guest_at("pilgrim", Vector2i(4, 0))
		_burst()
		var child_joy := base_need("playful_child", "joy")
		assert_eq(_joy(left), child_joy - 1)
		assert_eq(_joy(front), child_joy - 1)
		assert_eq(_joy(right), base_need("pilgrim", "joy") - 1, "Pilgrim: 1 Joy")
		assert_eq(right.get_remaining_need("food"), base_need("pilgrim", "food"), "only Joy")

	func test_guests_2_or_more_tiles_away_get_nothing():
		var far: Array[GuestInstance] = []
		for x in [0, 1, 5, 6, 7]:
			far.append(_guest_at("playful_child", Vector2i(x, 0)))
		_burst()
		for guest in far:
			assert_eq(_joy(guest), 3, "%s is out of range" % guest.current_tile.position)
		assert_eq(fulfilled, [])

	func test_fires_only_on_burst_turns():
		var guest := _guest_at("pilgrim", Vector2i(3, 0))
		guest.current_needs["joy"] = 20
		var burst_turns: Array[int] = []
		for turn in range(1, 10):
			var before := _joy(guest)
			_burst(turn)
			if _joy(guest) < before:
				burst_turns.append(turn)
		assert_eq(burst_turns, [3, 6, 9] as Array[int])

	func test_each_guest_is_a_separate_fulfillment():
		var a := _guest_at("playful_child", Vector2i(2, 0))
		var b := _guest_at("playful_child", Vector2i(3, 0))
		var c := _guest_at("pilgrim", Vector2i(3, 0))
		_burst()
		assert_eq(fulfilled.size(), 3, "one Need fulfilled per guest")
		for guest in [a, b, c]:
			var hits := _hits_on(guest)
			assert_eq(hits.size(), 1)
			assert_eq(hits[0][1], "joy")
			assert_eq(hits[0][2], 1, "1 Joy each")
			assert_eq(hits[0][3], relic, "sourced to the relic")

	func test_refreshed_doubles_the_hit():
		var rested := _guest_at("playful_child", Vector2i(2, 0))
		var plain := _guest_at("playful_child", Vector2i(4, 0))
		BoardSystem.inflict_status(rested, "refreshed", 1)
		_burst()
		assert_eq(_joy(rested), 1, "Refreshed: 1 Joy x2")
		assert_eq(_hits_on(rested)[0][2], 2)
		assert_eq(_joy(plain), 2)

	func test_refreshed_overfulfills_like_any_fulfillment():
		var rested := _guest_at("playful_child", Vector2i(2, 0))
		rested.current_needs["joy"] = 1
		BoardSystem.inflict_status(rested, "refreshed", 1)
		_burst()
		assert_eq(_joy(rested), -1, "the doubled hit lands in full, as for a stall")

	func test_spooked_blocks_the_hit_and_spends_a_stack():
		var spooked := _guest_at("playful_child", Vector2i(2, 0))
		var plain := _guest_at("playful_child", Vector2i(4, 0))
		BoardSystem.inflict_status(spooked, "spooked", 2)
		_burst()
		assert_eq(_joy(spooked), 3, "Spooked: 1 Joy - 1 = 0")
		assert_eq(_hits_on(spooked), [], "no Need fulfilled for a 0 hit")
		assert_eq(spooked.get_status("spooked").stacks, 1, "1 Spooked spent")
		assert_eq(_joy(plain), 2)

	func test_guests_with_no_joy_left_get_nothing():
		var hungry := _guest_at("hungry_traveler", Vector2i(2, 0))  # Food only
		var done := _guest_at("playful_child", Vector2i(4, 0))
		done.current_needs["joy"] = 0
		var over := _guest_at("pilgrim", Vector2i(3, 0))
		over.current_needs["joy"] = -1
		_burst()
		assert_eq(hungry.get_remaining_need("food"), 3)
		assert_false(hungry.current_needs.has("joy"), "no Joy need appears")
		assert_eq(_joy(done), 0, "no overfulfilling a met Joy need")
		assert_eq(_joy(over), -1)
		assert_eq(fulfilled, [])

	func test_beasts_are_excluded():
		var beasts: Array[GuestInstance] = []
		for beast_id: String in ["kappa", "tanuki", "baku"]:
			var beast := _guest_at(beast_id, Vector2i(2, 0))
			assert_true(beast.is_mythical_beast())
			beast.current_needs["joy"] = 2  # would take Joy if it were hit
			beasts.append(beast)
		var guest := _guest_at("playful_child", Vector2i(2, 0))
		_burst()
		for beast in beasts:
			assert_eq(_joy(beast), 2, "%s is a Beast" % beast.definition.id)
			assert_eq(_hits_on(beast), [])
		assert_eq(_joy(guest), 2, "the guest beside them is hit")

	func test_exiting_guests_are_skipped():
		var leaving := _guest_at("playful_child", Vector2i(2, 0))
		leaving.is_exiting = true
		var staying := _guest_at("playful_child", Vector2i(2, 0))
		_burst()
		assert_eq(_joy(leaving), 3)
		assert_eq(_joy(staying), 2)

	func test_guests_inside_a_neighbouring_stall_count():
		var footbath := create_stall("footbath")
		register_stall(footbath, Vector2i(4, 1))
		var bather := _guest_at("pilgrim", Vector2i(4, 0))
		bather.is_in_stall = true
		bather.current_stall = footbath
		_burst()
		assert_eq(_joy(bather), base_need("pilgrim", "joy") - 1)

	func test_two_fireworks_hit_twice():
		var second := _relic_at(Vector2i(4, 1))
		var shared := _guest_at("playful_child", Vector2i(3, 0))  # within 1 of both
		_burst()
		assert_eq(_joy(shared), 1)
		assert_eq(_hits_on(shared).map(func(e: Array) -> Variant: return e[3]), [relic, second])

	func test_the_shared_range_lookup_widens_it():
		## Range is a plain skill parameter read through AreaOfEffect.get_range, so a range
		## bonus (an override here; Conch, test_conch.gd) widens the area with no special case.
		var two_away := _guest_at("playful_child", Vector2i(1, 0))
		var three_away := _guest_at("playful_child", Vector2i(6, 0))
		relic.skill_instances[0].parameter_overrides["range"] = 2
		_burst()
		assert_eq(_joy(two_away), 2, "range 2 reaches (1, 0)")
		assert_eq(_joy(three_away), 3, "still not (6, 0)")

	func test_monkey_king_clones_once_per_hit():
		var monkey := _guest_at("monkey_king", Vector2i(3, 0))  # Food 3, Joy 3
		_burst()
		var kings: Array = BoardSystem.active_guests.filter(
			func(g: GuestInstance) -> bool: return g.definition.id == "monkey_king")
		assert_eq(kings.size(), 2, "Need fulfilled: Clone self")
		var clone: GuestInstance = kings[1] if kings[0] == monkey else kings[0]
		assert_eq([monkey.get_remaining_need("food"), _joy(monkey)], [3, 2])
		assert_eq([clone.get_remaining_need("food"), _joy(clone)], [3, 2], "the clone copies the needs after the hit")
		assert_eq(_hits_on(clone), [], "the clone arrived mid-burst: the area was resolved before it")

	func test_two_fireworks_and_the_monkey_king():
		## Each relic resolves its own area when its skill runs: the first one's clone has
		## arrived by then, so the second relic hits the original and that clone, and each
		## of those hits clones again (1 -> 2 -> 4 Monkey Kings).
		var monkey := _guest_at("monkey_king", Vector2i(3, 0))
		_relic_at(Vector2i(4, 1))
		_burst()
		assert_eq(_joy(monkey), 1, "hit by both relics")
		var kings: Array = BoardSystem.active_guests.filter(
			func(g: GuestInstance) -> bool: return g.definition.id == "monkey_king")
		assert_eq(kings.size(), 4, "one clone per separate fulfillment")
		assert_eq(fulfilled.size(), 3, "original x2, the first clone x1")

	func test_tengu_shifts_on_the_joy_hit():
		var tengu := _guest_at("tengu", Vector2i(2, 0))  # Joy 10
		_burst()
		assert_eq(tengu.get_remaining_need("joy"), 0, "Need fulfilled (Joy): Joy -> Food")
		assert_eq(tengu.get_remaining_need("food"), 9)
		_burst(6)
		assert_eq(tengu.get_remaining_need("food"), 9, "a Food-form Tengu has no Joy to take")


class TestFireworksLanes:
	## The shared radius across lanes: a 3-lane street, all open. Lane 1 walkway y = 0,
	## slots y = 1; Lane 2 walkway y = 2, slots y = 3; Lane 3 walkway y = 4, slots y = 5.
	extends "res://test/helpers/test_base.gd"

	var _saved_turn: int

	func _setup_default_board() -> void:
		BoardSystem.board = Board.create(BoardDefinition.create(3), 3)

	func before_each():
		super.before_each()
		_saved_turn = TurnSystem.current_turn

	func after_each():
		TurnSystem.current_turn = _saved_turn
		super.after_each()

	func _guests_on_rows(rows: Array) -> Dictionary:
		var guests := {}
		for y: int in rows:
			for x in range(1, 7):
				var guest := create_guest("playful_child")
				register_guest(guest, Vector2i(x, y))
				guests[Vector2i(x, y)] = guest
		return guests

	func _hit_cells(guests: Dictionary) -> Array[Vector2i]:
		var cells: Array[Vector2i] = []
		for pos: Vector2i in guests:
			if (guests[pos] as GuestInstance).get_remaining_need("joy") < 3:
				cells.append(pos)
		cells.sort()
		return cells

	func _burst() -> void:
		TurnSystem.current_turn = 3
		fire("on_turn_end", TriggerContext.create("on_turn_end").with_amount(3))

	func test_lane_1_hits_its_walkway_and_the_lane_behind():
		register_relic(create_relic(RELIC_ID), Vector2i(3, 1))
		var guests := _guests_on_rows([0, 2, 4])
		_burst()
		assert_eq(_hit_cells(guests), [
			Vector2i(2, 0), Vector2i(2, 2), Vector2i(3, 0), Vector2i(3, 2), Vector2i(4, 0), Vector2i(4, 2),
		] as Array[Vector2i], "radius 1: 3 tiles in front, 3 tiles of lane 2 behind, nothing in lane 3")

	func test_lane_2_hits_its_walkway_and_lane_3_not_lane_1():
		register_relic(create_relic(RELIC_ID), Vector2i(3, 3))
		var guests := _guests_on_rows([0, 2, 4])
		_burst()
		assert_eq(_hit_cells(guests), [
			Vector2i(2, 2), Vector2i(2, 4), Vector2i(3, 2), Vector2i(3, 4), Vector2i(4, 2), Vector2i(4, 4),
		] as Array[Vector2i], "lane 1's walkway is 3 rows down")

	func test_the_last_lane_has_nothing_behind():
		register_relic(create_relic(RELIC_ID), Vector2i(3, 5))
		var guests := _guests_on_rows([0, 2, 4])
		_burst()
		assert_eq(_hit_cells(guests), [Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4)] as Array[Vector2i])


class TestFireworksTurns:
	## Through the real TurnSystem on the Act 1 street: guests spawn at route index 0 one a
	## turn and walk 1 tile a turn. Fireworks at the slot behind route tile 2 (radius 1 =
	## route tiles 1..3). No stalls, so every Joy fulfilled comes from a burst.
	extends "res://test/helpers/turn_test_base.gd"

	var relic: RelicInstance = null
	var bursts: Array = []  # [turn, phase, guest, amount] per Joy fulfilled by the relic

	func before_each():
		super.before_each()
		relic = null
		bursts.clear()
		GameManager.reputation = 999  # nobody is satisfied; keep the Night going
		EventBus.guest_need_fulfilled.connect(_on_need_fulfilled)

	func after_each():
		EventBus.guest_need_fulfilled.disconnect(_on_need_fulfilled)
		await super.after_each()

	func _on_need_fulfilled(guest, need_type, amount, source = null) -> void:
		if relic and source == relic:
			bursts.append([TurnSystem.current_turn, TurnSystem.current_phase, guest, amount, need_type])

	func _queue() -> void:
		var ids: Array = []
		for i in 16:
			ids.append("playful_child" if i % 2 == 0 else "pilgrim")
		setup_custom_queue(ids)

	func _burst_turns() -> Array[int]:
		var turns: Array[int] = []
		for entry: Array in bursts:
			if entry[0] not in turns:
				turns.append(entry[0])
		return turns

	func _countdowns(turn: int) -> void:
		assert_eq(relic.skill_instances[0].get_turns_until_trigger(), (3 - turn % 3) % 3,
			"countdown at turn %d's player action" % turn)

	func test_bursts_on_turns_3_6_9_at_turn_end():
		_queue()
		relic = BoardSystem.deploy_relic(ContentRegistry.get_definition("relics", RELIC_ID), slot_behind_path(2))
		await play_turns(10, _countdowns)
		assert_eq(_burst_turns(), [3, 6, 9] as Array[int], "bursts: %s" % [bursts])
		for entry: Array in bursts:
			assert_eq(entry[1], TurnSystem.Phase.TURN_END, "fires at turn end")
			assert_eq(entry[3], 1, "1 Joy per guest")
			assert_eq(entry[4], "joy")
		assert_no_violations()

	func test_the_countdown_restarts_each_night():
		## Night 1 stops on turn 4; a counter carried over would fire on Night 2's turn 2.
		_queue()
		relic = BoardSystem.deploy_relic(ContentRegistry.get_definition("relics", RELIC_ID), slot_behind_path(2))
		await play_turns(4)
		assert_eq(_burst_turns(), [3] as Array[int], "Night 1")
		assert_no_violations()

		TurnSystem.stop_level()
		await _settle()
		checker.detach()
		bursts.clear()
		_queue()  # the next Night: setup_level restores the relic
		assert_eq(BoardSystem.relics.get(slot_behind_path(2)), relic, "the relic stays placed")
		checker = InvariantChecker.new()
		await play_turns(7, _countdowns)
		assert_eq(_burst_turns(), [3, 6] as Array[int], "Night 2 restarts at turn 3: %s" % [bursts])
		assert_no_violations()

	func test_placed_mid_night_keeps_the_night_clock():
		## Placed on turn 2: the first burst is turn 3 of the Night, not 3 turns later.
		_queue()
		var place := func(turn: int) -> void:
			if turn == 2:
				relic = BoardSystem.deploy_relic(
					ContentRegistry.get_definition("relics", RELIC_ID), slot_behind_path(2))
		await play_turns(7, place)
		assert_eq(_burst_turns(), [3, 6] as Array[int], "bursts: %s" % [bursts])
		assert_no_violations()

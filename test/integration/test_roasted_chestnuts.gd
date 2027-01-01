# test/integration/test_roasted_chestnuts.gd
extends "res://test/helpers/test_base.gd"

## Roasted Chestnuts (Neutral Common Stocked Food stall): Fee 1 · Fulfillment 0 · Stock 2 ·
## Restock 2. "Serve: the guest gains 1 / 2 / 3 Snacking." (roasted_chestnuts_apply_snacking:
## on_serve, apply_status snacking "{stacks}", Beasts skipped by guest_flag_check.)
##
## Snacking (guest buff, passive, no stack max: "max_stacks": "unlimited"): "Whenever this guest's Joy is fulfilled,
## they also get +1 Food per stack." Its granted skill snacking_food_on_joy is built only
## from shared blocks: on_need_fulfilled, need_type_check joy, amount_check > 0, then ONE
## fulfill_need of Food on the guest itself whose amount is the derived "{status_stacks}"
## reference (SkillParams.STATUS_STACKS: the granting status's live stacks). The Food is a
## real fulfillment through BoardSystem.fulfill_and_notify: on_pre_fulfill (Numb -1 once,
## Refreshed x2), capped by the remaining Food, then its own Need fulfilled. Food never
## sets off Joy, so it can't loop today.

const STALL_ID: String = "roasted_chestnuts"
const STATUS_ID: String = "snacking"
const APPLY_SKILL_ID: String = "roasted_chestnuts_apply_snacking"
const GRANTED_SKILL_ID: String = "snacking_food_on_joy"
const STACKS: Array[int] = [1, 2, 3]
const CARD_TEXT: String = "Serve: the guest gains %d Snacking."
const HeroSelectScreen = preload("res://src/ui/screens/hero_select/hero_select_screen.gd")
const PlainGuest = preload("res://test/helpers/test_plain_guest.gd")


class TestRoastedChestnutsData:
	extends "res://test/helpers/test_base.gd"

	var _saved_run

	func before_each():
		super.before_each()
		_saved_run = GameManager.current_run

	func after_each():
		GameManager.current_run = _saved_run
		super.after_each()

	func _def() -> StallDefinition:
		return ContentRegistry.get_definition("stalls", STALL_ID) as StallDefinition

	func test_tier_stats():
		var def := _def()
		assert_not_null(def, "roasted_chestnuts is loaded")
		assert_eq(def.card_type, "stall")
		assert_eq(def.hero_id, "", "Neutral")
		assert_eq(def.rarity, "common")
		assert_eq(def.get_price(), BaseDefinition.RARITY_PRICES["common"], "Common price")
		assert_true(def.shopable)
		assert_eq(def.operation_model, "product", "Stocked")
		assert_eq(def.need_type, "food")
		assert_eq(def.tiers.size(), 3)
		for i in 3:
			var tier: StallTierData = def.tiers[i]
			assert_eq(tier.tier, i + 1)
			assert_eq(tier.cost_to_guest, 1, "T%d Fee 1" % (i + 1))
			assert_eq(tier.fulfillment, 0, "T%d serves no Food itself" % (i + 1))
			assert_eq(tier.restock_amount, 2, "T%d Stock 2" % (i + 1))
			assert_eq(tier.restock_duration, 2, "T%d Restock 2" % (i + 1))
			assert_eq(tier.skill_data.map(func(e: Dictionary) -> String: return e.skill_id), [APPLY_SKILL_ID])
			assert_eq(int(tier.skill_data[0].parameters.get("stacks")), STACKS[i], "T%d stacks" % (i + 1))

	func test_card_text():
		var def := _def()
		assert_eq(def.get_display_name(), "Roasted Chestnuts")
		for i in 3:
			assert_eq(def.get_tier_description(def.tiers[i]), CARD_TEXT % STACKS[i])
		assert_eq(def.get_description(), CARD_TEXT % 1, "the printed tier")

	func test_snacking_status_definition():
		var def := ContentRegistry.get_definition("status_effects", STATUS_ID) as StatusEffectDefinition
		assert_not_null(def, "snacking is loaded")
		assert_eq(def.get_display_name(), "Snacking")
		assert_eq(tr(def.description_key),
			"Whenever this guest's Joy is fulfilled, they also get +1 Food per stack.")
		assert_eq(def.effect_type, "buff")
		assert_eq(def.stack_type, "passive", "never expires during the Night, never spent")
		assert_false(def.has_stack_limit(), "stacks with no max (\"max_stacks\": \"unlimited\")")
		assert_eq(def.applicable_to, ["guest"] as Array[String])
		assert_eq(def.granted_skills.map(func(e: Dictionary) -> String: return e.skill_id), [GRANTED_SKILL_ID])

	func test_granted_skill_is_built_from_shared_blocks():
		var skill := ContentRegistry.get_definition("skills", GRANTED_SKILL_ID) as SkillDefinition
		assert_eq(skill.trigger_type, SkillTriggers.ON_NEED_FULFILLED)
		assert_eq(skill.conditions.size(), 2)
		assert_eq(skill.conditions[0], {"type": "need_type_check", "need_type": "joy"})
		assert_eq(skill.conditions[1].get("type"), "amount_check")
		assert_eq(skill.conditions[1].get("comparison"), "greater_than")
		assert_eq(int(skill.conditions[1].get("value")), 0, "only Joy fulfillments above 0")
		assert_eq(skill.effects, [
			{"type": "fulfill_need", "target": "self", "need_type": "food",
				"amount": "{%s}" % SkillParams.STATUS_STACKS},
		] as Array[Dictionary], "one Food fulfillment of the live stacks")

	func test_in_both_heroes_common_stall_pools():
		for hero_id: String in ["hustler", "tamer"]:
			GameManager.current_run = GameManager.RunState.new(
				ContentRegistry.get_definition("runs", "standard_run"),
				ContentRegistry.get_definition("heroes", hero_id))
			GameManager.current_run.deck = []
			var shop := ShopSystem.new()
			shop.setup(hero_id)
			var stall_ids: Array = shop._stall_pool.map(func(d: CardDefinition) -> String: return d.id)
			assert_has(stall_ids, STALL_ID, "%s stall pool" % hero_id)
			assert_does_not_have(ShopSystem.get_hero_cards(hero_id).map(
				func(d: CardDefinition) -> String: return d.id), STALL_ID, "not a %s card" % hero_id)
			assert_does_not_have(HeroSelectScreen.hero_card_names(hero_id), "Roasted Chestnuts")


class TestStatusStacksReference:
	## The generic derived parameter: a status's granted skill reads "{status_stacks}" as
	## the granting status's live stacks on its owner.
	extends "res://test/helpers/test_base.gd"

	func _granted_skill(guest: GuestInstance) -> SkillInstance:
		for skill: SkillInstance in guest.skill_instances:
			if skill.granted_by_status_id == STATUS_ID:
				return skill
		return null

	func test_reads_the_live_stacks():
		var guest := create_guest("pilgrim")
		register_guest(guest, Vector2i(2, 0))
		BoardSystem.inflict_status(guest, STATUS_ID, 2)
		var skill := _granted_skill(guest)
		assert_not_null(skill, "Snacking grants its skill")
		assert_eq(skill.get_parameter(SkillParams.STATUS_STACKS), 2)
		BoardSystem.inflict_status(guest, STATUS_ID, 3)
		assert_eq(guest.get_status(STATUS_ID).stacks, 5, "a repeat application adds stacks")
		assert_eq(skill.get_parameter(SkillParams.STATUS_STACKS), 5, "read live")
		BoardSystem.revoke_status(guest, STATUS_ID)
		assert_eq(skill.get_granting_status_stacks(), 0, "0 once the status is gone")

	func test_stacks_beyond_99():
		## No cap: a fresh application and repeat visits both keep every stack.
		var guest := create_guest("pilgrim")
		register_guest(guest, Vector2i(2, 0))
		BoardSystem.inflict_status(guest, STATUS_ID, 120)
		assert_eq(guest.get_status(STATUS_ID).stacks, 120, "a fresh application is not capped")
		for i in 3:
			BoardSystem.inflict_status(guest, STATUS_ID, 30)
		assert_eq(guest.get_status(STATUS_ID).stacks, 210, "repeat applications are not capped")
		assert_eq(_granted_skill(guest).get_parameter(SkillParams.STATUS_STACKS), 210)

	func test_unresolved_for_a_skill_no_status_granted():
		var stall := create_stall(STALL_ID)
		var skill: SkillInstance = stall.skill_instances[0]
		assert_null(skill.get_parameter(SkillParams.STATUS_STACKS))
		assert_eq(skill.get_granting_status_stacks(), 0)


class TestSnackingFulfillment:
	## Joy fulfillments through the shared path, on a guest with Snacking.
	extends "res://test/helpers/test_base.gd"

	var events: Array = []  # [guest, need_type, amount, source]

	func before_each():
		super.before_each()
		events.clear()
		EventBus.guest_need_fulfilled.connect(_record)

	func after_each():
		EventBus.guest_need_fulfilled.disconnect(_record)
		super.after_each()

	func _record(guest, need_type, amount, source = null) -> void:
		events.append([guest, need_type, amount, source])

	func _snacker(stacks: int, needs: Dictionary = {"food": 9, "joy": 9}, pos := Vector2i(2, 0)) -> GuestInstance:
		var guest := create_guest("pilgrim")
		guest.current_needs = needs.duplicate()
		guest.initial_needs = needs.duplicate()
		register_guest(guest, pos)
		if stacks > 0:
			BoardSystem.inflict_status(guest, STATUS_ID, stacks)
		return guest

	func _food_events(guest: GuestInstance) -> Array:
		## Every Food fulfillment of the guest (here only Snacking's, unless a test fulfills Food).
		return events.filter(func(e: Array) -> bool: return e[0] == guest and e[1] == "food") \
			.map(func(e: Array) -> int: return e[2])

	func _joy(guest: GuestInstance, amount: int) -> int:
		return BoardSystem.fulfill_and_notify(guest, "joy", amount, null)

	func test_joy_gives_food_equal_to_stacks(stacks = use_parameters([1, 2, 3])):
		var guest := _snacker(stacks)
		assert_eq(_joy(guest, 1), 1)
		assert_eq(guest.get_remaining_need("joy"), 8)
		assert_eq(guest.get_remaining_need("food"), 9 - stacks)
		assert_eq(_food_events(guest), [stacks], "one Food fulfillment of %d, not %d of 1" % [stacks, stacks])

	func test_every_joy_fulfillment_fires():
		var guest := _snacker(2)
		for i in 3:
			_joy(guest, 1)
		assert_eq(_food_events(guest), [2, 2, 2])
		assert_eq(guest.get_remaining_need("food"), 3)

	func test_no_snacking_no_food():
		var guest := _snacker(0)
		_joy(guest, 1)
		assert_eq(guest.get_remaining_need("food"), 9)
		assert_eq(_food_events(guest), [])

	func test_food_fulfillment_does_not_fire_it():
		var guest := _snacker(2)
		BoardSystem.fulfill_and_notify(guest, "food", 1, null)
		assert_eq(guest.get_remaining_need("food"), 8, "only the 1 Food itself")
		assert_eq(guest.get_remaining_need("joy"), 9)
		assert_eq(_food_events(guest), [1], "the plain Food event, nothing added")

	func test_spooked_zero_joy_does_not_fire():
		var guest := _snacker(2)
		BoardSystem.inflict_status(guest, "spooked", 1)
		assert_eq(_joy(guest, 1), 0, "Spooked lowers 1 Joy to 0")
		assert_eq(guest.get_remaining_need("food"), 9, "0 Joy is not a Joy fulfillment")
		assert_eq(_food_events(guest), [])

	func test_zero_amount_context_is_rejected_by_the_condition():
		## The amount_check > 0 guard on its own: an on_need_fulfilled of 0 Joy does nothing.
		var guest := _snacker(2)
		var context := TriggerContext.create("on_need_fulfilled").with_guest(guest) \
			.with_need_type("joy").with_amount(0)
		fire_for("on_need_fulfilled", context, [guest])
		assert_eq(guest.get_remaining_need("food"), 9)

	func test_numb_cancels_one_stack():
		var guest := _snacker(1)
		BoardSystem.inflict_status(guest, "numb", 2)
		_joy(guest, 1)
		assert_eq(guest.get_remaining_need("food"), 9, "1 Snacking - 1 Numb = no Food")
		assert_eq(guest.get_status("numb").stacks, 1, "Numb spends 1 on the one Food fulfillment")
		assert_eq(_food_events(guest), [])

	func test_numb_applies_once_per_joy_fulfillment():
		var guest := _snacker(3)
		BoardSystem.inflict_status(guest, "numb", 4)
		_joy(guest, 1)
		assert_eq(guest.get_remaining_need("food"), 7, "3 Snacking - 1 Numb = 2 Food")
		assert_eq(guest.get_status("numb").stacks, 3, "one Food fulfillment spends one Numb")
		assert_eq(_food_events(guest), [2])

	func test_refreshed_doubles_the_food():
		var guest := _snacker(2)
		BoardSystem.inflict_status(guest, "refreshed", 1)
		assert_eq(_joy(guest, 1), 2, "Refreshed doubles the Joy")
		assert_eq(guest.get_remaining_need("food"), 5, "and the 2 Food becomes 4")
		assert_eq(_food_events(guest), [4])

	func test_capped_by_the_remaining_food():
		## Like any fulfillment, the excess is wasted: Food 1 is met by 3 Snacking, and once
		## Food is met later Joy adds nothing (GuestInstance.fulfill_need).
		var guest := _snacker(3, {"food": 1, "joy": 5})
		_joy(guest, 1)
		assert_true(guest.get_remaining_need("food") <= 0, "Food met")
		assert_eq(_food_events(guest).size(), 1)
		_joy(guest, 1)
		assert_eq(guest.get_remaining_need("joy"), 3)
		assert_eq(_food_events(guest).size(), 1, "no Food left to fulfill: nothing more")

	func test_no_food_need_does_nothing():
		var guest := _snacker(2, {"food": 0, "joy": 5})
		assert_eq(_joy(guest, 1), 1)
		assert_eq(guest.get_remaining_need("food"), 0)
		assert_eq(_food_events(guest), [])

	func test_each_fireworks_hit_gives_food():
		## Area Joy: every Fireworks burst is a Joy fulfillment of its own.
		register_relic(create_relic("fireworks"), Vector2i(3, 1))
		var guest := _snacker(2, {"food": 9, "joy": 9}, Vector2i(3, 0))
		var saved_turn := TurnSystem.current_turn
		for turn: int in [3, 6]:
			TurnSystem.current_turn = turn
			fire("on_turn_end", TriggerContext.create("on_turn_end").with_amount(turn))
		TurnSystem.current_turn = saved_turn
		assert_eq(guest.get_remaining_need("joy"), 7, "two bursts of 1 Joy")
		assert_eq(_food_events(guest), [2, 2], "each burst: Food = stacks")
		assert_eq(guest.get_remaining_need("food"), 5)

	func test_beasts_cannot_gain_snacking():
		var stall := create_stall(STALL_ID)
		register_stall(stall, Vector2i(1, 1))
		var beast := create_guest("kappa")
		register_guest(beast, Vector2i(1, 0))
		var guest := create_guest("pilgrim")
		register_guest(guest, Vector2i(1, 0))
		for target: GuestInstance in [beast, guest]:
			var context := TriggerContext.create("on_serve").with_guest(target).with_stall(stall) \
				.with_source(stall).with_target(target)
			fire_for("on_serve", context, [target, stall])
		assert_false(beast.has_status(STATUS_ID), "a Beast is skipped")
		assert_true(guest.has_status(STATUS_ID), "a guest gains it on the same serve")


class TestRoastedChestnutsTurns:
	## Through the real TurnSystem on the Act 1 street (1 lane). A guest spawns at route
	## index 0 and walks 1 tile a turn, so it enters the stall behind index 1 on turn 2.
	extends "res://test/helpers/turn_test_base.gd"

	var spawn_needs: Array = []  # per spawned guest: needs to set on arrival
	var events: Array = []  # [guest, need_type, amount, source]
	var serves: Array = []  # [guest, coins after, stock after, food after, snacking stacks]
	var chestnuts: Array[StallInstance] = []

	func before_each():
		super.before_each()
		PlainGuest.register()
		spawn_needs.clear()
		events.clear()
		serves.clear()
		chestnuts.clear()
		EventBus.guest_spawned.connect(_on_spawned)
		EventBus.guest_need_fulfilled.connect(_on_need_fulfilled)
		EventBus.guest_served.connect(_on_served)

	func after_each():
		PlainGuest.unregister()
		EventBus.guest_spawned.disconnect(_on_spawned)
		EventBus.guest_need_fulfilled.disconnect(_on_need_fulfilled)
		EventBus.guest_served.disconnect(_on_served)
		await super.after_each()

	func _on_spawned(guest) -> void:
		if spawn_needs.is_empty():
			return
		var needs: Dictionary = spawn_needs.pop_front()
		guest.current_needs = needs.duplicate()
		guest.initial_needs = needs.duplicate()

	func _on_need_fulfilled(guest, need_type, amount, source = null) -> void:
		events.append([guest, need_type, amount, source])

	func _on_served(guest, stall) -> void:
		# Connected after TriggerSystem, so the Serve: skill has applied Snacking.
		if stall in chestnuts:
			var status = guest.get_status(STATUS_ID)
			serves.append([guest, guest.current_money, stall.current_stock,
				guest.get_remaining_need("food"), status.stacks if status else 0])

	func _place_chestnuts(path_index: int, tier: int = 1) -> StallInstance:
		var stall: StallInstance = null
		for i in tier:
			stall = await place_stall(STALL_ID, slot_behind_path(path_index))
		assert_eq(stall.current_tier, tier)
		chestnuts.append(stall)
		return stall

	func _events_from(source) -> Array:
		return events.filter(func(e: Array) -> bool: return e[3] == source)

	func test_serves_no_food_and_grants_stacks(tier = use_parameters([1, 2, 3])):
		setup_custom_queue([PlainGuest.ID])
		var stall := await _place_chestnuts(1, tier)
		await play_turns(3)
		assert_eq(serves.size(), 1, "one serve: %s" % [serves])
		var serve: Array = serves[0]
		assert_eq(serve[1], 4, "Fee 1 (5 -> 4)")
		assert_eq(serve[2], 1, "Stock 2 -> 1")
		assert_eq(serve[3], base_need(PlainGuest.ID, "food"), "serves 0 Food: the guest's Food is untouched")
		assert_eq(serve[4], STACKS[tier - 1], "T%d grants %d Snacking" % [tier, STACKS[tier - 1]])
		assert_eq(_events_from(stall), [], "no Need fulfilled from the stall itself")
		assert_no_violations()

	func test_a_second_visit_adds_stacks():
		setup_custom_queue([PlainGuest.ID])
		await _place_chestnuts(1, 2)
		await _place_chestnuts(2, 1)
		await play_turns(4)
		assert_eq(serves.map(func(s: Array) -> int: return s[4]), [2, 3], "2, then +1 on the next visit")
		assert_no_violations()

	func test_stock_runs_out_and_the_third_guest_walks_past():
		## Three guests one turn apart: Stock 2 empties on turn 3; the third reaches it on
		## turn 4 while it restocks (start of turn 5) and gets no Snacking.
		setup_custom_queue([PlainGuest.ID, PlainGuest.ID, PlainGuest.ID])
		await _place_chestnuts(1)
		await play_turns(5)
		assert_eq(serves.map(func(s: Array) -> int: return s[2]), [1, 0], "1 Stock per serve")
		var snackers := BoardSystem.active_guests.filter(func(g: GuestInstance) -> bool:
			return not g.is_mythical_beast() and g.has_status(STATUS_ID))
		assert_eq(snackers.size(), 2, "the third guest walked past an empty stall")
		assert_no_violations()

	func test_each_hit_of_a_multi_hit_joy_stall_gives_food():
		## Stone Stacking (Joy 2) given a 3-hit course (the generic multi_hit_serve that Sushi
		## uses): each hit is its own Joy fulfillment, so each one adds Food = stacks.
		spawn_needs = [{"food": 9, "joy": 9}]
		setup_custom_queue([PlainGuest.ID])
		await _place_chestnuts(1, 2)
		var stones := await place_stall("stone_stacking", slot_behind_path(2))
		var course := SkillInstance.new(ContentRegistry.get_definition("skills", "sushi_course"), stones)
		course.parameter_overrides["pieces"] = 3
		stones.skill_instances.append(course)
		TriggerSystem.register_skill(course)
		await run_level()
		var guest: GuestInstance = serves[0][0] if not serves.is_empty() else null
		assert_not_null(guest)
		var joy: Array = _events_from(stones).map(func(e: Array) -> int: return e[2])
		assert_eq(joy, [2, 2, 2], "three Joy hits of 2")
		var snack: Array = _events_from(guest).filter(func(e: Array) -> bool: return e[1] == "food") \
			.map(func(e: Array) -> int: return e[2])
		assert_eq(snack, [2, 2, 2], "each Joy hit adds 2 Food (2 Snacking)")
		assert_no_violations()

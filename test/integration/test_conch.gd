# test/integration/test_conch.gd
extends "res://test/helpers/test_base.gd"

## Conch (Neutral Rare relic): "All areas reach +1 tile." (Pern Jie,
## 2026-12-30). One passive skill, conch_area_range, built from a generic block (no
## engine code names the relic):
##   - trigger "passive": never fires; on while registered with TriggerSystem, i.e.
##     while its owner is on the street (a placed relic). A relic in hand or deck does
##     nothing
##   - effect area_range_bonus, amount "{range_bonus}" = 1: AreaOfEffect.get_range_bonus
##     sums it over every active passive skill and AreaOfEffect.get_range adds it to
##     every area and aura, guest-side areas included (Cat, Dancer). Each copy counts
##   - AuraSystem recalculates every aura on EventBus.passive_skills_changed (placed,
##     unregistered, every Night's teardown and restore)
##   - card text is live: every area range parameter (SkillDefinition.
##     get_area_range_parameters) shows the widened reach ("within 2 tiles")
##
## Relics are unique (also pinned here): RunState.can_gain_card / ShopSystem never offer
## a relic the run already owns, in the deck (any location) or placed on the street.

const RELIC_ID: String = "conch"
const SKILL_ID: String = "conch_area_range"
const TEXT: String = "All areas reach +1 tile."
const HeroSelectScreen = preload("res://src/ui/screens/hero_select/hero_select_screen.gd")


## Shared helpers for the classes below (inner classes cannot see outer functions).
class ConchBase:
	extends "res://test/helpers/test_base.gd"

	var aura_system: AuraSystem

	func before_each():
		super.before_each()
		aura_system = AuraSystem.new()
		add_child(aura_system)
		aura_system.set_board_system(BoardSystem)
		aura_system.set_status_effect_system(status_effect_system)
		BoardSystem.set_aura_system(aura_system)

	func after_each():
		BoardSystem.set_aura_system(null)
		if aura_system:
			aura_system.clear_all()
			remove_child(aura_system)
			aura_system.free()
			aura_system = null
		super.after_each()

	func place_conch(pos: Vector2i) -> RelicInstance:
		var conch := create_relic(RELIC_ID)
		register_relic(conch, pos)
		return conch

	func remove_relic(relic: RelicInstance) -> void:
		## The generic "goes off" path: its skills leave the registry.
		TriggerSystem.unregister_entity_skills(relic)
		BoardSystem.relics.erase(relic.board_position)

	func place_stall(stall_id: String, pos: Vector2i) -> StallInstance:
		var stall := create_stall(stall_id)
		register_stall(stall, pos)
		EventBus.stall_placed.emit(stall, null)
		return stall

	func guest_at(guest_id: String, pos: Vector2i) -> GuestInstance:
		var guest := create_guest(guest_id)
		register_guest(guest, pos)
		return guest

	func guests_on(cells: Array[Vector2i], guest_id: String = "playful_child") -> Dictionary:
		var guests := {}
		for pos in cells:
			guests[pos] = guest_at(guest_id, pos)
		return guests

	func cells_where(guests: Dictionary, hit: Callable) -> Array[Vector2i]:
		var cells: Array[Vector2i] = []
		for pos: Vector2i in guests:
			if hit.call(guests[pos]):
				cells.append(pos)
		cells.sort()
		return cells

	func row(xs: Array, y: int) -> Array[Vector2i]:
		var result: Array[Vector2i] = []
		for x in xs:
			result.append(Vector2i(x, y))
		return result

	func burst_fireworks() -> void:
		TurnSystem.current_turn = 3
		fire("on_turn_end", TriggerContext.create("on_turn_end").with_amount(3))

	func ascend(guest: GuestInstance) -> void:
		fire_for("on_ascend", TriggerContext.create("on_ascend").with_guest(guest).with_source(guest), [guest])

	func smelly_slots(stalls: Array) -> Array[Vector2i]:
		var cells: Array[Vector2i] = []
		for stall: StallInstance in stalls:
			if stall.has_status("smelly"):
				cells.append(stall.board_position)
		cells.sort()
		return cells


class TestConchData:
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
		assert_not_null(def, "conch is loaded")
		assert_eq(def.card_type, "relic")
		assert_eq(def.hero_id, "", "Neutral, like Gourd and Money Toad")
		assert_eq(def.rarity, "rare")
		assert_eq(def.get_price(), BaseDefinition.RARITY_PRICES["rare"], "Rare price")
		assert_true(def.shopable)
		assert_true(def.is_unique(), "relics are unique")
		assert_eq(def.get_display_name(), "Conch")
		assert_eq(def.skill_data.map(func(e: Dictionary) -> String: return e.skill_id), [SKILL_ID])

	func test_card_text():
		assert_eq(_def().get_description(), TEXT)

	func test_card_text_follows_the_parameter():
		var skill := ContentRegistry.get_definition("skills", SKILL_ID) as SkillDefinition
		assert_eq(skill.format_description({"range_bonus": 2}), "All areas reach +2 tiles.")
		assert_eq(skill.get_area_range_parameters(), [] as Array[String], "the bonus is not itself a reach")

	func test_skill_is_a_generic_passive_bonus():
		var skill := ContentRegistry.get_definition("skills", SKILL_ID) as SkillDefinition
		assert_eq(skill.trigger_type, SkillTriggers.PASSIVE, "passive: on while placed, never fires")
		assert_eq(skill.owner_types, ["relic"] as Array[String])
		assert_false(skill.global)
		assert_eq(int(skill.get_parameter_default("range_bonus")), 1)
		assert_eq(skill.conditions, [] as Array[Dictionary])
		assert_eq(skill.effects, [{"type": AreaRangeBonusEffect.TYPE, "amount": "{range_bonus}"}] as Array[Dictionary])
		assert_true(SkillEffectFactory.create(skill.effects[0]) is AreaRangeBonusEffect, "factory builds it")

	func test_in_both_heroes_rare_relic_pools():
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
			assert_has(rare_relics, RELIC_ID, "%s Rare relic pool" % hero_id)
			var other_ids: Array = (shop._stall_pool + shop._spell_pool).map(
				func(d: CardDefinition) -> String: return d.id)
			assert_does_not_have(other_ids, RELIC_ID, "only in the relic pool")

	func test_not_listed_as_a_hero_card():
		for hero_id: String in ["hustler", "tamer"]:
			var ids: Array = ShopSystem.get_hero_cards(hero_id).map(func(d: CardDefinition) -> String: return d.id)
			assert_does_not_have(ids, RELIC_ID, "Neutral: not one of %s's own cards" % hero_id)
			assert_does_not_have(HeroSelectScreen.hero_card_names(hero_id), "Conch")


class TestRangeBonus:
	## Where the bonus comes from: active passive skills only.
	extends ConchBase

	func test_no_bonus_without_a_conch():
		assert_eq(AreaOfEffect.get_range_bonus(), 0)
		assert_eq(AreaOfEffect.get_range(1, null), 1)
		assert_eq(AreaOfEffect.get_range(2, null), 2)

	func test_a_placed_conch_adds_1_to_every_reach():
		place_conch(Vector2i(6, 1))
		assert_eq(AreaOfEffect.get_range_bonus(), 1)
		assert_eq(AreaOfEffect.get_range(1, null), 2)
		assert_eq(AreaOfEffect.get_range(0, null), 1)

	func test_a_conch_in_hand_or_deck_does_nothing():
		var card := CardInstance.new(ContentRegistry.get_card_definition(RELIC_ID))
		card.location = CardInstance.Location.HAND
		deck_system.hand.append(card)
		deck_system.draw_pile.append(CardInstance.new(ContentRegistry.get_card_definition(RELIC_ID)))
		assert_eq(AreaOfEffect.get_range_bonus(), 0, "relics act only once placed")

	func test_removing_it_takes_the_bonus_away():
		var conch := place_conch(Vector2i(6, 1))
		remove_relic(conch)
		assert_eq(AreaOfEffect.get_range_bonus(), 0)

	func test_an_unregistration_mid_trigger_takes_effect_at_once():
		## TriggerSystem defers the registry erase while a trigger runs; the bonus must
		## drop immediately anyway (the skill counts as gone).
		var conch := place_conch(Vector2i(6, 1))
		TriggerSystem._trigger_depth += 1
		TriggerSystem.unregister_entity_skills(conch)
		assert_eq(AreaOfEffect.get_range_bonus(), 0, "pending unregistration counts as off")
		TriggerSystem._finish_trigger_call()
		assert_eq(AreaOfEffect.get_range_bonus(), 0)

	func test_the_amount_follows_the_parameter():
		var conch := place_conch(Vector2i(6, 1))
		conch.skill_instances[0].parameter_overrides["range_bonus"] = 2
		assert_eq(AreaOfEffect.get_range(1, null), 3)

	func test_passive_changes_are_announced():
		var count := [0]
		var on_changed := func() -> void: count[0] += 1
		EventBus.passive_skills_changed.connect(on_changed)
		var conch := place_conch(Vector2i(6, 1))
		TriggerSystem.register_entity_skills(conch)  # already on: no second announcement
		remove_relic(conch)
		TriggerSystem.unregister_entity_skills(conch)  # already off
		register_stall(create_stall("barley_tea"), Vector2i(1, 1))  # not passive
		EventBus.passive_skills_changed.disconnect(on_changed)
		assert_eq(count[0], 2, "on once, off once")

	func test_two_conches_add_2_with_no_errors():
		place_conch(Vector2i(1, 1))
		place_conch(Vector2i(6, 1))
		assert_eq(AreaOfEffect.get_range_bonus(), 2, "each copy applies its own bonus")
		assert_eq(AreaOfEffect.get_range(1, null), 3, "radius 3")
		assert_eq(BoardSystem.get_all_relics().size(), 2, "both stay on the street")
		assert_engine_error_count(0)
		assert_push_error_count(0)


class TestAreaEffects:
	## Fireworks and Festival Drum at slot (3, 1) of the Act 1 street (1 lane): radius 1
	## is walkway tiles (2..4, 0); with Conch, radius 2 is (1..5, 0).
	extends ConchBase

	const SOURCE_SLOT := Vector2i(3, 1)

	var _saved_turn: int

	func before_each():
		super.before_each()
		_saved_turn = TurnSystem.current_turn

	func after_each():
		TurnSystem.current_turn = _saved_turn
		super.after_each()

	func _walkway() -> Array[Vector2i]:
		return row([0, 1, 2, 3, 4, 5, 6, 7], 0)

	func _joy_hit(guest: GuestInstance) -> bool:
		return guest.get_remaining_need("joy") < 3

	func test_fireworks_hits_3_walkway_tiles_without_conch():
		register_relic(create_relic("fireworks"), SOURCE_SLOT)
		var guests := guests_on(_walkway())
		burst_fireworks()
		assert_eq(cells_where(guests, _joy_hit), row([2, 3, 4], 0))

	func test_fireworks_hits_5_walkway_tiles_with_conch():
		register_relic(create_relic("fireworks"), SOURCE_SLOT)
		place_conch(Vector2i(6, 1))
		var guests := guests_on(_walkway())
		burst_fireworks()
		assert_eq(cells_where(guests, _joy_hit), row([1, 2, 3, 4, 5], 0), "radius 2")

	func test_festival_drum_hits_5_walkway_tiles_with_conch():
		var drum := create_stall("festival_drum")
		register_stall(drum, SOURCE_SLOT)
		place_conch(Vector2i(6, 1))
		var served := guest_at("hungry_traveler", Vector2i(3, 0))
		var guests := guests_on(_walkway(), "hungry_traveler")
		var base: int = (ContentRegistry.get_definition("guests", "hungry_traveler") as GuestDefinition).base_money
		var context := TriggerContext.create("on_serve") \
			.with_guest(served).with_stall(drum).with_source(drum).with_target(served)
		fire_for("on_serve", context, [served, drum])
		assert_eq(cells_where(guests, func(g: GuestInstance) -> bool: return g.current_money > base),
			row([1, 2, 3, 4, 5], 0), "radius 2, every other guest on those tiles")
		assert_eq(served.current_money, base, "the served guest is still excluded")

	func test_two_conches_reach_radius_3():
		register_relic(create_relic("fireworks"), SOURCE_SLOT)
		place_conch(Vector2i(1, 1))
		place_conch(Vector2i(6, 1))
		var guests := guests_on(_walkway())
		burst_fireworks()
		assert_eq(cells_where(guests, _joy_hit), row([0, 1, 2, 3, 4, 5, 6], 0),
			"radius 3: (0..6, 0); the exit (7, 0) is 4 away")
		assert_engine_error_count(0)
		assert_push_error_count(0)

	func test_cat_widens():
		place_conch(Vector2i(6, 1))
		var cat := guest_at("cat", Vector2i(3, 0))
		var guests := guests_on(row([0, 1, 2, 4, 5, 6], 0))
		ascend(cat)
		assert_eq(cells_where(guests, _joy_hit), row([1, 2, 4, 5], 0), "guest-side area: radius 2 around the Cat")

	func test_dancer_widens():
		place_conch(Vector2i(6, 1))
		var dancer := guest_at("dancer", Vector2i(3, 0))
		var guests := guests_on(row([0, 1, 2, 4, 5, 6], 0), "hungry_traveler")
		ascend(dancer)
		assert_eq(cells_where(guests, func(g: GuestInstance) -> bool: return g.has_status("bewitched")),
			row([1, 2, 4, 5], 0), "radius 2 around the Dancer")


class TestAuras:
	## Smelly Tofu and Moon Terrace at slot (3, 1) of the Act 1 street: radius 1 reaches
	## the stalls in (2, 1) and (4, 1); with Conch, 2 stalls on each side.
	extends ConchBase

	const AURA_SLOT := Vector2i(3, 1)

	func _neighbours() -> Array:
		var stalls: Array = []
		for x in [1, 2, 4, 5]:
			stalls.append(place_stall("barley_tea", Vector2i(x, 1)))
		return stalls

	func test_smelly_tofu_reaches_2_stalls_on_each_side():
		place_conch(Vector2i(6, 1))
		place_stall("smelly_tofu", AURA_SLOT)
		var stalls: Array = []
		for x in [1, 2, 4, 5]:
			stalls.append(place_stall("barley_tea", Vector2i(x, 1)))
		assert_eq(smelly_slots(stalls), row([1, 2, 4, 5], 1))

	func test_moon_terrace_reaches_2_stalls_on_each_side_at_midnight():
		place_conch(Vector2i(6, 1))
		place_stall("moon_terrace", AURA_SLOT)
		var stalls: Array = []
		for x in [1, 2, 4, 5]:
			stalls.append(place_stall("barley_tea", Vector2i(x, 1)))
		EventBus.midnight_reached.emit()
		for stall: StallInstance in stalls:
			assert_true(stall.has_status("moonlit_1"), "%s is Moonlit" % stall.board_position)
			assert_eq(stall.get_fulfillment(), stall.get_current_tier_data().fulfillment + 1)

	func test_placing_conch_widens_a_standing_aura():
		place_stall("smelly_tofu", AURA_SLOT)
		var stalls := _neighbours()
		assert_eq(smelly_slots(stalls), row([2, 4], 1), "radius 1 before")
		var conch := place_conch(Vector2i(6, 1))
		assert_eq(smelly_slots(stalls), row([1, 2, 4, 5], 1), "recalculated when Conch is placed")
		assert_true(aura_system.get_aura_tiles_for(BoardSystem.get_stall_at(AURA_SLOT)).has(Vector2i(1, 0)),
			"the overlay shows the wider area")
		remove_relic(conch)
		assert_eq(smelly_slots(stalls), row([2, 4], 1), "and narrowed again when it goes")
		assert_false(aura_system.get_all_aura_tiles().has(Vector2i(1, 0)))

	func test_placing_conch_through_deploy_relic():
		## The real placement path (relic_placed) recalculates once more; same result.
		place_stall("smelly_tofu", AURA_SLOT)
		var left := place_stall("barley_tea", Vector2i(1, 1))
		BoardSystem.deploy_relic(ContentRegistry.get_definition("relics", RELIC_ID), Vector2i(6, 1))
		assert_true(left.has_status("smelly"))
		assert_eq(left.status_effects.size(), 1, "one Smelly, not stacked by the recalculations")

	func test_a_midnight_aura_waits_for_midnight_even_with_conch():
		place_stall("moon_terrace", AURA_SLOT)
		var far := place_stall("barley_tea", Vector2i(1, 1))
		place_conch(Vector2i(6, 1))
		assert_false(far.has_status("moonlit_1"), "still dormant before Midnight")
		assert_true(aura_system.get_all_aura_tiles().is_empty())
		EventBus.midnight_reached.emit()
		assert_true(far.has_status("moonlit_1"))

	func test_two_conches_reach_3_stalls_on_each_side():
		place_conch(Vector2i(1, 1))
		place_conch(Vector2i(2, 1))
		var tofu := place_stall("smelly_tofu", Vector2i(6, 1))
		var far := place_stall("barley_tea", Vector2i(3, 1))
		assert_eq(AuraSystem.get_aura_range(tofu.skill_instances[0]), 3)
		assert_true(far.has_status("smelly"))
		assert_engine_error_count(0)
		assert_push_error_count(0)


class TestLanes:
	## Radius 2 on a 3-lane street, all open. Lane 1 walkway y = 0, slots y = 1; Lane 2
	## walkway y = 2, slots y = 3; Lane 3 walkway y = 4, slots y = 5.
	extends ConchBase

	func _setup_default_board() -> void:
		BoardSystem.board = Board.create(BoardDefinition.create(3), 3)

	func test_an_aura_reaches_the_next_lanes_stalls():
		var tofu_slot := Vector2i(3, 1)
		place_stall("smelly_tofu", tofu_slot)
		var lane_2: Array = []
		for x in [1, 2, 3, 4, 5, 6]:
			lane_2.append(place_stall("barley_tea", Vector2i(x, 3)))
		var lane_3 := place_stall("barley_tea", Vector2i(3, 5))
		assert_eq(smelly_slots(lane_2), [] as Array[Vector2i], "radius 1: stall rows are 2 apart")
		place_conch(Vector2i(6, 1))
		assert_eq(smelly_slots(lane_2), row([1, 2, 3, 4, 5], 3), "radius 2 reaches Lane 2's stalls")
		assert_false(lane_3.has_status("smelly"), "Lane 3's stalls are 4 rows away")

	func test_a_guest_area_reaches_the_walkway_behind():
		var cat := guest_at("cat", Vector2i(3, 0))
		var behind := guests_on(row([1, 2, 3, 4, 5], 2))
		var lane_3 := guest_at("playful_child", Vector2i(3, 4))
		place_conch(Vector2i(6, 5))
		ascend(cat)
		assert_eq(cells_where(behind, func(g: GuestInstance) -> bool: return g.get_remaining_need("joy") < 3),
			row([1, 2, 3, 4, 5], 2), "radius 2 from (3, 0): Lane 2's walkway, 2 rows behind")
		assert_eq(lane_3.get_remaining_need("joy"), 3, "Lane 3's walkway is 4 rows away")

	func test_fireworks_reaches_two_lanes_of_walkway():
		register_relic(create_relic("fireworks"), Vector2i(3, 3))
		place_conch(Vector2i(6, 5))
		var guests := guests_on(row([1, 2, 3, 4, 5, 6], 0) + row([1, 2, 3, 4, 5, 6], 2) + row([1, 2, 3, 4, 5, 6], 4))
		var saved_turn := TurnSystem.current_turn
		burst_fireworks()
		TurnSystem.current_turn = saved_turn
		var hit := cells_where(guests, func(g: GuestInstance) -> bool: return g.get_remaining_need("joy") < 3)
		var expected: Array[Vector2i] = row([1, 2, 3, 4, 5], 2) + row([1, 2, 3, 4, 5], 4)
		expected.sort()
		assert_eq(hit, expected, "radius 2 from Lane 2's slot: Lane 2's and Lane 3's walkways; Lane 1's is 3 rows down")


class TestRelicAurasAcrossNights:
	## A relic's own aura comes back with the relic every Night (restore_relics). No relic
	## has an aura yet, so this builds one from the Smelly Tofu aura skill.
	extends ConchBase

	func test_restored_relic_reregisters_its_auras():
		var def := RelicDefinition.from_dict({
			"id": "test_aura_relic", "display_name_key": "", "card_type": "relic",
			"skills": [{"skill_id": "smelly_aura"}],
		})
		var relic := BoardSystem.deploy_relic(def, Vector2i(3, 1))
		var stall := place_stall("barley_tea", Vector2i(4, 1))
		assert_true(stall.has_status("smelly"), "Night 1")
		var board := BoardSystem.board
		BoardSystem.setup_level(null, [], board)  # next Night: clear_level, restore_relics
		assert_true(aura_system.has_aura(relic), "restored with its aura")
		var next_stall := place_stall("barley_tea", Vector2i(4, 1))
		assert_true(next_stall.has_status("smelly"), "Night 2")
		BoardSystem.relics.clear()


class TestLiveText:
	## Card text shows the reach the area really has.
	extends ConchBase

	func _text(type_name: String, id: String) -> String:
		return (ContentRegistry.get_definition(type_name, id) as BaseDefinition).get_description()

	func test_printed_text_without_a_bonus():
		assert_eq(_text("relics", "fireworks"), "Every 3 turns, fulfill 1 Joy for guests within 1 tile.")
		assert_eq(_text("stalls", "festival_drum"), "Serve: Give other guests within 1 tile +1 Coin.")
		assert_eq(_text("stalls", "smelly_tofu"), "Other stalls within 1 tile are Smelly.")
		assert_eq(_text("stalls", "moon_terrace"),
			"From Midnight on, other stalls within 1 tile are Moonlit.")
		assert_eq(_text("guests", "cat"), "When this Ascends, fulfill 1 Joy for guests within 1 tile.")
		assert_eq(_text("guests", "dancer"), "When this Ascends, apply 8 Bewitched to guests within 1 tile.")
		assert_eq(_text("relics", RELIC_ID), TEXT)
		assert_eq(_text("relics", "money_toad"), "If a guest within 1 tile is 1 Coin short of a Fee, give it 1 Coin.")

	func test_live_text_with_conch_placed():
		place_conch(Vector2i(6, 1))
		assert_eq(_text("relics", "fireworks"), "Every 3 turns, fulfill 1 Joy for guests within 2 tiles.")
		assert_eq(_text("stalls", "festival_drum"), "Serve: Give other guests within 2 tiles +1 Coin.")
		assert_eq(_text("stalls", "smelly_tofu"), "Other stalls within 2 tiles are Smelly.")
		assert_eq(_text("stalls", "moon_terrace"),
			"From Midnight on, other stalls within 2 tiles are Moonlit.")
		assert_eq(_text("guests", "cat"), "When this Ascends, fulfill 1 Joy for guests within 2 tiles.", "guest text too")
		assert_eq(_text("guests", "dancer"), "When this Ascends, apply 8 Bewitched to guests within 2 tiles.")
		assert_eq(_text("relics", "money_toad"), "If a guest within 2 tiles is 1 Coin short of a Fee, give it 1 Coin.",
			"an area condition's reach is live too")
		assert_eq(_text("relics", RELIC_ID), TEXT, "the bonus itself is not a reach")
		assert_eq(_text("relics", "gourd"), _gourd_text(), "cards with no area are unchanged")

	func test_tier_text_is_live_too():
		place_conch(Vector2i(6, 1))
		var drum := ContentRegistry.get_definition("stalls", "festival_drum") as StallDefinition
		assert_eq(drum.get_tier_description(drum.tiers[2]), "Serve: Give other guests within 2 tiles +3 Coins.")

	func test_two_conches_read_within_3_tiles():
		place_conch(Vector2i(1, 1))
		place_conch(Vector2i(6, 1))
		assert_eq(_text("relics", "fireworks"), "Every 3 turns, fulfill 1 Joy for guests within 3 tiles.")
		assert_eq(_text("stalls", "smelly_tofu"), "Other stalls within 3 tiles are Smelly.")

	func test_text_goes_back_when_conch_goes():
		var conch := place_conch(Vector2i(6, 1))
		remove_relic(conch)
		assert_eq(_text("relics", "fireworks"), "Every 3 turns, fulfill 1 Joy for guests within 1 tile.")

	func test_conch_in_hand_keeps_printed_text():
		var card := CardInstance.new(ContentRegistry.get_card_definition(RELIC_ID))
		card.location = CardInstance.Location.HAND
		deck_system.hand.append(card)
		assert_eq(_text("relics", "fireworks"), "Every 3 turns, fulfill 1 Joy for guests within 1 tile.")

	func test_hand_card_and_hover_rows_use_the_live_text():
		place_conch(Vector2i(6, 1))
		var card := CardInstance.new(ContentRegistry.get_card_definition("fireworks"))
		assert_eq(HanafudaCardAdapter.spec_for(card).text, "Every 3 turns, fulfill 1 Joy for guests within 2 tiles.")
		var tofu := CardInstance.new(ContentRegistry.get_card_definition("smelly_tofu"))
		assert_eq(HanafudaCardAdapter.spec_for(tofu).text, "Other stalls within 2 tiles are Smelly.")
		assert_eq(HanafudaCardAdapter.status_rows(tofu.definition).map(func(r: Array) -> String: return r[0]),
			["Smelly"], "status keyword rows unchanged")

	func test_area_range_parameters_come_from_the_data():
		var ids_and_params := {
			"fireworks_burst": "range", "festival_drum_area_coins": "range", "smelly_aura": "range",
			"moon_terrace_aura": "range", "cat_ascend_aoe_joy": "range", "dancer_ascend_bewitch": "range",
			"gourd_double_restock": "", SKILL_ID: "", "money_toad_top_up": "range",
		}
		for skill_id: String in ids_and_params:
			var skill := ContentRegistry.get_definition("skills", skill_id) as SkillDefinition
			assert_eq(",".join(skill.get_area_range_parameters()), ids_and_params[skill_id], skill_id)

	func test_every_area_skill_shows_its_reach_in_text():
		## Each area or aura with card text names its range, so the live reach is visible.
		for skill_id: String in ContentRegistry.skills:
			var skill := ContentRegistry.get_definition("skills", skill_id) as SkillDefinition
			if skill.description.is_empty():
				continue
			for param_name in skill.get_area_range_parameters():
				assert_true(skill.description.contains("{%s}" % param_name),
					"%s text shows {%s}" % [skill_id, param_name])
			for effect: Dictionary in skill.effects:
				if effect.get("target", "") == SkillEffect.AREA_TARGET:
					assert_true(effect.get("range") is String,
						"%s: an area's range is a parameter, so its text can show the live reach" % skill_id)
			for condition: Dictionary in skill.conditions:
				if condition.get("type", "") == GuestInAreaCondition.TYPE:
					assert_true(condition.get("range") is String,
						"%s: an area condition's range is a parameter, so its text shows the live reach" % skill_id)

	func test_every_enhancement_with_an_area_skill_shows_its_reach():
		## An enhancement's own text replaces its skills' text, so it names the reach too
		## (EnhancementDefinition.get_description fills it, Lively).
		for def in ContentRegistry.get_all_of_type("enhancements"):
			var enhancement := def as EnhancementDefinition
			for skill_id in enhancement.added_skills:
				var skill := ContentRegistry.get_definition("skills", skill_id) as SkillDefinition
				for param_name in skill.get_area_range_parameters():
					assert_true(enhancement.description.contains("{%s}" % param_name),
						"%s text shows {%s}" % [enhancement.id, param_name])

	func _gourd_text() -> String:
		var gourd := ContentRegistry.get_definition("relics", "gourd") as RelicDefinition
		return SkillDefinition.describe_entries(gourd.skill_data, 0)


class TestUniqueRelics:
	## Relics are unique: no offer source shows a relic the run already owns.
	extends "res://test/helpers/test_base.gd"

	const SAMPLE_REROLLS: int = 300

	var _saved_run

	func before_each():
		super.before_each()
		_saved_run = GameManager.current_run
		GameRng.seed_run(77)

	func after_each():
		GameManager.current_run = _saved_run
		super.after_each()

	func _start(hero_id: String) -> GameManager.RunState:
		GameManager.current_run = GameManager.RunState.new(
			ContentRegistry.get_definition("runs", "standard_run"), ContentRegistry.get_definition("heroes", hero_id))
		GameManager.current_run.deck = []
		return GameManager.current_run

	func _own(run: GameManager.RunState, card_id: String, location := CardInstance.Location.DECK) -> CardInstance:
		var card := CardInstance.new(ContentRegistry.get_card_definition(card_id))
		card.location = location
		run.deck.append(card)
		return card

	func _offered_relics(shop: ShopSystem, rerolls: int = SAMPLE_REROLLS) -> Dictionary:
		## Relic id -> times offered, across the current roll and `rerolls` rerolls.
		var seen := {}
		for i in rerolls + 1:
			for slot in shop.get_offerings().size():
				var offering: ShopOffering = shop.get_offering(slot)
				if shop.is_slot_sold(slot):
					continue
				if offering and not offering.is_enhancement() and offering.card.definition is RelicDefinition:
					var id: String = offering.card.definition.id
					seen[id] = seen.get(id, 0) + 1
			shop._reroll_count = 0
			GameManager.tokens = 100
			shop.reroll()
		return seen

	func _relic_ids(hero_id: String) -> Array[String]:
		var ids: Array[String] = []
		for def in ContentRegistry.get_all_of_type("relics"):
			var relic := def as RelicDefinition
			if relic.shopable and ShopSystem.is_in_hero_pool(relic.hero_id, hero_id):
				ids.append(relic.id)
		return ids

	func test_can_gain_card_rule():
		var run := _start("tamer")
		var conch := ContentRegistry.get_card_definition(RELIC_ID)
		var stall := ContentRegistry.get_card_definition("barley_tea")
		assert_true(run.can_gain_card(conch), "not owned yet")
		assert_true(run.can_gain_card(stall))
		assert_true(run.can_gain_card(stall), "stalls are never unique")
		_own(run, "barley_tea")
		assert_true(run.can_gain_card(stall), "owning a stall never blocks another copy")
		assert_false(ContentRegistry.get_card_definition("roof_raising").is_unique(), "spells are not unique")
		_own(run, RELIC_ID)
		assert_false(run.can_gain_card(conch), "a relic already owned")
		assert_true(run.can_gain_card(ContentRegistry.get_card_definition("gourd")), "other relics still")
		assert_false(run.can_gain_card(null))

	func test_owned_in_any_deck_location():
		for location in [CardInstance.Location.DECK, CardInstance.Location.HAND,
				CardInstance.Location.DISCARD, CardInstance.Location.PLAYED, CardInstance.Location.REMOVED]:
			var run := _start("tamer")
			_own(run, RELIC_ID, location)
			assert_true(run.owns_card(RELIC_ID), "owned while its card is %s" % location)

	func test_owned_when_placed_on_the_street():
		var run := _start("tamer")
		run.relics_on_board[Vector2i(2, 1)] = {
			"definition": ContentRegistry.get_definition("relics", RELIC_ID), "persistent_state": {}}
		assert_true(run.owns_card(RELIC_ID), "placed (relics_on_board), even with no card in the deck")
		assert_false(run.can_gain_card(ContentRegistry.get_card_definition(RELIC_ID)))

	func test_the_shop_offers_conch_when_not_owned():
		for hero_id: String in ["hustler", "tamer"]:
			_start(hero_id)
			var shop := ShopSystem.new()
			shop.setup(hero_id)
			assert_true(_offered_relics(shop).has(RELIC_ID), "%s shop offers Conch" % hero_id)

	func test_the_shop_never_offers_an_owned_relic():
		for hero_id: String in ["hustler", "tamer"]:
			for relic_id in _relic_ids(hero_id):
				var run := _start(hero_id)
				_own(run, relic_id)
				var shop := ShopSystem.new()
				shop.setup(hero_id)
				var seen := _offered_relics(shop, 60)
				assert_false(seen.has(relic_id), "%s shop offered owned %s" % [hero_id, relic_id])

	func test_the_shop_never_offers_a_placed_relic():
		var run := _start("tamer")
		run.relics_on_board[Vector2i(2, 1)] = {
			"definition": ContentRegistry.get_definition("relics", RELIC_ID), "persistent_state": {}}
		var shop := ShopSystem.new()
		shop.setup("tamer")
		assert_false(_offered_relics(shop).has(RELIC_ID))

	func test_a_bought_relic_is_not_offered_again_after_a_reroll():
		var run := _start("tamer")
		var shop := ShopSystem.new()
		shop.setup("tamer")
		var bought := ""
		for i in SAMPLE_REROLLS:
			GameManager.tokens = 100
			for slot in shop.get_offerings().size():
				var offering: ShopOffering = shop.get_offering(slot)
				if offering and not offering.is_enhancement() and offering.card.definition is RelicDefinition:
					assert_true(shop.purchase_card(slot))
					bought = offering.card.definition.id
					break
			if not bought.is_empty():
				break
			shop._reroll_count = 0
			shop.reroll()
		assert_false(bought.is_empty(), "a relic was offered and bought")
		assert_true(run.owns_card(bought))
		assert_false(_offered_relics(shop, 100).has(bought), "%s never offered again" % bought)

	func test_a_relic_removed_from_the_deck_can_be_offered_again():
		var run := _start("tamer")
		var card := _own(run, RELIC_ID)
		var shop := ShopSystem.new()
		shop.setup("tamer")
		assert_true(shop.remove_card(card))
		assert_true(run.can_gain_card(card.definition), "no longer owned")

	func test_every_relic_owned_still_fills_the_shop():
		for hero_id: String in ["hustler", "tamer"]:
			var run := _start(hero_id)
			for relic_id in _relic_ids(hero_id):
				_own(run, relic_id)
			var shop := ShopSystem.new()
			shop.setup(hero_id)
			assert_true(_offered_relics(shop, 40).is_empty(), "%s: no relic left to offer" % hero_id)
			for offering in shop.get_offerings().slice(0, ShopSystem.NUM_STALL_OFFERINGS):
				assert_not_null(offering, "%s stalls still fill" % hero_id)
			assert_engine_error_count(0)
			assert_push_error_count(0)

	func test_no_run_means_no_filter():
		GameManager.current_run = null
		var shop := ShopSystem.new()
		shop.setup("tamer")
		assert_eq(shop._gainable(shop._relic_pool), shop._relic_pool)


class TestThroughGameSession:
	## The real play path: GameSession plays, RunState, teardown and the next Night.
	extends "res://test/helpers/session_test_base.gd"

	func _end_night() -> void:
		TurnSystem.stop_level()
		await session.settle()
		session.teardown()
		remove_child(session)
		session.free()
		session = null
		RunProgression.complete_level(true)

	func _play(card_id: String, pos: Vector2i) -> void:
		assert_true(await session.play_card(give_card(card_id), pos), "played %s at %s" % [card_id, pos])

	func test_conch_and_auras_across_nights():
		await start_session()
		var hand_conch := give_card(RELIC_ID)
		assert_eq(AreaOfEffect.get_range_bonus(), 0, "in hand: no effect")
		assert_true(await session.play_card(hand_conch, Vector2i(6, 1)))
		assert_eq(AreaOfEffect.get_range_bonus(), 1, "placed")
		assert_true(GameManager.current_run.owns_card(RELIC_ID), "placed relics stay owned")
		await next_turn()
		await _play("smelly_tofu", Vector2i(3, 1))
		await next_turn()
		await _play("barley_tea", Vector2i(1, 1))
		assert_true(BoardSystem.get_stall_at(Vector2i(1, 1)).has_status("smelly"), "Night 1: radius 2")

		await _end_night()
		assert_eq(AreaOfEffect.get_range_bonus(), 0, "between Nights no relic skill is active")
		assert_eq(SkillDefinition.describe_entries(
			ContentRegistry.get_card_definition("fireworks").skill_data, AreaOfEffect.get_range_bonus()),
			"Every 3 turns, fulfill 1 Joy for guests within 1 tile.", "interlude (shop) text is printed")

		await start_session()
		assert_eq(BoardSystem.get_relic_at(Vector2i(6, 1)).definition.id, RELIC_ID, "Conch stays placed")
		assert_eq(AreaOfEffect.get_range_bonus(), 1, "and is active again")
		await _play("smelly_tofu", Vector2i(3, 1))
		await next_turn()
		await _play("barley_tea", Vector2i(5, 1))
		assert_true(BoardSystem.get_stall_at(Vector2i(5, 1)).has_status("smelly"), "Night 2: radius 2")
		assert_engine_error_count(0)
		assert_push_error_count(0)

	func test_two_conches_placed_radius_3_no_errors():
		## Offers never duplicate a relic; the engine still copes if a run gets two.
		await start_session()
		await _play(RELIC_ID, Vector2i(1, 1))
		await next_turn()
		await _play(RELIC_ID, Vector2i(2, 1))
		assert_eq(AreaOfEffect.get_range_bonus(), 2)
		assert_eq(AreaOfEffect.get_range(1, null), 3, "radius 3")
		var run: GameManager.RunState = GameManager.current_run
		assert_eq(run.relics_on_board.size(), 2, "both persisted, keyed by slot")
		await next_turn()
		await _play("smelly_tofu", Vector2i(3, 1))
		await next_turn()
		await _play("barley_tea", Vector2i(6, 1))
		assert_true(BoardSystem.get_stall_at(Vector2i(6, 1)).has_status("smelly"), "3 slots away")

		await _end_night()
		await start_session()
		assert_eq(BoardSystem.get_all_relics().size(), 2, "both restored")
		assert_eq(AreaOfEffect.get_range_bonus(), 2, "each restored copy registered once")
		assert_eq(TriggerSystem.get_active_skills(SkillTriggers.PASSIVE).size(), 2, "no double registration")
		assert_engine_error_count(0)
		assert_push_error_count(0)

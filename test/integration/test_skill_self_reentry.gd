# test/integration/test_skill_self_reentry.gd
extends "res://test/helpers/test_base.gd"

## A skill instance can't fire again from something it caused itself (TriggerSystem
## header, _execute_skill): while its effects resolve, every trigger they raise, at any
## depth, skips it. Independent causes (each hit of a multi-hit serve, each guest an
## area hits, each separate Joy fulfillment) still fire it, and the guard is per
## SkillInstance. Every skill here is a test-only fixture built with
## SkillDefinition.from_dict; Snacking is the real status.

const FIRES: String = "fires"
const SNACKING: String = "snacking"


func _skill(id: String, trigger_type: String, conditions: Array, effects: Array) -> SkillDefinition:
	## A test skill that counts its firings in state[FIRES] (increment_state runs first,
	## so the count is recorded before the effects raise anything).
	var all_effects: Array = [{"type": "increment_state", "state_key": FIRES}]
	all_effects.append_array(effects)
	return SkillDefinition.from_dict({
		"id": id,
		"trigger_type": trigger_type,
		"state_template": {FIRES: 0},
		"conditions": conditions,
		"effects": all_effects,
	})


func _on_need(need_type: String) -> Array:
	return [
		{"type": "need_type_check", "need_type": need_type},
		{"type": "amount_check", "comparison": "greater_than", "value": 0},
	]


func _give(need_type: String, target: String = "self", amount: int = 1) -> Dictionary:
	var effect := {"type": "fulfill_need", "target": target, "need_type": need_type, "amount": amount}
	if target == "adjacent_guests":
		effect["range"] = 1
	return effect


func _attach(def: SkillDefinition, owner: BaseInstance) -> SkillInstance:
	var skill := SkillInstance.new(def, owner)
	owner.skill_instances.append(skill)
	TriggerSystem.register_skill(skill)
	return skill


func _guest(pos: Vector2i, needs: Dictionary = {"food": 20, "joy": 20}) -> GuestInstance:
	var guest := create_guest("pilgrim")
	guest.current_needs = needs.duplicate()
	guest.initial_needs = needs.duplicate()
	register_guest(guest, pos)
	return guest


func _joy(guest: GuestInstance, amount: int = 1) -> int:
	## An independent Joy fulfillment, raised from outside any skill.
	return BoardSystem.fulfill_and_notify(guest, "joy", amount, null)


func _fires(skill: SkillInstance) -> int:
	return skill.get_state(FIRES, 0)


func _assert_clean() -> void:
	assert_eq(TriggerSystem._trigger_depth, 0, "every trigger call closed")
	assert_true(TriggerSystem._resolving.is_empty(), "no skill left resolving")
	assert_push_error_count(0, "a skipped re-entry is not an error (no max-depth backstop)")
	assert_push_warning_count(0, "and not a warning")
	assert_engine_error_count(0)


# --- Loops are cut -----------------------------------------------------------

func test_a_skill_that_triggers_itself_fires_once():
	## "Joy fulfilled: +1 Joy": its own Joy can't set it off again.
	var guest := _guest(Vector2i(2, 0))
	var echo := _attach(_skill("test_joy_echo", "on_need_fulfilled", _on_need("joy"), [_give("joy")]), guest)
	_joy(guest)
	assert_eq(_fires(echo), 1)
	assert_eq(guest.get_remaining_need("joy"), 18, "the Joy itself + one echo")
	_assert_clean()


func test_a_two_skill_loop_fires_each_once():
	## A (Joy -> Food) causes B (Food -> Joy) causes A: A is still resolving, so the
	## loop ends there instead of at MAX_TRIGGER_DEPTH.
	var guest := _guest(Vector2i(2, 0))
	var a := _attach(_skill("test_joy_to_food", "on_need_fulfilled", _on_need("joy"), [_give("food")]), guest)
	var b := _attach(_skill("test_food_to_joy", "on_need_fulfilled", _on_need("food"), [_give("joy")]), guest)
	_joy(guest)
	assert_eq(_fires(a), 1, "A fires once")
	assert_eq(_fires(b), 1, "B fires once, from A's Food")
	assert_eq(guest.get_remaining_need("joy"), 18, "the Joy + B's Joy")
	assert_eq(guest.get_remaining_need("food"), 19, "A's Food only")
	_assert_clean()


func test_a_three_skill_loop_is_cut_at_any_depth():
	## A -> B -> C -> A: a descendant two levels down still can't fire A.
	var guest := _guest(Vector2i(2, 0), {"food": 20, "joy": 20, "interact": 20})
	var a := _attach(_skill("test_joy_to_food", "on_need_fulfilled", _on_need("joy"), [_give("food")]), guest)
	var b := _attach(_skill("test_food_to_interact", "on_need_fulfilled", _on_need("food"), [_give("interact")]), guest)
	var c := _attach(_skill("test_interact_to_joy", "on_need_fulfilled", _on_need("interact"), [_give("joy")]), guest)
	_joy(guest)
	assert_eq([_fires(a), _fires(b), _fires(c)], [1, 1, 1])
	assert_eq(guest.get_remaining_need("joy"), 18)
	_assert_clean()


func test_snacking_is_not_refired_by_the_joy_its_food_causes():
	## The agreed example: Snacking gives Food -> "Food fulfilled: give Joy" -> that Joy
	## is a descendant of the Snacking, so it does not fire the same guest's Snacking.
	var guest := _guest(Vector2i(2, 0))
	BoardSystem.inflict_status(guest, SNACKING, 2)
	var food_to_joy := _attach(
		_skill("test_food_to_joy", "on_need_fulfilled", _on_need("food"), [_give("joy")]), guest)
	_joy(guest)
	assert_eq(_fires(food_to_joy), 1)
	assert_eq(guest.get_remaining_need("food"), 18, "one Snacking: Food = 2 stacks")
	assert_eq(guest.get_remaining_need("joy"), 18, "the Joy + the card's Joy, no second Snacking")
	_assert_clean()


func test_the_guard_lifts_once_the_chain_resolves():
	## Not sticky: the next independent Joy fires the loop again, once each.
	var guest := _guest(Vector2i(2, 0))
	var a := _attach(_skill("test_joy_to_food", "on_need_fulfilled", _on_need("joy"), [_give("food")]), guest)
	var b := _attach(_skill("test_food_to_joy", "on_need_fulfilled", _on_need("food"), [_give("joy")]), guest)
	for i in 3:
		_joy(guest)
	assert_eq([_fires(a), _fires(b)], [3, 3])
	assert_false(TriggerSystem.is_resolving(a))
	_assert_clean()


# --- Independent causes still fire -------------------------------------------

func test_each_joy_hit_from_one_skill_fires_snacking():
	## Two Joy hits from one skill's effects are siblings: Snacking isn't resolving when
	## the second lands, so it fires on both.
	var guest := _guest(Vector2i(2, 0))
	BoardSystem.inflict_status(guest, SNACKING, 2)
	var stall := create_stall("barley_tea")
	register_stall(stall, Vector2i(2, 1))
	var double_joy := _attach(_skill("test_double_joy", "on_turn_end", [],
		[_give("joy", "adjacent_guests"), _give("joy", "adjacent_guests")]), stall)
	fire("on_turn_end", TriggerContext.create("on_turn_end").with_amount(1))
	assert_eq(_fires(double_joy), 1)
	assert_eq(guest.get_remaining_need("joy"), 18, "two hits of 1 Joy")
	assert_eq(guest.get_remaining_need("food"), 16, "each hit: Food = 2 stacks")
	_assert_clean()


func test_two_guests_with_snacking_both_fire_on_one_burst():
	## One Fireworks burst hits both guests: two Snacking instances, both fire.
	register_relic(create_relic("fireworks"), Vector2i(3, 1))
	var first := _guest(Vector2i(3, 0))
	var second := _guest(Vector2i(2, 0))
	BoardSystem.inflict_status(first, SNACKING, 1)
	BoardSystem.inflict_status(second, SNACKING, 3)
	var saved_turn := TurnSystem.current_turn
	TurnSystem.current_turn = 3
	fire("on_turn_end", TriggerContext.create("on_turn_end").with_amount(3))
	TurnSystem.current_turn = saved_turn
	assert_eq(first.get_remaining_need("joy"), 19)
	assert_eq(second.get_remaining_need("joy"), 19)
	assert_eq(first.get_remaining_need("food"), 19, "1 Snacking")
	assert_eq(second.get_remaining_need("food"), 17, "3 Snacking")
	_assert_clean()


func test_the_guard_is_per_instance():
	## Two guests carry the same definition, "Joy fulfilled: +1 Joy to guests within 1".
	## The first's Joy reaches the second, whose own instance fires; its Joy back reaches
	## the first, whose instance is still resolving, so the ping-pong stops there.
	var first := _guest(Vector2i(2, 0))
	var second := _guest(Vector2i(3, 0))
	var def := _skill("test_share_joy", "on_need_fulfilled", _on_need("joy"), [_give("joy", "adjacent_guests")])
	var first_skill := _attach(def, first)
	var second_skill := _attach(def, second)
	_joy(first)
	assert_eq(_fires(first_skill), 1)
	assert_eq(_fires(second_skill), 1, "the same definition on another guest still fires")
	assert_eq(first.get_remaining_need("joy"), 18, "the Joy + the second guest's share")
	assert_eq(second.get_remaining_need("joy"), 19, "the first guest's share")
	_assert_clean()


# --- What counts as caused ---------------------------------------------------

func test_an_after_trigger_spend_counts_as_caused_by_its_skill():
	## "Status removed: spend 1 Spooked": the spend runs after the trigger call
	## (consume_status_stacks -> after_trigger) and removes Spooked, raising
	## on_status_removed again. That removal is the skill's own doing, so it is skipped.
	var guest := _guest(Vector2i(2, 0))
	BoardSystem.inflict_status(guest, "numb", 1)
	BoardSystem.inflict_status(guest, "spooked", 1)
	var spender := _attach(_skill("test_spend_on_removal", "on_status_removed", [],
		[{"type": "consume_status_stacks", "status_id": "spooked", "target": "self"}]), guest)
	BoardSystem.revoke_status(guest, "numb")
	assert_false(guest.has_status("spooked"), "the spend ran")
	assert_eq(_fires(spender), 1, "Spooked's removal came from the skill itself")
	_assert_clean()


func test_clear_all_resets_the_resolving_stack():
	var guest := _guest(Vector2i(2, 0))
	var skill := _attach(_skill("test_joy_echo", "on_need_fulfilled", _on_need("joy"), [_give("joy")]), guest)
	TriggerSystem._resolving.append(skill)
	assert_true(TriggerSystem.is_resolving(skill))
	TriggerSystem.clear_all()
	assert_false(TriggerSystem.is_resolving(skill))
	assert_true(TriggerSystem._resolving.is_empty())

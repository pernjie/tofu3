# test/integration/test_trigger_order.gd
extends "res://test/helpers/test_base.gd"

## TriggerSystem firing order (header "Firing order"): the skills of one trigger fire in
## ascending SkillDefinition.trigger_order, then registration order. A skill registered
## during a trigger call is appended, so the list being iterated never shifts, and is put
## in its place once the outermost call returns. Fixtures are test-only skills.


func _skill(id: String, order: int) -> SkillDefinition:
	return SkillDefinition.from_dict({
		"id": id,
		"trigger_type": "on_serve",
		"trigger_order": order,
		"effects": [{"type": "increment_state", "state_key": "fires"}],
	})


func _register(def: SkillDefinition, owner: BaseInstance) -> SkillInstance:
	var skill := SkillInstance.new(def, owner)
	owner.skill_instances.append(skill)
	TriggerSystem.register_skill(skill)
	return skill


func _ids() -> Array:
	return TriggerSystem._skills_by_trigger["on_serve"].map(
			func(s: SkillInstance) -> String: return s.definition.id)


func test_the_order_is_read_from_data():
	assert_eq(_skill("a", 1).trigger_order, 1)
	assert_eq(SkillDefinition.from_dict({"id": "b", "trigger_type": "on_serve"}).trigger_order, 0, "0 by default")


func test_a_late_skill_fires_after_skills_registered_after_it():
	var stall := create_stall("barley_tea")
	_register(_skill("late", 1), stall)
	_register(_skill("first", 0), stall)
	_register(_skill("second", 0), stall)
	_register(_skill("later", 2), stall)
	_register(_skill("late_too", 1), stall)
	assert_eq(_ids(), ["first", "second", "late", "late_too", "later"], "by order, then registration order")


func test_a_skill_registered_mid_call_waits_for_the_outermost_call():
	var stall := create_stall("barley_tea")
	_register(_skill("late", 1), stall)
	TriggerSystem._trigger_depth = 1  # as inside a trigger call
	_register(_skill("normal", 0), stall)
	assert_eq(_ids(), ["late", "normal"], "appended: the list being iterated never shifts")
	TriggerSystem._finish_trigger_call()
	assert_eq(_ids(), ["normal", "late"], "in its place once the call returns")


# test/integration/test_on_upgrade_skills.gd
extends "res://test/helpers/test_base.gd"

## on_upgrade ("Upgrade:"): TriggerSystem fires it entity-scoped [stall] on
## EventBus.stall_upgraded, context.stall / source = the stall, amount = the new tier.
## No shipped content uses it since Lucky Frog was replaced by Money Toad (Pern Jie,
## 2026-12-31), so these tests pin the trigger itself with inline test skills.


class TestOnUpgradeTrigger:
	extends "res://test/helpers/test_base.gd"

	func _counter_skill(owner: BaseInstance, global: bool) -> SkillInstance:
		## A test skill counting the upgrades it sees, and the last new tier.
		var def := SkillDefinition.from_dict({
			"id": "test_on_upgrade_counter", "trigger_type": SkillTriggers.ON_UPGRADE,
			"owner_types": ["relic", "stall"], "global": global, "conditions": [],
			"state_template": {"seen": 0},
			"effects": [{"type": "increment_state", "state_key": "seen"}],
		})
		var skill := SkillInstance.new(def, owner)
		owner.skill_instances.append(skill)
		TriggerSystem.register_skill(skill)
		return skill

	func _stall(pos: Vector2i) -> StallInstance:
		var stall := create_stall("barley_tea")
		register_stall(stall, pos)
		return stall

	func test_a_global_relic_skill_sees_every_upgrade():
		var relic := create_relic("money_toad")
		register_relic(relic, Vector2i(1, 1))
		var skill := _counter_skill(relic, true)
		EventBus.stall_upgraded.emit(_stall(Vector2i(2, 1)), 2)
		EventBus.stall_upgraded.emit(_stall(Vector2i(3, 1)), 2)
		assert_eq(skill.get_state("seen", -1), 2, "global: any stall's upgrade")

	func test_a_non_global_relic_skill_sees_none():
		var relic := create_relic("money_toad")
		register_relic(relic, Vector2i(1, 1))
		var skill := _counter_skill(relic, false)
		EventBus.stall_upgraded.emit(_stall(Vector2i(2, 1)), 2)
		assert_eq(skill.get_state("seen", -1), 0, "entity-scoped to the upgraded stall")

	func test_a_stall_skill_sees_only_its_own_upgrade():
		var own := _stall(Vector2i(2, 1))
		var other := _stall(Vector2i(3, 1))
		var skill := _counter_skill(own, false)
		EventBus.stall_upgraded.emit(other, 2)
		assert_eq(skill.get_state("seen", -1), 0)
		EventBus.stall_upgraded.emit(own, 2)
		assert_eq(skill.get_state("seen", -1), 1)

	func test_context_carries_the_stall_and_new_tier():
		var stall := _stall(Vector2i(2, 1))
		var def := SkillDefinition.from_dict({
			"id": "test_on_upgrade_tier", "trigger_type": SkillTriggers.ON_UPGRADE,
			"owner_types": ["stall"], "conditions": [{"type": "amount_check", "comparison": "equal", "value": 3}],
			"effects": [{"type": "increment_state", "state_key": "tier_3"}],
		})
		var skill := SkillInstance.new(def, stall)
		TriggerSystem.register_skill(skill)
		EventBus.stall_upgraded.emit(stall, 2)
		assert_eq(skill.get_state("tier_3", 0), 0, "amount = 2")
		EventBus.stall_upgraded.emit(stall, 3)
		assert_eq(skill.get_state("tier_3", 0), 1, "amount = the new tier")

	func test_a_placed_money_toad_ignores_upgrades():
		## Money Toad replaced Lucky Frog's Upgrade: buff; nothing reacts to an upgrade now.
		register_relic(create_relic("money_toad"), Vector2i(1, 1))
		var stall := _stall(Vector2i(2, 1))
		var value_before := stall.get_fulfillment()
		EventBus.stall_upgraded.emit(stall, 2)
		assert_eq(stall.get_fulfillment(), value_before)
		assert_eq(TriggerSystem.get_active_skills(SkillTriggers.ON_UPGRADE), [] as Array[SkillInstance],
			"no placed skill listens to on_upgrade")

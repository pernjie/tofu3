# test/helpers/test_time_status.gd
extends RefCounted

## A test-only "time" status (no shipped status ticks at TURN_END any more: the
## five debuffs are trigger-consumed charges). Registered straight into
## ContentRegistry so StatusEffectSystem's time decay and fresh-application grace
## stay covered. It grants Trance's entry block so expiry can be seen revoking a
## granted skill. Always pair register() with unregister().

const ID: String = "test_ticking"


static func register() -> void:
	ContentRegistry.status_effects[ID] = StatusEffectDefinition.from_dict({
		"id": ID,
		"effect_type": "debuff",
		"stack_type": "time",
		"max_stacks": 10,
		"initial_stacks": 1,
		"applicable_to": ["guest"],
		"granted_skills": [{"skill_id": "trance_block_entry"}],
		"on_turn_end_effects": [{"type": "remove_stacks", "amount": 1}],
		"tags": ["debuff"],
	})


static func unregister() -> void:
	ContentRegistry.status_effects.erase(ID)

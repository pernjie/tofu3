# test/integration/test_skill_triggers.gd
extends "res://test/helpers/test_base.gd"

## SkillTriggers.ALL is the one list of valid trigger_type values
## (tools/validate_data.py checks skill JSON against it).


func test_all_has_no_duplicates() -> void:
	var seen: Dictionary = {}
	for trigger: String in SkillTriggers.ALL:
		assert_false(seen.has(trigger), "duplicate trigger %s" % trigger)
		seen[trigger] = true


func test_every_phase_has_a_trigger() -> void:
	## TriggerSystem fires PHASE_PREFIX + the lower-cased phase name on every
	## phase change, so each TurnSystem.Phase needs its constant in ALL.
	var phase_triggers: Array[String] = []
	for trigger: String in SkillTriggers.ALL:
		if trigger.begins_with(SkillTriggers.PHASE_PREFIX):
			phase_triggers.append(trigger)
	assert_eq(phase_triggers.size(), TurnSystem.Phase.size())
	for phase_name: String in TurnSystem.Phase.keys():
		var trigger := SkillTriggers.PHASE_PREFIX + phase_name.to_lower()
		assert_has(SkillTriggers.ALL, trigger)

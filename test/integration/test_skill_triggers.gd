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


func test_skill_schema_enum_matches_all() -> void:
	## data/skills/_schema.json's trigger_type enum lists exactly SkillTriggers.ALL,
	## so the schema accepts every trigger the engine fires (on_move, on_phase_*)
	## and nothing it never fires.
	var text := FileAccess.get_file_as_string("res://data/skills/_schema.json")
	var schema: Variant = JSON.parse_string(text)
	assert_true(schema is Dictionary, "skill schema parses")
	var enum_values: Array = schema["properties"]["trigger_type"]["enum"]
	var missing: Array[String] = []
	for trigger: String in SkillTriggers.ALL:
		if trigger not in enum_values:
			missing.append(trigger)
	var extra: Array[String] = []
	for trigger: String in enum_values:
		if trigger not in SkillTriggers.ALL:
			extra.append(trigger)
	assert_eq(missing, [] as Array[String], "schema enum lacks engine triggers")
	assert_eq(extra, [] as Array[String], "schema enum lists triggers the engine never fires")
	assert_eq(enum_values.size(), SkillTriggers.ALL.size(), "no duplicates in the enum")

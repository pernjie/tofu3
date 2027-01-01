# test/integration/test_skill_entries.gd
extends "res://test/helpers/test_base.gd"

## Pins the shared skill-entry helpers every owner type builds its skills with:
## SkillDefinition.normalize_entries (a definition's "skills" list) and
## SkillInstance.from_entry / from_id / set_parameter_overrides.


func test_normalize_entries_keeps_dicts_wraps_ids_and_drops_the_rest():
	var entry := {"skill_id": "barker_reach", "parameters": {"reach": 2}}
	var entries := SkillDefinition.normalize_entries([entry, "gourd_double_restock", 7, null])
	assert_eq(entries.size(), 2)
	assert_true(is_same(entries[0], entry), "a Dictionary entry is kept as is, not copied")
	assert_eq(entries[1], {"skill_id": "gourd_double_restock"})


func test_normalize_entries_of_nothing_is_empty():
	assert_eq(SkillDefinition.normalize_entries([]), [] as Array[Dictionary])


func test_from_entry_copies_parameters_as_overrides():
	var guest := create_guest("cat")
	var entry := {"skill_id": "barker_reach", "parameters": {"reach": 2}}
	var skill := SkillInstance.from_entry(entry, guest)
	assert_not_null(skill)
	assert_eq(skill.definition.id, "barker_reach")
	assert_eq(skill.owner, guest)
	assert_eq(skill.get_parameter("reach"), 2)
	assert_eq(skill.granted_by_status_id, "")
	skill.parameter_overrides["reach"] = 3
	assert_eq(entry["parameters"]["reach"], 2, "the shared entry is never mutated")


func test_from_entry_without_parameters_uses_definition_defaults():
	var skill := SkillInstance.from_entry({"skill_id": "barker_reach"}, null)
	assert_not_null(skill)
	assert_null(skill.owner, "a card's own skills have no owner")
	assert_eq(skill.parameter_overrides, {})
	assert_eq(skill.get_parameter("reach"), 1)


func test_from_entry_copies_the_state_template():
	var skill := SkillInstance.from_entry({"skill_id": "gourd_double_restock"}, null)
	var template := skill.definition.state_template
	assert_eq(skill.state, template)
	assert_false(is_same(skill.state, template), "each instance gets its own state")
	skill.increment_state("restock_count")
	assert_eq(template.get("restock_count"), 0.0, "the definition's template is never mutated")


func test_from_entry_of_an_unknown_id_is_null():
	assert_null(SkillInstance.from_entry({"skill_id": "no_such_skill"}, null))


func test_from_id_matches_from_entry():
	var skill := SkillInstance.from_id("barker_reach", null, {"reach": 3})
	assert_eq(skill.definition.id, "barker_reach")
	assert_eq(skill.get_parameter("reach"), 3)


func test_set_parameter_overrides_replaces_them_and_keeps_state():
	var skill := SkillInstance.from_entry(
		{"skill_id": "gourd_double_restock", "parameters": {"old": 1}}, null
	)
	skill.increment_state("restock_count")
	skill.set_parameter_overrides({"new": 2})
	assert_eq(skill.parameter_overrides, {"new": 2})
	assert_eq(skill.get_state("restock_count"), 1)

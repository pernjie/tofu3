# test/integration/test_display_names.gd
extends GutTest

## Player-facing names come from locales/en.csv (registered in project.godot under
## internationalization/locale/translations): BaseDefinition.get_display_name() translates
## display_name_key, and falls back to the prettified id when the key has no row. Ids and
## filenames never change; a rename is one CSV row.

const CSV_PATH := "res://locales/en.csv"

## [content type, id, expected display name] for every renamed entity.
const RENAMED: Array = [
	["stalls", "dojo", "Sumo Ring"],
	["stalls", "rest_house", "Teahouse"],
	["stalls", "candy_nuts_stand", "Candied Hawthorn Stand"],
	["stalls", "warm_water", "Barley Tea Stand"],
	["stalls", "magic_mochi_stand", "Mochi Stand"],
	["stalls", "ancient_theatre", "Ghost Story Stage"],
	["stalls", "fish_spa", "Herbal Footbath"],
	["stalls", "yoga_mats", "Zazen Garden"],
	["stalls", "beast_shrine", "Parade Viewing Stand"],
	["stalls", "whispering_altar", "Paper Offering Stall"],
	["stalls", "spirit_hall", "Medium's Tent"],
	["stalls", "moon_shrine", "Moon Viewing Platform"],
	["stalls", "silk_market", "Silk Weaving Tent"],
	["relics", "mystical_scroll", "Night Parade Scroll"],
	["relics", "loom", "Weaver's Shuttle"],
	["relics", "moonlit_offering", "Parade Offering"],
	["relics", "ox_hour_bell", "Ox-Hour Bell"],
	["spells", "forge_ahead", "Roof Raising"],
	["spells", "instant_restock", "Porter's Delivery"],
	["spells", "spirit_touch", "Blessing"],
	["guests", "playful_spirit", "Pinwheel Child"],
	["guests", "wandering_shade", "Pilgrim"],
	["guests", "old_man", "Village Elder"],
	["guests", "drunkard", "Sake Reveller"],
	["guests", "apothecary", "Peddler"],
	["guests", "seamstress", "Tea Master"],
	["guests", "nine_tailed_fox", "Nine-Tailed Fox"],
	["guests", "matchmaker", "Matchmaker"],
	["status_effects", "charmed", "Bewitched"],
	["status_effects", "spirit_attuned", "Trance"],
	["status_effects", "gilded_burden", "High Hopes"],
	["status_effects", "moonlit_1", "Moonlit"],
	["status_effects", "moonlit_2", "Moonlit"],
	["status_effects", "moonlit_3", "Moonlit"],
	["status_effects", "lucky_frog_buff", "Lucky Frog"],
]

## Entities with no CSV row: their names still come from the id fallback.
const UNRENAMED: Array = [
	["stalls", "stone_stacking", "Stone Stacking"],
	["stalls", "smelly_tofu_stand", "Smelly Tofu Stand"],
	["stalls", "pufferfish_stand", "Pufferfish Stand"],
	["stalls", "blacksmith", "Blacksmith"],
	["relics", "gourd", "Gourd"],
	["relics", "lucky_frog", "Lucky Frog"],
	["relics", "vine_basket", "Vine Basket"],
	["spells", "beast_call", "Beast Call"],
	["guests", "hungry_ghost", "Hungry Ghost"],
	["guests", "ninja", "Ninja"],
	["guests", "spider_lady", "Spider Lady"],
	["guests", "monkey_king", "Monkey King"],
	["status_effects", "wet", "Wet"],
	["status_effects", "well_rested", "Well Rested"],
	["status_effects", "smelly", "Smelly"],
]

## Old status names that shipped card text must no longer use.
const RETIRED_STATUS_NAMES: Array[String] = ["Charmed", "Spirit Attuned", "Gilded Burden", "Lucky Frog Buff"]


func _def(type_name: String, id: String) -> BaseDefinition:
	return ContentRegistry.get_definition(type_name, id)


func _csv_rows() -> Dictionary:
	var rows := {}
	var file := FileAccess.open(CSV_PATH, FileAccess.READ)
	assert_not_null(file, "locales/en.csv exists")
	if file == null:
		return rows
	var header := file.get_csv_line()
	assert_eq(Array(header), ["keys", "en"], "CSV header is keys,en")
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() >= 2 and not line[0].is_empty():
			rows[line[0]] = line[1]
	return rows


func test_translation_table_is_registered_and_loaded():
	var registered: PackedStringArray = ProjectSettings.get_setting(
			"internationalization/locale/translations", PackedStringArray())
	assert_has(Array(registered), "res://locales/en.en.translation", "project.godot registers the English table")
	assert_eq(TranslationServer.translate("STALL_DOJO_NAME"), "Sumo Ring", "the table is live at runtime")


func test_renamed_entities_show_their_new_names():
	for row in RENAMED:
		var def := _def(row[0], row[1])
		assert_not_null(def, "%s/%s exists (ids stay stable)" % [row[0], row[1]])
		if def:
			assert_eq(def.get_display_name(), row[2], "%s/%s displays as %s" % [row[0], row[1], row[2]])


func test_unrenamed_entities_still_use_the_id_fallback():
	for row in UNRENAMED:
		var def := _def(row[0], row[1])
		assert_not_null(def, "%s/%s exists" % [row[0], row[1]])
		if def:
			assert_eq(tr(def.display_name_key), def.display_name_key, "%s has no CSV row" % row[1])
			assert_eq(def.get_display_name(), row[2], "%s/%s still displays as %s" % [row[0], row[1], row[2]])


func test_every_csv_row_is_used_by_a_definition():
	var used := {}
	for type_name in ["stalls", "relics", "spells", "guests", "status_effects"]:
		var defs: Dictionary = ContentRegistry.get(type_name)
		for id in defs:
			used[(defs[id] as BaseDefinition).display_name_key] = true
	var rows := _csv_rows()
	assert_gt(rows.size(), 0, "the CSV has rows")
	for key: String in rows:
		assert_true(used.has(key), "%s names a real display_name_key" % key)
		assert_eq(TranslationServer.translate(key), rows[key], "%s is imported" % key)


func test_shipped_text_uses_the_new_status_names():
	for type_name in ["stalls", "relics", "spells", "guests", "skills"]:
		var defs: Dictionary = ContentRegistry.get(type_name)
		for id in defs:
			var text: String = (defs[id] as BaseDefinition).get_description()
			for old_name in RETIRED_STATUS_NAMES:
				assert_false(text.contains(old_name), "%s/%s text no longer says %s" % [type_name, id, old_name])
	assert_eq(ContentRegistry.get_definition("skills", "spirit_hall_apply_attuned").get_description(),
			"Serve: Apply Trance.")
	assert_eq(ContentRegistry.get_definition("skills", "gilded_burden_extra_penalty").get_description(),
			"Descend: -1 reputation per stack of High Hopes.")
	assert_eq(ContentRegistry.get_definition("skills", "dancer_ascend_charm").get_description(),
			"Ascend: Apply 8 Bewitched to nearby guests.")


func test_matchmaker_is_a_placeholder_outside_every_pool():
	var matchmaker := _def("guests", "matchmaker") as GuestDefinition
	assert_not_null(matchmaker, "matchmaker.json loads")
	if matchmaker == null:
		return
	assert_eq(matchmaker.skill_data.size(), 0, "the placeholder has no skills")
	# No level, run, discover pool or beast queue names it, so Act 1 is untouched.
	for path in _json_files("res://data"):
		if path.get_file() == "matchmaker.json":
			continue
		assert_false(FileAccess.get_file_as_string(path).contains("\"matchmaker\""),
				"%s does not reference matchmaker" % path)


func _json_files(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return found
	for sub in dir.get_directories():
		found.append_array(_json_files(dir_path.path_join(sub)))
	for f in dir.get_files():
		if f.ends_with(".json"):
			found.append(dir_path.path_join(f))
	return found

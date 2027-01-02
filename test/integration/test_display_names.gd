# test/integration/test_display_names.gd
extends GutTest

## Player-facing names come from locales/en.csv (registered in project.godot under
## internationalization/locale/translations): BaseDefinition.get_display_name() translates
## display_name_key, and falls back to the prettified id when the key has no row. Every id is
## the snake_case of its display name, so a rename changes the id, filename, CSV keys and every
## reference together.

const CSV_PATH := "res://locales/en.csv"

## [content type, id, expected display name] for every renamed entity, and entities whose
## names come from a CSV row (Noble, Taster, the statuses that once used the id fallback).
const RENAMED: Array = [
	["stalls", "mooncakes", "Mooncakes"],
	["stalls", "pickles", "Pickles"],
	["stalls", "red_bean", "Red Bean"],
	["stalls", "smelly_tofu", "Smelly Tofu"],
	["stalls", "spicy_skewers", "Spicy Skewers"],
	["stalls", "dango", "Dango"],
	["stalls", "pufferfish", "Pufferfish"],
	["stalls", "unagi", "Unagi"],
	["stalls", "oden", "Oden"],
	["stalls", "sushi", "Sushi"],
	["stalls", "festival_drum", "Festival Drum"],
	["stalls", "hotpot", "Hotpot"],
	["stalls", "portraits", "Portraits"],
	["stalls", "barley_tea", "Barley Tea"],
	["stalls", "candied_fruit", "Candied Fruit"],
	["stalls", "sumo_ring", "Sumo Ring"],
	["stalls", "teahouse", "Teahouse"],
	["stalls", "footbath", "Footbath"],
	["stalls", "zen_garden", "Zen Garden"],
	["stalls", "ghost_stories", "Ghost Stories"],
	["stalls", "paper_offerings", "Paper Offerings"],
	["stalls", "spirit_medium", "Spirit Medium"],
	["stalls", "silk_market", "Silk Market"],
	["stalls", "moon_terrace", "Moon Terrace"],
	["stalls", "parade_deck", "Parade Deck"],
	["relics", "parade_scroll", "Parade Scroll"],
	["relics", "magic_brush", "Magic Brush"],
	["relics", "weavers_shuttle", "Weaver's Shuttle"],
	["relics", "parade_offering", "Parade Offering"],
	["relics", "midnight_bell", "Midnight Bell"],
	["relics", "red_envelope", "Red Envelope"],
	["relics", "beckoning_cat", "Beckoning Cat"],
	["relics", "fireworks", "Fireworks"],
	["relics", "conch", "Conch"],
	["relics", "money_toad", "Money Toad"],
	["spells", "roof_raising", "Roof Raising"],
	["spells", "delivery", "Delivery"],
	["spells", "blessing", "Blessing"],
	["guests", "hungry_traveler", "Hungry Traveler"],
	["guests", "playful_child", "Playful Child"],
	["guests", "pilgrim", "Pilgrim"],
	["guests", "elder", "Elder"],
	["guests", "drunkard", "Drunkard"],
	["guests", "peddler", "Peddler"],
	["guests", "tea_master", "Tea Master"],
	["guests", "nine_tailed_fox", "Nine-Tailed Fox"],
	["guests", "matchmaker", "Matchmaker"],
	["guests", "noble", "Noble"],
	["guests", "taster", "Taster"],
	["status_effects", "bewitched", "Bewitched"],
	["status_effects", "trance", "Trance"],
	["status_effects", "high_hopes", "High Hopes"],
	["status_effects", "moonlit_1", "Moonlit"],
	["status_effects", "moonlit_2", "Moonlit"],
	["status_effects", "moonlit_3", "Moonlit"],
	["status_effects", "numb", "Numb"],
	["status_effects", "refreshed", "Refreshed"],
	["status_effects", "closed", "Closed"],
	["status_effects", "lost", "Lost"],
	["status_effects", "smelly", "Smelly"],
	["status_effects", "spooked", "Spooked"],
	["status_effects", "wet", "Wet"],
]

## Entities with no CSV row: their names still come from the id fallback.
const UNRENAMED: Array = [
	["stalls", "stone_stacking", "Stone Stacking"],
	["stalls", "blacksmith", "Blacksmith"],
	["relics", "gourd", "Gourd"],
	["spells", "beast_call", "Beast Call"],
	["guests", "ninja", "Ninja"],
	["guests", "spider_lady", "Spider Lady"],
	["guests", "monkey_king", "Monkey King"],
]

## Entity types whose ids must match their display names.
const NAMED_TYPES: Array[String] = [
	"stalls", "relics", "spells", "guests", "status_effects", "heroes", "enhancements",
]

## Ids that intentionally differ from their display name: tiered status ids share one name
## (Moonlit).
const ID_NAME_EXCEPTIONS: Array[String] = ["moonlit_1", "moonlit_2", "moonlit_3"]

## Naming standard (docs/archetypes-and-themes.md): stalls name the food or activity and drop
## structure words. A place word stays only inside an everyday phrase (Teahouse, Sumo Ring).
const STALL_STRUCTURE_WORDS: Array[String] = ["Stand", "Stall", "Tent", "Platform", "Stage", "Booth"]

## Display names replaced by the naming standard passes; no entity may show them again.
const RETIRED_NAMES: Array[String] = [
	"Ox-Hour Bell", "Ox Hour Bell", "Night Parade Scroll", "Porter's Delivery", "Sake Reveller",
	"Village Elder", "Candied Hawthorn", "Barley Tea Stand", "Mochi Stand", "Ghost Story Stage",
	"Herbal Footbath", "Zazen Garden", "Parade Viewing Stand", "Paper Offering Stall", "Medium's Tent",
	"Moon Viewing Platform", "Silk Weaving Tent", "Mooncake Stand", "Pickle Stand", "Red Bean Stand",
	"Smelly Tofu Stand", "Spicy Skewer Stand", "Pufferfish Stand", "Unagi Stand", "Hungry Ghost",
	"Pinwheel Child", "Lucky Frog", "Vine Basket", "Mochi",
]

## Names that contain a retired name but belong to another card, so shipped text may use them
## (Mochi Toss, the backlog's mochi-maki stall, is not the retired Mochi stall, now Dango).
const ALLOWED_NAMES_CONTAINING_RETIRED: Array[String] = ["Mochi Toss"]

## Old status names that shipped card text must no longer use.
const RETIRED_STATUS_NAMES: Array[String] = [
	"Charmed", "Spirit Attuned", "Gilded Burden", "Lucky Frog Buff", "Tingling", "Well Rested", "Prosperous",
]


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
	assert_eq(TranslationServer.translate("STALL_SUMO_RING_NAME"), "Sumo Ring", "the table is live at runtime")


func test_renamed_entities_show_their_new_names():
	for row in RENAMED:
		var def := _def(row[0], row[1])
		assert_not_null(def, "%s/%s exists" % [row[0], row[1]])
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
	## Content rows name a definition's display_name_key / description_key (or a boss guest's
	## boss_notice_key); UI rows (UI_*) are UI strings, each referenced from a script under src/.
	var used := {}
	for type_name in ["stalls", "relics", "spells", "guests", "status_effects", "heroes", "enhancements"]:
		var defs: Dictionary = ContentRegistry.get(type_name)
		for id in defs:
			used[(defs[id] as BaseDefinition).display_name_key] = true
			used[(defs[id] as BaseDefinition).description_key] = true
			if defs[id] is GuestDefinition:
				used[(defs[id] as GuestDefinition).boss_notice_key] = true
	var source := _src_text()
	var rows := _csv_rows()
	assert_gt(rows.size(), 0, "the CSV has rows")
	for key: String in rows:
		if key.begins_with("UI_"):
			assert_true(source.contains('"%s' % key), "%s is used by a script in src/" % key)
		else:
			assert_true(used.has(key), "%s names a real display_name_key, description_key or boss_notice_key" % key)
		# The importer unescapes translations (locales/en.csv.import), so "\n" is a line break.
		assert_eq(TranslationServer.translate(key), rows[key].c_unescape(), "%s is imported" % key)


func _src_text() -> String:
	## Every .gd file under res://src/, concatenated (for UI_* key lookups).
	var text := ""
	var dirs: Array[String] = ["res://src"]
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(dir):
			dirs.append(dir.path_join(sub))
		for file_name in DirAccess.get_files_at(dir):
			if file_name.ends_with(".gd"):
				text += FileAccess.get_file_as_string(dir.path_join(file_name))
	return text


func _snake_case(display_name: String) -> String:
	var regex := RegEx.create_from_string("[^a-z0-9]+")
	return regex.sub(display_name.to_lower().replace("'", ""), "_", true).strip_edges().trim_prefix("_").trim_suffix("_")


func test_ids_match_display_names():
	for type_name in NAMED_TYPES:
		var defs: Dictionary = ContentRegistry.get(type_name)
		assert_gt(defs.size(), 0, "%s load" % type_name)
		for id: String in defs:
			if id in ID_NAME_EXCEPTIONS:
				continue
			var def := defs[id] as BaseDefinition
			assert_eq(id, _snake_case(def.get_display_name()),
					"%s/%s is the snake_case of its display name %s" % [type_name, id, def.get_display_name()])
			if def.display_name_key.ends_with("_NAME"):
				assert_true(def.display_name_key.contains("_%s_NAME" % id.to_upper()),
						"%s/%s display_name_key %s names the id" % [type_name, id, def.display_name_key])


func test_stall_names_follow_the_naming_standard():
	var stalls: Dictionary = ContentRegistry.stalls
	assert_gt(stalls.size(), 0, "stalls load")
	for id in stalls:
		var display_name: String = (stalls[id] as BaseDefinition).get_display_name()
		var words := display_name.split(" ", false)
		assert_between(words.size(), 1, 2, "%s (%s) is 1-2 words" % [display_name, id])
		for word in STALL_STRUCTURE_WORDS:
			assert_false(word in words, "%s (%s) drops the structure word %s" % [display_name, id, word])


func test_no_entity_shows_a_retired_name():
	for type_name in ["stalls", "relics", "spells", "guests", "status_effects"]:
		var defs: Dictionary = ContentRegistry.get(type_name)
		for id in defs:
			var display_name: String = (defs[id] as BaseDefinition).get_display_name()
			assert_false(display_name in RETIRED_NAMES, "%s/%s no longer displays as %s" % [type_name, id, display_name])


func test_shipped_text_uses_the_new_status_names():
	for type_name in ["stalls", "relics", "spells", "guests", "skills"]:
		var defs: Dictionary = ContentRegistry.get(type_name)
		for id in defs:
			var text: String = (defs[id] as BaseDefinition).get_description()
			for old_name in RETIRED_STATUS_NAMES + RETIRED_NAMES:
				assert_false(_says_name(text, old_name), "%s/%s text no longer says %s" % [type_name, id, old_name])
	assert_eq(ContentRegistry.get_definition("skills", "spirit_medium_apply_trance").get_description(),
			"Serve: Apply Trance.")
	assert_eq(ContentRegistry.get_definition("skills", "high_hopes_extra_penalty").get_description(),
			"If this Drifts back, -1 Reputation per stack of High Hopes.")
	assert_eq(ContentRegistry.get_definition("skills", "dancer_ascend_bewitch").format_description(),
			"When this Ascends, apply 8 Bewitched to guests within 1 tile.")


## True when text names old_name outside the allowed names that contain it.
func _says_name(text: String, old_name: String) -> bool:
	for allowed in ALLOWED_NAMES_CONTAINING_RETIRED:
		text = text.replace(allowed, "")
	return text.contains(old_name)


func test_mochi_toss_stays_allowed_beside_the_retired_mochi():
	assert_false("Mochi Toss" in RETIRED_NAMES, "Mochi Toss is not a retired display name")
	assert_false(_says_name("Each Restock is a Mochi Toss.", "Mochi"), "text may name Mochi Toss")
	assert_true(_says_name("Every Mochi gets +1 Fulfillment.", "Mochi"), "text may not name the old Mochi")
	assert_true(_says_name("Mochi Toss feeds every Mochi.", "Mochi"), "Mochi Toss doesn't hide the old Mochi")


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

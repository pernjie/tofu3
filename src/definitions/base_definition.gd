class_name BaseDefinition extends Resource

const RARITY_PRICES: Dictionary = {
	"common": 3,
	"rare": 4,
	"epic": 6,
	"legendary": 8,
}

var id: String
var display_name_key: String
var description_key: String
var description: String
var icon_path: String
var rarity: String  # common, rare, epic, legendary
var tags: Array[String]


static func from_dict(data: Dictionary) -> BaseDefinition:
	var def = BaseDefinition.new()
	def.id = data.get("id", "")
	def.display_name_key = data.get("display_name_key", "")
	def.description_key = data.get("description_key", "")
	def.description = data.get("description", "")
	def.icon_path = data.get("icon_path", "")
	def.rarity = data.get("rarity", "common")
	def.tags = Array(data.get("tags", []), TYPE_STRING, "", null)
	return def


func _populate_from_dict(data: Dictionary) -> void:
	id = data.get("id", "")
	display_name_key = data.get("display_name_key", "")
	description_key = data.get("description_key", "")
	description = data.get("description", "")
	icon_path = data.get("icon_path", "")
	rarity = data.get("rarity", "common")
	tags = Array(data.get("tags", []), TYPE_STRING, "", null)


func get_display_name() -> String:
	## Player-facing name: display_name_key translated through locales/en.csv
	## (registered in project.godot), else the id prettified ("stone_stacking" ->
	## "Stone Stacking"). Ids are the snake_case of the display name: a rename changes the id,
	## filename, CSV keys and every reference together.
	if display_name_key:
		var translated := tr(display_name_key)
		if translated != display_name_key:
			return translated
	return id.replace("_", " ").capitalize()


func get_description() -> String:
	if description:
		return description
	if description_key:
		var translated := tr(description_key)
		if translated != description_key:
			return translated
	return ""

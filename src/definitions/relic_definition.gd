class_name RelicDefinition extends CardDefinition

var sprite_sheet: String
var animations: Dictionary


func is_unique() -> bool:
	## Relics are unique: the player owns at most one of each, so no offer
	## (shop, rewards) ever shows a relic already owned (RunState.can_gain_card).
	## The engine still copes with duplicates: each copy applies its own skills.
	return true


static func from_dict(data: Dictionary) -> RelicDefinition:
	var def = RelicDefinition.new()
	def._populate_from_dict(data)
	def._populate_card_fields(data)

	def.sprite_sheet = data.get("sprite_sheet", "")
	def.animations = data.get("animations", {})

	return def

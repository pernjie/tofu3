class_name HeroDefinition extends BaseDefinition

var portrait_path: String
var starting_stats: Dictionary  # reputation, tokens
var opening_hand_size: int = 4
## Position on Hero Select (lowest first; the first hero is the default pick).
var select_order: int = 0
var starting_deck: Array[Dictionary]  # [{ card_id, count }]
var exclusive_cards: Array[String]
## The hero's own rules (HeroMechanic, docs/guide-creating-hero-mechanics.md), in data order:
## [{ id, script, parameters }]. Empty for a hero that plays the base rules.
var mechanics: Array[Dictionary]
var unlock_condition: Dictionary
var progression: Dictionary  # levels array with xp_required and unlocks


static func from_dict(data: Dictionary) -> HeroDefinition:
	var def = HeroDefinition.new()
	def._populate_from_dict(data)

	def.portrait_path = data.get("portrait_path", "")
	def.starting_stats = data.get("starting_stats", {})
	def.opening_hand_size = data.get("opening_hand_size", 4)
	def.select_order = int(data.get("select_order", 0))

	var deck_arr: Array[Dictionary] = []
	for entry in data.get("starting_deck", []):
		deck_arr.append(entry)
	def.starting_deck = deck_arr

	def.exclusive_cards = Array(data.get("exclusive_cards", []), TYPE_STRING, "", null)

	var mechanic_arr: Array[Dictionary] = []
	for entry in data.get("mechanics", []):
		mechanic_arr.append(entry)
	def.mechanics = mechanic_arr

	def.unlock_condition = data.get("unlock_condition", {})
	def.progression = data.get("progression", {})

	return def

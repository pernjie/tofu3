# src/instances/card_instance.gd
class_name CardInstance
extends RefCounted

## Runtime instance of a card in the player's possession.
## Tracks location, enhancements, and temporary modifiers.

enum Location {
	DECK,
	HAND,
	DISCARD,
	SHOP,
	PLAYED,
	REMOVED,
}

## Enhancements one card can hold (2027-01-02): 1. Applying one (the shop, a pre-enhanced
## offer) gives a card 1. A Merge stacks the played card's enhancements onto the stall
## (BoardSystem._merge_stall), so a stall holds one set per card merged into it; the card
## limit never caps a stall. get_enhancement_limit() is the one gate (apply_enhancement,
## ShopSystem.get_eligible_cards): this base plus the "enhancement_limit" stat on the card's
## ModifierStack, the hook a future relic raises.
const DEFAULT_ENHANCEMENT_LIMIT: int = 1

var definition: CardDefinition
var instance_id: String
var location: Location = Location.DECK
var enhancements: Array = []  # Array[EnhancementDefinition]
var modifier_stack: ModifierStack
var skill_instances: Array  # Array of SkillInstance
var price_offset: int = 0  # Random shop price variance
var temporary_state: Dictionary = {}  # For "this card gains +1 this turn" effects


func _init(def: CardDefinition = null) -> void:
	instance_id = _generate_instance_id()
	modifier_stack = ModifierStack.new()
	skill_instances = []
	enhancements = []

	if def:
		definition = def
		_initialize_from_definition(def)


func _initialize_from_definition(def: CardDefinition) -> void:
	# Create skill instances for card skills
	for entry in def.skill_data:
		var skill_instance := SkillInstance.from_entry(entry, null)
		if skill_instance:
			skill_instances.append(skill_instance)


func get_card_type() -> String:
	return definition.card_type if definition else ""


func get_effective_price() -> int:
	var base_price = definition.get_price() if definition else 0
	var price = modifier_stack.calculate_stat("price", base_price) + price_offset
	return maxi(price, 1)


func get_effective_stat(stat_name: String, base_value: Variant) -> Variant:
	var value = modifier_stack.calculate_stat(stat_name, base_value)

	# Apply temporary state modifiers
	var bonus_key = stat_name + "_bonus"
	if temporary_state.has(bonus_key):
		value += temporary_state[bonus_key]

	return value


func get_enhancement_limit() -> int:
	return int(modifier_stack.calculate_stat("enhancement_limit", DEFAULT_ENHANCEMENT_LIMIT))


func apply_enhancement(enhancement: EnhancementDefinition) -> bool:
	## Apply an enhancement to this card. Returns false if ineligible.
	if get_card_type() != "stall":
		return false
	if not enhancement.can_apply_to(definition as StallDefinition):
		return false
	if enhancements.size() >= get_enhancement_limit():
		return false
	enhancements.append(enhancement)
	return true


func get_enhanced_stat_preview(stat_name: String, base_value: Variant) -> Variant:
	## Preview what a stat would be after enhancement modifiers are applied.
	## For tooltip/display only — not part of the runtime stat pipeline.
	var value = base_value
	for enhancement in enhancements:
		for mod in enhancement.stat_modifiers:
			if mod.get("stat", "") == stat_name:
				var op: String = mod.get("operation", "add")
				var mod_value = mod.get("value", 0)
				match op:
					"add":
						value += mod_value
					"multiply":
						value *= mod_value
					"set":
						value = mod_value
					"add_final":
						value += mod_value
	return value


func get_enhancement_ids() -> Array[String]:
	## Return enhancement IDs for serialization.
	var ids: Array[String] = []
	for enhancement in enhancements:
		ids.append(enhancement.id)
	return ids


func load_enhancements_from_ids(ids: Array) -> void:
	## Restore enhancements from saved ID array.
	enhancements = []
	for id in ids:
		var def = ContentRegistry.get_definition("enhancements", id)
		if def:
			enhancements.append(def)


func get_location_string() -> String:
	match location:
		Location.DECK: return "deck"
		Location.HAND: return "hand"
		Location.DISCARD: return "discard"
		Location.SHOP: return "shop"
		Location.PLAYED: return "played"
		Location.REMOVED: return "removed"
	return "unknown"


func clear_temporary_state() -> void:
	temporary_state.clear()


func _generate_instance_id() -> String:
	return IdGenerator.next_id("card")

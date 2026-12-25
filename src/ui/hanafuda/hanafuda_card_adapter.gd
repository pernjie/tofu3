class_name HanafudaCardAdapter
extends RefCounted

## Maps live cards (CardInstance + its definition) to the Tall Hanafuda card view model
## (the spec dictionary drawn by hanafuda_card.gd) and to the hover keyword stack rows.
## No look-dev data: every number comes from the card's tier-1 definition data with its
## enhancements applied (CardInstance.get_enhanced_stat_preview), like the old CardDisplay.
##
## Spec keys: name, kind (product / service / relic / spell), text, bold (keyword prefix),
## charms (enhancement lantern-tags), targeted, drag_hint and, for stalls, the fixed 4-slot
## stat row: need, value ("*" = dynamic), price, amount (stock / capacity), turns ("—" = no
## auto-restock). See docs/art-direction.md, "Tall Hanafuda cards & hand UI".

const DYNAMIC_VALUE: String = "*"
const NO_RESTOCK: String = "—"
## Enhancement -> charm drawn on the card (and lantern hung on the 3D stall). Only the Fresh
## (jade leaf) and Exotic (amber star) emblems are designed; every other enhancement falls
## back to FALLBACK_CHARM until it gets its own emblem.
const CHARMS: Dictionary = {"healthy": "fresh", "economical": "exotic"}
const FALLBACK_CHARM: String = "fresh"
const ROWS: Dictionary = {
	"product": ["Product Stall", "Sells from stock; restocks on a timer."],
	"service": ["Service Stall", "Holds guests for several turns."],
	"bulk": ["Bulk", "Waits for a full crowd, then serves them all."],
	"dynamic": ["Dynamic  *", "Value changes with the street around it."],
	"no_restock": ["No Restock", "Never restocks on its own."],
	"relic": ["Relic", "Placed on a slot; never serves guests."],
	"instant": ["Instant", "Resolves the moment it is played."],
}
const SPELL_LINES: Dictionary = {
	"none": "Cast once, then discarded.",
	"stall": "Cast on a stall, then discarded.",
	"tile": "Cast on a street tile, then discarded.",
	"guest": "Cast on a guest, then discarded.",
}
const MERGE_LINE: String = "Play onto a matching stall to upgrade it."


static func spec_for(card: CardInstance) -> Dictionary:
	var def := card.definition
	var spec := {"name": def.get_display_name(), "text": def.get_description().replace("\n", " ")}
	var bold: Array[String] = []
	if is_instant(def):
		bold.append("Instant.")
	if def is StallDefinition:
		_fill_stall(spec, card, def as StallDefinition, bold)
	elif def is RelicDefinition:
		spec["kind"] = "relic"
		spec["targeted"] = true
	elif def is SpellDefinition:
		var spell := def as SpellDefinition
		spec["kind"] = "spell"
		spec["targeted"] = spell.target_type != "none"
		if not spec["targeted"]:
			spec["drag_hint"] = "Release to cast"
	spec["bold"] = " ".join(bold)
	return spec


## [[header, line], ...] for the hover stack: card type first, then keywords, enhancements
## and (stalls) a Merge preview when a matching upgradeable stall stands on the street.
static func tooltip_rows(card: CardInstance, street_stalls: Array = []) -> Array:
	var def := card.definition
	var rows: Array = []
	if def is StallDefinition:
		var stall_def := def as StallDefinition
		var spec := spec_for(card)
		rows.append(ROWS["product"] if stall_def.operation_model == "product" else ROWS["service"])
		if stall_def.operation_model == "bulk_service":
			rows.append(ROWS["bulk"])
		if spec.get("value") == DYNAMIC_VALUE:
			rows.append(ROWS["dynamic"])
		if spec.get("turns") == NO_RESTOCK:
			rows.append(ROWS["no_restock"])
	elif def is RelicDefinition:
		rows.append(ROWS["relic"])
	elif def is SpellDefinition:
		rows.append(["Spell", SPELL_LINES.get((def as SpellDefinition).target_type, SPELL_LINES["none"])])
	if is_instant(def):
		rows.append(ROWS["instant"])
	for enhancement: EnhancementDefinition in card.enhancements:
		rows.append([enhancement.get_display_name(), enhancement.get_description()])
	var merge_tier := merge_target_tier(card, street_stalls)
	if merge_tier > 0:
		rows.append(["Merge → Tier %d" % (merge_tier + 1), MERGE_LINE])
	return rows


## Lowest tier among the street's stalls this card can merge into (same stall, below the
## top tier), or 0 when there is none.
static func merge_target_tier(card: CardInstance, street_stalls: Array) -> int:
	if not card.definition is StallDefinition:
		return 0
	var best := 0
	for stall: StallInstance in street_stalls:
		if stall.definition.id == card.definition.id and stall.can_upgrade():
			best = stall.current_tier if best == 0 else mini(best, stall.current_tier)
	return best


## "Instant." keyword: cards tagged "instant" (none in the data yet; design doc "Instant tag").
static func is_instant(def: CardDefinition) -> bool:
	return "instant" in def.tags


static func charm_for(enhancement: EnhancementDefinition) -> String:
	return CHARMS.get(enhancement.id, FALLBACK_CHARM)


static func _fill_stall(spec: Dictionary, card: CardInstance, def: StallDefinition, bold: Array[String]) -> void:
	var product := def.operation_model == "product"
	spec["kind"] = "product" if product else "service"
	spec["targeted"] = true
	spec["need"] = def.need_type if def.need_type in ["food", "joy"] else "any"
	var charms: Array = []
	for enhancement: EnhancementDefinition in card.enhancements:
		charms.append(charm_for(enhancement))
	spec["charms"] = charms
	if def.operation_model == "bulk_service":
		bold.append("Bulk.")
	if def.tiers.is_empty():
		return
	var tier: StallTierData = def.tiers[0]
	var value: int = card.get_enhanced_stat_preview("value", tier.value)
	spec["value"] = DYNAMIC_VALUE if tier.value == 0 else str(value)
	spec["price"] = str(card.get_enhanced_stat_preview("cost_to_guest", tier.cost_to_guest))
	if product:
		spec["amount"] = str(card.get_enhanced_stat_preview("restock_amount", tier.restock_amount))
		var turns: int = card.get_enhanced_stat_preview("restock_duration", tier.restock_duration)
		spec["turns"] = str(turns) if tier.auto_restock else NO_RESTOCK
	else:
		spec["amount"] = str(card.get_enhanced_stat_preview("capacity", tier.capacity))
		spec["turns"] = str(card.get_enhanced_stat_preview("service_duration", tier.service_duration))

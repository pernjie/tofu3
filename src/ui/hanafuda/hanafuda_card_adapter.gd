class_name HanafudaCardAdapter
extends RefCounted

## Maps live cards (CardInstance + its definition) to the Tall Hanafuda card view model
## (the spec dictionary drawn by hanafuda_card.gd) and to the hover keyword stack rows.
## No look-dev data: every number comes from the card's definition data at the Tier placing
## it builds (CardInstance.get_placement_tier_data: Tier 1, or higher with Flagship) with its
## enhancements applied (CardInstance.get_enhanced_stat_preview), like the old CardDisplay.
##
## Spec keys: name, kind (product / service / relic / spell / imp), text, bold (keyword prefix),
## charms (enhancement lantern-tags), targeted, drag_hint and, for stalls, the fixed 4-slot
## stat row: need, fulfillment ("*" = dynamic), price, amount (stock / capacity), turns ("—" = no
## auto-restock). See docs/art-direction.md, "Tall Hanafuda cards & hand UI".

const DYNAMIC_FULFILLMENT: String = "*"
const NO_RESTOCK: String = "—"
## Emblems of the lantern-tag charms drawn on a card, one charm per enhancement in the order
## gained. Only the Fresh (jade leaf) and Exotic (amber star) emblems are designed, so, like the
## 3D eave lanterns (StreetStall), the charms alternate them in hook order until each
## enhancement has its own (docs/art-direction.md, "Enhancements: hanging eave lanterns").
const CHARM_EMBLEMS: Array[String] = ["fresh", "exotic"]
const ROWS: Dictionary = {
	"product": ["Stocked Stall", "Sells from stock; restocks on a timer."],
	"service": ["Service Stall", "Holds guests for several turns."],
	"bulk": ["Crowd", "Waits for a full crowd, then serves them all."],
	"dynamic": ["Dynamic  *", "Fulfillment changes with the street around it."],
	"no_restock": ["No Restock", "Never restocks on its own."],
	"relic": ["Relic", "Placed on a slot; never serves guests."],
	"imp": ["Imp", "Played on one of your stalls; stays until the Night ends. A new Imp replaces it."],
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
	elif def is ImpDefinition:
		spec["kind"] = "imp"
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
		if spec.get("fulfillment") == DYNAMIC_FULFILLMENT:
			rows.append(ROWS["dynamic"])
		if spec.get("turns") == NO_RESTOCK:
			rows.append(ROWS["no_restock"])
	elif def is RelicDefinition:
		rows.append(ROWS["relic"])
	elif def is ImpDefinition:
		rows.append(ROWS["imp"])
	elif def is SpellDefinition:
		rows.append(["Spell", SPELL_LINES.get((def as SpellDefinition).target_type, SPELL_LINES["none"])])
	if is_instant(def):
		rows.append(ROWS["instant"])
	rows.append_array(enhancement_rows(card.enhancements))
	for row: Array in status_rows(def):
		if row not in rows:
			rows.append(row)
	var merge_tier := merge_target_tier(card, street_stalls)
	if merge_tier > 0:
		rows.append(["Merge → Tier %d" % (merge_tier + 1), MERGE_LINE])
	return rows


## Status keyword rows ([[display name, description], ...]) for every status the card applies
## or names in its text, in tier then skill order, each status once (Moonlit's three tier ids
## share one name). Applied statuses come from the data: apply_status / spawn effects and aura
## parameters (status_id, status_effect_id), resolved through the skill entry's overrides.
## Hidden statuses (StatusEffectDefinition.hidden) never get a row.
static func status_rows(def: BaseDefinition) -> Array:
	var ids: Array[String] = []
	var entries: Array = []
	if def is StallDefinition:
		for tier: StallTierData in (def as StallDefinition).tiers:
			entries.append_array(tier.skill_data)
	elif "skill_data" in def:
		entries.append_array(def.get("skill_data"))
	for entry: Variant in entries:
		var skill_id: String = entry if entry is String else str((entry as Dictionary).get("skill_id", ""))
		var overrides: Dictionary = {} if entry is String else (entry as Dictionary).get("parameters", {})
		var skill := ContentRegistry.get_definition("skills", skill_id) as SkillDefinition
		if skill == null:
			continue
		for status_id: String in _skill_status_ids(skill, overrides):
			if status_id not in ids:
				ids.append(status_id)
	var text := def.get_description()
	var statuses: Dictionary = ContentRegistry.status_effects
	for status_id: String in statuses:
		var status := statuses[status_id] as StatusEffectDefinition
		if status and not status.hidden and status_id not in ids and _mentions(text, status.get_display_name()):
			ids.append(status_id)
	var rows: Array = []
	var seen: Array[String] = []
	for status_id: String in ids:
		var status := ContentRegistry.get_definition("status_effects", status_id) as StatusEffectDefinition
		if status == null or status.hidden:
			continue
		var status_name := status.get_display_name()
		if status_name in seen:
			continue
		seen.append(status_name)
		rows.append([status_name, status.get_description()])
	return rows


## Hover rows for the statuses currently on a guest or stall: [[name, description], ...],
## with the stack count after the name when it is above 1. Hidden statuses are left out.
## [[header, line], ...] for a set of enhancements (a card's, or a Merged stall's stacked set):
## one row per enhancement in the order gained, copies folded into one "Name ×N" row, then a
## row for each status their text names (Cozy: Warm), like a card's own status rows.
static func enhancement_rows(enhancements: Array) -> Array:
	var copies: Dictionary = {}  # EnhancementDefinition -> count, in the order first gained
	for enhancement: EnhancementDefinition in enhancements:
		copies[enhancement] = copies.get(enhancement, 0) + 1
	var rows: Array = []
	var explained: Array = []
	for enhancement: EnhancementDefinition in copies:
		var header := enhancement.get_display_name()
		if copies[enhancement] > 1:
			header += " ×%d" % copies[enhancement]
		rows.append([header, enhancement.get_description().replace("\n", " ")])
		for row: Array in status_rows(enhancement):
			if row not in explained:
				explained.append(row)
	rows.append_array(explained)
	return rows


static func active_status_rows(entity: BaseInstance) -> Array:
	var rows: Array = []
	if entity == null:
		return rows
	for effect: Variant in entity.status_effects:
		var instance := effect as StatusEffectInstance
		if instance == null or instance.definition == null or instance.definition.hidden:
			continue
		var status_name := instance.definition.get_display_name()
		if instance.stacks > 1:
			status_name += " %d" % instance.stacks
		rows.append([status_name, instance.definition.get_description()])
	return rows


## Hover text for when an entity's periodic skill ("Every N turns: ...") next fires, from
## SkillInstance.get_turns_until_trigger() (the generic countdown; no condition type or
## card is named here): "next this turn", "next in 1 turn", "next in 2 turns". "" when
## the entity has no periodic skill.
static func countdown_text(entity: BaseInstance) -> String:
	if entity == null:
		return ""
	for skill: SkillInstance in entity.skill_instances:
		var turns := skill.get_turns_until_trigger()
		if turns == 0:
			return "next this turn"
		if turns > 0:
			return "next in %d %s" % [turns, "turn" if turns == 1 else "turns"]
	return ""


static func _skill_status_ids(skill: SkillDefinition, overrides: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var raw: Array = []
	for effect: Dictionary in skill.effects:
		for key: String in ["status_id", "status_effect_id"]:
			if effect.has(key):
				raw.append(effect[key])
	for key: String in ["status_id", "status_effect_id"]:
		if skill.parameters.has(key):
			raw.append(overrides.get(key, skill.get_parameter_default(key)))
	for value: Variant in raw:
		if not value is String:
			continue
		var status_id: String = value
		if SkillParams.is_reference(status_id):
			var param := SkillParams.reference_name(status_id)
			var resolved: Variant = overrides.get(param, skill.get_parameter_default(param))
			status_id = str(resolved) if resolved != null else ""
		if not status_id.is_empty() and status_id not in found:
			found.append(status_id)
	return found


## True when text contains word as a whole word.
static func _mentions(text: String, word: String) -> bool:
	if word.is_empty():
		return false
	var from := 0
	while true:
		var at := text.find(word, from)
		if at < 0:
			return false
		var before := text[at - 1] if at > 0 else " "
		var after_i := at + word.length()
		var after := text[after_i] if after_i < text.length() else " "
		if not _is_word_char(before) and not _is_word_char(after):
			return true
		from = at + 1
	return false


static func _is_word_char(c: String) -> bool:
	return c.to_lower() != c.to_upper() or c.is_valid_int()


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


static func _fill_stall(spec: Dictionary, card: CardInstance, def: StallDefinition, bold: Array[String]) -> void:
	var product := def.operation_model == "product"
	spec["kind"] = "product" if product else "service"
	spec["targeted"] = true
	spec["need"] = def.need_type if def.need_type in ["food", "joy"] else "any"
	var charms: Array = []
	for i in card.enhancements.size():
		charms.append(CHARM_EMBLEMS[i % CHARM_EMBLEMS.size()])
	spec["charms"] = charms
	if def.operation_model == "bulk_service":
		bold.append("Crowd.")
	var tier := card.get_placement_tier_data()
	if tier == null:
		return
	spec["text"] = def.get_tier_description(tier).replace("\n", " ")
	var fulfillment: int = card.get_enhanced_stat_preview("fulfillment", tier.fulfillment)
	spec["fulfillment"] = DYNAMIC_FULFILLMENT if tier.fulfillment == 0 else str(fulfillment)
	spec["price"] = str(card.get_enhanced_stat_preview("cost_to_guest", tier.cost_to_guest))
	if product:
		spec["amount"] = str(card.get_enhanced_stat_preview("restock_amount", tier.restock_amount))
		var turns: int = card.get_enhanced_stat_preview("restock_duration", tier.restock_duration)
		spec["turns"] = str(turns) if tier.auto_restock else NO_RESTOCK
	else:
		spec["amount"] = str(card.get_enhanced_stat_preview("capacity", tier.capacity))
		spec["turns"] = str(card.get_enhanced_stat_preview("service_duration", tier.service_duration))

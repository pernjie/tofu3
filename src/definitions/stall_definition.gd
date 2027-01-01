class_name StallDefinition extends CardDefinition

## How many Imps a stall holds when its JSON sets no "max_imps".
const DEFAULT_MAX_IMPS: int = 1

var operation_model: String  # product, service, bulk_service
var need_type: String  # food, joy
var tiers: Array[StallTierData]
var placement_restriction: String
## How many Imps this stall holds at once ("max_imps"); another Imp played on it replaces
## its oldest (ImpSystem). 0 = no Imp can be played on it.
var max_imps: int = DEFAULT_MAX_IMPS
var sprite_sheet: String
var animations: Dictionary


func get_explicit_description() -> String:
	## Returns the explicit description only (no auto-generation from skills).
	return super.get_description()


func get_description() -> String:
	# Card text at the printed tier (cards always sit in the deck at tier 1)
	if tiers.is_empty():
		return get_explicit_description()
	return get_tier_description(tiers[0])


func get_tier_description(tier_data: StallTierData) -> String:
	## Card text at one tier: the explicit description if set, else that tier's
	## skill text with the tier's parameters filled in (e.g. Zen Garden +1/+2/+3)
	## and area ranges at their live reach (AreaOfEffect.get_range_bonus).
	var explicit := get_explicit_description()
	if explicit:
		return explicit
	return SkillDefinition.describe_entries(tier_data.skill_data, AreaOfEffect.get_range_bonus())


static func from_dict(data: Dictionary) -> StallDefinition:
	var def = StallDefinition.new()
	def._populate_from_dict(data)
	def._populate_card_fields(data)

	def.operation_model = data.get("operation_model", "product")
	def.need_type = data.get("need_type", "")
	var restriction = data.get("placement_restriction")
	def.placement_restriction = restriction if restriction != null else ""
	def.max_imps = int(data.get("max_imps", DEFAULT_MAX_IMPS))
	def.sprite_sheet = data.get("sprite_sheet", "")
	def.animations = data.get("animations", {})

	var tiers_arr: Array[StallTierData] = []
	for tier_data in data.get("tiers", []):
		tiers_arr.append(StallTierData.from_dict(tier_data))
	def.tiers = tiers_arr

	return def

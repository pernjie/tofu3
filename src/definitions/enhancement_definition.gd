class_name EnhancementDefinition extends BaseDefinition

var shopable: bool
var hero_id: String  # Empty string = neutral (available to all heroes)
## Modifiers on the stall built from the card (StallInstance.add_enhancements).
var stat_modifiers: Array[Dictionary]
## Modifiers on the card itself, the rules of playing it (CardInstance.get_card_stat), same
## entry shape as stat_modifiers: "place_play_cost" / "merge_play_cost" (Pop-up: placing
## uses no play) and "place_tier" (Flagship: placed 1 Tier higher). They act when the card
## is played; on the stall afterwards (a Merge stacks the enhancement) they do nothing.
var card_modifiers: Array[Dictionary]
## { "operation_models": Array[String], "need_types": Array[String],
##   "min_stats": { stat_name: int }, "min_tiers": int }
## operation_models: the stall types it fits (empty = every stall), e.g. Grand
## ["service"] leaves out Crowds, where a bigger Crowd fills more slowly.
## need_types: the printed need types it fits ("food", "joy", "any"; empty = every need),
## e.g. Fragrant ["food"], Family ["joy"]. A need shifted at runtime (Silk Market's Midnight
## shift) doesn't change the fit: the enhancement stays on the card for every Night.
## min_stats: the stall's printed stat must be at least this value at every
## tier (enhancements carry through Merges), e.g. Bargain needs a Fee to lower.
## min_tiers: the stall must have at least this many Tiers, e.g. Flagship needs a Tier
## above the first.
var applicable_to: Dictionary
var added_skills: Array[String]


func get_price() -> int:
	return RARITY_PRICES.get(rarity, 0)


func get_description() -> String:
	## The card text: description with each "{param}" token filled from its added skills'
	## parameters (SkillDefinition.fill_parameters), area ranges at their live reach
	## (AreaOfEffect.get_range_bonus), so Lively's "within {range} tiles" follows Conch.
	var text := super.get_description()
	for skill_id in added_skills:
		var skill_def := ContentRegistry.get_definition("skills", skill_id) as SkillDefinition
		if skill_def:
			text = skill_def.fill_parameters(text, {}, AreaOfEffect.get_range_bonus())
	return text


func can_apply_to(stall_def: StallDefinition) -> bool:
	## Whether this enhancement is a valid target for the stall: the operation
	## model and the printed need type are allowed, the stall has min_tiers Tiers and every
	## min_stats floor holds at every tier. The single eligibility rule for shop targets,
	## pre-enhanced rolls and CardInstance.
	if not stall_def:
		return false
	var allowed_models: Array = applicable_to.get("operation_models", [])
	if not allowed_models.is_empty() and stall_def.operation_model not in allowed_models:
		return false
	var allowed_needs: Array = applicable_to.get("need_types", [])
	if not allowed_needs.is_empty() and stall_def.need_type not in allowed_needs:
		return false
	if stall_def.tiers.size() < int(applicable_to.get("min_tiers", 0)):
		return false
	var min_stats: Dictionary = applicable_to.get("min_stats", {})
	for stat_name in min_stats:
		var floor_value: int = int(min_stats[stat_name])
		for tier_data in stall_def.tiers:
			var stat_value: Variant = tier_data.get(stat_name)
			if stat_value == null:
				push_warning("Enhancement %s: unknown min_stats stat '%s'" % [id, stat_name])
				return false
			if int(stat_value) < floor_value:
				return false
	return true


static func from_dict(data: Dictionary) -> EnhancementDefinition:
	var def = EnhancementDefinition.new()
	def._populate_from_dict(data)

	def.shopable = data.get("shopable", true)
	def.hero_id = data.get("hero_id", "")
	def.applicable_to = data.get("applicable_to", {})
	def.added_skills = Array(data.get("added_skills", []), TYPE_STRING, "", null)

	def.stat_modifiers = _parse_modifiers(data.get("stat_modifiers", []))
	def.card_modifiers = _parse_modifiers(data.get("card_modifiers", []))

	return def


static func _parse_modifiers(entries: Array) -> Array[Dictionary]:
	var mods: Array[Dictionary] = []
	for mod in entries:
		mods.append(mod)
	return mods

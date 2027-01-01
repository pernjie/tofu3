class_name GuestDefinition extends BaseDefinition

var base_needs: Dictionary  # { "food": 3, "joy": 1 }
var base_money: int
var movement_speed: int = 1
var skill_data: Array[Dictionary]  # [{ "skill_id": "...", "parameters": {...} }, ...]
var sprite_sheet: String
var animations: Dictionary
var tier: int = 1
var is_core_guest: bool = true
var is_boss: bool = false
var is_mythical_beast: bool = false
var spawn_at_exit: bool = false
var move_direction: String = "forward"  # "forward" or "reverse"
## Bosses: the locales/en.csv key of the Hub kōsatsu notice announcing it ("{name}", "{night}");
## "" = the default wording (BossNotice). Display only: no rule reads it.
var boss_notice_key: String = ""


static func from_dict(data: Dictionary) -> GuestDefinition:
	var def = GuestDefinition.new()
	def._populate_from_dict(data)

	var base_stats = data.get("base_stats", {})
	def.base_needs = base_stats.get("needs", {})
	def.base_money = base_stats.get("money", 0)
	def.movement_speed = base_stats.get("movement_speed", 1)

	def.tier = data.get("tier", 1)
	def.sprite_sheet = data.get("sprite_sheet", "")
	def.animations = data.get("animations", {})
	def.is_core_guest = data.get("is_core_guest", true)
	def.is_boss = data.get("is_boss", false)
	def.is_mythical_beast = data.get("is_mythical_beast", false)
	def.spawn_at_exit = data.get("spawn_at_exit", false)
	def.move_direction = data.get("move_direction", "forward")
	def.boss_notice_key = data.get("boss_notice_key", "")

	var skills_data = data.get("skills", [])
	var skill_data_arr: Array[Dictionary] = []
	for skill in skills_data:
		if skill is Dictionary:
			skill_data_arr.append(skill)
		elif skill is String:
			skill_data_arr.append({ "skill_id": skill })
	def.skill_data = skill_data_arr

	return def


func get_description() -> String:
	var explicit := super.get_description()
	if explicit:
		return explicit

	# Auto-concat skill descriptions (same pattern as CardDefinition), area ranges
	# at their live reach
	return SkillDefinition.describe_entries(skill_data, AreaOfEffect.get_range_bonus())


func has_skill_condition(condition_type: String) -> bool:
	## Whether any of this guest's skills has a condition of `condition_type`
	## (SkillDefinition.uses_condition).
	for entry: Dictionary in skill_data:
		var skill_def := ContentRegistry.get_definition("skills", entry.get("skill_id", "")) as SkillDefinition
		if skill_def and skill_def.uses_condition(condition_type):
			return true
	return false

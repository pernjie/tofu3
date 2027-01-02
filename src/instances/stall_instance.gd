# src/instances/stall_instance.gd
class_name StallInstance
extends BaseInstance

## Runtime instance of a stall placed on the board.
## Tracks tier, stock, occupants, and enhancements.

enum BulkPhase { IDLE, WAITING, SERVING }

## The fewest turns a serve can take once modifiers apply (Express): get_service_duration.
const MIN_SERVICE_DURATION: int = 1

var current_tier: int = 1
var tile = null  # Tile reference
var board_position: Vector2i = Vector2i.ZERO  # Position on board
var enhancements: Array = []  # Array[EnhancementDefinition]

# Product stall state
var current_stock: int = 0
var restock_cooldown: int = 0

# Service stall state
var current_occupants: Array = []  # Array of GuestInstance

# Bulk service state
var bulk_phase: BulkPhase = BulkPhase.IDLE

# Runtime override for need_type (set by skills like silk_market_midnight_shift)
var need_type_override: String = ""

# Whether any guest has been served here since the stall was built. Set by ServeResolver
# on the stall's first unblocked serve, a Fulfillment-0 or Bewitched-zeroed one too (a blocked
# serve leaves it), and never cleared: not by upgrade() (Merge, Roof Raising), not by a
# Restock. Read through is_unserved() (the stall_unserved condition).
var has_served: bool = false


func _init(def: StallDefinition = null, p_enhancements: Array = [], start_tier: int = 1) -> void:
	## p_enhancements: the placed card's enhancements (BoardSystem.place_stall). They apply
	## before the starting Stock is filled, so it is the enhanced max Stock (Wholesale).
	## start_tier: the Tier it is built at (CardInstance.get_placement_tier: Flagship), clamped
	## to the stall's Tiers. The stall is built straight at that Tier (its skills, stats and
	## Stock), not upgraded into it: no Merge happened, so nothing of upgrade() runs.
	super._init(def)
	if def:
		_initialize_from_definition(def, p_enhancements, start_tier)


func _initialize_from_definition(def: StallDefinition, p_enhancements: Array, start_tier: int) -> void:
	current_tier = clampi(start_tier, 1, maxi(def.tiers.size(), 1))

	# Create skill instances from tier data
	var tier_data = get_current_tier_data()
	if tier_data:
		_build_skills_from_tier(tier_data)

	add_enhancements(p_enhancements)

	# Initialize stock for product stalls: the max Stock, enhancements included
	if def.operation_model == "product":
		current_stock = get_restock_amount()


func _build_skills_from_tier(tier_data: StallTierData) -> void:
	## Build skill instances from a tier's skill_data array.
	for entry in tier_data.skill_data:
		var skill_instance := SkillInstance.from_entry(entry, self)
		if skill_instance:
			skill_instances.append(skill_instance)


func get_entity_type() -> String:
	return "stall"


func get_stall_definition() -> StallDefinition:
	return definition as StallDefinition


func get_current_tier_data() -> StallTierData:
	var stall_def = get_stall_definition()
	if stall_def and stall_def.tiers.size() >= current_tier:
		return stall_def.tiers[current_tier - 1]
	return null


func get_operation_model() -> String:
	var stall_def = get_stall_definition()
	return stall_def.operation_model if stall_def else "product"


func get_need_type() -> String:
	if not need_type_override.is_empty():
		return need_type_override
	var stall_def = get_stall_definition()
	return stall_def.need_type if stall_def else "food"


func resolve_need_type_for_guest(guest: GuestInstance) -> String:
	## Resolve the actual need type to fulfill for a specific guest.
	## For "any" stalls, randomly picks one of the guest's unfulfilled needs.
	var need_type = get_need_type()
	if need_type != "any":
		return need_type
	var unfulfilled: Array[String] = []
	for type in guest.current_needs:
		if guest.get_remaining_need(type) > 0:
			unfulfilled.append(type)
	if unfulfilled.is_empty():
		return ""
	return GameRng.pick_random(GameRng.EFFECTS, unfulfilled)


func get_cost_to_guest() -> int:
	var tier_data = get_current_tier_data()
	var base_cost = tier_data.cost_to_guest if tier_data else 0
	return maxi(get_stat("cost_to_guest", base_cost), 0)


func get_fulfillment() -> int:
	## Get how much need this stall fulfills.
	var tier_data = get_current_tier_data()
	var base_value = tier_data.fulfillment if tier_data else 0
	return maxi(get_stat("fulfillment", base_value), 0)


func get_max_imps() -> int:
	## How many Imps this stall holds at once (StallDefinition.max_imps, as the "max_imps"
	## stat). ImpSystem replaces the oldest when another is played on a full stall.
	var stall_def := definition as StallDefinition
	var base := stall_def.max_imps if stall_def else StallDefinition.DEFAULT_MAX_IMPS
	return maxi(get_stat("max_imps", base), 0)


func get_capacity() -> int:
	## For service stalls: max simultaneous guests.
	var tier_data = get_current_tier_data()
	var base = tier_data.capacity if tier_data else 1
	return maxi(get_stat("capacity", base), 0)


func get_service_duration() -> int:
	## For service stalls: turns to complete service. Modifiers (Express) never take it below
	## MIN_SERVICE_DURATION; a printed duration already below it (a Stocked tier's 0) stays.
	var tier_data = get_current_tier_data()
	var base: int = tier_data.service_duration if tier_data else 1
	return maxi(get_stat("service_duration", base), mini(base, MIN_SERVICE_DURATION))


func get_restock_amount() -> int:
	## For product stalls: the max Stock, what a Restock refills to (enhancements and
	## statuses included). Placing, a Merge (upgrade) and every Restock read it.
	var tier_data = get_current_tier_data()
	var base = tier_data.restock_amount if tier_data else 0
	return maxi(get_stat("restock_amount", base), 0)


func get_restock_duration() -> int:
	## For product stalls: turns of cooldown before auto-restock.
	var tier_data = get_current_tier_data()
	var base = tier_data.restock_duration if tier_data else 0
	return maxi(get_stat("restock_duration", base), 0)


func add_enhancements(enhancement_list: Array, register_with_trigger_system: bool = false) -> void:
	## Add enhancements to this stall: they join `enhancements` (copies stack: two Bargains
	## are -2 Fee) and apply their modifiers and skills. On placement the constructor calls it
	## before the starting Stock; a Merge (BoardSystem._merge_stall) calls it before the
	## upgrade, with register_with_trigger_system=true as the stall's skills are already
	## registered. Neither refills Stock itself: the Stock fill that follows reads the
	## enhanced max Stock.
	enhancements.append_array(enhancement_list)
	_inject_enhancement_modifiers(enhancement_list)
	_register_enhancement_skills(enhancement_list, register_with_trigger_system)


func _inject_enhancement_modifiers(enhancement_list: Array) -> void:
	## Convert enhancement stat_modifiers to StatModifier objects and add to modifier_stack.
	for enhancement in enhancement_list:
		for mod_dict in enhancement.stat_modifiers:
			modifier_stack.add_modifier(StatModifier.from_dict(mod_dict, enhancement))


func _register_enhancement_skills(enhancement_list: Array, register_with_trigger_system: bool = false) -> void:
	## Instantiate skills granted by enhancements and add to skill_instances.
	## If register_with_trigger_system is true, also register with TriggerSystem directly
	## (used for upgrade merge when entity skills are already registered).
	var trigger_system = _get_trigger_system() if register_with_trigger_system else null
	for enhancement in enhancement_list:
		for skill_id in enhancement.added_skills:
			var skill_instance := SkillInstance.from_id(skill_id, self)
			if skill_instance:
				skill_instances.append(skill_instance)
				if trigger_system:
					trigger_system.register_skill(skill_instance)


func can_serve_guest(guest: GuestInstance) -> bool:
	## Check if this stall can serve the given guest: everything in
	## can_serve_guest_ignoring_fee, and the guest can afford the live Fee.
	## Read-only: TurnSystem fires on_pre_fee_check (Money Toad) before it calls this
	## for an entry or another round (TurnSystem._passes_fee_check).
	if not can_serve_guest_ignoring_fee(guest):
		return false
	return guest.can_afford(get_cost_to_guest())


func can_serve_guest_ignoring_fee(guest: GuestInstance) -> bool:
	## Whether this stall could serve the guest if the Fee were no object: the guest
	## needs what it serves (serves_need_of), and it has room (has_room_for: Stock, a seat).
	## Read-only.
	return serves_need_of(guest) and has_room_for(guest)


func serves_need_of(guest: GuestInstance) -> bool:
	## Whether the guest has a need left that this stall serves ("any" matches any unfulfilled
	## need). Read-only.
	if not get_stall_definition():
		return false
	var need_type = get_need_type()
	if need_type == "any":
		for type in guest.current_needs:
			if guest.get_remaining_need(type) > 0:
				return true
		return false
	return guest.get_remaining_need(need_type) > 0


func has_room_for(guest: GuestInstance) -> bool:
	## Whether this stall can take the guest in now, its need and Fee aside: Stock (Stocked), a
	## seat (Service), a seat while not mid-serve (Crowd). "Full or out of Stock" when false
	## (the entry wait, EntryWait). Read-only.
	var stall_def = get_stall_definition()
	if not stall_def:
		return false
	match stall_def.operation_model:
		"product":
			return current_stock > 0
		"service":
			return has_seat_for(guest)
		"bulk_service":
			return has_seat_for(guest) and bulk_phase != BulkPhase.SERVING
	return true


func has_seat_for(guest: GuestInstance) -> bool:
	## Whether this stall has a seat for the guest: fewer other occupants than its
	## capacity. A guest already seated here keeps their own seat, so a guest starting
	## another round (repeat_service) is checked like a guest entering an empty seat.
	var taken: int = current_occupants.size()
	if guest in current_occupants:
		taken -= 1
	return taken < get_capacity()


func use_stock(amount: int = 1) -> bool:
	## Consume stock. Returns true if stock just depleted (was > 0, now 0).
	var old_stock = current_stock
	current_stock = maxi(current_stock - amount, 0)

	# Start restock cooldown when stock depletes
	var just_depleted = old_stock > 0 and current_stock == 0
	if just_depleted:
		var tier_data = get_current_tier_data()
		var duration = get_restock_duration()
		if tier_data and tier_data.auto_restock and duration > 0:
			restock_cooldown = duration

	return just_depleted


func is_restocking() -> bool:
	## A Stocked stall out of Stock and waiting for its Restock countdown
	## (restock_cooldown, set by use_stock when it runs out). A stall that never
	## Restocks on its own (auto_restock off, e.g. Paper Offerings) is sold out, not
	## restocking.
	return get_operation_model() == "product" and current_stock <= 0 and restock_cooldown > 0


func is_unserved() -> bool:
	## No guest served here yet since the stall was built (has_served).
	return not has_served


func restock() -> void:
	current_stock = get_restock_amount()


func can_upgrade() -> bool:
	var stall_def = get_stall_definition()
	if not stall_def:
		return false
	return current_tier < stall_def.tiers.size()


func upgrade() -> bool:
	if can_upgrade():
		# Separate enhancement- and status-granted skills (an Imp's, a spot's) from tier
		# skills: a Merge keeps them, with their statuses
		var enhancement_skill_ids: Dictionary = {}
		for enhancement in enhancements:
			for skill_id in enhancement.added_skills:
				enhancement_skill_ids[skill_id] = true
		var kept_skills: Array = []
		var tier_skills: Array = []
		for skill in skill_instances:
			if skill.granted_by_status_id or (skill.definition and enhancement_skill_ids.has(skill.definition.id)):
				kept_skills.append(skill)
			else:
				tier_skills.append(skill)

		# Snapshot old tier skills by skill_id for diffing
		var old_skills_by_id: Dictionary = {}
		for skill in tier_skills:
			if skill.definition:
				old_skills_by_id[skill.definition.id] = skill

		current_tier += 1

		# Refresh stock for product stalls (new tier may have more stock)
		if get_operation_model() == "product":
			current_stock = get_restock_amount()
			restock_cooldown = 0  # Reset cooldown

		# Rebuild skills from new tier
		var new_tier_data = get_current_tier_data()
		var new_skill_instances: Array = []

		if new_tier_data:
			for entry in new_tier_data.skill_data:
				var skill_id = entry.get("skill_id", "")

				if old_skills_by_id.has(skill_id):
					# Carry over the existing instance (keeps its state), with the new tier's
					# parameters. Never rebuilt through from_entry.
					var existing_skill: SkillInstance = old_skills_by_id[skill_id]
					existing_skill.set_parameter_overrides(entry.get("parameters", {}))
					new_skill_instances.append(existing_skill)
					old_skills_by_id.erase(skill_id)
				else:
					# New skill — create fresh
					var skill_instance := SkillInstance.from_entry(entry, self)
					if skill_instance:
						new_skill_instances.append(skill_instance)

		# Unregister removed tier skills (anything left in old_skills_by_id)
		var trigger_system = _get_trigger_system()
		if trigger_system:
			for skill in old_skills_by_id.values():
				trigger_system.unregister_skill(skill)
			# Register new tier skills (ones not carried over)
			for skill in new_skill_instances:
				if skill not in tier_skills:
					trigger_system.register_skill(skill)

		# Keep enhancement- and status-granted skills alongside the rebuilt tier skills
		skill_instances = new_skill_instances + kept_skills
		return true
	return false


func add_occupant(guest: GuestInstance) -> void:
	if guest not in current_occupants:
		current_occupants.append(guest)


func remove_occupant(guest: GuestInstance) -> void:
	current_occupants.erase(guest)
	if current_occupants.is_empty():
		bulk_phase = BulkPhase.IDLE


func _get_trigger_system():
	## Get TriggerSystem autoload. Returns null if not available.
	var tree = Engine.get_main_loop()
	if tree and tree is SceneTree:
		return tree.root.get_node_or_null("TriggerSystem")
	return null

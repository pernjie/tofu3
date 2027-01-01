class_name FengShuiMechanic
extends HeroMechanic

## Feng shui (the Hustler): each Night, one placement slot per listed status becomes a
## spot, and the stall on it holds that status for the Night (SlotStatusSystem). The
## Hustler's spots are the Bright Star (+1 Fulfillment) and the Dark Star (-1).
##
## Parameters:
##   spots (Array[String]): one status id per spot, rolled in this order. Each should be
##                          a passive, "cleansable": false stall status.
##
## The roll (plan_night), per spot in order, uniformly among the open lanes' slots:
##   - never a slot holding a relic kept from an earlier Night (RunState.relics_on_board);
##   - never a slot an earlier spot took this Night (the spots are distinct);
##   - never the slot this spot held last Night ("the spots move every Night").
## Backstop when kept relics leave too few slots: drop the last-Night rule first, then skip
## the spot (push_warning). On Act 1's 6 slots that takes 4+ (rule dropped) or 5+ (spot
## skipped) kept relics.
## Plan: {"spots": [{"status_effect_id": String, "pos": Vector2i}, ...]} (skipped spots left out).

const PARAM_SPOTS: String = "spots"


func get_parameter_errors() -> Array[String]:
	var errors: Array[String] = []
	var spots: Variant = parameters.get(PARAM_SPOTS, [])
	if not spots is Array or (spots as Array).is_empty():
		errors.append("'%s' must be a non-empty array of status ids" % PARAM_SPOTS)
		return errors
	for status_id: Variant in spots:
		var def := ContentRegistry.get_definition("status_effects", str(status_id)) as StatusEffectDefinition
		if def == null:
			errors.append("unknown spot status '%s'" % status_id)
		elif "stall" not in def.applicable_to:
			errors.append("spot status '%s' doesn't apply to stalls" % status_id)
	return errors


func plan_night(run: GameManager.RunState, previous: Dictionary) -> Dictionary:
	var last_slots: Dictionary = {}  # status id -> last Night's Vector2i
	for spot: Dictionary in previous.get("spots", []):
		last_slots[spot["status_effect_id"]] = spot["pos"]
	var free_slots: Array[Vector2i] = []
	for pos in RunProgression.build_board(run).get_valid_stall_positions():
		if not run.relics_on_board.has(pos):
			free_slots.append(pos)

	var spots: Array = []
	for status_id: String in parameters.get(PARAM_SPOTS, []):
		var candidates: Array = free_slots.filter(func(pos: Vector2i) -> bool: return pos != last_slots.get(status_id))
		if candidates.is_empty():
			candidates = free_slots.duplicate()
		var pos: Variant = GameRng.pick_random(get_rng_domain(), candidates)
		if pos == null:
			push_warning("FengShuiMechanic: no free slot for the %s spot tonight" % status_id)
			continue
		free_slots.erase(pos)
		spots.append({"status_effect_id": status_id, "pos": pos})
	return {"spots": spots}


func start_night(plan: Dictionary) -> void:
	for spot: Dictionary in plan.get("spots", []):
		session.slot_status_system.mark_slot(spot["pos"], spot["status_effect_id"])

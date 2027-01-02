# src/skills/entry_reach.gd
class_name EntryReach
extends RefCounted

## Which stalls a guest may enter from the tile it stands on (STALL_ENTRY): the stall behind
## its own tile, then every stall whose reach covers that tile ("Guests 1 tile away can
## enter this stall too.").
##
## A reach is not an area of effect (AreaOfEffect): it never crosses lanes, is counted in
## tiles along the guest path (the route) from the stall's own entry tile, and no area range
## bonus (Conch) widens it. A stall's reach is the sum of the "entry_reach" effects on the
## active passive skills it owns (EntryReachEffect, on the shared "entry_reach" skill), from
## whatever gave them: an enhancement's added skill (Fragrant), or a status's granted skill
## (an Imp's could grant it). Sources add up, like copies of any enhancement (two Fragrants
## Merged: 2 tiles), each counted SkillInstance.get_copies() times (a status-granted skill once
## per stack of its status: one per Imp), as EntryWait.get_turns counts the entry wait.
##
## Order (get_enterable_stalls): the guest's own stall first, then reaching stalls ahead of it
## before those behind it, nearest first. "Ahead" is the way the guest last walked
## (GuestInstance.facing), so a guest that stepped back while Lost tries the stall behind it
## in route order first. The order is a rule to be learned: no card or hover prints it.


static func get_reach(stall: StallInstance) -> int:
	## The stall's reach in tiles (0 = guests enter only from its own entry tile): the sum of
	## its active passive skills' entry_reach effects, each skill's copies counted.
	var reach := 0
	for skill: SkillInstance in TriggerSystem.get_active_skills(SkillTriggers.PASSIVE):
		if skill.owner != stall:
			continue
		for effect_data: Dictionary in skill.definition.effects:
			if effect_data.get("type", "") == EntryReachEffect.TYPE:
				reach += EntryReachEffect.new(effect_data).get_reach(skill) * skill.get_copies()
	return reach


static func get_enterable_stalls(guest: GuestInstance, board_system) -> Array[StallInstance]:
	## Every stall `guest` may try from its tile, in the order it tries them: the stall
	## behind its tile (board_system.get_stalls_behind), then get_reaching_stalls.
	var result: Array[StallInstance] = []
	if guest.current_tile == null:
		return result
	result.append_array(board_system.get_stalls_behind(guest.current_tile.position))
	result.append_array(get_reaching_stalls(guest, board_system))
	return result


static func get_reaching_stalls(guest: GuestInstance, board_system) -> Array[StallInstance]:
	## The stalls, other than the one behind its tile, whose reach covers `guest`'s tile:
	## same lane, at most get_reach(stall) tiles along the route from the stall's entry tile.
	## Ahead (in GuestInstance.facing) before behind, nearest first.
	var result: Array[StallInstance] = []
	var board: Board = board_system.board
	if board == null or guest.current_tile == null or board.paths.is_empty():
		return result
	var route: Path = board.paths[0]
	var here: int = route.get_tile_index(guest.current_tile)
	var lane := board.get_lane_index(guest.current_tile.position)
	if here < 0 or lane < 0:
		return result
	var ranked: Array = []  # [[behind (0/1), distance, stall]]
	for stall: StallInstance in board_system.get_all_stalls():
		if board.get_lane_index(stall.board_position) != lane:
			continue
		var front := board.get_tile_in_front_of(stall.board_position)
		if front == null:
			continue
		var offset: int = route.get_tile_index(front) - here
		if offset == 0 or absi(offset) > get_reach(stall):
			continue
		ranked.append([0 if signi(offset) == guest.facing else 1, absi(offset), stall])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for entry: Array in ranked:
		result.append(entry[2])
	return result

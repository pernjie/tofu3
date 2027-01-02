# src/skills/entry_wait.gd
class_name EntryWait
extends RefCounted

## The entry wait: a guest that can't enter the stall behind its own tile only because the stall
## is full or out of Stock waits in front of it for a few turns instead of passing it ("When a
## guest can't enter its stall because it's full or out of Stock, the guest waits there for up
## to 2 turns. It enters if the stall can take it. While waiting, the guest doesn't pass its
## stall.", the Usher). A stall's wait is the sum of the "entry_wait" effects on the active
## passive skills it owns (EntryWaitEffect, on the shared "entry_wait" skill), each skill's
## copies counted (SkillInstance.get_copies: one per Imp), like EntryReach.get_reach. Nothing
## names an Imp: a stall "still has a wait" while get_turns(stall) > 0, so a replacement Usher
## keeps the waiters and a different Imp releases them.
##
## The rules (Pern Jie, 2027-01-02), run by TurnSystem's STALL_ENTRY:
## - Who starts waiting (can_start): a guest at the stall behind its own tile (a guest a reach
##   lets try a stall from another tile never waits) whose try there fails only for room:
##   lacks_only_room (it hasn't entered the stall this Night, needs what it serves, can pay its
##   Fee, no entry refusal would turn it away, and the stall is full or out of Stock, Restocking
##   or sold out alike). All read without firing anything: no on_pre_fee_check (Money Toad), no
##   Wet spent. It doesn't pass the stall; if it gets into a reaching stall the same turn it
##   never waits. It waits get_turns(stall) turns, held in place by the wait's status
##   (get_hold_status_id: "waiting", a time status granting the "hold" skill, one stack per
##   turn, so it doesn't move on those turns: GuestHold).
## - Each waiting turn counts once, tried or not: at STALL_ENTRY the wait ticks down one turn
##   (GuestInstance.entry_wait_turns_left), then the guest tries its stall again, before every
##   other guest (waiters first come, first served by when they started waiting, then arrival
##   order). Restocks (TURN_START) and freed seats (SERVICE_RESOLUTION) come earlier in the
##   turn, so it gets in on the turn room returns, the last one included.
## - A failed try keeps it waiting only while turns are left and it still lacks only room.
##   Otherwise the wait ends and the guest passes its stall then (on_pass_stall: Hungry
##   Traveler), on its final try or when it is refused or can't pay once there is room. A
##   waiting turn is never a pass.
## - A turn it can't try (stopped by an Encounter) still counts; if it was the last, the wait
##   ends without a try and without a pass (as for any guest an Encounter stops).
## - Entering any stall (its own, or a reaching one) ends the wait. is_broken ends it without a
##   pass: its stall no longer has a wait (a different Imp replaced the Usher), the guest no
##   longer needs what it serves (Silk Market at Midnight), has entered it, or stands elsewhere.
##   TurnSystem checks it before guests move, at STALL_ENTRY and at TURN_END.
## - A wait that ran out (final try or last turn) is spent on that tile
##   (GuestInstance.entry_wait_spent_at): the guest can start a new wait only after it walked to
##   another tile (a Lost guest that walks back to the stall may wait again), so no guest waits
##   forever at one stall.
## - Waiters stay on the street (on their tile, not seated: auras, areas, spells and Encounters
##   reach them, they keep the Night open, Dawn drifts them back) and block nothing.


static func get_turns(stall: StallInstance) -> int:
	## The stall's wait in turns (0 = no wait): the sum of its active passive skills'
	## entry_wait effects, each skill's copies counted.
	var turns := 0
	for entry: Array in _wait_effects(stall):
		turns += (entry[0] as EntryWaitEffect).get_turns(entry[1]) * (entry[1] as SkillInstance).get_copies()
	return turns


static func get_hold_status_id(stall: StallInstance) -> String:
	## The status that holds a guest waiting at `stall` (its first entry_wait effect's
	## status_id); "" when the stall has no wait.
	for entry: Array in _wait_effects(stall):
		return (entry[0] as EntryWaitEffect).get_status_id(entry[1])
	return ""


static func _wait_effects(stall: StallInstance) -> Array:
	## [[EntryWaitEffect, SkillInstance]] for every entry_wait effect on the stall's active
	## passive skills, in registration order.
	var found: Array = []
	for skill: SkillInstance in TriggerSystem.get_active_skills(SkillTriggers.PASSIVE):
		if skill.owner != stall:
			continue
		for effect_data: Dictionary in skill.definition.effects:
			if effect_data.get("type", "") == EntryWaitEffect.TYPE:
				found.append([EntryWaitEffect.new(effect_data), skill])
	return found


static func can_start(guest: GuestInstance, stall: StallInstance) -> bool:
	## Whether a guest whose try at `stall` (the stall behind its own tile) just failed starts
	## waiting there: the stall has a wait, the guest is not already waiting, its last wait
	## didn't run out on this tile, and it lacks only room. Read-only.
	return get_turns(stall) > 0 and not guest.is_waiting() \
		and guest.entry_wait_spent_at != guest.current_tile and lacks_only_room(guest, stall)


static func lacks_only_room(guest: GuestInstance, stall: StallInstance) -> bool:
	## Whether `stall` would take `guest` but for room: the guest hasn't entered it this Night,
	## needs what it serves, can pay its Fee as it stands, no entry refusal would turn it away
	## (would_refuse_entry), and the stall is full or out of Stock (StallInstance.has_room_for).
	## Read-only: fires nothing.
	if guest.has_entered_stall(stall) or not stall.serves_need_of(guest) or stall.has_room_for(guest):
		return false
	return guest.can_afford(stall.get_cost_to_guest()) and not would_refuse_entry(guest, stall)


static func would_refuse_entry(guest: GuestInstance, stall: StallInstance) -> bool:
	## Whether an entry refusal (an on_pre_enter_stall skill of the guest or the stall with a
	## block_entry effect: Wet, Trance, Closed, a Noble at a Free stall, the Taster's check)
	## would turn the guest away now. Conditions only: nothing fires, no Wet is spent.
	var context := TriggerContext.for_pre_enter_stall(guest, stall)
	for skill: SkillInstance in TriggerSystem.get_skills_that_would_fire(
			SkillTriggers.ON_PRE_ENTER_STALL, context, [guest, stall]):
		for effect_data: Dictionary in skill.definition.effects:
			if effect_data.get("type", "") == BlockEntryEffect.TYPE:
				return true
	return false


static func is_broken(guest: GuestInstance, board_system) -> bool:
	## Whether a waiting guest's wait must end now without a pass: its stall no longer has a
	## wait, the guest no longer needs what it serves or has entered it, or it doesn't stand at
	## the stall's entry tile any more.
	var stall: StallInstance = guest.entry_wait_stall
	if stall == null or get_turns(stall) <= 0:
		return true
	if not stall.serves_need_of(guest) or guest.has_entered_stall(stall):
		return true
	return guest.current_tile == null \
		or stall not in board_system.get_stalls_behind(guest.current_tile.position)

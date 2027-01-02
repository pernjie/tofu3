# src/instances/guest_instance.gd
class_name GuestInstance
extends BaseInstance

## Runtime instance of a guest on the board.
## Tracks position, remaining needs, money, and service state.

## Boolean flags skills read by name (guest_flag_check -> has_flag). Each is a bool query.
const FLAGS: Array[String] = ["is_mythical_beast", "is_boss", "is_core_guest", "is_summoned",
	"arrived_this_turn"]

var current_needs: Dictionary = {}  # { "food": 2, "joy": 1 } (remaining)
var initial_needs: Dictionary = {}  # Starting needs (for display denominator)
var current_money: int = 0
var current_tile = null  # Tile reference
var path_index: int = 0  # Position along their path
## The way this guest last walked along its path: 1 = forward (toward the exit), -1 = back
## (a Lost step, or a guest that walks in reverse). Set at creation from the definition and
## by every walk (BoardSystem.advance_guest_on_path); being called to a stall (step_to)
## moves a guest without turning it. Decides which reaching stalls are "ahead" of it.
var facing: int = 1

# Service state
var is_in_stall: bool = false
var current_stall = null  # StallInstance
var service_turns_remaining: int = 0
var wait_turns_remaining: int = 0  # Bulk service: countdown to timeout exit

# One visit per Night (docs/game-loop.md "Each guest enters each stall once"): every stall
# this guest has entered this Night, in entry order, served or not. Only a successful
# entry counts (TurnSystem._try_enter_stall); a refusal (no need it serves, no Stock, no
# seat, the Fee, an entry refusal) does not. Kept by stall instance: a Merge keeps the
# stall (still entered), a new stall in the same slot is a new instance. A clone or other
# summon starts with none (it is a new guest). Guests never outlive their Night, so this
# never needs resetting.
var entered_stalls: Array[StallInstance] = []

# The entry wait (EntryWait; docs/game-loop.md "Waiting at a full stall"): the stall this
# guest waits in front of (null = not waiting), the status holding it there, the waiting turns it has left after the
# current one, and the turn it started waiting (waiters try first, earliest first). Set and
# cleared only by TurnSystem (STALL_ENTRY starts, ticks and ends a wait).
var entry_wait_stall: StallInstance = null
var entry_wait_status_id: String = ""  # the status holding it in place (EntryWait.get_hold_status_id)
var entry_wait_turns_left: int = 0
var entry_wait_started_turn: int = 0
# The tile this guest's last entry wait ran out on (null = none): it can't start another wait
# while it stands there. Cleared when it walks (TurnSystem GUEST_MOVEMENT); a step to another
# tile leaves it behind.
var entry_wait_spent_at = null  # Tile

# Exit state
var is_exiting: bool = false
var is_banished: bool = false
var force_ascend: bool = false

# Beast interaction state
var interacted_this_turn: bool = false

# Arrival: true when a skill or spell created this guest out of thin air (summon_guest, a copy
# or clone) instead of it Arriving from the night's queues. BoardSystem's summon_* calls set
# it; queued guests, including one pulled in early (arrive_next_from_queue), keep false.
var summoned: bool = false

# The arrival rule ("summoning sickness"): true from the moment this guest appears on the
# street until the start of the next turn. BoardSystem.spawn_guest sets it for every
# arrival (queued, pulled in early, summoned, copy, clone, Beast); TurnSystem clears it for
# every guest on the street when a turn begins (_settle_arrivals). Read it through can_act().
var arrived_this_turn: bool = false

# Look: which of the guest's forms it shows ("" = its starting form). Only skills change it
# (set_form, the Spider Lady at Midnight); it never affects play.
var form: String = ""


func _init(def: GuestDefinition = null) -> void:
	super._init(def)
	if def:
		_initialize_from_definition(def)


func _initialize_from_definition(def: GuestDefinition) -> void:
	# Copy base needs as starting needs
	current_needs = def.base_needs.duplicate()
	initial_needs = def.base_needs.duplicate()
	current_money = def.base_money
	facing = get_move_direction()

	# Create skill instances
	for entry in def.skill_data:
		var skill_instance := SkillInstance.from_entry(entry, self)
		if skill_instance:
			skill_instances.append(skill_instance)


func get_entity_type() -> String:
	return "guest"


func get_remaining_need(need_type: String) -> int:
	return current_needs.get(need_type, 0)


func fulfill_need(need_type: String, amount: int) -> int:
	## Fulfill a need and return the amount applied.
	## Does NOT clamp — needs can go negative (overfulfilled).
	## Returns 0 if the need is already fulfilled (at or below 0).
	var current = current_needs.get(need_type, 0)
	if current <= 0:
		return 0
	current_needs[need_type] = current - amount
	return amount


func are_all_needs_fulfilled() -> bool:
	for need_type in current_needs:
		if current_needs[need_type] > 0:
			return false
	return true


func get_total_remaining_needs() -> int:
	var total = 0
	for need_type in current_needs:
		total += current_needs[need_type]
	return total


func spend_money(amount: int) -> bool:
	## Spend money. Returns true if had enough.
	if can_afford(amount):
		current_money -= amount
		return true
	return false


func can_afford(amount: int) -> bool:
	## Whether spend_money(amount) would succeed.
	return get_effective_money() >= amount


func get_money_after_spending(amount: int) -> int:
	## The Coins this guest would have after spend_money(amount), without spending:
	## the same affordability check and the same deduction from current_money, read
	## back through the money stat. If they can't afford it, spend_money charges
	## nothing, so this is just their Coins now.
	if not can_afford(amount):
		return get_effective_money()
	return get_stat("money", current_money - amount)


func get_effective_money() -> int:
	## Get money with modifiers applied.
	return get_stat("money", current_money)


func get_movement_speed() -> int:
	var guest_def = definition as GuestDefinition
	var base_speed = guest_def.movement_speed if guest_def else 1
	return get_stat("movement_speed", base_speed)


func is_core_guest() -> bool:
	var guest_def = definition as GuestDefinition
	return guest_def.is_core_guest if guest_def else true


func is_boss() -> bool:
	var guest_def = definition as GuestDefinition
	return guest_def.is_boss if guest_def else false


func is_mythical_beast() -> bool:
	var guest_def = definition as GuestDefinition
	return guest_def.is_mythical_beast if guest_def else false


func is_summoned() -> bool:
	return summoned


func can_act() -> bool:
	## Whether this guest may take its own turn actions now: move (GUEST_MOVEMENT), enter
	## a stall and be served by entering it (STALL_ENTRY) and, for a Beast, move and start
	## Encounters (BEAST_MOVEMENT, BEAST_INTERACTION). False on the turn it arrives
	## (arrived_this_turn): a guest arriving during turn T first acts in turn T + 1. It can
	## still be acted on that turn: area effects, auras, spells, being Encountered, its own
	## on_spawn skills and its reactions to them (a new Monkey King clone fulfilled by an
	## area effect still clones). The single gate for every guest-action phase: a new action
	## phase must check it, never arrived_this_turn directly.
	return not arrived_this_turn


func has_entered_stall(stall: StallInstance) -> bool:
	## Whether this guest has entered `stall` this Night (entered_stalls): that stall no
	## longer takes it.
	return stall in entered_stalls


func is_waiting() -> bool:
	## Whether this guest is waiting in front of a stall (the entry wait, entry_wait_stall).
	return entry_wait_stall != null


func record_stall_entry(stall: StallInstance) -> void:
	## Note a successful entry into `stall` (TurnSystem._try_enter_stall, the only caller,
	## which never admits a guest to a stall it has entered).
	entered_stalls.append(stall)


func step_to(path: Path, index: int) -> void:
	## Put this guest on tile `index` of `path` without walking there: it keeps its facing,
	## and the tiles between are not walked over (nothing passed, no Moved). Used when a
	## stall's reach calls it to the stall's entry tile (TurnSystem STALL_ENTRY). State only.
	path_index = index
	current_tile = path.get_tile_at_index(index)


func has_flag(flag: String) -> bool:
	## The named boolean flag (one of FLAGS); false for unknown names.
	match flag:
		"is_mythical_beast":
			return is_mythical_beast()
		"is_boss":
			return is_boss()
		"is_core_guest":
			return is_core_guest()
		"is_summoned":
			return is_summoned()
		"arrived_this_turn":
			return arrived_this_turn
	return false


func get_move_direction() -> int:
	## Get movement direction: 1 for forward, -1 for reverse.
	var guest_def = definition as GuestDefinition
	if guest_def and guest_def.move_direction == "reverse":
		return -1
	return 1

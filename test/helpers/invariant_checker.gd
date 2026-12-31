# test/helpers/invariant_checker.gd
extends RefCounted

## Reusable game-state invariant checker for headless turn/level tests.
##
## Listens to EventBus while attached and checks BoardSystem / TurnSystem /
## GameManager / TileOccupancyManager / TriggerSystem state at every phase
## boundary (phase_changed fires when the previous phase has fully resolved)
## and whenever check() is called explicitly. Never mid-phase: turn_ended is
## not a boundary (TriggerSystem runs on_turn_end skills inside that emit, e.g.
## Fireworks fulfilling guests, and TurnSystem sweeps Ascends right after), so
## the turn end is checked on entering TURN_END and again on entering the next
## turn's TURN_START (or by check_final when the level ends at turn end). Violations are collected as
## strings rather than asserted immediately, so one test can report every
## broken invariant with turn/phase context.
##
## Usage:
##   var checker = InvariantChecker.new()
##   checker.attach()          # snapshot reputation/tokens, connect signals
##   ... drive turns ...
##   checker.check("label")    # optional extra checkpoint
##   checker.detach()
##   assert_eq(checker.violations, [])

const MAX_REPORTED_VIOLATIONS: int = 25

## Strict economy: no skill in the scenario changes reputation, tokens or
## guest money except by the base rules (core descent = -1 reputation, also for a core
## guest still queued at Dawn; service costs money). Disable for scenarios with qilin, gilded burden,
## grant_tokens, steal_money, spread_money (Red Envelope) or give_money (Money Toad,
## Festival Drum, Beckoning Cat) effects.
var strict_reputation: bool = true
var strict_tokens: bool = true
var strict_guest_money: bool = true

var violations: Array[String] = []

# Ledgers (filled from EventBus while attached)
var start_reputation: int = 0
var start_tokens: int = 0
var start_descended_stat: int = 0
var start_ascended_stat: int = 0
var spawned: Array[GuestInstance] = []
var ascended: Array[GuestInstance] = []
var descended: Array[GuestInstance] = []
## Core guests still queued when Dawn came: they drift back without arriving (counted at
## EventBus.dawn_reached, which fires before TurnSystem empties the queues).
var queued_core_drifted_back: int = 0
var banished: Array[GuestInstance] = []
var spawn_money: Dictionary = {}  # GuestInstance -> int (money when first seen)
var phase_log: Array[String] = []
var level_won_count: int = 0
var level_lost_count: int = 0
var midnight_count: int = 0
var phases_after_level_end: Array[String] = []
var checks_run: int = 0

var _attached: bool = false
var _ended_at: String = ""


# =============================================================================
# Lifecycle
# =============================================================================

func attach() -> void:
	## Snapshot economy and start listening. Call right before start_level().
	start_reputation = GameManager.reputation
	start_tokens = GameManager.tokens
	start_descended_stat = GameManager.run_stats.guests_descended
	start_ascended_stat = GameManager.run_stats.guests_ascended
	for guest in BoardSystem.active_guests:
		_track_guest(guest)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.guest_spawned.connect(_on_guest_spawned)
	EventBus.guest_ascended.connect(_on_guest_ascended)
	EventBus.guest_descended.connect(_on_guest_descended)
	EventBus.guest_banished.connect(_on_guest_banished)
	EventBus.level_won.connect(_on_level_won)
	EventBus.level_lost.connect(_on_level_lost)
	EventBus.midnight_reached.connect(_on_midnight_reached)
	EventBus.dawn_reached.connect(_on_dawn_reached)
	_attached = true


func detach() -> void:
	if not _attached:
		return
	EventBus.phase_changed.disconnect(_on_phase_changed)
	EventBus.guest_spawned.disconnect(_on_guest_spawned)
	EventBus.guest_ascended.disconnect(_on_guest_ascended)
	EventBus.guest_descended.disconnect(_on_guest_descended)
	EventBus.guest_banished.disconnect(_on_guest_banished)
	EventBus.level_won.disconnect(_on_level_won)
	EventBus.level_lost.disconnect(_on_level_lost)
	EventBus.midnight_reached.disconnect(_on_midnight_reached)
	EventBus.dawn_reached.disconnect(_on_dawn_reached)
	_attached = false


func is_level_ended() -> bool:
	return level_won_count + level_lost_count > 0


func add_violation(label: String, message: String) -> void:
	violations.append("[turn %d %s] %s: %s" % [TurnSystem.current_turn, _phase_name(), label, message])


func report() -> String:
	## Human-readable summary of the first violations (for assertion messages).
	if violations.is_empty():
		return "no violations"
	var shown := violations.slice(0, MAX_REPORTED_VIOLATIONS)
	var text := "%d invariant violation(s):\n  %s" % [violations.size(), "\n  ".join(shown)]
	if violations.size() > shown.size():
		text += "\n  ... (%d more)" % (violations.size() - shown.size())
	return text


func core_descended_count() -> int:
	var count := 0
	for guest in descended:
		if guest.is_core_guest():
			count += 1
	return count


func core_ascended_count() -> int:
	var count := 0
	for guest in ascended:
		if guest.is_core_guest():
			count += 1
	return count


# =============================================================================
# Checks
# =============================================================================

func check(label: String) -> void:
	## Run every invariant against the current state.
	checks_run += 1
	_check_guests(label)
	_check_stalls(label)
	_check_removed_guests(label)
	_check_skill_registry(label)
	_check_slot_layout(label)
	_check_economy(label)
	_check_level_outcome(label)


func check_final(label: String = "final") -> void:
	## Checks that only hold once the level has terminated.
	check(label)
	if level_won_count > 0:
		for guest_def in BoardSystem.guest_queue:
			if guest_def.is_core_guest:
				add_violation(label, "level won but core guest '%s' still queued" % guest_def.id)
		for guest in BoardSystem.active_guests:
			if guest.is_core_guest():
				add_violation(label, "level won but core guest %s still on board" % _guest_name(guest))
		if GameManager.reputation <= 0:
			add_violation(label, "level won with reputation %d" % GameManager.reputation)
		var core_banished := banished.filter(func(g): return g.is_core_guest()).size()
		if core_ascended_count() + core_descended_count() + core_banished != _core_spawned_count():
			add_violation(label, "core guests spawned=%d but ascended=%d + descended=%d + banished=%d" % [
				_core_spawned_count(), core_ascended_count(), core_descended_count(), core_banished])
	if level_lost_count > 0:
		if GameManager.reputation != 0:
			add_violation(label, "level lost with reputation %d" % GameManager.reputation)
		if TurnSystem.is_running:
			add_violation(label, "level lost but TurnSystem still running")
	if level_lost_count > 0 and level_won_count > 0:
		add_violation(label, "level both won and lost")
	for phase in phases_after_level_end:
		add_violation(label, "phase '%s' ran after the level ended (%s)" % [phase, _ended_at])


func _check_guests(label: String) -> void:
	var seen: Dictionary = {}
	var stalls: Array = BoardSystem.stalls.values()
	for guest in BoardSystem.active_guests:
		var name := _guest_name(guest)
		if seen.has(guest):
			add_violation(label, "%s appears more than once in active_guests" % name)
			continue
		seen[guest] = true

		if guest.is_exiting or guest.is_banished:
			add_violation(label, "%s still active at a phase boundary (exiting=%s banished=%s)" % [
				name, guest.is_exiting, guest.is_banished])
		if guest.are_all_needs_fulfilled():
			add_violation(label, "%s has all needs fulfilled but was not ascended" % name)
		# Negative needs are legal: fulfillment is not clamped, so a guest can be
		# overfulfilled (docs/game-loop.md "No clamping"). A need <= 0 simply
		# counts as met, which the ascension check above covers.
		if guest.current_money < 0:
			add_violation(label, "%s has negative money (%d)" % [name, guest.current_money])

		# Exactly one tile, and it is the path tile at path_index
		if guest.current_tile == null:
			add_violation(label, "%s has no current tile" % name)
		elif not _is_on_path_at_index(guest):
			add_violation(label, "%s tile %s does not match path_index %d" % [
				name, guest.current_tile.position, guest.path_index])

		# Stall membership: in_stall <=> current_stall <=> in exactly one stall's occupants
		var containing: int = 0
		for stall in stalls:
			if guest in stall.current_occupants:
				containing += 1
		if guest.is_in_stall != (guest.current_stall != null):
			add_violation(label, "%s is_in_stall=%s but current_stall=%s" % [
				name, guest.is_in_stall, guest.current_stall])
		if guest.is_in_stall:
			if guest.is_mythical_beast():
				add_violation(label, "beast %s is inside a stall" % name)
			if containing != 1:
				add_violation(label, "%s is in a stall but listed in %d stalls' occupants" % [name, containing])
			if guest.current_stall and guest.current_stall not in stalls:
				add_violation(label, "%s is in a stall that is not on the board" % name)
			elif guest.current_stall and guest.current_tile:
				var d := _manhattan(guest.current_stall.board_position, guest.current_tile.position)
				if d != 1:
					add_violation(label, "%s is in stall at %s, %d tiles from its path tile %s" % [
						name, guest.current_stall.board_position, d, guest.current_tile.position])
		elif containing != 0:
			add_violation(label, "%s is not in a stall but listed in %d stalls' occupants" % [name, containing])


func _check_stalls(label: String) -> void:
	for pos in BoardSystem.stalls:
		var stall: StallInstance = BoardSystem.stalls[pos]
		var name := "%s@%s" % [stall.definition.id, pos]
		if stall.board_position != pos:
			add_violation(label, "%s board_position is %s" % [name, stall.board_position])
		if BoardSystem.board and BoardSystem.board.get_tile_at(pos) != null:
			add_violation(label, "%s is on a path tile" % name)

		var op := stall.get_operation_model()
		var occupants := stall.current_occupants
		if op == "service" or op == "bulk_service":
			if occupants.size() > stall.get_capacity():
				add_violation(label, "%s has %d occupants, capacity %d" % [name, occupants.size(), stall.get_capacity()])
		if op == "product":
			if stall.current_stock < 0:
				add_violation(label, "%s has negative stock (%d)" % [name, stall.current_stock])
			if stall.restock_cooldown < 0:
				add_violation(label, "%s has negative restock cooldown (%d)" % [name, stall.restock_cooldown])
		if op == "bulk_service":
			if occupants.is_empty() and stall.bulk_phase != StallInstance.BulkPhase.IDLE:
				add_violation(label, "%s is empty but bulk_phase=%s" % [
					name, StallInstance.BulkPhase.keys()[stall.bulk_phase]])
			# A bout starts only at full capacity, but may finish short-handed: an
			# occupant can ascend/be banished mid-bout via other skills (e.g. a
			# cat's on_ascend joy AoE). Entry stays closed while SERVING
			# (StallInstance.can_accept_guest), so a SERVING stall never gains
			# occupants; emptiness resets it to IDLE (checked above).
			if stall.bulk_phase == StallInstance.BulkPhase.SERVING:
				for guest in occupants:
					if guest.service_turns_remaining <= 0:
						add_violation(label, "%s is SERVING but %s has no service turns left" % [
							name, _guest_name(guest)])

		var seen: Dictionary = {}
		for guest in occupants:
			if seen.has(guest):
				add_violation(label, "%s lists %s twice" % [name, _guest_name(guest)])
			seen[guest] = true
			if guest not in BoardSystem.active_guests:
				add_violation(label, "%s holds %s which is not an active guest" % [name, _guest_name(guest)])
			elif guest.current_stall != stall or not guest.is_in_stall:
				add_violation(label, "%s holds %s whose current_stall disagrees" % [name, _guest_name(guest)])


func _check_removed_guests(label: String) -> void:
	for guest in ascended + descended + banished:
		if guest in BoardSystem.active_guests:
			add_violation(label, "removed guest %s is still in active_guests" % _guest_name(guest))
		for stall in BoardSystem.stalls.values():
			if guest in stall.current_occupants:
				add_violation(label, "removed guest %s still occupies %s" % [_guest_name(guest), stall.definition.id])
	var removal_count: Dictionary = {}
	for guest in ascended + descended + banished:
		removal_count[guest] = removal_count.get(guest, 0) + 1
	for guest in removal_count:
		if removal_count[guest] > 1:
			add_violation(label, "%s was removed %d times (ascend/descend/banish)" % [
				_guest_name(guest), removal_count[guest]])


func _check_skill_registry(label: String) -> void:
	## Every registered guest/stall skill must belong to an entity still on the board.
	var stalls: Array = BoardSystem.stalls.values()
	for trigger_type in TriggerSystem._skills_by_trigger:
		for skill in TriggerSystem._skills_by_trigger[trigger_type]:
			var owner = skill.owner
			if owner is GuestInstance and owner not in BoardSystem.active_guests:
				add_violation(label, "skill '%s' (%s) still registered for removed guest %s" % [
					skill.definition.id, trigger_type, _guest_name(owner)])
			elif owner is StallInstance and owner not in stalls:
				add_violation(label, "skill '%s' (%s) still registered for removed stall %s" % [
					skill.definition.id, trigger_type, owner.definition.id])


func _check_slot_layout(label: String) -> void:
	## TileOccupancyManager must give every guest sharing a tile/stall its own slot
	## (index of count, on that tile), and the 2D view must lay those slots out
	## as distinct points inside the tile. This is what the visual layer relies on.
	var by_tile: Dictionary = {}
	for guest in BoardSystem.active_guests:
		if guest.is_exiting or guest.is_in_stall or guest.current_tile == null:
			continue
		var pos: Vector2i = guest.current_tile.position
		if not by_tile.has(pos):
			by_tile[pos] = []
		by_tile[pos].append(guest)
	for pos in by_tile:
		var tile_slot := func(g): return TileOccupancyManager.get_path_slot(g, pos)
		_check_distinct_slots(label, "tile %s" % pos, pos, by_tile[pos], tile_slot)
	for stall in BoardSystem.stalls.values():
		var occupants: Array = []
		for guest in stall.current_occupants:
			if not guest.is_exiting:
				occupants.append(guest)
		var stall_slot := func(g): return TileOccupancyManager.get_stall_slot(g, stall)
		_check_distinct_slots(label, "stall %s" % stall.definition.id, stall.board_position, occupants, stall_slot)


func _check_distinct_slots(label: String, where: String, pos: Vector2i, guests: Array, slot_fn: Callable) -> void:
	if guests.size() < 2:
		return
	var bounds := Rect2(BoardVisual.tile_origin(pos), Vector2(BoardVisual.TILE_SIZE, BoardVisual.TILE_SIZE))
	var used_index: Dictionary = {}
	var used_point: Dictionary = {}
	for guest in guests:
		var slot: GuestSlot = slot_fn.call(guest)
		if slot.tile != pos or slot.count != guests.size() or slot.index < 0 or slot.index >= slot.count:
			add_violation(label, "%s: %s got %s, expected one of %d slots on %s" % [
				where, _guest_name(guest), slot, guests.size(), pos])
		if used_index.has(slot.index):
			add_violation(label, "%s: %s and %s share slot %d" % [
				where, _guest_name(used_index[slot.index]), _guest_name(guest), slot.index])
		used_index[slot.index] = guest
		var point := BoardVisual.slot_position(slot)
		if not bounds.has_point(point):
			add_violation(label, "%s 2D slot %s for %s is outside the tile" % [where, point, _guest_name(guest)])
		if used_point.has(point):
			add_violation(label, "%s: %s and %s share 2D slot %s" % [
				where, _guest_name(used_point[point]), _guest_name(guest), point])
		used_point[point] = guest


func _check_economy(label: String) -> void:
	if GameManager.reputation < 0:
		add_violation(label, "reputation is negative (%d)" % GameManager.reputation)
	var core_desc := core_descended_count() + queued_core_drifted_back
	if strict_reputation:
		var expected := maxi(start_reputation - core_desc, 0)
		if GameManager.reputation != expected:
			add_violation(label, "reputation %d, expected %d (start %d - %d core descents)" % [
				GameManager.reputation, expected, start_reputation, core_desc])
	if strict_tokens and GameManager.tokens != start_tokens:
		add_violation(label, "tokens changed mid-level: %d -> %d" % [start_tokens, GameManager.tokens])
	if GameManager.run_stats.guests_descended - start_descended_stat != core_desc:
		add_violation(label, "run_stats.guests_descended advanced by %d, %d core descents seen" % [
			GameManager.run_stats.guests_descended - start_descended_stat, core_desc])
	if GameManager.run_stats.guests_ascended - start_ascended_stat != core_ascended_count():
		add_violation(label, "run_stats.guests_ascended advanced by %d, %d core ascensions seen" % [
			GameManager.run_stats.guests_ascended - start_ascended_stat, core_ascended_count()])
	if strict_guest_money:
		for guest in BoardSystem.active_guests:
			# Beasts gain money by design (steal_money gives it to the beast).
			if guest.is_mythical_beast():
				continue
			if spawn_money.has(guest) and guest.current_money > spawn_money[guest]:
				add_violation(label, "%s money grew %d -> %d" % [
					_guest_name(guest), spawn_money[guest], guest.current_money])


func _check_level_outcome(label: String) -> void:
	if level_won_count > 1:
		add_violation(label, "level_won emitted %d times" % level_won_count)
	if level_lost_count > 1:
		add_violation(label, "level_lost emitted %d times" % level_lost_count)
	if midnight_count > 1:
		add_violation(label, "midnight_reached emitted %d times" % midnight_count)


# =============================================================================
# Signal handlers
# =============================================================================

func _on_phase_changed(phase: String) -> void:
	phase_log.append("%d:%s" % [TurnSystem.current_turn, phase])
	if is_level_ended():
		phases_after_level_end.append("%d:%s" % [TurnSystem.current_turn, phase])
	check("enter " + phase)


func _on_guest_spawned(guest: GuestInstance) -> void:
	_track_guest(guest)


func _on_guest_ascended(guest: GuestInstance) -> void:
	_track_guest(guest)
	ascended.append(guest)


func _on_guest_descended(guest: GuestInstance) -> void:
	_track_guest(guest)
	descended.append(guest)


func _on_guest_banished(guest: GuestInstance) -> void:
	_track_guest(guest)
	banished.append(guest)


func _on_level_won() -> void:
	level_won_count += 1
	if _ended_at.is_empty():
		_ended_at = "won on turn %d during %s" % [TurnSystem.current_turn, _phase_name()]


func _on_level_lost() -> void:
	level_lost_count += 1
	if _ended_at.is_empty():
		_ended_at = "lost on turn %d during %s" % [TurnSystem.current_turn, _phase_name()]


func _on_midnight_reached() -> void:
	midnight_count += 1


func _on_dawn_reached(_reason: int) -> void:
	for guest_def in BoardSystem.guest_queue:
		if guest_def.is_core_guest:
			queued_core_drifted_back += 1


# =============================================================================
# Helpers
# =============================================================================

func _track_guest(guest: GuestInstance) -> void:
	if guest not in spawned:
		spawned.append(guest)
		spawn_money[guest] = guest.current_money


func _core_spawned_count() -> int:
	var count := 0
	for guest in spawned:
		if guest.is_core_guest():
			count += 1
	return count


func _is_on_path_at_index(guest: GuestInstance) -> bool:
	if not BoardSystem.board:
		return false
	for path in BoardSystem.board.paths:
		if path.get_tile_at_index(guest.path_index) == guest.current_tile:
			return true
	return false


func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func _phase_name() -> String:
	return TurnSystem.Phase.keys()[TurnSystem.current_phase].to_lower()


func _guest_name(guest: GuestInstance) -> String:
	if guest == null:
		return "<null>"
	return "%s#%s" % [guest.definition.id, guest.instance_id]

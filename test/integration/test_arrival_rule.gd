# test/integration/test_arrival_rule.gd
extends "res://test/helpers/test_base.gd"

## The arrival rule ("summoning sickness"): a guest that arrives during turn T takes no
## actions of its own that turn. It first moves, enters a stall (and so is served by
## entering) and, for a Beast, moves and starts Encounters in turn T + 1. It can still be
## acted on in turn T: area effects, auras, spells, being Encountered by a settled Beast,
## its own on_spawn skills, and its reactions to all of those (a new Monkey King clone
## fulfilled by an area effect still clones).
##
## One flag, one gate:
##   - GuestInstance.arrived_this_turn, set by BoardSystem.spawn_guest (the only place a
##     guest is created and put on the street: queue, Parade, Red Bean's early pull,
##     summons, Lantern copies, Monkey King clones, Beast Call, the debug console);
##   - cleared for every guest on the street first thing in a turn
##     (TurnSystem._settle_arrivals, before TURN_START does anything);
##   - read through GuestInstance.can_act() by every guest-action phase: BEAST_MOVEMENT,
##     GUEST_MOVEMENT, BEAST_INTERACTION (the Beast starting Encounters) and STALL_ENTRY;
##   - readable by skills: guest_flag_check "arrived_this_turn";
##   - left out of the Night snapshot (NightStateSnapshot._LEFT_OUT_FIELDS): the next turn
##     clears it before anything reads it.
##
## Turn timing (turn_test_base): a queued guest arrives at route index 0 in GUEST_SPAWN
## and walks 1 tile a turn, so the first guest stands on index t - 1 after turn t.

const SPAWN_PATH_SCAN_DIRS: Array[String] = ["res://src", "res://tools"]
## The one function allowed to create a guest and put it on the street.
const SPAWN_FILE: String = "res://src/autoload/board_system.gd"
const SPAWN_FUNC: String = "spawn_guest"
## Code that creates a guest instance or adds one to the street.
const SPAWN_PATTERNS: Array[String] = [
	"GuestInstance.new(",
	"active_guests.append(",
	"active_guests.append_array(",
	"active_guests.push_back(",
	"active_guests.push_front(",
	"active_guests.insert(",
	"active_guests +=",
	"active_guests = ",
]


# =============================================================================
# Every arrival goes through BoardSystem.spawn_guest
# =============================================================================

class TestSpawnPathsGoThroughSpawnGuest:
	## Fails if any script in src/ or tools/ creates a GuestInstance or adds one to
	## BoardSystem.active_guests outside BoardSystem.spawn_guest: a new spawn path must
	## call spawn_guest (or a BoardSystem helper built on it) so that it gets the arrival
	## rule (and registration, visuals) for free.
	extends "res://test/helpers/test_base.gd"

	func test_only_spawn_guest_creates_or_adds_guests():
		var offenders: Array[String] = []
		var found_in_spawn_guest: Array[String] = []
		for dir in SPAWN_PATH_SCAN_DIRS:
			for path in _scripts_under(dir):
				var lines := FileAccess.get_file_as_string(path).split("\n")
				var current_func := ""
				for i in lines.size():
					var line: String = lines[i]
					if line.begins_with("func ") or line.begins_with("static func "):
						current_func = line.trim_prefix("static ").trim_prefix("func ").get_slice("(", 0)
					var code := line.get_slice("#", 0)
					for pattern in SPAWN_PATTERNS:
						if pattern not in code:
							continue
						if path == SPAWN_FILE and current_func == SPAWN_FUNC:
							found_in_spawn_guest.append(pattern)
						else:
							offenders.append("%s:%d (%s): %s" % [path, i + 1, current_func, line.strip_edges()])
		assert_eq(offenders, [] as Array[String],
			"guests are created and put on the street only in BoardSystem.spawn_guest")
		assert_has(found_in_spawn_guest, "GuestInstance.new(", "the scan sees spawn_guest itself")
		assert_has(found_in_spawn_guest, "active_guests.append(", "the scan sees spawn_guest itself")

	func test_spawn_guest_marks_the_arrival():
		var source := FileAccess.get_file_as_string(SPAWN_FILE)
		var body := source.get_slice("func %s(" % SPAWN_FUNC, 1).get_slice("\nfunc ", 0)
		assert_true("guest.arrived_this_turn = true" in body, "spawn_guest sets the flag")

	func _scripts_under(dir: String) -> Array[String]:
		## Every .gd file under dir, sorted (never rely on filesystem order).
		var result: Array[String] = []
		var subdirs := DirAccess.get_directories_at(dir)
		subdirs.sort()
		for sub in subdirs:
			result.append_array(_scripts_under(dir.path_join(sub)))
		var files := DirAccess.get_files_at(dir)
		files.sort()
		for file in files:
			if file.ends_with(".gd"):
				result.append(dir.path_join(file))
		return result


# =============================================================================
# The flag, the gate and the data condition
# =============================================================================

class TestArrivalFlag:
	extends "res://test/helpers/test_base.gd"

	func before_each():
		super.before_each()
		BoardSystem.guest_queue.clear()
		BoardSystem.beast_queue.clear()
		TurnSystem.set_board_system(BoardSystem)

	func after_each():
		TurnSystem.set_board_system(null)
		BoardSystem.guest_queue.clear()
		BoardSystem.beast_queue.clear()
		super.after_each()

	func _def(guest_id: String) -> GuestDefinition:
		return ContentRegistry.get_definition("guests", guest_id) as GuestDefinition

	func _check(guest: GuestInstance, invert: bool) -> bool:
		var condition := SkillConditionFactory.create(
			{"type": "guest_flag_check", "flag": "arrived_this_turn", "invert": invert, "target": "guest"})
		return condition.evaluate(TriggerContext.create("on_spawn").with_guest(guest), null)

	func test_a_bare_instance_has_not_arrived():
		var guest := GuestInstance.new(_def("hungry_traveler"))
		assert_false(guest.arrived_this_turn)
		assert_true(guest.can_act())

	func test_every_spawn_path_marks_the_arrival():
		BoardSystem.guest_queue.append(_def("hungry_traveler"))
		BoardSystem.guest_queue.append(_def("peddler"))
		BoardSystem.beast_queue.append(_def("kappa"))
		var arrivals := {
			"spawn_guest": BoardSystem.spawn_guest(_def("hungry_traveler")),
			"queue": BoardSystem.spawn_next_from_queue(),
			"parade": BoardSystem.spawn_next_beast_from_queue(),
			"early pull (Red Bean)": BoardSystem.arrive_next_from_queue(),
			"summon (Cat, Beast Call, debug)": BoardSystem.summon_guest(_def("kappa")),
			"copy (Lantern)": BoardSystem.summon_guest_with_overrides(_def("peddler"), "", -1, {"joy": 1}, 1),
			"clone (Monkey King)": BoardSystem.clone_guest(BoardSystem.active_guests[0]),
		}
		for path: String in arrivals:
			var guest: GuestInstance = arrivals[path]
			assert_not_null(guest, path)
			assert_true(guest.arrived_this_turn, "%s: arrived this turn" % path)
			assert_false(guest.can_act(), "%s: can't act on its arrival turn" % path)

	func test_on_spawn_summons_are_marked_too():
		## Cat Lady's Cat and Lantern copies arrive inside their parent's Arrive.
		BoardSystem.guest_queue.append(_def("cat_lady"))
		BoardSystem.guest_queue.append(_def("lantern_bearer"))
		BoardSystem.guest_queue.append(_def("hungry_traveler"))
		BoardSystem.arrive_next_from_queue()
		BoardSystem.arrive_next_from_queue()
		var ids: Array = BoardSystem.active_guests.map(func(g: GuestInstance) -> String: return g.definition.id)
		assert_has(ids, "cat", "Cat Lady summoned her Cat")
		assert_gt(BoardSystem.active_guests.size(), 3, "the Lantern Bearer summoned copies")
		for guest in BoardSystem.active_guests:
			assert_false(guest.can_act(), "%s arrived this turn" % guest.instance_id)

	func test_the_turn_boundary_settles_everyone_on_the_street():
		var a := BoardSystem.summon_guest(_def("hungry_traveler"))
		var b := BoardSystem.summon_guest(_def("kappa"))
		TurnSystem._settle_arrivals()
		assert_true(a.can_act())
		assert_true(b.can_act())
		var c := BoardSystem.summon_guest(_def("hungry_traveler"))
		assert_false(c.can_act(), "an arrival after the boundary waits for the next one")
		assert_true(a.can_act(), "settled guests stay settled")

	func test_turn_start_settles_before_anything_runs():
		## _execute_turn_start clears the flag before TURN_START's phase signal, restocks and
		## on_turn_start skills, so a guest arriving from any of them stays marked.
		var settled := BoardSystem.summon_guest(_def("hungry_traveler"))
		var seen: Array = []
		var on_phase := func(phase: String) -> void:
			if phase == "turn_start":
				seen.append(settled.arrived_this_turn)
				seen.append(BoardSystem.summon_guest(_def("hungry_traveler")))
		EventBus.phase_changed.connect(on_phase)
		await TurnSystem._execute_turn_start()
		EventBus.phase_changed.disconnect(on_phase)
		assert_eq(seen.size(), 2)
		assert_false(seen[0], "cleared before the phase begins")
		assert_false((seen[1] as GuestInstance).can_act(), "a TURN_START arrival waits a turn")
		TurnSystem.current_phase = TurnSystem.Phase.IDLE

	func test_guest_flag_check_reads_arrived_this_turn():
		var new_guest := BoardSystem.summon_guest(_def("hungry_traveler"))
		var settled := GuestInstance.new(_def("hungry_traveler"))
		assert_true(new_guest.has_flag("arrived_this_turn"))
		assert_false(settled.has_flag("arrived_this_turn"))
		assert_true(_check(new_guest, false))
		assert_false(_check(new_guest, true), "invert: has been on the street since before this turn")
		assert_false(_check(settled, false))
		assert_true(_check(settled, true))
		assert_has(GuestInstance.FLAGS, "arrived_this_turn", "a supported flag (no unknown-flag warning)")

	func test_the_condition_is_not_a_turn_number_condition():
		## It reads instance state, not the turn number: no turn signature (the Night
		## snapshot rule for conditions that read the turn).
		var condition := SkillConditionFactory.create(
			{"type": "guest_flag_check", "flag": "arrived_this_turn", "target": "guest"})
		assert_null(condition.get_turn_signature(null, 7))

	func test_the_night_snapshot_ignores_the_flag():
		## Cleared at the next turn's start before anything reads it, so it never changes
		## the future: two end-of-turn states that differ only in it are the same state.
		var guest := BoardSystem.summon_guest(_def("hungry_traveler"))
		var marked := NightStateSnapshot.capture(BoardSystem, 1)
		guest.arrived_this_turn = false
		var settled := NightStateSnapshot.capture(BoardSystem, 2)
		assert_eq(marked, settled, "the flag is left out")
		assert_false("arrived_this_turn" in settled)
		guest.current_money += 1
		assert_ne(NightStateSnapshot.capture(BoardSystem, 2), settled, "other guest fields still count")


# =============================================================================
# Full turns: when each kind of arrival first acts
# =============================================================================

class ArrivalTurnBase:
	## A ledger of arrivals and actions through the real TurnSystem.
	extends "res://test/helpers/turn_test_base.gd"

	var arrivals: Array = []  # [{guest, turn, phase}]
	var moves: Array = []  # [{guest, turn, phase, from, to}]
	var entries: Array = []  # [{guest, turn, stall}]
	var encounters: Array = []  # [{beast, guest, turn, phase}]
	## Callables run on EventBus.turn_started (TURN_START effects): f(turn: int).
	var on_turn_start: Callable = Callable()
	var on_turn_end: Callable = Callable()

	func before_each():
		super.before_each()
		arrivals.clear()
		moves.clear()
		entries.clear()
		encounters.clear()
		on_turn_start = Callable()
		on_turn_end = Callable()
		EventBus.guest_spawned.connect(_on_spawned)
		EventBus.guest_moved.connect(_on_moved)
		EventBus.guest_entered_stall.connect(_on_entered)
		EventBus.beast_interacted.connect(_on_encounter)
		EventBus.turn_started.connect(_on_turn_started)
		EventBus.turn_ended.connect(_on_turn_ended)

	func after_each():
		EventBus.guest_spawned.disconnect(_on_spawned)
		EventBus.guest_moved.disconnect(_on_moved)
		EventBus.guest_entered_stall.disconnect(_on_entered)
		EventBus.beast_interacted.disconnect(_on_encounter)
		EventBus.turn_started.disconnect(_on_turn_started)
		EventBus.turn_ended.disconnect(_on_turn_ended)
		await super.after_each()

	func _phase() -> String:
		return TurnSystem.Phase.keys()[TurnSystem.current_phase].to_lower()

	func _on_spawned(guest) -> void:
		arrivals.append({"guest": guest, "turn": TurnSystem.current_turn, "phase": _phase()})

	func _on_moved(guest, from, to) -> void:
		moves.append({"guest": guest, "turn": TurnSystem.current_turn, "phase": _phase(),
			"from": from, "to": to})

	func _on_entered(guest, stall) -> void:
		entries.append({"guest": guest, "turn": TurnSystem.current_turn, "stall": stall})

	func _on_encounter(beast, guest) -> void:
		encounters.append({"beast": beast, "guest": guest, "turn": TurnSystem.current_turn,
			"phase": _phase()})

	func _on_turn_started(turn: int) -> void:
		if on_turn_start.is_valid():
			on_turn_start.call(turn)

	func _on_turn_ended(turn: int) -> void:
		if on_turn_end.is_valid():
			on_turn_end.call(turn)

	# --- Queries ------------------------------------------------------------------

	func _def(guest_id: String) -> GuestDefinition:
		return ContentRegistry.get_definition("guests", guest_id) as GuestDefinition


	func arrivals_of(guest_id: String, summoned: bool) -> Array:
		return arrivals.filter(func(a): return a.guest.definition.id == guest_id \
			and a.guest.is_summoned() == summoned)

	func actions_on(guest: GuestInstance, turn: int) -> Array:
		## Every action the guest took on `turn`: moves, stall entries, Encounters it started.
		var result: Array = []
		for m in moves:
			if m.guest == guest and m.turn == turn:
				result.append("moved in %s" % m.phase)
		for e in entries:
			if e.guest == guest and e.turn == turn:
				result.append("entered %s" % e.stall.definition.id)
		for e in encounters:
			if e.beast == guest and e.turn == turn:
				result.append("encountered %s" % e.guest.instance_id)
		return result

	func moved_on(guest: GuestInstance, turn: int) -> bool:
		return moves.any(func(m): return m.guest == guest and m.turn == turn)

	func assert_waits_one_turn(arrival: Dictionary, label: String) -> void:
		## The arrival takes no action on its arrival turn and moves the turn after.
		var guest: GuestInstance = arrival.guest
		assert_eq(actions_on(guest, arrival.turn), [],
			"%s (%s, turn %d %s) takes no action on its arrival turn" % [
				label, guest.instance_id, arrival.turn, arrival.phase])
		assert_true(moved_on(guest, arrival.turn + 1),
			"%s moves on turn %d, the turn after it arrived: %s" % [
				label, arrival.turn + 1, actions_on(guest, arrival.turn + 1)])

	func assert_no_one_acts_on_their_arrival_turn() -> void:
		for arrival in arrivals:
			assert_eq(actions_on(arrival.guest, arrival.turn), [],
				"%s (%s) arrived on turn %d (%s) and did not act" % [
					arrival.guest.instance_id, arrival.guest.definition.id, arrival.turn, arrival.phase])


class TestMonkeyKingClones:
	extends ArrivalTurnBase

	func test_a_clone_from_a_service_stall_finishing_waits_a_turn():
		## Monkey King (F3 J3) enters Stone Stacking (Joy 2, 3 turns) behind index 1 on
		## turn 2. It finishes in turn 5's SERVICE_RESOLUTION with Joy 1 left: a clone
		## arrives on index 1. The parent walks on in turn 5; the clone stays until turn 6.
		setup_custom_queue(["monkey_king"])
		await place_stall("stone_stacking", slot_behind_path(1))
		await play_turns(6)
		var clones := arrivals_of("monkey_king", true)
		assert_eq(clones.size(), 1, "one clone: %s" % [clones])
		if clones.size() != 1:
			return
		assert_eq(clones[0].turn, 5)
		assert_eq(clones[0].phase, "service_resolution")
		assert_waits_one_turn(clones[0], "the service-stall clone")
		var king: GuestInstance = arrivals_of("monkey_king", false)[0].guest
		assert_true(moved_on(king, 5), "the parent walks on the same turn")
		assert_no_one_acts_on_their_arrival_turn()
		assert_no_violations()

	func test_hotpot_round_clones_wait_a_turn():
		## Hotpot T1 (Food 2, Fee 1, 2 turns, 1 seat): the Monkey King's rounds end on turns
		## 4 and 6, each cloning him in SERVICE_RESOLUTION onto the walkway in front.
		setup_custom_queue(["monkey_king"])
		await place_stall("hotpot", slot_behind_path(1))
		await play_turns(8)
		var round_clones := arrivals_of("monkey_king", true).filter(
			func(a): return a.phase == "service_resolution")
		assert_eq(round_clones.map(func(a): return a.turn), [4, 6], "a clone per round with needs left")
		for clone in round_clones:
			assert_waits_one_turn(clone, "the Hotpot round clone")
		assert_no_one_acts_on_their_arrival_turn()
		assert_no_violations()

	func test_a_clone_from_a_turn_start_effect_waits_a_turn():
		## A TURN_START effect fulfills 1 Joy for the Monkey King on turn 3 (it stands on
		## index 1): the clone arrives in TURN_START and stays while the parent walks on.
		setup_custom_queue(["monkey_king"])
		on_turn_start = func(turn: int) -> void:
			if turn == 3:
				var king: GuestInstance = arrivals_of("monkey_king", false)[0].guest
				BoardSystem.fulfill_and_notify(king, "joy", 1, null)
		await play_turns(5)
		var clones := arrivals_of("monkey_king", true)
		assert_eq(clones.size(), 1)
		if clones.size() != 1:
			return
		assert_eq(clones[0].turn, 3)
		assert_eq(clones[0].phase, "turn_start")
		assert_waits_one_turn(clones[0], "the TURN_START clone")
		assert_true(moved_on(arrivals_of("monkey_king", false)[0].guest, 3), "the parent walks on")
		assert_no_violations()

	func test_a_new_clone_is_fulfilled_passively_and_clones_on_its_arrival_turn():
		## PLAYER_ACTION of turn 2: a Monkey King arrives on index 3 and is fulfilled by a
		## spell-like effect (+1 Joy), so clone A arrives. A Cat on index 4 is fed and
		## Ascends: its area effect (+1 Joy within 1 tile) fulfills the King and the
		## brand-new clone A, and both clone again (passive: allowed on the arrival turn).
		## Nobody new moves until turn 3, when they all walk.
		setup_custom_queue(["hungry_traveler"])
		var state := {}
		await play_turns(2, func(turn: int) -> void:
			if turn != 2:
				return
			var king := BoardSystem.summon_guest(_def("monkey_king"), "", 3)
			king.summoned = false  # tell it apart from its clones, as if it came from the wave
			BoardSystem.fulfill_and_notify(king, "joy", 1, null)
			var first_clones := arrivals_of("monkey_king", true)
			state["clone_a"] = first_clones[0].guest if first_clones.size() == 1 else null
			var cat := BoardSystem.summon_guest(_def("cat"), "", 4)
			BoardSystem.fulfill_and_notify(cat, "food", 1, null)
			await TurnSystem.flush_and_sweep()
			state["cat_ascended"] = cat not in BoardSystem.active_guests)
		assert_true(state.get("cat_ascended", false), "the Cat Ascended")
		var clone_a: GuestInstance = state.get("clone_a")
		assert_not_null(clone_a, "clone A arrived")
		if clone_a == null:
			return
		assert_eq(clone_a.get_remaining_need("joy"), 1, "the area effect fulfilled the new clone")
		var clones := arrivals_of("monkey_king", true)
		assert_eq(clones.size(), 3, "A, then one each from the King and clone A: %s" % [clones])
		var second_wave := clones.filter(func(a): return a.guest != clone_a)
		assert_eq(second_wave.map(func(a): return a.guest.get_remaining_need("joy")), [1, 1],
			"the King's second clone and clone A's own clone, both with Joy 1 left")
		for clone in clones:
			assert_eq(clone.turn, 2)
			assert_eq(clone.phase, "player_action")
			assert_false(clone.guest.can_act(), "%s waits" % clone.guest.instance_id)
		await continue_turns(1)
		for clone in clones:
			assert_waits_one_turn(clone, "the passive clone")
		assert_waits_one_turn(arrivals_of("monkey_king", false)[0], "the King")
		assert_no_violations()


class TestQueuePullsAndSummons:
	extends ArrivalTurnBase

	func _red_bean_restocks_at_turn_start(turn: int) -> StallInstance:
		## A Red Bean, empty, that restocks at the start of `turn` (its restock pulls the
		## next queued guest in during TURN_START).
		var red_bean: StallInstance = await place_stall("red_bean", slot_behind_path(5))
		red_bean.current_stock = 0
		red_bean.restock_cooldown = turn
		return red_bean

	func test_a_red_bean_turn_start_pull_waits_a_turn():
		## Turn 1's TURN_START: Red Bean restocks and pulls the first queued guest in. It
		## stays on the entry while turn 1's regular arrival joins it; both walk on turn 2.
		setup_custom_queue(["hungry_traveler", "playful_child", "samurai"])
		await _red_bean_restocks_at_turn_start(1)
		await play_turns(3)
		assert_eq(arrivals.size(), 3)
		assert_eq(arrivals[0].guest.definition.id, "hungry_traveler")
		assert_eq(arrivals[0].turn, 1)
		assert_eq(arrivals[0].phase, "turn_start", "the pull")
		assert_eq(arrivals[1].phase, "guest_spawn", "the regular arrival")
		assert_waits_one_turn(arrivals[0], "the Red Bean pull")
		assert_waits_one_turn(arrivals[1], "the regular arrival")
		assert_no_one_acts_on_their_arrival_turn()
		assert_no_violations()

	func test_a_lantern_bearer_pulled_at_turn_start_waits_with_its_copies():
		setup_custom_queue(["lantern_bearer", "hungry_traveler", "playful_child", "samurai"])
		await _red_bean_restocks_at_turn_start(1)
		await play_turns(3)
		var bearer := arrivals_of("lantern_bearer", false)
		assert_eq(bearer.size(), 1)
		assert_eq(bearer[0].phase, "turn_start")
		var copies: Array = arrivals.filter(func(a): return a.guest.is_summoned())
		assert_eq(copies.size(), 2, "two Lantern copies")
		assert_waits_one_turn(bearer[0], "the pulled Lantern Bearer")
		for copy in copies:
			assert_eq(copy.turn, 1)
			assert_eq(copy.phase, "turn_start", "copies arrive inside the bearer's Arrive")
			assert_waits_one_turn(copy, "a Lantern copy")
		assert_no_one_acts_on_their_arrival_turn()
		assert_no_violations()

	func test_lantern_copies_from_the_queue_first_act_next_turn():
		setup_custom_queue(["lantern_bearer", "hungry_traveler", "playful_child"])
		await play_turns(3)
		var copies: Array = arrivals.filter(func(a): return a.guest.is_summoned())
		assert_eq(copies.size(), 2)
		for copy in copies:
			assert_eq(copy.phase, "guest_spawn")
			assert_waits_one_turn(copy, "a Lantern copy")
		assert_no_violations()

	func test_cat_ladys_cat_waits_a_turn():
		## From the queue (GUEST_SPAWN), and when Red Bean pulls Cat Lady in at TURN_START.
		setup_custom_queue(["cat_lady", "cat_lady", "hungry_traveler"])
		await _red_bean_restocks_at_turn_start(1)
		await play_turns(3)
		var cats := arrivals_of("cat", true)
		assert_eq(cats.map(func(a): return a.phase), ["turn_start", "guest_spawn"],
			"one Cat with the pulled Cat Lady, one with the regular one")
		for cat in cats:
			assert_eq(cat.turn, 1)
			assert_waits_one_turn(cat, "Cat Lady's Cat")
		for lady in arrivals_of("cat_lady", false):
			assert_waits_one_turn(lady, "Cat Lady")
		assert_no_violations()

	func test_a_guest_arriving_in_turn_end_waits_for_the_next_turn():
		## TURN_END comes after the turn's last action phase; the next turn's start settles
		## the arrival, so it first acts then.
		setup_custom_queue(["hungry_traveler", "playful_child"])
		on_turn_end = func(turn: int) -> void:
			if turn == 1:
				BoardSystem.summon_guest(_def("samurai"), "", 2)
		await play_turns(3)
		var late := arrivals_of("samurai", true)
		assert_eq(late.size(), 1)
		assert_eq(late[0].phase, "turn_end")
		assert_waits_one_turn(late[0], "the TURN_END arrival")
		assert_no_violations()


class TestBeasts:
	extends ArrivalTurnBase

	func test_a_new_beast_neither_moves_nor_starts_encounters():
		## A Kappa (reverse, steals Coins) arrives on index 3 in turn 4's TURN_START. The
		## Hungry Traveler walks from index 2 onto it in GUEST_MOVEMENT. The new Kappa
		## neither moves nor starts an Encounter that turn; it moves on turn 5.
		setup_custom_queue(["hungry_traveler"])
		on_turn_start = func(turn: int) -> void:
			if turn == 4:
				BoardSystem.summon_guest(_def("kappa"), "", 3)
		await play_turns(5)
		var kappa := arrivals_of("kappa", true)
		assert_eq(kappa.size(), 1)
		if kappa.is_empty():
			return
		assert_eq(kappa[0].phase, "turn_start")
		assert_eq(encounters.filter(func(e): return e.turn == 4), [], "no Encounter on its arrival turn")
		var traveler: GuestInstance = arrivals_of("hungry_traveler", false)[0].guest
		assert_true(moved_on(traveler, 4), "the traveler was not stopped by an Encounter")
		assert_waits_one_turn(kappa[0], "the new Kappa")
		assert_no_violations()

	func test_a_settled_beast_can_encounter_a_new_guest():
		## Being Encountered is the Beast's action, done to the guest: a Kappa summoned on
		## index 4 in turn 1 moves onto index 3 in turn 2, where a guest arrived in turn 2's
		## TURN_START, and steals its Coins.
		setup_custom_queue(["playful_child"])
		var state := {}
		on_turn_start = func(turn: int) -> void:
			if turn == 2:
				state["new_guest"] = BoardSystem.summon_guest(_def("hungry_traveler"), "", 3)
		await play_turns(2, func(turn: int) -> void:
			if turn == 1:
				BoardSystem.summon_guest(_def("kappa"), "", 4))
		var new_guest: GuestInstance = state.get("new_guest")
		assert_not_null(new_guest)
		var met := encounters.filter(func(e): return e.guest == new_guest)
		assert_eq(met.size(), 1, "the new guest was Encountered: %s" % [encounters])
		if met.size() == 1:
			assert_eq(met[0].turn, 2)
			assert_eq(met[0].beast.definition.id, "kappa")
		assert_eq(actions_on(new_guest, 2), [], "but it took no action itself")
		assert_no_violations()


class TestBeastCall:
	## Beast Call is cast in PLAYER_ACTION: the Beast first moves next turn (unchanged).
	extends "res://test/helpers/session_test_base.gd"

	func test_a_beast_call_beast_first_acts_next_turn():
		await start_session()
		var moved: Array = []
		var on_moved := func(guest, _from, _to) -> void:
			moved.append([guest, TurnSystem.current_turn])
		EventBus.guest_moved.connect(on_moved)
		var spell := give_card("beast_call")
		var tile_pos: Vector2i = BoardSystem.board.paths[0].get_tile_at_index(3).position
		var cast_turn := TurnSystem.current_turn
		assert_true(await session.play_card(spell, tile_pos))
		var beasts := BoardSystem.active_guests.filter(func(g): return g.is_mythical_beast())
		assert_eq(beasts.size(), 1)
		if beasts.size() == 1:
			var beast: GuestInstance = beasts[0]
			assert_false(beast.can_act(), "arrived this turn")
			await next_turn()
			assert_true(beast.can_act(), "settled at the next turn's start")
			assert_true(moved.any(func(m): return m[0] == beast and m[1] == cast_turn + 1),
				"the Beast moves on the turn after the cast")
		EventBus.guest_moved.disconnect(on_moved)

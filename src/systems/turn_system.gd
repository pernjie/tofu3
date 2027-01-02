# src/systems/turn_system.gd
extends Node

## Turn flow and phase orchestration.
## Manages the sequence of phases within each turn.

enum Phase {
	IDLE,
	TURN_START,
	SERVICE_RESOLUTION,
	BEAST_MOVEMENT,
	GUEST_MOVEMENT,
	BEAST_INTERACTION,
	STALL_ENTRY,
	GUEST_SPAWN,
	PLAYER_ACTION,
	TURN_END
}

## Why Dawn came early (EventBus.dawn_reached; decided by DawnCutoff). NONE: it didn't;
## play on. TURN_CAP: the Night ran its hard turn cap past Midnight (a bug if it ever
## happens). REPEATED_STATE: nothing is left to arrive and the street is back in a state
## it was in earlier this Night, so nothing can ever change again (fast-forward).
enum DawnReason { NONE = -1, TURN_CAP, REPEATED_STATE }

const BULK_WAIT_DURATION: int = 3
## Dawn drifts back every guest on the street in passes: a guest that arrives while the
## others leave (an on_descended summon) leaves in the next pass. More passes than this
## means arrivals keep coming; Dawn then logs an error and ends the Night anyway.
const DAWN_MAX_DRIFT_PASSES: int = 3

var current_turn: int = 0
var current_phase: Phase = Phase.IDLE
var is_running: bool = false
var waiting_for_player: bool = false

# Level completion tracking
var _level_complete_emitted: bool = false
var _midnight_emitted: bool = false
var midnight_threshold_fraction: float = 0.0
var _initial_core_guest_count: int = 0
## When the Night must end early at Dawn: the turn cap after Midnight and the
## fast-forward (_check_dawn). Reset each Night; tests lower its cap through it.
var dawn_cutoff := DawnCutoff.new()
# Incremented by start_level(); a turn coroutine started for an earlier level
# stops at its next phase boundary instead of running on the new level.
var _level_epoch: int = 0
# Turn coroutines currently in flight (see is_busy()).
var _active_turn_coroutines: int = 0


func is_after_midnight() -> bool:
	return _midnight_emitted


func get_night_progress() -> NightProgress:
	## Read-only night progress for the Top HUD's Midnight state, from the same counts the
	## midnight check uses (see _execute_guest_spawn and NightProgress).
	var progress := NightProgress.new()
	progress.turn = current_turn
	progress.core_queued = _core_guests_in_queue()
	progress.midnight_threshold = _midnight_threshold_count()
	progress.after_midnight = _midnight_emitted
	progress.core_total = _initial_core_guest_count
	progress.core_left = _core_guests_left()
	return progress


func is_busy() -> bool:
	## True while a turn coroutine is still resolving phases (including the
	## tail of a turn after the level ended). Headless drivers wait for this to
	## clear before tearing a level down or starting the next one.
	return _active_turn_coroutines > 0


# External references
var board_system = null  # Set via set_board_system()
var board_view: BoardView = null  # Set via set_board_view(); null when headless
var status_effect_system: StatusEffectSystem = null  # Set via set_status_effect_system()
var trigger_system = null  # Set via set_trigger_system()
var serve_resolver := ServeResolver.new()  # Serves a guest; shares the references above


func _ready() -> void:
	EventBus.level_lost.connect(stop_level)


func set_board_system(system) -> void:
	board_system = system
	serve_resolver.board_system = system


func set_board_view(view: BoardView) -> void:
	board_view = view
	serve_resolver.board_view = view


func set_status_effect_system(system: StatusEffectSystem) -> void:
	status_effect_system = system


func set_trigger_system(system) -> void:
	trigger_system = system
	serve_resolver.trigger_system = system


func _resolve_pre_move(guest: GuestInstance) -> Dictionary:
	## Fire on_pre_move triggers and return the movement_result dictionary.
	## Callers read movement_result.get("direction", 1) for movement direction.
	var context = TriggerContext.for_pre_move(guest)

	if trigger_system:
		trigger_system.trigger_entity_skills(SkillTriggers.ON_PRE_MOVE, context, [guest])

	return context.movement_result


func _resolve_pre_encounter(beast: GuestInstance, guest: GuestInstance) -> Dictionary:
	## Fire on_pre_encounter triggers and return the encounter_result dictionary.
	## Callers check encounter_result.get("blocked", false) and read benefit_multiplier.
	var context = TriggerContext.for_pre_encounter(beast, guest)

	if trigger_system:
		trigger_system.trigger_entity_skills(SkillTriggers.ON_PRE_ENCOUNTER, context, [guest])

	return context.encounter_result


func _resolve_pre_enter_stall(guest: GuestInstance, stall: StallInstance) -> Dictionary:
	## Fire on_pre_enter_stall triggers and return the entry_result dictionary.
	## Callers check entry_result.get("blocked", false).
	var context = TriggerContext.for_pre_enter_stall(guest, stall)

	if trigger_system:
		trigger_system.trigger_entity_skills(SkillTriggers.ON_PRE_ENTER_STALL, context, [guest, stall])

	return context.entry_result


func _resolve_pre_fee_check(guest: GuestInstance, stall: StallInstance, charge: int, check: String) -> void:
	## The one Fee hook: fire on_pre_fee_check right before the guest's Coins are checked
	## against a stall's Fee of `charge` Coins (context.amount; context.extra
	## "fee_check" = check: "entry" or "another_round"). Only Fees fire it: other stall
	## charges, such as Oden's extra Coin (ServeResolver._pay_coins_instead_of_stock), are not Fees
	## (Pern Jie, 2026-12-31). Skills may change the guest's Coins (Money Toad: 1 Coin to
	## a guest exactly 1 short); the caller's affordability check reads them afterwards.
	## Nothing fires for a Free stall (0). Only called where a guest is really about to be
	## checked: never from previews or display code, which read
	## StallInstance.can_serve_guest (pure).
	if charge <= 0 or not trigger_system:
		return
	var context = TriggerContext.create(SkillTriggers.ON_PRE_FEE_CHECK)
	context.with_guest(guest)
	context.with_stall(stall)
	context.with_source(guest)
	context.with_target(guest)
	context.with_amount(charge)
	context.with_extra("fee_check", check)
	trigger_system.trigger_entity_skills(SkillTriggers.ON_PRE_FEE_CHECK, context, [guest, stall])


func _passes_fee_check(guest: GuestInstance, stall: StallInstance, check: String) -> bool:
	## Whether the stall can serve the guest (StallInstance.can_serve_guest), with the
	## Fee step in between: only a stall that could serve the guest apart from the Fee
	## (can_serve_guest_ignoring_fee: the need, Stock, a seat) fires on_pre_fee_check
	## for its live Fee, then affordability is read on the Coins after it. Shared by
	## stall entry ("entry") and another round ("another_round").
	if not stall.can_serve_guest_ignoring_fee(guest):
		return false
	_resolve_pre_fee_check(guest, stall, stall.get_cost_to_guest(), check)
	return stall.can_serve_guest(guest)


func _starts_another_round(guest: GuestInstance, stall: StallInstance, round_fulfilled: int) -> bool:
	## Whether a guest whose serve offered another round (service_result.repeat_service,
	## Hotpot) stays seated for it. Runs after the round fulfilled the need, charged the
	## live Fee and fired its Serve: / Need fulfilled: triggers; the caller has already
	## skipped guests who are Ascending, Banished or off the street. The guest stays only
	## if the round that just finished fulfilled something (round_fulfilled: what its serve
	## actually fulfilled, after on_pre_fulfill and every hit, from ServeResolver.emit_serve_events), it
	## is still seated in this Service stall, the stall can still serve it
	## (StallInstance.can_serve_guest: the stall's need is unmet, the live Fee is
	## affordable, a seat: the guest keeps their own) and the stall is not Closed. The
	## Fee step fires on_pre_fee_check last (_passes_fee_check "another_round"), so a
	## Money Toad can top up a guest 1 Coin short for every round that will start.
	##
	## A round that fulfilled nothing never repeats (Pern Jie, 2026-12-31): a Fulfillment-0
	## round (a Hotpot beside Smelly Tofu, Bewitched, Numb) would otherwise repeat the
	## same empty round forever for a guest who can always pay (a Free stall, a Money Toad
	## top-up), holding the seat and the Night open. The guest leaves as usual instead.
	##
	## Entry refusals (on_pre_enter_stall: Wet, Trance, a Noble at a Free stall, the
	## Taster's Fulfillment check) are not re-run: the guest is already seated and is not
	## entering, so a Wet guest keeps its Wet and is not turned away (Pern Jie,
	## 2026-12-29). Closed is kept because it also blocks the serve itself
	## (closed_block_service): another round there would only hold the seat for a serve
	## that fulfills nothing. The new round is not a new entry: no Enter: triggers fire, and
	## the one-visit rule (GuestInstance.entered_stalls) does not apply: it is the same visit.
	if round_fulfilled <= 0:
		return false
	if stall.get_operation_model() != "service":
		return false
	if not guest.is_in_stall or guest.current_stall != stall or guest.is_exiting:
		return false
	if stall.has_status("closed"):
		return false
	return _passes_fee_check(guest, stall, "another_round")


func flush_and_sweep() -> void:
	## Flush skill-effect animations, then process banished guests and ascend
	## any newly-satisfied guests.
	## Loops until no more pending banishments or ascensions remain.
	## Called internally by TurnSystem phases, and externally by game.gd for
	## non-phase actions (spell casting) that may satisfy guests.
	await AnimationCoordinator.play_batch()

	if not board_system:
		return

	while true:
		# Sweep banished guests (animation already played in the batch above)
		var newly_banished: Array[GuestInstance] = []
		for guest in board_system.active_guests:
			if guest.is_banished:
				newly_banished.append(guest)

		for guest in newly_banished:
			_handle_guest_banishment(guest)

		# Reposition remaining guests on tiles vacated by banishment, then
		# flush on_banish skill-effect animations
		if not newly_banished.is_empty():
			TileOccupancyManager.queue_all_repositions(newly_banished)
			await AnimationCoordinator.play_batch()

		# Sweep ascending guests (need animation queued + played)
		var newly_ascending: Array[GuestInstance] = []
		for guest in board_system.active_guests:
			if not guest.is_exiting and (guest.are_all_needs_fulfilled() or guest.force_ascend):
				guest.is_exiting = true
				newly_ascending.append(guest)

		if newly_ascending.is_empty() and newly_banished.is_empty():
			break

		if not newly_ascending.is_empty():
			for guest in newly_ascending:
				if board_view:
					board_view.queue_guest_ascend(guest)
			await AnimationCoordinator.play_batch()

			for guest in newly_ascending:
				_handle_guest_ascension(guest)

			# Reposition remaining guests on tiles vacated by ascension
			TileOccupancyManager.queue_all_repositions(newly_ascending)

			# Flush repositions + animations from on_ascend skill effects,
			# then loop to check if those effects satisfied or banished more guests
			await AnimationCoordinator.play_batch()


func _refresh_stall_entity(stall: StallInstance) -> void:
	## Refresh a stall entity's labels and visual state after state changes.
	if board_view:
		board_view.refresh(stall)


func _handle_bulk_service_entry(guest: GuestInstance, stall: StallInstance) -> void:
	## Handle a guest entering a bulk_service stall. Sets wait timers and
	## checks if capacity is filled to transition to SERVING.
	stall.bulk_phase = StallInstance.BulkPhase.WAITING
	guest.wait_turns_remaining = BULK_WAIT_DURATION

	# Reset wait timers for all OTHER occupants
	for other in stall.current_occupants:
		if other != guest:
			other.wait_turns_remaining = BULK_WAIT_DURATION

	# Check if capacity is now filled → transition to SERVING
	if stall.current_occupants.size() == stall.get_capacity():
		stall.bulk_phase = StallInstance.BulkPhase.SERVING
		var total_multiplier: float = 0.0
		for occ in stall.current_occupants:
			total_multiplier += occ.get_stat("service_duration_multiplier", 1.0)
		var avg_multiplier = total_multiplier / stall.current_occupants.size()
		var base_duration = stall.get_service_duration()
		var duration = maxi(1, int(base_duration * avg_multiplier))
		for occ in stall.current_occupants:
			occ.service_turns_remaining = duration

	_refresh_stall_entity(stall)


func _tick_bulk_waiting(stall: StallInstance, timed_out_by_stall: Array) -> void:
	## Tick waiting countdown for guests in a bulk_service stall in WAITING phase.
	## Collects timed-out guests for removal in Phase 3.
	var timed_out: Array[GuestInstance] = []

	for guest in stall.current_occupants:
		guest.wait_turns_remaining -= 1
		if board_view:
			board_view.queue_wait_tick(guest, guest.wait_turns_remaining)
		if guest.wait_turns_remaining <= 0:
			timed_out.append(guest)

	for guest in timed_out:
		timed_out_by_stall.append({"guest": guest, "stall": stall})


# =============================================================================
# Turn Control
# =============================================================================

func start_level() -> void:
	## Begin turn processing for a level.
	current_turn = 0
	current_phase = Phase.IDLE
	_level_epoch += 1
	is_running = true
	waiting_for_player = false
	_level_complete_emitted = false
	_midnight_emitted = false
	dawn_cutoff.reset()
	midnight_threshold_fraction = 0.0
	_initial_core_guest_count = 0
	if board_system:
		for guest_def in board_system.guest_queue:
			if guest_def.is_core_guest:
				_initial_core_guest_count += 1

	GameManager.reset_level_state()
	EventBus.level_started.emit()
	advance_turn()


func stop_level() -> void:
	## Stop turn processing.
	is_running = false
	current_phase = Phase.IDLE


func advance_turn() -> void:
	## Start the next turn.
	if not is_running:
		return

	current_turn += 1
	_execute_turn()


func player_action_complete() -> void:
	## Called when the player has finished their action for the turn.
	if current_phase == Phase.PLAYER_ACTION and waiting_for_player:
		waiting_for_player = false
		_continue_after_player_action()


# =============================================================================
# Turn Execution
# =============================================================================

func _execute_turn() -> void:
	## Execute all phases of a turn in order.
	## Stops between phases once the level has ended (won or lost mid-turn),
	## so no further phases mutate a finished level.
	_active_turn_coroutines += 1
	await _execute_turn_phases(_level_epoch)
	_active_turn_coroutines -= 1


func _execute_turn_phases(epoch: int) -> void:
	var phases: Array[Callable] = [
		_execute_turn_start,
		_execute_service_resolution,
		_execute_beast_movement,
		_execute_guest_movement,
		_execute_beast_interaction,
		_execute_stall_entry,
		_execute_guest_spawn,
	]
	for phase in phases:
		await phase.call()
		if not is_running or epoch != _level_epoch:
			return
	_execute_player_action()
	# Turn end happens after player action completes


func _continue_after_player_action() -> void:
	## Continue turn after player finishes their action: TURN_END, then Dawn if the Night
	## must end now (_check_dawn), else the next turn.
	_active_turn_coroutines += 1
	var epoch := _level_epoch
	await _execute_turn_end()
	if is_running and epoch == _level_epoch:
		var dawn := _check_dawn()
		if dawn != DawnReason.NONE:
			await _bring_dawn(dawn)
	_active_turn_coroutines -= 1

	# Start next turn if level still running
	if is_running and epoch == _level_epoch:
		advance_turn()


func _set_phase(phase: Phase) -> void:
	current_phase = phase
	var phase_name = Phase.keys()[phase].to_lower()
	EventBus.phase_changed.emit(phase_name)


# =============================================================================
# Phase Implementations
# =============================================================================

func _execute_turn_start() -> void:
	## TURN_START: Trigger on_turn_start skills, tick cooldowns.
	# First, before anything can spawn: guests that arrived last turn may act from now on.
	_settle_arrivals()
	_set_phase(Phase.TURN_START)

	# Tick cooldowns on stalls
	var restocked_stalls: Array[StallInstance] = []
	if board_system:
		for stall in board_system.get_all_stalls():
			if stall.restock_cooldown > 0:
				stall.restock_cooldown -= 1
				if stall.restock_cooldown == 0:
					board_system.restock_stall(stall)
					restocked_stalls.append(stall)
				else:
					# Cooldown ticked but not yet restocked — update labels only
					if board_view:
						board_view.refresh_stall_labels(stall)

	await AnimationCoordinator.play_batch()

	# Reset deck before emitting turn_started, so on_turn_start skills
	# (e.g. grant_bonus_play) apply after the reset and aren't overwritten.
	if board_system and board_system.deck_system:
		board_system.deck_system.start_turn()

	# Emit events after animations
	EventBus.turn_started.emit(current_turn)
	for stall in restocked_stalls:
		EventBus.stall_restocked.emit(stall)

	# Flush & sweep: play skill-effect animations, ascend newly-satisfied guests
	await flush_and_sweep()


func _settle_arrivals() -> void:
	## The arrival rule's turn boundary: clear arrived_this_turn on every guest on the street
	## (GuestInstance.can_act). Runs first thing in a turn, before TURN_START does anything,
	## so a guest that arrives later this turn (a TURN_START restock pulling a guest in, a
	## service-stall completion's clone, a spell in PLAYER_ACTION, a TURN_END effect) stays
	## marked until the next turn begins: arriving in turn T, it first acts in turn T + 1.
	## Guests that left the street are gone from active_guests; nothing reads their flag.
	if not board_system:
		return
	for guest in board_system.active_guests:
		guest.arrived_this_turn = false


func _execute_service_resolution() -> void:
	## SERVICE_RESOLUTION: Guests in stalls complete service.
	## Bulk service stalls have two phases: WAITING (tick wait countdown) and SERVING.
	_set_phase(Phase.SERVICE_RESOLUTION)

	if not board_system:
		return

	var service_events: Array = []
	var completed_by_stall: Array = []  # [{guest, stall}] — service-completed guests
	var timed_out_by_stall: Array = []  # [{guest, stall}] — bulk wait timeout guests
	var bulk_serve_events: Array = []  # [{stall, guests}] — on_bulk_serve data

	# Phase 1: Tick timers, resolve completions, queue fulfillment animations
	for stall in board_system.get_all_stalls():
		if stall.current_occupants.is_empty():
			continue

		var op_model = stall.get_operation_model()

		# Bulk service WAITING: tick wait countdown, collect timeouts
		if op_model == "bulk_service" and stall.bulk_phase == StallInstance.BulkPhase.WAITING:
			_tick_bulk_waiting(stall, timed_out_by_stall)
			continue

		# Service, bulk_service SERVING, and product: tick service timers
		var is_service = op_model == "service" \
				or (op_model == "bulk_service" and stall.bulk_phase == StallInstance.BulkPhase.SERVING)
		var completed_guests: Array[GuestInstance] = []
		# GuestInstance -> its serve event, when the serve offered another round; Phase 2
		# records what the serve fulfilled on it ("round_fulfilled"), read in Phase 3.
		var repeat_offers: Dictionary = {}

		for guest in stall.current_occupants:
			guest.service_turns_remaining -= 1

			if guest.service_turns_remaining <= 0:
				if is_service:
					var event = serve_resolver.resolve_service_for_guest(guest, stall)
					service_events.append(event)
					if event.get("repeat_service", false):
						repeat_offers[guest] = event
				completed_guests.append(guest)
			elif is_service:
				service_events.append({
					"type": "tick",
					"guest": guest,
					"stall": stall,
					"remaining": guest.service_turns_remaining
				})
				if board_view:
					board_view.queue_service_tick(guest, guest.service_turns_remaining)

		for guest in completed_guests:
			completed_by_stall.append({"guest": guest, "stall": stall,
				"repeat_offer": repeat_offers.get(guest, {})})

		# Collect bulk_serve data for completed bulk_service stalls
		if is_service and not completed_guests.is_empty() and op_model == "bulk_service":
			bulk_serve_events.append({"stall": stall, "guests": completed_guests})

	# Phase 2: Emit service events (guest still in stall for on_serve triggers; a multi-hit
	# course lands its follow-up hits here, before Served)
	for event in service_events:
		if event.has("type") and event.type == "tick":
			EventBus.service_tick.emit(event.guest, event.stall, event.remaining)
		elif event.get("blocked", false):
			pass  # Blocked service — no events emitted
		else:
			event["round_fulfilled"] = serve_resolver.emit_serve_events(event)

	# Phase 2b: Fire on_bulk_serve for completed bulk_service stalls
	for bulk_event in bulk_serve_events:
		var context = TriggerContext.create(SkillTriggers.ON_BULK_SERVE)
		context.with_stall(bulk_event.stall).with_guests(bulk_event.guests).with_source(bulk_event.stall)
		if trigger_system:
			trigger_system.trigger_entity_skills(SkillTriggers.ON_BULK_SERVE, context, [bulk_event.stall])

	# Phase 2c: Reset bulk_phase to IDLE for completed bulk stalls
	for bulk_event in bulk_serve_events:
		bulk_event.stall.bulk_phase = StallInstance.BulkPhase.IDLE
		_refresh_stall_entity(bulk_event.stall)

	# Phase 3: Remove completed/timed-out guests from stall. A guest whose serve offered
	# another round (repeat_service), fulfilled something and can still be served here
	# stays seated and starts a full new round instead; it first ticks in next turn's
	# SERVICE_RESOLUTION.
	var exiting_guests: Array[GuestInstance] = []
	var exit_events: Array = []

	for entry in completed_by_stall:
		var guest = entry.guest
		var stall = entry.stall
		if guest.are_all_needs_fulfilled() or guest.is_banished or guest.force_ascend:
			continue
		if guest not in board_system.active_guests:
			continue
		var offer: Dictionary = entry.repeat_offer
		if not offer.is_empty() and _starts_another_round(guest, stall, offer.get("round_fulfilled", 0)):
			board_system.reset_guest_service(guest)
			if board_view:
				board_view.queue_service_tick(guest, guest.service_turns_remaining)
			continue
		guest.is_in_stall = false
		guest.current_stall = null
		stall.remove_occupant(guest)
		exiting_guests.append(guest)
		exit_events.append({"guest": guest, "stall": stall})

	var stalls_with_timeout: Array[StallInstance] = []

	for entry in timed_out_by_stall:
		var guest = entry.guest
		var stall = entry.stall
		if guest.is_banished or guest.force_ascend:
			continue
		if guest not in board_system.active_guests:
			continue
		guest.is_in_stall = false
		guest.current_stall = null
		stall.remove_occupant(guest)
		exiting_guests.append(guest)
		exit_events.append({"guest": guest, "stall": stall})
		if stall not in stalls_with_timeout:
			stalls_with_timeout.append(stall)

	for stall in stalls_with_timeout:
		_refresh_stall_entity(stall)

	# Phase 4: Queue exit animations + repositioning
	for guest in exiting_guests:
		if board_view and guest.current_tile:
			board_view.queue_guest_move(guest, TileOccupancyManager.get_path_slot(guest, guest.current_tile.position))

	TileOccupancyManager.queue_all_repositions(exiting_guests)

	# Phase 5: Play all animations
	await AnimationCoordinator.play_batch()

	# Phase 6: Emit exit events
	for event in exit_events:
		EventBus.guest_exited_stall.emit(event.guest, event.stall)

	# Phase 7: Flush & sweep
	await flush_and_sweep()

	# Check level completion after ascensions
	_check_level_complete()



func _handle_guest_ascension(guest: GuestInstance) -> void:
	## Handle a guest completing all their needs.
	## Called after animations complete.
	if guest.is_core_guest():
		GameManager.record_guest_ascended()

	EventBus.guest_ascended.emit(guest)

	if board_system:
		board_system.remove_guest(guest)


func _handle_guest_descent(guest: GuestInstance) -> void:
	## Handle a guest leaving unsatisfied (reached path end without fulfilling needs).
	## Called after animations complete.
	EventBus.guest_descended.emit(guest)
	if guest.is_core_guest():
		_charge_drift_back()
	if board_system:
		board_system.remove_guest(guest)


func _charge_drift_back() -> void:
	## What a core guest drifting back costs, on the street or still queued at Dawn: -1
	## Reputation, counted in the run's stats. A guest's on_descended penalties (High
	## Hopes) come on top, through guest_descended.
	GameManager.record_guest_descended()
	if board_system:
		board_system.add_reputation(-1)


func _handle_guest_banishment(guest: GuestInstance) -> void:
	## Handle a guest being banished (forced removal, no reputation penalty).
	## Called after banish animation completes.
	EventBus.guest_banished.emit(guest)

	if board_system:
		board_system.remove_guest(guest)


func _execute_beast_movement() -> void:
	## BEAST_MOVEMENT: Move mythical beasts and resolve interactions at destination.
	_set_phase(Phase.BEAST_MOVEMENT)

	if not board_system or not board_system.board:
		return

	# Reset interaction flags from previous turn
	for guest in board_system.active_guests:
		guest.interacted_this_turn = false

	# Collect beasts that will move (a Beast that arrived this turn can't act yet)
	var beasts: Array[GuestInstance] = []
	for guest in board_system.active_guests:
		if guest.is_mythical_beast() and not guest.is_in_stall and not guest.is_exiting \
				and guest.can_act() and not GuestHold.is_held(guest):
			beasts.append(guest)

	if beasts.is_empty():
		return

	# FIRST PASS: Move all beasts (state changes only)
	var movement_results: Array = []
	var beasts_to_exit: Array[GuestInstance] = []

	for beast in beasts:
		var speed = beast.get_movement_speed()
		var direction = beast.get_move_direction()
		var path = _get_guest_path(beast)

		if path:
			var from_tile = beast.current_tile
			var reached_end = not board_system.advance_guest_on_path(beast, path, speed, direction)
			var to_tile = beast.current_tile

			movement_results.append({
				"beast": beast,
				"from": from_tile,
				"to": to_tile,
				"reached_end": reached_end
			})

			if reached_end:
				beasts_to_exit.append(beast)

	# SECOND PASS: Queue move animations
	var animated_beasts: Array[GuestInstance] = []
	for result in movement_results:
		var beast = result.beast
		if result.from != result.to:
			animated_beasts.append(beast)
			if board_view:
				board_view.queue_guest_move(beast, TileOccupancyManager.get_path_slot(beast, beast.current_tile.position))

	TileOccupancyManager.queue_all_repositions(animated_beasts)
	await AnimationCoordinator.play_batch()

	# Emit movement events for beasts that moved (not exiting)
	for result in movement_results:
		if not result.reached_end and result.from != result.to:
			EventBus.guest_moved.emit(result.beast, result.from, result.to)

	await flush_and_sweep()

	# Resolve interactions at beast destination tiles (beasts that didn't exit)
	var interaction_events: Array = []
	for result in movement_results:
		var beast = result.beast
		if result.reached_end or beast not in board_system.active_guests:
			continue
		var events = _resolve_beast_interactions(beast)
		interaction_events.append_array(events)

	if not interaction_events.is_empty():
		await AnimationCoordinator.play_batch()

		for event in interaction_events:
			EventBus.beast_interacted.emit(event.beast, event.guest)

		await flush_and_sweep()

	# Handle beast exits
	for beast in beasts_to_exit:
		if beast not in board_system.active_guests:
			continue
		_handle_guest_exit(beast)

	if not beasts_to_exit.is_empty():
		await AnimationCoordinator.play_batch()

		for beast in beasts_to_exit:
			if beast not in board_system.active_guests:
				continue
			_finish_guest_exit(beast)

		await flush_and_sweep()


func _execute_guest_movement() -> void:
	## GUEST_MOVEMENT: Move guests along paths.
	_set_phase(Phase.GUEST_MOVEMENT)

	if not board_system or not board_system.board:
		return

	# A wait that no longer holds ends first, so its guest walks on now (EntryWait.is_broken)
	_release_broken_waits()

	# Collect guests that will move (skip beasts — they moved in BEAST_MOVEMENT, guests
	# that interacted with a beast this turn, guests that arrived this turn, and held guests:
	# GuestHold, e.g. waiting at a stall; a held guest resolves nothing of a move, so no
	# on_pre_move (Lost), no step and no Moved)
	var moving_guests: Array[GuestInstance] = []
	for guest in board_system.active_guests:
		if guest.is_in_stall:
			continue
		if guest.is_mythical_beast():
			continue
		if guest.is_exiting:
			continue
		if guest.interacted_this_turn:
			continue
		if not guest.can_act():
			continue
		if GuestHold.is_held(guest):
			continue
		moving_guests.append(guest)

	# Track movement results for events
	var movement_results: Array = []  # [{guest, from, to, reached_end}]
	var guests_to_exit: Array[GuestInstance] = []
	var guests_moved: Array[GuestInstance] = []  # Guests that moved (not exiting)

	# FIRST PASS: Execute all movement logic (state changes only, no animations)
	for guest in moving_guests:
		var speed = guest.get_movement_speed()
		var path = _get_guest_path(guest)

		if path:
			var move_result = _resolve_pre_move(guest)
			var direction = move_result.get(InterceptResult.DIRECTION, 1)
			var from_tile = guest.current_tile
			var reached_end = not board_system.advance_guest_on_path(guest, path, speed, direction)
			var to_tile = guest.current_tile

			movement_results.append({
				"guest": guest,
				"from": from_tile,
				"to": to_tile,
				"reached_end": reached_end
			})

			if from_tile != to_tile:
				guest.entry_wait_spent_at = null  # walked: it may wait again (EntryWait)
			if reached_end:
				guests_to_exit.append(guest)
			elif from_tile != to_tile:
				guests_moved.append(guest)

	# SECOND PASS: Queue move animations with correct slot positions
	# Now all state is settled, TileOccupancyManager can calculate proper slots
	# Include guests that reached the end - they still need to animate to the final tile
	var all_animated_guests: Array[GuestInstance] = []

	for result in movement_results:
		var guest = result.guest
		# Only animate if the guest actually moved (skip if already at end)
		if result.from != result.to:
			all_animated_guests.append(guest)
			var to_tile = guest.current_tile
			# Slot accounts for other guests on the same tile
			if board_view:
				board_view.queue_guest_move(guest, TileOccupancyManager.get_path_slot(guest, to_tile.position))

	# Queue repositioning for non-moving guests only
	TileOccupancyManager.queue_all_repositions(all_animated_guests)

	# Play all movement animations
	await AnimationCoordinator.play_batch()

	# Emit Moved (on_move) for guests that changed tile and stay on the street
	for result in movement_results:
		if not result.reached_end and result.from != result.to:
			EventBus.guest_moved.emit(result.guest, result.from, result.to)

	# Flush & sweep: play skill-effect animations, ascend newly-satisfied guests
	await flush_and_sweep()

	# Handle exits (separate batch for ascend/despawn animations)
	# Skip guests already removed by the sweep (ascended mid-path)
	for guest in guests_to_exit:
		if guest not in board_system.active_guests:
			continue
		_handle_guest_exit(guest)

	if not guests_to_exit.is_empty():
		await AnimationCoordinator.play_batch()

		# Process exit events after animations complete
		for guest in guests_to_exit:
			if guest not in board_system.active_guests:
				continue
			_finish_guest_exit(guest)

		# Flush & sweep after exit event processing
		await flush_and_sweep()

		# Check level completion after processing exits
		_check_level_complete()


func _execute_beast_interaction() -> void:
	## BEAST_INTERACTION: Beasts interact with guests that just moved onto their tiles.
	_set_phase(Phase.BEAST_INTERACTION)

	if not board_system or not board_system.board:
		return

	# Find active beasts that haven't ascended (a Beast that arrived this turn can't start
	# Encounters yet)
	var beasts: Array[GuestInstance] = []
	for guest in board_system.active_guests:
		if guest.is_mythical_beast() and not guest.is_exiting and not guest.are_all_needs_fulfilled() \
				and guest.can_act():
			beasts.append(guest)

	if beasts.is_empty():
		return

	var interaction_events: Array = []
	for beast in beasts:
		var events = _resolve_beast_interactions(beast)
		interaction_events.append_array(events)

	if interaction_events.is_empty():
		return

	await AnimationCoordinator.play_batch()

	for event in interaction_events:
		EventBus.beast_interacted.emit(event.beast, event.guest)

	await flush_and_sweep()


func _get_guest_path(guest: GuestInstance) -> Path:
	## Get the path a guest is on.
	if not board_system or not board_system.board:
		return null

	# Find path containing guest's current tile
	if guest.current_tile:
		for path in board_system.board.paths:
			for tile in path.tiles:
				if tile.position == guest.current_tile.position:
					return path

	# Default to first path
	if board_system.board.paths.size() > 0:
		return board_system.board.paths[0]

	return null


func _handle_guest_exit(guest: GuestInstance) -> void:
	## Handle a guest reaching the end of their path.
	## Called during movement phase - queues animations only.
	guest.is_exiting = true
	if guest.are_all_needs_fulfilled():
		if board_view:
			board_view.queue_guest_ascend(guest)
		guest.set_meta("exit_type", "ascend")
	else:
		if board_view:
			board_view.queue_guest_descend(guest)
		guest.set_meta("exit_type", "descended")


func _finish_guest_exit(guest: GuestInstance) -> void:
	## Resolve a guest that _handle_guest_exit sent off, after its animation played:
	## Ascend if it left fulfilled, else drift back (_handle_guest_descent: -1 Reputation
	## for a core guest, plus any on_descended penalty such as High Hopes).
	if guest.get_meta("exit_type", "descended") == "ascend":
		_handle_guest_ascension(guest)
	else:
		_handle_guest_descent(guest)


func _resolve_beast_interactions(beast: GuestInstance) -> Array:
	## Resolve a beast's interactions with regular guests on the same tile.
	## Fires on_encounter skills on the beast for each eligible guest.
	## Returns array of interaction event dicts. Queues animations, does NOT emit events.
	var events: Array = []

	if not trigger_system:
		return events

	# Find eligible guests on the same tile
	var guests_on_tile = board_system.get_guests_at(beast.current_tile.position)

	for guest in guests_on_tile:
		# Skip self, other beasts, guests in stalls, already interacted guests
		if guest == beast:
			continue
		if guest.is_mythical_beast():
			continue
		if guest.is_in_stall:
			continue
		if guest.interacted_this_turn:
			continue
		# No can_act() check: being Encountered is the Beast's action, done to the guest, so
		# a guest that arrived this turn can be Encountered (passive for it).

		# Fire on_pre_encounter (guest's skills can modify encounter)
		var encounter_result = _resolve_pre_encounter(beast, guest)
		if encounter_result.get(InterceptResult.BLOCKED, false):
			continue

		# Fire on_encounter skills (beast's skills, with guest as target)
		var context = TriggerContext.create(SkillTriggers.ON_ENCOUNTER)
		context.with_guest(guest)
		context.with_source(beast)
		context.with_target(guest)
		context.encounter_result = encounter_result

		var results = trigger_system.trigger_entity_skills(SkillTriggers.ON_ENCOUNTER, context, [beast])

		# Check if any effect succeeded (e.g. fulfill_need found a valid need)
		var any_succeeded = false
		for result in results:
			if result.success:
				any_succeeded = true
				break

		if any_succeeded:
			# Decrement beast's interact need
			beast.fulfill_need("interact", 1)

			# Mark guest as interacted
			guest.interacted_this_turn = true

			events.append({
				"beast": beast,
				"guest": guest,
			})

			# Beast satisfied — ascend will be handled by flush_and_sweep
			if beast.are_all_needs_fulfilled():
				break

	return events


func _execute_stall_entry() -> void:
	## STALL_ENTRY: each guest that may act tries the stalls it can enter from its tile, in
	## order (EntryReach.get_enterable_stalls: the stall behind its tile, then stalls whose
	## reach covers it, e.g. a Fragrant one's), and enters the first that lets it in: at most
	## one entry per guest per turn. Waits tick first (_tick_entry_waits). Guests go in arrival
	## order wherever they may compete for a stall, in two passes:
	##   1. Seating: a guest in front of a Service or Crowd stall that has no entry wait, that
	##      no stall reaches it from, and that no earlier pass-2 guest may try, is seated with
	##      the others (seats are taken on entry); a guest it refuses passes it right after the
	##      seating.
	##   2. One at a time (_resolve_entry_in_turn): waiting guests first (EntryWait: earliest
	##      wait first, then arrival order), then every other guest (at a Stocked stall or a
	##      stall with an entry wait, covered by a reach, or at a stall an earlier pass-2 guest
	##      may try) in arrival order; each fully resolves before the next one's entry checks,
	##      so Stock and seats are checked live. A guest a reach calls in walks to that stall's
	##      entry tile first.
	## Only the stall behind a guest's own tile can be passed (EventBus.guest_passed_stall,
	## on_pass_stall), wherever it then gets in; a reaching stall that refuses it is not, nor
	## is a stall the guest waits at.
	_set_phase(Phase.STALL_ENTRY)

	if not board_system:
		return

	_tick_entry_waits()
	var in_turn: Array[GuestInstance] = _waiting_guests_in_order()  # pass 2
	var contested: Array[StallInstance] = []  # stalls a pass-2 guest may try
	for guest in in_turn:
		for stall in EntryReach.get_enterable_stalls(guest, board_system):
			if stall not in contested:
				contested.append(stall)
	var entries: Array = []  # [{guest, stall}] Service / Crowd entrants, seated
	var passes: Array = []  # [{guest, stall}] Service / Crowd stalls a guest didn't get into
	for guest in board_system.active_guests:
		if guest in in_turn or not _may_enter_a_stall(guest):
			continue
		var own: Array[StallInstance] = board_system.get_stalls_behind(guest.current_tile.position)
		var candidates := EntryReach.get_enterable_stalls(guest, board_system)
		if candidates.size() > own.size() or own.any(func(stall: StallInstance) -> bool:
				return stall.get_operation_model() == "product" or EntryWait.get_turns(stall) > 0 \
					or stall in contested):
			in_turn.append(guest)
			for stall in candidates:
				if stall not in contested:
					contested.append(stall)
			continue
		var seated := false
		for stall in own:
			if _try_enter_stall(guest, stall):
				entries.append({"guest": guest, "stall": stall})
				seated = true
				break
		if not seated:
			for stall in own:
				passes.append({"guest": guest, "stall": stall})

	if not entries.is_empty():
		await _seat_service_entrants(entries)
	if not passes.is_empty():
		for candidate in passes:
			EventBus.guest_passed_stall.emit(candidate.guest, candidate.stall)
		await flush_and_sweep()
	for guest in in_turn:
		await _resolve_entry_in_turn(guest)

	# Flush & sweep: play what the last entry checks queued (refusals), ascend guests
	await flush_and_sweep()
	_check_level_complete()


func _may_enter_a_stall(guest: GuestInstance) -> bool:
	## On the street on a tile, not seated, not a Beast, not stopped by an Encounter this
	## turn, and able to act (GuestInstance.can_act). Re-checked before each entry check of
	## STALL_ENTRY's one-at-a-time pass.
	if guest not in board_system.active_guests or guest.is_exiting:
		return false
	if guest.is_in_stall or guest.is_mythical_beast() or guest.interacted_this_turn:
		return false
	return guest.can_act() and guest.current_tile != null


func _try_enter_stall(guest: GuestInstance, stall: StallInstance) -> bool:
	## Entry check and, if it passes, the entry (state only, no events): one visit per
	## Night first (a stall the guest has already entered never takes it again, whether that
	## entry served anything or not: GuestInstance.entered_stalls), then the Fee step
	## (on_pre_fee_check), then entry refusals (on_pre_enter_stall). So a stall already
	## visited fires no Fee or refusal skills (no Money Toad top-up, no Wet spent); the guest
	## passes it like any other stall it doesn't get into. A successful entry is recorded.
	if guest.has_entered_stall(stall):
		return false
	if not _passes_fee_check(guest, stall, "entry"):
		return false
	if _resolve_pre_enter_stall(guest, stall).get(InterceptResult.BLOCKED, false):
		if board_view:
			board_view.queue_entry_blocked(guest)
		return false
	guest.is_in_stall = true
	guest.current_stall = stall
	stall.add_occupant(guest)
	guest.record_stall_entry(stall)
	return true


func _seat_service_entrants(entries: Array) -> void:
	## Seated Service and Crowd entrants: entry animations, entry events, then each starts
	## its service timer or Crowd wait (no serve on entry).
	var entering_guests: Array[GuestInstance] = []
	for entry in entries:
		entering_guests.append(entry.guest)
		if board_view:
			board_view.queue_guest_enter_stall(entry.guest, TileOccupancyManager.get_stall_slot(entry.guest, entry.stall))
	TileOccupancyManager.queue_all_repositions(entering_guests)
	await AnimationCoordinator.play_batch()

	for entry in entries:
		EventBus.guest_entered_stall.emit(entry.guest, entry.stall)
	await AnimationCoordinator.play_batch()

	for entry in entries:
		if entry.stall.get_operation_model() == "bulk_service":
			_handle_bulk_service_entry(entry.guest, entry.stall)
		else:
			board_system.reset_guest_service(entry.guest)
	await flush_and_sweep()


func _resolve_entry_in_turn(guest: GuestInstance) -> void:
	## One guest's whole entry step, before the next guest's (pass 2 of STALL_ENTRY): it tries
	## each stall it can enter from its tile, read live (EntryReach.get_enterable_stalls), and
	## enters the first whose entry check passes (_try_enter_stall: one visit per Night, Stock
	## or a seat, a need it serves, the Fee, refusals); entering ends any wait. Failing the
	## check at the stall behind its own tile passes that stall, its on_pass_stall skills
	## (Hungry Traveler) resolving before it tries the reaching stalls, unless the guest waits
	## there instead (_keeps_waiting): then it passes nothing, and once no reaching stall let
	## it in either it starts or goes on waiting (_wait_at).
	if not _may_enter_a_stall(guest):
		return
	var own: Array[StallInstance] = board_system.get_stalls_behind(guest.current_tile.position)
	var waits_at: StallInstance = null
	for stall in EntryReach.get_enterable_stalls(guest, board_system):
		if not _may_enter_a_stall(guest):
			return
		if _try_enter_stall(guest, stall):
			if guest.is_waiting():
				_end_entry_wait(guest, false)
			await _walk_to_entry_tile(guest, stall)
			if stall.get_operation_model() == "product":
				await _serve_stocked_entrant(guest, stall)
			else:
				await _seat_service_entrants([{"guest": guest, "stall": stall}])
			return
		if stall in own:
			if _keeps_waiting(guest, stall):
				waits_at = stall
				continue
			EventBus.guest_passed_stall.emit(guest, stall)
			await flush_and_sweep()
	if waits_at != null and _may_enter_a_stall(guest):
		await _wait_at(guest, waits_at)


# =============================================================================
# The entry wait (EntryWait: the rules; docs/game-loop.md "Waiting at a full stall")
# =============================================================================

func _tick_entry_waits() -> void:
	## First thing in STALL_ENTRY: every wait that no longer holds ends (no pass), then each
	## waiting guest's wait counts this turn, whether it gets to try or not. A guest that can't
	## try this turn (stopped by an Encounter) on its last waiting turn stops waiting without a
	## try, so without a pass; its wait is spent on this tile.
	_release_broken_waits()
	for guest in board_system.active_guests.duplicate():
		if not guest.is_waiting():
			continue
		guest.entry_wait_turns_left -= 1
		if guest.entry_wait_turns_left <= 0 and not _may_enter_a_stall(guest):
			_end_entry_wait(guest, true)


func _waiting_guests_in_order() -> Array[GuestInstance]:
	## The waiting guests that may try their stall this turn: the earliest wait first, then
	## arrival order (first come, first served).
	var ranked: Array = []  # [[started turn, arrival index, guest]]
	for i in board_system.active_guests.size():
		var guest: GuestInstance = board_system.active_guests[i]
		if guest.is_waiting() and _may_enter_a_stall(guest):
			ranked.append([guest.entry_wait_started_turn, i, guest])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var result: Array[GuestInstance] = []
	for entry: Array in ranked:
		result.append(entry[2])
	return result


func _keeps_waiting(guest: GuestInstance, stall: StallInstance) -> bool:
	## Whether a failed try at the stall behind the guest's own tile leaves it waiting there
	## instead of passing it. A guest waiting at it keeps waiting while it has turns left and
	## lacks only room; otherwise its wait ends here, spent, and it passes (its final try, or it
	## was refused or can't pay now there is room). A guest not waiting may start
	## (EntryWait.can_start); its wait starts once no reaching stall lets it in (_wait_at).
	if guest.entry_wait_stall == stall:
		if guest.entry_wait_turns_left > 0 and EntryWait.lacks_only_room(guest, stall):
			return true
		_end_entry_wait(guest, true)
		return false
	return EntryWait.can_start(guest, stall)


func _wait_at(guest: GuestInstance, stall: StallInstance) -> void:
	## The guest waits at `stall` this turn: a waiter shows the turns it has left (the
	## Crowd's "Waiting N" popup); a new waiter starts (_start_entry_wait). A guest whose hold
	## is refused (a status immunity) can't wait: it passes the stall after all.
	if guest.entry_wait_stall == stall:
		if board_view:
			board_view.queue_wait_tick(guest, guest.entry_wait_turns_left)
		return
	if not _start_entry_wait(guest, stall):
		EventBus.guest_passed_stall.emit(guest, stall)
		await flush_and_sweep()


func _start_entry_wait(guest: GuestInstance, stall: StallInstance) -> bool:
	## Start the guest's wait at `stall`: EntryWait.get_turns(stall) turns, held in place by the
	## wait's status with one stack per turn (inflicted, so status immunities apply). Returns
	## false, changing nothing, if the hold doesn't take.
	var turns := EntryWait.get_turns(stall)
	var status_id := EntryWait.get_hold_status_id(stall)
	if board_system.inflict_status(guest, status_id, turns) == null:
		return false
	guest.entry_wait_stall = stall
	guest.entry_wait_status_id = status_id
	guest.entry_wait_turns_left = turns
	guest.entry_wait_started_turn = current_turn
	return true


func _end_entry_wait(guest: GuestInstance, spent: bool) -> void:
	## End the guest's wait: its hold goes (state, view, status_removed). `spent`: the wait ran
	## out (its final try, or its last turn without a try), so it can't wait again on this tile
	## until it walks (GuestInstance.entry_wait_spent_at).
	board_system.revoke_status(guest, guest.entry_wait_status_id)
	guest.entry_wait_stall = null
	guest.entry_wait_status_id = ""
	guest.entry_wait_turns_left = 0
	guest.entry_wait_started_turn = 0
	if spent:
		guest.entry_wait_spent_at = guest.current_tile


func _release_broken_waits() -> void:
	## End, without a pass, every wait that no longer holds (EntryWait.is_broken: no wait on
	## its stall any more, the guest doesn't need it or has entered it, or stands elsewhere).
	## Checked before guests move, at STALL_ENTRY and at TURN_END.
	if not board_system:
		return
	for guest in board_system.active_guests.duplicate():
		if guest.is_waiting() and EntryWait.is_broken(guest, board_system):
			_end_entry_wait(guest, false)


func _walk_to_entry_tile(guest: GuestInstance, stall: StallInstance) -> void:
	## A guest a stall's reach let in (already entered: _try_enter_stall) walks along the
	## walkway to that stall's entry tile before stepping inside, so it leaves the stall from
	## there. It keeps its facing and passes nothing on the way (like a skip); arrival and turn
	## order are unchanged. No-op for the stall behind its own tile.
	var entry_tile: Tile = board_system.board.get_tile_in_front_of(stall.board_position)
	if entry_tile == null or guest.current_tile == entry_tile:
		return
	var path := _get_guest_path(guest)
	guest.step_to(path, path.get_tile_index(entry_tile))
	if board_view:
		board_view.queue_guest_move(guest, TileOccupancyManager.get_joining_path_slot(entry_tile.position))
		await AnimationCoordinator.play_batch()


func _serve_stocked_entrant(guest: GuestInstance, stall: StallInstance) -> void:
	## A guest that just entered a Stocked stall: entry animation, entry events, the serve and
	## its events (and their triggers: a Peddler or Gourd restock, a Banish, clones), then
	## flush & sweep, all before the next guest's entry check.
	if board_view:
		board_view.queue_guest_enter_stall(guest, TileOccupancyManager.get_stall_slot(guest, stall))
	var entering: Array[GuestInstance] = [guest]
	TileOccupancyManager.queue_all_repositions(entering)
	await AnimationCoordinator.play_batch()

	EventBus.guest_entered_stall.emit(guest, stall)
	await AnimationCoordinator.play_batch()

	var event := serve_resolver.serve_stocked(guest, stall)
	await AnimationCoordinator.play_batch()
	if not event.get("blocked", false):
		serve_resolver.emit_serve_events(event)  # follow-up hits of a multi-hit course land here
	await flush_and_sweep()


func _execute_guest_spawn() -> void:
	## GUEST_SPAWN: Spawn next guest from queue.
	_set_phase(Phase.GUEST_SPAWN)

	if not board_system:
		return

	# Spawn regular guest from main queue
	var guest = board_system.spawn_next_from_queue()
	if guest:
		var skip: Array[GuestInstance] = [guest]
		TileOccupancyManager.queue_all_repositions(skip)
		await AnimationCoordinator.play_batch()

		# Emit event AFTER animations
		EventBus.guest_spawned.emit(guest)

		# Flush & sweep: play skill-effect animations, ascend newly-satisfied guests
		await flush_and_sweep()

	# Check for midnight: core guests depleted past threshold
	if not _midnight_emitted and _core_guests_in_queue() <= _midnight_threshold_count():
		_midnight_emitted = true
		dawn_cutoff.record_midnight(current_turn)
		EventBus.midnight_reached.emit()
		await flush_and_sweep()

	# Spawn beast from beast queue (after midnight)
	if _midnight_emitted:
		var beast = board_system.spawn_next_beast_from_queue()
		if beast:
			var beast_skip: Array[GuestInstance] = [beast]
			TileOccupancyManager.queue_all_repositions(beast_skip)
			await AnimationCoordinator.play_batch()

			EventBus.guest_spawned.emit(beast)

			await flush_and_sweep()


func _execute_player_action() -> void:
	## PLAYER_ACTION: Wait for player input.
	_set_phase(Phase.PLAYER_ACTION)
	waiting_for_player = true
	# Execution pauses here until player_action_complete() is called


func _execute_turn_end() -> void:
	## TURN_END: Trigger on_turn_end skills.
	_set_phase(Phase.TURN_END)
	# The turn's plays may have ended a wait (a different Imp on its stall): its guest's hold
	# goes before the statuses tick
	_release_broken_waits()
	EventBus.turn_ended.emit(current_turn)

	# Flush & sweep: play skill-effect animations, ascend newly-satisfied guests
	await flush_and_sweep()



func _check_level_complete() -> void:
	## Check if level is complete (no core guests remaining on board or in queue).
	if _level_complete_emitted:
		return

	if not _has_core_guests_remaining():
		_resolve_night()


func _resolve_night() -> void:
	## The Night is over (no core guest left, or Dawn came): won while Reputation lasts.
	## level_lost is emitted when reputation hits 0 (which also stops the level), not here.
	if _level_complete_emitted:
		return
	_level_complete_emitted = true
	if GameManager.reputation > 0:
		GameManager.record_level_completed()
		stop_level()
		EventBus.level_won.emit()


func _has_core_guests_remaining() -> bool:
	## Returns true if any core guests are still in the spawn queue or on the board.
	return _core_guests_left() > 0


func _midnight_threshold_count() -> int:
	## Midnight fires once the queued core guests drop to this many.
	return int(floor(_initial_core_guest_count * midnight_threshold_fraction))


func _core_guests_in_queue() -> int:
	if not board_system:
		return 0
	var count := 0
	for guest_def in board_system.guest_queue:
		if guest_def.is_core_guest:
			count += 1
	return count


func _core_guests_left() -> int:
	## Core guests still queued or on the street.
	if not board_system:
		return 0
	var count := _core_guests_in_queue()
	for guest in board_system.active_guests:
		if guest.is_core_guest():
			count += 1
	return count


# =============================================================================
# Dawn
# =============================================================================

func has_pending_arrivals() -> bool:
	## Whether a guest may still arrive this Night on its own: one is still queued, the
	## Parade (beast queue) still has a Beast, or Midnight has yet to strike (it starts
	## the Parade, and skills react to it). Arrivals that skills cause (summons, clones,
	## an early pull from the queue) are not pending: they follow from the street's state.
	if not board_system:
		return false
	return not board_system.guest_queue.is_empty() or not board_system.beast_queue.is_empty() \
		or not _midnight_emitted


func _check_dawn() -> DawnReason:
	## Whether the Night must end at the end of this turn (DawnReason.NONE: play on).
	## Checked once per turn, after TURN_END and before the next turn starts (DawnCutoff:
	## the turn cap after Midnight, then the fast-forward, which records the turn's state
	## once no guest can arrive on its own and a core guest still holds the Night open).
	if dawn_cutoff.is_turn_cap_reached(current_turn):
		return DawnReason.TURN_CAP
	var nothing_to_arrive := board_system != null and not has_pending_arrivals() \
		and _has_core_guests_remaining()
	var earlier_turn := dawn_cutoff.find_repeated_turn(board_system, current_turn, nothing_to_arrive)
	if earlier_turn < 0:
		return DawnReason.NONE
	print("TurnSystem: Dawn after turn %d: the street repeats turn %d and nothing is left to arrive" % [
		current_turn, earlier_turn])
	return DawnReason.REPEATED_STATE


func _bring_dawn(reason: DawnReason) -> void:
	## Dawn: the Night ends now. Nothing more arrives: the guests still queued drift back
	## where they wait (_drift_back_queued), then every guest still on the street drifts
	## back through the normal exit path (_drift_back_everyone: the same Reputation loss
	## as reaching the exit unfulfilled), then the Night resolves as usual
	## (_resolve_night: won if Reputation is left; a loss already ended it).
	if reason == DawnReason.TURN_CAP:
		push_error("TurnSystem: %d turns past Midnight, the turn cap; Dawn comes with %d guest(s) on the street" % [
			dawn_cutoff.max_turns_after_midnight, board_system.get_present_guests().size() if board_system else 0])
	EventBus.dawn_reached.emit(reason)
	if board_system:
		_drift_back_queued()
		await _drift_back_everyone()
	if is_running:
		_resolve_night()


func _drift_back_queued() -> void:
	## Empty both queues at Dawn. Each core guest still queued drifts back at the same cost
	## as one on the street (_charge_drift_back); Beasts in the Parade cost nothing, as on
	## the street (not core guests). Never arrived, so no on_descended skill fires. Only the
	## turn cap finds anyone queued: the fast-forward waits for empty queues.
	for guest_def in board_system.guest_queue + board_system.beast_queue:
		if guest_def.is_core_guest:
			_charge_drift_back()
	board_system.guest_queue.clear()
	board_system.beast_queue.clear()


func _drift_back_everyone() -> void:
	## Send every guest still on the street home, as if each had reached the exit: it
	## Ascends if fulfilled, else drifts back (_handle_guest_exit, then _finish_guest_exit
	## once the animations played), seated guests included (remove_guest frees the seat).
	## Repeats for guests that arrive meanwhile, up to DAWN_MAX_DRIFT_PASSES passes.
	for _pass in DAWN_MAX_DRIFT_PASSES:
		var leaving: Array[GuestInstance] = board_system.get_present_guests()
		if leaving.is_empty() or not is_running:
			return
		for guest in leaving:
			_handle_guest_exit(guest)
		await AnimationCoordinator.play_batch()
		for guest in leaving:
			if guest in board_system.active_guests:
				_finish_guest_exit(guest)
		await flush_and_sweep()
	if is_running and not board_system.get_present_guests().is_empty():
		push_error("TurnSystem: guests kept arriving at Dawn after %d passes; the Night ends anyway"
			% DAWN_MAX_DRIFT_PASSES)

# test/helpers/turn_test_base.gd
extends "res://test/helpers/test_base.gd"

## Headless driver for full turns and full levels through the real TurnSystem.
##
## Mirrors game.gd's level setup (BoardSystem.setup_level + TurnSystem wiring)
## without a scene: board_visual stays null, AnimationCoordinator skips
## animations, and LevelFlowManager's level_won/level_lost handlers are
## detached so ending a level does not swap scenes. Player actions are plain
## callables run during PLAYER_ACTION; the driver then calls
## TurnSystem.player_action_complete(), like the End Turn button.
##
## An InvariantChecker runs at every phase boundary and turn end.

const InvariantChecker = preload("res://test/helpers/invariant_checker.gd")

const RUN_ID: String = "standard_run"
const RNG_SEED: int = 20261224
## Frames to wait for TurnSystem to reach the next PLAYER_ACTION. Each
## play_batch() yields one frame when animations are skipped, so a turn
## takes a few dozen frames; this cap only trips on a hang.
const MAX_FRAMES_PER_TURN: int = 600
## After the level ends, frames without a phase change before the turn
## coroutine is considered settled.
const SETTLE_QUIET_FRAMES: int = 30
## Headless Godot sleeps low_processor_usage_mode_sleep_usec (default 6900)
## every frame because it cannot draw. Turn tests yield once per play_batch(),
## so drop the sleep while they run (~10x faster) and restore it after.
const FAST_FRAME_SLEEP_USEC: int = 1

var checker: InvariantChecker
var turns_played: int = 0
var timed_out: bool = false

var _last_phase_frame: int = 0
var _frame: int = 0
var _saved_frame_sleep_usec: int = 0


func before_each():
	super.before_each()
	seed(RNG_SEED)
	_saved_frame_sleep_usec = OS.low_processor_usage_mode_sleep_usec
	OS.low_processor_usage_mode_sleep_usec = FAST_FRAME_SLEEP_USEC
	_detach_level_flow_manager()
	TurnSystem.stop_level()
	TurnSystem.set_board_system(BoardSystem)
	TurnSystem.set_board_visual(null)
	TurnSystem.set_status_effect_system(status_effect_system)
	TurnSystem.set_trigger_system(TriggerSystem)
	EventBus.phase_changed.connect(_on_phase_changed)
	checker = InvariantChecker.new()
	turns_played = 0
	timed_out = false


func after_each():
	if TurnSystem.is_running:
		TurnSystem.stop_level()
	await _settle()
	if checker:
		checker.detach()
	EventBus.phase_changed.disconnect(_on_phase_changed)
	TurnSystem.waiting_for_player = false
	TurnSystem.midnight_threshold_fraction = 0.0
	TurnSystem.set_board_system(null)
	TurnSystem.set_status_effect_system(null)
	TurnSystem.set_trigger_system(null)
	BoardSystem.clear_level()
	_reattach_level_flow_manager()
	OS.low_processor_usage_mode_sleep_usec = _saved_frame_sleep_usec
	super.after_each()


# =============================================================================
# Level setup
# =============================================================================

func setup_level(level_id: String, group_id: String, boss_id: String = "") -> void:
	## Set up a real level from data/: the named guest group in its listed order
	## (game.gd shuffles; tests keep the order deterministic), the boss first if
	## given, on the standard run's board.
	var level_def: LevelDefinition = ContentRegistry.get_definition("levels", level_id)
	assert_not_null(level_def, "level %s exists" % level_id)
	var group: Dictionary = {}
	for g in level_def.guest_groups:
		if g.get("id", "") == group_id:
			group = g
	assert_false(group.is_empty(), "guest group %s exists in %s" % [group_id, level_id])
	var queue: Array = []
	if not boss_id.is_empty():
		assert_has(level_def.boss_guests, boss_id, "%s is a boss of %s" % [boss_id, level_id])
		queue.append(ContentRegistry.get_definition("guests", boss_id))
	for guest_id in group.get("guests", []):
		queue.append(ContentRegistry.get_definition("guests", guest_id))
	_setup_board(level_def, queue)


func setup_custom_queue(guest_ids: Array) -> void:
	## Set up level_1 with an explicit guest queue (for focused scenarios).
	var level_def: LevelDefinition = ContentRegistry.get_definition("levels", "level_1")
	var queue: Array = []
	for guest_id in guest_ids:
		var def = ContentRegistry.get_definition("guests", guest_id)
		assert_not_null(def, "guest %s exists" % guest_id)
		queue.append(def)
	_setup_board(level_def, queue)


func _setup_board(level_def: LevelDefinition, queue: Array) -> void:
	var run_def: RunDefinition = ContentRegistry.get_definition("runs", RUN_ID)
	BoardSystem.setup_level(level_def, queue, run_def.board)


func path_position(index: int) -> Vector2i:
	return BoardSystem.board.paths[0].get_tile_at_index(index).position


func above_path(index: int) -> Vector2i:
	return path_position(index) + Vector2i(0, -1)


func below_path(index: int) -> Vector2i:
	return path_position(index) + Vector2i(0, 1)


# =============================================================================
# Player actions (mirror game.gd without UI)
# =============================================================================

func place_stall(stall_id: String, pos: Vector2i) -> StallInstance:
	## Place (or upgrade) a stall like game.gd._place_stall, minus the card.
	var def: StallDefinition = ContentRegistry.get_definition("stalls", stall_id)
	assert_not_null(def, "stall %s exists" % stall_id)
	var stall := BoardSystem.deploy_stall(def, pos)
	assert_not_null(stall, "placed %s at %s" % [stall_id, pos])
	await AnimationCoordinator.play_batch()
	return stall


# =============================================================================
# Turn driving
# =============================================================================

func run_level(player_action: Callable = Callable(), max_turns: int = 40) -> void:
	## Start the level and play turns until it is won or lost (or max_turns).
	## player_action(turn: int) runs during each PLAYER_ACTION phase and may await.
	checker.attach()
	TurnSystem.start_level()
	while not checker.is_level_ended():
		if not await _wait_for_player_action():
			break
		if checker.is_level_ended():
			break
		if turns_played >= max_turns:
			checker.add_violation("driver", "level did not end within %d turns" % max_turns)
			break
		checker.check("player_action")
		if player_action.is_valid():
			await player_action.call(TurnSystem.current_turn)
			checker.check("after player action")
		turns_played += 1
		TurnSystem.player_action_complete()
	# The game swaps scenes on level end; headless, stop turn processing here.
	if TurnSystem.is_running:
		TurnSystem.stop_level()
	await _settle()
	checker.check_final()


func play_turns(count: int, player_action: Callable = Callable()) -> void:
	## Start the level and play exactly `count` turns (or until it ends).
	## Leaves TurnSystem parked in PLAYER_ACTION of the last turn.
	checker.attach()
	TurnSystem.start_level()
	for i in count:
		if not await _wait_for_player_action():
			return
		if checker.is_level_ended():
			return
		checker.check("player_action")
		if player_action.is_valid():
			await player_action.call(TurnSystem.current_turn)
			checker.check("after player action")
		turns_played += 1
		if i < count - 1:
			TurnSystem.player_action_complete()


func continue_turns(count: int, player_action: Callable = Callable()) -> void:
	## Finish the parked PLAYER_ACTION and play `count` more turns.
	for i in count:
		if checker.is_level_ended():
			return
		TurnSystem.player_action_complete()
		if not await _wait_for_player_action():
			return
		if checker.is_level_ended():
			return
		checker.check("player_action")
		if player_action.is_valid():
			await player_action.call(TurnSystem.current_turn)
			checker.check("after player action")
		turns_played += 1


func assert_no_violations() -> void:
	assert_eq(checker.violations.size(), 0, checker.report())
	assert_false(timed_out, "turn processing hung")
	assert_gt(checker.checks_run, 0, "invariant checks ran")


func _wait_for_player_action() -> bool:
	## Wait until TurnSystem parks in PLAYER_ACTION or the level ends.
	var frames := 0
	while not (TurnSystem.waiting_for_player and TurnSystem.current_phase == TurnSystem.Phase.PLAYER_ACTION):
		if checker.is_level_ended() or not TurnSystem.is_running:
			return true
		if frames >= MAX_FRAMES_PER_TURN:
			timed_out = true
			checker.add_violation("driver", "TurnSystem did not reach PLAYER_ACTION within %d frames" % frames)
			return false
		await get_tree().process_frame
		frames += 1
		_frame += 1
	return true


func _settle() -> void:
	## Let an in-flight turn coroutine finish before inspecting final state or
	## tearing down, so it cannot leak into the next test.
	var frames := 0
	_last_phase_frame = _frame
	while _frame - _last_phase_frame < SETTLE_QUIET_FRAMES:
		if TurnSystem.waiting_for_player and TurnSystem.current_phase == TurnSystem.Phase.PLAYER_ACTION:
			return
		if frames >= MAX_FRAMES_PER_TURN:
			timed_out = true
			if checker:
				checker.add_violation("driver", "turn coroutine did not settle after the level ended")
			return
		await get_tree().process_frame
		frames += 1
		_frame += 1


func _on_phase_changed(_phase: String) -> void:
	_last_phase_frame = _frame


# =============================================================================
# LevelFlowManager isolation
# =============================================================================

func _detach_level_flow_manager() -> void:
	if EventBus.level_won.is_connected(LevelFlowManager._on_level_won):
		EventBus.level_won.disconnect(LevelFlowManager._on_level_won)
	if EventBus.level_lost.is_connected(LevelFlowManager._on_level_lost):
		EventBus.level_lost.disconnect(LevelFlowManager._on_level_lost)


func _reattach_level_flow_manager() -> void:
	if not EventBus.level_won.is_connected(LevelFlowManager._on_level_won):
		EventBus.level_won.connect(LevelFlowManager._on_level_won)
	if not EventBus.level_lost.is_connected(LevelFlowManager._on_level_lost):
		EventBus.level_lost.connect(LevelFlowManager._on_level_lost)

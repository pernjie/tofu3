extends Node

## Scene flow for a run: Title -> Hero Select -> Hub (interlude shop) -> Night -> ... -> Run End.
##
## Run-progression rules (seeding, guest-group selection, win rewards, level
## advancement) live in RunProgression so they can run headlessly; this
## autoload only applies them and switches scenes. The game scene reports the
## end of a level through finish_level().
##
## Every scene change goes through ScreenRouter.go_to(screen, transition, swap): the router
## plays the transition and calls the swap at its midpoint. Screen ids and transitions:
##   title        <- FADE (Back, Return to Menu)
##   hero_select  <- TITLE_TO_HERO
##   hub          <- HERO_TO_NIGHT (run start), NIGHT_TO_HUB (a Night won), FADE (restart)
##   night        <- HUB_TO_NIGHT
##   run_end      <- TO_RUN_END_WIN (victory), TO_RUN_END_LOSS (defeat, Abandon Run)
## run_stats (RunStats) passively records the run for the Run End screen, which reads its
## outcome (win / loss / abandoned) for its mood.

var _interlude_screen_scene: PackedScene = preload("res://src/ui/screens/interlude/interlude_screen.tscn")
var _run_end_screen_scene: PackedScene = preload("res://src/ui/screens/run_end/run_end_screen.tscn")
var _game_scene_path: String = "res://scenes/game.tscn"
var _start_scene_path: String = "res://src/ui/screens/start/start_screen.tscn"
var _hero_select_scene_path: String = "res://src/ui/screens/hero_select/hero_select_screen.tscn"

const RESET_HOLD_DURATION: float = 1.0
var _reset_hold_time: float = 0.0

## Seed used by runs started without an explicit seed (the start screen's
## Start button, hold-R restart). null = random seed per run. Set by the UI
## smoke test (tools/ui_smoke/) so rendered runs are reproducible.
var default_run_seed: Variant = null

## The current (or last finished) run's statistics; reset by start_new_run().
var run_stats: RunStats = RunStats.new()


func _ready() -> void:
	run_stats.connect_to_bus(EventBus)
	if ScreenRouter.pause_gate:
		ScreenRouter.pause_gate.abandon_requested.connect(abandon_run)
		ScreenRouter.pause_gate.quit_requested.connect(quit_game)
	_sync_launch_screen.call_deferred()


func _process(delta: float) -> void:
	if Input.is_key_pressed(KEY_R) and not get_tree().paused:
		_reset_hold_time += delta
		if _reset_hold_time >= RESET_HOLD_DURATION:
			_reset_hold_time = 0.0
			_restart_run()
	else:
		_reset_hold_time = 0.0


func _restart_run() -> void:
	var hero_id: String = GameManager.current_run.hero.id if GameManager.current_run else ""
	start_new_run(hero_id)


func show_start_screen() -> void:
	ScreenRouter.go_to(ScreenRouter.SCREEN_TITLE, ScreenTransition.TransitionKind.FADE,
			func() -> void: get_tree().change_scene_to_file(_start_scene_path))


func show_hero_select() -> void:
	## Start -> Hero Select; its Begin button calls start_new_run() with the chosen hero.
	ScreenRouter.go_to(ScreenRouter.SCREEN_HERO_SELECT, ScreenTransition.TransitionKind.TITLE_TO_HERO,
			func() -> void: get_tree().change_scene_to_file(_hero_select_scene_path))


func start_new_run(hero_id: String = "", run_id: String = "standard_run", run_seed: Variant = null) -> void:
	## Initialize a new run and show the interlude for the first level.
	## hero_id: "" for the default hero (the first on Hero Select, RunProgression.get_default_hero_id()).
	## run_seed: int for a reproducible run, null for default_run_seed (random if unset).
	if hero_id.is_empty():
		hero_id = RunProgression.get_default_hero_id()
	if run_seed == null:
		run_seed = default_run_seed
	if not RunProgression.start_run(hero_id, run_id, run_seed):
		push_error("LevelFlowManager: could not start run '%s' with hero '%s'" % [run_id, hero_id])
		return
	run_stats.reset()
	print("LevelFlowManager: Starting run (seed %d), first level: %s" % [
		GameManager.current_run.run_seed, GameManager.current_run.get_current_level_id()])
	# From Hero Select the run opens with the gong; a hold-R restart just crossfades.
	var from_hero_select := ScreenRouter.current_screen == ScreenRouter.SCREEN_HERO_SELECT
	var kind := ScreenTransition.TransitionKind.HERO_TO_NIGHT if from_hero_select \
		else ScreenTransition.TransitionKind.FADE
	_show_interlude(kind)


func finish_level(won: bool) -> void:
	## Called by the game scene once its level has ended.
	var outcome := RunProgression.complete_level(won)
	print("LevelFlowManager: Level %s -> %s" % ["won" if won else "lost", RunProgression.outcome_name(outcome)])
	run_stats.record_level_finished(won, GameManager.run_stats)
	match outcome:
		RunProgression.Outcome.VICTORY:
			run_stats.finish(RunStats.OUTCOME_WIN, GameManager.run_stats)
			show_run_end_screen(true)
		RunProgression.Outcome.DEFEAT:
			run_stats.finish(RunStats.OUTCOME_LOSS, GameManager.run_stats)
			show_run_end_screen(false)
		RunProgression.Outcome.NEXT_LEVEL:
			_show_interlude(ScreenTransition.TransitionKind.NIGHT_TO_HUB)


func abandon_run() -> void:
	## Pause menu -> Abandon Run: the run ends here (outcome abandoned) on the Run End screen.
	if GameManager.current_run == null:
		show_start_screen()
		return
	run_stats.finish(RunStats.OUTCOME_ABANDONED, GameManager.run_stats)
	print("LevelFlowManager: Run abandoned")
	show_run_end_screen(false)


func quit_game() -> void:
	get_tree().quit()


## Screen id for a scene file (the launch scene, tools that change scenes directly).
func screen_id_for_scene(scene_path: String) -> StringName:
	if scene_path == _start_scene_path:
		return ScreenRouter.SCREEN_TITLE
	if scene_path == _hero_select_scene_path:
		return ScreenRouter.SCREEN_HERO_SELECT
	if scene_path == _game_scene_path:
		return ScreenRouter.SCREEN_NIGHT
	if scene_path == _interlude_screen_scene.resource_path:
		return ScreenRouter.SCREEN_HUB
	if scene_path == _run_end_screen_scene.resource_path:
		return ScreenRouter.SCREEN_RUN_END
	return &""


func _sync_launch_screen() -> void:
	var scene := get_tree().current_scene
	if scene and ScreenRouter.current_screen == &"":
		ScreenRouter.set_current_screen(screen_id_for_scene(scene.scene_file_path))


func _show_interlude(kind: int) -> void:
	ScreenRouter.go_to(ScreenRouter.SCREEN_HUB, kind, _swap_to_interlude)


func _swap_to_interlude() -> void:
	var run: GameManager.RunState = GameManager.current_run
	var interlude = _interlude_screen_scene.instantiate()
	interlude.setup(run.get_current_level_id(), RunProgression.get_guest_preview(run), run.deck, run.hero.id)
	interlude.set_boss_preview(RunProgression.get_act_boss(run), RunProgression.get_act_boss_night(run))
	interlude.continue_pressed.connect(_on_interlude_continue)
	get_tree().root.add_child(interlude)

	# Remove game scene
	var game_scene = get_tree().current_scene
	if game_scene:
		game_scene.queue_free()
	get_tree().current_scene = interlude


func show_run_end_screen(won: bool) -> void:
	## The merged Run End screen; its mood follows run_stats.outcome (finish() it first).
	var kind := ScreenTransition.TransitionKind.TO_RUN_END_WIN if won else ScreenTransition.TransitionKind.TO_RUN_END_LOSS
	ScreenRouter.go_to(ScreenRouter.SCREEN_RUN_END, kind,
			func() -> void: get_tree().change_scene_to_packed(_run_end_screen_scene))


func _on_interlude_continue() -> void:
	print("LevelFlowManager: Loading next level")
	ScreenRouter.go_to(ScreenRouter.SCREEN_NIGHT, ScreenTransition.TransitionKind.HUB_TO_NIGHT, _swap_to_game)


func _swap_to_game() -> void:
	run_stats.record_night_started(RunProgression.get_night_number(GameManager.current_run))
	get_tree().change_scene_to_file(_game_scene_path)

extends Node

## Scene flow for a run: start screen -> hero select -> interlude (shop) -> game -> ... -> end screen.
##
## Run-progression rules (seeding, guest-group selection, win rewards, level
## advancement) live in RunProgression so they can run headlessly; this
## autoload only applies them and switches scenes. The game scene reports the
## end of a level through finish_level().

var _interlude_screen_scene: PackedScene = preload("res://src/ui/screens/interlude/interlude_screen.tscn")
var _game_over_screen_scene: PackedScene = preload("res://src/ui/screens/game_over/game_over_screen.tscn")
var _victory_screen_scene: PackedScene = preload("res://src/ui/screens/victory/victory_screen.tscn")
var _game_scene_path: String = "res://scenes/game.tscn"
var _start_scene_path: String = "res://src/ui/screens/start/start_screen.tscn"
var _hero_select_scene_path: String = "res://src/ui/screens/hero_select/hero_select_screen.tscn"

const RESET_HOLD_DURATION: float = 1.0
var _reset_hold_time: float = 0.0

## Seed used by runs started without an explicit seed (the start screen's
## Start button, hold-R restart). null = random seed per run. Set by the UI
## smoke test (tools/ui_smoke/) so rendered runs are reproducible.
var default_run_seed: Variant = null


func _process(delta: float) -> void:
	if Input.is_key_pressed(KEY_R):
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
	get_tree().change_scene_to_file(_start_scene_path)


func show_hero_select() -> void:
	## Start -> Hero Select; its Begin button calls start_new_run() with the chosen hero.
	get_tree().change_scene_to_file(_hero_select_scene_path)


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
	print("LevelFlowManager: Starting run (seed %d), first level: %s" % [
		GameManager.current_run.run_seed, GameManager.current_run.get_current_level_id()])
	_show_interlude()


func finish_level(won: bool) -> void:
	## Called by the game scene once its level has ended.
	var outcome := RunProgression.complete_level(won)
	print("LevelFlowManager: Level %s -> %s" % ["won" if won else "lost", RunProgression.outcome_name(outcome)])
	match outcome:
		RunProgression.Outcome.VICTORY:
			_show_victory_screen()
		RunProgression.Outcome.DEFEAT:
			_show_game_over_screen()
		RunProgression.Outcome.NEXT_LEVEL:
			_show_interlude()


func _show_interlude() -> void:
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


func _show_game_over_screen() -> void:
	get_tree().change_scene_to_packed(_game_over_screen_scene)


func _show_victory_screen() -> void:
	get_tree().change_scene_to_packed(_victory_screen_scene)


func _on_interlude_continue() -> void:
	print("LevelFlowManager: Loading next level")
	get_tree().change_scene_to_file(_game_scene_path)

extends SceneTree

## Rendered UI smoke test entry point (Layer 4). Needs a real renderer, so run
## it under a display (tools/verify_ui.sh uses xvfb-run), never --headless:
##
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method forward_plus \
##       -s tools/ui_smoke/run_ui_smoke.gd -- --out=artifacts/ui_screenshots --seed=3
##
## Options (after --):
##   --out=DIR            screenshot + manifest.json directory (res:// or absolute;
##                        default res://artifacts/ui_screenshots)
##   --seed=N             run seed (default 3; it must draw beast_call early)
##   --step-timeout=SEC   max wait for any single screen/transition (default 30)
##   --timeout=SEC        overall timeout; exits 1 when hit (default 300)
##
## Exit code: 0 clean, 1 any failure/engine error/timeout, 2 bad arguments.
## Like tools/sim/run_sim.gd, this file waits for the first frame (so
## autoloads exist) and then loads the scenario at run time.

const SCENARIO_PATH: String = "res://tools/ui_smoke/ui_smoke.gd"
const DEFAULT_OVERALL_TIMEOUT: float = 300.0

var _started: bool = false


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var overall := DEFAULT_OVERALL_TIMEOUT
	for arg in args:
		if arg.begins_with("--timeout="):
			var value := arg.trim_prefix("--timeout=")
			if not value.is_valid_float() or value.to_float() <= 0.0:
				printerr("ui_smoke: bad --timeout: " + value)
				quit(2)
				return
			overall = value.to_float()
	if DisplayServer.get_name() == "headless":
		printerr("ui_smoke: needs a real renderer; run without --headless (e.g. under xvfb-run)")
		quit(1)
		return
	create_timer(overall, true, false, true).timeout.connect(_on_overall_timeout.bind(overall))
	var script := load(SCENARIO_PATH) as GDScript
	if script == null or not script.can_instantiate():
		printerr("[ui_smoke] FAIL: cannot load " + SCENARIO_PATH)
		_finish(1)
		return
	var scenario = script.new()
	var code: int = await scenario.main(self, args)
	_finish(code)


func _on_overall_timeout(overall: float) -> void:
	printerr("[ui_smoke] FAIL: overall timeout of %.0fs reached" % overall)
	print("UI_SMOKE_SUMMARY ok=false timeout=%.0fs" % overall)
	_finish(1)


func _finish(code: int) -> void:
	# Free the scene before quitting so shutdown doesn't report it as leaked.
	if current_scene:
		current_scene.queue_free()
	quit(code)

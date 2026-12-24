extends SceneTree

## Headless soak simulator entry point.
##
##   GODOT_DISABLE_LEAK_CHECKS=1 godot --headless --path . -s tools/sim/run_sim.gd -- \
##       --seeds=1..50 --policy=all --determinism --out=/tmp/sim.json
##
## See tools/sim/sim_cli.gd (or --help) for options. This file only waits for
## the first frame, so autoloads are registered, then loads the driver at run
## time: scripts passed with -s are compiled before autoloads exist and so
## cannot reference them directly.

const CLI_PATH: String = "res://tools/sim/sim_cli.gd"

var _started: bool = false


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	var cli = load(CLI_PATH).new()
	var code: int = await cli.main(root, OS.get_cmdline_user_args())
	quit(code)

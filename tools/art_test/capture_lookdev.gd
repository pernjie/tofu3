extends SceneTree

## Renders the stall + spirit look-dev sandbox (src/art_test/stall_spirit_sandbox.tscn) to
## PNGs at fixed states. Needs a real renderer (run under a display, never --headless);
## tools/art_test/capture_lookdev.sh wraps it with xvfb-run + Mesa llvmpipe:
##
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##       --rendering-method gl_compatibility -s tools/art_test/capture_lookdev.gd -- --out=/tmp/shots
##
## Options (after --):
##   --out=DIR      output directory (absolute or res://; default res://artifacts/lookdev_shots)
##   --only=NAME    capture only shots whose file name contains NAME (repeatable)
##   --time=SEC     frozen animation time (default 6.3, the study's renderAt(6.3))
##
## Exit code: 0 ok, 1 a shot failed (blank image / save error), 2 bad arguments.

const SCENE_PATH: String = "res://src/art_test/stall_spirit_sandbox.tscn"
const DEFAULT_OUT: String = "res://artifacts/lookdev_shots"
const DEFAULT_TIME: float = 6.3
const SETTLE_FRAMES: int = 4
const SHOTS: Array[Dictionary] = [
	{"name": "01_compare_t2_front", "view": "both", "tier": 2, "state": "full", "lanterns": 2,
		"camera": "front", "lighting": "dusk"},
	{"name": "02_game_view", "view": "both", "tier": 2, "state": "full", "lanterns": 2,
		"camera": "game", "lighting": "dusk"},
	{"name": "03_tier_t3", "view": "both", "tier": 3, "state": "full", "lanterns": 2,
		"camera": "front", "lighting": "dusk"},
	{"name": "04_empty_state", "view": "both", "tier": 2, "state": "empty", "lanterns": 2,
		"camera": "front", "lighting": "dusk"},
	{"name": "05_midnight_3quarter", "view": "both", "tier": 3, "state": "full", "lanterns": 2,
		"camera": "side", "lighting": "midnight"},
]

var _started: bool = false


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	var out_dir := DEFAULT_OUT
	var only: Array[String] = []
	var time := DEFAULT_TIME
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			only.append(arg.trim_prefix("--only="))
		elif arg.begins_with("--time=") and arg.trim_prefix("--time=").is_valid_float():
			time = arg.trim_prefix("--time=").to_float()
		else:
			printerr("[capture_lookdev] unknown argument: " + arg)
			quit(2)
			return
	if DisplayServer.get_name() == "headless":
		printerr("[capture_lookdev] needs a real renderer; run without --headless (e.g. under xvfb-run)")
		quit(1)
		return
	var abs_out := ProjectSettings.globalize_path(out_dir)
	DirAccess.make_dir_recursive_absolute(abs_out)

	var sandbox: Node = (load(SCENE_PATH) as PackedScene).instantiate()
	root.add_child(sandbox)
	await process_frame
	var failed := 0
	for shot in SHOTS:
		var shot_name: String = shot["name"]
		if not only.is_empty() and not only.any(func(o: String) -> bool: return shot_name.contains(o)):
			continue
		sandbox.set_view(shot["view"])
		sandbox.set_tier(shot["tier"])
		sandbox.set_state(shot["state"])
		sandbox.set_lanterns(shot["lanterns"])
		sandbox.set_camera(shot["camera"])
		sandbox.set_lighting(shot["lighting"])
		sandbox.render_at(time)
		for i in SETTLE_FRAMES:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := abs_out.path_join(shot_name + ".png")
		if _is_blank(image):
			printerr("[capture_lookdev] FAIL: %s is blank" % shot_name)
			failed += 1
		elif image.save_png(path) != OK:
			printerr("[capture_lookdev] FAIL: cannot save " + path)
			failed += 1
		else:
			print("[capture_lookdev] wrote %s (%dx%d)" % [path, image.get_width(), image.get_height()])
	sandbox.queue_free()
	await process_frame
	quit(1 if failed > 0 else 0)


static func _is_blank(image: Image) -> bool:
	if image == null or image.is_empty():
		return true
	var first := image.get_pixel(0, 0)
	for y in range(0, image.get_height(), 37):
		for x in range(0, image.get_width(), 41):
			if not image.get_pixel(x, y).is_equal_approx(first):
				return false
	return true

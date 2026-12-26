extends SceneTree

## Renders the 3-lane terraced street look-dev (src/art_test/street_lanes_sandbox.tscn) to
## PNGs at fixed states and checks the T3 occlusion rule. Needs a real renderer (run under a
## display, never --headless); tools/art_test/capture_street.sh wraps it with xvfb-run +
## Mesa lavapipe (software Vulkan, apt: mesa-vulkan-drivers):
##
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-method forward_plus \
##       -s tools/art_test/capture_street.gd -- --out=/tmp/shots
##
## Options (after --):
##   --out=DIR      output directory (absolute or res://; default /workspace/tofu-godot-street-shots)
##   --only=NAME    capture only shots whose file name contains NAME (repeatable)
##   --time=SEC     frozen animation time (default 6.3)
##
## Every multi-lane shot logs the screen-space clearance (px) between each lane's projected
## stall tops (vertex-precise: the tallest finial) and the lane above (curb = lowest walkway
## edge, glide = spirit line, pips), and every shot logs the projected height of the Lane 1
## T1 Smelly Tofu Stand (the before / after framing yardstick).
## Exit code: 0 ok, 1 a shot failed (blank image / save error / a stall top within
## MIN_CLEARANCE_PX of the lane above), 2 bad arguments.

const SCENE_PATH: String = "res://src/art_test/street_lanes_sandbox.tscn"
const DEFAULT_OUT: String = "/workspace/tofu-godot-street-shots"
const DEFAULT_TIME: float = 6.3
const SETTLE_FRAMES: int = 6
const RESIZE_FRAMES: int = 12
## Required screen-space gap between a stall's finial and the next lane's curb / pips.
const MIN_CLEARANCE_PX: float = 8.0
const YARDSTICK: String = "L1S1 tofu T1"
const SHOTS: Array[Dictionary] = [
	{"name": "01_three_lanes_dusk", "size": Vector2i(1280, 720), "lanes": 3, "tier": "mixed", "river": true,
		"lighting": "dusk", "hud": false, "aspect": "16:9", "hover": Vector2i(0, 1)},
	{"name": "02_three_lanes_all_t3_hud", "size": Vector2i(1280, 720), "lanes": 3, "tier": "all_t3", "river": true,
		"lighting": "dusk", "hud": true, "aspect": "16:9", "check_occlusion": true},
	{"name": "03_one_lane_reframe", "size": Vector2i(1280, 720), "lanes": 1, "tier": "mixed", "river": true,
		"lighting": "dusk", "hud": false, "aspect": "16:9"},
	{"name": "04_two_lanes_reframe", "size": Vector2i(1280, 720), "lanes": 2, "tier": "mixed", "river": true,
		"lighting": "dusk", "hud": false, "aspect": "16:9"},
	{"name": "05_three_lanes_midnight", "size": Vector2i(1280, 720), "lanes": 3, "tier": "mixed", "river": true,
		"lighting": "midnight", "hud": false, "aspect": "16:9"},
	{"name": "06_ultrawide_21x9", "size": Vector2i(1680, 720), "lanes": 3, "tier": "mixed", "river": true,
		"lighting": "dusk", "hud": true, "aspect": "21:9", "check_occlusion": true},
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
			printerr("[capture_street] unknown argument: " + arg)
			quit(2)
			return
	if DisplayServer.get_name() == "headless":
		printerr("[capture_street] needs a real renderer; run without --headless (e.g. under xvfb-run)")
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
		var size: Vector2i = shot["size"]
		if root.size != size:
			# Window.size (not DisplayServer.window_set_size): under xvfb there is no window
			# manager to send the resize event back to the root viewport.
			root.size = size
			for i in RESIZE_FRAMES:
				await process_frame
		sandbox.set_lanes(shot["lanes"])
		sandbox.set_tier_stress(shot["tier"])
		sandbox.set_river(shot["river"])
		sandbox.set_lighting(shot["lighting"])
		sandbox.set_hud_safe(shot["hud"])
		sandbox.set_aspect(shot["aspect"])
		var hover: Vector2i = shot.get("hover", Vector2i(-1, -1))
		sandbox.set_hover(hover.x, hover.y)
		sandbox.reset_camera()
		sandbox.render_at(time)
		for i in SETTLE_FRAMES:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := abs_out.path_join(shot_name + ".png")
		if image.get_size() != size:
			printerr("[capture_street] FAIL: %s rendered %s, expected %s" % [shot_name, image.get_size(), size])
			failed += 1
		elif _is_blank(image):
			printerr("[capture_street] FAIL: %s is blank" % shot_name)
			failed += 1
		elif image.save_png(path) != OK:
			printerr("[capture_street] FAIL: cannot save " + path)
			failed += 1
		else:
			print("[capture_street] wrote %s (%dx%d)" % [path, image.get_width(), image.get_height()])
		var report: Dictionary = sandbox.occlusion_report()
		for pair: String in report:
			var r: Dictionary = report[pair]
			var worst := minf(minf(r["curb_px"], r["glide_px"]), r["pips_px"])
			print("[capture_street]   %s clearance: curb %.1f px, glide %.1f px, pips %.1f px" % [
				pair, r["curb_px"], r["glide_px"], r["pips_px"]])
			if shot.get("check_occlusion", false) and worst < MIN_CLEARANCE_PX:
				printerr("[capture_street] FAIL: %s %s - a stall top is within %.0f px of the lane above" % [
					shot_name, pair, MIN_CLEARANCE_PX])
				failed += 1
		var px: Dictionary = sandbox.stall_px_report()
		if px.has(YARDSTICK):
			print("[capture_street]   stall px: %s %.1f px (camera distance %.1f)" % [YARDSTICK, px[YARDSTICK],
				px["cam_dist"]])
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

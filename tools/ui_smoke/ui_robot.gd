extends RefCounted

## Drives the rendered UI the way a player would: mouse clicks and key presses
## are pushed through the root Viewport (so they go through _input, the GUI
## and _gui_input exactly like OS events), waits are bounded, and screenshots
## are read back from the rendered framebuffer and checked for blankness.
##
## Every failure is appended to `failures`; callers check `ok()` after each
## step and stop at the first problem.

## A screenshot whose luminance standard deviation (0..255 scale) is below
## this, or that has fewer distinct colours than MIN_DISTINCT_COLORS, is
## treated as blank/uniform.
const MIN_LUMA_STDDEV: float = 2.0
const MIN_DISTINCT_COLORS: int = 16
const SAMPLE_STRIDE: int = 4
## Real time to let tweens (hand reposition, hover scale, floating text) finish
## before a screenshot, so captures are stable run to run.
const SETTLE_SECONDS: float = 0.6
## Where the mouse rests between interactions (a corner with no controls), so
## hover highlights never leak into screenshots.
const PARK_POSITION: Vector2 = Vector2(2, 2)

## A whole string like SOME_KEY_NAME: an untranslated localization key.
static var _raw_key_regex := RegEx.create_from_string("^[A-Z][A-Z0-9]*(_[A-Z0-9]+)+$")

var tree: SceneTree
var out_dir: String
var step_timeout: float
var failures: Array[String] = []
## One entry per saved screenshot: {index, name, path, width, height, luma_stddev, colors}
var shots: Array[Dictionary] = []

var _shot_counter: int = 0
var _mouse_pos: Vector2 = PARK_POSITION


func _init(scene_tree: SceneTree, screenshot_dir: String, timeout_seconds: float) -> void:
	tree = scene_tree
	out_dir = screenshot_dir
	step_timeout = timeout_seconds


func ok() -> bool:
	return failures.is_empty()


func fail(message: String) -> void:
	failures.append(message)
	printerr("[ui_smoke] FAIL: " + message)


func log_step(message: String) -> void:
	print("[ui_smoke] " + message)


# =============================================================================
# Waiting
# =============================================================================

func frames(count: int) -> void:
	for i in count:
		await tree.process_frame


func seconds(duration: float) -> void:
	await tree.create_timer(duration).timeout


func wait_until(condition: Callable, what: String, timeout_seconds: float = -1.0) -> bool:
	## Poll `condition` every frame until it returns true. Fails after the
	## step timeout (wall clock, so slow software rendering can't stall it).
	var limit := step_timeout if timeout_seconds < 0.0 else timeout_seconds
	var deadline := Time.get_ticks_msec() + int(limit * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			fail("timed out after %.0fs waiting for %s" % [limit, what])
			return false
		await tree.process_frame
	return true


func wait_for_scene(scene_path: String, what: String) -> Node:
	## Wait until the tree's current scene is the given .tscn and is ready.
	var found := await wait_until(func() -> bool:
		var scene := tree.current_scene
		return scene != null and scene.scene_file_path == scene_path and scene.is_node_ready(),
		what)
	if not found:
		var current := tree.current_scene
		fail("current scene is %s" % (current.scene_file_path if current else "<none>"))
		return null
	await frames(2)
	return tree.current_scene


# =============================================================================
# Input
# =============================================================================

func move_mouse(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	motion.relative = pos - _mouse_pos
	_mouse_pos = pos
	_push_mouse(motion)


func park_mouse() -> void:
	move_mouse(PARK_POSITION)


func click_at(pos: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	## Hover, press, then release on a later frame (Buttons fire `pressed` on
	## release by default).
	move_mouse(pos)
	await tree.process_frame
	_push_mouse(_mouse_button(pos, button, true))
	await tree.process_frame
	_push_mouse(_mouse_button(pos, button, false))
	await frames(2)


func drag(from: Vector2, to: Vector2, steps: int = 12, release: bool = true) -> void:
	## Press the left button at `from`, move to `to` over `steps` frames with
	## the button held, then (optionally) release there.
	move_mouse(from)
	await tree.process_frame
	_push_mouse(_mouse_button(from, MOUSE_BUTTON_LEFT, true))
	await tree.process_frame
	for i in range(1, steps + 1):
		var motion := InputEventMouseMotion.new()
		var pos := from.lerp(to, float(i) / steps)
		motion.position = pos
		motion.global_position = pos
		motion.relative = pos - _mouse_pos
		motion.button_mask = MouseButtonMask.MOUSE_BUTTON_MASK_LEFT
		_mouse_pos = pos
		_push_mouse(motion)
		await tree.process_frame
	if release:
		await release_left(to)


func release_left(at: Vector2) -> void:
	_push_mouse(_mouse_button(at, MOUSE_BUTTON_LEFT, false))
	await frames(2)


func click_control(control: Control, what: String, button: MouseButton = MOUSE_BUTTON_LEFT) -> bool:
	## Click the centre of a visible control. Fails (without clicking) if the
	## control is missing, hidden or disabled.
	if control == null or not is_instance_valid(control):
		fail("cannot click %s: control not found" % what)
		return false
	if not control.is_visible_in_tree():
		fail("cannot click %s: control is not visible" % what)
		return false
	if control is BaseButton and (control as BaseButton).disabled:
		fail("cannot click %s: button is disabled" % what)
		return false
	var center := control.get_global_rect().get_center()
	var viewport_rect := Rect2(Vector2.ZERO, tree.root.get_visible_rect().size)
	if not viewport_rect.has_point(center):
		fail("cannot click %s: centre %s is off screen" % [what, center])
		return false
	await click_at(center, button)
	return true


func press_key(keycode: Key, unicode: int = 0) -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = keycode
		key.physical_keycode = keycode
		key.unicode = unicode if pressed else 0
		key.pressed = pressed
		tree.root.push_input(key)
		await tree.process_frame


func type_text(text: String) -> void:
	for i in text.length():
		var code := text.unicode_at(i)
		var keycode: Key = OS.find_keycode_from_string(text[i].to_upper())
		await press_key(keycode, code)


func _push_mouse(event: InputEventMouse) -> void:
	## Mouse positions here are viewport (canvas) coordinates, the space of
	## Control.get_global_rect() and BoardView.get_tile_viewport_rect(). Push
	## them as already local so the canvas_items stretch transform is not
	## applied a second time when the window is not the 1280x720 base size.
	tree.root.push_input(event, true)


func _mouse_button(pos: Vector2, button: MouseButton, pressed: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.position = pos
	event.global_position = pos
	event.button_index = button
	event.pressed = pressed
	event.button_mask = MouseButtonMask.MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT \
			else MouseButtonMask.MOUSE_BUTTON_MASK_RIGHT
	if not pressed:
		event.button_mask = 0
	return event


# =============================================================================
# Screenshots
# =============================================================================

func screenshot(shot_name: String, park: bool = true) -> bool:
	## Park the mouse (unless `park` is false: hover / drag captures), let tweens
	## finish, wait for a fully drawn frame, then save the framebuffer as
	## NN_<shot_name>.png and check it isn't blank.
	if park:
		park_mouse()
	await seconds(SETTLE_SECONDS)
	await frames(3)
	await RenderingServer.frame_post_draw
	var image := tree.root.get_texture().get_image()
	if image == null or image.is_empty():
		fail("screenshot %s: viewport texture returned no image" % shot_name)
		return false

	_shot_counter += 1
	var file_name := "%02d_%s.png" % [_shot_counter, shot_name]
	var path := out_dir.path_join(file_name)
	var err := image.save_png(path)
	if err != OK:
		fail("screenshot %s: save_png(%s) failed: %s" % [shot_name, path, error_string(err)])
		return false

	var reloaded := Image.load_from_file(path)
	if reloaded == null or reloaded.get_size() != image.get_size():
		fail("screenshot %s: %s did not read back as a %s image" % [shot_name, path, image.get_size()])
		return false

	var stats := image_stats(reloaded)
	var entry := {
		"index": _shot_counter,
		"name": shot_name,
		"path": path,
		"width": reloaded.get_width(),
		"height": reloaded.get_height(),
		"luma_stddev": snappedf(stats.luma_stddev, 0.01),
		"colors": stats.colors,
	}
	shots.append(entry)
	log_step("screenshot %s (%dx%d, luma stddev %.1f, %d+ colours)" % [
		path, entry.width, entry.height, stats.luma_stddev, stats.colors])
	if stats.luma_stddev < MIN_LUMA_STDDEV or stats.colors < MIN_DISTINCT_COLORS:
		fail("screenshot %s looks blank/uniform (luma stddev %.2f, %d distinct colours)" % [
			path, stats.luma_stddev, stats.colors])
		return false
	var raw_keys := visible_raw_keys(tree.root)
	if not raw_keys.is_empty():
		fail("screenshot %s shows untranslated key(s): %s" % [path, ", ".join(raw_keys)])
		return false
	return true


func failure_screenshot(step_name: String) -> void:
	## Best-effort capture of the screen at a failure, for debugging. No checks.
	await RenderingServer.frame_post_draw
	var image := tree.root.get_texture().get_image()
	if image == null or image.is_empty():
		return
	var path := out_dir.path_join("FAILED_%s.png" % step_name.replace(" ", "_"))
	if image.save_png(path) == OK:
		var hovered := tree.root.gui_get_hovered_control()
		log_step("failure screenshot: %s (mouse at %s over %s)" % [
			path, _mouse_pos, hovered.get_path() if hovered else "no control"])


static func visible_raw_keys(node: Node, found: Array[String] = []) -> Array[String]:
	## Text of visible Labels/Buttons/RichTextLabels that is a bare
	## localization key (e.g. DISCOVER_BEAST_PROMPT) because tr() had no entry.
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return found
	var text := ""
	if node is Label:
		text = (node as Label).text
	elif node is Button:
		text = (node as Button).text
	elif node is RichTextLabel:
		text = (node as RichTextLabel).get_parsed_text()
	if _raw_key_regex.search(text.strip_edges()) != null and text.strip_edges() not in found:
		found.append(text.strip_edges())
	for child in node.get_children():
		visible_raw_keys(child, found)
	return found


static func image_stats(image: Image) -> Dictionary:
	## Luminance standard deviation (0..255) and distinct colour count (capped
	## at 1024) over a sampled grid of pixels.
	var sum := 0.0
	var sum_sq := 0.0
	var count := 0
	var colors := {}
	for y in range(0, image.get_height(), SAMPLE_STRIDE):
		for x in range(0, image.get_width(), SAMPLE_STRIDE):
			var c := image.get_pixel(x, y)
			var luma := (0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b) * 255.0
			sum += luma
			sum_sq += luma * luma
			count += 1
			if colors.size() < 1024:
				colors[c.to_rgba32()] = true
	if count == 0:
		return {"luma_stddev": 0.0, "colors": 0}
	var mean := sum / count
	var variance := maxf(sum_sq / count - mean * mean, 0.0)
	return {"luma_stddev": sqrt(variance), "colors": colors.size()}

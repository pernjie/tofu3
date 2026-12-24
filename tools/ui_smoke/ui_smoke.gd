extends RefCounted

## Rendered UI smoke scenario (Layer 4). Loaded at run time by
## run_ui_smoke.gd; see that file and docs/testing.md for usage.
##
## Walks the real scene flow with real input (mouse clicks on the actual
## buttons/cards/tiles, key presses) and screenshots each key screen:
##
##   Start screen -> Start -> Interlude shop (deck view, guest preview, buy a card)
##   -> Continue -> Game board (card preview, placement, play a stall, end turn,
##   beast_call choice overlay, guest queue overlay, debug console)
##   -> console "win" each level -> Interlude day 2 ... -> Victory screen
##   -> Return -> Start (new run, same seed) -> Interlude -> Game
##   -> End Turn until reputation runs out -> Game Over screen -> Return -> Start
##
## There is no hero selection screen in the game yet (Start begins an
## angry_bull run), so that screen is reported as not present.

const ErrorCounter = preload("res://tools/sim/error_counter.gd")
const UiRobot = preload("res://tools/ui_smoke/ui_robot.gd")

const START_SCENE: String = "res://src/ui/screens/start/start_screen.tscn"
const INTERLUDE_SCENE: String = "res://src/ui/screens/interlude/interlude_screen.tscn"
const GAME_SCENE: String = "res://scenes/game.tscn"
const VICTORY_SCENE: String = "res://src/ui/screens/victory/victory_screen.tscn"
const GAME_OVER_SCENE: String = "res://src/ui/screens/game_over/game_over_screen.tscn"
const DISCOVER_OVERLAY_SCRIPT: String = "res://src/ui/overlays/discover_overlay.gd"
const TIER_PREVIEW_SCRIPT: String = "res://src/ui/overlays/tier_preview_overlay.gd"

const DEFAULT_OUT_DIR: String = "res://artifacts/ui_screenshots"
const DEFAULT_SEED: int = 3
const DEFAULT_STEP_TIMEOUT: float = 30.0
## Turns to wait for beast_call to be drawn before giving up (seed-dependent).
const MAX_TURNS_FOR_BEAST_CALL: int = 8
## End Turn presses allowed before the defeat run is considered hung.
const MAX_TURNS_TO_DEFEAT: int = 80
## Levels in standard_run (4 + boss); bounds the victory loop.
const MAX_LEVELS: int = 10

var robot: UiRobot
var errors: ErrorCounter
var run_seed: int = DEFAULT_SEED
var out_dir: String = ""
var step_timeout: float = DEFAULT_STEP_TIMEOUT
var total_steps: int = 0
## {name, ok, seconds}
var steps: Array[Dictionary] = []
var screens_covered: Array[String] = []
var screens_missing: Array[String] = []


func main(tree: SceneTree, args: PackedStringArray) -> int:
	var parse_error := _parse_args(args)
	if parse_error != "":
		printerr("ui_smoke: " + parse_error)
		return 2
	var abs_dir := ProjectSettings.globalize_path(out_dir) if out_dir.begins_with("res://") else out_dir
	var err := DirAccess.make_dir_recursive_absolute(abs_dir)
	if err != OK:
		printerr("ui_smoke: cannot create output dir %s: %s" % [abs_dir, error_string(err)])
		return 1
	_clear_old_screenshots(abs_dir)
	if abs_dir.begins_with(ProjectSettings.globalize_path("res://")):
		# Inside the project: keep Godot from importing the screenshots.
		var marker := FileAccess.open(abs_dir.path_join(".gdignore"), FileAccess.WRITE)
		if marker:
			marker.close()

	errors = ErrorCounter.new()
	OS.add_logger(errors)
	robot = UiRobot.new(tree, abs_dir, step_timeout)
	print("[ui_smoke] seed=%d out=%s renderer=%s adapter=%s" % [
		run_seed, abs_dir, RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name()])
	LevelFlowManager.default_run_seed = run_seed

	var scenario: Array[Array] = [
		["start screen", _step_start_screen],
		["hero selection", _step_hero_selection],
		["interlude shop", _step_interlude],
		["game board", _step_game_board],
		["play stall card", _step_play_stall],
		["end turn", _step_end_turn],
		["beast choice overlay", _step_beast_choice],
		["guest queue overlay", _step_guest_queue],
		["win levels via debug console", _step_win_run],
		["victory screen", _step_victory],
		["defeat run", _step_defeat_run],
		["game over screen", _step_game_over],
	]
	total_steps = scenario.size()
	for entry in scenario:
		var step_name: String = entry[0]
		var started := Time.get_ticks_msec()
		print("[ui_smoke] --- %s" % step_name)
		await entry[1].call()
		var errs: int = errors.snapshot().errors
		if errs > 0 and robot.ok():
			robot.fail("%d engine/script error(s) logged during '%s'" % [errs, step_name])
		var passed := robot.ok()
		steps.append({"name": step_name, "ok": passed, "seconds": (Time.get_ticks_msec() - started) / 1000.0})
		if not passed:
			await robot.failure_screenshot(step_name)
			break

	LevelFlowManager.default_run_seed = null
	AnimationCoordinator.skip_animations = false
	OS.remove_logger(errors)
	return _report(abs_dir)


# =============================================================================
# Steps
# =============================================================================

func _step_start_screen() -> void:
	robot.tree.change_scene_to_file(START_SCENE)
	var start := await robot.wait_for_scene(START_SCENE, "start screen")
	if start == null:
		return
	if await robot.screenshot("start_screen"):
		screens_covered.append("Start screen")


func _step_hero_selection() -> void:
	# No hero selection screen exists: StartButton calls
	# LevelFlowManager.start_new_run() with the default hero (angry_bull).
	screens_missing.append("Hero selection (not implemented in the game; Start begins an angry_bull run)")
	robot.log_step("hero selection screen not present; skipping")


func _step_interlude() -> void:
	var start := robot.tree.current_scene
	if not await robot.click_control(start.start_button, "Start button"):
		return
	var interlude := await robot.wait_for_scene(INTERLUDE_SCENE, "interlude after Start")
	if interlude == null:
		return
	if GameManager.current_run == null or GameManager.current_run.run_seed != run_seed:
		robot.fail("run was not started with seed %d" % run_seed)
		return
	if not await robot.screenshot("interlude_shop_day1"):
		return
	screens_covered.append("Interlude shop")

	# Deck view popup
	if not await robot.click_control(interlude.view_deck_button, "View Deck button"):
		return
	if not await robot.wait_until(func() -> bool: return interlude.deck_popup.visible, "deck popup"):
		return
	if not await robot.screenshot("interlude_deck_view"):
		return
	if not await robot.click_control(interlude.close_deck_button, "Close deck button"):
		return

	# Upcoming guests popup
	if not await robot.click_control(interlude.view_guests_button, "View Guests button"):
		return
	if not await robot.wait_until(func() -> bool: return interlude.guest_popup.visible, "guest popup"):
		return
	if not await robot.screenshot("interlude_guest_preview"):
		return
	if not await robot.click_control(interlude.close_guests_button, "Close guests button"):
		return

	# Buy the first affordable offering by clicking its shop slot.
	var tokens_before := GameManager.tokens
	var deck_before: int = GameManager.current_run.deck.size()
	for slot in interlude.find_children("*", "ShopSlot", true, false):
		if not (slot as Control).is_visible_in_tree() or not slot.get("_can_afford") or slot.get("_is_sold"):
			continue
		if not await robot.click_control(slot, "shop slot"):
			return
		break
	if GameManager.tokens >= tokens_before or GameManager.current_run.deck.size() != deck_before + 1:
		robot.fail("clicking an affordable shop slot did not buy a card (tokens %d -> %d)" % [
			tokens_before, GameManager.tokens])
		return
	await robot.screenshot("interlude_after_purchase")


func _step_game_board() -> void:
	var interlude := robot.tree.current_scene
	if not await robot.click_control(interlude.continue_button, "Continue button"):
		return
	var game := await _wait_for_player_turn("game board after Continue")
	if game == null:
		return
	if not await robot.screenshot("game_initial_board"):
		return
	screens_covered.append("Gameplay board & HUD")

	# Right-click a stall card in hand: tier preview overlay.
	var stall_card := _first_hand_card(game, func(c: CardInstance) -> bool: return c.definition is StallDefinition)
	if stall_card == null:
		robot.fail("no stall card in the opening hand (seed %d)" % run_seed)
		return
	if not await robot.click_control(game.hand_display.get_card_ui(stall_card), "stall card (right-click)",
			MOUSE_BUTTON_RIGHT):
		return
	var overlay_found := func() -> bool: return _find_child_with_script(game.get_node("HandLayer"),
			TIER_PREVIEW_SCRIPT) != null
	if not await robot.wait_until(overlay_found, "tier preview overlay"):
		return
	if not await robot.screenshot("game_tier_preview_overlay"):
		return
	await robot.press_key(KEY_ESCAPE)
	await robot.wait_until(func() -> bool: return not overlay_found.call(), "tier preview overlay to close")


func _step_play_stall() -> void:
	var game := robot.tree.current_scene
	var session: GameSession = game.session
	var action := _first_action(session, func(a: Dictionary) -> bool:
		return a.card.definition is StallDefinition and a.target is Vector2i)
	if action.is_empty():
		robot.fail("no legal stall placement on turn %d" % TurnSystem.current_turn)
		return
	var card: CardInstance = action.card
	if not await robot.click_control(game.hand_display.get_card_ui(card), "stall card %s" % card.definition.id):
		return
	if game.selected_card != card or not game.board_visual.placement_mode:
		robot.fail("clicking %s did not enter placement mode" % card.definition.id)
		return
	if not await robot.screenshot("game_placement_mode"):
		return
	if not await _check_hand_blocks_board_clicks(game, card):
		return
	await robot.click_at(_tile_screen_pos(game, action.target))
	if not await robot.wait_until(func() -> bool: return BoardSystem.get_stall_at(action.target) != null \
			and session.can_act(), "stall %s placed at %s" % [card.definition.id, action.target]):
		return
	await robot.screenshot("game_after_stall_played")


func _check_hand_blocks_board_clicks(game: Node, selected: CardInstance) -> bool:
	## The hand overlaps the bottom row of stall slots. Clicking a hand card
	## there must not also place the selected card on the slot underneath.
	var session: GameSession = game.session
	var board: BoardVisual = game.board_visual
	for other in session.get_hand():
		var ui: HandCard = game.hand_display.get_card_ui(other)
		if other == selected or ui == null:
			continue
		var card_rect := ui.get_global_rect()
		for slot in board.stall_slots:
			if not session.is_valid_target(selected, slot):
				continue
			var slot_rect := board.get_global_transform_with_canvas() * Rect2(Vector2(slot) * board.TILE_SIZE,
					Vector2(board.TILE_SIZE, board.TILE_SIZE))
			var overlap := card_rect.intersection(slot_rect)
			if overlap.has_area():
				await robot.click_at(overlap.get_center())
				if BoardSystem.get_stall_at(slot) != null:
					robot.fail("clicking hand card %s also placed %s on the board slot %s under it" % [
						other.definition.id, selected.definition.id, slot])
					return false
				# The click selected the other card (or nothing); reselect ours.
				if game.selected_card != selected:
					await robot.click_control(game.hand_display.get_card_ui(selected), "reselect stall card")
				if game.selected_card != selected:
					robot.fail("could not reselect %s after the hand-overlap probe" % selected.definition.id)
					return false
				return true
	robot.log_step("no hand card overlaps a valid slot; skipping hand-overlap probe")
	return true


func _step_end_turn() -> void:
	var game := robot.tree.current_scene
	var turn := TurnSystem.current_turn
	if not await robot.click_control(game.end_turn_button, "End Turn button"):
		return
	var after := await _wait_for_player_turn("turn %d" % (turn + 1))
	if after == null:
		return
	if TurnSystem.current_turn != turn + 1:
		robot.fail("End Turn went from turn %d to %d" % [turn, TurnSystem.current_turn])
		return
	await robot.screenshot("game_after_end_turn")


func _step_beast_choice() -> void:
	## Play beast_call (in the starting deck) as soon as it's in hand: the real
	## UiChoiceProvider shows the discover overlay with 3 beasts.
	var game := robot.tree.current_scene
	var session: GameSession = game.session
	var action := {}
	for i in MAX_TURNS_FOR_BEAST_CALL:
		action = _first_action(session, func(a: Dictionary) -> bool: return a.card.definition.id == "beast_call")
		if not action.is_empty():
			break
		var turn := TurnSystem.current_turn
		if not await robot.click_control(game.end_turn_button, "End Turn button"):
			return
		if await _wait_for_player_turn("turn %d" % (turn + 1)) == null:
			return
	if action.is_empty():
		robot.fail("beast_call not playable within %d turns (seed %d); pick another --seed" % [
			MAX_TURNS_FOR_BEAST_CALL, run_seed])
		return

	var hand_layer: Node = game.get_node("HandLayer")
	if not await robot.click_control(game.hand_display.get_card_ui(action.card), "beast_call card"):
		return
	await robot.click_at(_tile_screen_pos(game, action.target))
	var overlay_found := func() -> bool: return _find_child_with_script(hand_layer, DISCOVER_OVERLAY_SCRIPT) != null
	if not await robot.wait_until(overlay_found, "beast choice overlay"):
		return
	if not await robot.screenshot("game_beast_choice_overlay"):
		return
	screens_covered.append("Choice overlay (beast_call)")

	var overlay: Control = _find_child_with_script(hand_layer, DISCOVER_OVERLAY_SCRIPT)
	var options: Array[Node] = overlay.options_container.get_children()
	if options.size() != 3:
		robot.fail("beast choice overlay shows %d options, expected 3" % options.size())
		return
	var beasts_before := BoardSystem.active_guests.size()
	if not await robot.click_control(options[0], "first beast option"):
		return
	if not await robot.wait_until(func() -> bool: return not overlay_found.call() and session.can_act(),
			"beast choice to resolve"):
		return
	if BoardSystem.active_guests.size() <= beasts_before:
		robot.fail("choosing a beast did not summon it")
		return
	await robot.screenshot("game_after_beast_summoned")


func _step_guest_queue() -> void:
	var game := robot.tree.current_scene
	if BoardSystem.guest_queue.is_empty() and BoardSystem.beast_queue.is_empty():
		robot.log_step("guest queue empty; skipping queue overlay")
		return
	await robot.press_key(KEY_TAB)
	if not await robot.wait_until(func() -> bool: return game.get("_queue_overlay") != null, "guest queue overlay"):
		return
	if not await robot.screenshot("game_guest_queue_overlay"):
		return
	await robot.press_key(KEY_TAB)
	await robot.wait_until(func() -> bool: return game.get("_queue_overlay") == null, "guest queue overlay to close")


func _step_win_run() -> void:
	## Win every level with the in-game debug console ("`", type "win", Enter),
	## going through each real interlude, until the Victory screen.
	for level in MAX_LEVELS:
		var game := robot.tree.current_scene
		if game == null or game.scene_file_path != GAME_SCENE:
			robot.fail("expected the game scene before winning level %d" % (level + 1))
			return
		await robot.press_key(KEY_QUOTELEFT)
		if not game.debug_console.visible:
			robot.fail("backtick did not open the debug console")
			return
		await robot.type_text("win")
		if level == 0 and not await robot.screenshot("game_debug_console"):
			return
		await robot.press_key(KEY_ENTER)
		var next := await _wait_for_any_scene([INTERLUDE_SCENE, VICTORY_SCENE], "level %d result" % (level + 1))
		if next == null:
			return
		if next.scene_file_path == VICTORY_SCENE:
			return
		if level == 0 and not await robot.screenshot("interlude_shop_day2"):
			return
		if not await robot.click_control(next.continue_button, "Continue button"):
			return
		if await _wait_for_player_turn("level %d board" % (level + 2)) == null:
			return
	robot.fail("no Victory screen after %d levels" % MAX_LEVELS)


func _step_victory() -> void:
	var victory := await robot.wait_for_scene(VICTORY_SCENE, "victory screen")
	if victory == null:
		return
	if not await robot.screenshot("victory_screen"):
		return
	screens_covered.append("Victory screen")
	if not await robot.click_control(victory.return_button, "Return button (victory)"):
		return
	await robot.wait_for_scene(START_SCENE, "start screen after Victory")


func _step_defeat_run() -> void:
	## New run (same seed), then never play a card: press End Turn on every
	## board and Continue on every interlude until reputation runs out.
	var start := robot.tree.current_scene
	if not await robot.click_control(start.start_button, "Start button (second run)"):
		return
	if await robot.wait_for_scene(INTERLUDE_SCENE, "interlude (second run)") == null:
		return
	var skip_toggled := false
	for i in MAX_TURNS_TO_DEFEAT:
		var scene := await _wait_for_any_scene([INTERLUDE_SCENE, GAME_SCENE, GAME_OVER_SCENE, VICTORY_SCENE],
				"next screen of the defeat run")
		if scene == null:
			return
		match scene.scene_file_path:
			GAME_OVER_SCENE:
				AnimationCoordinator.skip_animations = false
				return
			VICTORY_SCENE:
				robot.fail("defeat run reached the Victory screen without playing a card")
				return
			INTERLUDE_SCENE:
				if not await robot.click_control(scene.continue_button, "Continue button (defeat run)"):
					return
				await _wait_for_player_turn("board (defeat run)")
			GAME_SCENE:
				if not await _end_turn_in_defeat_run(scene, skip_toggled):
					return
				skip_toggled = true
	robot.fail("no Game Over screen after %d End Turn/Continue presses" % MAX_TURNS_TO_DEFEAT)


func _end_turn_in_defeat_run(game: Node, skip_toggled: bool) -> bool:
	## Press End Turn once and wait for the next player turn or for the board
	## to go away (level over). The game scene is freed when the level ends, so
	## it is tracked by instance id and never touched after that.
	var game_id := game.get_instance_id()
	var left_board := func() -> bool:
		var scene := robot.tree.current_scene
		return scene == null or scene.get_instance_id() != game_id
	var can_act := func() -> bool: return not left_board.call() and robot.tree.current_scene.session.can_act()
	if not await robot.wait_until(func() -> bool: return left_board.call() or can_act.call(),
			"player turn (defeat run)"):
		return false
	if left_board.call():
		return true
	if not skip_toggled:
		# "\" toggles skip_animations in game.gd: the same switch a player uses.
		await robot.press_key(KEY_BACKSLASH)
		if not AnimationCoordinator.skip_animations:
			robot.fail("backslash did not enable skip_animations")
			return false
	var turn := TurnSystem.current_turn
	if not await robot.click_control(game.end_turn_button, "End Turn button (turn %d)" % turn):
		return false
	return await robot.wait_until(func() -> bool:
		return left_board.call() or can_act.call() and TurnSystem.current_turn > turn,
		"turn %d to end" % turn)


func _step_game_over() -> void:
	var game_over := await robot.wait_for_scene(GAME_OVER_SCENE, "game over screen")
	if game_over == null:
		return
	if not await robot.screenshot("game_over_screen"):
		return
	screens_covered.append("Game Over screen")
	if not await robot.click_control(game_over.return_button, "Return button (game over)"):
		return
	await robot.wait_for_scene(START_SCENE, "start screen after Game Over")


# =============================================================================
# Helpers
# =============================================================================

func _wait_for_player_turn(what: String) -> Node:
	## Wait for the game scene and for its session to accept a card play.
	var found := await robot.wait_until(func() -> bool:
		var scene := robot.tree.current_scene
		return scene != null and scene.scene_file_path == GAME_SCENE and scene.is_node_ready() \
				and scene.session != null and scene.session.can_act(),
		what)
	if not found:
		return null
	await robot.frames(2)
	return robot.tree.current_scene


func _wait_for_any_scene(paths: Array[String], what: String) -> Node:
	var found := await robot.wait_until(func() -> bool:
		var scene := robot.tree.current_scene
		return scene != null and scene.scene_file_path in paths and scene.is_node_ready(),
		what)
	if not found:
		return null
	await robot.frames(2)
	return robot.tree.current_scene


func _first_hand_card(game: Node, predicate: Callable) -> CardInstance:
	for card in game.session.get_hand():
		if predicate.call(card) and game.hand_display.get_card_ui(card) != null:
			return card
	return null


func _first_action(session: GameSession, predicate: Callable) -> Dictionary:
	for action in session.get_legal_actions():
		if predicate.call(action):
			return action
	return {}


func _tile_screen_pos(game: Node, tile: Vector2i) -> Vector2:
	var board: BoardVisual = game.board_visual
	var half := Vector2(board.TILE_SIZE, board.TILE_SIZE) / 2.0
	return board.get_global_transform_with_canvas() * (Vector2(tile) * board.TILE_SIZE + half)


func _find_child_with_script(parent: Node, script_path: String) -> Node:
	for child in parent.get_children():
		var script: Script = child.get_script()
		if script and script.resource_path == script_path and not child.is_queued_for_deletion():
			return child
	return null


func _clear_old_screenshots(abs_dir: String) -> void:
	# Only our own numbered PNGs and the manifest; anything else is left alone.
	var names := DirAccess.get_files_at(abs_dir)
	for file_name in names:
		var numbered := file_name.ends_with(".png") and file_name.substr(0, 2).is_valid_int()
		var stale := file_name == "manifest.json" or numbered or file_name.begins_with("FAILED_")
		if stale:
			DirAccess.remove_absolute(abs_dir.path_join(file_name))


func _parse_args(args: PackedStringArray) -> String:
	out_dir = DEFAULT_OUT_DIR
	for arg in args:
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--seed="):
			var value := arg.trim_prefix("--seed=")
			if not value.is_valid_int():
				return "bad --seed: " + value
			run_seed = value.to_int()
		elif arg.begins_with("--step-timeout="):
			var value := arg.trim_prefix("--step-timeout=")
			if not value.is_valid_float() or value.to_float() <= 0.0:
				return "bad --step-timeout: " + value
			step_timeout = value.to_float()
		elif arg.begins_with("--timeout="):
			pass  # handled by run_ui_smoke.gd
		else:
			return "unknown argument: " + arg
	if out_dir.is_empty():
		return "--out must not be empty"
	return ""


func _report(abs_dir: String) -> int:
	var counts := errors.snapshot()
	var passed: bool = robot.ok() and counts.errors == 0
	var manifest := {
		"ok": passed,
		"seed": run_seed,
		"renderer": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"errors": counts.errors,
		"warnings": counts.warnings,
		"error_samples": errors.error_samples,
		"failures": robot.failures,
		"steps": steps,
		"screens_covered": screens_covered,
		"screens_missing": screens_missing,
		"screenshots": robot.shots,
	}
	var file := FileAccess.open(abs_dir.path_join("manifest.json"), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(manifest, "  ") + "\n")
		file.close()
	else:
		printerr("ui_smoke: cannot write manifest in " + abs_dir)
		passed = false

	print("[ui_smoke] ======== summary ========")
	for step in steps:
		print("[ui_smoke] %-4s %-30s %6.2fs" % ["ok" if step.ok else "FAIL", step.name, step.seconds])
	for sample in errors.error_samples:
		print("[ui_smoke] error: " + sample)
	for failure in robot.failures:
		print("[ui_smoke] failure: " + failure)
	for shot in robot.shots:
		print("UI_SCREENSHOT " + shot.path)
	print("UI_SMOKE_SUMMARY ok=%s steps=%d/%d screenshots=%d errors=%d warnings=%d seed=%d" % [
		passed, steps.filter(func(s: Dictionary) -> bool: return s.ok).size(), total_steps,
		robot.shots.size(), counts.errors, counts.warnings, run_seed])
	return 0 if passed else 1

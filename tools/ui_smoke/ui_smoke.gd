extends RefCounted

## Rendered UI smoke scenario (Layer 4). Loaded at run time by
## run_ui_smoke.gd; see that file and docs/testing.md for usage.
##
## Walks the real scene flow with real input (mouse clicks on the actual
## buttons/cards/tiles, key presses) and screenshots each key screen:
##
##   Start screen -> Start -> Hero Select (Hustler listed first and selected; pick the Tamer,
##   whose starting Beast Call the beast choice step needs) -> Begin -> Interlude shop (Next
##   Night gong hover, deck view + Remove Card mode, the Guests 3D lineup (click a guest to zoom
##   in with its info panel, Right, Esc zooms out, Esc closes), the kōsatsu boss notice -> boss
##   info modal, corner gear -> pause menu -> Abandon Run question -> Esc, buy a card)
##   -> Continue -> Game board (Top HUD values + charm and Boss pill tooltips, hover a card: keyword
##   tooltip stack, tier preview, click-to-place a stall (End gong lights up), end
##   turn, drag-to-place a stall, spirits walking and being served, beast_call choice
##   overlay, guest queue overlay (Tab opens, the Arriving badge closes), debug console)
##   -> console "win" each level -> Interlude day 2 ... (boss Night Hub: no kōsatsu, the boss
##   ends the lineup) -> Run End (win)
##   -> Title -> Start -> Hero Select -> Begin with the default hero (a Hustler run, same seed)
##   -> Interlude -> Game -> End Turn until reputation runs out -> Run End (loss) -> Title -> Start
##
## The interlude is the Dawn Hub: its Continue control is the Next Night gong
## (interlude.continue_button) and its shop offerings are ShopSlots on the merchant's cloth.

const ErrorCounter = preload("res://tools/sim/error_counter.gd")
const UiRobot = preload("res://tools/ui_smoke/ui_robot.gd")
const Gong = preload("res://src/ui/hanafuda/hanafuda_gong.gd")

const START_SCENE: String = "res://src/ui/screens/start/start_screen.tscn"
const HERO_SELECT_SCENE: String = "res://src/ui/screens/hero_select/hero_select_screen.tscn"
const INTERLUDE_SCENE: String = "res://src/ui/screens/interlude/interlude_screen.tscn"
const GAME_SCENE: String = "res://scenes/game.tscn"
const RUN_END_SCENE: String = "res://src/ui/screens/run_end/run_end_screen.tscn"
const RUN_END_SPARKLES_SCRIPT: String = "res://src/ui/screens/run_end/run_end_sparkles.gd"
const DISCOVER_OVERLAY_SCRIPT: String = "res://src/ui/overlays/discover_overlay.gd"
const TIER_PREVIEW_SCRIPT: String = "res://src/ui/overlays/tier_preview_overlay.gd"

const DEFAULT_OUT_DIR: String = "res://artifacts/ui_screenshots"
const DEFAULT_SEED: int = 3
const DEFAULT_STEP_TIMEOUT: float = 30.0
## Hero Select: the expected list order and default, and the hero picked for the first run
## (the Tamer starts with beast_call, which the beast choice step plays).
const HERO_ORDER: Array[String] = ["hustler", "tamer"]
const FIRST_RUN_HERO: String = "tamer"
## Turns to wait for beast_call to be drawn before giving up (seed-dependent).
const MAX_TURNS_FOR_BEAST_CALL: int = 8
## End Turn presses allowed before the defeat run is considered hung.
const MAX_TURNS_TO_DEFEAT: int = 80
## Levels in standard_run (4 + boss); bounds the victory loop.
const MAX_LEVELS: int = 10
## End Turn presses allowed while waiting for a guest to be served.
const MAX_TURNS_FOR_SERVICE: int = 6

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
	# Screen transitions run instantly so every capture shows a settled screen (the
	# mid-transition frames come from ScreenTransitionOverlay.set_preview_progress instead).
	ScreenRouter.force_instant = true

	var scenario: Array[Array] = [
		["start screen", _step_start_screen],
		["hero selection", _step_hero_selection],
		["interlude shop", _step_interlude],
		["game board", _step_game_board],
		["play stall card", _step_play_stall],
		["end turn", _step_end_turn],
		["drag stall card", _step_drag_stall],
		["spirits walk and get served", _step_spirits_served],
		["beast choice overlay", _step_beast_choice],
		["guest queue overlay", _step_guest_queue],
		["win levels via debug console", _step_win_run],
		["run end (win)", _step_run_end_win],
		["defeat run", _step_defeat_run],
		["run end (loss)", _step_run_end_loss],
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
	ScreenRouter.force_instant = false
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
	if await _menu_shot("start_screen"):
		screens_covered.append("Start screen")


func _step_hero_selection() -> void:
	## Start -> Hero Select: heroes in data order with the first selected, click the Tamer
	## (its details update), then Begin starts a Tamer run.
	var hero_select := await _open_hero_select("Start button")
	if hero_select == null:
		return
	if not await _menu_shot("hero_select_default"):
		return
	var tamer: Button = hero_select.hero_buttons.get(FIRST_RUN_HERO)
	if not await robot.click_control(tamer, "%s hero button" % FIRST_RUN_HERO):
		return
	if hero_select.selected_hero_id != FIRST_RUN_HERO or hero_select.name_label.text != tamer.text:
		robot.fail("clicking %s selected '%s' (details: %s)" % [
			FIRST_RUN_HERO, hero_select.selected_hero_id, hero_select.name_label.text])
		return
	if not await _menu_shot("hero_select_tamer"):
		return
	screens_covered.append("Hero selection")
	await _begin_run(hero_select, FIRST_RUN_HERO)


func _open_hero_select(start_label: String) -> Node:
	## Click Start and check Hero Select lists HERO_ORDER with the first hero selected.
	var start := robot.tree.current_scene
	if not await robot.click_control(start.start_button, start_label):
		return null
	var hero_select := await robot.wait_for_scene(HERO_SELECT_SCENE, "hero select after Start")
	if hero_select == null:
		return null
	var listed: Array[String] = []
	listed.assign(hero_select.hero_buttons.keys())
	if listed != HERO_ORDER or hero_select.selected_hero_id != HERO_ORDER[0]:
		robot.fail("Hero Select lists %s with '%s' selected, expected %s with '%s'" % [
			listed, hero_select.selected_hero_id, HERO_ORDER, HERO_ORDER[0]])
		return null
	return hero_select


func _begin_run(hero_select: Node, hero_id: String) -> void:
	## Press Begin and wait for the first interlude of a hero_id run with the smoke seed.
	if not await robot.click_control(hero_select.begin_button, "Begin button"):
		return
	if await robot.wait_for_scene(INTERLUDE_SCENE, "interlude after Begin") == null:
		return
	var run: GameManager.RunState = GameManager.current_run
	if run == null or run.run_seed != run_seed or run.hero.id != hero_id:
		robot.fail("expected a %s run with seed %d, got %s" % [
			hero_id, run_seed, "none" if run == null else "%s / %d" % [run.hero.id, run.run_seed]])


func _step_interlude() -> void:
	var interlude := robot.tree.current_scene
	if interlude == null or interlude.scene_file_path != INTERLUDE_SCENE:
		robot.fail("expected the interlude after Hero Select")
		return
	if not await _menu_shot("interlude_shop_day1"):
		return
	screens_covered.append("Interlude shop")

	# Next Night gong: blank face, "Next Night" tag on hover.
	robot.move_mouse(interlude.continue_button.get_global_rect().get_center())
	if not await robot.wait_until(func() -> bool: return interlude.continue_button.hover > 0.99, "Next Night gong hover"):
		return
	if not await _menu_shot("interlude_gong_hover", false):
		return
	robot.park_mouse()

	# Deck view: the deck-stack icon opens Tall Hanafuda cards; Remove Card lives there.
	if not await robot.click_control(interlude.deck_stack, "deck icon"):
		return
	var deck_view: HubDeckView = interlude.deck_view
	if not await robot.wait_until(func() -> bool: return deck_view.visible, "deck view"):
		return
	if deck_view.get_card_views().size() != GameManager.current_run.deck.size():
		robot.fail("deck view shows %d cards, the deck has %d" % [deck_view.get_card_views().size(),
				GameManager.current_run.deck.size()])
		return
	if not await _menu_shot("interlude_deck_view"):
		return
	if not deck_view.remove_card_button.disabled:
		if not await robot.click_control(deck_view.remove_card_button, "Remove Card button"):
			return
		if not await robot.wait_until(func() -> bool: return deck_view.is_choosing_removal(), "choosing a card to remove"):
			return
		if not await _menu_shot("interlude_deck_remove_card"):
			return
		if not await robot.click_control(deck_view.cancel_remove_button, "Cancel remove button"):
			return
	if not await robot.click_control(deck_view.close_button, "Close deck button"):
		return

	# Upcoming guests: the Night's bag as a 3D lineup; click a guest to zoom in, Right slides
	# along the row, Esc zooms out, Esc again closes the view (never the pause menu).
	if not await _check_guest_lineup(interlude):
		return
	# The kōsatsu notice announces the act's boss before its Night; clicking it opens the
	# guest info panel as a modal.
	if not await _check_kosatsu(interlude):
		return

	# The corner gear opens the pause menu; Abandon Run asks first and Esc backs out.
	if not await _check_menu_gear(interlude.menu_button, "hub"):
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
	await _menu_shot("interlude_after_purchase")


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
	if not _check_gong(game, Gong.State.PLAYABLE, "turn start"):
		return
	if not await _check_top_hud(game):
		return

	# Hover a card: it lifts out of the fan with its stacked keyword tooltip.
	var hover_card := _first_hand_card(game, func(c: CardInstance) -> bool: return c.definition is StallDefinition)
	if hover_card == null:
		robot.fail("no stall card in the opening hand (seed %d)" % run_seed)
		return
	var hand: CardHandDisplay = game.hand_display
	robot.move_mouse(hand.get_card_viewport_rect(hover_card).get_center())
	if not await robot.wait_until(func() -> bool: return hand.get_hovered_card() == hover_card \
			and not hand.get_tooltip_rows().is_empty(), "hover tooltip for %s" % hover_card.definition.id):
		return
	var header: String = (hand.get_tooltip_rows()[0] as Array)[0]
	if header not in ["Product Stall", "Service Stall"]:
		robot.fail("stall tooltip starts with '%s', expected Product Stall / Service Stall" % header)
		return
	if not await robot.screenshot("game_card_hover_tooltip", false):
		return
	screens_covered.append("Card hover tooltip stack")

	# Right-click a stall card in hand: tier preview overlay.
	var stall_card := _first_hand_card(game, func(c: CardInstance) -> bool: return c.definition is StallDefinition)
	if stall_card == null:
		robot.fail("no stall card in the opening hand (seed %d)" % run_seed)
		return
	if not await robot.click_control(game.hand_display.get_card_click_target(stall_card), "stall card (right-click)",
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
	if not await robot.click_control(game.hand_display.get_card_click_target(card), "stall card %s" % card.definition.id):
		return
	if game.selected_card != card or not game.is_placing_card():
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
	if not _check_gong(game, Gong.State.DONE, "after the turn's only play"):
		return
	await robot.screenshot("game_after_stall_played")


func _check_gong(game: Node, expected: Gong.State, when: String) -> bool:
	## The End gong reads the turn state with no text: calm bronze while a card can still be
	## played, lantern-gold once nothing is left to play.
	var state: int = game.hand_display.get_gong_state()
	if state != expected:
		robot.fail("End gong is %s at %s, expected %s" % [Gong.State.keys()[state], when, Gong.State.keys()[expected]])
		return false
	return true


func _check_top_hud(game: Node) -> bool:
	## The floating Top HUD shows the live numbers and a Hanafuda tooltip on hover.
	var hud: Node = game.top_hud
	var checks := {
		"Reputation": [hud.get_reputation_control().value, GameManager.reputation],
		"Jade": [hud.get_jade_control().value, GameManager.tokens],
		"Arriving": [hud.get_arriving_control().value, BoardSystem.guest_queue.size()],
		"Night": [hud.get_dial().get_night_number(), RunProgression.get_night_number(GameManager.current_run)],
	}
	# The time-of-day dial: its pointer from the night progress, its caption the Midnight countdown.
	var progress: NightProgress = TurnSystem.get_night_progress()
	var until := progress.guests_until_midnight()
	checks["Dial phase"] = [hud.get_dial().get_phase() == TimeOfDayDial.Phase.DUSK, not progress.is_midnight()]
	checks["Dial caption"] = [hud.get_dial().caption_text,
			"Midnight" if progress.is_midnight() else "%d to Midnight" % until]
	for what: String in checks:
		var pair: Array = checks[what]
		if pair[0] != pair[1]:
			robot.fail("Top HUD %s shows %s, expected %s" % [what, pair[0], pair[1]])
			return false
	robot.move_mouse(hud.get_reputation_control().get_global_rect().get_center())
	if not await robot.wait_until(func() -> bool: return not hud.get_tooltip_rows().is_empty() \
			and hud.get_tooltip_rows()[0][0] == "Reputation", "Reputation charm tooltip"):
		return false
	robot.move_mouse(hud.get_dial().get_global_rect().get_center())
	if not await robot.wait_until(func() -> bool: return not hud.get_tooltip_rows().is_empty() \
			and hud.get_tooltip_rows()[0][0].begins_with("Night "), "time-of-day dial tooltip"):
		return false
	if not await _check_boss_pill(hud.get_boss_badge(), func() -> Array: return hud.get_tooltip_rows(), "Top HUD"):
		return false
	if not await robot.screenshot("game_boss_tooltip", false):
		return false
	screens_covered.append("Boss preview (HUD)")
	robot.park_mouse()
	if not await robot.wait_until(func() -> bool: return hud.get_tooltip_rows().is_empty(), "HUD tooltip to hide"):
		return false
	return await _check_menu_gear(hud.get_menu_button(), "night")


func _check_guest_lineup(interlude: Node) -> bool:
	## Opens the Guests view from the top bar, checks the lineup's entries and strips against
	## the Night's bag, zooms in on a guest by clicking it (info panel up), slides Right, then
	## Esc zooms out and Esc closes the view without opening the pause menu.
	if not await robot.click_control(interlude.view_guests_button, "View Guests button"):
		return false
	var guest_view: HubGuestView = interlude.guest_view
	if not await robot.wait_until(func() -> bool: return guest_view.visible, "guests view"):
		return false
	var lineup: GuestLineupView = guest_view.lineup
	var entries := lineup.get_entries()
	var night: int = interlude.get_next_night()
	var boss_night := RunProgression.get_act_boss_night(GameManager.current_run)
	var preview := RunProgression.get_guest_preview(GameManager.current_run)
	var expected := GuestLineupData.for_night(preview, RunProgression.get_act_boss(GameManager.current_run), night,
			boss_night)
	if entries.is_empty() or entries.size() != expected.size() \
			or GuestLineupData.total_count(entries) != GuestLineupData.total_count(expected):
		robot.fail("the guest lineup shows %d entries, the Night's bag groups into %d" % [entries.size(),
				expected.size()])
		return false
	for i in entries.size():
		var strip := lineup.get_strip(i)
		if strip == null or not strip.visible or (entries[i].count > 1) == strip.get_count_text().is_empty():
			robot.fail("lineup strip %d does not match %s" % [i, entries[i]])
			return false
	lineup.settle()
	if not await _menu_shot("interlude_guest_lineup"):
		return false
	screens_covered.append("Guest lineup (Hub)")
	var pick := entries.size() / 2
	await robot.click_at(lineup.get_guest_global_rect(pick).get_center())
	if not await robot.wait_until(func() -> bool: return lineup.is_zoomed() and lineup.get_selected() == pick \
			and lineup.info_panel.visible, "zoom on guest %d" % pick):
		return false
	if lineup.info_panel.get_name_text() != entries[pick].get_display_name():
		robot.fail("the info panel shows '%s', expected %s" % [lineup.info_panel.get_name_text(),
				entries[pick].get_display_name()])
		return false
	await robot.seconds(0.5)
	lineup.settle()
	if not await _menu_shot("interlude_guest_lineup_zoom", false):
		return false
	screens_covered.append("Guest lineup zoom + info panel")
	await robot.press_key(KEY_RIGHT)
	var next := GuestLineupData.step_index(pick, 1, entries.size())
	if not await robot.wait_until(func() -> bool: return lineup.get_selected() == next, "Right to the next guest"):
		return false
	var gate: PauseGate = ScreenRouter.pause_gate
	await robot.press_key(KEY_ESCAPE)
	if not await robot.wait_until(func() -> bool: return not lineup.is_zoomed() and guest_view.visible \
			and not gate.is_open(), "Esc to zoom out (view stays open)"):
		return false
	await robot.press_key(KEY_ESCAPE)
	return await robot.wait_until(func() -> bool: return not guest_view.visible and not gate.is_open(),
			"Esc to close the guests view (no pause menu)")


func _check_kosatsu(interlude: Node) -> bool:
	## Before the boss's Night the Hub posts its kōsatsu notice; clicking it opens the guest
	## info panel for the boss, closed with its × button.
	var board: KosatsuBoard = interlude.boss_notice
	var boss := RunProgression.get_act_boss(GameManager.current_run)
	var boss_night := RunProgression.get_act_boss_night(GameManager.current_run)
	var posted := BossNotice.is_shown(boss, interlude.get_next_night(), boss_night)
	if board.is_posted() != posted:
		robot.fail("the kōsatsu is %s, expected %s" % ["posted" if board.is_posted() else "hidden",
				"posted" if posted else "hidden"])
		return false
	if not posted:
		return true
	if board.get_notice_text() != BossNotice.notice_text(boss, boss_night):
		robot.fail("the kōsatsu reads '%s'" % board.get_notice_text())
		return false
	if not await robot.click_control(board, "kōsatsu notice"):
		return false
	var modal: GuestInfoModal = interlude.guest_info
	if not await robot.wait_until(func() -> bool: return modal.visible \
			and modal.panel.get_name_text() == boss.get_display_name(), "boss info from the kōsatsu"):
		return false
	if not await _menu_shot("interlude_kosatsu_boss_info"):
		return false
	screens_covered.append("Boss notice (Hub kōsatsu)")
	if not await robot.click_control(modal.panel.close_button, "boss info close button"):
		return false
	return await robot.wait_until(func() -> bool: return not modal.visible, "boss info to close")


func _check_boss_night_hub(interlude: Node) -> bool:
	## On the boss's Night the kōsatsu is gone and the Guests lineup ends with the boss.
	var boss := RunProgression.get_act_boss(GameManager.current_run)
	if interlude.boss_notice.is_posted():
		robot.fail("the kōsatsu is still posted on the boss Night")
		return false
	if not await robot.click_control(interlude.view_guests_button, "View Guests button (boss Night)"):
		return false
	var guest_view: HubGuestView = interlude.guest_view
	if not await robot.wait_until(func() -> bool: return guest_view.visible, "guests view (boss Night)"):
		return false
	var entries := guest_view.lineup.get_entries()
	if entries.is_empty() or not entries.back().is_boss or entries.back().guest != boss:
		robot.fail("the boss Night lineup does not end with the act boss")
		return false
	guest_view.lineup.settle()
	if not await _menu_shot("interlude_boss_night_lineup"):
		return false
	screens_covered.append("Boss in the lineup (boss Night)")
	if not await robot.click_control(guest_view.close_button, "Close guests button (boss Night)"):
		return false
	return await robot.wait_until(func() -> bool: return not guest_view.visible, "guests view to close")


func _check_menu_gear(gear: Control, where: String) -> bool:
	## Click the corner gear: the pause menu opens; Abandon Run shows its question, Esc
	## cancels the question (the menu stays), Esc again closes the menu.
	var gate: PauseGate = ScreenRouter.pause_gate
	if not await robot.click_control(gear, "%s menu gear" % where):
		return false
	if not await robot.wait_until(func() -> bool: return gate.is_open(), "%s pause menu" % where):
		return false
	if not await robot.screenshot("%s_pause_menu" % where):
		return false
	var overlay: PauseOverlay = gate.pause_overlay
	if not await robot.click_control(overlay.abandon_button, "Abandon Run button"):
		return false
	if not await robot.wait_until(func() -> bool: return gate.is_open() and overlay.is_abandon_confirm_open(),
			"Abandon Run confirmation"):
		return false
	if not await robot.screenshot("%s_abandon_confirm" % where):
		return false
	await robot.press_key(KEY_ESCAPE)
	if not await robot.wait_until(func() -> bool: return gate.is_open() and not overlay.is_abandon_confirm_open(),
			"Esc to cancel the confirmation"):
		return false
	await robot.press_key(KEY_ESCAPE)
	return await robot.wait_until(func() -> bool: return not gate.is_open(), "Esc to close the pause menu")


func _check_boss_pill(pill: Control, tooltip_rows: Callable, where: String) -> bool:
	## The pill shows the run's pre-rolled act boss; hovering it shows that boss's tooltip.
	var boss := RunProgression.get_act_boss(GameManager.current_run)
	if boss == null:
		robot.fail("the run has no pre-rolled act boss")
		return false
	if pill == null or not pill.is_visible_in_tree() or pill.get_boss() != boss:
		robot.fail("%s Boss pill does not show %s" % [where, boss.id])
		return false
	robot.move_mouse(pill.get_global_rect().get_center())
	return await robot.wait_until(func() -> bool:
		var rows: Array = tooltip_rows.call()
		return not rows.is_empty() and (rows[0][0] as String).begins_with(boss.get_display_name()),
		"%s Boss pill tooltip" % where)


func _check_hand_blocks_board_clicks(game: Node, selected: CardInstance) -> bool:
	## The hand overlaps the bottom row of stall slots. Clicking a hand card
	## there must not also place the selected card on the slot underneath.
	var session: GameSession = game.session
	var board_view: BoardView = game.board_view
	var hand: CardHandDisplay = game.hand_display
	for other in session.get_hand():
		var card_rect := hand.get_card_viewport_rect(other)
		if other == selected or not card_rect.has_area():
			continue
		for slot in BoardSystem.board.get_valid_stall_positions():
			if not session.is_valid_target(selected, slot):
				continue
			var slot_rect := board_view.get_tile_viewport_rect(slot)
			var overlap := card_rect.intersection(slot_rect)
			if overlap.has_area():
				await robot.click_at(overlap.get_center())
				if BoardSystem.get_stall_at(slot) != null:
					robot.fail("clicking hand card %s also placed %s on the board slot %s under it" % [
						other.definition.id, selected.definition.id, slot])
					return false
				# The click selected the other card (or nothing); reselect ours.
				if game.selected_card != selected:
					await robot.click_control(game.hand_display.get_card_click_target(selected), "reselect stall card")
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


func _step_drag_stall() -> void:
	## Drag a stall card out of the hand onto an empty slot: the slot lights up
	## under the card while it is held, and releasing places the stall.
	var game := robot.tree.current_scene
	var session: GameSession = game.session
	var action := _first_action(session, func(a: Dictionary) -> bool:
		return a.card.definition is StallDefinition and a.target is Vector2i \
				and BoardSystem.get_stall_at(a.target) == null)
	if action.is_empty():
		robot.log_step("no stall card for an empty slot on turn %d; skipping drag" % TurnSystem.current_turn)
		return
	var card: CardInstance = action.card
	var hand: CardHandDisplay = game.hand_display
	var from := hand.get_card_viewport_rect(card).get_center()
	var to := _tile_screen_pos(game, action.target)
	await robot.drag(from, to, 14, false)
	if not hand.is_dragging() or game.selected_card != card or not game.is_placing_card():
		robot.fail("dragging %s did not start a placement drag" % card.definition.id)
		await robot.release_left(to)
		return
	if game.board_view.pick_target(to) != action.target:
		robot.fail("drag target under %s is %s, expected %s" % [to, game.board_view.pick_target(to), action.target])
		await robot.release_left(to)
		return
	if not await robot.screenshot("game_drag_to_place", false):
		await robot.release_left(to)
		return
	await robot.release_left(to)
	if not await robot.wait_until(func() -> bool: return BoardSystem.get_stall_at(action.target) != null \
			and session.can_act(), "dragged stall %s placed at %s" % [card.definition.id, action.target]):
		return
	await robot.screenshot("game_after_drag_place")
	screens_covered.append("Drag-to-place")


func _step_spirits_served() -> void:
	## Open product stalls (instant service) and end turns until a spirit has
	## been served, capturing the street mid-turn (spirits walking) and once a
	## turn with a service settles.
	var served := {"count": 0}
	var on_served := func(_guest: Variant, _stall: Variant, _need_type: Variant) -> void: served["count"] += 1
	EventBus.guest_served.connect(on_served)
	var walking_shot := false
	for i in MAX_TURNS_FOR_SERVICE:
		var game := robot.tree.current_scene
		if not await _play_product_stall(game):
			break
		var turn := TurnSystem.current_turn
		if not await robot.click_control(game.end_turn_button, "End Turn button (turn %d)" % turn):
			break
		if not walking_shot and not BoardSystem.active_guests.is_empty():
			await robot.seconds(0.3)
			walking_shot = await robot.screenshot("game_spirits_walking")
			if not walking_shot:
				break
		if await _wait_for_player_turn("turn %d" % (turn + 1)) == null:
			break
		if served["count"] > 0:
			await robot.screenshot("game_spirits_served")
			break
	EventBus.guest_served.disconnect(on_served)
	if robot.ok() and served["count"] == 0:
		robot.fail("no guest was served within %d turns (seed %d)" % [MAX_TURNS_FOR_SERVICE, run_seed])
	elif robot.ok():
		screens_covered.append("Spirits walking & served")


func _play_product_stall(game: Node) -> bool:
	## Click-place a product stall on an empty slot if one is playable (false
	## only on failure).
	var session: GameSession = game.session
	var action := _first_action(session, func(a: Dictionary) -> bool:
		var def := a.card.definition as StallDefinition
		return def != null and def.operation_model == "product" and a.target is Vector2i \
				and BoardSystem.get_stall_at(a.target) == null)
	if action.is_empty():
		return true
	var card: CardInstance = action.card
	var target := game.hand_display.get_card_click_target(card) as Control
	if not await robot.click_control(target, "product stall %s" % card.definition.id):
		return false
	await robot.click_at(_tile_screen_pos(game, action.target))
	return await robot.wait_until(func() -> bool: return BoardSystem.get_stall_at(action.target) != null \
			and session.can_act(), "product stall %s placed at %s" % [card.definition.id, action.target])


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
	if not await robot.click_control(game.hand_display.get_card_click_target(action.card), "beast_call card"):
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
	# The Top HUD's Arriving badge toggles the same overlay.
	if not await robot.click_control(game.top_hud.get_arriving_control(), "Arriving badge"):
		return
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
		var next := await _wait_for_any_scene([INTERLUDE_SCENE, RUN_END_SCENE], "level %d result" % (level + 1))
		if next == null:
			return
		if next.scene_file_path == RUN_END_SCENE:
			return
		if level == 0 and not await _menu_shot("interlude_shop_day2"):
			return
		if next.get_next_night() == RunProgression.get_act_boss_night(GameManager.current_run) \
				and not await _check_boss_night_hub(next):
			return
		if not await robot.click_control(next.continue_button, "Continue button"):
			return
		if await _wait_for_player_turn("level %d board" % (level + 2)) == null:
			return
	robot.fail("no Run End screen after %d levels" % MAX_LEVELS)


func _step_run_end_win() -> void:
	var run_end := await robot.wait_for_scene(RUN_END_SCENE, "run end screen (win)")
	if run_end == null:
		return
	if not run_end.is_win() or LevelFlowManager.run_stats.nights_survived < 1:
		robot.fail("expected a winning Run End, got outcome '%s' (%s)" % [
			run_end.outcome, LevelFlowManager.run_stats.to_dict()])
		return
	if not await _menu_shot("run_end_win"):
		return
	screens_covered.append("Run End (win)")
	if not await robot.click_control(run_end.title_button, "Title button (run end win)"):
		return
	await robot.wait_for_scene(START_SCENE, "start screen after the winning Run End")


func _step_defeat_run() -> void:
	## New run (same seed) with the default hero straight from Start (a Hustler run), then
	## never play a card: press End Turn on every board and Continue on every interlude until
	## reputation runs out.
	var hero_select := await _open_hero_select("Start button (second run)")
	if hero_select == null:
		return
	await _begin_run(hero_select, HERO_ORDER[0])
	if not robot.ok():
		return
	var skip_toggled := false
	for i in MAX_TURNS_TO_DEFEAT:
		var scene := await _wait_for_any_scene([INTERLUDE_SCENE, GAME_SCENE, RUN_END_SCENE],
				"next screen of the defeat run")
		if scene == null:
			return
		match scene.scene_file_path:
			RUN_END_SCENE:
				if scene.is_win():
					robot.fail("defeat run reached a winning Run End without playing a card")
				AnimationCoordinator.skip_animations = false
				return
			INTERLUDE_SCENE:
				if not await robot.click_control(scene.continue_button, "Continue button (defeat run)"):
					return
				await _wait_for_player_turn("board (defeat run)")
			GAME_SCENE:
				if not await _end_turn_in_defeat_run(scene, skip_toggled):
					return
				skip_toggled = true
	robot.fail("no Run End screen after %d End Turn/Continue presses" % MAX_TURNS_TO_DEFEAT)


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


func _step_run_end_loss() -> void:
	var run_end := await robot.wait_for_scene(RUN_END_SCENE, "run end screen (loss)")
	if run_end == null:
		return
	if run_end.is_win() or run_end.outcome != RunStats.OUTCOME_LOSS:
		robot.fail("expected a lost Run End, got outcome '%s'" % run_end.outcome)
		return
	if not await _menu_shot("run_end_loss"):
		return
	screens_covered.append("Run End (loss)")
	if not await robot.click_control(run_end.title_button, "Title button (run end loss)"):
		return
	await robot.wait_for_scene(START_SCENE, "start screen after the lost Run End")


# =============================================================================
# Helpers
# =============================================================================

func _menu_shot(shot_name: String, park: bool = true) -> bool:
	## Screenshot a menu screen (Title, Hero Select, Hub, Run End) with its animation clocks
	## frozen (backdrop lantern flicker, the Hub gong's breathing, the guest lineup's idle bob, the
	## Run End fireworks), so
	## these captures stay reproducible for a seed.
	var scene := robot.tree.current_scene
	if scene:
		for node in scene.find_children("*", "", true, false):
			if node is PaintedStreetBackdrop:
				(node as PaintedStreetBackdrop).animate = false
				(node as PaintedStreetBackdrop).set_clock(0.0)
			elif node is GuestLineupStage:
				(node as GuestLineupStage).animate = false
				(node as GuestLineupStage).set_clock(0.0)
			elif node.get_script() == Gong:
				node.snap()
				node.set_clock(0.0)
				node.set_process(false)
			elif node.get_script() != null and (node.get_script() as Script).resource_path == RUN_END_SPARKLES_SCRIPT:
				node.animate = false
				node.set_clock(1.2)
	return await robot.screenshot(shot_name, park)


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
		if predicate.call(card) and game.hand_display.get_card_click_target(card) != null:
			return card
	return null


func _first_action(session: GameSession, predicate: Callable) -> Dictionary:
	for action in session.get_legal_actions():
		if predicate.call(action):
			return action
	return {}


func _tile_screen_pos(game: Node, tile: Vector2i) -> Vector2:
	var board_view: BoardView = game.board_view
	return board_view.get_tile_viewport_position(tile)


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

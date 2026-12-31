extends GutTest

## The screen flow end to end on the real autoloads (LevelFlowManager, ScreenRouter) with
## instant transitions: Title -> Hero Select -> Hub -> Night -> Hub -> ... -> Run End (win),
## a Night lost to Run End (loss), and Abandon Run from the pause menu. Also the Hub's Hero
## Station slot, a custom backdrop provider reaching every menu screen, and the Run End
## screen's two moods from RunStats data.

const TITLE_SCENE: String = "res://src/ui/screens/start/start_screen.tscn"
const HERO_SCENE: String = "res://src/ui/screens/hero_select/hero_select_screen.tscn"
const HUB_SCENE: String = "res://src/ui/screens/interlude/interlude_screen.tscn"
const NIGHT_SCENE: String = "res://scenes/game.tscn"
const RUN_END_SCENE: String = "res://src/ui/screens/run_end/run_end_screen.tscn"
const FLOW_SCENES: Array[String] = [TITLE_SCENE, HERO_SCENE, HUB_SCENE, NIGHT_SCENE, RUN_END_SCENE]
const MAX_FRAMES: int = 900
## Nights in standard_run, plus slack (bounds the win loop).
const MAX_NIGHTS: int = 10

var _seed_before: Variant


func before_each() -> void:
	_seed_before = LevelFlowManager.default_run_seed
	LevelFlowManager.default_run_seed = 11
	ScreenRouter.force_instant = true
	ScreenRouter.pause_gate.pause_tree = false
	AnimationCoordinator.skip_animations = true


func after_each() -> void:
	ScreenRouter.pause_gate.close()
	ScreenRouter.pause_gate.pause_tree = true
	ScreenRouter.force_instant = false
	ScreenRouter.clear_backdrop_provider()
	LevelFlowManager.default_run_seed = _seed_before
	AnimationCoordinator.skip_animations = false
	HeroStationSlot.unregister_station(&"tamer")
	var scene := get_tree().current_scene
	if scene and scene.scene_file_path in FLOW_SCENES:
		get_tree().current_scene = null
		scene.queue_free()
	await wait_physics_frames(2)


# =============================================================================
# Full flow
# =============================================================================

func test_title_to_hero_select_to_nights_to_run_end_win() -> void:
	LevelFlowManager.show_start_screen()
	var title: Control = await _await_scene(TITLE_SCENE)
	assert_eq(ScreenRouter.current_screen, &"title")
	assert_true(title.backdrop.show_archway, "the title sits under the entrance archway")
	assert_eq(title.backdrop.archway_title, "Tofu")
	title.settings_button.pressed.emit()
	assert_true(title.is_settings_open(), "Settings opens over the title")
	title.settings_overlay.close()
	assert_false(title.is_settings_open())

	title.start_button.pressed.emit()
	var hero: Control = await _await_scene(HERO_SCENE)
	assert_eq(ScreenRouter.current_screen, &"hero_select")
	hero.select_hero("tamer")
	hero.begin_button.pressed.emit()
	var hub: Control = await _await_scene(HUB_SCENE)
	assert_eq(ScreenRouter.current_screen, &"hub")
	assert_eq(GameManager.current_run.hero.id, "tamer")
	assert_eq(hub.backdrop.get_mood(), ScreenBackdropProvider.MOOD_DAWN)

	var nights := 0
	while nights < MAX_NIGHTS:
		hub.continue_button.pressed.emit()
		var game: Node = await _await_night()
		if game == null:
			return
		nights += 1
		assert_eq(ScreenRouter.current_screen, &"night")
		assert_eq(LevelFlowManager.run_stats.nights_reached, RunProgression.get_night_number(GameManager.current_run))
		game.debug_console._on_command_submitted("win")
		var next: Node = await _await_any([HUB_SCENE, RUN_END_SCENE])
		if next == null:
			return
		if next.scene_file_path == RUN_END_SCENE:
			break
		assert_ne(next, hub, "a fresh Hub after each Night")
		hub = next
		assert_eq(LevelFlowManager.run_stats.nights_survived, nights)

	var run_end: Control = get_tree().current_scene
	assert_eq(ScreenRouter.current_screen, &"run_end")
	assert_true(run_end.is_win())
	assert_eq(run_end.backdrop.get_mood(), ScreenBackdropProvider.MOOD_RUN_END_WIN)
	assert_not_null(run_end.sparkles, "a win sets off the fireworks")
	assert_eq(run_end.header_label.text, "Dawn Breaks")
	assert_eq(run_end.value_labels["UI_RUN_END_NIGHTS_HOSTED"].text, str(nights))
	assert_gt(run_end.deck_flow.get_child_count(), 0, "the final deck is listed")
	run_end.title_button.pressed.emit()
	await _await_scene(TITLE_SCENE)
	assert_eq(ScreenRouter.current_screen, &"title")


func test_a_lost_night_reaches_run_end_loss_and_new_run_opens_hero_select() -> void:
	var game: Node = await _start_run_and_enter_night("hustler")
	if game == null:
		return
	GameManager.change_reputation(-GameManager.reputation)
	var run_end: Control = await _await_scene(RUN_END_SCENE)
	if run_end == null:
		return
	assert_eq(run_end.outcome, RunStats.OUTCOME_LOSS)
	assert_false(run_end.is_win())
	assert_eq(run_end.header_label.text, "Night Falls")
	assert_eq(run_end.backdrop.get_mood(), ScreenBackdropProvider.MOOD_RUN_END_LOSS)
	assert_null(run_end.sparkles)
	run_end.new_run_button.pressed.emit()
	await _await_scene(HERO_SCENE)
	assert_eq(ScreenRouter.current_screen, &"hero_select")


func test_abandon_run_from_the_pause_menu() -> void:
	var game: Node = await _start_run_and_enter_night("tamer")
	if game == null:
		return
	var gate: PauseGate = ScreenRouter.pause_gate
	assert_true(gate.can_open(), "Esc may pause a Night")
	gate.open()
	gate.pause_overlay.abandon_button.pressed.emit()
	assert_false(gate.is_open(), "the menu closes before the run ends")
	var run_end: Control = await _await_scene(RUN_END_SCENE)
	if run_end == null:
		return
	assert_eq(LevelFlowManager.run_stats.outcome, RunStats.OUTCOME_ABANDONED)
	assert_eq(run_end.header_label.text, "Run Abandoned")
	assert_eq(run_end.backdrop.get_mood(), ScreenBackdropProvider.MOOD_RUN_END_LOSS)


func test_hub_menu_button_opens_the_pause_menu() -> void:
	LevelFlowManager.start_new_run("tamer")
	var hub: Control = await _await_scene(HUB_SCENE)
	hub.pause_button.pressed.emit()
	assert_true(ScreenRouter.pause_gate.is_open())


# =============================================================================
# Hub pieces
# =============================================================================

func test_hero_station_slot_mounts_and_clears() -> void:
	var slot := HeroStationSlot.new()
	slot.size = Vector2(216, 276)
	add_child_autofree(slot)
	watch_signals(slot)
	assert_true(slot.is_empty())
	assert_true(slot.empty_label.visible, "an empty alcove shows its muted label")
	assert_eq(slot.empty_label.text, "Hero Station")
	assert_null(slot.mount_station(&"tamer"), "no station registered: stays empty")

	var station := slot.mount_station(&"tamer", _station_scene())
	assert_not_null(station)
	assert_eq(station.hero_id, &"tamer")
	assert_eq(slot.get_station(), station)
	assert_false(slot.empty_label.visible)
	assert_signal_emitted_with_parameters(slot, "station_mounted", [&"tamer"])

	slot.clear_station()
	assert_true(slot.is_empty())
	assert_true(slot.empty_label.visible)
	assert_signal_emitted(slot, "station_cleared")


func test_registered_station_mounts_in_the_hub() -> void:
	HeroStationSlot.register_station(&"tamer", _station_scene())
	assert_not_null(HeroStationSlot.get_registered_station(&"tamer"))
	var hub := _make_hub("tamer")
	assert_false(hub.hero_station.is_empty(), "the Hub mounts the hero's registered station")
	assert_eq(hub.hero_station.get_station().hero_id, &"tamer")
	HeroStationSlot.unregister_station(&"tamer")
	var plain := _make_hub("tamer")
	assert_true(plain.hero_station.is_empty())


func test_hub_lays_out_offerings_as_hanafuda_cards() -> void:
	var hub := _make_hub("tamer")
	assert_eq(hub.title_label.text, "Dawn")
	assert_eq(hub.night_stamp.night, RunProgression.get_night_number(GameManager.current_run))
	assert_eq(hub.jade_charm.value, GameManager.tokens)
	assert_eq(hub.continue_button.face_text, "Next Night")
	assert_true(hub.remove_card_button.text.begins_with("Remove Card"))
	var cards := 0
	for slot: ShopSlot in hub._shop_panel.get_slots():
		if slot.get_card():
			cards += 1
			assert_eq(slot.get_node("CardHolder/Card").card["name"], slot.get_card().definition.get_display_name())
	assert_gt(cards, 0, "the stall offerings are face-up Tall Hanafuda cards")
	var first: ShopSlot = hub._shop_panel.get_slots()[0]
	first.mouse_entered.emit()
	assert_false(hub.get_card_tooltip_rows().is_empty(), "hovering an offering shows its keyword stack")
	first.mouse_exited.emit()
	assert_true(hub.get_card_tooltip_rows().is_empty())


func test_custom_backdrop_provider_reaches_every_menu_screen() -> void:
	ScreenRouter.register_backdrop_provider(func() -> ScreenBackdropProvider:
		var backdrop := PaintedStreetBackdrop.new()
		backdrop.set_meta(&"custom_provider", true)
		return backdrop)
	var expected := {TITLE_SCENE: &"dusk", HERO_SCENE: &"dusk", RUN_END_SCENE: &"run_end_loss"}
	for path: String in expected:
		var screen: Control = (load(path) as PackedScene).instantiate()
		if path == RUN_END_SCENE:
			screen.stats = _stats(RunStats.OUTCOME_LOSS)
		add_child_autofree(screen)
		assert_true(screen.backdrop.has_meta(&"custom_provider"), "%s uses the registered provider" % path)
		assert_eq(screen.backdrop.get_mood(), expected[path])
	var hub := _make_hub("hustler")
	assert_true(hub.backdrop.has_meta(&"custom_provider"))
	assert_eq(hub.backdrop.get_mood(), &"dawn")


# =============================================================================
# Run End moods
# =============================================================================

func test_run_end_win_mood_shows_the_run_summary() -> void:
	var deck: Array[CardInstance] = []
	for id: String in ["barley_tea", "barley_tea", "barley_tea", "stone_stacking", "stone_stacking"]:
		deck.append(CardInstance.new(ContentRegistry.get_card_definition(id)))
	var removed := CardInstance.new(ContentRegistry.get_card_definition("barley_tea"))
	removed.location = CardInstance.Location.REMOVED
	deck.append(removed)
	var screen := _make_run_end(_stats(RunStats.OUTCOME_WIN), deck)
	assert_true(screen.is_win())
	assert_eq(screen.header_label.text, "Dawn Breaks")
	assert_eq(screen.backdrop.get_mood(), ScreenBackdropProvider.MOOD_RUN_END_WIN)
	assert_not_null(screen.sparkles)
	var expected := {
		"UI_RUN_END_NIGHTS_REACHED": "5", "UI_RUN_END_NIGHTS_HOSTED": "5", "UI_RUN_END_JADE_EARNED": "37",
		"UI_RUN_END_ASCENDED": "21", "UI_RUN_END_DRIFTED_BACK": "2", "UI_RUN_END_BEST_STALL": "Barley Tea · 12 served",
	}
	for key: String in expected:
		assert_eq(screen.value_labels[key].text, expected[key], key)
	assert_eq(screen.deck_title_label.text, "Final Deck (5 cards)", "removed cards are not in the final deck")
	assert_eq(screen.deck_flow.get_child_count(), 2, "one chip per card")
	var chip_text: String = (screen.deck_flow.get_child(0).find_children("*", "Label", true, false)[0] as Label).text
	assert_eq(chip_text, "Barley Tea ×3")


func test_run_end_loss_and_abandoned_moods() -> void:
	var stats := _stats(RunStats.OUTCOME_LOSS)
	stats.best_stall_id = ""
	stats.best_stall_serves = 0
	var loss := _make_run_end(stats, [])
	assert_false(loss.is_win())
	assert_eq(loss.header_label.text, "Night Falls")
	assert_eq(loss.backdrop.get_mood(), ScreenBackdropProvider.MOOD_RUN_END_LOSS)
	assert_null(loss.sparkles, "no fireworks on a loss")
	assert_eq(loss.value_labels["UI_RUN_END_BEST_STALL"].text, "—")
	assert_eq(loss.deck_title_label.text, "Final Deck (0 cards)")
	var abandoned := _make_run_end(_stats(RunStats.OUTCOME_ABANDONED), [])
	assert_eq(abandoned.header_label.text, "Run Abandoned")
	assert_eq(abandoned.backdrop.get_mood(), ScreenBackdropProvider.MOOD_RUN_END_LOSS)


# =============================================================================
# Helpers
# =============================================================================

func _start_run_and_enter_night(hero_id: String) -> Node:
	LevelFlowManager.start_new_run(hero_id)
	var hub: Control = await _await_scene(HUB_SCENE)
	if hub == null:
		return null
	hub.continue_button.pressed.emit()
	return await _await_night()


func _await_scene(path: String) -> Node:
	return await _await_any([path])


func _await_any(paths: Array[String]) -> Node:
	for i in MAX_FRAMES:
		var scene := get_tree().current_scene
		if scene and scene.scene_file_path in paths and scene.is_node_ready() and not ScreenRouter.is_transitioning():
			return scene
		await get_tree().process_frame
	fail_test("never reached %s (current: %s)" % [paths, get_tree().current_scene])
	return null


## The Night's game scene once its session waits for the player.
func _await_night() -> Node:
	var game: Node = await _await_scene(NIGHT_SCENE)
	if game == null:
		return null
	for i in MAX_FRAMES:
		if game.session and game.session.can_act():
			return game
		await get_tree().process_frame
	fail_test("the Night never reached the player's turn")
	return null


func _make_hub(hero_id: String) -> Control:
	RunProgression.start_run(hero_id, "standard_run", 5)
	var run: GameManager.RunState = GameManager.current_run
	var hub: Control = (load(HUB_SCENE) as PackedScene).instantiate()
	hub.setup(run.get_current_level_id(), RunProgression.get_guest_preview(run), run.deck, run.hero.id)
	hub.set_boss_preview(RunProgression.get_act_boss(run), RunProgression.get_act_boss_night(run))
	add_child_autofree(hub)
	return hub


func _make_run_end(stats: RunStats, deck: Array[CardInstance]) -> Control:
	var screen: Control = (load(RUN_END_SCENE) as PackedScene).instantiate()
	screen.stats = stats
	screen.deck = deck
	add_child_autofree(screen)
	return screen


func _stats(outcome: StringName) -> RunStats:
	var stats := RunStats.new()
	stats.reset()
	stats.nights_reached = 5
	stats.nights_survived = 5
	stats.total_jade_earned = 37
	stats.guests_ascended = 21
	stats.guests_drifted_back = 2
	stats.best_stall_id = "barley_tea"
	stats.best_stall_serves = 12
	stats.finish(outcome)
	return stats


func _station_scene() -> PackedScene:
	var root := HeroStationBase.new()
	root.name = "TestStation"
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	return scene

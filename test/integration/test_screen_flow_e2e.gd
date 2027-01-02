extends GutTest

## The screen flow end to end on the real autoloads (LevelFlowManager, ScreenRouter) with
## instant transitions: Title -> Hero Select -> Hub -> Night -> Hub -> ... -> Run End (win),
## a Night lost to Run End (loss), and Abandon Run (confirmed) from the pause menu. Also the
## Hub's pieces (Dawn dial, shop cards with Price seals, Reroll token, deck view with Remove
## Card, the Guests view's 3D lineup of the Night's bag with the boss last on its Night, the
## kōsatsu boss notice, the corner gear, the Hero Station hidden when empty), the Night's
## End gong and hand lighting around a play that uses none (Pop-up),
## a custom backdrop provider reaching every menu screen, and the Run End screen's two moods
## from RunStats data.

const TITLE_SCENE: String = "res://src/ui/screens/start/start_screen.tscn"
const HERO_SCENE: String = "res://src/ui/screens/hero_select/hero_select_screen.tscn"
const HUB_SCENE: String = "res://src/ui/screens/interlude/interlude_screen.tscn"
const NIGHT_SCENE: String = "res://scenes/game.tscn"
const RUN_END_SCENE: String = "res://src/ui/screens/run_end/run_end_screen.tscn"
const FLOW_SCENES: Array[String] = [TITLE_SCENE, HERO_SCENE, HUB_SCENE, NIGHT_SCENE, RUN_END_SCENE]
const SoldStamp = preload("res://src/ui/components/shop_sold_stamp.gd")
const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const Gong = preload("res://src/ui/hanafuda/hanafuda_gong.gd")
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
	assert_true(gate.is_open(), "Abandon Run asks first")
	assert_eq(ScreenRouter.current_screen, &"night", "nothing ends until it is confirmed")
	gate.pause_overlay.abandon_confirm.confirm_button.pressed.emit()
	assert_false(gate.is_open(), "the menu closes before the run ends")
	var run_end: Control = await _await_scene(RUN_END_SCENE)
	if run_end == null:
		return
	assert_eq(LevelFlowManager.run_stats.outcome, RunStats.OUTCOME_ABANDONED)
	assert_eq(run_end.header_label.text, "Run Abandoned")
	assert_eq(run_end.backdrop.get_mood(), ScreenBackdropProvider.MOOD_RUN_END_LOSS)


func test_hub_and_night_corner_gears_open_the_pause_menu() -> void:
	LevelFlowManager.start_new_run("tamer")
	var hub: Control = await _await_scene(HUB_SCENE)
	assert_true(hub.menu_button is SystemMenuButton)
	hub.menu_button.pressed.emit()
	assert_true(ScreenRouter.pause_gate.is_open())
	ScreenRouter.pause_gate.close()
	hub.continue_button.pressed.emit()
	var game: Node = await _await_night()
	if game == null:
		return
	game.top_hud.get_menu_button().pressed.emit()
	assert_true(ScreenRouter.pause_gate.is_open(), "the Night's corner gear opens the same menu")


func test_night_end_gong_stays_calm_while_a_free_play_is_left() -> void:
	## The End gong glows "done" only once nothing is left to play, and the hand relights
	## what is still playable once a card has resolved.
	var game: Node = await _start_run_and_enter_night("tamer")
	if game == null:
		return
	var session: GameSession = game.session
	var hand: CardHandDisplay = game.hand_display
	var pop_up := CardInstance.new(ContentRegistry.get_card_definition("barley_tea"))
	pop_up.apply_enhancement(ContentRegistry.get_definition("enhancements", "pop_up"))
	pop_up.location = CardInstance.Location.HAND
	session.deck_system.hand.append(pop_up)
	EventBus.card_drawn.emit(pop_up)  # into the hand view, as a drawn card
	assert_eq(hand.get_gong_state(), Gong.State.PLAYABLE, "turn start")
	var plays := session.get_legal_actions().filter(func(a: Dictionary) -> bool:
		return a.card != pop_up and a.card.definition is StallDefinition)  # no choice overlay to answer
	assert_false(plays.is_empty(), "the opening hand has a stall to place")
	assert_true(await session.play_card(plays[0].card, plays[0].target))
	assert_eq(session.deck_system.get_plays_left(), 0, "the turn's play is spent")
	assert_eq(hand.get_gong_state(), Gong.State.PLAYABLE, "the Pop-up can still be placed")
	assert_false(hand.is_card_dimmed(pop_up), "and it is lit again once the play resolved")
	for card: CardInstance in session.get_hand():
		if card != pop_up:
			assert_true(hand.is_card_dimmed(card), "%s needs the spent play" % card.definition.id)
	var slot: Vector2i = session.get_targets(pop_up)[0]
	assert_true(await session.play_card(pop_up, slot))
	assert_eq(hand.get_gong_state(), Gong.State.DONE, "nothing left to play: strike the gong")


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


func test_hero_station_is_hidden_when_the_hero_has_none() -> void:
	for hero_id: String in ["tamer", "hustler"]:
		var hub := _make_hub(hero_id)
		assert_true(hub.hero_station.is_empty())
		assert_false(hub.hero_station.visible, "%s has no station: no empty alcove" % hero_id)
	HeroStationSlot.register_station(&"tamer", _station_scene())
	var with_station := _make_hub("tamer")
	assert_true(with_station.hero_station.visible, "a registered station shows")


func test_hub_lays_out_offerings_as_hanafuda_cards() -> void:
	var hub := _make_hub("tamer")
	var night := RunProgression.get_night_number(GameManager.current_run)
	assert_eq(hub.dawn_dial.title_text, "Dawn", "the Dawn dial replaces the text tag")
	assert_eq(hub.dawn_dial.get_phase(), TimeOfDayDial.Phase.DAWN)
	assert_eq(hub.dawn_dial.get_night_number(), night)
	assert_eq(hub.dawn_dial.caption_text, "Next: Night %d" % night)
	assert_eq(hub.jade_charm.value, GameManager.tokens)
	assert_eq(hub.continue_button.face_text, "", "the Next Night gong has a blank face")
	assert_eq(hub.continue_button.hover_label, "Next Night", "and names itself on hover")
	assert_eq(hub.continue_button.state, hub.continue_button.State.DONE, "lit and breathing")
	assert_eq(hub.deck_stack.count, GameManager.current_run.deck.size(), "the deck icon shows the card count")
	assert_null(hub.find_child("BossBadge", true, false), "no boss pill in the Hub's top bar")
	var cards := 0
	for slot: ShopSlot in hub.get_shop_panel().get_slots():
		if slot.get_card():
			cards += 1
			var face: Dictionary = slot.get_node("CardHolder/Card").card
			assert_eq(face["name"], slot.get_card().definition.get_display_name())
			assert_eq(face["text"], slot.get_card().definition.get_description().replace("\n", " "),
					"the full effect text, like the hand's cards")
			assert_eq(slot.get_node("CardHolder/Card").size, ShopSlot.CARD_SIZE)
			assert_true(slot.get_price_seal().visible, "a jade Price seal on the card's corner")
			assert_gt(slot.get_price_seal().value, 0)
	assert_gt(cards, 0, "the stall offerings are face-up Tall Hanafuda cards")
	var first: ShopSlot = hub.get_shop_panel().get_slots()[0]
	first.mouse_entered.emit()
	assert_false(hub.get_card_tooltip_rows().is_empty(), "hovering an offering shows its keyword stack")
	first.mouse_exited.emit()
	assert_true(hub.get_card_tooltip_rows().is_empty())


func test_reroll_is_a_token_on_the_cloth_corner() -> void:
	var hub := _make_hub("hustler")
	var reroll: ShopRerollButton = hub.get_shop_panel().reroll_button
	assert_true(hub.merchant_cloth.is_ancestor_of(reroll), "pinned to the merchant's cloth")
	assert_false(hub.get_shop_panel().is_ancestor_of(reroll), "not a row under the cards")
	await wait_physics_frames(2)
	var cloth: Rect2 = hub.merchant_cloth.get_global_rect()
	var token: Rect2 = reroll.get_global_rect()
	assert_almost_eq(token.get_center().x, cloth.end.x - MerchantCloth.CORNER_INSET, 1.0, "on the right edge")
	assert_almost_eq(token.get_center().y, cloth.position.y + MerchantCloth.CORNER_INSET, 1.0, "on the top edge")
	assert_eq(reroll.text, "", "an icon, no label")
	assert_eq(reroll.tooltip_text, "Reroll · %d Jade" % reroll.get_price())
	GameManager.tokens = 0
	EventBus.tokens_changed.emit(1, 0)
	assert_true(reroll.disabled, "can't pay: disabled")


func test_sold_stamp_sits_on_the_art_not_the_name() -> void:
	var hub := _make_hub("hustler")
	GameManager.tokens = 99
	var slot: ShopSlot = hub.get_shop_panel().get_slots()[0]
	slot.buy_pressed.emit()
	assert_true(slot.get_sold_stamp().visible)
	assert_false(slot.get_price_seal().visible, "no Price once sold")
	# The tilted seal's half height: half its rotated width and height, projected on y.
	var seal := Vector2(ShopSlot.CARD_SIZE.x * 0.78, ShopSlot.CARD_SIZE.x * 0.34)
	var half_h := (seal.x * sin(absf(SoldStamp.TILT)) + seal.y * cos(SoldStamp.TILT)) * 0.5
	var stamp_bottom: float = slot.get_sold_stamp().center_y + half_h
	assert_lt(stamp_bottom, Style.ART_BOTTOM, "the stamp stays on the art field, clear of the name below it")


func test_deck_view_shows_hanafuda_cards_and_removes_a_card() -> void:
	var hub := _make_hub("tamer")
	GameManager.tokens = ShopSystem.REMOVE_CARD_COST + 1
	EventBus.tokens_changed.emit(0, GameManager.tokens)
	var size_before: int = hub.deck.size()
	hub.deck_stack.pressed.emit()
	var view: HubDeckView = hub.deck_view
	assert_true(view.visible, "the deck icon opens the deck view")
	assert_eq(view.get_card_views().size(), size_before)
	for card_view: Control in view.get_card_views():
		assert_false((card_view.get("card") as Dictionary).is_empty(), "every card is a Tall Hanafuda card")
	assert_true(view.remove_card_button.visible, "Remove Card lives in the deck view")
	assert_eq(view.remove_card_button.text, "Remove Card · %d Jade" % ShopSystem.REMOVE_CARD_COST)
	assert_false(view.remove_card_button.disabled)
	view.remove_card_button.pressed.emit()
	assert_true(view.is_choosing_removal())
	assert_eq(view.title_label.text, "Remove a Card (%d Jade)" % ShopSystem.REMOVE_CARD_COST)
	view.cancel_remove_button.pressed.emit()
	assert_false(view.is_choosing_removal(), "Cancel backs out without paying")
	assert_eq(GameManager.tokens, ShopSystem.REMOVE_CARD_COST + 1)
	view.remove_card_button.pressed.emit()
	var victim: CardInstance = view.get_shown_cards()[0]
	assert_true(view.choose_card(victim))
	assert_eq(GameManager.tokens, 1, "paid %d Jade" % ShopSystem.REMOVE_CARD_COST)
	assert_eq(hub.deck.size(), size_before - 1)
	assert_false(victim in GameManager.current_run.deck)
	assert_eq(victim.location, CardInstance.Location.REMOVED)
	assert_eq(hub.deck_stack.count, size_before - 1, "the deck icon's count follows")
	assert_eq(view.get_card_views().size(), size_before - 1)
	assert_true(view.remove_card_button.disabled, "once per Hub")
	assert_eq(view.remove_card_button.text, "Card Removed")
	view.remove_card_button.pressed.emit()
	assert_false(view.is_choosing_removal())
	view.close_button.pressed.emit()
	assert_false(view.visible)


func test_buying_a_card_flies_it_into_the_deck_icon_and_the_count_follows() -> void:
	var hub := _make_hub("hustler")
	AnimationCoordinator.skip_animations = false
	GameManager.tokens = 99
	var size_before: int = hub.deck.size()
	var slots: Array[ShopSlot] = hub.get_shop_panel().get_slots()
	slots[0].buy_pressed.emit()
	slots[1].buy_pressed.emit()  # a rapid second purchase
	assert_eq(hub.deck_stack.count, size_before + 2, "the icon follows the deck at once")
	assert_eq(hub.card_flights.get_flight_count(), 2, "each bought card flies on its own")
	assert_eq(hub.deck_stack.get_shown_count(), size_before, "and is counted on the slip as it lands")
	var flight: Control = hub.card_flights.get_child(0)
	assert_eq(flight.card, slots[0].get_card())
	assert_lt(hub.card_flights.get_index(), hub.deck_view.get_index(), "flights stay under the popups")
	assert_gt(hub.card_flights.get_index(), hub.deck_stack.get_index(), "and over the deck icon")
	await wait_seconds(CardFlightLayer.FLIGHT_TIME + 0.2)
	assert_eq(hub.card_flights.get_flight_count(), 0)
	assert_eq(hub.deck_stack.get_shown_count(), size_before + 2)


func test_deck_icon_follows_every_change_of_the_deck() -> void:
	var hub := _make_hub("tamer")
	var run: GameManager.RunState = GameManager.current_run
	var size_before: int = hub.deck.size()
	var gift := CardInstance.new(ContentRegistry.get_card_definition("barley_tea"))
	run.add_card(gift)  # any source that adds a card, not just the shop
	assert_eq(hub.deck_stack.count, size_before + 1)
	run.remove_card(gift)
	assert_eq(hub.deck_stack.count, size_before)
	GameManager.tokens = ShopSystem.REMOVE_CARD_COST
	assert_true(hub._shop_system.remove_card(run.deck[0]), "removal outside the deck view")
	assert_eq(hub.deck_stack.count, size_before - 1)


func test_leaving_the_hub_mid_flight_and_mid_warmup_is_clean() -> void:
	var hub := _make_hub("hustler")
	AnimationCoordinator.skip_animations = false
	GameManager.tokens = 99
	await wait_process_frames(3)
	assert_true(hub.guest_view.lineup.stage.is_warming_up(), "warming up")
	hub.get_shop_panel().get_slots()[0].buy_pressed.emit()
	assert_eq(hub.card_flights.get_flight_count(), 1, "mid-flight")
	remove_child(hub)
	hub.free()
	var gift := CardInstance.new(ContentRegistry.get_card_definition("barley_tea"))
	GameManager.current_run.add_card(gift)  # no Hub left listening
	assert_true(gift in GameManager.current_run.deck)
	await wait_process_frames(2)


func test_guests_view_is_built_and_warmed_while_the_hub_is_open() -> void:
	var hub := _make_hub("tamer")
	var view: HubGuestView = hub.guest_view
	var stage := view.lineup.stage
	assert_false(view.visible)
	assert_eq(view.get_entries().size(), GuestLineupData.for_night(hub.guest_preview, hub._boss_def,
			hub.get_next_night(), hub._boss_night).size(), "the lineup is set up with the Hub")
	assert_true(stage.is_warming_up(), "and warms up offscreen while the player shops")
	var frames := 0
	while stage.is_warming_up() and frames < 400:
		await wait_process_frames(1)
		frames += 1
	assert_true(stage.is_warm())
	assert_eq(stage.get_actor_count(), view.get_entries().size(), "built before the first open")
	var first_guest = stage.get_actor_guest(0)
	hub.open_guest_view()
	assert_eq(stage.get_actor_guest(0), first_guest, "opening shows the warm row (no rebuild)")
	view.lineup.select(0)
	view.close()
	hub.open_guest_view()
	assert_eq(stage.get_actor_guest(0), first_guest, "reopening keeps it too")
	assert_false(view.lineup.is_zoomed(), "back to the whole row")
	assert_eq(view.lineup.get_strip(0).entry, view.get_entries()[0])


func test_guests_view_opened_before_the_warmup_is_done_shows_everything() -> void:
	var hub := _make_hub("tamer")
	await wait_process_frames(3)
	var stage: GuestLineupStage = hub.guest_view.lineup.stage
	assert_true(stage.is_warming_up())
	hub.view_guests_button.pressed.emit()
	assert_false(stage.is_warming_up())
	assert_eq(stage.get_actor_count(), hub.guest_view.get_entries().size())
	assert_ne(stage.camera.cull_mask & ShaderWarmup.PENDING_LAYER, 0)
	for gi in stage.viewport.find_children("*", "GeometryInstance3D", true, false):
		assert_ne((gi as GeometryInstance3D).layers, ShaderWarmup.PENDING_LAYER, "%s drawn" % gi.name)


func test_deck_view_remove_card_is_disabled_without_the_jade() -> void:
	var hub := _make_hub("tamer")
	GameManager.tokens = ShopSystem.REMOVE_CARD_COST - 1
	hub.open_deck_view()
	assert_true(hub.deck_view.remove_card_button.disabled)
	hub.deck_view.begin_remove()
	assert_false(hub.deck_view.is_choosing_removal(), "can't pay: no choosing")
	GameManager.tokens = ShopSystem.REMOVE_CARD_COST
	EventBus.tokens_changed.emit(ShopSystem.REMOVE_CARD_COST - 1, GameManager.tokens)
	assert_false(hub.deck_view.remove_card_button.disabled, "Jade earned: enabled again")


func test_guests_view_shows_the_nights_bag_as_a_3d_lineup() -> void:
	var hub := _make_hub("tamer")
	var run: GameManager.RunState = GameManager.current_run
	var boss := RunProgression.get_act_boss(run)
	var boss_night := RunProgression.get_act_boss_night(run)
	assert_not_null(boss)
	assert_lt(hub.get_next_night(), boss_night, "Night 1 comes before the boss's Night")
	hub.view_guests_button.pressed.emit()
	var view: HubGuestView = hub.guest_view
	assert_true(view.visible)
	var entries := view.get_entries()
	var expected := GuestLineupData.for_night(hub.guest_preview, boss, hub.get_next_night(), boss_night)
	assert_eq(entries.size(), expected.size())
	for i in entries.size():
		assert_eq(entries[i].guest, expected[i].guest)
		assert_eq(entries[i].count, expected[i].count)
		assert_false(entries[i].is_boss, "no boss in the lineup before its Night")
	assert_eq(GuestLineupData.total_count(entries), hub.guest_preview.size(), "every guest of the bag, grouped")
	assert_eq(view.title_label.text, "Upcoming Guests (%d)" % hub.guest_preview.size())
	assert_eq(view.subtitle_label.text, "Night 1 · they arrive in a random order")
	assert_eq(view.lineup.stage.get_actor_count(), entries.size(), "one spirit per guest type")
	assert_eq(view.lineup.stage.viewport.get_child_count(), 1, "one shared SubViewport world")
	assert_eq(view.lineup.find_children("*", "SubViewport", true, false).size(), 1, "one SubViewport in all")
	assert_eq(view.lineup.find_children("*", "Camera3D", true, false).size(), 1, "one camera")
	for i in entries.size():
		assert_eq(view.lineup.get_strip(i).entry, entries[i], "a strip under each guest")
	assert_null(hub.find_child("BossEntry", true, false), "the old crimson boss card is gone")
	view.close_button.pressed.emit()
	assert_false(view.visible)


func test_guests_view_puts_the_boss_last_only_on_its_night() -> void:
	var hub := _make_hub("hustler", 5)
	var run: GameManager.RunState = GameManager.current_run
	var boss := RunProgression.get_act_boss(run)
	assert_eq(hub.get_next_night(), RunProgression.get_act_boss_night(run), "the boss's Night")
	hub.open_guest_view()
	var entries: Array[GuestLineupEntry] = hub.guest_view.get_entries()
	assert_gt(entries.size(), 1)
	assert_eq(entries.back().guest, boss, "the act's boss stands at the end of the row")
	assert_true(entries.back().is_boss)
	assert_true(hub.guest_view.lineup.get_strip(entries.size() - 1).has_boss_seal())
	for i in entries.size() - 1:
		assert_false(entries[i].is_boss)
	assert_false(hub.boss_notice.visible, "the kōsatsu is taken down on the boss's Night")


func test_kosatsu_notice_is_posted_before_the_boss_night_and_opens_the_info_panel() -> void:
	var hub := _make_hub("tamer")
	var run: GameManager.RunState = GameManager.current_run
	var boss := RunProgression.get_act_boss(run)
	var boss_night := RunProgression.get_act_boss_night(run)
	var notice: KosatsuBoard = hub.boss_notice
	assert_true(notice.visible, "posted on Night 1")
	assert_eq(notice.get_boss(), boss)
	assert_eq(notice.get_notice_text(), BossNotice.notice_text(boss, boss_night))
	notice.pressed.emit()
	assert_true(hub.guest_info.visible, "the kōsatsu opens the guest info panel")
	assert_eq(hub.guest_info.panel.get_name_text(), boss.get_display_name())
	assert_has(Array(hub.guest_info.panel.get_tag_texts()), "BOSS")
	assert_eq(hub.guest_info.panel.get_boss_line(), "Night %d Boss: it arrives first that Night." % boss_night)
	assert_true(hub.guest_info.is_in_group(PauseGate.MODAL_GROUP), "Esc never pauses over it")
	assert_false(ScreenRouter.pause_gate.can_open())
	hub.guest_info.panel.close_button.pressed.emit()
	assert_false(hub.guest_info.visible)


func test_guests_view_esc_zooms_out_first_then_closes_without_pausing() -> void:
	var hub := _make_hub("tamer")
	ScreenRouter.set_current_screen(ScreenRouter.SCREEN_HUB)
	hub.open_guest_view()
	var view: HubGuestView = hub.guest_view
	await wait_physics_frames(2)
	view.lineup.select(0)
	assert_true(view.lineup.is_zoomed())
	assert_true(view.lineup.info_panel.visible, "the info panel slides in")
	assert_eq(view.lineup.info_panel.get_name_text(), view.get_entries()[0].get_display_name())
	_press_esc()
	assert_false(view.lineup.is_zoomed(), "Esc zooms back out")
	assert_true(view.visible, "and keeps the Guests view open")
	assert_false(ScreenRouter.pause_gate.is_open(), "no pause menu")
	_press_esc()
	assert_false(view.visible, "Esc again closes the Guests view")
	assert_false(ScreenRouter.pause_gate.is_open(), "still no pause menu")


func _press_esc() -> void:
	var down := InputEventAction.new()
	down.action = &"ui_cancel"
	down.pressed = true
	get_viewport().push_input(down)
	var up := InputEventAction.new()
	up.action = &"ui_cancel"
	up.pressed = false
	get_viewport().push_input(up)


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
	assert_eq(screen.panel.get_trim_color(), WashiPanel.LOOKS[&"win"]["trim"], "gold trim on a win")
	var paper: Color = screen.panel.get_paper_color()
	assert_gt(_contrast(paper, screen.header_label.get_theme_color("font_color")), 4.5)
	for label: Label in screen.value_labels.values():
		assert_gt(_contrast(paper, label.get_theme_color("font_color")), 4.5)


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
	assert_true(loss.panel is WashiPanel, "ink on washi paper in a lacquer frame")
	assert_eq(loss.panel.get_trim_color(), WashiPanel.LOOKS[&"loss"]["trim"])
	var paper: Color = loss.panel.get_paper_color()
	assert_gt(_contrast(paper, loss.header_label.get_theme_color("font_color")), 7.0, "the header reads on the paper")
	for label: Label in loss.value_labels.values():
		assert_gt(_contrast(paper, label.get_theme_color("font_color")), 4.5, "values read on the paper")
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


func _make_hub(hero_id: String, night: int = 1) -> Control:
	RunProgression.start_run(hero_id, "standard_run", 5)
	var run: GameManager.RunState = GameManager.current_run
	while RunProgression.get_night_number(run) < night and not run.is_final_boss():
		RunProgression.complete_level(true)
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


## WCAG contrast ratio between two colours (relative luminance of the linearised sRGB).
func _contrast(a: Color, b: Color) -> float:
	var la := _relative_luminance(a) + 0.05
	var lb := _relative_luminance(b) + 0.05
	return maxf(la, lb) / minf(la, lb)


func _relative_luminance(c: Color) -> float:
	var lin := c.srgb_to_linear()
	return 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b


func _station_scene() -> PackedScene:
	var root := HeroStationBase.new()
	root.name = "TestStation"
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	return scene

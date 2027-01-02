extends Node

## Main game scene: HUD, input and visuals for one level.
##
## Level rules live in GameSession (setup, card play, choices, turn driving);
## this script turns clicks and drags into session.play_card() calls, shows
## choices through UiChoiceProvider, and reports the level result to
## LevelFlowManager.
##
## The board is the 3D terraced street (Street3DView, any BoardView works);
## the hand is the Tall Hanafuda CardHandDisplay and the floating Edo Top HUD
## (Reputation, Jade, the Night N stamp, Arriving and Midnight, and top-right the
## act's boss notice, on the Nights before the boss's) sits above the street with no backing
## strip. Cards play two ways:
## drag a card onto a highlighted slot / tile (untargeted spells: release
## anywhere above the hand), or click a card, then click its target.

const TierPreviewOverlayScene = preload("res://src/ui/overlays/tier_preview_overlay.tscn")
const CardPreviewOverlayScene = preload("res://src/ui/overlays/card_preview_overlay.tscn")
const CardDisplayScene = preload("res://src/ui/components/card_display.tscn")
const TopHud = preload("res://src/ui/hanafuda/hanafuda_top_hud.gd")

@onready var board_view: BoardView = $BoardView
@onready var top_hud: TopHud = $HUD/TopHud
@onready var debug_panel: DebugInfoPanel = $HUD/DebugInfoPanel
@onready var hand_display: CardHandDisplay = $HandLayer/HandDisplay
@onready var end_turn_button: Control = hand_display.get_end_turn_control()
@onready var debug_console: DebugConsole = $HandLayer/DebugConsole

var session: GameSession
var selected_card: CardInstance = null
var _queue_overlay: Panel = null
## The card being dragged out of the hand (null when no drag is live).
var _drag_card: CardInstance = null
## A deferred Top HUD refresh is queued (see _request_hud_update).
var _hud_update_queued: bool = false
## A deferred hand / gong refresh is queued (see _on_phase_changed).
var _hand_refresh_queued: bool = false
## TurnSystem has counted this level's guests (its night progress is this level's).
var _night_started: bool = false


func _ready() -> void:
	_connect_signals()
	_start_game()


func _exit_tree() -> void:
	if session:
		session.teardown()


func _connect_signals() -> void:
	# EventBus connections
	EventBus.tokens_changed.connect(_on_tokens_changed)
	EventBus.reputation_changed.connect(_on_reputation_changed)
	EventBus.turn_started.connect(_on_turn_started)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.level_started.connect(_on_level_started)
	EventBus.midnight_reached.connect(_on_midnight_reached)
	EventBus.card_drawn.connect(_on_card_drawn)
	EventBus.card_played.connect(_on_card_played)
	EventBus.guest_spawned.connect(_on_guest_spawned)
	EventBus.guest_moved.connect(_on_guest_moved)
	EventBus.guest_entered_stall.connect(_on_guest_entered_stall)
	EventBus.guest_exited_stall.connect(_on_guest_exited_stall)
	EventBus.guest_ascended.connect(_on_guest_ascended)
	EventBus.guest_descended.connect(_on_guest_descended)
	EventBus.guest_banished.connect(_on_guest_banished)
	EventBus.stall_restocked.connect(_on_stall_restocked)
	EventBus.guest_served.connect(_on_guest_served)
	EventBus.beast_interacted.connect(_on_beast_interacted)
	EventBus.debug_show_guest.connect(_on_debug_show_guest)
	EventBus.debug_show_stall.connect(_on_debug_show_stall)
	EventBus.debug_show_relic.connect(_on_debug_show_relic)
	EventBus.tier_preview_requested.connect(_on_tier_preview_requested)
	EventBus.card_preview_requested.connect(_on_card_preview_requested)
	EventBus.unit_preview_requested.connect(_on_unit_preview_requested)

	# UI connections
	board_view.slot_clicked.connect(_on_slot_clicked)
	hand_display.end_turn_pressed.connect(_on_end_turn_pressed)
	top_hud.arriving_pressed.connect(_toggle_guest_queue_overlay)
	top_hud.boss_pressed.connect(_on_boss_badge_pressed)
	top_hud.menu_pressed.connect(ScreenRouter.open_pause_menu)
	hand_display.card_clicked.connect(_on_card_clicked)
	hand_display.card_drag_started.connect(_on_card_drag_started)
	hand_display.card_drag_moved.connect(_on_card_drag_moved)
	hand_display.card_drag_released.connect(_on_card_drag_released)


func _start_game() -> void:
	# Run should already be initialized by LevelFlowManager
	if not GameManager.current_run:
		push_warning("No current run — starting fallback run (game launched directly?)")
		RunProgression.start_run(RunProgression.get_default_hero_id(), "standard_run")

	session = GameSession.new()
	session.name = "GameSession"
	session.choice_provider = UiChoiceProvider.new($HandLayer)
	add_child(session)
	session.level_ended.connect(_on_level_ended)
	session.card_resolved.connect(_on_card_resolved)
	if not session.setup_level(board_view):
		return

	board_view.fit_to_viewport()
	var run: GameManager.RunState = GameManager.current_run
	top_hud.set_night(RunProgression.get_night_number(run))
	top_hud.set_boss(RunProgression.get_act_boss(run), RunProgression.get_act_boss_night(run))
	_update_hud()

	# Start first turn
	session.start_level()


func _on_level_ended(won: bool) -> void:
	# Defer so the turn coroutine that ended the level unwinds first.
	LevelFlowManager.finish_level.call_deferred(won)


func _update_hud() -> void:
	_hud_update_queued = false
	top_hud.set_reputation(GameManager.reputation)
	top_hud.set_jade(GameManager.tokens)
	top_hud.set_arriving(BoardSystem.guest_queue.size())
	if _night_started:
		top_hud.set_night_progress(TurnSystem.get_night_progress())


func _request_hud_update() -> void:
	## Refresh the Top HUD once at the end of this frame. Guest events fire before
	## BoardSystem drops the guest, so the deferred read sees the settled counts.
	if not _hud_update_queued:
		_hud_update_queued = true
		_update_hud.call_deferred()


func _refresh_hand_dimming() -> void:
	## Playable cards keep their lantern rim; the rest dim (play spent, not the
	## player's action, a card still resolving, no valid target). A card whose play uses
	## none (a Pop-up with an empty slot) stays lit once the play is spent. Also the End
	## gong's state (calm while a card can still be played, lit once nothing can; pips for
	## the plays left) and the Deck count.
	_hand_refresh_queued = false
	if session == null or session.deck_system == null:
		return
	var deck := session.deck_system
	hand_display.refresh_playable(func(card: CardInstance) -> bool:
		return session.can_play_card(card) and session.has_any_target(card))
	hand_display.set_turn_state(deck.get_plays_left(), session.has_playable_card(), session.is_player_turn())
	hand_display.set_deck_count(deck.get_draw_pile_size())


func _input(event: InputEvent) -> void:
	# Backtick toggles debug console
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_QUOTELEFT:
			debug_console.toggle()
			get_viewport().set_input_as_handled()
			return

	# Press Space to end turn
	if event.is_action_pressed("ui_select"):  # Space by default
		var focus_owner = get_viewport().gui_get_focus_owner()
		if not (focus_owner is LineEdit or focus_owner is TextEdit):
			_on_end_turn_pressed()
			get_viewport().set_input_as_handled()
			return

	# Escape or right-click cancels card selection
	if selected_card:
		var cancel := false
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			cancel = true
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			cancel = true
		if cancel:
			_clear_card_selection()
			get_viewport().set_input_as_handled()
			return

	# Press Tab to show guest queue overlay
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			_toggle_guest_queue_overlay()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_BACKSLASH:
			AnimationCoordinator.skip_animations = not AnimationCoordinator.skip_animations
			print("Skip animations: %s" % AnimationCoordinator.skip_animations)
			get_viewport().set_input_as_handled()


func _is_input_blocked() -> bool:
	## Returns true when player input should be ignored (an action, and any
	## choice overlay it opened, is still resolving).
	return session == null or session.is_resolving_action


func _on_card_clicked(card: CardInstance) -> void:
	if _is_input_blocked():
		return
	# Only allow card selection when the card could be played now
	if not session.can_play_card(card):
		return

	# Block targeted cards (spells, Imps) with no valid target on the board
	if _needs_a_board_target(card) and selected_card != card and not session.has_any_target(card):
		return

	# Toggle selection
	if selected_card == card:
		_clear_card_selection()
		return

	_select_card(card)

	# Spells with target_type "none" cast immediately on selection
	if _is_untargeted(card):
		await _play_selected(null)
		return

	# Stalls, relics, and targeted spells use slot placement mode
	_enter_placement(card)


func _select_card(card: CardInstance) -> void:
	selected_card = card
	hand_display.set_selected(card)
	# Clear aura selection when entering card placement
	board_view.clear_aura_selection()


func _enter_placement(card: CardInstance) -> void:
	## Highlight the card's valid targets (GameSession owns the rules).
	board_view.set_placement_mode(true, card.definition, session.get_targets(card))


static func _needs_a_board_target(card: CardInstance) -> bool:
	## Spells and Imps act on something already on the street, so they may have no target
	## at all (an Imp before any stall stands); stalls and relics go on slots.
	return card.definition is SpellDefinition or card.definition is ImpDefinition


static func _is_untargeted(card: CardInstance) -> bool:
	var spell_def := card.definition as SpellDefinition
	return spell_def != null and spell_def.target_type == "none"


# === Drag to place ===

func _on_card_drag_started(card: CardInstance) -> void:
	_drag_card = null
	if _is_input_blocked() or not session.can_play_card(card):
		return
	if _needs_a_board_target(card) and not session.has_any_target(card):
		return
	_drag_card = card
	_select_card(card)
	if not _is_untargeted(card):
		_enter_placement(card)


func _on_card_drag_moved(card: CardInstance, at: Vector2) -> void:
	if card != _drag_card or _is_untargeted(card):
		return
	board_view.set_hover_target(null if hand_display.is_in_hand_zone(at) else board_view.pick_target(at))


func _on_card_drag_released(card: CardInstance, at: Vector2) -> void:
	if card != _drag_card:
		return
	_drag_card = null
	board_view.set_hover_target(null)
	if _is_input_blocked() or hand_display.is_in_hand_zone(at):
		_clear_card_selection()  # dropped back on the hand: cancel
		return
	var target: Variant = null if _is_untargeted(card) else board_view.pick_target(at)
	if not session.is_valid_target(card, target):
		_clear_card_selection()
		return
	await _play_selected(target)


func _on_slot_clicked(pos: Vector2i) -> void:
	if _is_input_blocked():
		return

	# If no card selected, handle aura selection toggle
	if not selected_card:
		_toggle_aura_selection(pos)
		return

	# Invalid targets keep the selection so the player can pick another slot
	if not session.is_valid_target(selected_card, pos):
		return
	await _play_selected(pos)


func _play_selected(target: Variant) -> void:
	var card := selected_card
	_clear_card_selection()
	await session.play_card(card, target)


func _toggle_aura_selection(pos: Vector2i) -> void:
	## Toggle aura range highlight when clicking a stall slot.
	var stall = BoardSystem.get_stall_at(pos)
	if stall and session.aura_system and session.aura_system.has_aura(stall):
		if board_view.get_selected_aura_source() == stall:
			board_view.clear_aura_selection()
		else:
			board_view.select_aura_source(stall)
	else:
		board_view.clear_aura_selection()


func _clear_card_selection() -> void:
	## Clear the currently selected card and exit placement mode.
	selected_card = null
	hand_display.set_selected(null)
	board_view.set_hover_target(null)
	board_view.set_placement_mode(false)


func is_placing_card() -> bool:
	## True while a selected card waits for its board target (stable accessor
	## for tests and the UI smoke run).
	return selected_card != null and board_view.is_placement_active()


func _on_end_turn_pressed() -> void:
	if session and session.can_act():
		_clear_card_selection()
		session.end_turn()


# === Event handlers ===

func _on_tokens_changed(_old: int, _new: int) -> void:
	_update_hud()


func _on_reputation_changed(_old: int, _new: int) -> void:
	_update_hud()


func _on_turn_started(_turn: int) -> void:
	_update_hud()
	# deck_system.start_turn() is now called by TurnSystem before turn_started emits,
	# so on_turn_start skills can grant bonus plays without being overwritten.
	_refresh_hand_dimming()


func _on_phase_changed(_phase: String) -> void:
	# TurnSystem announces PLAYER_ACTION before it starts waiting for the player, so
	# read the turn state once at the end of the frame (cards and the End gong).
	if not _hand_refresh_queued:
		_hand_refresh_queued = true
		_refresh_hand_dimming.call_deferred()


func _on_level_started() -> void:
	# TurnSystem has just counted the new night's core guests: the Midnight countdown starts.
	_night_started = true
	top_hud.reset_night(TurnSystem.get_night_progress())


func _on_midnight_reached() -> void:
	top_hud.set_night_progress(TurnSystem.get_night_progress())
	top_hud.strike_midnight()


func _on_card_drawn(card: CardInstance) -> void:
	hand_display.add_card(card)
	_refresh_hand_dimming()


func _on_card_played(card: CardInstance) -> void:
	hand_display.remove_card(card)
	_refresh_hand_dimming()


func _on_card_resolved(_card: CardInstance, _target: Variant) -> void:
	# card_played fires mid-resolution (every card dims then): relight what the turn can
	# still play (a bonus play, or a play that uses none, like a Pop-up's placement).
	_refresh_hand_dimming()


func _on_guest_spawned(_guest: GuestInstance) -> void:
	_request_hud_update()


func _on_guest_moved(guest: GuestInstance, _from: Tile, _to: Tile) -> void:
	# Animation handled by AnimationCoordinator
	# Just refresh UI state
	board_view.refresh(guest)


func _on_guest_ascended(guest: GuestInstance) -> void:
	print("Guest ascended: %s" % guest.definition.id)
	# Animation already played - just remove entity
	board_view.remove_guest(guest)
	_request_hud_update()


func _on_guest_descended(guest: GuestInstance) -> void:
	print("Guest descended: %s" % guest.definition.id)
	# Animation already played - just remove entity
	board_view.remove_guest(guest)
	_request_hud_update()


func _on_guest_banished(guest: GuestInstance) -> void:
	print("Guest banished: %s" % guest.definition.id)
	# Animation already played - just remove entity
	board_view.remove_guest(guest)
	_request_hud_update()


func _on_stall_restocked(_stall: StallInstance) -> void:
	pass  # Visuals handled by BoardSystem.restock_stall()


func _on_guest_entered_stall(guest: GuestInstance, stall: StallInstance) -> void:
	# Animation handled by AnimationCoordinator
	board_view.refresh(guest)
	# Refresh stall visual (occupancy changed)
	if stall.tile:
		board_view.refresh(stall)
	print("Guest %s entered %s" % [guest.definition.id, stall.definition.id])


func _on_guest_exited_stall(guest: GuestInstance, stall: StallInstance) -> void:
	# Animation handled by AnimationCoordinator
	board_view.refresh(guest)
	# Refresh stall visual (occupancy changed)
	if stall.tile:
		board_view.refresh(stall)
	print("Guest %s exited %s" % [guest.definition.id, stall.definition.id])


func _on_beast_interacted(beast: GuestInstance, guest: GuestInstance) -> void:
	# Refresh beast visual (interact need count changed)
	board_view.refresh(beast)
	# Refresh guest visual (interaction effects may have changed state)
	board_view.refresh(guest)


func _on_guest_served(guest: GuestInstance, stall: StallInstance, _need_type: String) -> void:
	# Refresh guest visual after being served
	board_view.refresh(guest)

	# Refresh stall visual (stock may have changed)
	if stall.tile:
		board_view.refresh(stall)


func _on_debug_show_guest(guest: GuestInstance) -> void:
	debug_panel.show_guest_info(guest)


func _on_debug_show_stall(stall: StallInstance) -> void:
	debug_panel.show_stall_info(stall)


func _on_debug_show_relic(relic: RelicInstance) -> void:
	debug_panel.show_relic_info(relic)


func _on_tier_preview_requested(stall_def: StallDefinition, current_tier: int) -> void:
	if _is_input_blocked():
		return
	var overlay = TierPreviewOverlayScene.instantiate()
	$HandLayer.add_child(overlay)
	overlay.setup(stall_def, current_tier)


func _on_card_preview_requested(card: CardInstance) -> void:
	if _is_input_blocked():
		return
	var overlay = CardPreviewOverlayScene.instantiate()
	$HandLayer.add_child(overlay)
	overlay.setup_card(card)


func _on_unit_preview_requested(guest_def: GuestDefinition) -> void:
	if _is_input_blocked():
		return
	var overlay = CardPreviewOverlayScene.instantiate()
	$HandLayer.add_child(overlay)
	overlay.setup_unit(guest_def)


func _on_boss_badge_pressed() -> void:
	## Click / tap on the boss notice (shown before the boss's Night): the boss's full guest card.
	var boss := top_hud.get_boss_badge().get_boss()
	if boss:
		_on_unit_preview_requested(boss)


func _toggle_guest_queue_overlay() -> void:
	if _queue_overlay:
		_queue_overlay.queue_free()
		_queue_overlay = null
		return

	var queue: Array = BoardSystem.guest_queue + BoardSystem.beast_queue
	if queue.is_empty():
		return

	_queue_overlay = Panel.new()
	_queue_overlay.add_to_group(PauseGate.MODAL_GROUP)
	_queue_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_queue_overlay.offset_left = -512
	_queue_overlay.offset_top = -288
	_queue_overlay.offset_right = 512
	_queue_overlay.offset_bottom = 288

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	_queue_overlay.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Guest Queue (%d)" % queue.size()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var grid := HFlowContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	for guest_def in queue:
		var card_display := CardDisplayScene.instantiate() as CardDisplay
		grid.add_child(card_display)
		card_display.setup_unit(guest_def)

	$HandLayer.add_child(_queue_overlay)

extends Node2D

## Main game scene: HUD, input and visuals for one level.
##
## Level rules live in GameSession (setup, card play, choices, turn driving);
## this script turns clicks into session.play_card() calls, shows choices
## through UiChoiceProvider, and reports the level result to
## LevelFlowManager.

const TierPreviewOverlayScene = preload("res://src/ui/overlays/tier_preview_overlay.tscn")
const CardPreviewOverlayScene = preload("res://src/ui/overlays/card_preview_overlay.tscn")
const CardDisplayScene = preload("res://src/ui/components/card_display.tscn")

@onready var board_visual: BoardVisual = $BoardVisual
@onready var tokens_label: Label = $HUD/TopBar/TokensLabel
@onready var reputation_label: Label = $HUD/TopBar/ReputationLabel
@onready var turn_label: Label = $HUD/TopBar/TurnLabel
@onready var queue_label: Label = $HUD/TopBar/QueueLabel
@onready var phase_label: Label = $HUD/PhaseLabel
@onready var debug_panel: DebugInfoPanel = $HUD/DebugInfoPanel
@onready var hand_display: HandDisplay = $HandLayer/HandDisplay
@onready var end_turn_button: Button = $HandLayer/EndTurnButton
@onready var debug_console: DebugConsole = $HandLayer/DebugConsole

var session: GameSession
var selected_card: CardInstance = null
var _queue_overlay: Panel = null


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
	board_visual.slot_clicked.connect(_on_slot_clicked)
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	hand_display.card_clicked.connect(_on_card_clicked)


func _start_game() -> void:
	# Run should already be initialized by LevelFlowManager
	if not GameManager.current_run:
		push_warning("No current run — starting fallback run (game launched directly?)")
		RunProgression.start_run("angry_bull", "standard_run")

	session = GameSession.new()
	session.name = "GameSession"
	session.choice_provider = UiChoiceProvider.new($HandLayer)
	add_child(session)
	session.level_ended.connect(_on_level_ended)
	if not session.setup_level(board_visual):
		return

	_center_board()
	_update_hud()

	# Start first turn
	session.start_level()


func _on_level_ended(won: bool) -> void:
	# Defer so the turn coroutine that ended the level unwinds first.
	LevelFlowManager.finish_level.call_deferred(won)


func _center_board() -> void:
	## Center the board visual on screen.
	var viewport_size = get_viewport_rect().size

	# Calculate board bounds from all tiles and stall slots
	var min_pos := Vector2i(999999, 999999)
	var max_pos := Vector2i(-999999, -999999)

	# Include path tiles
	for tile in BoardSystem.board.tiles.values():
		min_pos.x = mini(min_pos.x, tile.position.x)
		min_pos.y = mini(min_pos.y, tile.position.y)
		max_pos.x = maxi(max_pos.x, tile.position.x)
		max_pos.y = maxi(max_pos.y, tile.position.y)

	# Include stall slots
	for slot_pos in BoardSystem.board.get_valid_stall_positions():
		min_pos.x = mini(min_pos.x, slot_pos.x)
		min_pos.y = mini(min_pos.y, slot_pos.y)
		max_pos.x = maxi(max_pos.x, slot_pos.x)
		max_pos.y = maxi(max_pos.y, slot_pos.y)

	# Calculate board dimensions in pixels
	var tile_size = board_visual.TILE_SIZE
	var board_width = (max_pos.x - min_pos.x + 1) * tile_size
	var board_height = (max_pos.y - min_pos.y + 1) * tile_size

	# Calculate offset to center the board
	var offset_x = (viewport_size.x - board_width) / 2 - min_pos.x * tile_size
	var offset_y = (viewport_size.y - board_height) / 2 - min_pos.y * tile_size

	board_visual.position = Vector2(offset_x, offset_y)


func _update_hud() -> void:
	tokens_label.text = "Tokens: %d" % GameManager.tokens
	reputation_label.text = "Reputation: %d" % GameManager.reputation
	turn_label.text = "Turn: %d" % TurnSystem.current_turn
	queue_label.text = "Queue: %d" % BoardSystem.guest_queue.size()


func _refresh_hand_dimming() -> void:
	hand_display.refresh_all_dimming(session.deck_system.get_playable_types())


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

	# Block targeted spells with no valid targets on the board
	if card.definition is SpellDefinition and selected_card != card and not session.has_any_target(card):
		return

	# Deselect previous
	if selected_card:
		var prev_ui := hand_display.get_card_ui(selected_card)
		if prev_ui:
			prev_ui.set_selected(false)

	# Toggle selection
	if selected_card == card:
		selected_card = null
		board_visual.set_placement_mode(false)
		return

	selected_card = card
	var card_ui := hand_display.get_card_ui(card)
	if card_ui:
		card_ui.set_selected(true)
	# Clear aura selection when entering card placement
	board_visual.clear_aura_selection()

	# Spells with target_type "none" cast immediately on selection
	var spell_def = card.definition as SpellDefinition
	if spell_def and spell_def.target_type == "none":
		await _play_selected(null)
		return

	# Stalls, relics, and targeted spells use slot placement mode
	board_visual.set_placement_mode(true, card.definition)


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
	if stall and board_visual.aura_system and board_visual.aura_system.has_aura(stall):
		if board_visual._selected_aura_source == stall:
			board_visual.clear_aura_selection()
		else:
			board_visual.select_aura_source(stall)
	else:
		board_visual.clear_aura_selection()


func _clear_card_selection() -> void:
	## Clear the currently selected card and exit placement mode.
	if selected_card:
		var card_ui := hand_display.get_card_ui(selected_card)
		if card_ui:
			card_ui.set_selected(false)
	selected_card = null
	board_visual.set_placement_mode(false)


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


func _on_phase_changed(phase: String) -> void:
	phase_label.text = phase.replace("_", " ").capitalize()


func _on_card_drawn(card: CardInstance) -> void:
	hand_display.add_card(card)
	_refresh_hand_dimming()


func _on_card_played(card: CardInstance) -> void:
	hand_display.remove_card(card)
	_refresh_hand_dimming()


func _on_guest_spawned(_guest: GuestInstance) -> void:
	_update_hud()


func _on_guest_moved(guest: GuestInstance, _from: Tile, _to: Tile) -> void:
	# Animation handled by AnimationCoordinator
	# Just refresh UI state
	var entity = board_visual.get_guest_entity(guest)
	if entity:
		entity.refresh()


func _on_guest_ascended(guest: GuestInstance) -> void:
	print("Guest ascended: %s" % guest.definition.id)
	# Animation already played - just remove entity
	board_visual.remove_guest_entity(guest, false)  # false = no animation


func _on_guest_descended(guest: GuestInstance) -> void:
	print("Guest descended: %s" % guest.definition.id)
	# Animation already played - just remove entity
	board_visual.remove_guest_entity(guest, false)


func _on_guest_banished(guest: GuestInstance) -> void:
	print("Guest banished: %s" % guest.definition.id)
	# Animation already played - just remove entity
	board_visual.remove_guest_entity(guest, false)


func _on_stall_restocked(_stall: StallInstance) -> void:
	pass  # Visuals handled by BoardSystem.restock_stall()


func _on_guest_entered_stall(guest: GuestInstance, stall: StallInstance) -> void:
	# Animation handled by AnimationCoordinator
	var guest_entity = board_visual.get_guest_entity(guest)
	if guest_entity:
		guest_entity.refresh()
	# Refresh stall visual (occupancy changed)
	if stall.tile:
		board_visual.refresh_stall(stall.tile.position)
	print("Guest %s entered %s" % [guest.definition.id, stall.definition.id])


func _on_guest_exited_stall(guest: GuestInstance, stall: StallInstance) -> void:
	# Animation handled by AnimationCoordinator
	var guest_entity = board_visual.get_guest_entity(guest)
	if guest_entity:
		guest_entity.refresh()
	# Refresh stall visual (occupancy changed)
	if stall.tile:
		board_visual.refresh_stall(stall.tile.position)
	print("Guest %s exited %s" % [guest.definition.id, stall.definition.id])


func _on_beast_interacted(beast: GuestInstance, guest: GuestInstance) -> void:
	# Refresh beast visual (interact need count changed)
	var beast_entity = board_visual.get_guest_entity(beast)
	if beast_entity:
		beast_entity.refresh()
	# Refresh guest visual (interaction effects may have changed state)
	var guest_entity = board_visual.get_guest_entity(guest)
	if guest_entity:
		guest_entity.refresh()


func _on_guest_served(guest: GuestInstance, stall: StallInstance) -> void:
	# Refresh guest visual after being served
	var guest_entity = board_visual.get_guest_entity(guest)
	if guest_entity:
		guest_entity.refresh()

	# Refresh stall visual (stock may have changed)
	if stall.tile:
		board_visual.refresh_stall(stall.tile.position)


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


func _toggle_guest_queue_overlay() -> void:
	if _queue_overlay:
		_queue_overlay.queue_free()
		_queue_overlay = null
		return

	var queue: Array = BoardSystem.guest_queue + BoardSystem.beast_queue
	if queue.is_empty():
		return

	_queue_overlay = Panel.new()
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

extends Control

## The Between-Night Hub (the interlude between levels), set at Dawn. One screen:
##
##   Top bar      floating lacquer pieces over the dawn sky: the time-of-day dial at Dawn with
##                its "Dawn / Next: Night N" tag (TimeOfDayDial), the Jade charm, and Guests on
##                the right; in the very corner the neutral system gear (SystemMenuButton) that
##                opens the pause menu, like Esc
##   Hero Station the upper-left alcove (HeroStationSlot), shown only while the run's hero has
##                a registered station
##   Kōsatsu      the upper-right wooden notice board (KosatsuBoard) announcing the act's boss,
##                posted only on the Nights before the boss's Night; click it for the boss's
##                info panel (GuestInfoModal)
##   Cloth        the foreground merchant's cloth (MerchantCloth) with the shop's offerings
##                face-up as Tall Hanafuda cards (ShopPanel), each with its jade Price seal, and
##                the Reroll token pinned to the cloth's corner; a soft shade under the cloth
##                dims the street so the cards pop
##   Deck         the deck-stack icon (bottom-left, like the Night's draw pile) with the card
##                count, kept by EventBus.deck_changed; it opens the deck view (HubDeckView),
##                where Remove Card lives. A bought card flies from its offering into it
##                (CardFlightLayer), which bumps as the card lands
##   Gong         the Next Night gong (bottom-right): lit and breathing, blank-faced, "Next
##                Night" on hover; striking it continues to the next Night
##
## The deck view, the upcoming guests (HubGuestView: the Night's bag as a 3D guest lineup, the
## act's boss at its end on the Night it arrives) and enhancement targets open as popups over
## the Hub. The Guests view is built once per Hub, as soon as the Hub is set up, and its 3D
## stage warms up offscreen while the player shops (GuestLineupStage.prewarm), so opening it
## shows the lineup at once.

signal continue_pressed

const HudCharm = preload("res://src/ui/hanafuda/hanafuda_hud_charm.gd")
const Gong = preload("res://src/ui/hanafuda/hanafuda_gong.gd")
const DeckStack = preload("res://src/ui/hanafuda/hanafuda_deck_stack.gd")
const TooltipStack = preload("res://src/ui/hanafuda/hanafuda_tooltip_stack.gd")
const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
## The Dawn dial in the top bar.
const DIAL_RADIUS: float = 25.0
## The kōsatsu's corner: right of the street, under the top bar (mirrors the Hero Station).
const NOTICE_MARGIN: Vector2 = Vector2(24.0, 92.0)

var _tier_preview_scene: PackedScene = preload("res://src/ui/overlays/tier_preview_overlay.tscn")
var _card_preview_scene: PackedScene = preload("res://src/ui/overlays/card_preview_overlay.tscn")
var _card_display_scene: PackedScene = preload("res://src/ui/components/card_display.tscn")
var deck: Array[CardInstance] = []

var next_level_id: String = ""
var guest_preview: Array = []
var hero_id: String = ""
var _shop_system: ShopSystem
var _boss_def: GuestDefinition = null
var _boss_night: int = 0
## The hovered shop offering's keyword stack.
var _card_tooltip: TooltipStack
var backdrop: ScreenBackdropProvider
var dawn_dial: TimeOfDayDial
var jade_charm: HudCharm
var menu_button: SystemMenuButton
var deck_view: HubDeckView
var guest_view: HubGuestView
## The kōsatsu boss notice (posted before the boss's Night) and the info panel it opens.
var boss_notice: KosatsuBoard
var guest_info: GuestInfoModal
var _shop_panel: ShopPanel
## Bought cards flying into the deck icon (over the cloth and the icon, under the popups).
var card_flights: CardFlightLayer
var _continue_sent: bool = false

@onready var top_row: HBoxContainer = $TopBar/TopRow
@onready var action_row: HBoxContainer = $TopBar/TopRow/ActionRow
@onready var merchant_cloth: MerchantCloth = $MerchantCloth
@onready var shop_area: VBoxContainer = $MerchantCloth/ShopArea
@onready var hero_station: HeroStationSlot = $HeroStation
@onready var view_guests_button: Button = $TopBar/TopRow/ActionRow/ViewGuestsButton
## The deck-stack icon (opens the deck view).
@onready var deck_stack: DeckStack = $DeckStack
## The Next Night gong (it is the Continue control).
@onready var continue_button: Gong = $NextNightGong

@onready var enhancement_popup: Panel = $EnhancementPopup
@onready var enhancement_grid: HFlowContainer = \
		$EnhancementPopup/MarginContainer/VBoxContainer/ScrollContainer/EnhancementGrid
@onready var enhancement_title: Label = $EnhancementPopup/MarginContainer/VBoxContainer/EnhancementTitle
@onready var cancel_enhancement_button: Button = $EnhancementPopup/MarginContainer/VBoxContainer/CancelEnhancementButton


func _ready() -> void:
	backdrop = ScreenRouter.create_backdrop(ScreenBackdropProvider.MOOD_DAWN, {"show_archway": false})
	backdrop.name = "Backdrop"
	add_child(backdrop)
	move_child(backdrop, 0)
	_build_top_bar()
	_build_boss_notice()
	_build_card_flights()
	_build_popups()
	continue_button.face_text = ""
	continue_button.hover_label = tr("UI_HUB_NEXT_NIGHT")
	continue_button.set_turn_state(0, true)  # lit and breathing: strike it to start the Night
	continue_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	continue_button.pressed.connect(_on_continue_pressed)
	view_guests_button.pressed.connect(open_guest_view)
	deck_stack.clickable = true
	deck_stack.tooltip_text = tr("UI_HUB_VIEW_DECK")
	deck_stack.pressed.connect(open_deck_view)
	cancel_enhancement_button.pressed.connect(_on_cancel_enhancement_pressed)

	EventBus.tokens_changed.connect(_on_tokens_changed)
	EventBus.deck_changed.connect(_on_deck_changed)
	EventBus.tier_preview_requested.connect(_on_tier_preview_requested)
	EventBus.card_preview_requested.connect(_on_card_preview_requested)
	EventBus.unit_preview_requested.connect(_on_unit_preview_requested)
	_update_token_display()
	_card_tooltip = TooltipStack.new()
	_card_tooltip.name = "CardTooltip"
	_card_tooltip.visible = false
	add_child(_card_tooltip)
	_apply_setup()


func setup(level_id: String, guests: Array, player_deck: Array[CardInstance] = [], p_hero_id: String = "") -> void:
	next_level_id = level_id
	guest_preview = guests
	deck = player_deck
	hero_id = p_hero_id
	if p_hero_id != "":
		_shop_system = ShopSystem.new()
		_shop_system.setup(p_hero_id)
	if is_node_ready():
		_update_token_display()
		_apply_setup()


## The act's upcoming boss (rolled at run start) and the Night it comes: announced on the
## kōsatsu before that Night, at the end of the Guests lineup on it. null = no boss.
func set_boss_preview(boss: GuestDefinition, night: int) -> void:
	_boss_def = boss
	_boss_night = night
	if is_node_ready():
		_update_boss_notice()
		_prepare_guest_view()


func _apply_setup() -> void:
	_update_dial()
	_update_boss_notice()
	_update_deck_count()
	if _shop_system and _shop_panel == null:
		_setup_shop_panel()
	_mount_hero_station()
	_prepare_guest_view()


# =============================================================================
# Layout
# =============================================================================

func _build_top_bar() -> void:
	dawn_dial = TimeOfDayDial.new()
	dawn_dial.name = "DawnDial"
	dawn_dial.radius = DIAL_RADIUS
	dawn_dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dawn_dial.set_phase(TimeOfDayDial.Phase.DAWN, false)
	dawn_dial.title_text = tr("UI_HUB_DAWN")
	top_row.add_child(dawn_dial)
	top_row.move_child(dawn_dial, 0)
	jade_charm = HudCharm.new()
	jade_charm.name = "JadeCharm"
	jade_charm.kind = "jade"
	jade_charm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	jade_charm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(jade_charm)
	top_row.move_child(jade_charm, 1)
	OverlayTheme.style_button(view_guests_button, OverlayTheme.ButtonKind.LACQUER)
	view_guests_button.add_theme_font_override("font", Style.font("bold"))
	view_guests_button.add_theme_font_size_override("font_size", 17)
	view_guests_button.add_theme_color_override("font_color", OverlayTheme.TEXT)
	view_guests_button.add_theme_color_override("font_hover_color", Color.WHITE)
	view_guests_button.custom_minimum_size.y = 44.0
	view_guests_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	view_guests_button.text = tr("UI_HUB_VIEW_GUESTS")
	menu_button = SystemMenuButton.new()
	menu_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_button.pressed.connect(ScreenRouter.open_pause_menu)
	action_row.add_child(menu_button)


func _build_boss_notice() -> void:
	boss_notice = KosatsuBoard.new()
	boss_notice.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	boss_notice.offset_left = -NOTICE_MARGIN.x - KosatsuBoard.BOARD_SIZE.x
	boss_notice.offset_right = -NOTICE_MARGIN.x
	boss_notice.offset_top = NOTICE_MARGIN.y
	boss_notice.offset_bottom = NOTICE_MARGIN.y + KosatsuBoard.BOARD_SIZE.y
	boss_notice.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	boss_notice.pressed.connect(open_boss_notice)
	add_child(boss_notice)
	move_child(boss_notice, hero_station.get_index() + 1)


func _build_card_flights() -> void:
	card_flights = CardFlightLayer.new()
	add_child(card_flights)
	move_child(card_flights, continue_button.get_index() + 1)


func _build_popups() -> void:
	deck_view = HubDeckView.new()
	add_child(deck_view)
	guest_view = HubGuestView.new()
	add_child(guest_view)
	guest_info = GuestInfoModal.new()
	add_child(guest_info)
	enhancement_popup.hide()
	enhancement_popup.add_to_group(PauseGate.MODAL_GROUP)  # Esc doesn't pause over it
	enhancement_popup.add_theme_stylebox_override("panel", OverlayTheme.panel_style())
	OverlayTheme.style_label(enhancement_title, "display", 26, Style.CHAMPAGNE)
	OverlayTheme.style_button(cancel_enhancement_button, OverlayTheme.ButtonKind.LACQUER)
	cancel_enhancement_button.add_theme_font_override("font", Style.font("bold"))
	cancel_enhancement_button.add_theme_color_override("font_color", OverlayTheme.TEXT)
	cancel_enhancement_button.text = tr("UI_HUB_CANCEL")
	cancel_enhancement_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cancel_enhancement_button.custom_minimum_size = Vector2(180.0, 42.0)


## The "Night N" that comes next (its level_number; 0 before setup()).
func get_next_night() -> int:
	var level_def = ContentRegistry.get_definition("levels", next_level_id) if next_level_id != "" else null
	return level_def.level_number if level_def else 0


## The dial at Dawn, its seal and tag naming the Night that comes next.
func _update_dial() -> void:
	var night := get_next_night()
	dawn_dial.set_night_number(night)
	dawn_dial.caption_text = tr("UI_HUB_NEXT_NIGHT_NUMBER").format({"night": night}) if night > 0 else ""


func _update_token_display() -> void:
	jade_charm.value = GameManager.tokens


func _update_deck_count() -> void:
	deck_stack.count = deck.size()


## The Hero Station shows only while the hero has a station to show.
func _mount_hero_station() -> void:
	hero_station.mount_station(StringName(hero_id))
	hero_station.visible = not hero_station.is_empty()


func _setup_shop_panel() -> void:
	_shop_panel = ShopPanel.new()
	_shop_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	shop_area.add_child(_shop_panel)
	_shop_panel.setup(_shop_system)
	merchant_cloth.pin_to_corner(_shop_panel.reroll_button)
	_shop_panel.enhancement_buy_requested.connect(_on_enhancement_buy_requested)
	_shop_panel.card_bought.connect(_on_card_bought)
	_shop_panel.offering_hover_changed.connect(_on_offering_hover)


## The shop's offerings on the cloth (null before setup() with a hero).
func get_shop_panel() -> ShopPanel:
	return _shop_panel


# =============================================================================
# Popups
# =============================================================================

func open_deck_view() -> void:
	deck_view.open_deck(deck, _shop_system)


func open_guest_view() -> void:
	guest_view.open_guests(guest_preview, _boss_def, _boss_night, get_next_night())


## Sets up the coming Night's lineup ahead of the first open (re-run when the boss preview
## arrives after setup(); unchanged entries are kept as built) and warms its 3D stage offscreen
## once the Hub is on screen.
func _prepare_guest_view() -> void:
	if guest_view == null or next_level_id == "":
		return
	guest_view.prepare_guests(guest_preview, _boss_def, _boss_night, get_next_night())
	if ScreenRouter.is_transitioning():
		# not while the screen transition into the Hub plays: it would stutter
		if not ScreenRouter.transition_finished.is_connected(_on_transition_finished):
			ScreenRouter.transition_finished.connect(_on_transition_finished, CONNECT_ONE_SHOT)
	else:
		guest_view.prewarm()


func _on_transition_finished(_kind: int, _to_screen: StringName) -> void:
	guest_view.prewarm()


## The kōsatsu was clicked: the boss's info panel, on its own (no 3D lineup).
func open_boss_notice() -> void:
	if _boss_def:
		guest_info.open_entry(GuestLineupEntry.new(_boss_def, 1, true), _boss_night)


## Posts the kōsatsu before the boss's Night; takes it down on that Night and after.
func _update_boss_notice() -> void:
	if boss_notice:
		boss_notice.set_notice(_boss_def, _boss_night, get_next_night())


## Rows of the hovered offering's keyword stack on screen (empty when hidden).
func get_card_tooltip_rows() -> Array:
	return _card_tooltip.rows() if _card_tooltip and _card_tooltip.visible else []


func _on_offering_hover(slot: ShopSlot, hovered: bool) -> void:
	var rows: Array = []
	if hovered and slot.get_card():
		rows = HanafudaCardAdapter.tooltip_rows(slot.get_card())
	elif hovered and slot.get_enhancement():
		var enhancement := slot.get_enhancement()
		rows = [[enhancement.get_display_name(), enhancement.get_description().replace("\n", " ")]]
	_card_tooltip.visible = not rows.is_empty()
	if rows.is_empty():
		return
	_card_tooltip.set_rows(rows)
	var rect := slot.get_card_global_rect()
	rect.position -= get_global_rect().position
	_card_tooltip.place_beside(rect, Rect2(Vector2.ZERO, get_viewport_rect().size))


func _on_enhancement_buy_requested(slot_index: int) -> void:
	var enhancement := _shop_system.begin_enhancement_purchase(slot_index)
	if enhancement == null:
		return
	_shop_panel.refresh()
	_update_enhancement_card_list(enhancement)
	enhancement_popup.show()


func _update_enhancement_card_list(enhancement: EnhancementDefinition) -> void:
	for child in enhancement_grid.get_children():
		child.queue_free()

	enhancement_title.text = tr("UI_HUB_APPLY_TITLE").format({"name": enhancement.get_display_name()})

	var eligible := _shop_system.get_eligible_cards(enhancement)

	if eligible.is_empty():
		var label := Label.new()
		label.text = tr("UI_HUB_NO_ELIGIBLE")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		enhancement_grid.add_child(label)
		return

	var sorted := eligible.duplicate()
	sorted.sort_custom(func(a, b): return a.definition.id < b.definition.id)

	for card in sorted:
		var card_display := _card_display_scene.instantiate() as CardDisplay
		enhancement_grid.add_child(card_display)
		card_display.setup(card)
		card_display.mouse_filter = Control.MOUSE_FILTER_STOP
		card_display.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card_display.gui_input.connect(_on_enhancement_card_input.bind(card))


func _on_enhancement_card_input(event: InputEvent, card: CardInstance) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _shop_system.complete_enhancement_purchase(card):
			enhancement_popup.hide()
			_shop_panel.refresh()


func _on_cancel_enhancement_pressed() -> void:
	_shop_system.cancel_enhancement_purchase()
	enhancement_popup.hide()
	_shop_panel.refresh()


func _on_continue_pressed() -> void:
	## The gong is struck once: the Night is on its way (the transition takes it from here).
	if _continue_sent:
		return
	_continue_sent = true
	backdrop.pulse_lanterns(1.0)
	continue_pressed.emit()


## The deck icon follows the run's deck (bought, removed, any other source).
func _on_deck_changed(_deck: Array[CardInstance]) -> void:
	_update_deck_count()


## A bought card flies from its offering into the deck icon (the count ticks up as it lands).
func _on_card_bought(slot: ShopSlot, card: CardInstance) -> void:
	card_flights.fly_card(card, slot.get_card_global_rect(), deck_stack)


func _on_tokens_changed(_old_value: int, _new_value: int) -> void:
	_update_token_display()
	deck_view.refresh_actions()


func _on_tier_preview_requested(stall_def: StallDefinition, current_tier: int) -> void:
	var overlay = _tier_preview_scene.instantiate()
	add_child(overlay)
	overlay.setup(stall_def, current_tier)


func _on_card_preview_requested(card: CardInstance) -> void:
	var overlay = _card_preview_scene.instantiate()
	add_child(overlay)
	overlay.setup_card(card)


func _on_unit_preview_requested(guest_def: GuestDefinition) -> void:
	var overlay = _card_preview_scene.instantiate()
	add_child(overlay)
	overlay.setup_unit(guest_def)


func _exit_tree() -> void:
	if EventBus.tokens_changed.is_connected(_on_tokens_changed):
		EventBus.tokens_changed.disconnect(_on_tokens_changed)
	if EventBus.deck_changed.is_connected(_on_deck_changed):
		EventBus.deck_changed.disconnect(_on_deck_changed)
	if ScreenRouter.transition_finished.is_connected(_on_transition_finished):
		ScreenRouter.transition_finished.disconnect(_on_transition_finished)
	if EventBus.tier_preview_requested.is_connected(_on_tier_preview_requested):
		EventBus.tier_preview_requested.disconnect(_on_tier_preview_requested)
	if EventBus.card_preview_requested.is_connected(_on_card_preview_requested):
		EventBus.card_preview_requested.disconnect(_on_card_preview_requested)
	if EventBus.unit_preview_requested.is_connected(_on_unit_preview_requested):
		EventBus.unit_preview_requested.disconnect(_on_unit_preview_requested)

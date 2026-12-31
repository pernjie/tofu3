extends Control

## The Between-Night Hub (the interlude between levels), set at Dawn. One screen:
##
##   Top bar      floating lacquer pieces over the dawn sky: the "Dawn" tag with the coming
##                Night's stamp, the Jade charm, the act's Boss preview pill (set_boss_preview:
##                hover for the boss's needs and ability, click for its full guest card), and
##                Guests / Deck / Remove Card / Menu (the pause menu) on the right
##   Hero Station the upper-left alcove (HeroStationSlot): empty until a hero-specific station
##                is registered for the run's hero
##   Cloth        the foreground merchant's cloth (MerchantCloth) with the shop's offerings
##                face-up as Tall Hanafuda cards (ShopPanel), their Jade price tags and Reroll
##   Gong         the Next Night gong (bottom-right): striking it continues to the next Night
##
## Guests, deck, card removal and enhancement targets open as popups over the Hub.

signal continue_pressed

const BossBadge = preload("res://src/ui/hanafuda/hanafuda_boss_badge.gd")
const TooltipStack = preload("res://src/ui/hanafuda/hanafuda_tooltip_stack.gd")
const NightStamp = preload("res://src/ui/hanafuda/hanafuda_night_stamp.gd")
const HudCharm = preload("res://src/ui/hanafuda/hanafuda_hud_charm.gd")
const Gong = preload("res://src/ui/hanafuda/hanafuda_gong.gd")
const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const TAG_FILL: Color = Color(0.098, 0.071, 0.094, 0.88)

var _card_display_scene: PackedScene = preload("res://src/ui/components/card_display.tscn")
var _tier_preview_scene: PackedScene = preload("res://src/ui/overlays/tier_preview_overlay.tscn")
var _card_preview_scene: PackedScene = preload("res://src/ui/overlays/card_preview_overlay.tscn")
var deck: Array[CardInstance] = []

var next_level_id: String = ""
var guest_preview: Array = []
var hero_id: String = ""
var _shop_system: ShopSystem
## The Boss preview pill in the header, and its hover tooltip.
var boss_badge: BossBadge
var _boss_tooltip: TooltipStack
var _boss_def: GuestDefinition = null
var _boss_night: int = 0
## The hovered shop offering's keyword stack.
var _card_tooltip: TooltipStack
var backdrop: ScreenBackdropProvider
var night_stamp: NightStamp
var jade_charm: HudCharm
var _continue_sent: bool = false

@onready var title_label: Label = $TopBar/TopRow/HeaderTag/HeaderContainer/TitleLabel
@onready var header_tag: PanelContainer = $TopBar/TopRow/HeaderTag
@onready var top_row: HBoxContainer = $TopBar/TopRow
@onready var shop_area: VBoxContainer = $MerchantCloth/ShopArea
@onready var hero_station: HeroStationSlot = $HeroStation

@onready var view_guests_button: Button = $TopBar/TopRow/ActionRow/ViewGuestsButton
@onready var view_deck_button: Button = $TopBar/TopRow/ActionRow/ViewDeckButton
@onready var remove_card_button: Button = $TopBar/TopRow/ActionRow/RemoveCardButton
@onready var pause_button: Button = $TopBar/TopRow/ActionRow/PauseButton
## The Next Night gong (it is the Continue control).
@onready var continue_button: Gong = $NextNightGong

@onready var deck_popup: Panel = $DeckPopup
@onready var deck_grid: HFlowContainer = $DeckPopup/MarginContainer/VBoxContainer/ScrollContainer/DeckGrid
@onready var deck_title: Label = $DeckPopup/MarginContainer/VBoxContainer/DeckTitle
@onready var close_deck_button: Button = $DeckPopup/MarginContainer/VBoxContainer/CloseDeckButton

@onready var remove_popup: Panel = $RemoveCardPopup
@onready var remove_grid: HFlowContainer = $RemoveCardPopup/MarginContainer/VBoxContainer/ScrollContainer/RemoveGrid
@onready var remove_title: Label = $RemoveCardPopup/MarginContainer/VBoxContainer/RemoveTitle
@onready var cancel_remove_button: Button = $RemoveCardPopup/MarginContainer/VBoxContainer/CancelRemoveButton

@onready var guest_popup: Panel = $GuestPopup
@onready var guest_grid: HFlowContainer = $GuestPopup/MarginContainer/VBoxContainer/ScrollContainer/GuestGrid
@onready var guest_title: Label = $GuestPopup/MarginContainer/VBoxContainer/GuestTitle
@onready var close_guests_button: Button = $GuestPopup/MarginContainer/VBoxContainer/CloseGuestsButton

@onready var enhancement_popup: Panel = $EnhancementPopup
@onready var enhancement_grid: HFlowContainer = \
		$EnhancementPopup/MarginContainer/VBoxContainer/ScrollContainer/EnhancementGrid
@onready var enhancement_title: Label = $EnhancementPopup/MarginContainer/VBoxContainer/EnhancementTitle
@onready var cancel_enhancement_button: Button = $EnhancementPopup/MarginContainer/VBoxContainer/CancelEnhancementButton

var _shop_panel: ShopPanel


func _ready() -> void:
	backdrop = ScreenRouter.create_backdrop(ScreenBackdropProvider.MOOD_DAWN, {"show_archway": false})
	backdrop.name = "Backdrop"
	add_child(backdrop)
	move_child(backdrop, 0)
	_build_top_bar()
	_style_popups()
	continue_button.face_text = tr("UI_HUB_NEXT_NIGHT")
	continue_button.set_turn_state(0, true)  # lit and breathing: strike it to start the Night
	continue_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	continue_button.pressed.connect(_on_continue_pressed)
	view_guests_button.pressed.connect(_on_view_guests_pressed)
	view_deck_button.pressed.connect(_on_view_deck_pressed)
	remove_card_button.pressed.connect(_on_remove_card_requested)
	pause_button.pressed.connect(_on_pause_pressed)
	close_deck_button.pressed.connect(_on_close_deck_pressed)
	close_guests_button.pressed.connect(_on_close_guests_pressed)
	cancel_remove_button.pressed.connect(_on_cancel_remove_pressed)
	cancel_enhancement_button.pressed.connect(_on_cancel_enhancement_pressed)
	for popup: Panel in [deck_popup, guest_popup, remove_popup, enhancement_popup]:
		popup.hide()
		popup.add_to_group(PauseGate.MODAL_GROUP)  # Esc doesn't pause over an open popup

	EventBus.tokens_changed.connect(_on_tokens_changed)
	EventBus.tier_preview_requested.connect(_on_tier_preview_requested)
	EventBus.card_preview_requested.connect(_on_card_preview_requested)
	EventBus.unit_preview_requested.connect(_on_unit_preview_requested)
	_update_token_display()
	_setup_boss_badge()
	_card_tooltip = TooltipStack.new()
	_card_tooltip.name = "CardTooltip"
	_card_tooltip.visible = false
	add_child(_card_tooltip)

	if next_level_id != "":
		_update_title()
	if _shop_system:
		_setup_shop_panel()
	_update_remove_button()
	hero_station.mount_station(StringName(hero_id))


func setup(level_id: String, guests: Array, player_deck: Array[CardInstance] = [], p_hero_id: String = "") -> void:
	next_level_id = level_id
	guest_preview = guests
	deck = player_deck
	hero_id = p_hero_id

	# Create shop system
	if p_hero_id != "":
		_shop_system = ShopSystem.new()
		_shop_system.setup(p_hero_id)

	if is_node_ready():
		_update_title()
		_update_token_display()
		_setup_shop_panel()
		_update_remove_button()
		hero_station.mount_station(StringName(hero_id))


# =============================================================================
# Layout
# =============================================================================

func _build_top_bar() -> void:
	var tag := OverlayTheme.tinted_panel_style(TAG_FILL, Style.ANTIQUE_BRONZE, 2, 0.0)
	tag.set_corner_radius_all(5)
	tag.shadow_size = 6
	tag.content_margin_left = 16.0
	tag.content_margin_right = 12.0
	tag.content_margin_top = 4.0
	tag.content_margin_bottom = 4.0
	header_tag.add_theme_stylebox_override("panel", tag)
	OverlayTheme.style_label(title_label, "display", 28, Style.CHAMPAGNE)
	title_label.text = tr("UI_HUB_DAWN")
	night_stamp = NightStamp.new()
	night_stamp.name = "NightStamp"
	night_stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	night_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.get_parent().add_child(night_stamp)
	jade_charm = HudCharm.new()
	jade_charm.name = "JadeCharm"
	jade_charm.kind = "jade"
	jade_charm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(jade_charm)
	top_row.move_child(jade_charm, header_tag.get_index() + 1)
	jade_charm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var actions: Array = [
		[view_guests_button, "UI_HUB_VIEW_GUESTS", OverlayTheme.ButtonKind.LACQUER],
		[view_deck_button, "UI_HUB_VIEW_DECK", OverlayTheme.ButtonKind.LACQUER],
		[remove_card_button, "UI_HUB_REMOVE_CARD", OverlayTheme.ButtonKind.CRIMSON],
		[pause_button, "UI_HUB_MENU", OverlayTheme.ButtonKind.LACQUER],
	]
	for entry: Array in actions:
		var button: Button = entry[0]
		_style_button(button, entry[2], 17)
		button.custom_minimum_size.y = 44.0
		button.text = tr(entry[1]).format({"price": ShopSystem.REMOVE_CARD_COST})
	# The Menu button is an icon (three lacquer bars); its name is the tooltip.
	pause_button.tooltip_text = pause_button.text
	pause_button.text = ""
	var icon := Control.new()
	icon.name = "MenuIcon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.draw.connect(_draw_menu_icon.bind(icon))
	pause_button.add_child(icon)


func _draw_menu_icon(icon: Control) -> void:
	var c := icon.size * 0.5
	for i in 3:
		var y := c.y + (i - 1) * 7.0
		icon.draw_line(Vector2(c.x - 9.0, y), Vector2(c.x + 9.0, y), OverlayTheme.TEXT, 2.5, true)


## Lacquer popups with champagne titles and themed buttons (their CardDisplay grids keep
## their own look).
func _style_popups() -> void:
	for popup: Panel in [deck_popup, guest_popup, remove_popup, enhancement_popup]:
		popup.add_theme_stylebox_override("panel", OverlayTheme.panel_style())
	for title: Label in [deck_title, guest_title, remove_title, enhancement_title]:
		OverlayTheme.style_label(title, "display", 26, Style.CHAMPAGNE)
	for entry: Array in [[close_deck_button, "UI_HUB_CLOSE"], [close_guests_button, "UI_HUB_CLOSE"],
			[cancel_remove_button, "UI_HUB_CANCEL"], [cancel_enhancement_button, "UI_HUB_CANCEL"]]:
		var button: Button = entry[0]
		_style_button(button, OverlayTheme.ButtonKind.LACQUER, 18)
		button.text = tr(entry[1])
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.custom_minimum_size = Vector2(180.0, 42.0)


func _style_button(button: Button, kind: OverlayTheme.ButtonKind, font_size: int) -> void:
	OverlayTheme.style_button(button, kind)
	button.add_theme_font_override("font", Style.font("bold"))
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", OverlayTheme.TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(OverlayTheme.TEXT_MUTED, 0.6))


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


func set_boss_preview(boss: GuestDefinition, night: int) -> void:
	## The act's upcoming boss (rolled at run start) and the Night it comes; null hides the pill.
	_boss_def = boss
	_boss_night = night
	if boss_badge:
		boss_badge.set_boss(boss, night)


func _setup_boss_badge() -> void:
	boss_badge = BossBadge.new()
	boss_badge.name = "BossBadge"
	boss_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(boss_badge)
	top_row.move_child(boss_badge, jade_charm.get_index() + 1)
	boss_badge.set_boss(_boss_def, _boss_night)
	boss_badge.hover_changed.connect(_on_boss_hover)
	boss_badge.pressed.connect(_on_boss_pressed)
	_boss_tooltip = TooltipStack.new()
	_boss_tooltip.name = "BossTooltip"
	_boss_tooltip.visible = false
	add_child(_boss_tooltip)


## Rows of the Boss tooltip on screen (empty when hidden).
func get_boss_tooltip_rows() -> Array:
	return _boss_tooltip.rows() if _boss_tooltip and _boss_tooltip.visible else []


func _on_boss_hover(hovered: bool) -> void:
	var rows := boss_badge.get_tooltip_rows() if hovered else []
	_boss_tooltip.visible = not rows.is_empty()
	if rows.is_empty():
		return
	_boss_tooltip.set_rows(rows)
	var rect := Rect2(boss_badge.get_global_rect().position - get_global_rect().position, boss_badge.size)
	_boss_tooltip.place_below(rect, Rect2(Vector2.ZERO, get_viewport_rect().size))


func _on_boss_pressed() -> void:
	if _boss_def:
		_on_unit_preview_requested(_boss_def)


func _update_title() -> void:
	var level_def = ContentRegistry.get_definition("levels", next_level_id)
	if level_def:
		night_stamp.night = level_def.level_number


func _update_token_display() -> void:
	jade_charm.value = GameManager.tokens


func _setup_shop_panel() -> void:
	if not _shop_system:
		return

	_shop_panel = ShopPanel.new()
	_shop_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	shop_area.add_child(_shop_panel)
	_shop_panel.setup(_shop_system)
	_shop_panel.enhancement_buy_requested.connect(_on_enhancement_buy_requested)
	_shop_panel.offering_hover_changed.connect(_on_offering_hover)


func _update_guest_list() -> void:
	for child in guest_grid.get_children():
		child.queue_free()

	guest_title.text = tr("UI_HUB_GUESTS_TITLE").format({"count": guest_preview.size()})

	for guest_def in guest_preview:
		var card_display := _card_display_scene.instantiate() as CardDisplay
		guest_grid.add_child(card_display)
		card_display.setup_unit(guest_def)


func _update_deck_list() -> void:
	for child in deck_grid.get_children():
		child.queue_free()

	deck_title.text = tr("UI_HUB_DECK_TITLE").format({"count": deck.size()})

	var sorted_deck = deck.duplicate()
	sorted_deck.sort_custom(func(a, b): return a.definition.id < b.definition.id)

	for card in sorted_deck:
		var card_display := _card_display_scene.instantiate() as CardDisplay
		deck_grid.add_child(card_display)
		card_display.setup(card)


func _on_view_guests_pressed() -> void:
	_update_guest_list()
	guest_popup.show()


func _on_close_guests_pressed() -> void:
	guest_popup.hide()


func _on_view_deck_pressed() -> void:
	_update_deck_list()
	deck_popup.show()


func _on_close_deck_pressed() -> void:
	deck_popup.hide()


func _on_remove_card_requested() -> void:
	if _shop_system == null or not _shop_system.can_remove_card():
		return
	_update_remove_card_list()
	remove_popup.show()


## Remove Card in the top bar: its Price while available, "Card Removed" once used.
func _update_remove_button() -> void:
	remove_card_button.visible = _shop_system != null
	if _shop_system == null:
		return
	if _shop_system.has_removed_card():
		remove_card_button.text = tr("UI_HUB_CARD_REMOVED")
		remove_card_button.disabled = true
	else:
		remove_card_button.text = tr("UI_HUB_REMOVE_CARD").format({"price": ShopSystem.REMOVE_CARD_COST})
		remove_card_button.disabled = not _shop_system.can_remove_card()


func _update_remove_card_list() -> void:
	for child in remove_grid.get_children():
		child.queue_free()

	remove_title.text = tr("UI_HUB_REMOVE_TITLE").format({"price": ShopSystem.REMOVE_CARD_COST})

	var sorted_deck := deck.duplicate()
	sorted_deck.sort_custom(func(a, b): return a.definition.id < b.definition.id)

	for card in sorted_deck:
		var card_display := _card_display_scene.instantiate() as CardDisplay
		remove_grid.add_child(card_display)
		card_display.setup(card)
		card_display.mouse_filter = Control.MOUSE_FILTER_STOP
		card_display.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card_display.gui_input.connect(_on_remove_card_input.bind(card, card_display))


func _on_remove_card_input(event: InputEvent, card: CardInstance, card_display: CardDisplay) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _shop_system.remove_card(card):
			deck.erase(card)
			remove_popup.hide()
			_update_remove_button()


func _on_cancel_remove_pressed() -> void:
	remove_popup.hide()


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


func _on_pause_pressed() -> void:
	var gate: PauseGate = ScreenRouter.pause_gate
	if gate and gate.can_open():
		gate.open()


func _on_tokens_changed(_old_value: int, _new_value: int) -> void:
	_update_token_display()
	_update_remove_button()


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
	if EventBus.tier_preview_requested.is_connected(_on_tier_preview_requested):
		EventBus.tier_preview_requested.disconnect(_on_tier_preview_requested)
	if EventBus.card_preview_requested.is_connected(_on_card_preview_requested):
		EventBus.card_preview_requested.disconnect(_on_card_preview_requested)
	if EventBus.unit_preview_requested.is_connected(_on_unit_preview_requested):
		EventBus.unit_preview_requested.disconnect(_on_unit_preview_requested)

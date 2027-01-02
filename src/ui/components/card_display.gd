class_name CardDisplay
extends Control

## Pure visual card display. No interaction, no signals.
## Used by ShopSlot, DeckViewer, DiscoverOverlay and the preview overlays.

const CARD_SIZE := Vector2(160, 220)
const BORDER_WIDTH := 2
const ICON_HEIGHT := 50
const NAME_FONT_SIZE := 16
const DESC_FONT_SIZE := 11
const DESC_MIN_FONT_SIZE := 8
const STATS_FONT_SIZE := 11

const RARITY_COLORS := {
	"common": Color(0.5, 0.5, 0.5),
	"rare": Color(0.3, 0.5, 0.9),
	"epic": Color(0.6, 0.3, 0.8),
	"legendary": Color(0.9, 0.7, 0.2),
}

const CORNER_RADIUS := 6
const PADDING_H := 8
const PADDING_V := 6
const TYPE_FONT_SIZE := 10

const CHANGED_COLOR := Color(0.3, 0.9, 0.3)  # Green highlight for changed stats

var _card: CardInstance
var _pending_unit: GuestDefinition
var _display_scale: float = 1.0

@onready var _panel: Panel = $Panel
@onready var _vbox: VBoxContainer = $Panel/VBox
@onready var _icon_area: TextureRect = $Panel/VBox/IconArea
@onready var _name_label: Label = $Panel/VBox/NameLabel
@onready var _separator: HSeparator = $Panel/VBox/Separator
@onready var _needs_row: HBoxContainer = $Panel/VBox/NeedsRow
@onready var _stats_box: VBoxContainer = $Panel/VBox/StatsBox
@onready var _description_label: Label = $Panel/VBox/DescriptionLabel
@onready var _enhancement_label: Label = $Panel/VBox/EnhancementLabel
@onready var _type_label: Label = $Panel/VBox/TypeLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_mouse_ignore_recursive(self)
	custom_minimum_size = CARD_SIZE
	if _pending_unit:
		_apply_unit_common(_pending_unit)
		_build_needs_row(_pending_unit)
		_auto_scale_description()
		_pending_unit = null


func _set_mouse_ignore_recursive(node: Node) -> void:
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_set_mouse_ignore_recursive(child)


func set_display_scale(s: float) -> void:
	## Render the card at s× native size with crisp text.
	_display_scale = s
	custom_minimum_size = CARD_SIZE * s
	_icon_area.custom_minimum_size = Vector2(0, ICON_HEIGHT * s)
	_vbox.offset_left = PADDING_H * s
	_vbox.offset_top = PADDING_V * s
	_vbox.offset_right = -PADDING_H * s
	_vbox.offset_bottom = -PADDING_V * s
	_name_label.add_theme_font_size_override("font_size", roundi(NAME_FONT_SIZE * s))
	_type_label.add_theme_font_size_override("font_size", roundi(TYPE_FONT_SIZE * s))
	_description_label.add_theme_font_size_override("font_size", roundi(DESC_FONT_SIZE * s))


func setup(card: CardInstance) -> void:
	_card = card
	var def := card.definition
	_apply_common(def)
	_build_stall_stats(def, card)
	_update_enhancement_label(card)
	_auto_scale_description()


func setup_for_tier(stall_def: StallDefinition, tier_index: int) -> void:
	## Render this card showing a specific tier's stats.
	## tier_index is 0-based. Highlights stats that changed from previous tier.
	if stall_def.tiers.is_empty():
		return

	tier_index = clampi(tier_index, 0, stall_def.tiers.size() - 1)
	var tier := stall_def.tiers[tier_index]
	var prev_tier: StallTierData = stall_def.tiers[tier_index - 1] if tier_index > 0 else null

	_apply_common_from_def(stall_def, tier)
	_build_tier_stats(stall_def, tier, prev_tier)
	_auto_scale_description()


func setup_unit(guest_def: GuestDefinition) -> void:
	if not is_node_ready():
		_pending_unit = guest_def
		return
	_apply_unit_common(guest_def)
	_build_needs_row(guest_def)
	_auto_scale_description()


func _apply_unit_common(guest_def: GuestDefinition) -> void:
	_enhancement_label.visible = false
	_name_label.text = guest_def.get_display_name()
	_description_label.text = guest_def.get_description()

	# Icon
	if guest_def.icon_path and ResourceLoader.exists(guest_def.icon_path):
		_icon_area.texture = load(guest_def.icon_path)
		_icon_area.visible = true
	else:
		_icon_area.visible = false

	# Rarity border
	var style := _panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	var border_color: Color = RARITY_COLORS.get(guest_def.rarity, RARITY_COLORS["common"])
	style.border_color = border_color
	var bw := roundi(BORDER_WIDTH * _display_scale)
	style.border_width_left = bw
	style.border_width_top = bw
	style.border_width_right = bw
	style.border_width_bottom = bw
	var cr := roundi(CORNER_RADIUS * _display_scale)
	style.corner_radius_top_left = cr
	style.corner_radius_top_right = cr
	style.corner_radius_bottom_right = cr
	style.corner_radius_bottom_left = cr
	_panel.add_theme_stylebox_override("panel", style)

	# Type badge
	if guest_def.is_boss:
		_type_label.text = "Boss"
	elif guest_def.is_mythical_beast:
		_type_label.text = "Beast"
	else:
		_type_label.text = "Guest"

	# Hide stall stats
	_stats_box.visible = false


const MODEL_LABELS := {
	"product": "Stocked",
	"service": "Service",
	"bulk_service": "Crowd",
}

const NEED_LABELS := {
	"food": "Food",
	"joy": "Joy",
	"interact": "Encounters",
}

func _build_needs_row(guest_def: GuestDefinition) -> void:
	for child in _needs_row.get_children():
		child.queue_free()

	var font_size := roundi(STATS_FONT_SIZE * _display_scale)

	# Need type pairs
	for need_type in guest_def.base_needs:
		var amount: int = guest_def.base_needs[need_type]
		var label := Label.new()
		label.text = "%s %d" % [NEED_LABELS.get(need_type, need_type.capitalize()), amount]
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", font_size)
		label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.65))
		_needs_row.add_child(label)

	# Money
	if guest_def.base_money > 0:
		var money_label := Label.new()
		money_label.text = "1 Coin" if guest_def.base_money == 1 else "%d Coins" % guest_def.base_money
		money_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		money_label.add_theme_font_size_override("font_size", font_size)
		money_label.add_theme_color_override("font_color", Color(0.9, 0.8, 0.4))
		_needs_row.add_child(money_label)

	_needs_row.visible = _needs_row.get_child_count() > 0


func _update_enhancement_label(card: CardInstance) -> void:
	if card.enhancements.is_empty():
		_enhancement_label.visible = false
		return
	var names: Array[String] = []
	for enh in card.enhancements:
		names.append(enh.get_display_name())
	_enhancement_label.text = ", ".join(names)
	_enhancement_label.visible = true


func _apply_common(def: CardDefinition) -> void:
	_needs_row.visible = false
	_enhancement_label.visible = false

	# Name
	_name_label.text = def.get_display_name()

	# Description
	_description_label.text = def.get_description()

	# Icon
	if def.icon_path and ResourceLoader.exists(def.icon_path):
		_icon_area.texture = load(def.icon_path)
		_icon_area.visible = true
	else:
		_icon_area.visible = false

	# Rarity border (scaled for crisp rendering at display_scale)
	var style := _panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	var border_color: Color = RARITY_COLORS.get(def.rarity, RARITY_COLORS["common"])
	style.border_color = border_color
	var bw := roundi(BORDER_WIDTH * _display_scale)
	style.border_width_left = bw
	style.border_width_top = bw
	style.border_width_right = bw
	style.border_width_bottom = bw
	var cr := roundi(CORNER_RADIUS * _display_scale)
	style.corner_radius_top_left = cr
	style.corner_radius_top_right = cr
	style.corner_radius_bottom_right = cr
	style.corner_radius_bottom_left = cr
	_panel.add_theme_stylebox_override("panel", style)

	# Type badge
	_type_label.text = def.card_type.capitalize()


func _apply_common_from_def(stall_def: StallDefinition, tier: StallTierData) -> void:
	## Reuse base visual setup, then override description with tier-specific content.
	_apply_common(stall_def)

	# Override description: explicit or this tier's skill text
	_description_label.text = stall_def.get_tier_description(tier)


func _build_stall_stats(def: CardDefinition, card: CardInstance = null) -> void:
	for child in _stats_box.get_children():
		child.queue_free()

	if not def is StallDefinition:
		_stats_box.visible = false
		return

	var stall_def := def as StallDefinition
	if stall_def.tiers.is_empty():
		_stats_box.visible = false
		return

	# The Tier placing the card builds (Flagship: higher), its text included
	var tier: StallTierData = card.get_placement_tier_data() if card else stall_def.tiers[0]
	_description_label.text = stall_def.get_tier_description(tier)
	_build_tier_stats(stall_def, tier, null, card)


func _build_tier_stats(stall_def: StallDefinition, tier: StallTierData, prev_tier: StallTierData,
		card: CardInstance = null) -> void:
	for child in _stats_box.get_children():
		child.queue_free()
	_stats_box.visible = true

	# Line 1: "Stocked · Food" (never changes between tiers)
	var type_text: String = MODEL_LABELS.get(stall_def.operation_model, stall_def.operation_model.capitalize())
	if stall_def.need_type:
		type_text += " · " + stall_def.need_type.capitalize()
	_add_stat_line(type_text)

	# Line 2: "2 food for 1 Coin" (Free when the Fee is 0) — apply enhancement modifiers if available
	var display_fulfillment: int = tier.fulfillment
	var display_cost: int = tier.cost_to_guest
	if card:
		display_fulfillment = card.get_enhanced_stat_preview("fulfillment", tier.fulfillment)
		display_cost = card.get_enhanced_stat_preview("cost_to_guest", tier.cost_to_guest)
	var line_changed := prev_tier != null \
			and (tier.fulfillment != prev_tier.fulfillment or tier.cost_to_guest != prev_tier.cost_to_guest)
	var enhanced := card != null and (display_fulfillment != tier.fulfillment or display_cost != tier.cost_to_guest)
	var fee_text := "Free" if display_cost == 0 else ("1 Coin" if display_cost == 1 else "%d Coins" % display_cost)
	var line_text := "%d %s for %s" % [display_fulfillment, stall_def.need_type, fee_text]
	_add_stat_line(line_text, line_changed or enhanced)

	# Line 3: model-specific — apply enhancement modifiers if available
	if stall_def.operation_model == "product":
		var display_restock: int = tier.restock_amount
		var display_restock_dur: int = tier.restock_duration
		if card:
			display_restock = card.get_enhanced_stat_preview("restock_amount", tier.restock_amount)
			display_restock_dur = card.get_enhanced_stat_preview("restock_duration", tier.restock_duration)
		var stock_changed := prev_tier != null and (tier.restock_amount != prev_tier.restock_amount \
				or tier.restock_duration != prev_tier.restock_duration)
		var stock_enhanced := card != null \
				and (display_restock != tier.restock_amount or display_restock_dur != tier.restock_duration)
		_add_stat_line("Restock %d every %d turns" % [display_restock, display_restock_dur], stock_changed or stock_enhanced)
	else:
		var display_cap: int = tier.capacity
		var display_dur: int = tier.service_duration
		if card:
			display_cap = card.get_enhanced_stat_preview("capacity", tier.capacity)
			display_dur = card.get_enhanced_stat_preview("service_duration", tier.service_duration)
		var cap_changed := prev_tier != null and (tier.capacity != prev_tier.capacity \
				or tier.service_duration != prev_tier.service_duration)
		var cap_enhanced := card != null and (display_cap != tier.capacity or display_dur != tier.service_duration)
		_add_stat_line("Serves %d over %d turns" % [display_cap, display_dur], cap_changed or cap_enhanced)


func _add_stat_line(text: String, highlight: bool = false) -> void:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", roundi(STATS_FONT_SIZE * _display_scale))
	var color := CHANGED_COLOR if highlight else Color(0.7, 0.7, 0.7)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_box.add_child(label)


func _auto_scale_description() -> void:
	if not _description_label or _description_label.text.is_empty():
		return

	var current_size := roundi(DESC_FONT_SIZE * _display_scale)
	_description_label.add_theme_font_size_override("font_size", current_size)

	# Wait one frame for layout to settle
	await get_tree().process_frame

	var min_size := roundi(DESC_MIN_FONT_SIZE * _display_scale)
	while _description_label.get_line_count() > 3 and current_size > min_size:
		current_size -= 1
		_description_label.add_theme_font_size_override("font_size", current_size)
		await get_tree().process_frame

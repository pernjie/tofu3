class_name ShopSlot
extends VBoxContainer

## One offering on the Hub's merchant's cloth: the offering face-up (a Tall Hanafuda card, or
## an Enhancement tile on the same 5:8 grid) with its Jade price tag below. Click to buy,
## right-click for the card's full preview. Hover lifts and warms the card and emits
## hover_changed (the Hub shows its keyword stack). Bought: a "Sold" hanko stamp over a dimmed
## card. Pending (an Enhancement waiting for its target): "Choosing…" under it. Every
## offering type shares the same hover, click, sold and pending behaviour.

signal buy_pressed
signal hover_changed(hovered: bool)

const HanafudaCard = preload("res://src/ui/hanafuda/hanafuda_card.gd")
const HudCharm = preload("res://src/ui/hanafuda/hanafuda_hud_charm.gd")
const EnhancementTile = preload("res://src/ui/components/shop_enhancement_tile.gd")
const SoldStamp = preload("res://src/ui/components/shop_sold_stamp.gd")

## Card size on the cloth (5:8, like every Tall Hanafuda card).
const CARD_SIZE: Vector2 = Vector2(120.0, 192.0)
const HOVER_RISE: float = 8.0
const SOLD_MODULATE: Color = Color(0.55, 0.55, 0.6, 0.75)
const PENDING_MODULATE: Color = Color(0.75, 0.75, 0.8, 0.85)
const UNAFFORDABLE_MODULATE: Color = Color(0.62, 0.6, 0.66, 0.9)
const PRICE_HEIGHT: float = 26.0

var _card: CardInstance
var _enhancement: EnhancementDefinition
var _is_sold: bool = false
var _is_pending: bool = false
var _can_afford: bool = true
var _hovered: bool = false
var _hover_tween: Tween

var _holder: Control
var _card_view: HanafudaCard
var _enhancement_tile: EnhancementTile
var _sold_stamp: SoldStamp
var _price_tag: HudCharm
var _status_label: Label


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_holder = Control.new()
	_holder.name = "CardHolder"
	_holder.custom_minimum_size = CARD_SIZE
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_card_view = HanafudaCard.new()
	_card_view.name = "Card"
	_card_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder.add_child(_card_view)
	_enhancement_tile = EnhancementTile.new()
	_enhancement_tile.name = "EnhancementTile"
	_enhancement_tile.visible = false
	_holder.add_child(_enhancement_tile)
	_sold_stamp = SoldStamp.new()
	_sold_stamp.name = "SoldStamp"
	_sold_stamp.visible = false
	_holder.add_child(_sold_stamp)
	_price_tag = HudCharm.new()
	_price_tag.name = "PriceTag"
	_price_tag.kind = "jade"
	_price_tag.plaque_height = PRICE_HEIGHT
	_price_tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_price_tag)
	_status_label = OverlayTheme.make_label("", "bold", 15, OverlayTheme.TEXT_MUTED)
	_status_label.name = "StatusLabel"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.custom_minimum_size = Vector2(0.0, PRICE_HEIGHT + 4.0)
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_label.visible = false
	add_child(_status_label)


func _ready() -> void:
	_price_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sold_stamp.text = tr("UI_SHOP_SOLD")
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))


func setup_offering(offering: ShopOffering) -> void:
	## Single entry point for all offering types.
	_set_hovered(false)
	_is_sold = false
	_is_pending = false
	_can_afford = true
	_status_label.visible = false
	if offering.is_enhancement():
		_card = null
		_enhancement = offering.enhancement
		_enhancement_tile.enhancement = _enhancement
	else:
		_card = offering.card
		_enhancement = null
		_card_view.setup(HanafudaCardAdapter.spec_for(_card), float(hash(_card.definition.id) % 997) / 997.0)
	_card_view.visible = _card != null
	_enhancement_tile.visible = _enhancement != null
	_sold_stamp.visible = false
	_price_tag.value = offering.get_price()
	_show_price(true)
	_set_display_modulate(Color.WHITE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func set_sold() -> void:
	## Stamp "Sold" over whatever is displayed. Works for any offering type.
	_is_sold = true
	_is_pending = false
	_show_price(false)
	_status_label.visible = false
	_sold_stamp.visible = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	_set_display_modulate(SOLD_MODULATE)
	_set_hovered(false)


func set_empty() -> void:
	## Nothing on offer in this slot: an empty space on the cloth (the row keeps its layout).
	_is_sold = true
	_is_pending = false
	_card = null
	_enhancement = null
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_hovered(false)
	for node: CanvasItem in [_card_view, _enhancement_tile, _sold_stamp, _price_tag, _status_label]:
		node.visible = false


func set_pending() -> void:
	_is_pending = true
	_show_price(false)
	_status_label.text = tr("UI_SHOP_CHOOSING")
	_status_label.visible = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	_set_display_modulate(PENDING_MODULATE)
	_set_hovered(false)


func set_affordable(can_afford: bool) -> void:
	_can_afford = can_afford
	if _is_sold or _is_pending:
		return
	_set_display_modulate(Color.WHITE if can_afford else UNAFFORDABLE_MODULATE)
	_price_tag.modulate = Color.WHITE if can_afford else Color(1.0, 0.62, 0.58, 0.85)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_afford else Control.CURSOR_ARROW


func get_card() -> CardInstance:
	return _card


func get_enhancement() -> EnhancementDefinition:
	return _enhancement


func is_hovered() -> bool:
	return _hovered


## The card / tile's rect on screen (where the Hub anchors the keyword stack).
func get_card_global_rect() -> Rect2:
	return _holder.get_global_rect()


func _gui_input(event: InputEvent) -> void:
	if _is_sold or _is_pending:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and _can_afford:
			buy_pressed.emit()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_request_preview()


func _on_hover(on: bool) -> void:
	_set_hovered(on and not _is_sold and not _is_pending)


func _set_hovered(on: bool) -> void:
	if on == _hovered:
		return
	_hovered = on
	if _hover_tween:
		_hover_tween.kill()
	if is_inside_tree():
		_hover_tween = create_tween().set_parallel()
		var display := _active_display()
		_hover_tween.tween_property(display, "position:y", -HOVER_RISE if on else 0.0, 0.12)
		_hover_tween.tween_property(_card_view, "glow", 1.0 if on and _can_afford else 0.0, 0.12)
		_hover_tween.tween_property(_card_view, "lift", 1.0 if on else 0.0, 0.12)
	hover_changed.emit(on)


func _request_preview() -> void:
	if not _card:
		return
	if _card.definition is StallDefinition:
		EventBus.tier_preview_requested.emit(_card.definition as StallDefinition, 1)
	else:
		EventBus.card_preview_requested.emit(_card)


func _active_display() -> Control:
	return _enhancement_tile if _enhancement_tile.visible else _card_view


func _set_display_modulate(color: Color) -> void:
	_card_view.modulate = color
	_enhancement_tile.modulate = color


func _show_price(on: bool) -> void:
	_price_tag.visible = on
	if on:
		_price_tag.modulate = Color.WHITE

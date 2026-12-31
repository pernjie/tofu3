class_name ShopPanel
extends VBoxContainer

## The shop's offerings laid face-up on the Hub's merchant's cloth: the stall offerings, then
## (after a wider gap) the extra spell / relic / enhancement slot, each with its jade Price
## seal, and the compact Reroll token (ShopRerollButton) under the row, which a host may move
## (the Hub pins it to the cloth's corner, MerchantCloth.pin_to_corner). Buying, rerolling
## and pricing are ShopSystem's; this only shows them. Card removal lives in the Hub's deck
## view (it acts on the deck, not on an offering).

signal enhancement_buy_requested(slot_index: int)
## A card offering was bought (it is in the deck now): `slot` still shows it, Sold (the Hub flies
## a copy of it into the deck icon from there).
signal card_bought(slot: ShopSlot, card: CardInstance)
## A slot's card / tile was hovered or left (the Hub shows its keyword stack).
signal offering_hover_changed(slot: ShopSlot, hovered: bool)

const SLOT_GAP: int = 24

var reroll_button: ShopRerollButton

var _shop_system: ShopSystem
var _shop_slots: Array[ShopSlot] = []
var _extra_slot_spacer: Control  # Extra gap before the non-stall slot
var _extra_slot: ShopSlot


func setup(shop_system: ShopSystem) -> void:
	_shop_system = shop_system
	EventBus.tokens_changed.connect(_on_tokens_changed)
	_build_ui()
	_refresh()


func get_slots() -> Array[ShopSlot]:
	return _shop_slots


func _build_ui() -> void:
	add_theme_constant_override("separation", 14)
	var slots_row := HBoxContainer.new()
	slots_row.name = "Offerings"
	slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slots_row.add_theme_constant_override("separation", SLOT_GAP)
	add_child(slots_row)

	for i in ShopSystem.NUM_STALL_OFFERINGS:
		slots_row.add_child(_make_slot(i))

	_extra_slot_spacer = Control.new()
	_extra_slot_spacer.custom_minimum_size.x = SLOT_GAP  # + the row separation = a double gap
	slots_row.add_child(_extra_slot_spacer)
	_extra_slot = _make_slot(ShopSystem.NUM_STALL_OFFERINGS)
	slots_row.add_child(_extra_slot)

	reroll_button = ShopRerollButton.new()
	reroll_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	reroll_button.pressed.connect(_on_reroll_pressed)
	add_child(reroll_button)


func _make_slot(index: int) -> ShopSlot:
	var slot := ShopSlot.new()
	slot.name = "Slot%d" % index
	slot.buy_pressed.connect(_on_buy_pressed.bind(index))
	slot.hover_changed.connect(func(hovered: bool) -> void: offering_hover_changed.emit(slot, hovered))
	_shop_slots.append(slot)
	return slot


func _refresh() -> void:
	if not _shop_system:
		return

	var offerings := _shop_system.get_offerings()
	var has_extra := offerings.size() > ShopSystem.NUM_STALL_OFFERINGS
	_extra_slot_spacer.visible = has_extra
	_extra_slot.visible = has_extra

	for i in _shop_slots.size():
		var slot := _shop_slots[i]
		var offering: ShopOffering = offerings[i] if i < offerings.size() else null

		if offering == null:
			slot.set_empty()
			continue

		slot.setup_offering(offering)

		if _shop_system.is_slot_sold(i):
			slot.set_sold()
		elif _shop_system.is_slot_pending(i):
			slot.set_pending()
		else:
			slot.set_affordable(_shop_system.can_afford_offering(i))

	_update_reroll_button()


func _update_reroll_button() -> void:
	if _shop_system.has_offerings():
		reroll_button.visible = true
		reroll_button.set_price(_shop_system.get_reroll_cost(), _shop_system.can_afford_reroll())
	else:
		reroll_button.visible = false


func _update_affordability() -> void:
	if not _shop_system:
		return
	var offerings := _shop_system.get_offerings()
	for i in _shop_slots.size():
		if i >= offerings.size() or _shop_system.is_slot_sold(i) or _shop_system.is_slot_pending(i):
			continue
		var offering: ShopOffering = offerings[i]
		if offering:
			_shop_slots[i].set_affordable(_shop_system.can_afford_offering(i))
	_update_reroll_button()


func _on_buy_pressed(slot_index: int) -> void:
	var offering := _shop_system.get_offering(slot_index)
	if offering and offering.is_enhancement():
		enhancement_buy_requested.emit(slot_index)
		return
	if _shop_system.purchase_card(slot_index):
		_refresh()
		card_bought.emit(_shop_slots[slot_index], offering.card)


func refresh() -> void:
	_refresh()


func _on_reroll_pressed() -> void:
	if _shop_system.reroll():
		_refresh()


func _on_tokens_changed(_old_value: int, _new_value: int) -> void:
	_update_affordability()


func _exit_tree() -> void:
	if EventBus.tokens_changed.is_connected(_on_tokens_changed):
		EventBus.tokens_changed.disconnect(_on_tokens_changed)

class_name HubDeckView
extends HubPopup

## The Hub's deck view (opened by the deck-stack icon): every card in the run's deck as a Tall
## Hanafuda card, the same face as in the hand, sorted by id.
##
## Card removal is a deck action here: "Remove Card · 2 Jade" in the footer (ShopSystem's
## rules: once per Hub, disabled when the player can't pay; "Card Removed" once used) switches
## the view into choosing mode: the title asks which card, the cards light up under the mouse
## and a click removes that one (ShopSystem.remove_card) and returns to the plain view. Cancel
## or Esc backs out of choosing without paying. Without a ShopSystem the action is hidden.

## A card was removed from the deck (the deck itself reports it: EventBus.deck_changed).
signal card_removed(card: CardInstance)

const HanafudaCard = preload("res://src/ui/hanafuda/hanafuda_card.gd")
## Cards in the view (5:8): seven to a row in the popup.
const CARD_SIZE: Vector2 = Vector2(125.0, 200.0)
const HOVER_RISE: float = 6.0

var remove_card_button: Button
var close_button: Button
var cancel_remove_button: Button

var _deck: Array[CardInstance] = []
var _shop_system: ShopSystem = null
var _choosing: bool = false
## CardInstance -> its slot (a Control holding the HanafudaCard).
var _slots: Dictionary = {}


func _init() -> void:
	super._init()
	name = "DeckView"
	remove_card_button = add_footer_button("RemoveCardButton", OverlayTheme.ButtonKind.CRIMSON)
	cancel_remove_button = add_footer_button("CancelRemoveButton", OverlayTheme.ButtonKind.LACQUER)
	close_button = add_footer_button("CloseButton", OverlayTheme.ButtonKind.LACQUER)
	remove_card_button.pressed.connect(begin_remove)
	cancel_remove_button.pressed.connect(cancel_remove)
	close_button.pressed.connect(close)


func _ready() -> void:
	close_button.text = tr("UI_HUB_CLOSE")
	cancel_remove_button.text = tr("UI_HUB_CANCEL")


## Shows `deck` (the run's deck array; removal erases from it). `shop_system` offers removal.
func open_deck(deck: Array[CardInstance], shop_system: ShopSystem) -> void:
	_deck = deck
	_shop_system = shop_system
	_choosing = false
	_rebuild()
	open()


func close() -> void:
	_choosing = false
	super.close()


func on_cancel() -> void:
	if _choosing:
		cancel_remove()
	else:
		close()


## Footer action: choose the card to remove (no-op when removal isn't available).
func begin_remove() -> void:
	if _shop_system == null or not _shop_system.can_remove_card():
		return
	_choosing = true
	_refresh_mode()


func cancel_remove() -> void:
	_choosing = false
	_refresh_mode()


func is_choosing_removal() -> bool:
	return _choosing


## In choosing mode, removes `card` (pays the Price) and returns to the plain view.
func choose_card(card: CardInstance) -> bool:
	if not _choosing or _shop_system == null or not _shop_system.remove_card(card):
		return false
	_deck.erase(card)
	_choosing = false
	_rebuild()
	card_removed.emit(card)
	return true


## Re-reads the Remove Card state (Jade changed).
func refresh_actions() -> void:
	if visible:
		_refresh_mode()


## The HanafudaCard views on show, in display order.
func get_card_views() -> Array[Control]:
	var views: Array[Control] = []
	for slot: Control in flow.get_children():
		views.append(slot.get_child(0) as Control)
	return views


func get_shown_cards() -> Array[CardInstance]:
	var cards: Array[CardInstance] = []
	for card: CardInstance in _slots:
		cards.append(card)
	return cards


func _rebuild() -> void:
	clear_entries()
	_slots.clear()
	var sorted := _deck.duplicate()
	sorted.sort_custom(func(a: CardInstance, b: CardInstance) -> bool: return a.definition.id < b.definition.id)
	for card: CardInstance in sorted:
		var slot := Control.new()
		slot.name = "Card_%s" % card.instance_id
		slot.custom_minimum_size = CARD_SIZE
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		var view := HanafudaCard.new()
		view.name = "Card"
		view.size = CARD_SIZE
		slot.add_child(view)
		view.setup(HanafudaCardAdapter.spec_for(card), float(hash(card.definition.id) % 997) / 997.0)
		slot.mouse_entered.connect(_on_card_hover.bind(view, true))
		slot.mouse_exited.connect(_on_card_hover.bind(view, false))
		slot.gui_input.connect(_on_card_input.bind(card))
		flow.add_child(slot)
		_slots[card] = slot
	_refresh_mode()


func _refresh_mode() -> void:
	var has_shop := _shop_system != null
	title_label.text = tr("UI_HUB_REMOVE_TITLE").format({"price": ShopSystem.REMOVE_CARD_COST}) if _choosing \
		else tr("UI_HUB_DECK_TITLE").format({"count": _deck.size()})
	remove_card_button.visible = has_shop and not _choosing
	cancel_remove_button.visible = _choosing
	close_button.visible = not _choosing
	if has_shop:
		if _shop_system.has_removed_card():
			remove_card_button.text = tr("UI_HUB_CARD_REMOVED")
			remove_card_button.disabled = true
		else:
			remove_card_button.text = tr("UI_HUB_REMOVE_CARD").format({"price": ShopSystem.REMOVE_CARD_COST})
			remove_card_button.disabled = not _shop_system.can_remove_card()
	for slot: Control in _slots.values():
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _choosing else Control.CURSOR_ARROW
		var view := slot.get_child(0) as Control
		view.set("glow", 0.0)
		view.position.y = 0.0


func _on_card_hover(view: Control, hovered: bool) -> void:
	var lit := hovered and _choosing
	view.set("glow", 1.0 if lit else 0.0)
	view.set("lift", 1.0 if lit else 0.0)
	view.position.y = -HOVER_RISE if lit else 0.0


func _on_card_input(event: InputEvent, card: CardInstance) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _choosing:
		accept_event()
		choose_card(card)

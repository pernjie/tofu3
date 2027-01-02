class_name ShopOffering
extends RefCounted

## Lightweight wrapper for shop offerings — holds either a card or an enhancement.
## Allows the shop to hold both types without type lies.
##
## get_price() is the one Price of an offering: the seal shows it, and affordability,
## purchase and bots read it.

var card: CardInstance          # Non-null for stall/spell/relic offerings
var enhancement: EnhancementDefinition  # Non-null for enhancement offerings


static func from_card(card_instance: CardInstance) -> ShopOffering:
	var offering = ShopOffering.new()
	offering.card = card_instance
	return offering


static func from_enhancement(enhancement_def: EnhancementDefinition) -> ShopOffering:
	var offering = ShopOffering.new()
	offering.enhancement = enhancement_def
	return offering


func get_price() -> int:
	## A card: its effective Price (rarity Price + modifiers + its random price_offset, at
	## least 1), plus ShopSystem.PRE_ENHANCED_SURCHARGE when it comes pre-enhanced. An
	## enhancement: its rarity Price, no offset.
	if card:
		var surcharge: int = ShopSystem.PRE_ENHANCED_SURCHARGE if is_pre_enhanced() else 0
		return card.get_effective_price() + surcharge
	if enhancement:
		return enhancement.get_price()
	return 0


func is_pre_enhanced() -> bool:
	## A card offered with an enhancement already on it (the shop's pre-enhanced roll).
	return card != null and not card.enhancements.is_empty()


func is_enhancement() -> bool:
	return enhancement != null

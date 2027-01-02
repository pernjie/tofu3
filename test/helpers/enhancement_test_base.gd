# test/helpers/enhancement_test_base.gd
extends "res://test/helpers/test_base.gd"

## Shared helpers for enhancement tests (test_enhancements.gd's inner classes).


func enhancement(id: String) -> EnhancementDefinition:
	return ContentRegistry.get_definition("enhancements", id)


func stall_def(id: String) -> StallDefinition:
	return ContentRegistry.get_definition("stalls", id)


func enhanced_card(stall_id: String, enhancement_id: String) -> CardInstance:
	## A card of stall_id with one enhancement applied through the card rules ("" = plain).
	var card := CardInstance.new(stall_def(stall_id))
	if not enhancement_id.is_empty():
		assert_true(card.apply_enhancement(enhancement(enhancement_id)), "%s fits %s" % [enhancement_id, stall_id])
	return card


func status_stacks(entity: BaseInstance, status_id: String) -> int:
	for effect: StatusEffectInstance in entity.status_effects:
		if effect.definition.id == status_id:
			return effect.stacks
	return 0

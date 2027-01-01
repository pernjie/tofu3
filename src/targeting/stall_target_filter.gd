class_name StallTargetFilter
extends RefCounted

## The "target_filter" vocabulary for cards played onto a stall, shared by every such card
## type: stall-target Spells (SpellDefinition.is_valid_stall_target) and Imps
## (ImpDefinition.is_valid_stall_target). Reads the stall's live getters, never its
## definition, so runtime overrides count (a need-type shift such as Silk Market's Midnight
## shift sets need_type_override).
##
## Keys (all optional; an empty filter accepts every stall):
##   need_type: String        the stall's current need type
##   operation_model: String  product / service / bulk_service
##   has_tag: String          a tag on the stall's definition
##   can_upgrade: bool        whether the stall can still Merge up a tier
## Extend it key by key; every stall-target card type gets a new key at once.


static func matches(filter: Dictionary, stall: StallInstance) -> bool:
	if filter.is_empty():
		return true
	if filter.has("need_type") and stall.get_need_type() != filter["need_type"]:
		return false
	if filter.has("operation_model") and stall.get_operation_model() != filter["operation_model"]:
		return false
	if filter.has("has_tag") and filter["has_tag"] not in stall.definition.tags:
		return false
	if filter.has("can_upgrade") and stall.can_upgrade() != filter["can_upgrade"]:
		return false
	return true

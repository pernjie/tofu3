# src/skill_conditions/skill_condition_factory.gd
class_name SkillConditionFactory
extends RefCounted

## Factory for creating SkillCondition instances from condition data dictionaries.
## Maps condition type strings to their implementing classes.

## Every registered condition type, mapped to the SkillCondition subclass that implements it.
## Add new condition types here; tools/validate_data.py reads these keys to learn the known types.
## Built once when the class loads and never mutated (a `static var`, not a `const`: GDScript does
## not accept global class_name identifiers in a constant expression).
static var _types: Dictionary = {
	"always": AlwaysCondition,
	"state_greater_than": StateGreaterThanCondition,
	"state_less_than": StateLessThanCondition,
	"has_status": HasStatusCondition,
	"need_threshold": NeedThresholdCondition,
	"stall_stock_check": StallStockCheckCondition,
	"stall_stat_check": StallStatCheckCondition,
	"stall_restocking": StallRestockingCondition,
	"stall_unserved": StallUnservedCondition,
	"stall_need_type": StallNeedTypeCondition,
	"has_debuff": HasDebuffCondition,
	"compare_needs": CompareNeedsCondition,
	"amount_check": AmountCheckCondition,
	"money_threshold": MoneyThresholdCondition,
	"status_is_debuff": StatusIsDebuffCondition,
	"need_type_check": NeedTypeCheckCondition,
	"has_remaining_needs": HasRemainingNeedsCondition,
	"guest_flag_check": GuestFlagCheckCondition,
	"need_fulfillment_ratio": NeedFulfillmentRatioCondition,
	"after_midnight": AfterMidnightCondition,
	"turn_number_check": TurnNumberCheckCondition,
	"every_n_turns": EveryNTurnsCondition,
	"fee_shortfall": FeeShortfallCondition,
	"guest_in_area": GuestInAreaCondition,
	"other_guests_in_stall": OtherGuestsInStallCondition,
}


static func create(condition_data: Dictionary) -> SkillCondition:
	## Create a SkillCondition from condition data dictionary.
	var condition_type = condition_data.get("type", "")
	var script: GDScript = _types.get(condition_type)
	if script == null:
		push_warning("Unknown condition type: %s" % condition_type)
		return SkillCondition.new(condition_data)
	return script.new(condition_data)


static func create_all(conditions_array: Array) -> Array[SkillCondition]:
	## Create SkillCondition instances for all conditions in an array.
	var result: Array[SkillCondition] = []
	for condition_data in conditions_array:
		result.append(create(condition_data))
	return result


static func evaluate_all(conditions: Array[SkillCondition], context: TriggerContext, skill: SkillInstance) -> bool:
	## Evaluate all conditions - returns true only if ALL conditions pass.
	## Empty conditions array returns true (no conditions = always valid).
	for condition in conditions:
		if not condition.evaluate(context, skill):
			return false
	return true

# src/skill_conditions/stall_stat_check_condition.gd
class_name StallStatCheckCondition
extends SkillCondition

## Compares one of the context stall's effective stats against a threshold.
## Reads the stall's live getters, so every modifier counts at the moment the
## condition runs: auras and statuses (Smelly, Moonlit), Midnight
## changes (Mooncakes) and enhancements (Economical, Healthy).
##
## Condition data:
##   type: "stall_stat_check"
##   stat: "fulfillment" (Fulfillment), "cost_to_guest" (Fee), "capacity", "service_duration",
##         "restock_amount" or "restock_duration"
##   comparison: "greater_than", "less_than", "equal", "greater_or_equal", "less_or_equal"
##   value: int or "{parameter_name}"
##   invert: bool (optional, if true passes when the comparison fails)

const STAT_GETTERS: Dictionary = {
	"fulfillment": "get_fulfillment",
	"cost_to_guest": "get_cost_to_guest",
	"capacity": "get_capacity",
	"service_duration": "get_service_duration",
	"restock_amount": "get_restock_amount",
	"restock_duration": "get_restock_duration",
}


func evaluate(context: TriggerContext, skill: SkillInstance) -> bool:
	var stall: StallInstance = context.stall as StallInstance
	if not stall:
		return false

	var stat_name: String = condition_data.get("stat", "fulfillment")
	if not STAT_GETTERS.has(stat_name):
		push_warning("StallStatCheckCondition: unknown stat '%s'" % stat_name)
		return false

	var current: int = stall.call(STAT_GETTERS[stat_name])
	var threshold := resolve_int_parameter("value", skill, 0)
	var comparison: String = condition_data.get("comparison", "equal")

	var passed: bool
	match comparison:
		"greater_than":
			passed = current > threshold
		"less_than":
			passed = current < threshold
		"equal":
			passed = current == threshold
		"greater_or_equal":
			passed = current >= threshold
		"less_or_equal":
			passed = current <= threshold
		_:
			push_warning("StallStatCheckCondition: unknown comparison '%s'" % comparison)
			return false

	return passed != bool(condition_data.get("invert", false))

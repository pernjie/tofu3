# test/helpers/test_hero_mechanic.gd
extends HeroMechanic

## A mod-style mechanic with no class_name, loaded only by its path (test_hero_mechanics.gd):
## plans a random number from its own stream, counting Nights through `previous`, and
## records the plan it starts the Night with.

var started_with: Dictionary = {}


func get_parameter_errors() -> Array[String]:
	var errors: Array[String] = []
	if not parameters.has("sides"):
		errors.append("'sides' is required")
	return errors


func plan_night(_run: GameManager.RunState, previous: Dictionary) -> Dictionary:
	return {"night": int(previous.get("night", 0)) + 1,
		"roll": GameRng.randi_range(get_rng_domain(), 1, int(parameters.get("sides", 6)))}


func start_night(plan: Dictionary) -> void:
	started_with = plan

class_name HeroMechanic
extends Node

## A hero's own rule (the Hustler's feng shui), as one self-contained script.
##
## A hero declares its mechanics in data (`data/heroes/<id>.json`):
##   "mechanics": [{"id": "feng_shui", "script": "res://src/hero_mechanics/feng_shui_mechanic.gd",
##                  "parameters": {...}}]
## No core code names a hero or a mechanic: RunProgression and GameSession run every
## mechanic of the run's hero through the two hooks below, so a new hero (or a mod,
## "script": "user://mods/<mod>/...") adds a mechanic with data plus one script extending
## this class. See docs/guide-creating-hero-mechanics.md.
##
## Lifecycle, once per Night:
##   1. plan_night(run, previous): before the Night, in RunProgression.prepare_level (when
##      the Hub opens, and at run start for Night 1), on a fresh instance outside the tree
##      that is freed right after. Returns the Night's plan, a Dictionary stored on
##      run.level_plan["mechanics"][id] next to the guest group, so everything that
##      previews the Night and the Night itself read one roll. Draw randomness only from
##      GameRng.stream(get_rng_domain()): its own stream, so a mechanic never shifts
##      guest queues, shop rolls or another hero's runs.
##   2. start_night(plan): in GameSession.setup_level, as a child of the level's
##      GameSession (`session`), after the board, relics and BoardView are set up and
##      before the first turn. Apply the plan through the session's systems (statuses,
##      SlotStatusSystem, ...) and connect any EventBus signals the mechanic reacts to.
##      The node is freed in GameSession.teardown(), which drops its connections.
##
## Mechanics must stay synchronous and draw no randomness outside their stream (CLAUDE.md,
## Randomness & Determinism). A mechanic that keeps state changing turn to turn must be
## added to NightStateSnapshot (the planned state of a Night needs nothing there).

const RNG_DOMAIN_PREFIX: String = "hero_mechanic/"

## The entry's "id": unique within the hero, keys its plan and names its RNG stream.
var mechanic_id: String = ""
## The entry's "parameters" (the script documents its own keys).
var parameters: Dictionary = {}
## The level's GameSession, set before start_night(); null while planning.
var session: GameSession = null


## Plan the coming Night (hook 1). `previous` is what this mechanic returned for the
## Night before ({} before the first Night). Default: nothing to plan.
func plan_night(_run: GameManager.RunState, _previous: Dictionary) -> Dictionary:
	return {}


## Start the Night with the plan from plan_night() (hook 2). Default: nothing to do.
func start_night(_plan: Dictionary) -> void:
	pass


## What is wrong with `parameters`, one message each ([] when valid). Checked when the
## mechanic is created (push_error) and for every hero by test_hero_mechanics.gd.
func get_parameter_errors() -> Array[String]:
	return []


## This mechanic's GameRng domain: its own seeded stream (GameRng.stream).
func get_rng_domain() -> String:
	return RNG_DOMAIN_PREFIX + mechanic_id


# =============================================================================
# Loading (RunProgression, GameSession)
# =============================================================================

static func create(entry: Dictionary) -> HeroMechanic:
	## Instantiate one "mechanics" entry, or null (push_error) if its script is missing
	## or doesn't extend HeroMechanic. Caller owns the node (add it to the tree or free it).
	var path: String = entry.get("script", "")
	var script := load(path) as GDScript if ResourceLoader.exists(path) else null
	if script == null:
		push_error("HeroMechanic: script not found for mechanic '%s': %s" % [entry.get("id", ""), path])
		return null
	var instance: Object = script.new()
	if not instance is HeroMechanic:
		push_error("HeroMechanic: %s does not extend HeroMechanic" % path)
		if not instance is RefCounted:
			instance.free()
		return null
	var mechanic := instance as HeroMechanic
	mechanic.mechanic_id = entry.get("id", "")
	mechanic.name = mechanic.mechanic_id.to_pascal_case() + "Mechanic"
	mechanic.parameters = entry.get("parameters", {})
	for error in mechanic.get_parameter_errors():
		push_error("HeroMechanic '%s': %s" % [mechanic.mechanic_id, error])
	return mechanic


static func create_all(hero: HeroDefinition) -> Array[HeroMechanic]:
	## Every mechanic `hero` declares, in data order ([] for none or a null hero).
	var mechanics: Array[HeroMechanic] = []
	if hero == null:
		return mechanics
	for entry in hero.mechanics:
		var mechanic := create(entry)
		if mechanic:
			mechanics.append(mechanic)
	return mechanics


static func plan_all(run: GameManager.RunState, previous_plans: Dictionary) -> Dictionary:
	## Hook 1 for every mechanic of the run's hero: mechanic id -> its plan for the coming
	## Night. `previous_plans` is the same map from the Night before.
	var plans: Dictionary = {}
	for mechanic in create_all(run.hero):
		plans[mechanic.mechanic_id] = mechanic.plan_night(run, previous_plans.get(mechanic.mechanic_id, {}))
		mechanic.free()
	return plans

# test/integration/test_hero_mechanics.gd
extends "res://test/helpers/test_base.gd"

## HeroMechanic, the generic hook a hero's own rule plugs into (docs/guide-creating-hero-
## mechanics.md): data declares a script, RunProgression.prepare_level runs its plan on its
## own GameRng stream, GameSession starts it with that plan. A mod-style script (no
## class_name, loaded by path) gets both hooks with no core code naming it.

const MOD_SCRIPT: String = "res://test/helpers/test_hero_mechanic.gd"
const SEED: int = 31

var _tamer: HeroDefinition
var _saved_mechanics: Array[Dictionary] = []


func before_each():
	super.before_each()
	_tamer = ContentRegistry.get_definition("heroes", "tamer")
	_saved_mechanics = _tamer.mechanics


func after_each():
	_tamer.mechanics = _saved_mechanics
	GameManager.current_run = null
	super.after_each()


func _give_tamer(entries: Array[Dictionary]) -> void:
	_tamer.mechanics = entries


func _dice(sides: int = 6) -> Dictionary:
	return {"id": "dice", "script": MOD_SCRIPT, "parameters": {"sides": sides}}


func test_every_heros_mechanics_load_with_valid_parameters():
	for hero in RunProgression.get_selectable_heroes():
		for entry in hero.mechanics:
			var mechanic := HeroMechanic.create(entry)
			assert_not_null(mechanic, "%s: %s loads" % [hero.id, entry.get("script")])
			if mechanic:
				assert_eq(mechanic.get_parameter_errors(), [] as Array[String], "%s: %s" % [hero.id, entry.id])
				mechanic.free()
	assert_push_error_count(0)


func test_a_hero_without_mechanics_plans_nothing():
	RunProgression.start_run("tamer", "standard_run", SEED)
	assert_eq(GameManager.current_run.level_plan.mechanics, {})


func test_a_mod_mechanic_plans_each_night_from_its_own_stream():
	_give_tamer([_dice()])
	RunProgression.start_run("tamer", "standard_run", SEED)
	var run: GameManager.RunState = GameManager.current_run
	var first: Dictionary = run.level_plan.mechanics.dice
	assert_eq(first.night, 1)
	assert_between(int(first.roll), 1, 6)
	assert_has(GameRng.get_state(), HeroMechanic.RNG_DOMAIN_PREFIX + "dice", "its own named stream")
	RunProgression.complete_level(true)
	assert_eq(run.level_plan.mechanics.dice.night, 2, "previous is last Night's plan")
	RunProgression.start_run("tamer", "standard_run", SEED)
	assert_eq(GameManager.current_run.level_plan.mechanics.dice, first, "same seed, same plan")


func test_a_mechanic_never_changes_the_guest_queue():
	RunProgression.start_run("tamer", "standard_run", SEED)
	var without := _queue_ids()
	_give_tamer([_dice()])
	RunProgression.start_run("tamer", "standard_run", SEED)
	assert_eq(_queue_ids(), without)


func test_the_session_starts_the_mechanic_with_its_plan():
	_give_tamer([_dice()])
	RunProgression.start_run("tamer", "standard_run", SEED)
	var session := GameSession.new()
	session.choice_provider = BotChoiceProvider.new()
	add_child(session)
	assert_true(session.setup_level())
	assert_eq(session.hero_mechanics.size(), 1)
	var mechanic: HeroMechanic = session.hero_mechanics[0]
	assert_eq(mechanic.get_parent(), session, "a child of the level's session")
	assert_eq(mechanic.session, session)
	assert_eq(mechanic.get("started_with"), GameManager.current_run.level_plan.mechanics.dice)
	session.teardown()
	assert_eq(session.hero_mechanics.size(), 0, "teardown frees the mechanics")
	assert_false(is_instance_valid(mechanic))
	remove_child(session)
	session.free()


func test_a_missing_script_is_an_error_not_a_crash():
	assert_null(HeroMechanic.create({"id": "nope", "script": "res://does/not/exist.gd"}))
	assert_push_error("script not found")


func test_a_script_that_is_not_a_mechanic_is_rejected():
	assert_null(HeroMechanic.create({"id": "bad", "script": "res://src/game/run_progression.gd"}))
	assert_push_error("does not extend HeroMechanic")


func test_bad_parameters_are_reported_by_the_mechanic():
	var mechanic := HeroMechanic.create({"id": "dice", "script": MOD_SCRIPT})
	assert_push_error("'sides' is required")
	mechanic.free()


func _queue_ids() -> Array:
	return RunProgression.build_guest_queue(GameManager.current_run).map(func(d): return d.id)

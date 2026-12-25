# test/helpers/session_test_base.gd
extends "res://test/helpers/test_base.gd"

## Base for GameSession tests: starts a seeded run, builds its current level
## through a real GameSession (headless, no BoardView) and parks it in the
## first PLAYER_ACTION. Cards can be injected into the hand with give_card().

const RUN_SEED: int = 4242
const FAST_FRAME_SLEEP_USEC: int = 1

var session: GameSession
var choices: BotChoiceProvider

var _saved_frame_sleep_usec: int = 0


func before_each():
	super.before_each()
	_saved_frame_sleep_usec = OS.low_processor_usage_mode_sleep_usec
	OS.low_processor_usage_mode_sleep_usec = FAST_FRAME_SLEEP_USEC
	RunProgression.start_run("angry_bull", "standard_run", RUN_SEED)
	choices = BotChoiceProvider.new()
	session = null


func after_each():
	if session:
		if TurnSystem.is_running:
			TurnSystem.stop_level()
		await session.settle()
		session.teardown()
		remove_child(session)
		session.free()
		session = null
	BoardSystem.relics.clear()
	GameManager.current_run = null
	OS.low_processor_usage_mode_sleep_usec = _saved_frame_sleep_usec
	super.after_each()


func start_session(start: bool = true, view: BoardView = null) -> void:
	## Build the run's current level; with start, play to the first PLAYER_ACTION.
	## Pass a view (already in the tree) to render through it; null = headless.
	session = GameSession.new()
	session.choice_provider = choices
	add_child(session)
	assert_true(session.setup_level(view), "setup_level succeeds")
	if start:
		session.start_level()
		assert_true(await session.wait_for_player_action(), "reached PLAYER_ACTION")
		assert_true(session.can_act(), "player can act")


func give_card(card_id: String) -> CardInstance:
	## Put a fresh card straight into the hand (test-only shortcut).
	var card := CardInstance.new(ContentRegistry.get_card_definition(card_id))
	card.location = CardInstance.Location.HAND
	session.deck_system.hand.append(card)
	return card


func free_slot() -> Vector2i:
	## First empty, placeable slot on the board.
	for pos in BoardSystem.board.get_valid_stall_positions():
		if session.is_valid_relic_placement(pos):
			return pos
	fail_test("no free slot")
	return Vector2i.ZERO


func next_turn() -> void:
	assert_true(session.end_turn(), "ended the turn")
	assert_true(await session.wait_for_player_action(), "reached the next PLAYER_ACTION")

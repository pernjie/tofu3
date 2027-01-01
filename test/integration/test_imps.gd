# test/integration/test_imps.gd
extends "res://test/helpers/session_test_base.gd"

## The Imp card type (Pern Jie, 2027-01-01), for every Imp in data (the contract a new Imp
## gets for free; its own rule has its own test, e.g. test_barker_reach.gd):
## - Played onto one of your stalls with the turn's play and no other cost; never onto an
##   empty slot or a relic. It takes no slot and is neither a stall nor a relic, nor a Spell.
## - It stays on its stall until the Night ends (the card stays PLAYED) and the card comes
##   back next Night. A Merge keeps it.
## - Its rule is a status on the stall, put on and taken off only by ImpSystem.
## - A stall holds "max_imps" Imps (stall data, default 1); one more replaces the oldest,
##   which leaves through EventBus.imp_removed with cause "replaced" (to DISCARD). The Night
##   ending never fires imp_removed.
## - Status immunities (on_pre_status) don't turn an Imp away: it is not an affliction.

const RecordingBoardView = preload("res://test/helpers/recording_board_view.gd")
const HanafudaCard = preload("res://src/ui/hanafuda/hanafuda_card.gd")
const TEA: String = "barley_tea"

var removed: Array = []  # [[card, stall, cause]] from EventBus.imp_removed
var _saved_max_imps: int = 0


func before_each():
	await super.before_each()
	removed.clear()
	EventBus.imp_removed.connect(_on_imp_removed)
	_saved_max_imps = _tea_def().max_imps


func after_each():
	EventBus.imp_removed.disconnect(_on_imp_removed)
	_tea_def().max_imps = _saved_max_imps
	await super.after_each()


func _on_imp_removed(card, stall, cause) -> void:
	removed.append([card, stall, cause])


func _tea_def() -> StallDefinition:
	return ContentRegistry.get_definition("stalls", TEA) as StallDefinition


func _imp_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(ContentRegistry.imps.keys())
	ids.sort()
	return ids


func _build(pos: Vector2i, stall_id: String = TEA) -> StallInstance:
	## A stall on the street without spending the turn's play.
	return BoardSystem.deploy_stall(ContentRegistry.get_definition("stalls", stall_id) as StallDefinition, pos)


func _slots() -> Array[Vector2i]:
	return BoardSystem.board.get_valid_stall_positions()


func _play(imp_id: String, pos: Vector2i) -> CardInstance:
	var card := give_card(imp_id)
	assert_true(await session.play_card(card, pos), "%s played on %s" % [imp_id, pos])
	return card


# =============================================================================
# Data contract
# =============================================================================

func test_there_is_at_least_one_imp():
	assert_true(_imp_ids().has("barker"), "the Barker ships")


func test_every_imp_is_an_imp_card_with_a_valid_status():
	for imp_id in _imp_ids():
		var def := ContentRegistry.get_card_definition(imp_id)
		assert_true(def is ImpDefinition, "%s is an ImpDefinition" % imp_id)
		assert_eq(def.card_type, "imp")
		var status := (def as ImpDefinition).get_status_definition()
		assert_not_null(status, "%s has its status" % imp_id)
		assert_eq(status.applicable_to, ["stall"] as Array[String], "%s: stalls only" % imp_id)
		assert_false(status.cleansable, "%s: not cleansable" % imp_id)
		assert_false(status.hidden, "%s: shown" % imp_id)
		assert_false(status.has_stack_limit(), "%s: one stack per Imp" % imp_id)
		assert_false(def.get_description().is_empty(), "%s has card text" % imp_id)
		assert_eq(def.get_description(), status.get_description(), "%s: card text is its status's" % imp_id)
		assert_false(def.is_unique(), "%s: not unique" % imp_id)


func test_the_card_face_reads_imp():
	for imp_id in _imp_ids():
		var card := CardInstance.new(ContentRegistry.get_card_definition(imp_id))
		var spec := HanafudaCardAdapter.spec_for(card)
		assert_eq(spec["kind"], "imp")
		assert_true(spec["targeted"], "targeted")
		assert_eq(HanafudaCard.TYPE_LABELS["imp"], "Imp")
		var rows := HanafudaCardAdapter.tooltip_rows(card)
		assert_eq(rows[0][0], "Imp", "the type row comes first")


func test_imps_are_not_in_the_shop():
	for hero_id in ["hustler", "tamer"]:
		var shop := ShopSystem.new()
		shop._build_pool(hero_id)
		for def in shop._stall_pool + shop._spell_pool + shop._relic_pool:
			assert_false(def is ImpDefinition, "%s shop has no Imp" % hero_id)


# =============================================================================
# Targets and play
# =============================================================================

func test_no_stall_no_target():
	await start_session()
	for imp_id in _imp_ids():
		var card := give_card(imp_id)
		assert_false(session.has_any_target(card), "%s: nothing to play on yet" % imp_id)


func test_targets_are_your_stalls_only():
	await start_session()
	var slots := _slots()
	_build(slots[0])
	_build(slots[2], "stone_stacking")
	BoardSystem.deploy_relic(ContentRegistry.get_definition("relics", "conch") as RelicDefinition, slots[4])
	for imp_id in _imp_ids():
		var card := give_card(imp_id)
		assert_eq(session.get_targets(card), [slots[0], slots[2]], "%s: the two stalls, not slots or relics" % imp_id)
		assert_false(session.is_valid_target(card, null), "needs a target")


func test_playing_an_imp_uses_the_play_and_nothing_else():
	await start_session()
	var slot := _slots()[1]
	var tea := _build(slot)
	var tokens := GameManager.tokens
	for imp_id in _imp_ids():
		var casts: Array = []
		var on_cast := func(def, _pos, _entity) -> void: casts.append(def)
		EventBus.spell_cast.connect(on_cast)
		var card := await _play(imp_id, slot)
		EventBus.spell_cast.disconnect(on_cast)
		assert_eq(GameManager.tokens, tokens, "no Jade cost")
		assert_eq(card.location, CardInstance.Location.PLAYED, "stays PLAYED while on its stall")
		assert_false(card in session.get_hand())
		assert_true(casts.is_empty(), "not a Spell")
		assert_true(tea.has_status((card.definition as ImpDefinition).status), "its status is on the stall")
		assert_eq(session.imp_system.get_imps(tea), [card])
		assert_same(BoardSystem.get_stall_at(slot), tea, "no slot taken: the stall is still there")
		assert_eq(BoardSystem.stalls.size(), 1, "not a stall")
		assert_true(BoardSystem.relics.is_empty(), "not a relic")
		var stall := give_card(TEA)
		assert_false(session.can_play_card(stall), "the turn's play is spent")
		await next_turn()


func test_legal_actions_list_imp_plays():
	await start_session()
	var slot := _slots()[0]
	_build(slot)
	var card := give_card("barker")
	var plays := session.get_legal_actions().filter(func(a: Dictionary) -> bool: return a.card == card)
	assert_eq(plays.size(), 1)
	assert_eq(plays[0].target, slot)


func test_status_immunity_does_not_turn_an_imp_away():
	await start_session()
	var slot := _slots()[0]
	var smithy := _build(slot, "blacksmith")
	var card := await _play("barker", slot)
	assert_true(smithy.has_status("barker"), "an Imp is not an affliction")
	assert_eq(session.imp_system.get_imps(smithy), [card])


# =============================================================================
# Lifetime: Merge, the Night's end, next Night
# =============================================================================

func test_a_merge_keeps_the_imp():
	await start_session()
	var slot := _slots()[0]
	var tea := _build(slot)
	var card := await _play("barker", slot)
	_build(slot)
	assert_eq(tea.current_tier, 2, "merged")
	assert_true(tea.has_status("barker"))
	assert_eq(session.imp_system.get_imps(tea), [card])
	assert_eq(EntryReach.get_reach(tea), 1, "its rule still works")
	assert_true(removed.is_empty())


func test_the_night_ending_removes_no_imp_and_the_card_comes_back():
	RunProgression.start_run("hustler", "standard_run", RUN_SEED)
	await start_session()
	var barker: CardInstance = null
	for card in GameManager.current_run.deck:
		if card.definition.id == "barker":
			barker = card
	assert_not_null(barker, "the Hustler starts with a Barker")
	if barker.location == CardInstance.Location.DECK:
		session.deck_system.draw_pile.erase(barker)
		barker.location = CardInstance.Location.HAND
		session.deck_system.hand.append(barker)
	var slot := _slots()[0]
	_build(slot)
	var stall := BoardSystem.get_stall_at(slot)
	assert_true(await session.play_card(barker, slot))
	assert_eq(barker.location, CardInstance.Location.PLAYED)
	TurnSystem.stop_level()
	await session.settle()
	session.teardown()
	assert_true(removed.is_empty(), "teardown is silent")
	assert_true(session.imp_system.get_imps(stall).is_empty(), "forgotten")
	assert_true(session.setup_level(), "next Night")
	assert_true(barker.location in [CardInstance.Location.DECK, CardInstance.Location.HAND], "back in the deck")


# =============================================================================
# Replacement and max_imps
# =============================================================================

func test_a_new_imp_replaces_the_old_one():
	await start_session()
	var slot := _slots()[0]
	var tea := _build(slot)
	var old := await _play("barker", slot)
	await next_turn()
	var new := await _play("barker", slot)
	assert_eq(removed, [[old, tea, ImpSystem.CAUSE_REPLACED]], "the old one left, replaced")
	assert_eq(old.location, CardInstance.Location.DISCARD, "back next Night")
	assert_eq(session.imp_system.get_imps(tea), [new])
	assert_eq(tea.get_status("barker").stacks, 1, "one Imp, one stack")
	assert_eq(EntryReach.get_reach(tea), 1, "the rule is back on")


func test_max_imps_comes_from_the_stall_data():
	_tea_def().max_imps = 2
	await start_session()
	var slot := _slots()[0]
	var tea := _build(slot)
	assert_eq(tea.get_max_imps(), 2)
	var first := await _play("barker", slot)
	await next_turn()
	var second := await _play("barker", slot)
	assert_true(removed.is_empty(), "room for two")
	assert_eq(tea.get_status("barker").stacks, 2, "one stack per Imp")
	await next_turn()
	var third := await _play("barker", slot)
	assert_eq(removed, [[first, tea, ImpSystem.CAUSE_REPLACED]], "the oldest is replaced")
	assert_eq(session.imp_system.get_imps(tea), [second, third])
	assert_eq(tea.get_status("barker").stacks, 2)


func test_a_stall_that_holds_no_imp_is_no_target():
	_tea_def().max_imps = 0
	await start_session()
	_build(_slots()[0])
	assert_false(session.has_any_target(give_card("barker")), "max_imps 0")


func test_the_default_is_one_imp():
	assert_eq(StallDefinition.DEFAULT_MAX_IMPS, 1)
	for def in ContentRegistry.get_all_of_type("stalls"):
		assert_eq((def as StallDefinition).max_imps, 1, "%s holds 1 Imp" % def.id)


# =============================================================================
# The view
# =============================================================================

func test_the_view_is_told_about_each_change():
	var view := RecordingBoardView.new()
	add_child(view)
	await start_session(true, view)
	var slot := _slots()[0]
	var tea := _build(slot)
	view.calls.clear()
	await _play("barker", slot)
	var shown := view.calls_to("show_imps")
	assert_eq(shown.size(), 1)
	assert_same(shown[0].args[0], tea)
	assert_eq(shown[0].args[1], [ContentRegistry.get_card_definition("barker")] as Array[ImpDefinition])
	await next_turn()
	view.calls.clear()
	await _play("barker", slot)
	assert_eq(view.calls_to("show_imps").size(), 2, "the old one goes, the new one comes")
	TurnSystem.stop_level()
	await session.settle()
	view.calls.clear()
	session.teardown()
	assert_true(view.calls_to("show_imps").is_empty(), "nothing at the Night's end: the board goes")
	remove_child(session)
	session.free()
	session = null
	remove_child(view)
	view.free()

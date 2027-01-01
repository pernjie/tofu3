class_name ImpSystem
extends Node

## The Imps on the street this Night: which Imp card stands on which stall. A child of the
## level's GameSession, like SlotStatusSystem. The only way an Imp is put on or taken off a
## stall; nothing else applies or removes an Imp's status.
##
## - attach(card, stall) (GameSession plays an Imp card through it): the Imp's status goes on
##   the stall as an ordinary application (status_applied, its popup). It is not an
##   affliction, so on_pre_status immunities don't turn it away. One stack per Imp: two of
##   the same Imp on one stall (max_imps above 1) hold two stacks. A stall holds
##   StallInstance.get_max_imps() Imps (data "max_imps", default 1); one more replaces the
##   oldest, which leaves through remove() with CAUSE_REPLACED.
## - remove(stall, card, cause) takes one Imp off: one stack of its status (the status goes
##   with the last), the card to DISCARD (no reshuffle inside a Night: it is back next
##   Night), then EventBus.imp_removed(card, stall, cause). Every removal goes through here
##   with its cause; the planned sacrifice Spell adds its own cause and decides where its
##   card goes.
## - clear() (GameSession.teardown) forgets the Night's Imps silently: no imp_removed; the
##   statuses go with the board and every card returns to the deck next Night.
## - A Merge or upgrade keeps the Imps: the stall instance and its statuses stay
##   (StallInstance.upgrade keeps status-granted skills). There is no way to remove a stall
##   during a Night; if one is added it must remove its Imps here first ("stall_removed").
##
## State: the stall -> cards map mirrors the stalls' statuses, which NightStateSnapshot
## already captures; it changes only by card play, never between turns.
##
## The BoardView shows each stall's Imps (show_imps).

const CAUSE_REPLACED: String = "replaced"

var board_view: BoardView = null  # null when headless

var _imps: Dictionary = {}  # StallInstance -> Array[CardInstance], oldest first


func set_board_view(view: BoardView) -> void:
	board_view = view
	for stall: StallInstance in _imps:
		_show(stall)


func can_attach(card: CardInstance, stall: StallInstance) -> bool:
	## Whether the Imp card can be played on `stall`: it passes the Imp's target_filter and
	## the stall holds Imps at all (max_imps above 0). A full stall still takes it (replace).
	var def := card.definition as ImpDefinition
	return def != null and stall != null and stall.get_max_imps() > 0 and def.is_valid_stall_target(stall)


func attach(card: CardInstance, stall: StallInstance) -> bool:
	## Put the Imp card on `stall`, replacing its oldest Imp(s) if the stall is full.
	## Returns false (changing nothing) if it can't go there. Does NOT play the batch.
	if not can_attach(card, stall):
		push_error("ImpSystem: %s can't go on %s" % [card.definition.id, stall.definition.id])
		return false
	var def := card.definition as ImpDefinition
	var imps := get_imps(stall)
	while imps.size() >= stall.get_max_imps():
		remove(stall, imps.pop_front(), CAUSE_REPLACED)
	var instance := BoardSystem.apply_status_effect(stall, def.status)
	if instance == null:
		return false
	EventBus.status_applied.emit(stall, instance)
	imps.append(card)
	_imps[stall] = imps
	_show(stall)
	return true


func remove(stall: StallInstance, card: CardInstance, cause: String) -> void:
	## Take one Imp off its stall (see the header). Does NOT play the batch.
	var imps := get_imps(stall)
	if card not in imps:
		push_error("ImpSystem: %s is not on %s" % [card.definition.id, stall.definition.id])
		return
	imps.erase(card)
	if imps.is_empty():
		_imps.erase(stall)
	else:
		_imps[stall] = imps
	var status: StatusEffectInstance = stall.get_status((card.definition as ImpDefinition).status)
	if status:
		BoardSystem.consume_status_stacks(stall, status, 1)
	card.location = CardInstance.Location.DISCARD
	_show(stall)
	EventBus.imp_removed.emit(card, stall, cause)


func clear() -> void:
	## Forget every Imp at the end of the Night, silently (GameSession.teardown).
	_imps.clear()


func get_imps(stall: StallInstance) -> Array[CardInstance]:
	## The Imp cards on `stall`, oldest first ([] for none).
	var imps: Array[CardInstance] = []
	imps.assign(_imps.get(stall, []))
	return imps


func _show(stall: StallInstance) -> void:
	if board_view == null:
		return
	var defs: Array[ImpDefinition] = []
	for card in get_imps(stall):
		defs.append(card.definition as ImpDefinition)
	board_view.show_imps(stall, defs)

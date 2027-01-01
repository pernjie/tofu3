class_name SlotStatusSystem
extends Node

## Slot-held statuses: a status marked on a placement slot for the Night is held on
## whatever stall stands on that slot (the Hustler's Bright Star / Dark Star spots,
## HeroMechanic feng_shui). A child of the level's GameSession, like AuraSystem.
##
## - A stall placed on a marked slot gains each of the slot's statuses
##   (BoardSystem.inflict_status: an ordinary application, with its popup; an
##   on_pre_status block still applies). Marking a slot that already has a stall applies
##   them at once.
## - A Merge keeps the statuses (StallInstance.upgrade never touches its statuses).
## - Relics never gain them: only stall_placed is read, and the statuses are
##   "applicable_to": ["stall"].
## - Slot statuses should be "cleansable": false, so only unmarking (clear) removes them.
## - Marks last the whole Night and carry no per-turn state (nothing for NightStateSnapshot).
##
## The BoardView shows the marks (show_slot_marks), empty slots included.

var board_view: BoardView = null  # null when headless

var _marks: Dictionary = {}  # Vector2i -> Array[String] status ids, in marking order


func _ready() -> void:
	EventBus.stall_placed.connect(_on_stall_placed)


func set_board_view(view: BoardView) -> void:
	board_view = view
	_show_marks()


func mark_slot(pos: Vector2i, status_id: String) -> void:
	## Mark `pos` with `status_id` for the rest of the Night.
	if BoardSystem.board == null or not BoardSystem.board.can_place_at(pos):
		push_warning("SlotStatusSystem: %s is not a placement slot" % pos)
		return
	if ContentRegistry.get_definition("status_effects", status_id) == null:
		push_error("SlotStatusSystem: status not found: " + status_id)
		return
	var ids: Array[String] = get_status_ids_at(pos)
	if status_id in ids:
		return
	ids.append(status_id)
	_marks[pos] = ids
	var stall: StallInstance = BoardSystem.get_stall_at(pos)
	if stall:
		BoardSystem.inflict_status(stall, status_id)
	_show_marks()


func clear() -> void:
	## Drop every mark (GameSession.teardown). Statuses already on stalls go with the board.
	_marks.clear()
	_show_marks()


func get_status_ids_at(pos: Vector2i) -> Array[String]:
	## The statuses marked on `pos`, in marking order ([] for an unmarked slot).
	var ids: Array[String] = []
	ids.assign(_marks.get(pos, []))
	return ids


func get_marks() -> Dictionary:
	## Every marked slot: Vector2i -> Array[StatusEffectDefinition], in marking order.
	var marks: Dictionary = {}
	for pos: Vector2i in _marks:
		var defs: Array[StatusEffectDefinition] = []
		for status_id: String in _marks[pos]:
			defs.append(ContentRegistry.get_definition("status_effects", status_id) as StatusEffectDefinition)
		marks[pos] = defs
	return marks


func _on_stall_placed(stall: StallInstance, _tile) -> void:
	for status_id in get_status_ids_at(stall.board_position):
		BoardSystem.inflict_status(stall, status_id)


func _show_marks() -> void:
	if board_view:
		board_view.show_slot_marks(get_marks())

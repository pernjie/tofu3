# test/helpers/recording_board_view.gd
extends BoardView

## BoardView that renders nothing and records every call as
## {"method": String, "args": Array}. Proves the simulation drives the board
## only through the BoardView contract (a non-2D view works unchanged).
## Status calls are recorded as shown (queue_status_*, after BoardView drops hidden
## statuses).
## Tiles map to 10x10 viewport squares.

const TILE_PX: float = 10.0

var calls: Array[Dictionary] = []
var board: Board = null
var guests: Dictionary = {}  # instance_id -> GuestInstance
var placement_card: CardDefinition = null
var aura_source: BaseInstance = null
var slot_marks: Dictionary = {}  # the last show_slot_marks()


func calls_to(method: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for call in calls:
		if call.method == method:
			found.append(call)
	return found


func _record(method: String, args: Array = []) -> void:
	calls.append({"method": method, "args": args})


func setup(p_board: Board, aura_system: AuraSystem) -> void:
	board = p_board
	_record("setup", [p_board, aura_system])


func fit_to_viewport() -> void:
	_record("fit_to_viewport")


func add_guest(guest: GuestInstance) -> void:
	guests[guest.instance_id] = guest
	_record("add_guest", [guest])


func remove_guest(guest: GuestInstance) -> void:
	guests.erase(guest.instance_id)
	_record("remove_guest", [guest])


func add_stall(stall: StallInstance, pos: Vector2i) -> void:
	_record("add_stall", [stall, pos])


func add_relic(relic: RelicInstance, pos: Vector2i) -> void:
	_record("add_relic", [relic, pos])


func refresh(target: BaseInstance) -> void:
	_record("refresh", [target])


func refresh_stall_labels(stall: StallInstance) -> void:
	_record("refresh_stall_labels", [stall])


func queue_guest_spawn(guest: GuestInstance, slot: GuestSlot) -> void:
	_record("queue_guest_spawn", [guest, slot])


func queue_guest_move(guest: GuestInstance, slot: GuestSlot) -> void:
	_record("queue_guest_move", [guest, slot])


func queue_guest_enter_stall(guest: GuestInstance, slot: GuestSlot) -> void:
	_record("queue_guest_enter_stall", [guest, slot])


func queue_guest_reposition(guest: GuestInstance, slot: GuestSlot) -> void:
	_record("queue_guest_reposition", [guest, slot])


func queue_guest_ascend(guest: GuestInstance) -> void:
	_record("queue_guest_ascend", [guest])


func queue_guest_descend(guest: GuestInstance) -> void:
	_record("queue_guest_descend", [guest])


func queue_guest_banish(guest: GuestInstance) -> void:
	_record("queue_guest_banish", [guest])


func queue_need_fulfilled(guest: GuestInstance, amount: int, need_type: String) -> void:
	_record("queue_need_fulfilled", [guest, amount, need_type])


func queue_need_transformed(guest: GuestInstance, from_type: String, to_type: String) -> void:
	_record("queue_need_transformed", [guest, from_type, to_type])


func queue_serve_bonus(guest: GuestInstance, amount: int) -> void:
	_record("queue_serve_bonus", [guest, amount])


func queue_need_changed(guest: GuestInstance, need_type: String, delta: int) -> void:
	_record("queue_need_changed", [guest, need_type, delta])


func queue_guest_form_changed(guest: GuestInstance, form: String) -> void:
	_record("queue_guest_form_changed", [guest, form])


func queue_service_blocked(guest: GuestInstance) -> void:
	_record("queue_service_blocked", [guest])


func queue_entry_blocked(guest: GuestInstance) -> void:
	_record("queue_entry_blocked", [guest])


func queue_banish_blocked(guest: GuestInstance) -> void:
	_record("queue_banish_blocked", [guest])


func queue_service_tick(guest: GuestInstance, turns_remaining: int) -> void:
	_record("queue_service_tick", [guest, turns_remaining])


func queue_wait_tick(guest: GuestInstance, turns_remaining: int) -> void:
	_record("queue_wait_tick", [guest, turns_remaining])


func queue_stall_restocked(stall: StallInstance) -> void:
	_record("queue_stall_restocked", [stall])


func queue_stall_need_type_changed(stall: StallInstance, old_type: String, new_type: String) -> void:
	_record("queue_stall_need_type_changed", [stall, old_type, new_type])


func _show_status_applied(target: BaseInstance, status_def: StatusEffectDefinition, stacks: int) -> void:
	_record("queue_status_applied", [target, status_def, stacks])


func _show_status_removed(target: BaseInstance, status_def: StatusEffectDefinition) -> void:
	_record("queue_status_removed", [target, status_def])


func _show_status_stacks_changed(target: BaseInstance, status_def: StatusEffectDefinition, delta: int) -> void:
	_record("queue_status_stacks_changed", [target, status_def, delta])


func _show_status_blocked(target: BaseInstance, status_def: StatusEffectDefinition) -> void:
	_record("queue_status_blocked", [target, status_def])


func show_slot_marks(marks: Dictionary) -> void:
	slot_marks = marks
	_record("show_slot_marks", [marks])


func show_imps(stall: StallInstance, imps: Array[ImpDefinition]) -> void:
	_record("show_imps", [stall, imps])


func set_placement_mode(enabled: bool, card_def: CardDefinition = null, targets: Array = []) -> void:
	placement_card = card_def if enabled else null
	_record("set_placement_mode", [enabled, card_def, targets])


func is_placement_active() -> bool:
	return placement_card != null


func select_aura_source(source: BaseInstance) -> void:
	aura_source = source


func clear_aura_selection() -> void:
	aura_source = null


func get_selected_aura_source() -> BaseInstance:
	return aura_source


func get_tile_viewport_rect(pos: Vector2i) -> Rect2:
	return Rect2(Vector2(pos) * TILE_PX, Vector2(TILE_PX, TILE_PX))

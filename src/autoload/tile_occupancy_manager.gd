# src/autoload/tile_occupancy_manager.gd
extends Node

## Decides which slot each guest takes when several share a path tile or a
## stall, and queues the repositioning that follows occupancy changes.
## Pure board semantics (GuestSlot: index of count); the BoardView turns slots
## into positions. Called by BoardSystem/TurnSystem after state changes,
## before AnimationCoordinator.play_batch().

var board_view: BoardView = null


func set_board_view(view: BoardView) -> void:
	board_view = view


func queue_all_repositions(skip_guests: Array[GuestInstance] = []) -> void:
	## Queue repositioning animations for all guests based on current state.
	## skip_guests: Guests to exclude (e.g., those with move animations already queued).
	if not board_view:
		return
	_queue_path_tile_repositions(skip_guests)
	_queue_stall_repositions(skip_guests)


func get_path_slot(guest: GuestInstance, tile_pos: Vector2i) -> GuestSlot:
	## The slot `guest` takes among the guests standing on path tile `tile_pos`.
	var occupants := _path_occupants(tile_pos)
	return GuestSlot.create(GuestSlot.Anchor.PATH, tile_pos, occupants.find(guest), occupants.size())


func get_joining_path_slot(tile_pos: Vector2i) -> GuestSlot:
	## The slot a guest takes on path tile `tile_pos` as one more guest there, before it is
	## counted on that tile: a guest a stall's reach calls in, walking up to the stall's entry
	## tile on its way inside (it is already in the stall, so it is no occupant of the tile).
	var occupants := _path_occupants(tile_pos)
	return GuestSlot.create(GuestSlot.Anchor.PATH, tile_pos, occupants.size(), occupants.size() + 1)


func get_stall_slot(guest: GuestInstance, stall: StallInstance) -> GuestSlot:
	## The slot `guest` takes among the guests inside `stall`.
	var occupants := _stall_occupants(stall)
	return GuestSlot.create(GuestSlot.Anchor.STALL, stall.board_position, occupants.find(guest), occupants.size())


func _path_occupants(tile_pos: Vector2i) -> Array[GuestInstance]:
	var occupants: Array[GuestInstance] = []
	for g in BoardSystem.active_guests:
		if g.is_exiting or g.is_in_stall:
			continue
		if g.current_tile and g.current_tile.position == tile_pos:
			occupants.append(g)
	return occupants


func _stall_occupants(stall: StallInstance) -> Array[GuestInstance]:
	var occupants: Array[GuestInstance] = []
	for g in stall.current_occupants:
		if not g.is_exiting:
			occupants.append(g)
	return occupants


func _queue_path_tile_repositions(skip_guests: Array[GuestInstance]) -> void:
	## Queue repositions for every guest on a path tile.
	var tile_occupants: Dictionary = {}  # Vector2i -> Array[GuestInstance]
	for guest in BoardSystem.active_guests:
		if guest.is_exiting or guest.is_in_stall:
			continue
		if not guest.current_tile:
			continue
		var pos = guest.current_tile.position
		if not tile_occupants.has(pos):
			tile_occupants[pos] = []
		tile_occupants[pos].append(guest)

	for tile_pos in tile_occupants:
		var occupants: Array = tile_occupants[tile_pos]
		for i in occupants.size():
			var guest = occupants[i]
			if guest in skip_guests:
				continue
			board_view.queue_guest_reposition(guest,
					GuestSlot.create(GuestSlot.Anchor.PATH, tile_pos, i, occupants.size()))


func _queue_stall_repositions(skip_guests: Array[GuestInstance]) -> void:
	## Queue repositions for every guest inside a stall.
	for stall in BoardSystem.get_all_stalls():
		var occupants := _stall_occupants(stall)
		for i in occupants.size():
			var guest = occupants[i]
			if guest in skip_guests:
				continue
			board_view.queue_guest_reposition(guest,
					GuestSlot.create(GuestSlot.Anchor.STALL, stall.board_position, i, occupants.size()))

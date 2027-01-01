@abstract
class_name BoardView
extends Node

## Contract between the level's simulation and whatever renders the board.
##
## GameSession, BoardSystem, TurnSystem, StatusEffectSystem,
## TileOccupancyManager and skill effects only ever talk to the board through
## this class, in board terms: instances, tile coordinates (Vector2i) and
## GuestSlot. They never see entities, nodes, pixels or world positions, so a
## 2D view (BoardVisual) and a 3D view (the terraced street) are
## interchangeable. Headless sessions simply have no view (null).
##
## Implementations own their entities and coordinate space. The queue_*
## methods build the view's animation for an event and add it to
## AnimationCoordinator's current batch (the simulation then awaits
## play_batch()); they are no-ops for instances the view has no entity for.
##
## game.gd (input/HUD) additionally uses the placement/aura highlighting,
## slot_clicked and the viewport queries below. Viewport positions are in the
## root viewport's canvas coordinates: the same space as
## Control.get_global_rect() and InputEventMouse.position.

## A placement slot or path tile the player may act on was clicked.
signal slot_clicked(pos: Vector2i)


# =============================================================================
# Lifecycle
# =============================================================================

## Build the view for a freshly set-up board. Called once per level, before
## any entity is added.
@abstract func setup(board: Board, aura_system: AuraSystem) -> void


## Frame the whole board inside the current viewport (2D: centre it; 3D: fit
## the camera). Implementations also refit themselves on viewport resize.
@abstract func fit_to_viewport() -> void


# =============================================================================
# Entities
# =============================================================================

@abstract func add_guest(guest: GuestInstance) -> void


## Drop a guest's entity immediately (its exit animation has already played).
@abstract func remove_guest(guest: GuestInstance) -> void


@abstract func add_stall(stall: StallInstance, pos: Vector2i) -> void


@abstract func add_relic(relic: RelicInstance, pos: Vector2i) -> void


## Re-read a guest, stall or relic's state into its entity (no animation).
@abstract func refresh(target: BaseInstance) -> void


## Update only a stall's stock/cooldown/need readouts (no animation).
@abstract func refresh_stall_labels(stall: StallInstance) -> void


# =============================================================================
# Guest motion (queued)
# =============================================================================

## Appear at `slot` (on the guest's current path tile).
@abstract func queue_guest_spawn(guest: GuestInstance, slot: GuestSlot) -> void


## Walk along the path to `slot`. The slot becomes the guest's remembered
## path position.
@abstract func queue_guest_move(guest: GuestInstance, slot: GuestSlot) -> void


@abstract func queue_guest_enter_stall(guest: GuestInstance, slot: GuestSlot) -> void


## Shuffle within a tile/stall to `slot` because occupancy changed.
@abstract func queue_guest_reposition(guest: GuestInstance, slot: GuestSlot) -> void


@abstract func queue_guest_ascend(guest: GuestInstance) -> void


@abstract func queue_guest_descend(guest: GuestInstance) -> void


@abstract func queue_guest_banish(guest: GuestInstance) -> void


# =============================================================================
# Guest feedback (queued)
# =============================================================================

@abstract func queue_need_fulfilled(guest: GuestInstance, amount: int, need_type: String) -> void


@abstract func queue_need_transformed(guest: GuestInstance, from_type: String, to_type: String) -> void


## A guest's need grew or shrank by `delta` (ModifyNeedEffect, e.g. the Hungry Traveler's
## +1 Food need). Not a fulfillment: the guest needs more (or less) than before.
@abstract func queue_need_changed(guest: GuestInstance, need_type: String, delta: int) -> void


## A once-per-serve bonus (modify_fulfillment "once_per_serve", e.g. the Pilgrim's on a
## stall's first serve) added `amount` to this serve (ServeResolver). Queued just before
## the serve's Need fulfilled, whose amount already includes it.
@abstract func queue_serve_bonus(guest: GuestInstance, amount: int) -> void


## The guest changed form (SetFormEffect): its look changes, nothing else.
@abstract func queue_guest_form_changed(guest: GuestInstance, form: String) -> void


@abstract func queue_service_blocked(guest: GuestInstance) -> void


@abstract func queue_entry_blocked(guest: GuestInstance) -> void


@abstract func queue_banish_blocked(guest: GuestInstance) -> void


@abstract func queue_service_tick(guest: GuestInstance, turns_remaining: int) -> void


@abstract func queue_wait_tick(guest: GuestInstance, turns_remaining: int) -> void


# =============================================================================
# Stall feedback (queued)
# =============================================================================

@abstract func queue_stall_restocked(stall: StallInstance) -> void


@abstract func queue_stall_need_type_changed(stall: StallInstance, old_type: String, new_type: String) -> void


# =============================================================================
# Status effects on any guest / stall / relic (queued)
# =============================================================================
# The simulation reports every status change here; a hidden status
# (StatusEffectDefinition.hidden, Hopscotch) stops at these calls, so no view ever
# shows it. Views implement the _show_status_* methods.

func queue_status_applied(target: BaseInstance, status_def: StatusEffectDefinition, stacks: int) -> void:
	if not status_def.hidden:
		_show_status_applied(target, status_def, stacks)


func queue_status_removed(target: BaseInstance, status_def: StatusEffectDefinition) -> void:
	if not status_def.hidden:
		_show_status_removed(target, status_def)


func queue_status_stacks_changed(target: BaseInstance, status_def: StatusEffectDefinition, delta: int) -> void:
	if not status_def.hidden:
		_show_status_stacks_changed(target, status_def, delta)


## A status was prevented from applying (e.g. by an on_pre_status skill).
func queue_status_blocked(target: BaseInstance, status_def: StatusEffectDefinition) -> void:
	if not status_def.hidden:
		_show_status_blocked(target, status_def)


@abstract func _show_status_applied(target: BaseInstance, status_def: StatusEffectDefinition, stacks: int) -> void


@abstract func _show_status_removed(target: BaseInstance, status_def: StatusEffectDefinition) -> void


@abstract func _show_status_stacks_changed(target: BaseInstance, status_def: StatusEffectDefinition,
		delta: int) -> void


@abstract func _show_status_blocked(target: BaseInstance, status_def: StatusEffectDefinition) -> void


# =============================================================================
# Slot marks (SlotStatusSystem)
# =============================================================================

## Show the Night's marked placement slots (the Hustler's spots): Vector2i ->
## Array[StatusEffectDefinition] (buffs are good spots, debuffs bad ones). Replaces any
## earlier marks; {} clears them. Called when the Night is set up, before the player
## builds, and whenever the marks change. Marks belong to the slot, so they show on empty
## slots and stay under whatever is placed there.
@abstract func show_slot_marks(marks: Dictionary) -> void


# =============================================================================
# Imps (ImpSystem)
# =============================================================================

## Show the Imps on `stall` (oldest first; [] = none left). Called whenever they change.
## Imps belong to their stall: a view drops them with the stall's own visuals.
@abstract func show_imps(stall: StallInstance, imps: Array[ImpDefinition]) -> void


# =============================================================================
# Placement & aura highlighting (input layer)
# =============================================================================

## Enter placement/targeting for `card_def`, or leave it with enabled = false.
## `targets` are the card's valid board targets (GameSession.get_targets: the
## single source of placement rules); the view highlights them and limits
## slot_clicked to them.
@abstract func set_placement_mode(enabled: bool, card_def: CardDefinition = null, targets: Array = []) -> void


@abstract func is_placement_active() -> bool


@abstract func select_aura_source(source: BaseInstance) -> void


@abstract func clear_aura_selection() -> void


## The entity whose aura range is highlighted, or null.
@abstract func get_selected_aura_source() -> BaseInstance


# =============================================================================
# Viewport queries (UI anchoring, tests, smoke runs)
# =============================================================================

## On-screen rect covering a tile or placement slot, in viewport coordinates.
@abstract func get_tile_viewport_rect(pos: Vector2i) -> Rect2


## Point to click to target a tile or placement slot, in viewport coordinates.
func get_tile_viewport_position(pos: Vector2i) -> Vector2:
	return get_tile_viewport_rect(pos).get_center()


## Board cell (placement slot or path tile) under a viewport point, or null.
## Used for drag-to-place: the dragged card asks what it is over.
func pick_target(_viewport_pos: Vector2) -> Variant:
	return null


## Highlight `target` as the hovered drop target while a card is dragged
## (null clears it). Views without drag feedback ignore it.
func set_hover_target(_target: Variant) -> void:
	pass

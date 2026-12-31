# src/systems/status_effect_system.gd
class_name StatusEffectSystem
extends Node

## Manages status effect lifecycle: apply, tick, remove.
## Processes on_turn_end_effects (stack decay) and handles cleanup.
##
## Stack types: "time" statuses lose stacks at TURN_END (on_turn_end_effects);
## "trigger" statuses are charges, spent only by a consume_status_stacks effect in
## one of their granted skills (remove_stacks below), never by the turn tick;
## "passive" statuses last until removed.
##
## Fresh-application grace: a time status newly applied to an entity that doesn't
## have it skips its first TURN_END tick (StatusEffectInstance.skip_next_decay),
## so a status applied mid-turn lasts through the next turn. Stacks added to an
## existing status don't re-arm it. Instances are created in two places, both
## through _attach (modifiers, granted skills, tracking): apply_status (a new
## application) and copy_statuses (a clone's exact copy of another entity's
## statuses, not an application). Summons start with no statuses; there is no
## save/load.

var trigger_system = null  # Set externally
var board_view: BoardView = null  # Set externally (for tick visuals); null when headless

# Entities with active status effects — avoids scanning BoardSystem
var _tracked_entities: Array[BaseInstance] = []


func set_trigger_system(system) -> void:
	trigger_system = system


func set_board_view(view: BoardView) -> void:
	board_view = view


func _ready() -> void:
	EventBus.turn_ended.connect(_on_turn_ended)
	EventBus.guest_ascended.connect(_on_guest_exiting)
	EventBus.guest_descended.connect(_on_guest_exiting)
	EventBus.guest_banished.connect(_on_guest_exiting)


# =============================================================================
# Public API
# =============================================================================

func apply_status(target: BaseInstance, status_id: String, stacks: int = 1) -> StatusEffectInstance:
	## Apply a status effect to an entity. Handles stacking with existing effects.
	## State only: does NOT emit events or queue visuals. Caller handles both.
	## Returns the StatusEffectInstance (new or existing), or null on failure.
	var status_def = ContentRegistry.get_definition("status_effects", status_id)
	if not status_def:
		push_warning("StatusEffectSystem: status not found: %s" % status_id)
		return null

	if not _is_applicable(status_def, target):
		return null

	# Check for existing: more stacks, no new grace (skip_next_decay untouched)
	var existing = target.get_status(status_id)
	if existing:
		existing.add_stacks(stacks)
		return existing

	# Create new (a fresh application: time statuses skip their first decay tick)
	var instance = StatusEffectInstance.new(status_def, target)
	if stacks > 1:
		instance.stacks = status_def.clamp_stacks(stacks)
	instance.skip_next_decay = status_def.stack_type == "time"
	_attach(target, instance)
	return instance


func copy_statuses(source: BaseInstance, target: BaseInstance,
		skip_status_ids: Array[String] = []) -> Array[StatusEffectInstance]:
	## Give target an exact copy of every status source has (a clone): same stacks and
	## decay grace (StatusEffectInstance.copy_for), so each copy expires when its
	## original does. Each copy has its own modifiers on target and its own granted
	## SkillInstances owned by target, and is independent from then on. Not an
	## application: no on_pre_status, no fresh-application grace, no events or
	## visuals (caller handles visuals). Skips the statuses in skip_status_ids (the
	## caller's call: BoardSystem.clone_guest skips aura holds) and any status target
	## already has. Returns the copies in source's order.
	var copies: Array[StatusEffectInstance] = []
	for status in source.status_effects.duplicate():
		if not status or not status.definition:
			continue
		var status_id: String = status.definition.id
		if status_id in skip_status_ids or not _is_applicable(status.definition, target):
			continue
		if target.has_status(status_id):
			push_warning("StatusEffectSystem: %s already has %s, not copied" % [target.instance_id, status_id])
			continue
		var copy: StatusEffectInstance = status.copy_for(target)
		_attach(target, copy)
		copies.append(copy)
	return copies


func remove_status(target: BaseInstance, status_id: String) -> void:
	## Fully remove a status effect from an entity.
	## State only: does NOT emit events or queue visuals. Caller handles both.
	var existing = target.get_status(status_id)
	if not existing:
		return

	existing.on_remove(trigger_system)
	target.remove_status_effect(existing)

	# Untrack entity if no effects remain
	if target.status_effects.is_empty():
		_tracked_entities.erase(target)


func remove_status_instance(target: BaseInstance, instance: StatusEffectInstance) -> void:
	## Remove a specific status effect instance.
	## State only: does NOT emit events or queue visuals. Caller handles both.
	instance.on_remove(trigger_system)
	target.remove_status_effect(instance)

	# Untrack entity if no effects remain
	if target.status_effects.is_empty():
		_tracked_entities.erase(target)


func remove_stacks(target: BaseInstance, instance: StatusEffectInstance, amount: int) -> bool:
	## Spend stacks of a status (trigger-consumed charges). Removes the status
	## entirely (modifiers + granted skills) when it reaches 0. Returns true if it
	## was removed. State only: does NOT emit events or queue visuals.
	if amount <= 0:
		return false
	if instance.remove_stacks(amount):
		remove_status_instance(target, instance)
		return true
	return false


func _is_applicable(status_def: StatusEffectDefinition, target: BaseInstance) -> bool:
	var entity_type = target.get_entity_type()
	if not status_def.applicable_to.is_empty() and entity_type not in status_def.applicable_to:
		push_warning("StatusEffectSystem: %s not applicable to %s" % [status_def.id, entity_type])
		return false
	return true


func _attach(target: BaseInstance, instance: StatusEffectInstance) -> void:
	## Put a new instance (fresh or copied) on target: its stat modifiers, its granted
	## skills (registered with the trigger system) and tracking for the turn tick.
	instance.apply_modifiers()
	instance.grant_skills(trigger_system)
	target.add_status_effect(instance)
	if target not in _tracked_entities:
		_tracked_entities.append(target)


# =============================================================================
# Turn Tick
# =============================================================================

func _on_guest_exiting(guest) -> void:
	## Clean up all status effects when a guest leaves the board.
	## No visual needed — entity is being removed.
	var effects = guest.status_effects.duplicate()
	for effect in effects:
		remove_status_instance(guest, effect)
		EventBus.status_removed.emit(guest, effect)


func _on_turn_ended(_turn_number: int) -> void:
	_tick_all_status_effects()


func _tick_all_status_effects() -> void:
	## Process on_turn_end_effects for all active status effects.
	## Collects removals first, queues visuals for all changes, then processes removals.
	## Visual-only: no new events emitted for tick-based stack decay.
	var to_remove: Array = []

	for entity in _tracked_entities.duplicate():
		var effects = entity.status_effects.duplicate()
		for effect in effects:
			if not effect or not effect.definition:
				continue

			var old_stacks = effect.stacks
			var should_remove = _tick_effect(effect)

			if should_remove:
				to_remove.append({"target": entity, "instance": effect})
				if board_view:
					board_view.queue_status_removed(entity, effect.definition)
			elif effect.stacks != old_stacks:
				var delta = effect.stacks - old_stacks
				if board_view:
					board_view.queue_status_stacks_changed(entity, effect.definition, delta)

	# Process removals (state cleanup + events)
	for removal in to_remove:
		remove_status_instance(removal.target, removal.instance)
		EventBus.status_removed.emit(removal.target, removal.instance)


func _tick_effect(effect: StatusEffectInstance) -> bool:
	## Process one tick of a status effect. Returns true if it should be removed.
	if effect.definition.stack_type != "time":
		return false

	# Fresh-application grace: the first TURN_END after a new application only
	# clears the flag, so the status is live for the whole next turn.
	if effect.skip_next_decay:
		effect.skip_next_decay = false
		return false

	# Process on_turn_end_effects
	for effect_data in effect.definition.on_turn_end_effects:
		var effect_type = effect_data.get("type", "")
		match effect_type:
			"remove_stacks":
				var amount = effect_data.get("amount", 1)
				var should_remove = effect.remove_stacks(amount)
				if should_remove:
					return true

	return false


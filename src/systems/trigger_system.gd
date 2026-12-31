# src/systems/trigger_system.gd
extends Node

## Central orchestrator connecting EventBus signals to skill execution.
## Maintains a registry of all active skills and triggers them on relevant events.

const MAX_TRIGGER_DEPTH: int = 10

# Registry of skills by trigger type
var _skills_by_trigger: Dictionary = {}  # trigger_type -> Array[SkillInstance]
var _trigger_depth: int = 0
var pending_deferred_requests: Array = []  # Deferred effect requests awaiting UI resolution
# Skills unregistered while a trigger call is iterating (depth > 0). They stop
# firing at once but stay in _skills_by_trigger until the outermost call returns,
# so no loop over a registry list is mutated mid-iteration.
var _pending_unregister: Dictionary = {}  # SkillInstance -> true
# Actions queued by effects with after_trigger(), keyed by the trigger depth
# they were queued at; each runs when that trigger call finishes.
var _after_trigger_actions: Dictionary = {}  # int depth -> Array[Callable]


func _ready() -> void:
	_connect_event_bus_signals()


func _connect_event_bus_signals() -> void:
	## Connect to all relevant EventBus signals.
	# Game flow
	EventBus.turn_started.connect(_on_turn_started)
	EventBus.turn_ended.connect(_on_turn_ended)
	EventBus.phase_changed.connect(_on_phase_changed)

	# Guest events
	EventBus.guest_spawned.connect(_on_guest_spawned)
	EventBus.guest_moved.connect(_on_guest_moved)
	EventBus.guest_served.connect(_on_guest_served)
	EventBus.guest_need_fulfilled.connect(_on_guest_need_fulfilled)
	EventBus.guest_ascended.connect(_on_guest_ascended)
	EventBus.guest_descended.connect(_on_guest_descended)
	EventBus.guest_banished.connect(_on_guest_banished)

	# Stall events
	EventBus.stall_placed.connect(_on_stall_placed)
	EventBus.stall_upgraded.connect(_on_stall_upgraded)
	EventBus.stall_restocked.connect(_on_stall_restocked)

	# Relic events
	EventBus.relic_placed.connect(_on_relic_placed)

	# Card events
	EventBus.card_played.connect(_on_card_played)
	EventBus.spell_cast.connect(_on_spell_cast)

	# Status events
	EventBus.status_applied.connect(_on_status_applied)
	EventBus.status_removed.connect(_on_status_removed)

	EventBus.guest_entered_stall.connect(_on_guest_entered_stall)

	# Beast events
	EventBus.beast_interacted.connect(_on_beast_interacted)

	# Midnight
	EventBus.midnight_reached.connect(_on_midnight_reached)

	# Level flow
	EventBus.level_started.connect(_on_level_started)


# =============================================================================
# Skill Registration
# =============================================================================

func register_skill(skill: SkillInstance) -> void:
	## Register a skill to be triggered on relevant events.
	if not skill or not skill.definition:
		return

	var trigger_type = skill.definition.trigger_type
	# Aura skills are managed by AuraSystem, not TriggerSystem
	if trigger_type == "aura":
		return

	if not _skills_by_trigger.has(trigger_type):
		_skills_by_trigger[trigger_type] = []

	var was_active := is_registered(skill)
	_pending_unregister.erase(skill)
	if skill not in _skills_by_trigger[trigger_type]:
		_skills_by_trigger[trigger_type].append(skill)
	if not was_active:
		_notify_if_passive(skill)


func unregister_skill(skill: SkillInstance) -> void:
	## Remove a skill from the registry. During a trigger call (e.g. a status
	## granted the skill and lost its last stack while its trigger fires), the
	## skill stops firing immediately and is erased once the outermost trigger
	## call returns, so the loops below never see their list shrink.
	if not skill or not skill.definition:
		return

	var trigger_type = skill.definition.trigger_type
	if not _skills_by_trigger.has(trigger_type):
		return
	var was_active := is_registered(skill)
	if _trigger_depth > 0:
		if skill in _skills_by_trigger[trigger_type]:
			_pending_unregister[skill] = true
	else:
		_skills_by_trigger[trigger_type].erase(skill)
	if was_active:
		_notify_if_passive(skill)


func register_entity_skills(entity: BaseInstance) -> void:
	## Register all skills from an entity.
	for skill in entity.skill_instances:
		register_skill(skill)


func unregister_entity_skills(entity: BaseInstance) -> void:
	## Unregister all skills from an entity.
	for skill in entity.skill_instances:
		unregister_skill(skill)


func clear_all() -> void:
	## Clear all registered skills and reset state.
	var had_passive := not get_active_skills("passive").is_empty()
	_skills_by_trigger.clear()
	_trigger_depth = 0
	pending_deferred_requests.clear()
	_pending_unregister.clear()
	_after_trigger_actions.clear()
	if had_passive:
		EventBus.passive_skills_changed.emit()


func is_registered(skill: SkillInstance) -> bool:
	## True if the skill is registered and not pending unregistration.
	if not skill or not skill.definition or _pending_unregister.has(skill):
		return false
	var trigger_type = skill.definition.trigger_type
	return _skills_by_trigger.has(trigger_type) and skill in _skills_by_trigger[trigger_type]


func get_active_skills(trigger_type: String) -> Array[SkillInstance]:
	## Registered skills of trigger_type that are active right now (is_active, not
	## pending unregistration), in registration order. "passive" skills never fire:
	## they are on while registered (their owner is on the street) and are read
	## through here, e.g. AreaOfEffect.get_range_bonus. Each SkillInstance counts
	## once, so two copies of a card contribute twice.
	var result: Array[SkillInstance] = []
	for skill: SkillInstance in _skills_by_trigger.get(trigger_type, []):
		if skill.is_active and not _pending_unregister.has(skill):
			result.append(skill)
	return result


func _notify_if_passive(skill: SkillInstance) -> void:
	## A passive skill came on or went off: street-wide values derived from passive
	## skills (area range) may have changed.
	if skill.definition.trigger_type == "passive":
		EventBus.passive_skills_changed.emit()


func after_trigger(action: Callable) -> void:
	## Run action once the trigger call currently executing finishes, after every
	## skill of that call has fired (so they all see the same state), or now when
	## no trigger call is running. Used by consume_status_stacks: a charge status
	## spends its stack after the trigger resolves, so the last stack still
	## applies its effect and other skills on that trigger still see the status.
	if _trigger_depth <= 0:
		action.call()
		return
	if not _after_trigger_actions.has(_trigger_depth):
		_after_trigger_actions[_trigger_depth] = []
	_after_trigger_actions[_trigger_depth].append(action)


func _finish_trigger_call() -> void:
	## Closes a trigger call: runs its after_trigger actions (still inside the
	## call's depth, so any unregistration they cause is deferred), then leaves
	## the depth and, at the outermost level, erases pending unregistrations.
	while _after_trigger_actions.has(_trigger_depth):
		var actions: Array = _after_trigger_actions[_trigger_depth]
		_after_trigger_actions.erase(_trigger_depth)
		for action in actions:
			action.call()
	_trigger_depth -= 1
	if _trigger_depth == 0 and not _pending_unregister.is_empty():
		for skill in _pending_unregister:
			var trigger_type = skill.definition.trigger_type
			if _skills_by_trigger.has(trigger_type):
				_skills_by_trigger[trigger_type].erase(skill)
		_pending_unregister.clear()


# =============================================================================
# Skill Triggering
# =============================================================================

func trigger_skills(
		trigger_type: String, context: TriggerContext, snapshot: bool = false
) -> Array[SkillEffectResult]:
	## Trigger all skills of the given type with the context.
	## Returns array of results from executed effects.
	## With snapshot, only skills registered when the call starts (and still
	## registered when their turn comes) fire; skills registered by entities
	## that arrive during the call are skipped.
	var results: Array[SkillEffectResult] = []

	if _trigger_depth >= MAX_TRIGGER_DEPTH:
		_report_max_depth(trigger_type)
		return results

	if not _skills_by_trigger.has(trigger_type):
		return results

	# Auto-clear deferred requests at the start of a top-level trigger call
	if _trigger_depth == 0:
		pending_deferred_requests.clear()

	var live: Array = _skills_by_trigger[trigger_type]
	var skills: Array = live.duplicate() if snapshot else live

	_trigger_depth += 1
	for skill in skills:
		if not skill.is_active or _pending_unregister.has(skill):
			continue
		if snapshot and skill not in live:
			continue

		var skill_results = _execute_skill(skill, context)
		results.append_array(skill_results)

	_finish_trigger_call()
	return results


func trigger_entity_skills(
		trigger_type: String, context: TriggerContext, entities: Array, include_global: bool = true
) -> Array[SkillEffectResult]:
	## Trigger skills of the given type, but only those owned by the specified entities.
	## Use this for entity-specific events (spawn, move, serve) to avoid firing
	## unrelated entities' skills. Global skills fire too unless include_global is false.
	var results: Array[SkillEffectResult] = []

	if _trigger_depth >= MAX_TRIGGER_DEPTH:
		_report_max_depth(trigger_type)
		return results

	if not _skills_by_trigger.has(trigger_type):
		return results

	# Auto-clear deferred requests at the start of a top-level trigger call
	if _trigger_depth == 0:
		pending_deferred_requests.clear()

	_trigger_depth += 1
	for skill in _skills_by_trigger[trigger_type]:
		if not skill.is_active or _pending_unregister.has(skill):
			continue

		if skill.owner not in entities and (not include_global or not skill.definition.global):
			continue

		var skill_results = _execute_skill(skill, context)
		results.append_array(skill_results)

	_finish_trigger_call()
	return results


func _report_max_depth(trigger_type: String) -> void:
	## A trigger chain nested MAX_TRIGGER_DEPTH calls deep (skills triggering each other in
	## a loop) is a content bug: the call is skipped and the error makes the simulator
	## flag the run.
	push_error("TriggerSystem: max recursion depth (%d) reached for '%s', skipping" % [
		MAX_TRIGGER_DEPTH, trigger_type])


func _execute_skill(skill: SkillInstance, context: TriggerContext) -> Array[SkillEffectResult]:
	## Execute a skill if its conditions are met.
	var results: Array[SkillEffectResult] = []

	# Evaluate the definition's shared condition objects
	if not SkillConditionFactory.evaluate_all(skill.definition.get_condition_objects(), context, skill):
		return results

	# Execute the definition's shared effect objects, in order
	for effect in skill.definition.get_effect_objects():
		var result = effect.execute(context, skill)
		if not result.deferred_request.is_empty():
			result.deferred_request["owner"] = skill.owner
			pending_deferred_requests.append(result.deferred_request)
		results.append(result)

	return results


# =============================================================================
# Event Handlers
# =============================================================================

func _on_turn_started(turn_number: int) -> void:
	var context = TriggerContext.create("on_turn_start")
	context.with_amount(turn_number)
	trigger_skills("on_turn_start", context)


func _on_turn_ended(turn_number: int) -> void:
	var context = TriggerContext.create("on_turn_end")
	context.with_amount(turn_number)
	trigger_skills("on_turn_end", context)


func _on_phase_changed(phase: String) -> void:
	var context = TriggerContext.create("on_phase_" + phase)
	context.with_extra("phase", phase)
	trigger_skills("on_phase_" + phase, context)


func _on_guest_spawned(guest) -> void:
	var context = TriggerContext.create("on_spawn")
	context.with_guest(guest)
	context.with_source(guest)
	trigger_entity_skills("on_spawn", context, [guest])
	_catch_up_midnight(guest)


func _on_guest_moved(guest, from_tile, to_tile) -> void:
	var context = TriggerContext.create("on_move")
	context.with_guest(guest)
	context.with_source(guest)
	context.with_movement(from_tile, to_tile)
	trigger_entity_skills("on_move", context, [guest])


func _on_guest_served(guest, stall) -> void:
	var context = TriggerContext.create("on_serve")
	context.with_guest(guest)
	context.with_stall(stall)
	context.with_source(stall)
	context.with_target(guest)
	trigger_entity_skills("on_serve", context, [guest, stall])


func _on_guest_need_fulfilled(guest, need_type, amount, source) -> void:
	var context = TriggerContext.create("on_need_fulfilled")
	context.with_guest(guest)
	context.with_need_type(need_type)
	context.with_amount(amount)
	var entities: Array = [guest]
	if source is BaseInstance:
		context.with_source(source)
		entities.append(source)
	trigger_entity_skills("on_need_fulfilled", context, entities)


func _on_guest_ascended(guest) -> void:
	var context = TriggerContext.create("on_ascend")
	context.with_guest(guest)
	context.with_source(guest)
	trigger_entity_skills("on_ascend", context, [guest])


func _on_guest_descended(guest) -> void:
	var context = TriggerContext.create("on_descended")
	context.with_guest(guest)
	context.with_source(guest)
	trigger_entity_skills("on_descended", context, [guest])


func _on_guest_banished(guest) -> void:
	var context = TriggerContext.create("on_banish")
	context.with_guest(guest)
	context.with_source(guest)
	trigger_entity_skills("on_banish", context, [guest])


func _on_stall_placed(stall, tile) -> void:
	var context = TriggerContext.create("on_place")
	context.with_stall(stall)
	context.with_tile(tile)
	context.with_source(stall)
	trigger_entity_skills("on_place", context, [stall])
	_catch_up_midnight(stall)


func _on_stall_upgraded(stall, new_tier) -> void:
	var context = TriggerContext.create("on_upgrade")
	context.with_stall(stall)
	context.with_source(stall)
	context.with_amount(new_tier)
	trigger_entity_skills("on_upgrade", context, [stall])


func _on_stall_restocked(stall) -> void:
	var context = TriggerContext.create("on_restock")
	context.with_stall(stall)
	context.with_source(stall)
	trigger_entity_skills("on_restock", context, [stall])


func _on_card_played(card) -> void:
	var context = TriggerContext.create("on_play")
	context.with_extra("card", card)
	trigger_skills("on_play", context)


func _on_status_applied(target, status) -> void:
	var context = TriggerContext.create("on_status_applied")
	context.with_target(target)
	context.with_extra("status", status)
	trigger_entity_skills("on_status_applied", context, [target])


func _on_status_removed(target, status) -> void:
	var context = TriggerContext.create("on_status_removed")
	context.with_target(target)
	context.with_extra("status", status)
	trigger_entity_skills("on_status_removed", context, [target])


func _on_guest_entered_stall(guest, stall) -> void:
	var context = TriggerContext.create("on_enter_stall")
	context.with_guest(guest)
	context.with_stall(stall)
	context.with_source(guest)
	trigger_entity_skills("on_enter_stall", context, [guest, stall])


func _on_relic_placed(relic, tile) -> void:
	var context = TriggerContext.create("on_place")
	context.with_tile(tile)
	context.with_source(relic)
	trigger_entity_skills("on_place", context, [relic])
	_catch_up_midnight(relic)


func _on_beast_interacted(beast, guest) -> void:
	var context = TriggerContext.create("on_interact")
	context.with_guest(guest)
	context.with_source(beast)
	context.with_target(guest)
	trigger_entity_skills("on_interact", context, [beast, guest])


func _on_midnight_reached() -> void:
	## Fires the Midnight: skills of everything on the street when Midnight
	## strikes. Snapshot: an entity that arrives during this broadcast (e.g.
	## summoned by another Midnight: skill) is already after Midnight, so it
	## catches up on its own arrival instead and never fires twice.
	var context = TriggerContext.create("on_midnight")
	trigger_skills("on_midnight", context, true)


func _catch_up_midnight(entity: BaseInstance) -> void:
	## "Midnight:" skills fire once per night. A stall or relic placed after
	## Midnight, or a guest (beast, summon, clone, Red Bean pull) arriving
	## after it, missed that moment, so its own Midnight: skills fire once now.
	## Called after the entity's on_place / on_spawn skills, so a late Spider
	## Lady converts the Joy she arrives with, including any an Arrive skill
	## added. Only the arriving entity's skills fire (never other entities' or
	## global observers'), and only on arrival: a Merge emits stall_upgraded,
	## not stall_placed, and the Midnight changes (modifiers, Closed, need
	## type) survive the upgrade, so merged stalls never fire twice. Guests
	## already on the street fired at Midnight; queued guests have no
	## registered skills until they spawn, so nothing fires early or twice.
	if not TurnSystem.is_after_midnight():
		return
	var context = TriggerContext.create("on_midnight")
	context.with_source(entity)
	trigger_entity_skills("on_midnight", context, [entity], false)


func _on_spell_cast(spell_def: SpellDefinition, target_pos: Variant, target_entity: Variant) -> void:
	var context = TriggerContext.create("on_cast")
	context.with_extra("spell_definition", spell_def)
	context.with_extra("target_pos", target_pos)
	if target_entity is GuestInstance:
		context.with_guest(target_entity)
	elif target_entity is StallInstance:
		context.with_stall(target_entity)
	trigger_skills("on_cast", context)


func _on_level_started() -> void:
	var context = TriggerContext.create("on_level_start")
	trigger_skills("on_level_start", context)

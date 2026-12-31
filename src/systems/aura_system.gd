# src/systems/aura_system.gd
class_name AuraSystem
extends Node

## Manages spatial aura effects: continuously applies/removes status effects
## based on proximity between aura sources and target entities.
## Aura skills use trigger_type "aura" with parameters:
##   range (int): "within N tiles" (default 1): the grid radius around the
##                source's own cell, a stall's or relic's slot or a guest's tile
##                (AreaOfEffect; Board.is_in_range, across lanes). Stall rows are 2
##                apart, so range 1 reaches the left/right neighbouring stalls only.
##                Read live through AreaOfEffect.get_range (street-wide bonuses such
##                as Conch's +1); every aura is recalculated when a passive skill
##                comes on or goes off (EventBus.passive_skills_changed).
##   target_type (String): "stall", "guest", or "all" (default "stall")
##   status_effect_id (String): Status to apply to targets in range
##   exclude_self (bool): Whether source is excluded (default true)
##   midnight_only (bool): If true, aura is dormant until midnight fires (default false)

# Tracks which targets each aura source holds a status on (per-source tracking).
# Key: source entity instance_id (String)
# Value: Array of AuraRecord dicts:
#   source: BaseInstance, skill: SkillInstance (the aura skill)
#   status_id: String, the status this record applied ("" until first applied).
#     Kept on the record, not re-read from the skill, because a stall upgrade
#     carries the skill instance over with the new tier's parameters (Moon
#     Terrace: moonlit_1 -> moonlit_2); releasing must name what was applied
#   targets: Array[BaseInstance] this record currently holds status_id on
#
# A target keeps an aura status while any record holds it (_is_held): a source
# leaving, losing range or switching status releases only its own hold, and
# the status is revoked when the last hold goes. Holds don't add stacks of
# their own: each new hold applies the status once (inflict_status, as any
# application), so overlapping identical auras stack only as far as the
# status's max_stacks allows (every aura status today is max 1: no stacking).
var _active_auras: Dictionary = {}

signal aura_tiles_changed

# Cached tile sets for UI rendering
var _all_aura_tiles: Dictionary = {}  # Vector2i -> true

# Midnight state: midnight_only auras are dormant until this is true
var _midnight_reached: bool = false

# External references (set by game.gd)
var board_system = null
var status_effect_system: StatusEffectSystem = null


func set_board_system(system) -> void:
	board_system = system


func set_status_effect_system(system: StatusEffectSystem) -> void:
	status_effect_system = system


func _ready() -> void:
	EventBus.stall_placed.connect(_on_stall_placed)
	EventBus.stall_upgraded.connect(_on_stall_upgraded)
	EventBus.guest_spawned.connect(_on_guest_spawned)
	EventBus.guest_moved.connect(_on_guest_moved)
	EventBus.guest_ascended.connect(_on_entity_removed)
	EventBus.guest_descended.connect(_on_entity_removed)
	EventBus.guest_banished.connect(_on_entity_removed)
	EventBus.relic_placed.connect(_on_relic_placed)
	EventBus.midnight_reached.connect(_on_midnight_reached)
	EventBus.passive_skills_changed.connect(_on_passive_skills_changed)


# =============================================================================
# Public API
# =============================================================================

func get_all_aura_tiles() -> Dictionary:
	## Returns all tile positions affected by any active aura.
	## Dictionary[Vector2i, bool]. Used by the BoardView for the passive overlay.
	return _all_aura_tiles


func get_aura_tiles_for(source: BaseInstance) -> Dictionary:
	## Returns tile positions in range of a specific aura source.
	## Dictionary[Vector2i, bool]. Used by the BoardView for the selected overlay.
	var tiles: Dictionary = {}
	var source_id = source.instance_id
	if not _active_auras.has(source_id):
		return tiles

	for record in _active_auras[source_id]:
		# Skip dormant midnight-only auras for UI overlay
		var midnight_only = record.skill.get_parameter("midnight_only")
		if midnight_only and not _midnight_reached:
			continue
		var source_pos = _get_source_cell(record.source)
		if source_pos == AreaOfEffect.NO_CELL:
			continue
		var skill: SkillInstance = record.skill
		var aura_range := get_aura_range(skill)
		for pos in _positions_in_range(source_pos, aura_range):
			tiles[pos] = true
	return tiles


static func get_aura_range(skill: SkillInstance) -> int:
	## An aura's reach in tiles: its "range" parameter (default 1) through
	## AreaOfEffect.get_range, the one place a street-wide range bonus applies
	## (area effects included).
	var aura_range = skill.get_parameter("range")
	var base_range := int(aura_range) if aura_range != null else AreaOfEffect.DEFAULT_RANGE
	return AreaOfEffect.get_range(base_range, skill)


func get_state_snapshot() -> Array:
	## The aura state that carries between turns, for NightStateSnapshot: whether
	## Midnight-only auras woke, and every record's holds (source id, aura skill id, the
	## status it holds, target ids), in registration order.
	var holds: Array = []
	for source_id in _active_auras:
		for record in _active_auras[source_id]:
			var target_ids: Array = []
			for target in record.targets:
				target_ids.append(target.instance_id)
			var skill: SkillInstance = record.skill
			holds.append([source_id, skill.definition.id if skill.definition else "", record.status_id, target_ids])
	return [_midnight_reached, holds]


func get_held_status_ids(target: BaseInstance) -> Array[String]:
	## The statuses some aura record holds on target (each once, in record order).
	## An aura status is derived from where the target stands, so a clone doesn't
	## copy these (BoardSystem.clone_guest): it gains its own holds when it Arrives.
	var ids: Array[String] = []
	for source_id in _active_auras:
		for record in _active_auras[source_id]:
			if target in record.targets and not record.status_id.is_empty() and record.status_id not in ids:
				ids.append(record.status_id)
	return ids


func has_aura(source: BaseInstance) -> bool:
	## Returns true if the given entity is an active aura source.
	return _active_auras.has(source.instance_id)


func register_aura(source: BaseInstance, skill: SkillInstance) -> void:
	## Register an aura skill from an entity. Called when a stall/guest with
	## an aura skill enters the board.
	var source_id = source.instance_id
	if not _active_auras.has(source_id):
		_active_auras[source_id] = []
	for existing in _active_auras[source_id]:
		if existing.skill == skill:
			return  # Already registered: one record per aura skill instance

	var record = {
		"source": source,
		"skill": skill,
		"status_id": "",  # the status this record holds on its targets
		"targets": []  # Array[BaseInstance] currently affected
	}
	_active_auras[source_id].append(record)

	# Initial calculation
	_recalculate_aura(record)
	_rebuild_tile_cache()


func register_entity_auras(entity: BaseInstance) -> void:
	## Check an entity's skills for aura trigger types and register them. Also used by
	## BoardSystem.restore_relics: placed relics' auras come back every Night.
	for skill in entity.skill_instances:
		if skill.definition and skill.definition.trigger_type == SkillTriggers.AURA:
			register_aura(entity, skill)


func unregister_auras(source: BaseInstance) -> void:
	## Remove all auras from a source entity. Revokes all applied statuses.
	var source_id = source.instance_id
	if not _active_auras.has(source_id):
		return

	for record in _active_auras[source_id]:
		_remove_all_aura_statuses(record)

	_active_auras.erase(source_id)
	_rebuild_tile_cache()


func clear_all() -> void:
	## Remove all auras and their applied statuses. Called on level clear.
	for source_id in _active_auras.keys():
		for record in _active_auras[source_id]:
			_remove_all_aura_statuses(record)
	_active_auras.clear()
	_midnight_reached = false
	_rebuild_tile_cache()


# =============================================================================
# Recalculation
# =============================================================================

func _recalculate_aura(record: Dictionary) -> void:
	## Recalculate a single aura: diff current targets vs in-range entities,
	## apply to new targets, remove from lost targets.
	var source: BaseInstance = record.source
	var skill: SkillInstance = record.skill
	var old_targets: Array = record.targets.duplicate()

	# Midnight-only auras are dormant until midnight fires
	var midnight_only = skill.get_parameter("midnight_only")
	if midnight_only and not _midnight_reached:
		_remove_all_aura_statuses(record)
		return

	var aura_range := get_aura_range(skill)
	var target_type: String = skill.get_parameter("target_type")
	if target_type == null:
		target_type = "stall"
	var status_id = skill.get_parameter("status_effect_id")
	if not status_id:
		push_warning("AuraSystem: aura skill %s has no status_effect_id" % skill.definition.id)
		return
	if status_id != record.status_id:
		# The aura now applies a different status (a merged Moon Terrace's next
		# Moonlit): release every hold on the old one, then apply afresh.
		_remove_all_aura_statuses(record)
		record.status_id = status_id
		old_targets = []
	var exclude_self = skill.get_parameter("exclude_self")
	if exclude_self == null:
		exclude_self = true

	# Find source position
	var source_pos = _get_source_cell(source)
	if source_pos == AreaOfEffect.NO_CELL:
		return  # Source not on board

	# Find all valid targets in range
	var new_targets: Array = []
	if target_type == "stall" or target_type == "all":
		for stall in board_system.get_stalls_in_range(source_pos, aura_range):
			if exclude_self and stall == source:
				continue
			new_targets.append(stall)
	if target_type == "guest" or target_type == "all":
		for guest in board_system.get_guests_in_range(source_pos, aura_range):
			if exclude_self and guest == source:
				continue
			new_targets.append(guest)

	# Diff: release this aura's hold on entities no longer in range
	for old_target in old_targets:
		if old_target not in new_targets:
			_release_hold(record, old_target)

	# Diff: apply status to new entities in range
	var confirmed_targets: Array = []
	for target in new_targets:
		if target in old_targets:
			# Already has the aura status
			confirmed_targets.append(target)
		else:
			# New target — try to apply
			var result = board_system.inflict_status(target, status_id)
			if result:
				confirmed_targets.append(target)
			# If blocked (null), don't track — will retry on next recalc

	record.targets = confirmed_targets
	_rebuild_tile_cache()


func _recalculate_all_auras() -> void:
	## Recalculate every active aura. Used when broad board state changes.
	for source_id in _active_auras:
		for record in _active_auras[source_id]:
			_recalculate_aura(record)


func _recalculate_auras_near(pos: Vector2i) -> void:
	## Recalculate auras whose source or targets might be affected by
	## a change at the given position. For efficiency, recalculates any aura
	## whose source is within max_range of pos.
	for source_id in _active_auras:
		for record in _active_auras[source_id]:
			var source_pos = _get_source_cell(record.source)
			if source_pos == AreaOfEffect.NO_CELL:
				continue
			var skill: SkillInstance = record.skill
			var aura_range := get_aura_range(skill)
			# Recalc if this aura could possibly reach the changed position
			if board_system.board and board_system.board.is_in_range(source_pos, pos, aura_range):
				_recalculate_aura(record)


func _recalculate_auras_affecting(entity: BaseInstance) -> void:
	## Recalculate all auras that might target this entity.
	## Used when a new entity enters the board and needs to receive aura effects.
	for source_id in _active_auras:
		for record in _active_auras[source_id]:
			if record.source == entity:
				continue  # Don't recalc own auras for this
			_recalculate_aura(record)


# =============================================================================
# Helpers
# =============================================================================

func _rebuild_tile_cache() -> void:
	## Rebuild the cached set of all aura-affected tiles and emit change signal.
	var new_tiles: Dictionary = {}
	for source_id in _active_auras:
		for record in _active_auras[source_id]:
			# Skip dormant midnight-only auras for UI overlay
			var midnight_only = record.skill.get_parameter("midnight_only")
			if midnight_only and not _midnight_reached:
				continue
			var source_pos = _get_source_cell(record.source)
			if source_pos == AreaOfEffect.NO_CELL:
				continue
			var skill: SkillInstance = record.skill
			var aura_range := get_aura_range(skill)
			for pos in _positions_in_range(source_pos, aura_range):
				new_tiles[pos] = true

	if new_tiles != _all_aura_tiles:
		_all_aura_tiles = new_tiles
		aura_tiles_changed.emit()


func _positions_in_range(source_pos: Vector2i, aura_range: int) -> Array[Vector2i]:
	## Board cells an aura at source_pos covers (Board.get_positions_in_range).
	if not board_system or not board_system.board:
		return []
	return board_system.board.get_positions_in_range(source_pos, aura_range)


func _get_source_cell(entity: BaseInstance) -> Vector2i:
	## The cell an aura source's range is measured from (AreaOfEffect.get_source_cell),
	## AreaOfEffect.NO_CELL when it is not on the board.
	return AreaOfEffect.get_source_cell(entity, board_system.board if board_system else null)


func _remove_all_aura_statuses(record: Dictionary) -> void:
	## Release every hold this aura has on its targets (see _release_hold).
	for target in record.targets.duplicate():
		_release_hold(record, target)
	record.targets.clear()


func _release_hold(record: Dictionary, target: BaseInstance) -> void:
	## Drop this record's hold on target; revoke the status only if no other
	## aura record still holds the same status on it.
	record.targets.erase(target)
	if record.status_id.is_empty() or _is_held(target, record.status_id):
		return
	board_system.revoke_status(target, record.status_id)


func _is_held(target: BaseInstance, status_id: String) -> bool:
	## True when any aura record (any source) holds status_id on target.
	for source_id in _active_auras:
		for record in _active_auras[source_id]:
			if record.status_id == status_id and target in record.targets:
				return true
	return false


# =============================================================================
# Event Handlers
# =============================================================================

func _on_midnight_reached() -> void:
	## Midnight fired. Activate any dormant midnight_only auras.
	_midnight_reached = true
	_recalculate_all_auras()


func _on_passive_skills_changed() -> void:
	## A passive skill came on or went off (e.g. a range bonus relic placed, or every
	## skill unregistered at the end of a Night): aura reach may have changed, so
	## recalculate every aura (adds new targets, revokes lost ones) and the overlay.
	_recalculate_all_auras()
	_rebuild_tile_cache()


func _on_stall_placed(stall: StallInstance, _tile) -> void:
	## A stall was placed. Two things to check:
	## 1. Does this stall have aura skills? Register them.
	## 2. Is this stall in range of existing auras? Recalculate those.
	register_entity_auras(stall)
	_recalculate_auras_affecting(stall)


func _on_stall_upgraded(stall: StallInstance, _new_tier: int) -> void:
	## Stall upgraded — skills may have changed. Unregister old auras,
	## re-register from current skills.
	unregister_auras(stall)
	register_entity_auras(stall)


func _on_guest_spawned(guest: GuestInstance) -> void:
	## Guest entered the board. Register any auras and check if in range of existing.
	register_entity_auras(guest)
	_recalculate_auras_affecting(guest)


func _on_guest_moved(guest: GuestInstance, _from_tile, _to_tile) -> void:
	## Guest moved. Recalculate:
	## 1. Auras sourced by this guest (targets changed)
	## 2. All auras that target guests near this guest's new position
	var guest_id = guest.instance_id
	if _active_auras.has(guest_id):
		for record in _active_auras[guest_id]:
			_recalculate_aura(record)

	# Recalculate auras that might now include/exclude this guest
	_recalculate_auras_affecting(guest)


func _on_entity_removed(entity) -> void:
	## Entity left the board. Clean up auras it sourced and remove it
	## from any aura target lists.
	unregister_auras(entity)
	_remove_entity_from_all_targets(entity)


func _on_relic_placed(relic, _tile) -> void:
	## A relic was placed. Register any auras and check nearby auras.
	register_entity_auras(relic)
	if relic is BaseInstance:
		_recalculate_auras_affecting(relic)


func _remove_entity_from_all_targets(entity: BaseInstance) -> void:
	## Remove an entity from all aura target lists (without revoking status,
	## since the entity is being removed from the board anyway).
	for source_id in _active_auras:
		for record in _active_auras[source_id]:
			record.targets.erase(entity)

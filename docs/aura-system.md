# Aura System

This document explains how the aura system works, how it integrates with status effects and the board, and how to author new aura skills.

## Architecture Overview

```
SkillDefinition (JSON, trigger_type: "aura")
        |
        v
AuraSystem (spatial proximity engine)
        |
        v
StatusEffectSystem (applies/removes statuses on targets)
        |
        v
BoardView (Street3DView: selected aura range as cyan pad / walkway glows;
           BoardVisual: passive + selected aura tiles)
```

Auras are proximity-based status effect applicators. An entity with an aura skill continuously applies a status effect to all valid targets within range: every board cell within grid radius `range` (Chebyshev, across lanes) of the source's own cell, a stall's or relic's slot or a guest's tile (the shared `AreaOfEffect` rule; `Board.is_in_range`). Radius 1 around a slot is its 8 surrounding cells; stall rows are 2 apart, so a radius-1 stall aura reaches only its left/right neighbouring stalls. When targets move in or out of range, statuses are automatically applied or revoked.

AuraSystem is a non-autoload node, created as a child of the game scene alongside StatusEffectSystem.

### Key Files

| File | Purpose |
|------|---------|
| `src/systems/aura_system.gd` | Core engine: registration, recalculation, tile caching |
| `src/ui/street_3d_view.gd` | Live 3D view: highlights the selected source's aura range (click a stall) |
| `src/ui/board_visual.gd` | 2D view: renders aura range tiles (passive + selected overlays) |
| `src/game/game_session.gd` | Creates AuraSystem per level and wires it to BoardSystem and the BoardView (`setup(board, aura_system)`) |
| `src/game/game.gd` | Handles click-to-inspect (aura range toggle) |
| `data/skills/*.json` | Aura skill definitions (`trigger_type: "aura"`) |
| `data/status_effects/*.json` | Status effects applied by auras |

## How It Works

### Aura Skill Parameters

Aura skills use `trigger_type: "aura"` and are configured entirely through parameters:

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `range` | int | 1 | Grid radius around the source's cell (across lanes). Read only through `AuraSystem.get_aura_range(skill)`, which goes through `AreaOfEffect.get_range`, the one place a range bonus applies (area effects share it via `SkillEffect.resolve_area_range`): it adds `AreaOfEffect.get_range_bonus()`, the sum of every active passive `area_range_bonus` effect (Conch: +1). Write the card text as an area sentence, `within {range} {range|tile|tiles}` (`Other stalls within {range} {range|tile|tiles} are Smelly.`), so it shows the live reach ("within 2 tiles" with Conch; [skill-descriptions.md](skill-descriptions.md) R7) |
| `target_type` | String | `"stall"` | `"stall"`, `"guest"`, or `"all"` |
| `status_effect_id` | String | *(required)* | Status effect to apply to targets |
| `exclude_self` | bool | `true` | Whether the source is excluded from its own aura |

Aura skills have no `conditions` or `effects` arrays — the AuraSystem handles all logic internally. They are skipped by TriggerSystem (not event-driven).

### Registration

When an entity enters the board, AuraSystem checks its skills for `trigger_type == "aura"` and registers each one. Registration happens automatically via EventBus signals:

- `stall_placed` / `stall_upgraded` — stall auras
- `guest_spawned` — guest auras
- `relic_placed` — relic auras

Each registered aura creates a record tracking source, skill, and current targets.

### Recalculation

Recalculation diffs current targets against entities now in range:

1. Find all valid targets within `range` of the source's cell (`Board.is_in_range`; the overlay uses `Board.get_positions_in_range`)
2. **Lost targets** (were in range, now aren't): release this aura's hold on the target (below)
3. **New targets** (weren't in range, now are): apply the status effect
4. **Blocked targets** (application failed, e.g. immunity): not tracked, retried on next recalc
5. **Status switched** (the skill's `status_effect_id` changed, e.g. a Moon Terrace merged from T1 to T2 keeps its skill instance with the new tier's `moonlit_2`): release every hold on the old status, then apply the new one to every target

### Per-source holds (overlapping auras)

Each aura record remembers the status it applied (`status_id`) and the targets it holds it on. A target keeps an aura status while **any** aura record still holds that status on it: a source leaving the board, losing range or switching status releases only its own hold, and the status is revoked when the last hold goes (`AuraSystem._release_hold` / `_is_held`). So two Smelly Tofus around one stall keep it Smelly until both are gone, and merging one of two Moon Terraces leaves the other's Moonlit in place.

Holds add no stacks of their own: each new hold applies the status once, as any application does, so overlapping identical auras stack only as far as the status's `max_stacks` allows (every aura status today is max 1, so they don't stack). Sources are keyed by instance, so two copies of the same card (or relic) are two independent holds.

Recalculation is triggered by board state changes:
- Entity placed, moved, or removed
- Stall upgraded (skills may change)
- A passive skill coming on or going off (`EventBus.passive_skills_changed`, emitted by `TriggerSystem` on register/unregister): every aura is recalculated, since a range bonus (Conch) may have changed. This covers placement, a skill going inactive mid-Night, every Night's teardown (`clear_level` unregisters, then `clear_all`) and restore

### Aura Statuses

Aura-applied statuses should use `stack_type: "passive"` — they persist until explicitly revoked by the AuraSystem when the target leaves range or the source is removed. They should not decay on their own.

Aura status effect definitions **must include `"aura"` in their `tags` array**. This allows cleanse effects (e.g., `remove_status` with `exclude_tags: ["aura"]`) to skip aura-applied statuses — removing them would be pointless since the aura reapplies them when the target re-enters range.

A clone (`BoardSystem.clone_guest`) copies its original's statuses except the ones an aura holds on it (`get_held_status_ids`): it gains its own holds when it Arrives on the same tile, like any arrival, so aura statuses never double up or outlive their holds (see [status-effect-system.md](status-effect-system.md#clones-copy-statuses)).

### Level Lifecycle

- `BoardSystem.clear_level()` calls `aura_system.clear_all()`, which revokes all applied statuses and clears tracking
- Relics persist across levels — `BoardSystem.restore_relics()` re-registers their skills and their auras (`AuraSystem.register_entity_auras`; `relic_placed` is not re-emitted on restore). Registering the same aura skill twice is a no-op, so a source never holds duplicate records

## UI: Board Range Overlay

### Passive Overlay

All tiles affected by any active aura are drawn with a light purple overlay. This is always visible and updates automatically when auras change (via the `aura_tiles_changed` signal).

### Selected Overlay

Clicking a stall that has an active aura (when no card is selected) highlights that stall's aura range with a more prominent purple overlay. Clicking again or clicking elsewhere deselects. Selecting a card from hand clears the aura selection.

### Colors

| Layer | Fill | Border |
|-------|------|--------|
| Passive | `Color(0.4, 0.2, 0.6, 0.15)` | `Color(0.5, 0.3, 0.7, 0.3)` |
| Selected | `Color(0.4, 0.2, 0.6, 0.4)` | `Color(0.6, 0.3, 0.8, 0.7)` |

Overlapping tiles are drawn at the highest intensity (selected wins over passive).

### Tile Caching

AuraSystem maintains a cached `_all_aura_tiles` dictionary (Vector2i -> bool) rebuilt on every mutation. BoardVisual connects to the `aura_tiles_changed` signal to redraw its canvas. This avoids per-frame recalculation.

## Authoring an Aura Skill

### 1. Create the status effect

Create `data/status_effects/<id>.json` with `stack_type: "passive"`:

```json
{
  "$schema": "./_schema.json",
  "id": "stinky_debuff",
  "display_name_key": "STATUS_STINKY_DEBUFF_NAME",
  "description_key": "STATUS_STINKY_DEBUFF_DESC",
  "icon_path": "",
  "is_buff": false,
  "stack_type": "passive",
  "max_stacks": 1,
  "applicable_to": ["stall"],
  "stat_modifiers": [
    { "stat": "fulfillment", "operation": "add", "value_per_stack": -1 }
  ],
  "on_turn_end_effects": [],
  "granted_skills": [],
  "tags": ["debuff", "aura"]
}
```

### 2. Create the aura skill

Create `data/skills/<id>.json` with `trigger_type: "aura"`:

```json
{
  "$schema": "./_schema.json",
  "id": "stinky_aura",
  "display_name_key": "SKILL_STINKY_AURA",
  "description_key": "SKILL_STINKY_AURA_DESC",
  "trigger_type": "aura",
  "owner_types": ["stall"],
  "global": false,
  "parameters": {
    "range": { "type": "int", "default": 1 },
    "target_type": { "type": "string", "default": "stall" },
    "status_effect_id": { "type": "string", "default": "stinky_debuff" },
    "exclude_self": { "type": "bool", "default": true }
  },
  "conditions": [],
  "effects": []
}
```

### 3. Assign to an entity

Add the skill to a stall/guest/relic's `skill_data`:

```json
"skill_data": [
  { "skill_id": "stinky_aura" }
]
```

Parameter overrides work as usual:

```json
"skill_data": [
  { "skill_id": "stinky_aura", "parameters": { "range": 2 } }
]
```

## Entity Sources

| Entity Type | As Source | As Target |
|-------------|----------|-----------|
| Stall | Yes | Yes |
| Guest | Yes | Yes |
| Relic | Yes | No (only stalls/guests are queried as targets) |

## Animation Timing

Aura recalculation queues status text animations (applied/removed) via `AnimationCoordinator.queue()`, but the AuraSystem itself never calls `play_batch()`. The caller that triggered the board state change is responsible for flushing the batch.

| Trigger | Where batch is flushed |
|---------|----------------------|
| Stall/relic placed (player action) | `GameSession` — `_play_stall()` / `_play_relic()` await `play_batch()` after placement |
| Guest spawned | `turn_system.gd` — `_flush_and_sweep()` after `guest_spawned` emit |
| Guest moved | `turn_system.gd` — `_flush_and_sweep()` after `guest_moved` emit |
| Entity removed | `turn_system.gd` — sweep loop already playing batches |
| Stall upgraded | `GameSession` — `_play_stall()` (upgrade goes through `deploy_stall`) |

When adding new code paths that change board state and could trigger aura recalculation, ensure an `await AnimationCoordinator.play_batch()` follows the event emission. Without it, aura status text animations will be orphaned in the queue and appear attached to the next unrelated action.

## Relationship to Status Effect System

The aura system builds on top of the status effect system — it does not replace it. Auras are a *delivery mechanism* for status effects. The status effect itself (stat modifiers, granted skills, visual tint) is defined and managed by StatusEffectSystem as usual. The AuraSystem only controls *when* statuses are applied and revoked based on spatial proximity.

See [Status Effect System](status-effect-system.md) for how to author status effects.

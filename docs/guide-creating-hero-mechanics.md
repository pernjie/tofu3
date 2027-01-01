# Guide: Creating Hero Mechanics

## Overview

A hero mechanic is a hero's own rule: something the hero changes about every Night that no card does. The Hustler's **feng shui** is the first one (a Bright Star and a Dark Star spot each Night). A mechanic is **data plus one self-contained script**. No core system names a hero or a mechanic, so a new hero, or a mod, adds one without editing `RunProgression`, `GameSession` or any other system.

**Data flow:** `data/heroes/<id>.json` `"mechanics"` → `HeroDefinition.mechanics` → `HeroMechanic.create` loads each entry's script →
1. **Plan** (before the Night): `RunProgression.prepare_level` calls `plan_night` and stores the result on `RunState.level_plan["mechanics"][<id>]`.
2. **Play** (during the Night): `GameSession.setup_level` adds the mechanic as a child node and calls `start_night` with that plan.

Base class: `src/hero_mechanics/hero_mechanic.gd` (`HeroMechanic`, a `Node`). Example: `src/hero_mechanics/feng_shui_mechanic.gd`.

Use a mechanic only for a rule that belongs to the hero. If a card could carry the rule, write a skill, status or relic instead (`guide-creating-*.md`).

## Declaring a mechanic

```json
"mechanics": [
  {
    "id": "feng_shui",
    "script": "res://src/hero_mechanics/feng_shui_mechanic.gd",
    "parameters": { "spots": ["bright_star", "dark_star"] }
  }
]
```

| Field | Meaning |
|---|---|
| `id` | Unique within the hero (`tools/validate_data.py` checks this). It keys the plan on `level_plan.mechanics` and names the mechanic's GameRng stream (`hero_mechanic/<id>`) |
| `script` | A script extending `HeroMechanic`. Use `res://...` for the game and `user://mods/<mod>/...` for a mod. The validator checks that `res://` paths exist |
| `parameters` | Passed to the script as `parameters`. The script documents and checks its own keys (`get_parameter_errors`) |

Mechanics run in data order. A hero with `"mechanics": []` plays the base rules and draws nothing from any mechanic stream.

## The script

```gdscript
extends HeroMechanic   # a class_name is optional; mods can leave it out

func get_parameter_errors() -> Array[String]:
	# One message per problem in `parameters`. Reported with push_error when the
	# mechanic is created, and asserted empty for every hero by test_hero_mechanics.gd.
	return []

func plan_night(run: GameManager.RunState, previous: Dictionary) -> Dictionary:
	# Before the Night. `previous` is what this returned for the Night before ({} before Night 1).
	# Roll with GameRng.*(get_rng_domain(), ...) only.
	return {}

func start_night(plan: Dictionary) -> void:
	# In the Night, before the first turn. `session` is the level's GameSession.
	pass
```

### Hook 1: `plan_night(run, previous) -> Dictionary`

- **When:** `RunProgression.prepare_level`, which runs at run start (for Night 1) and after each won Night (when the Hub opens). The call runs on a fresh instance that is not in the tree and is freed right afterwards, so keep nothing on `self`. Anything the next Night must know goes in the returned plan, which comes back as `previous`.
- **Randomness:** use only `get_rng_domain()`, the mechanic's own seeded stream. It never shifts guest groups, spawn order, shop rolls or another hero's runs, and the same seed gives the same plan (`sim --determinism` covers it).
- **Read-only:** read `run` (the hero, the act, `run.relics_on_board`, `RunProgression.build_board(run)` for the coming street). Don't change the run here.
- **Why a plan:** everything that previews the Night and the Night itself read the same stored roll (the same pattern as the guest group and the boss).

### Hook 2: `start_night(plan)`

- **When:** `GameSession.setup_level`. By then the board is built, the kept relics are restored and the `BoardView` is wired, and no turn has run yet. Anything shown here is on screen before the player builds.
- **Acting on the Night:** go through `session` and its systems, the same way cards do. Examples: `session.slot_status_system.mark_slot(pos, status_id)`, `BoardSystem.inflict_status(...)`. To react during the Night, connect `EventBus` signals here.
- **Lifetime:** `GameSession.teardown()` frees the node, which drops its signal connections. Effects must stay synchronous (no `await` / `call_deferred`), like skill effects.

## Building blocks

- **Statuses carry the numbers.** Put a mechanic's effect on entities as a status (`data/status_effects/`). It then gets hover rows, popups, immunities (`on_pre_status`) and the modifier order for free. Feng shui's Bright Star is a plain `+1 fulfillment` `add` status.
- **`SlotStatusSystem`** (`src/systems/slot_status_system.gd`, a child of `GameSession`) holds a status on whatever stall stands on a marked placement slot for the Night. This covers stalls placed later, and Merges keep the status. Relics never get it. The `BoardView` shows the marks (`show_slot_marks`), empty slots included, and the 3D street's hover names them. Give such statuses `"cleansable": false`, so only the mark removes them.
- **Player text:** the hero's `description_key` says what the mechanic does, with its numbers ([skill-descriptions.md](skill-descriptions.md)). New terms go in [glossary.md](glossary.md).
- **Bots:** `tools/sim/bot_policy.gd` should value what the mechanic changes through generic reads (it reads slot marks by their statuses' Fulfillment), never by mechanic or hero id.

## Mods

`ContentRegistry` loads `user://mods/<mod>/data/<type>/*.json` after the game's data, in sorted mod order, and a mod file with an existing id replaces that definition. A mod can:
- add a hero, or replace one, with `"mechanics": [{"id": "...", "script": "user://mods/<mod>/scripts/my_mechanic.gd", ...}]`;
- ship the script and any new statuses under its own folder (`user://mods/<mod>/data/status_effects/`).

Nothing else needs registering: the path in the data is the registration.

## Limits (today)

- **No per-turn state is captured for Dawn.** `NightStateSnapshot` (the Dawn loop check) does not capture mechanic state, and feng shui needs none: its marks are fixed for the Night, and the statuses they hold live on the stalls, which the snapshot already covers. A mechanic whose own state changes turn to turn must add it to `NightStateSnapshot`, which is a core edit.
- **No Hub UI hook.** A Hub display goes through `HeroStationSlot.register_station(hero_id, scene)` (`src/ui/hub/`), which reads `level_plan`.

## Testing

- `test/integration/test_hero_mechanics.gd` covers the generic contract: every hero's mechanics load with valid parameters, a mod-style script loaded by path gets both hooks with its own stream, guest queues are unchanged, and teardown frees the mechanic.
- Add a test file for the mechanic itself. `test/integration/test_feng_shui.gd` covers the roll rules per seed, the in-Night effect through a real `GameSession`, the view calls and hover rows.

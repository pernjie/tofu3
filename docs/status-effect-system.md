# Status Effect System

This document explains how status effects work, how they integrate with the skill and service systems, and how to author new status effects.

## Architecture Overview

```
StatusEffectDefinition (JSON)     SkillDefinition (JSON)
        |                                |
        v                                v
StatusEffectInstance              SkillInstance (granted)
        |                                |
        v                                v
StatusEffectSystem               TriggerSystem
(lifecycle: apply, tick, remove)  (fires skills on events)
```

Status effects are buffs or debuffs applied to entities (guests, stalls). They can modify stats via `stat_modifiers`, and they can grant temporary skills to their target via `granted_skills`. The `StatusEffectSystem` manages the full lifecycle.

### Key Files

| File | Purpose |
|------|---------|
| `src/systems/status_effect_system.gd` | Lifecycle manager (apply, tick, spend stacks, remove, cleanup) |
| `src/skill_effects/consume_status_stacks_effect.gd` | `consume_status_stacks`: how a charge (`trigger`) status spends its stacks |
| `src/instances/status_effect_instance.gd` | Runtime state (stacks, modifiers, granted skills) |
| `src/definitions/status_effect_definition.gd` | Parses JSON into typed definition |
| `data/status_effects/_schema.json` | JSON schema for validation |
| `data/status_effects/*.json` | Status effect data files |

## How It Works

### Applying a Status Effect

All application goes through `StatusEffectSystem.apply_status()`:

```gdscript
# From any system or skill effect:
var ses = Engine.get_main_loop().root.find_child("StatusEffectSystem", true, false)
ses.apply_status(target_guest, "bewitched", 3)  # Apply 3 stacks
```

Or from JSON via the `apply_status` skill effect:

```json
{
  "type": "apply_status",
  "target": "guest",
  "status_id": "bewitched",
  "stacks": 1
}
```

When applied:
1. Definition is loaded from `ContentRegistry`
2. Applicability is validated (`applicable_to` check)
3. If target already has this status, stacks are added (up to `max_stacks`)
4. If new: instance is created, stat modifiers are applied, granted skills are created and registered with `TriggerSystem`
5. `EventBus.status_applied` is emitted

### Stacking

Re-applying the same status effect adds stacks rather than creating a duplicate. Stacks are clamped to `max_stacks` (`StatusEffectDefinition.clamp_stacks`, on a fresh application and on every re-application). Stat modifiers are recalculated based on current stack count.

**Stack cap (`max_stacks`):** a positive integer (default 1), or `"unlimited"` for a status with no cap (Snacking, Hopscotch). `"unlimited"` loads as `StatusEffectDefinition.NO_STACK_LIMIT`; code reads the cap only through `has_stack_limit()`, `clamp_stacks()`, `can_stack()` and `get_max_stacks_text()`, never by comparing `max_stacks`. The schema accepts only these two forms.

```
Guest has Bewitched (2 stacks)
  -> apply_status("bewitched", 3)
  -> stacks = min(2 + 3, max_stacks) = 5
  -> stat modifiers recalculated for 5 stacks
```

Adding stacks to an existing status never re-arms its fresh-application grace (below). For a charge status, re-applying simply adds charges: 1 Wet + 1 Wet = 2 stalls skipped.

### Trigger-consumed charges (`stack_type: "trigger"`)

**Every shipped guest debuff (Wet, Lost, Bewitched, Spooked, Numb) is a charge since 2026-12-28: its badge is "how many more times this triggers".** A charge never ticks at TURN_END; it persists across turns, empty tiles and stall visits until its granted skill fires, and each firing spends stacks.

The mechanism is data-driven and works on any trigger type:

- The granted skill ends with a `consume_status_stacks` effect (`src/skill_effects/consume_status_stacks_effect.gd`):

  ```json
  "effects": [
    { "type": "block_entry" },
    { "type": "consume_status_stacks", "amount": 1, "unless_blocked_by_other": true }
  ]
  ```

  Fields: `amount` (int, `{param}` or `"all"`, default 1; `"all"` spends every stack the status has when the spend runs: Hopscotch); `status_id` (optional, default: the status that granted the skill, `SkillInstance.granted_by_status_id`, set by `StatusEffectInstance.grant_skills`); `target` (default `self`); `unless_blocked_by_other` (`on_pre_enter_stall` only, see Wet below).
- The skill's **conditions decide what counts as one trigger** (e.g. Spooked's `need_type_check` + `amount_check` + `need_threshold`): if the skill doesn't fire, nothing is spent.
- **The spend waits until the trigger call finishes** (`TriggerSystem.after_trigger`). So the firing skill's own effects always apply, including on the last stack, and every other skill on the same trigger still sees the status, whatever the registration order (Zen Garden's "guest has a debuff" bonus on the serve that spends the last Bewitched). The status is gone before the next trigger call (the next stall, move, serve or fulfillment).
- `BoardSystem.consume_status_stacks(target, instance, amount)` does the state change through `StatusEffectSystem.remove_stacks()` plus visuals and events, like the other removal paths: above 0 it queues `queue_status_stacks_changed(-n)` and emits `status_stack_changed`; at 0 it removes the status (modifiers, granted skills) like `revoke_status`, queuing `queue_status_removed` and emitting `status_removed`. It is bound to the instance: if the status was cleansed (or cleansed and re-applied) before the spend runs, it is a no-op.
- **TriggerSystem safety.** Removing the last stack unregisters the granted skill. A skill unregistered while a trigger call is running stops firing at once but stays in the registry list until the outermost call returns (`TriggerSystem._pending_unregister`), so no loop over a registry list is mutated mid-iteration and no other skill is skipped. This applies to every unregistration during a trigger (banishes, cleanses), not only charges.
- `tools/validate_data.py` requires every `trigger` status to have a skill that spends it, and every `consume_status_stacks` to know which status it spends.

What one trigger is, per debuff:

| Status | Spends 1 stack | Notes |
|---|---|---|
| Wet | per stall entry it blocks (`on_pre_enter_stall`) | Only stalls that could serve the guest are tried (`can_serve_guest`: need, Coins, stock, capacity; checked after the Fee step `on_pre_fee_check`, so a guest Money Toad tops up counts as able to pay), so a Wet is never spent on a full, out-of-stock or wrong-need stall. **Kept if another rule also blocked that entry** (a Closed stall, the Noble refusing a Free stall, the Taster's Fulfillment rule, Trance): `block_entry` records `entry_result.blocked_by`, and Wet's spend (`unless_blocked_by_other`) checks it after the trigger, so the order doesn't matter. 1 Wet = skips exactly the next stall the guest would have entered, from any source (Paper Boats, Hanzaki, Akashita) |
| Lost | per movement check (`on_pre_move`), reversed or not | `on_pre_move` fires once per guest per GUEST_MOVEMENT, before `advance_guest_on_path` moves the whole `movement_speed`. One movement = one turn's walk: a Ninja (speed 2) risks both tiles on one roll and spends 1 stack. Not checked while in a stall, or on a turn the guest was Encountered (it doesn't move). Beasts never fire `on_pre_move` |
| Bewitched | per serve checked (`on_pre_serve`), blocked or not | `on_pre_serve` fires once per serve for every operation model: Stocked stalls on entry, Service and Crowd stalls when the service completes (not on entry) |
| Spooked | per Joy fulfillment it lowers (`on_pre_fulfill`) | `on_pre_fulfill` runs for every fulfillment (stall serves, spells, Encounter boons, Cat's Ascend). Spent only when there is Joy to lower: amount > 0 and the guest still needs Joy (a Bewitched-zeroed serve or a full Joy need spends nothing) |
| Numb | per Food fulfillment it lowers | Same rule for Food |

A stall serve calls `fulfill_guest_need` once, so it spends at most 1 Spooked / Numb. A second fulfillment in the same serve is a second trigger: in data, Candied Fruit's finisher (an `on_serve` "fulfill remaining Food") and the Fusion enhancement's other need (always a different need from the serve's), each lowered and spending a stack only if a matching charge has one left. Deliberate: the badge always equals the reductions left (a per-serve cap would either lower the finisher for free or need per-serve bookkeeping), and with the usual 1 stack the serve spends it and the finisher is full.

Two buffs are charges too. **Warm** (`warm`, 2027-01-02, applied by the Cozy enhancement's `Serve: Apply 1 Warm.`) is the buff twin of Numb and Spooked, for any need: "Whenever this has a need fulfilled, add 1 to the amount. Spends 1 stack each time." A stall's `Serve:` that applies a status to the served guest (Cozy's Warm, the Teahouse's Refreshed, Numb, Spooked, Wet, Snacking, Trance) fires after the stall's other `Serve:` skills (`"trigger_order": 1`, see the TriggerSystem header), whatever order its cards were placed and Merged in, so the status pays off after this serve: a Fusion on the same stall never spends the fresh Warm and is never doubled by the fresh Refreshed. **Hopscotch** (`hopscotch`, Playful Child's "After this is served, it skips the next tile.", 2027-01-01) spends **every** stack at once. It is a hidden status (`"hidden": true`): the player never sees it, only the Child's card line (see [Hidden statuses](#hidden-statuses)).

| Status | Spends | Notes |
|---|---|---|
| Warm | 1 stack per fulfillment it adds to (`on_pre_fulfill`) | `warm_add_fulfillment`: `amount_check` > 0 and `need_threshold` `"need_type": "context"` (the need being fulfilled, `TriggerContext.need_type`) > 0, then `modify_fulfillment` +1 and `consume_status_stacks` 1. Any need and any source (stall serves, each Sushi piece, spells, Encounter boons, Snacking's Food). Not spent on a 0 amount (Bewitched, a Fulfillment-0 stall) or a need already met. Its +1 is a `FULFILLMENT_BONUS`, added after Refreshed's multiplier (`amount × 2 + 1`), like Numb's −1; Numb and Warm on the same fulfillment cancel and both spend a stack. Applied by Cozy's Serve: **after** the serve, so it lands on the guest's next fulfillment, usually at the next stall. A buff, so debuff cleanses keep it; Samurai and Blacksmith ignore it |
| Hopscotch | every stack, on the guest's next move (`on_move`, `consume_status_stacks` `"all"`) | +1 `movement_speed` per stack (`value_per_stack`), read by `get_movement_speed` like the Ninja's speed 2: the guest moves 1 + stacks tiles and only the landing tile counts for entry and passes (skipped tiles are never passed). Uncapped: each completed serve (`on_serve`) adds 1, so two serves before a move skip 2 tiles. `on_move` fires only for a guest that changed tile and is still on the street, so it waits while the guest is seated, has just arrived or was Encountered; past the end of the street the guest simply leaves (no `on_move`, the status goes with it) |

### Turn Ticking

`StatusEffectSystem` listens to `EventBus.turn_ended`. Only `time` statuses tick (no shipped status is `time` any more; the rule stays for future turn-based statuses and is covered by `test_time_status_decay.gd` with a test-only status). Each turn:

1. Collects all entities with active status effects
2. For each effect with `stack_type == "time"`:
   - If it was freshly applied since the last tick (`skip_next_decay`), clears the flag and skips it (see below)
   - Otherwise processes `on_turn_end_effects` (e.g., `remove_stacks`)
   - If stacks reach 0, marks for removal
3. Removes expired effects in a second pass (safe iteration)

#### Fresh-application grace

**A freshly applied time status skips its first end-of-turn tick.** Most statuses land mid-turn (serves in SERVICE_RESOLUTION, Encounters in BEAST_MOVEMENT / BEAST_INTERACTION, entry effects, arrivals), so without this a 1-stack Wet or Lost would expire at the end of the same turn and never matter.

- `StatusEffectSystem.apply_status()` sets `StatusEffectInstance.skip_next_decay` when it **creates** a time-status instance (the entity had no such status). The next TURN_END only clears the flag; from then on the status loses its stacks every TURN_END as usual.
- **Re-applying to an existing status does not re-arm the skip.** It only adds stacks, so re-applying every turn can't freeze decay. Stacks added before the first tick share the one grace.
- A status that expires (or is removed, e.g. by Baku or Footbath) and is applied again is a new instance, so it gets the skip again.
- Passive statuses never decay, so they are never armed.
- Timeline for N stacks applied on turn T: N after turn T's end, N-1 after T+1, ..., gone after turn T+N.
- History: the grace shipped (2026-12-28) for the then-time debuffs, so a 1 Wet / 1 Lost from an Encounter lasted into the next turn; it made Paper Boats' 1 Wet (applied in SERVICE_RESOLUTION) block two stalls. The five debuffs became charges the same day, which fixes both: 1 Wet skips exactly 1 stall from any source.
- Instances are created in two places, both through `StatusEffectSystem._attach` (modifiers, granted skills, tracking): `apply_status()` (an application, fresh or stacking) and `copy_statuses()` (a clone's exact copy, see [Clones copy statuses](#clones-copy-statuses)). A copy keeps the original's `skip_next_decay` as it is, never re-arms it. Summons (Lantern Bearer copies, Red Bean pulls, the Cat) start with no statuses; a status a summon arrives with (Red Bean's Bewitched) is a fresh application. There is no save/load of statuses. The debug console's `apply_status` goes through `inflict_status` (fresh or stacking, same rule) and its guest dump shows "skips next decay".

### Removal

When an effect is removed (expired, its last charge spent, or explicitly):
1. Stat modifiers are removed from the target's `ModifierStack`
2. Granted skills are unregistered from `TriggerSystem` (deferred to the end of the outermost trigger call if one is running) and removed from the target
3. `EventBus.status_removed` is emitted

Cleanses (`remove_status`: Baku's Encounter, Footbath) remove the whole status, every charge at once.
A status with `"cleansable": false` (`StatusEffectDefinition.cleansable`) is never removed by a cleanse: `remove_status` skips it. Use it for a status held by where its holder stands (the spots below), so only the hold ends it.

### Guest Exit Cleanup

`StatusEffectSystem` listens to `guest_ascended` and `guest_descended`. When a guest leaves the board, all their status effects are properly removed, ensuring no stale skill references remain in `TriggerSystem`.

### Clones copy statuses

**A clone copies every status the original has, with the same stacks and remaining duration, debuffs included** (Pern Jie 2026-12-31: a copy should be a copy). `BoardSystem.clone_guest` (Monkey King's `clone_self`) calls `StatusEffectSystem.copy_statuses(original, clone, skip)`:

- **An exact copy, not an application.** `StatusEffectInstance.copy_for` copies stacks and `skip_next_decay`, so each copy expires on the same TURN_END as its original (a fresh time status keeps its grace, one past its grace gets none). No `on_pre_status`, no `status_applied` / `status_stack_changed`, so "whenever a guest gains a status" skills don't fire and charges aren't reset or stacked.
- **The clone's own.** Each copy is attached like any instance (`_attach`): its stat modifiers on the clone's `ModifierStack` and its granted skills as new `SkillInstance`s owned by the clone, registered with `TriggerSystem` (fresh skill state, like the clone's own skills). From then on the two guests' statuses are independent: spending, stacking or removing one never touches the other. A clone of a clone copies the clone as it is.
- **Before its Arrive.** The copies are in place before `guest_spawned`, so the clone's Arrive skills and every listener see it with its statuses. It still can't act on its arrival turn.
- **Aura statuses are not copied.** A status some aura record holds on the original (`AuraSystem.get_held_status_ids`) is derived from where the guest stands. The clone stands on the same tile and gains its own holds when it Arrives (`AuraSystem._on_guest_spawned`, an ordinary aura application), so the status isn't doubled, isn't left without a hold that would ever revoke it, and follows the clone's position afterwards.
- **Visuals.** The view refreshes the clone and shows each copy on it (`queue_status_applied`, visual only); the hover rows list them.

### Slot-held statuses (spots)

**A status can belong to a placement slot for a Night** (`SlotStatusSystem`, a child of `GameSession`; the Hustler's Bright Star / Dark Star, 2027-01-01). A hero mechanic marks the slot (`mark_slot(pos, status_id)`; [guide-creating-hero-mechanics.md](guide-creating-hero-mechanics.md)), and whatever stall stands there holds the status:

- **Applied on placement.** `stall_placed` on a marked slot applies each of its statuses through `BoardSystem.inflict_status`, an ordinary application with the popup and `on_pre_status`. A stall already on the slot when it is marked gets them at once.
- **A Merge keeps them.** `StallInstance.upgrade` never touches statuses, and keeps the skills statuses grant (an Imp's, the Closed Teahouse's; before 2027-01-01 a Merge dropped them), so the tier-2 Tea on the Bright Star is still on it.
- **Stalls only.** Only `stall_placed` is read, and the statuses are `"applicable_to": ["stall"]`, so a relic on a spot gets nothing.
- **Not cleansable.** Spot statuses are `"cleansable": false`. They last the whole Night, until the board is cleared.
- **The numbers are ordinary modifiers.** Bright Star is `+1 fulfillment` `add` (Dark Star −1), in the usual ADD → MULTIPLY → SET order. `get_fulfillment` floors the total at 0. Sushi reads Fulfillment per piece, so the spot counts on every piece.
- **Shown by the view.** `BoardView.show_slot_marks(marks)` is called at Night setup, before the player builds. The 3D street paints each mark on the pad (`src/street3d/street_slot_marks.gd`: a look per status id in `STYLES`, else its effect type's; a ground decal spilling past the pad and a few particles over it, so they show round the stall built there too: the Bright Star's gold under-glow with rising motes, the Dark Star's shadowy pool with blue-green ghost fires), so it shows on an empty pad and round the stall built there, and its hover names the spot on an empty pad ("Bright Star · A stall on this spot: +1 Fulfillment."); a stall's hover lists the status row.

### Hidden statuses

**A status with `"hidden": true` is internal** (`StatusEffectDefinition.hidden`; Hopscotch, 2027-01-01): its stacks, modifiers and granted skills work exactly as usual, but the player never sees it. Use it when a status is only the mechanism behind another card's text (the Child's "After this is served, it skips the next tile.").

- **No popups or badges.** `BoardView.queue_status_applied` / `_removed` / `_stacks_changed` / `_blocked` drop a hidden status before any view sees it (the views implement `_show_status_*`), so the 2D board, the 3D street and any future view agree.
- **No hover or keyword rows.** `HanafudaCardAdapter.status_rows` (card and Hub keyword rows) and `active_status_rows` (a guest's or stall's live hover rows) leave it out.
- **No player-facing text.** A hidden status has no `display_name_key` / `description_key`, and the skills it grants have no `description` / keys; `tools/validate_data.py` rejects them. Debug tools (the debug console and info panel) still list it by id.
- **Everything else is unchanged:** events (`status_applied`, `status_removed`), clone copying, cleanses and immunities treat it like any status of its `effect_type`.

## Granted Skills

Status effects can grant temporary skills to their target. This is how effects like Bewitched implement complex behavior through the existing skill pipeline rather than hardcoded logic.

```json
{
  "id": "bewitched",
  "granted_skills": [
    {
      "skill_id": "bewitched_block_fulfillment",
      "parameters": { "chance": 0.25 }
    }
  ]
}
```

When Bewitched is applied, a `SkillInstance` for `bewitched_block_fulfillment` is created on the guest (with `granted_by_status_id = "bewitched"`). When Bewitched is removed, that skill instance is destroyed.

### Parameter Overrides

Granted skills can override their definition's default parameters. These overrides are stored on `SkillInstance.parameter_overrides` (never mutating the shared `SkillDefinition`). The `get_parameter()` method checks overrides first, then falls back to definition defaults.

### Scaling by stacks: `{status_stacks}`

A granted skill can read its status's live stack count through the derived reference `"{status_stacks}"` (`SkillParams.STATUS_STACKS`), in any effect or condition field. `SkillInstance.get_parameter` resolves it after overrides and defaults: the current stacks of the status that granted the skill (`granted_by_status_id`) on the skill's owner, 0 once that status is gone. It is read at fire time, so new stacks count at once. Snacking uses it for "+1 Food per stack" as one Food fulfillment of that amount:

```json
{ "type": "fulfill_need", "target": "self", "need_type": "food", "amount": "{status_stacks}" }
```

`tools/validate_data.py` accepts `{status_stacks}` only in skills that are used solely as a status's `granted_skills`, and rejects a skill that declares a parameter of that name.

## Service Interception

Status effects can intercept service via the `on_pre_serve` trigger. This is distinct from the post-service `on_serve` trigger fired by EventBus.

```
Service resolution flow:
  1. TurnSystem calls _check_service_blocked(guest, stall)
  2. Creates TriggerContext with trigger_type "on_pre_serve"
  3. Initializes service_result: {blocked: false, fulfillment_multiplier: 1.0, fulfillment_bonus: 0}
  4. TriggerSystem fires all "on_pre_serve" skills
  5. Effects can modify service_result (set blocked=true, adjust multiplier, etc.)
  6. If blocked: guest gets nothing, no guest_served event emitted
  7. If not blocked: service proceeds normally, guest_served emitted
```

The `on_pre_serve` / `on_serve` distinction prevents double-triggering: interception skills fire before service, notification skills fire after.

## Fulfillment Interception

Status effects can also intercept **all** need fulfillment (not just stall service) via the `on_pre_fulfill` trigger. This fires inside `BoardSystem.fulfill_guest_need()` — the single funnel for all fulfillment regardless of source.

```
Fulfillment interception flow:
  1. BoardSystem.fulfill_guest_need() called (from stall service, spells, skills, etc.)
  2. Creates TriggerContext with trigger_type "on_pre_fulfill"
  3. Initializes fulfillment_result: {blocked: false, fulfillment_multiplier: 1.0, fulfillment_bonus: 0}
  4. TriggerSystem fires all "on_pre_fulfill" skills on the guest (+ source if provided)
  5. Effects can modify fulfillment_result (set blocked=true, adjust multiplier/bonus)
  6. If blocked: fulfillment returns 0
  7. If not blocked: amount is modified by multiplier and bonus, then fulfilled
```

For stall service, `on_pre_serve` and `on_pre_fulfill` compose: pre-serve modifiers produce a `final_value`, which is then passed to `fulfill_guest_need()` where pre-fulfill triggers further modify it.

## Authoring a New Status Effect

### 1. Create the JSON definition

Create `data/status_effects/<id>.json`:

```json
{
  "$schema": "./_schema.json",
  "id": "my_effect",
  "display_name_key": "STATUS_MY_EFFECT_NAME",
  "description_key": "STATUS_MY_EFFECT_DESC",
  "icon_path": "res://assets/sprites/effects/my_effect.png",

  "hidden": false,
  "effect_type": "debuff",
  "stack_type": "trigger",
  "max_stacks": 5,
  "initial_stacks": 1,

  "applicable_to": ["guest"],

  "stat_modifiers": [],
  "granted_skills": [
    { "skill_id": "my_effect_skill" }
  ],
  "on_apply_effects": [],
  "on_remove_effects": [],

  "visual": {
    "tint_color": "#FFFFFF"
  },

  "tags": []
}
```

### 2. Choose the mechanism

**Simple stat modification** (no granted skill needed):

```json
"stat_modifiers": [
  { "stat": "movement_speed", "operation": "add", "value_per_stack": 1 }
]
```

**Complex behavior** (grant a skill):

```json
"granted_skills": [
  { "skill_id": "my_custom_skill", "parameters": { "amount": 5 } }
]
```

Then create the skill definition in `data/skills/` and the effect class in `src/skill_effects/` (register in `SkillEffectFactory`).

**Charges** (`stack_type: "trigger"`, the default for debuffs): end the granted skill's effects with `{ "type": "consume_status_stacks", "amount": 1 }`, and use its conditions to say what one trigger is. **Turn-based** (`stack_type: "time"`): add `"on_turn_end_effects": [{ "type": "remove_stacks", "amount": 1 }]` instead (they only run for `time` statuses; the validator warns otherwise).

### 3. Stack types

| Type | Behavior |
|------|----------|
| `time` | Stacks decrease by `on_turn_end_effects` at each turn end, except the first turn end after a fresh application (skipped). Removed at 0. No shipped status uses it today. |
| `trigger` | Charges: stacks are spent only by a `consume_status_stacks` effect in a granted skill, after the trigger resolves; removed at 0. Never ticks. Wet, Lost, Bewitched, Spooked, Numb, Warm, Hopscotch. |
| `passive` | Permanent until explicitly removed. Used by aura-applied statuses (see [Aura System](aura-system.md)), and by guest statuses that last the Night (High Hopes, Refreshed, Snacking). |

## Example: Bewitched

Bewitched is a debuff charge: each serve checked has a 25% chance to fulfill nothing (the guest still pays), and each serve checked spends 1 stack.

**Data flow:**
```
bewitched.json (status effect, stack_type "trigger")
  -> granted_skills: ["bewitched_block_fulfillment"]

bewitched_block_fulfillment.json (skill)
  -> trigger_type: "on_pre_serve"
  -> effects: [{ type: "chance_block_fulfillment", chance: "{chance}" },
               { type: "consume_status_stacks", amount: 1 }]

ChanceBlockFulfillmentEffect (GDScript)
  -> rolls GameRng.chance(GameRng.EFFECTS, 0.25)
  -> sets context.service_result["fulfillment_multiplier"] = 0.0
```

**Lifecycle:**
1. Some skill applies Bewitched to a guest (Nine-Tailed Fox's Encounter, the Dancer's Ascend, a Red Bean pull)
2. `StatusEffectSystem.apply_status()` creates the instance and grants `bewitched_block_fulfillment`
3. A stall serves the guest (a Stocked stall on entry, a Service / Crowd stall when the service completes); TurnSystem fires `on_pre_serve`
4. `ChanceBlockFulfillmentEffect` rolls 25%: on a hit the serve fulfills nothing. `ServeResolver._apply_fulfillment_modifiers` applies the multiplier to the stall's Fulfillment plus every `on_pre_serve` `fulfillment_bonus` (Zen Garden, Dango, Portraits), so the bonuses are zeroed too (fixed 2026-12-29; they used to be added after the multiplier). The guest still pays the Fee
5. After the trigger resolves, `consume_status_stacks` spends 1 stack, hit or miss
6. At 0 stacks: Bewitched removed, `bewitched_block_fulfillment` unregistered

## Example: Numb

Numb is a debuff charge: each Food fulfillment it lowers by 1 spends 1 stack.

**Data flow:**
```
numb.json (status effect, stack_type "trigger")
  -> granted_skills: ["numb_reduce_food"]

numb_reduce_food.json (skill)
  -> trigger_type: "on_pre_fulfill"
  -> conditions: [need_type_check food, amount_check > 0, need_threshold food > 0]
  -> effects: [{ type: "modify_fulfillment", bonus: "{bonus}" },  (bonus defaults to -1)
               { type: "consume_status_stacks", amount: 1 }]

ModifyFulfillmentEffect (GDScript)
  -> writes bonus to context.fulfillment_result["fulfillment_bonus"]
```

**Lifecycle:**
1. Spicy Skewers serves a guest, `on_serve` fires `spicy_skewers_apply_numb`
2. `ApplyStatusEffect` applies Numb to the guest, granting `numb_reduce_food` skill
3. Guest visits another food stall, `fulfill_guest_need()` fires `on_pre_fulfill`
4. `need_type_check` condition passes (need_type == "food"), `modify_fulfillment` applies -1 bonus
5. Guest receives 1 less food fulfillment from the service; after the trigger, 1 stack is spent
6. Food from other sources (a second fulfillment, an Encounter boon) is another trigger while stacks remain
7. At 0 stacks: Numb removed, `numb_reduce_food` skill unregistered

**Key difference from Bewitched:** Bewitched uses `on_pre_serve` (stall-service-specific interception). Numb uses `on_pre_fulfill` (universal fulfillment interception) — it affects food from any source, not just stalls.

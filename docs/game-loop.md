# Game Loop

This document explains the turn system, phase orchestration, and the contracts that govern how game actions execute.

For the animation system architecture (how animations are created, queued, batched, and skipped), see [animation-system.md](animation-system.md).

## Turn Structure

Each turn executes phases in this order (`TurnSystem._execute_turn_phases`):

1. **TURN_START** — First the arrival rule's turn boundary (`_settle_arrivals`, see [Arrivals act from the next turn](#arrivals-act-from-the-next-turn)), then tick cooldowns, restock stalls, fire `on_turn_start` skills
2. **SERVICE_RESOLUTION** — Guests in stalls complete service (or tick wait countdowns for bulk_service WAITING phase), ascend if all needs fulfilled
3. **BEAST_MOVEMENT** — Beasts move and Encounter the guests on their destination tile
4. **GUEST_MOVEMENT** — Guests advance along paths, exit at path end
5. **BEAST_INTERACTION** — Beasts Encounter the guests that walked onto their tile
6. **STALL_ENTRY** — Guests enter the stall behind their walkway tile, **each stall at most once per Night** (see [Each guest enters each stall once](#each-guest-enters-each-stall-once)). Service and Crowd (bulk_service) stalls seat their entrants in one pass, then entry skills fire, Service stalls start their timers and Crowd stalls set wait timers (and may switch to SERVING once full). Then each guest at a Stocked (product) stall resolves on its own, in arrival order (`active_guests`): its entry check against the live Stock, the Fee step, entry refusals, entry, entry skills, the serve and its events, and a flush & sweep, all before the next guest's entry check (see [Stocked stalls serve one guest at a time](#stocked-stalls-serve-one-guest-at-a-time)). A guest that could try a stall and doesn't get in **passes** it (see [Passing a stall](#passing-a-stall))
7. **GUEST_SPAWN** — Next guest spawns from queue; after midnight, next beast spawns from beast queue
8. **PLAYER_ACTION** — Wait for player input (place cards, etc.)
9. **TURN_END** — Fire `on_turn_end` skills, tick `time` status effects (stack decay, expiration; a freshly applied time status skips its first tick), update skill states. Charge (`trigger`) statuses, which is every shipped guest debuff, never tick here: they spend stacks when their skill fires (Wet on a blocked entry in STALL_ENTRY, Lost on a movement check in GUEST_MOVEMENT, Bewitched on a serve, Spooked / Numb on a lowered fulfillment)

After the player action completes, the turn ends and the next turn begins automatically, unless the Night ends there (see below).

### Arrivals act from the next turn

**A guest can't act on the turn it arrives; passive effects still apply.** A guest that appears on the street during turn T, by any path (the queue in GUEST_SPAWN, the Parade, Red Bean's early pull in TURN_START, a summon such as Cat Lady's Cat or Beast Call, a Lantern copy, a Monkey King clone from a Service stall finishing, a Hotpot round, a serve or a spell), first acts in turn T + 1. Acting means its own turn actions: moving (GUEST_MOVEMENT), entering a stall and so being served by entering (STALL_ENTRY) and, for a Beast, moving and starting Encounters (BEAST_MOVEMENT, BEAST_INTERACTION). On its arrival turn it can still be acted on: area effects, auras, spells, being Encountered by a settled Beast (the Encounter is the Beast's action), its own `on_spawn` skills, and its reactions to all of these (a new Monkey King clone fulfilled by an area effect clones again).

One flag and one gate, so a new spawn path or a new action phase gets the rule without extra code:
- `BoardSystem.spawn_guest`, the only place a guest is created and put on the street, sets `GuestInstance.arrived_this_turn` (every spawn helper calls it; `test_arrival_rule.gd` fails if a script in `src/` or `tools/` creates a guest or adds one to `active_guests` anywhere else).
- `TurnSystem._settle_arrivals` clears it for every guest on the street first thing in each turn, before TURN_START's phase signal, restocks or skills, so a guest arriving later in the turn (even in PLAYER_ACTION or TURN_END) stays marked until the next turn begins.
- Every guest-action phase asks `GuestInstance.can_act()` (false while the flag is set), never the flag itself. A new action phase must ask it too.
- Skills can read it: `guest_flag_check` with `"flag": "arrived_this_turn"` (no shipped card uses it yet).
- It is left out of the Night snapshot (`NightStateSnapshot._LEFT_OUT_FIELDS`): the next turn clears it before anything reads it, so it never changes the future, and keeping it would hold the fast-forward to Dawn off for one turn after every arrival.

Queued arrivals already worked this way (GUEST_SPAWN is the last phase before the player acts); the rule makes every other arrival match them.

### Each guest enters each stall once

**Core rule (Pern Jie, 2027-01-01): each guest enters each stall at most once per Night.** `GuestInstance.entered_stalls` lists every stall the guest has entered this Night, in entry order; a stall on that list refuses the guest from then on.
- **What counts is a successful entry**, served or not: the guest got in (`TurnSystem._try_enter_stall` seated it and records the stall). A serve that fulfills 0 (a Fulfillment-1 stall on the Dark Star, beside Smelly Tofu, a Bewitched or Numb serve), a blocked serve (Closed) and a Crowd wait that times out all used the visit. A **refusal is not a visit**: no need the stall serves, no Stock, no seat, the Fee, an entry refusal (Wet, Trance, a Noble at a Free stall, the Taster's check). The guest can still get in later, once the reason is gone.
- **Where it is checked:** first in the entry check (`_try_enter_stall`), before the Fee step and entry refusals, so a visited stall fires no `on_pre_fee_check` (no Money Toad top-up) or `on_pre_enter_stall` (no Wet spent). A guest a visited stall refuses **passes** it like any other refusal (`on_pass_stall` fires: see [Passing a stall](#passing-a-stall)).
- **Per stall instance:** a Merge upgrades the same stall, so it stays visited; another stall of the same kind is a new stall. (Stalls can't be moved or removed during a Night; a stall that ever replaced another would be a new instance, so unvisited.)
- **One visit, however long:** a multi-hit course (Sushi) is one entry; another round (Hotpot, `repeat_service`) is the same visit, not a new entry.
- **Lost:** a guest that walks back in front of a stall it already used is not served there again; it passes it (pass triggers such as the Hungry Traveler's still count).
- **New guests start fresh:** a clone (Monkey King) copies needs, Coins and statuses, not visits; summons and Lantern copies start with none. Guests never outlive their Night, so visits need no reset.
- **State:** `entered_stalls` is an instance field, so the Night snapshot ([Fast-forward to Dawn](#fast-forward-to-dawn)) covers it by reflection (as stall ids). There is no mid-Night save.
- **Visible** on the guest's hover: a "Visited" row lists the stalls it has entered (`Street3DView._info_rows`). It is a core rule, not printed on cards.

### Stocked stalls serve one guest at a time

A Stocked stall's Stock is used when the guest is served, so STALL_ENTRY resolves each guest at a Stocked stall fully before the next guest's entry check there (`TurnSystem._resolve_entry_in_turn`, then `_serve_stocked_entrant`): the entry check (not visited yet, need, live Stock), the Fee step (`on_pre_fee_check`), entry refusals (`on_pre_enter_stall`), entry, entry skills, the serve (`on_pre_serve`, the Fee, the Stock use or Oden's extra Coin instead) and its events (Need fulfilled, follow-up hits of a multi-hit course, Served, Depleted, and every trigger they cause, such as a Peddler or Gourd restock), then a flush & sweep. Each check therefore sees the real Stock: a 1-Stock stall serves one guest of a group, Oden paying a Coin instead of Stock lets the next guest in, a restock during the phase lets later guests in, and a Sushi course uses 1 Stock per visit. Guests resolve in arrival order (`active_guests`). Service and Crowd stalls are unchanged: their limit is seats, which a guest takes on entry, so their single entry pass already sees each earlier entrant.

Backstop (Pern Jie, 2026-12-31): if a Stocked serve resolves while the stall has 0 Stock and the guest is not paying Coins instead of Stock, nothing is served and no Fee is charged; the guest leaves the stall like a guest whose serve was blocked. This is a legal state, not an error. It can only happen if something between the entry check and the serve takes the stall's last Stock.

### Reach: a stall that calls guests in

A stall with a **reach** (the Fragrant enhancement: "Guests 1 tile away can enter this stall too.", 2027-01-02) also lets in guests standing that many tiles along the path from its entry tile, **in the same lane only**. It is not an area: no "within N tiles", no crossing lanes, and no area range bonus (Conch) widens it (`EntryReach`, `src/skills/entry_reach.gd`; the `entry_reach` effect on the shared passive `entry_reach` skill, added by an enhancement; a status could grant it). A stall's reaches **add up**: `EntryReach.get_reach` sums them, each skill `SkillInstance.get_copies()` times (two Fragrant cards Merged: 2 tiles; a status-granted reach once per stack).
- **Order:** in STALL_ENTRY each guest tries the stall behind its own tile first, then reaching stalls **ahead before behind** (the way it last walked, `GuestInstance.facing`; a Lost step back flips it), nearest first (`EntryReach.get_enterable_stalls`). It enters the first that lets it in: one entry per turn, and one visit per stall per Night.
- **Turn order, live Stock and seats:** a guest with a reaching stall, or at a stall such an earlier guest may also try, resolves on its own in arrival order (`TurnSystem._resolve_entry_in_turn`), so the guest who arrived first can drain a Tea or take the seat before the guest standing in front of it. Other guests keep the usual passes (Service / Crowd seated together, Stocked one at a time).
- **The walk:** a reached guest walks to the stall's entry tile (`GuestInstance.step_to`, animated with `BoardView.queue_guest_move`), is served there like any guest and leaves the stall from that tile: called from ahead it ends a tile back, from behind a tile on. It keeps its facing, passes nothing on the way and emits no Moved (like the Child's skip).
- **Passing:** only the stall behind its own tile can be passed, right before it tries the reaching stalls (so the Hungry Traveler's +1 Food lands first); a reaching stall that refuses it is not passed.
- **Who:** only guests that may act (`_may_enter_a_stall`): arrivals (the arrival rule) and guests stopped by an Encounter can't be called in.
- The order is a rule to be learned: it is not printed and there is no hover preview.

### Waiting at a full stall

A stall with an **entry wait** (the Usher Imp: "When a guest can't enter its stall because it's full or out of Stock, the guest waits there for up to 2 turns. It enters if the stall can take it. While waiting, the guest doesn't pass its stall.", Pern Jie 2027-01-02) holds guests it has no room for instead of letting them walk past (`EntryWait`, `src/skills/entry_wait.gd`, whose header has every ruling; the `entry_wait` effect on the shared passive `entry_wait` skill, `{turns}` 2, granted by the Usher's status). A stall's waits add up like reaches (`EntryWait.get_turns`: two Ushers on one stall, 4 turns).
- **Who waits:** a guest standing at the stall's own entry tile whose try fails **only for room**: it hasn't entered the stall this Night, needs what it serves, can pay the Fee, no entry refusal would turn it away, and the stall is out of Stock (Restocking or sold out for good, such as Paper Offerings), has no free seat, or is a Crowd mid-serve (`EntryWait.lacks_only_room`). It is read without firing anything: the Fee is read plainly (no `on_pre_fee_check`, so no Money Toad top-up) and refusals are previewed (`TriggerSystem.get_skills_that_would_fire`, conditions only: no Wet spent). A guest a reach lets try a stall from another tile never waits. A guest whose last wait ran out on this tile can't wait again until it walks (below).
- **Held in place:** the waiter gets the **Waiting** status (`waiting`: a `time` status, one stack per turn of the wait, "Doesn't move. Lasts 1 turn per stack.", granting the generic `hold` skill). A held guest doesn't move: GUEST_MOVEMENT (and BEAST_MOVEMENT) skip it before anything of its move resolves (`GuestHold.is_held`): no `on_pre_move` (Lost rolls nothing and spends no stack), no step, no Moved (a pending Hopscotch skip waits for its next real move). The hold is inflicted, so a guest that ignores statuses (the Samurai) can't be held: it passes instead. It stays on the street, on its tile and not seated: auras, areas, spells and Encounters still reach it, it keeps the Night open, Dawn drifts it back as usual, and it blocks no one.
- **No pass while waiting:** the failed try that starts a wait, and every later one that keeps it, is not a pass (`on_pass_stall` doesn't fire: the Hungry Traveler gets no Food). If a reaching stall lets it in the same turn, it never waits.
- **Each turn (STALL_ENTRY):** first, waits that no longer hold are released (below); then every wait counts this turn, whether the guest gets to try or not (`TurnSystem._tick_entry_waits`); then waiters try before every other guest, the earliest wait first, then arrival order, one at a time (`_resolve_entry_in_turn`, live Stock and seats). Restocks (TURN_START) and freed seats (SERVICE_RESOLUTION) come earlier in the turn, so a waiter enters on the turn room returns, its last waiting turn included; a Restock during STALL_ENTRY (a Peddler) lets the next waiter in. Every guest at a stall with a wait resolves in that one-at-a-time pass (as at a Stocked stall), so the wait can start there.
- **How it ends:**
  - **It enters** its stall, or a reaching one: the wait ends.
  - **Its final try fails** (the last waiting turn), or a try fails for any reason but room (room came back but Wet or Closed turned it away, or it can't pay): the wait ends and the guest **passes** its stall then (`on_pass_stall` fires: the Hungry Traveler's +1 Food lands on that try). It walks on next turn.
  - **It couldn't try on its last turn** (an Encounter stopped it): the wait ends with no try and no pass, as for any guest an Encounter stops.
  - **Released, no pass** (`EntryWait.is_broken`, checked before guests move, at STALL_ENTRY and at TURN_END): the stall no longer has a wait (a different Imp replaced the Usher; another Usher keeps the waiters and their turns left, since the rule is read from the stall's skills, never an Imp's id), the guest no longer needs what the stall serves (the Silk Market turns to Food at Midnight) or has entered it, or it no longer stands at the stall's tile. It walks on at the next GUEST_MOVEMENT.
- **No endless waits:** a wait that ran out (final try or last turn) is spent on that tile (`GuestInstance.entry_wait_spent_at`): the guest can start another wait only after it walked to another tile (GUEST_MOVEMENT clears it), so a guest kept on the tile (an Encounter) passes again at its next try instead of waiting again; a Lost guest that walks back to the stall later may wait again. The hold is a `time` status, so no hold outlives its turns either.
- **Merge:** the stall instance, its Imp and its waiters stay; Merging a Stocked stall refills its Stock, so the waiters enter at the next STALL_ENTRY.
- **State:** the wait lives on the guest (`entry_wait_stall`, `entry_wait_status_id`, `entry_wait_turns_left`, `entry_wait_started_turn`, `entry_wait_spent_at`), so the Night snapshot covers it by reflection; the Night's end needs no cleanup.
- **Shown:** the Waiting badge and hover row (with its stacks) while it waits, the Crowd's "Waiting N" popup (`BoardView.queue_wait_tick`) on each turn it waits on.

### Passing a stall

**A guest passes a stall when, in STALL_ENTRY, it could try the stall behind its walkway tile and doesn't get in** (`EventBus.guest_passed_stall(guest, stall)`, trigger `on_pass_stall`, entity-scoped to the guest and the stall). "Could try" is `TurnSystem._may_enter_a_stall`: on the street on a tile, not seated, not a Beast, not Encountered this turn, able to act. Any reason counts as a pass (already visited this Night, no need the stall serves, no Stock, no seat, the Fee, an entry refusal such as Wet or Closed); the skill's conditions say which passes matter. Where it fires:
- **Service and Crowd stalls:** right after the seating pass, for every guest a stall refused, then a flush & sweep.
- **Stocked stalls, stalls with an entry wait, and any guest a reach covers:** at that guest's own entry check in `_resolve_entry_in_turn`, before the next guest's, then a flush & sweep. So a Tea the guests ahead drained this phase is passed as empty (and restocking).

What is **not** a pass: a try at a stall the guest waits at (see [Waiting at a full stall](#waiting-at-a-full-stall): only the wait's final failed try passes); tiles a fast guest (speed 2+: the Ninja, a guest with Hopscotch) walks over without stopping (it never stands in front of their stalls in STALL_ENTRY, so it had no chance to enter; only where it ends its move counts); a guest that can't act (it arrived this turn, so it makes no entry try; summons follow this too); a guest Encountered this turn; the exit tile (no stall). A guest that stands in front of the same stall again (it didn't move, or walked back while Lost) passes it again; if it already entered that stall, the stall refuses it (one visit per Night), which is a pass too. A stall that Restocks at TURN_START is stocked by STALL_ENTRY, so a guest reaching it that turn enters; it is not passed as restocking.

**Hungry Traveler** (`pass_restocking_food_need`, Pern Jie 2027-01-01): "When this passes a Restocking Food stall, +1 Food need." Restocking is `StallInstance.is_restocking()`: a Stocked stall at 0 Stock with its Restock countdown running (not a full Service stall, not an unaffordable stall, not a stall with Stock, not a sold-out stall that never Restocks on its own). Fed or not (Pern Jie 2027-01-01, simpler text: a fed Traveler gets hungry again) and every time: no once-limit (Pern Jie, no hidden rule), so each restocking Food stall it passes, and the same one passed again on a later turn, adds +1. A stall that serves 0 (the planned bad feng-shui spot) still spends Stock, so once emptied it counts like any other.

## How a Night ends

A Night (level) ends in one of these ways:

- **Won**: no core guest is left, on the street or in the queue (`TurnSystem._check_level_complete`, run after the service, movement and stall-entry phases), while Reputation is above 0 (`_resolve_night` emits `level_won`). Guests leave by Ascending (all needs met), being Banished, or drifting back at the exit (`_handle_guest_exit` → `_finish_guest_exit`: `_handle_guest_descent` costs a core guest 1 Reputation, plus any `on_descended` penalty such as High Hopes).
- **Lost**: Reputation reaches 0 (`GameManager.change_reputation` emits `level_lost` once, which stops the level).
- **Dawn**: the engine ends the Night early, at the end of a turn after TURN_END (`_check_dawn`, `_bring_dawn`). `EventBus.dawn_reached(reason)` fires, both queues are emptied (`_drift_back_queued`: each core guest still queued drifts back without arriving, at the same cost as one on the street, `_charge_drift_back`: 1 Reputation; Beasts still in the Parade cost nothing, as on the street; only the turn cap can find anyone queued), every guest still on the street, seated guests included, drifts back through the same exit path as a guest reaching the exit (so the normal Reputation loss, Ascend if a guest happens to be fulfilled), in up to `DAWN_MAX_DRIFT_PASSES` passes for guests that arrive meanwhile, and then the Night resolves as usual: won if Reputation is left, otherwise the loss already ended it. Reasons (`TurnSystem.DawnReason`, decided by `DawnCutoff`, `src/systems/dawn_cutoff.gd`):
  - **`TURN_CAP`**: the Night ran `DawnCutoff.MAX_TURNS_AFTER_MIDNIGHT` (40) turns past Midnight, the engine-wide hard cap: Dawn comes at the end of turn M + 40, where M is the turn whose GUEST_SPAWN struck Midnight (`DawnCutoff.midnight_turn`, reset every Night). Turns before Midnight need no cap: the guest queue only shrinks (one arrival per turn, nothing refills it) and Midnight strikes at the latest on the turn it empties. Nights normally take 11 to 15 turns in all. This is a last-resort backstop and logs a `push_error`, so the simulator flags the run: something kept the Night from ending. Tests lower the cap through `TurnSystem.dawn_cutoff.max_turns_after_midnight` (`test_base.gd` restores it).
  - **`REPEATED_STATE`** (the fast-forward): nothing is left to arrive and the street is back in a state it was in earlier this Night, so nothing can ever change again. Normal play: only a note is printed, no error. See below.

### Fast-forward to Dawn

Once no guest can arrive on its own any more (`TurnSystem.has_pending_arrivals()` is false: the guest queue and the Parade are empty and Midnight has struck, since Midnight starts the Parade) while a core guest still holds the Night open, `TurnSystem._check_dawn` (`DawnCutoff.find_repeated_turn`) takes a snapshot of the street at the end of every turn (`NightStateSnapshot`, after TURN_END) and compares it with this Night's earlier ones (`NightLoopDetector`). If one matches, Dawn comes at once. Snapshots are discarded at the start of every Night and whenever arrivals are pending again. Arrivals that skills cause (summons, clones, an early pull from the queue) are not "pending": they follow from the street's state, which the snapshot holds.

Why a match is safe: a turn is a deterministic function of the snapshot, the player's plays and the dice.

- **The snapshot** (`src/systems/night_state_snapshot.gd`, its header lists every entry) holds everything that carries from one turn to the next. Every script variable of every guest, stall and relic on the street is encoded by reflection, recursively through what it owns: needs, Coins, position, seat, service and Crowd wait timers, exit flags, modifiers, statuses (stacks, the fresh-application decay grace, granted skills), skill state (counters, once-per-Night flags, parameter overrides), Stock, restock timer, Crowd phase, tier, need-type override, relic persistent state, metadata. A new field on an instance class is covered automatically; the only fields left out are per-turn flags the next turn clears before anything reads them (`NightStateSnapshot._LEFT_OUT_FIELDS`: `GuestInstance.arrived_this_turn`). System state is listed explicitly: Midnight and its threshold, the guest queue and the Parade, Jade, Reputation, whether Reputation was lost this Night, the run's persistent skill data, which skills are registered, the hand and draw pile in order, and AuraSystem's dormancy and holds (`AuraSystem.get_state_snapshot`). **A new piece of per-turn state on a system (not on an instance) must be added there.**
- **The turn number** (and the turn Midnight struck on, `DawnCutoff.midnight_turn`, which only the turn cap reads and which no longer changes once snapshots are compared) is left out, except as far as skills read it: each condition that reads it returns a turn signature (`SkillCondition.get_turn_signature`, null for all others): `every_n_turns` the turn modulo its period, so Fireworks only matches a turn in the same phase of its 3-turn cycle; `turn_number_check` (and `amount_check` on `on_turn_start` / `on_turn_end`, where the amount is the turn number) the turn itself until its threshold has passed, then "settled", since every later turn gives the same result. A new condition that reads the turn number must override `get_turn_signature`.
- **The dice**: GameRng's stream states are not in the snapshot; instead `NightLoopDetector` discards every earlier snapshot whenever a stream was drawn from since the last one, so only roll-free stretches can match (a Lost guest's chance to turn back could go the other way next time).
- **The player**: a card play changes the snapshot for good (the card leaves the hand and never returns during a Night; a draw changes the hand and the pile), so a match also means the player played nothing in between. A player who holds playable cards and keeps ending the turn in an unchanged street is fast-forwarded too.

Also left out: `GuestInstance.arrived_this_turn` (cleared first thing next turn), `IdGenerator` counters (ids on the street are in the snapshot), DeckSystem's per-turn play count and limit (reset at turn start before anything reads them), TriggerSystem's pending deferred requests and depth bookkeeping, StatusEffectSystem's tracked entities (derived), the board itself, run statistics and all visual state.

Timers and counters that still tick (a service round, a Crowd wait, a restock cooldown, a decaying time status, a periodic skill out of phase) make every turn's snapshot different, so they hold the fast-forward off until they have run out.

## The Contract

Every game action follows this sequence:

```
1. Action executes    — State mutates, data display updates, animations queue
2. Batch plays        — All queued animations run in parallel (or snap if skipping)
3. Events fire        — Skills and listeners react to settled state
4. Flush & Sweep      — Play skill-effect animations, ascend newly-satisfied guests (loops until stable)
5. Settled            — Proceed to next phase
```

This means:
- State is always the source of truth
- Data display is always current (labels, text)
- Animated properties eventually catch up to state (or snap in skip mode)
- Animations can be skipped without affecting gameplay or data display
- Skills never fire mid-animation
- Skill effects that produce animations get flushed before the next phase

### Two Resolution Modes

The contract above describes **phase-originated actions** — the linear flow TurnSystem orchestrates (action → batch → event → flush). But skill effects can emit signals inline, and those signals trigger further skills via GDScript's synchronous call stack. This creates a second resolution mode:

- **Phase-originated:** TurnSystem controls timing. Action executes, batch plays, then events fire.
- **Effect-originated:** A skill effect emits a signal (e.g. `guest_spawned`, `guest_need_fulfilled`) during trigger execution. Listeners fire synchronously in the same call stack. Animations queue but don't play until the next `_flush_and_sweep()`.

This recursive resolution is correct and intentional. GDScript's synchronous signals give us call-stack cascading for free. The animation queue preserves visual ordering — the player sees everything in one flush batch. This model is event-type-agnostic: spawns, fulfillments, and any future cascading effect all work the same way.

### Deferred Effects

Some skill effects require player input before they can fully resolve — for example, a "discover" effect that presents 3 options and waits for a choice. The skill system is synchronous, and making it async would be an invasive change with limited benefit. Instead, these effects use the **deferred effect pattern**.

A deferred effect runs synchronously like any other effect, but instead of producing a final result, it registers a **pending request** on `TriggerSystem.pending_deferred_requests`. The request is a structured dictionary describing what UI interaction is needed and where to store the result.

```
1. Trigger fires              — TriggerSystem executes skill effects normally
2. Deferred effect executes   — Adds request to TriggerSystem.pending_deferred_requests
3. Trigger execution ends     — Control returns to the caller (GameSession, TurnSystem, etc.)
4. Caller captures requests   — Copies and clears TriggerSystem.pending_deferred_requests
                                (immediately: the next top-level trigger, e.g. on_play from
                                DeckSystem.play_card(), auto-clears the list)
5. Caller asks for a choice   — await choice_provider.choose(kind, prompt, options)
6. Caller stores result       — Writes to entity's persistent_state
7. Normal flow resumes
```

This mirrors the existing `TriggerContext.service_result` pattern: the effect declares intent, the caller handles execution. The skill says **what** it needs, the caller decides **how** to present it.

The deferred pattern keeps the skill execution pipeline synchronous while allowing effects to request arbitrarily complex UI interactions. `GameSession` resolves requests raised by card play (relic `on_place` discover, spell `summon_beast_choice`) through its `ChoiceProvider`: `UiChoiceProvider` (used by `game.gd`) shows the discover overlay and waits for a click; `BotChoiceProvider` (tests, `tools/sim`) picks the first, a seeded-random, or a scripted option and records every choice.

## Responsibility Boundary

| Component | Responsibility |
|-----------|----------------|
| **BoardSystem** | Hosts **action methods** that bundle state mutation + data display + animation queueing. Also hosts **convenience wrappers** that bundle action + event emission. Single source of truth for "what happens when X occurs." |
| **TurnSystem** | Orchestrates phases, calls action methods, controls batch timing, emits events, flushes after triggers |
| **StatusEffectSystem** | State-only status effect lifecycle (apply, tick, remove). Does NOT emit events or queue visuals — callers handle both. Two exceptions: (1) Tick processing queues visuals and emits `status_removed` for expiration (same pattern as TurnSystem internal bookkeeping). (2) Guest-exit cleanup (`_on_guest_exiting`) removes all effects and emits `status_removed` for each — no visuals needed since the entity is being removed. |
| **AnimationCoordinator** | Orchestrates WHEN animations play (batching, parallel execution, skip/speed) |
| **Entities (GuestEntity, StallEntity, etc.)** | Know HOW to animate themselves (animation factory methods) and how to display data (label updates) |

**Key principles:**
- AnimationCoordinator should not know entity internals. It collects animations and plays them.
- Game actions (spawn, restock, serve) should be called through BoardSystem action methods, never by directly mutating instance state. This ensures every caller — TurnSystem phases, skill effects, debug console — gets the complete behavior (state + data display + animation).
- Entities have two kinds of methods: `update_labels()` for data display (immediate) and `create_*_animation()` factories for visual property changes (batched).

## Centralized Action Methods

Game actions live on BoardSystem. Each action method handles the complete behavior so callers don't need to duplicate logic:

```gdscript
# BoardSystem — the action method
func restock_stall(stall: StallInstance) -> bool:
    stall.restock()                                                     # state mutation
    stall.restock_cooldown = 0
    if board_view:                                                      # null when headless
        board_view.refresh_stall_labels(stall)                          # data display
        board_view.queue_stall_restocked(stall)                         # animation
    return true
    # Does NOT emit events — caller controls timing
    # Does NOT play batch — caller controls timing
```

Similarly, `fulfill_guest_need()` bundles `on_pre_fulfill` trigger firing + `guest.fulfill_need()` + data display refresh + floating text animation:

```gdscript
# BoardSystem — the action method
func fulfill_guest_need(guest: GuestInstance, need_type: String, amount: int, source: BaseInstance = null) -> int:
    # Fire on_pre_fulfill triggers (universal fulfillment interception)
    var context = TriggerContext.create("on_pre_fulfill")
    context.with_guest(guest).with_need_type(need_type).with_amount(amount)
    context.with_target(guest).with_fulfillment_result()
    if source:
        context.with_source(source)
    TriggerSystem.trigger_entity_skills("on_pre_fulfill", context, entities)

    if context.fulfillment_result.get("blocked", false):
        return 0

    var modified = int(amount * context.fulfillment_result.get("fulfillment_multiplier", 1.0))
    modified += context.fulfillment_result.get("fulfillment_bonus", 0)
    modified = max(modified, 0)

    var fulfilled = guest.fulfill_need(need_type, modified)             # state mutation (no clamping)
    if fulfilled > 0 and board_view:
        board_view.refresh(guest)                                       # data display
        board_view.queue_need_fulfilled(guest, fulfilled, need_type)    # animation
    return fulfilled
    # Does NOT emit events — caller controls timing
    # Does NOT play batch — caller controls timing
```

**No clamping:** `guest.fulfill_need()` returns the full amount offered, not the remaining need. Needs can go negative (overfulfilled). This means the animation, events, and skill triggers all see the serve's full Fulfillment. A stall offering 3 food to a guest with 1 food remaining reports `fulfilled = 3`. Returns 0 only if the need was already at or below 0 (nothing to fulfill).

For spawning guests from skill effects or the debug console, use `BoardSystem.summon_guest()` — it bundles `spawn_guest()` + repositioning + `guest_spawned` emission. TurnSystem phases should NOT use it; they control animation timing and event emission directly.

### Action Methods vs Convenience Wrappers

Some game actions have two tiers on BoardSystem:

| Tier | Contract | Example | Used By |
|------|----------|---------|---------|
| **Action method** | State + data display + animation. No events, no batch. | `spawn_guest()`, `place_stall()`, `apply_status_effect()` | TurnSystem phases (control timing directly) |
| **Convenience wrapper** | Action method + event emission. No batch. | `summon_guest()`, `deploy_stall()`, `inflict_status()`, `restock_and_notify()` | Skill effects, GameSession, debug console |

The convenience wrapper exists when the event emission logic is non-trivial or when multiple callers would duplicate it. For example, `inflict_status()` wraps `apply_status_effect()` and emits the appropriate event (`status_applied` for new, `status_stack_changed` for existing):

```gdscript
# BoardSystem — convenience wrapper (like summon_guest)
func inflict_status(target: BaseInstance, status_id: String, stacks: int = 1) -> StatusEffectInstance:
    var existing = target.get_status(status_id)
    var old_stacks = existing.stacks if existing else 0

    var instance = apply_status_effect(target, status_id, stacks)  # action method
    if not instance:
        return null

    if existing:
        EventBus.status_stack_changed.emit(instance, old_stacks, instance.stacks)
    else:
        EventBus.status_applied.emit(target, instance)

    return instance
```

Similarly, `revoke_status()` wraps `remove_status_effect()` + emits `status_removed`, `deploy_stall()` wraps `place_stall()`/`upgrade_stall()` + emits `stall_placed` or `stall_upgraded`, `fulfill_and_notify()` wraps `fulfill_guest_need()` + emits `guest_need_fulfilled`, and `restock_and_notify()` wraps `restock_stall()` + emits `stall_restocked`.

The status effect action methods (`apply_status_effect`, `remove_status_effect`) delegate state to `StatusEffectSystem` (which is state-only: validate, stack, apply modifiers, grant/revoke skills — no events, no visuals).

Different callers handle batch timing and events appropriately:

```gdscript
# TurnSystem phase — orchestrated, events after batch
for stall in restocked_stalls:
    board_system.restock_stall(stall)
await AnimationCoordinator.play_batch()
for stall in restocked_stalls:
    EventBus.stall_restocked.emit(stall)

# Skill effect — uses convenience wrapper (action + event), flush loop plays animations
BoardSystem.inflict_status(target, "bewitched", 2)
# animation queued, event emitted inline (cascade happens synchronously), flush picks it all up

# Debug console — uses convenience wrapper + immediate batch
BoardSystem.inflict_status(guest, status_id, stacks)
await AnimationCoordinator.play_batch()
```

## The Two-Pass Pattern

Each phase follows a **two-pass pattern** to ensure correct slot positions:

```gdscript
func _execute_some_phase() -> void:
    _set_phase(Phase.SOME_PHASE)

    var animated_guests: Array[GuestInstance] = []

    # PASS 1: Execute ALL state changes via action methods
    for guest in guests:
        board_system.move_guest(guest)  # state + data display + queue animation
        if guest_moved:
            animated_guests.append(guest)

    # PASS 2: Queue repositioning for OTHER guests (skip those with animations)
    TileOccupancyManager.queue_all_repositions(animated_guests)

    # 3. Play and wait
    await AnimationCoordinator.play_batch()

    # 4. Emit events (skills react, may queue new animations via action methods)
    for guest in animated_guests:
        EventBus.guest_moved.emit(guest, from, to)

    # 5. Flush & sweep
    await _flush_and_sweep()
```

**Why two passes?** Slot positions depend on knowing ALL guests that will occupy a tile. If we queue animations while iterating, later guests haven't been processed yet, so slot calculations would be wrong.

## Flush & Sweep

After events fire, `_flush_and_sweep()` runs. It does two things:

1. **Flush** — Plays any animations queued by skill effects during event handling
2. **Sweep** — Checks all active guests for newly-satisfied needs and ascends them

The sweep loops until stable: each ascension emits `guest_ascended`, triggering `on_ascend` skills that could satisfy more guests. Convergence is guaranteed because each iteration removes at least one guest from `active_guests`. Ascension does not grant reputation — only descent costs it.

The sweep runs after the skills that fulfilled, Banished or force-ascended the guest have finished resolving, so each guest's `on_banish` / `on_ascend` is a new engine event, not part of those skills' own chain: the rule that a skill can't fire again from something it caused itself (see the header of `src/systems/trigger_system.gd`) does not reach across the sweep. A global `on_ascend` skill fires once per ascending guest, and the cascade ends because each guest ascends once. Inside one guest's `on_ascend`, the rule applies as everywhere else.

A guest ascends if all needs are fulfilled OR if `force_ascend` is set (by the `force_ascend` skill effect). This lets skills trigger early ascension without fulfilling remaining needs.

```gdscript
func _flush_and_sweep() -> void:
    await AnimationCoordinator.play_batch()

    if not board_system:
        return

    while true:
        var newly_ascending: Array[GuestInstance] = []
        for guest in board_system.active_guests:
            if not guest.is_exiting and (guest.are_all_needs_fulfilled() or guest.force_ascend):
                guest.is_exiting = true
                newly_ascending.append(guest)

        if newly_ascending.is_empty():
            break

        for guest in newly_ascending:
            _queue_guest_animation(guest, "create_ascend_animation")
        await AnimationCoordinator.play_batch()

        for guest in newly_ascending:
            _handle_guest_ascension(guest)

        await AnimationCoordinator.play_batch()
```

**Why sweep?** Any source can fulfill a guest's last need — service resolution, stall entry, skill effects, status effects. Rather than checking for ascension at every fulfillment point, the sweep catches all cases reactively after each flush.

## Service Resolution Phases

Service resolution handles three operation models with a unified phased approach:

```
Phase 1: Tick timers, resolve completions, queue fulfillment animations
  - bulk_service WAITING stalls: tick wait countdown, collect timeouts
  - service / bulk_service SERVING / product stalls: tick service timers, resolve completed guests

Phase 2: Emit service events (guest still in stall)
  - guest_need_fulfilled + guest_served per completed guest (on_serve triggers fire here)
  - a multi-hit serve (service_result.hits > 1, Sushi) lands its follow-up hits between them: each hit fulfills and emits its own guest_need_fulfilled, then guest_served fires once (ServeResolver.emit_serve_events; STALL_ENTRY emits Stocked serves the same way)
  - on_bulk_serve fires once per completed bulk_service group (stall skills only)
  - Reset bulk_phase to IDLE for completed bulk stalls

Phase 3: Remove completed/timed-out guests from stall

Phase 4: Queue exit animations + repositioning

Phase 5: Play all animations

Phase 6: Emit exit events (guest_exited_stall)

Phase 7: Flush & sweep
```

**Why emit events before removal?** Service conceptually happens *at* the stall, so post-service triggers (`on_serve`, `on_bulk_serve`) fire while the guest is still there. This lets skills that care about stall membership (e.g., counting occupants) see the correct state.

### Bulk Service WAITING Phase

During service resolution, bulk_service stalls in WAITING phase tick each guest's `wait_turns_remaining`. The tick uses a two-pass approach to avoid modifying the occupants array during iteration:

1. **Pass 1:** Tick all guests, show wait countdown animation, identify timeouts
2. **Pass 2:** Collect timed-out guests for removal in Phase 3

Timed-out guests exit the stall silently (no `guest_served` event — they weren't served).

### Bulk Service Stall Entry

When a guest enters a bulk_service stall during STALL_ENTRY:

1. Stall transitions to WAITING (if not already)
2. Guest gets `wait_turns_remaining = 3`
3. All OTHER waiting occupants get their timers reset to 3
4. If `occupants == capacity`: transition to SERVING, calculate averaged service duration from all guests' `service_duration_multiplier` stats

No `reset_guest_service()` call — service timers are only set when capacity fills.

## Event Timing

Events fire **after** animations complete. This is about **player-perceived causality**, not game logic need — state is already correct before animations play. The principle is: the player should see the cause before the effect.

If a guest moves and a skill triggers on that move, the player sees: guest walks to new tile, then skill visual effect. Without this ordering, effects would appear to happen before their cause.

| Event | When Fired | Triggers |
|-------|------------|----------|
| `guest_moved` | After movement batch | Movement skills |
| `guest_entered_stall` | After entry batch, before service processing | Entry skills |
| `guest_exited_stall` | After exit batch | Exit skills |
| `guest_ascended` | After ascend batch (sweep or path-end exit) | Ascension skills |
| `guest_descended` | After descend batch (path-end exit) | Descent skills |
| `guest_served` | After service completion, before guest removal from stall | Service skills (`on_serve`) — guest is still in stall when this fires |
| `on_bulk_serve` | After all individual `guest_served` events for a bulk_service group | Group-level stall skills — `context.guests` has the full group |
| `guest_need_fulfilled` | After fulfillment (inline via `fulfill_and_notify`) | Fulfillment notification skills |
| `stall_restocked` | After restock batch | Restock skills |
| `status_applied` | Inline via `inflict_status()` | Status application skills |
| `status_stack_changed` | Inline via `inflict_status()`, or `consume_status_stacks()` when a charge is spent (after the trigger call that spent it) | Stack change skills |
| `status_removed` | Inline via `revoke_status()` / `consume_status_stacks()` (last charge), or during tick/exit cleanup | Status removal skills |

## Status Effect Tick Processing

Only `time` statuses tick (none ship today; the five guest debuffs are trigger-consumed charges, see [status-effect-system.md](status-effect-system.md#trigger-consumed-charges-stack_type-trigger)). A charge is spent through `BoardSystem.consume_status_stacks()` from its granted skill's `consume_status_stacks` effect, deferred to the end of the trigger call (`TriggerSystem.after_trigger`); it queues `queue_status_stacks_changed` / `queue_status_removed` through BoardSystem's view and emits `status_stack_changed` / `status_removed`, and the phase's next `flush_and_sweep()` plays it.

Status effect tick processing (stack decay, expiration) happens during TURN_END via `StatusEffectSystem._on_turn_ended()`. This follows a different pattern from external callers because it's internal system bookkeeping — similar to how TurnSystem queues service tick countdown text directly.

```
turn_ended signal fires
  → StatusEffectSystem._tick_all_status_effects()
    1. For each effect: tick stacks, queue decay/removal visuals directly
    2. Process removals: state cleanup + emit status_removed
  → Control returns to TurnSystem
  → _flush_and_sweep() plays all queued animations
```

The tick method queues visuals directly through its own `board_view` reference (`queue_status_removed` / `queue_status_stacks_changed`), bypassing BoardSystem entirely. StatusEffectSystem tracks entities internally (added/removed as status effects are applied/removed), so it never needs to scan BoardSystem. This eliminates any circular dependency and matches TurnSystem's internal visual queueing pattern.

**Fresh-application grace:** a freshly applied time status skips its first end-of-turn tick (`StatusEffectInstance.skip_next_decay`, set only when `apply_status()` creates the instance). The skipped tick just clears the flag and queues no visual; from the next TURN_END on, it decays normally. Re-applying to a status the entity already has only adds stacks and does not re-arm the skip. So a time status applied during turn T (any phase, including PLAYER_ACTION) is live for all of turn T+1: N stacks are gone after turn T+N's end. See [status-effect-system.md](status-effect-system.md#fresh-application-grace).

Tick-based stack decay does NOT emit `status_stack_changed` — it's visual-only feedback. Only explicit application via `inflict_status()` emits stack change events. Tick-based expiration (stacks reaching 0) DOES emit `status_removed`, since skills should react to effect expiration regardless of cause.

## Level Completion

Level completion checks _has_core_guests_remaining(), which scans the spawn queue and active guests on the board.

## Debug Console

The debug console triggers game actions outside of TurnSystem's phase loop. Because it calls the same BoardSystem action methods, animations are queued automatically:

```gdscript
func _cmd_spawn_guest(args: Array) -> void:
    var guest = BoardSystem.summon_guest(guest_def)  # spawn + reposition + event
    if guest:
        await AnimationCoordinator.play_batch()  # flush spawn + on_spawn effect animations

func _cmd_restock(args: Array) -> void:
    BoardSystem.restock_and_notify(stall)             # action + event
    await AnimationCoordinator.play_batch()           # play immediately

func _cmd_apply_status(args: Array) -> void:
    BoardSystem.inflict_status(guest, status_id, stacks)  # action + event + cascading triggers
    await AnimationCoordinator.play_batch()                # play immediately

func _cmd_remove_status(args: Array) -> void:
    BoardSystem.revoke_status(guest, status_id)       # action + event
    await AnimationCoordinator.play_batch()            # play immediately
```

**The pattern for debug commands:**
1. Call the BoardSystem convenience wrapper (gets action + events) or action method (for simple actions where events can be omitted)
2. Call `await AnimationCoordinator.play_batch()` (the console is its own orchestrator)
3. For actions that trigger cascading skills (spawning, status effects, restocking), use the convenience wrapper (`summon_guest()`, `inflict_status()`, `restock_and_notify()`) which emits the event.

This means adding a new debug command for an existing action is trivial: call the convenience wrapper, play the batch.

## Example: Complex Multi-Guest Scenario

This example shows how the system handles a turn where multiple things happen:

**Setup:**
- Guest A is at tile (1,0), will move to tile (2,0)
- Guest B is already at tile (2,0)
- Tile (2,0) has an adjacent stall
- Guest A will enter the stall after moving

**Phase 1: GUEST_MOVEMENT**

```gdscript
func _execute_guest_movement_phase() -> void:
    var guests_moved: Array[GuestInstance] = []

    # PASS 1: Update all state
    guest_a.current_tile = tile_2_0
    guest_a.path_index = 2
    guests_moved.append(guest_a)

    # PASS 2: Queue animations with slot positions
    # (A goes to left slot, since B is also on tile 2,0)
    board_view.queue_guest_move(guest_a, TileOccupancyManager.get_path_slot(guest_a, tile_2_0.position))

    # 3. Queue repositioning (skip A, only B repositions to right slot)
    TileOccupancyManager.queue_all_repositions(guests_moved)

    # 4. Play all in parallel
    await AnimationCoordinator.play_batch()
    # Result: A moves directly to left slot, B shifts to right slot (parallel, no conflict)

    # 5. Emit events
    EventBus.guest_moved.emit(guest_a, tile_1_0, tile_2_0)

    # 6. Flush & sweep
    await _flush_and_sweep()
```

**Phase 2: STALL_ENTRY**

```gdscript
func _execute_stall_entry_phase() -> void:
    var entering_guests: Array[GuestInstance] = []

    # PASS 1: Update all state
    guest_a.is_in_stall = true
    stall.add_occupant(guest_a)
    entering_guests.append(guest_a)

    # PASS 2: Queue entry animation with stall slot position
    board_view.queue_guest_enter_stall(guest_a, TileOccupancyManager.get_stall_slot(guest_a, stall))

    # 3. Queue repositioning (skip A, only B repositions to center)
    TileOccupancyManager.queue_all_repositions(entering_guests)

    # 4. Play entry animations
    await AnimationCoordinator.play_batch()
    # Result: A moves into stall slot, B slides to center (parallel, no conflict)

    # 5. Emit entry events (on_enter_stall skills fire, may queue animations)
    EventBus.guest_entered_stall.emit(guest_a, stall)

    # 6. Flush entry-skill animations
    await AnimationCoordinator.play_batch()

    # 7. Process service (product stalls serve immediately)
    var service_data = serve_resolver.serve_stocked(guest_a, stall)

    # 8. Play service animations
    await AnimationCoordinator.play_batch()

    # 9. Emit service events
    EventBus.guest_served.emit(guest_a, stall)

    # 10. Flush & sweep
    await _flush_and_sweep()
```

**What plays in parallel within each phase:**

| Phase | Animations (all parallel) |
|-------|---------------------------|
| GUEST_MOVEMENT | A moves to left slot + B repositions to right slot |
| STALL_ENTRY | A enters stall slot + B repositions to center |

**What's sequential between phases:**

```
GUEST_MOVEMENT batch completes
         |
    events fire -> flush & sweep
         |
STALL_ENTRY entry batch completes
         |
    entry events fire -> flush entry-skill animations
         |
    service processing -> service batch completes
         |
    service events fire -> flush & sweep
```

This ensures Guest A fully arrives at the tile before entering the stall (no diagonal movement). Within stall entry, entry skills get their own visual beat before service animations play, and entry skills can influence the subsequent service (e.g., modifying stall values before guests are served).

## Anti-Patterns

### Don't emit events before awaiting animations (phase-level)

This applies to TurnSystem phase orchestration. Effect-originated cascading (where a skill effect emits a signal inline during trigger execution) is correct — those animations queue for the next `_flush_and_sweep()`.

```gdscript
# BAD - Event fires while animation is still playing (in a TurnSystem phase)
guest.current_tile = new_tile
EventBus.guest_moved.emit(guest, old_tile, new_tile)  # Too early!
AnimationCoordinator.queue(anim)
await AnimationCoordinator.play_batch()
```

```gdscript
# GOOD - Event fires after animation completes
guest.current_tile = new_tile
AnimationCoordinator.queue(anim)
await AnimationCoordinator.play_batch()
EventBus.guest_moved.emit(guest, old_tile, new_tile)  # Correct timing
```

### Don't mix state changes with animation logic

```gdscript
# BAD - State and visuals interleaved
func process_guest_movement():
    guest.current_tile = new_tile
    await animate_move(guest)  # Blocks here
    guest.is_in_stall = true
    await animate_enter_stall(guest)  # Blocks again
```

```gdscript
# GOOD - All state first, then all animations
func process_guest_movement():
    # Phase 1: All state changes
    guest.current_tile = new_tile
    AnimationCoordinator.queue(entity.create_move_animation(...))
    await AnimationCoordinator.play_batch()

    # Phase 2: All state changes
    guest.is_in_stall = true
    AnimationCoordinator.queue(entity.create_enter_stall_animation(...))
    await AnimationCoordinator.play_batch()
```

### Don't queue animations before all state is settled

```gdscript
# BAD - Queue animation while still processing other guests
for guest in guests:
    guest.current_tile = new_tile
    board_view.queue_guest_move(guest, TileOccupancyManager.get_path_slot(guest, new_tile.position))
    # Problem: Later guests haven't moved yet, so slot calculation is wrong!
```

```gdscript
# GOOD - Two-pass: all state changes first, then all animations
var moved_guests: Array[GuestInstance] = []

# Pass 1: All state changes
for guest in guests:
    guest.current_tile = new_tile
    moved_guests.append(guest)

# Pass 2: All animations (now slot positions are correct)
for guest in moved_guests:
    board_view.queue_guest_move(guest, TileOccupancyManager.get_path_slot(guest, guest.current_tile.position))
```

### Don't return early from state updates without syncing all state

```gdscript
# BAD - Returns early without updating current_tile to match path_index
func advance_guest_on_path(guest, path, steps) -> bool:
    for i in range(steps):
        var next_index = path.get_next_index(guest.path_index, 1)
        if next_index == -1:
            return false  # Leaves current_tile stale!
        guest.path_index = next_index

    guest.current_tile = path.get_tile_at_index(guest.path_index)
    return true
# Result: Animation plays from old tile position because current_tile wasn't updated
```

```gdscript
# GOOD - Always sync all state before returning
func advance_guest_on_path(guest, path, steps) -> bool:
    var reached_end = false
    for i in range(steps):
        var next_index = path.get_next_index(guest.path_index, 1)
        if next_index == -1:
            reached_end = true
            break
        guest.path_index = next_index

    # ALWAYS update current_tile to match path_index
    guest.current_tile = path.get_tile_at_index(guest.path_index)
    return not reached_end
# Result: State is consistent, animations use correct position
```

### Don't skip move animations for guests reaching path end

```gdscript
# BAD - Guests that "reached end" go straight to exit animation
if reached_end:
    guests_to_exit.append(guest)  # No move animation!
else:
    guests_moved.append(guest)    # Gets move animation

for guest in guests_moved:  # Misses guests_to_exit!
    AnimationCoordinator.queue(entity.create_move_animation(...))
# Result: Guest ascends from previous tile, not the exit tile
```

```gdscript
# GOOD - All guests that moved get animations, including those reaching the end
for result in movement_results:
    if result.from != result.to:  # Only if they actually moved
        AnimationCoordinator.queue(entity.create_move_animation(result.to))

await AnimationCoordinator.play_batch()  # Movement completes first

for guest in guests_to_exit:
    AnimationCoordinator.queue(entity.create_ascend_animation())

await AnimationCoordinator.play_batch()  # Then exit animation
# Result: Guest walks to final tile, THEN ascends
```

### Don't call raw instance mutations for game actions

```gdscript
# BAD - Skill effect duplicates the action manually
func execute(context, skill):
    var stall = context.stall
    stall.restock()                        # Only state -- no data display, no animation
    stall.restock_cooldown = 0
    EventBus.stall_restocked.emit(stall)   # Caller shouldn't emit events
# Result: No animation plays, other callers must duplicate this logic
```

```gdscript
# GOOD - Skill effect calls the action method
func execute(context, skill):
    var stall = context.stall
    board_system.restock_stall(stall)  # State + data display + animation
    # Event emission handled by the orchestrator's flush loop
```

## Design Decisions Worth Discussing

### Missing trigger types for some events

Several emitted signals have no TriggerSystem handler, meaning skills can't react to them:
- `stall_depleted` — no `on_deplete` trigger
- `status_stack_changed` — no trigger
- `guest_exited_stall` — no `on_exit_stall` trigger
- `service_tick` — no trigger

These might be intentional (not everything needs skill hooks), but worth flagging. Add when a skill needs them.

### No event for blocked services

When `on_pre_serve` blocks a service, no event is emitted (just pass). Skills can't react to "service was blocked." Might want a `service_blocked` event eventually.

# Patrons of the Night

A roguelike deckbuilding tower-defense game built with Godot 4.7 (tests use the vendored GUT 9.7.1 in `addons/gut/`).

## Project Overview

Players manage a night market, placing stalls (cards) to serve supernatural guests. Guests walk paths across the board, stopping at stalls to fulfill needs (food, fun). The goal is to fulfill guests' needs before they leave while managing tokens (currency) and reputation.

## Architecture

### Data Flow
```
JSON files → ContentRegistry (autoload) → Definition classes (Resources)
                                              ↓
                                       Instance classes (runtime)
```

### Key Directories
- `data/` - JSON content definitions (guests, stalls, spells, relics, imps, skills, etc.)
- `src/definitions/` - Resource classes that parse JSON into typed data
- `src/instances/` - Runtime instances created from definitions
- `src/autoload/` - Singletons (EventBus, ContentRegistry)
- `src/board/` - Spatial primitives (Tile, Path, Board)
- `src/skills/`, `src/skill_effects/`, `src/skill_conditions/` - Skill system
  - **A skill can't fire again from something it caused itself**: `TriggerSystem._execute_skill` keeps a stack of the skill instances whose effects are resolving and skips any of them a trigger reaches (`print_verbose`, never an error); `MAX_TRIGGER_DEPTH` (10, `push_error`) stays as the backstop for chains of distinct skills. Independent causes still fire it (each multi-hit hit, each guest an area hits, each serve-loop fulfillment) and the guard is per `SkillInstance`. `after_trigger` actions (`consume_status_stacks`) run on behalf of the skill that queued them; deferred choices and `flush_and_sweep`'s Banish/Ascend are new causes. Effects must stay synchronous (no `await`/`call_deferred`) for this to hold. See the header of `src/systems/trigger_system.gd`
  - **Firing order is data**: the skills of one trigger fire by `trigger_order` (skill JSON, default 0), then registration order, so two skills whose order matters never depend on which card was placed or Merged first. A stall's `Serve:` skill that applies a status to the served guest is late (`"trigger_order": 1`, `SkillDefinition.LATE_TRIGGER_ORDER`: Cozy, Teahouse...), so the status lands after the serve's own fulfillments. A skill registered mid-call is appended and moved to its place when the outermost call returns

### Autoloads
- `EventBus` - Pure signal hub for decoupled communication
- `ContentRegistry` - Loads and indexes all definitions from JSON

- `LevelFlowManager` - Scene flow only (Title → Hero Select → Hub (interlude/shop) → Night → ... → Run End); applies `RunProgression` and switches scenes, always through `ScreenRouter.go_to(screen, kind, swap)`. The game scene reports level results via `finish_level(won)`. Owns `run_stats` (`RunStats`, passive: EventBus listeners only, never RNG or gameplay state) and handles the pause menu's Abandon Run / Quit
- `SettingsStore` (`src/systems/settings_store.gd`) - Player settings persisted to `user://settings.cfg` (volumes for the Master / Music / SFX buses of `default_bus_layout.tres`, fullscreen, skip_transitions, transition_speed); applies them safely (missing audio buses skipped, no window changes headless). Tests make their own instance with a temp `config_path`
- `ScreenRouter` (`src/ui/routing/`) - Every screen change: plays a `ScreenTransition.TransitionKind` on the 2D `ScreenTransitionOverlay` (CanvasLayer 100, never the 3D scene), swaps at the midpoint, skippable, emits `transition_started/midpoint/finished` and `screen_changed`. Screen ids: `title`, `hero_select`, `hub`, `night`, `run_end`. Also `create_backdrop(mood)` (`PaintedStreetBackdrop` unless a provider is registered with `register_backdrop_provider(factory)`, `src/ui/backdrops/`) and the `PauseGate` (Esc pause on `night`/`hub`; add a modal to `PauseGate.MODAL_GROUP` to keep Esc from pausing over it)

### Non-Autoload Systems (children of the level's `GameSession`)
- `StatusEffectSystem` - Buff/debuff lifecycle (apply, tick, remove)
- `AuraSystem` - Proximity-based status effects (see `docs/aura-system.md`)
- `DeckSystem` - Card draw, play, and deck management
- `SlotStatusSystem` - Slot-held statuses: a status marked on a placement slot for the Night is held on whatever stall stands there (placed later or Merged; never a relic). The Hustler's Bright Star / Dark Star spots; the view shows them through `BoardView.show_slot_marks` (see `docs/status-effect-system.md` "Slot-held statuses")
- Hero mechanics (`HeroMechanic`, `src/hero_mechanics/`) - A hero's own rule: `"mechanics": [{id, script, parameters}]` in the hero JSON, one script each (`res://` or a mod's `user://mods/<mod>/...`). `plan_night` runs in `RunProgression.prepare_level` on its own GameRng stream (`hero_mechanic/<id>`) and its plan is stored on `RunState.level_plan.mechanics`; `start_night` runs as a child of `GameSession` in `setup_level`. Core code never names a hero or mechanic (Hustler: `FengShuiMechanic`). See `docs/guide-creating-hero-mechanics.md`

### Run & Level Flow (headless, `src/game/`)
- `RunProgression` (static) - Run rules independent of scenes: `start_run(hero, run, seed)` seeds `GameRng` and resets run state, `prepare_level()` picks each level's guest group/boss (stored on `RunState.level_plan`), `build_guest_queue()`, `complete_level(won)` grants win tokens, resets cards and advances (`Outcome.NEXT_LEVEL / VICTORY / DEFEAT`)
- `GameSession` (Node, one per level) - Level setup (board, queue, systems, deck), card-play rules (PLAYER_ACTION only, one action at a time, DeckSystem's per-turn play limit counted by each play's cost `get_play_cost(card, target)`, target validation), stall/relic/spell play, deferred choices, and turn driving (`wait_for_player_action()`, `end_turn()`, `settle()`, `teardown()`). `get_legal_actions()` lists every valid play. Emits `level_ended(won)`
- `ChoiceProvider` - Resolves player choices from deferred effects (discover, summon_beast_choice). `UiChoiceProvider` shows the discover overlay (used by `game.gd`); `BotChoiceProvider` picks first / seeded-random / scripted options and records `history` (tests, simulator)
- `src/game/game.gd` - HUD, input and visuals only; forwards clicks to its `GameSession`
- Menu screens (`src/ui/screens/`: `start`, `hero_select`, `interlude` = the Dawn Hub, `run_end`) - Each builds on `ScreenRouter.create_backdrop(mood)` and `OverlayTheme` helpers. The Hub lays the shop on a `MerchantCloth` as Tall Hanafuda cards (`ShopPanel`/`ShopSlot`), continues via the Next Night gong (`continue_button`), opens the deck view (`HubDeckView`, which holds Remove Card) from the deck stack and the Guests view (`HubGuestView`: the 3D `GuestLineupView` from `src/ui/guest_lineup/`, the Night's bag grouped by guest from generic `GuestLineupEntry`s (guest, count, is_boss), click to zoom in with the `GuestInfoPanel`; the act's boss stands last only on its Night) from the top bar (set up with the Hub and warmed offscreen while the player shops: `GuestLineupStage.prewarm()` drives a `ShaderWarmup` (`src/ui/shader_warmup.gd`), which draws a hidden SubViewport scene a part per frame so first-use shader compiles never land on one frame), posts the boss's `KosatsuBoard` notice before its Night (`src/ui/boss_notice/`, rules in `BossNotice`; the Night HUD's boss badge follows the same rule), and has a `HeroStationSlot` (`src/ui/hub/`, hidden when the hero has none): hero stations are scenes rooted in `HeroStationBase`, plugged in with `HeroStationSlot.register_station(hero_id, scene)`, never by editing the Hub. The Hub and the Night HUD share the `TimeOfDayDial` (dusk → Midnight → dawn, `src/ui/components/`) and the corner gear (`SystemMenuButton` → `ScreenRouter.open_pause_menu()`). `run_end` is the one end screen (win / loss / abandoned mood from `LevelFlowManager.run_stats.outcome`)
- Dawn (`TurnSystem._bring_dawn`, see `docs/game-loop.md` "How a Night ends") - ends a Night early: every guest on the street drifts back, then the Night resolves as usual. `DawnCutoff` decides when: nothing is left to arrive and the end-of-turn state (`NightStateSnapshot`) repeats an earlier turn's (`NightLoopDetector`), or the hard cap of `MAX_TURNS_AFTER_MIDNIGHT` (40) turns after the turn Midnight struck (a `push_error`; core guests still queued then drift back too, at the normal Reputation loss). New per-turn state on a system (not an instance) must be added to `NightStateSnapshot`; a new condition that reads the turn number must implement `SkillCondition.get_turn_signature`
- Arrival rule ("summoning sickness", see `docs/game-loop.md` "Arrivals act from the next turn") - A guest can't act on the turn it arrives; passive effects (areas, auras, spells, being Encountered) still apply. `BoardSystem.spawn_guest` is the only place a guest is created and put on the street (every spawn path must call it; `test_arrival_rule.gd` enforces this) and sets `GuestInstance.arrived_this_turn`; `TurnSystem._settle_arrivals` clears it first thing each turn. Every guest-action phase (movement, stall entry, a Beast's movement and Encounters) gates on `GuestInstance.can_act()`, never the flag; a new action phase must too. Data: `guest_flag_check` `arrived_this_turn`
- One visit per Night (see `docs/game-loop.md` "Each guest enters each stall once") - Each guest enters each stall at most once per Night: `GuestInstance.entered_stalls` (stall instances, entry order) is recorded on every successful entry, served or not (refusals don't count), and checked first in `TurnSystem._try_enter_stall`, before the Fee step, so a visited stall is passed. A Merge keeps the stall visited; clones/summons start with none; another round (Hotpot) is the same visit. The guest hover's "Visited" row shows it
- Stocked stalls serve one guest at a time (see `docs/game-loop.md` "Stocked stalls serve one guest at a time") - In STALL_ENTRY each guest at a product stall fully resolves (entry check on the live Stock, Fee step, entry, serve, serve events, flush & sweep: `TurnSystem._resolve_entry_in_turn` / `_serve_stocked_entrant`; the serve itself is `ServeResolver`, `src/systems/serve_resolver.gd`) before the next guest's check, in `active_guests` order; Service and Crowd stalls still seat their entrants in one pass. A Stocked serve with 0 Stock and no Coins-instead-of-Stock payment serves nothing and charges nothing (legal, not an error)
- Imps (see `docs/guide-creating-imps.md`) - Card type `imp` (`data/imps/`, `ImpDefinition`): played onto one of your stalls with the turn's play, stays until the Night ends (card PLAYED, back next Night), no slot, kept by a Merge. Its rule is a stall status (granted skills) that only `ImpSystem` (child of `GameSession`) puts on or takes off; a stall holds `max_imps` (stall data, default 1) and a new Imp replaces the oldest (`EventBus.imp_removed`, cause `replaced`; the Night's end is silent). The view shows them through `BoardView.show_imps` (3D: `src/street3d/street_imp.gd`). Never check an Imp's id
- Reach (see `docs/game-loop.md` "Reach") - The shared passive `entry_reach` skill (added by the Fragrant enhancement; a status could grant it; never an id check): guests that many tiles along the path from a stall's entry tile, same lane only, can enter it; not an area (no Conch); a stall's reaches add up (`EntryReach.get_reach`, each skill `SkillInstance.get_copies()` times: a status-granted one per stack). `EntryReach.get_enterable_stalls` orders a guest's tries (own stall, then ahead before behind by `GuestInstance.facing`, nearest first); such guests resolve one at a time in STALL_ENTRY (`_resolve_entry_in_turn`), walk to the stall's tile (`GuestInstance.step_to`, no pass, no Moved) and only their own stall can be passed
- Entry wait (see `docs/game-loop.md` "Waiting at a full stall") - The shared passive `entry_wait` skill (granted by the Usher Imp's status, `{turns}` 2; never an id check; turns add up like reaches, `EntryWait.get_turns`): a guest whose try at the stall behind its own tile fails only for room (`EntryWait.lacks_only_room`, read without firing anything: Fee read plainly, refusals previewed by `TriggerSystem.get_skills_that_would_fire`) waits there instead of passing, held by the `waiting` status (time, 1 stack per turn, granting the generic `hold` skill: `GuestHold.is_held`, the movement phases skip it, so no on_pre_move/Lost, no Moved). Each waiting turn counts once at STALL_ENTRY (`TurnSystem._tick_entry_waits`); waiters resolve first (earliest wait, then arrival order); the final failed try (or a refusal/Fee once there is room) passes; `EntryWait.is_broken` releases without a pass (no wait on the stall, need gone, visited, moved off). A wait that ran out can't restart on that tile until the guest walks (`GuestInstance.entry_wait_spent_at`). Wait state lives on `GuestInstance.entry_wait_*`
- Passing a stall (see `docs/game-loop.md` "Passing a stall") - In STALL_ENTRY a guest that could try the stall behind its tile (`TurnSystem._may_enter_a_stall`) and doesn't get in, for any reason, passes it: `EventBus.guest_passed_stall` → `on_pass_stall` [guest, stall] (Service / Crowd passes after the seating, a Stocked pass at that guest's own entry check). Tiles walked over at speed 2+ are not passed. Skill conditions pick which passes count (Hungry Traveler: `stall_need_type` + `stall_restocking`, every pass, fed or not)
- `BoardView` (`src/ui/board_view.gd`, abstract) - The only way simulation code touches board visuals: semantic calls (instances, tiles, `GuestSlot`), never entities/pixels. Its status calls drop a hidden status (`"hidden": true`, Hopscotch) before any view; `HanafudaCardAdapter`'s status rows skip it too (see `docs/status-effect-system.md` "Hidden statuses") `BoardVisual` is the 2D implementation; `GameSession.setup_level(view)` wires it into BoardSystem/TurnSystem/TileOccupancyManager/StatusEffectSystem (null = headless)
- `Street3DView` (`src/ui/street_3d_view.gd`) - The live BoardView mounted in `scenes/game.tscn`: the 3D terraced street built from the shared kit in `src/street3d/` (layout, terraces, stalls, spirits, FX). `StreetModels` is the single fallback lookup for content without a model. `BoardVisual` (2D) stays for tests and tooling
- `CardHandDisplay` (`src/ui/card_hand_display.gd`) - The Tall Hanafuda hand, Deck and End Turn gong (shared widgets in `src/ui/hanafuda/`); `HanafudaCardAdapter` maps live `CardInstance`s to card specs and hover rows

```gdscript
RunProgression.start_run("tamer", "standard_run", 1234)
var session := GameSession.new()
session.choice_provider = BotChoiceProvider.new()
add_child(session)
session.setup_level()          # pass a BoardView (e.g. Street3DView) for interactive play
session.start_level()
await session.wait_for_player_action()
await session.play_card(card, Vector2i(1, 1))   # null target for untargeted spells
session.end_turn()
```

## Coding Conventions

### GDScript Style
- Use `snake_case` for variables, functions, files
- Use `PascalCase` for class names
- Use `SCREAMING_SNAKE_CASE` for constants
- Prefer typed variables: `var count: int = 0`
- Prefer typed arrays: `Array[String]` over `Array`

### Randomness & Determinism
- Never call global `randi()`/`randf()`/`randi_range()`, `Array.shuffle()` or `Array.pick_random()` in gameplay code. Use a `GameRng` domain stream: `GameRng.shuffle(GameRng.DECK, pile)`, `GameRng.chance(GameRng.EFFECTS, p)`, `GameRng.pick_random(...)`, `GameRng.pick_weighted(...)`. Domains: `RUN`, `LEVEL`, `DECK`, `SHOP`, `EFFECTS`, plus one per hero mechanic (`HeroMechanic.get_rng_domain()`)
- `GameRng.seed_run(seed)` (via `RunProgression.start_run`) reseeds every stream and resets `IdGenerator`, so instance ids (`guest_12`, `card_3`) are reproducible
- Don't rely on filesystem order: `ContentRegistry` loads files sorted by name; sort any other directory listing
- Bots/tests keep their own `RandomNumberGenerator` so they never consume game streams

### Definition Classes
- All definitions extend `BaseDefinition` (Resource)
- Implement `static func from_dict(data: Dictionary) -> BaseDefinition`
- Properties should have explicit types
- Use `@export` sparingly (definitions load from JSON, not editor)

### Instance Classes
- All instances extend `BaseInstance` (RefCounted) except `CardInstance`
- Instances hold mutable runtime state
- Reference immutable Definition classes
- Use `ModifierStack` for stat calculations

**Creating instances:**
```gdscript
var guest = GuestInstance.new(guest_def)
var stall = StallInstance.new(stall_def)
var card = CardInstance.new(card_def)
```

**Getting modified stats:**
```gdscript
guest.get_effective_money()  # Returns money with modifiers applied
stall.get_fulfillment()      # Returns Fulfillment with modifiers
guest.get_stat("speed", base_value)  # Generic stat calculation
```

**Instance classes:**
- `GuestInstance` - Runtime guest state (needs, money, position, service state)
- `StallInstance` - Runtime stall state (tier, stock, occupants, enhancement)
- `CardInstance` - Runtime card state (location, enhancement, temporary modifiers)
- `SkillInstance` - Per-entity skill state (counters, flags)
- `StatusEffectInstance` - Runtime buff/debuff (stacks, applied modifiers)

**Modifier system:**
- `StatModifier` - Single stat modification (ADD, MULTIPLY, SET, ADD_FINAL)
- `ModifierStack` - Manages modifiers and calculates final values

### Board System
The board is a terraced street of up to 3 lanes (`BoardDefinition.MAX_LANES`). Each lane is one line of `slots_per_lane` (6) placement slots fronting a walkway of the same length; guests walk one snake route: entry -> Lane 1 left to right -> Lane 2 right to left -> Lane 3 left to right -> exit. Each act opens its first `active_lanes` lanes (Act 1 = 1 lane: entry (0,0) -> walkway (1..6,0) -> exit (7,0), slots (1..6,1)). See the header of `src/board/board.gd` for the coordinate layout.
- `BoardDefinition` - The run's street (`board` in a run JSON: `slots_per_lane`, `lanes`)
- `Lane` - One lane: slot positions (left to right), the walkway tile in front of each, walking direction
- `Tile` - A path tile (entry, walkway or exit; pure spatial data)
- `Path` - Ordered sequence of tiles (spawn at index 0, exit at last index); `Board.paths[0]` is the route
- `Board` - Lanes, route and spatial queries

**Adjacency is same-lane left/right only**: slot i neighbours slots i - 1 and i + 1 of its own lane (edge slots have one neighbour). Never another lane, never diagonal, never the walkway tile in front. Guests enter only the stall behind their walkway tile (`get_slots_behind`).

**Areas of effect are a grid radius, across lanes**: "within N tiles" (every area effect and aura) is every board cell within Chebyshev distance N (`max(|dx|, |dy|) <= N`) of the source's own cell (a stall's/relic's slot, a guest's tile), clipped to the board. Radius 1 around a slot: the 3 walkway tiles in front, the 2 neighbouring slots and the 3 walkway tiles of the next lane behind. Stall rows are 2 apart, so radius 1 never reaches another lane's stalls. One rule, one place each: `AreaOfEffect` (`src/skills/area_of_effect.gd`: `get_source_cell`, `get_range` adds `get_range_bonus()`, the sum of every active `passive` skill's `area_range_bonus` effect, e.g. Conch's +1) and the shape in `Board.get_distance`/`is_in_range`/`get_positions_in_range`/`get_tiles_in_range`.

**Creating a board:**
```gdscript
var board = RunProgression.build_board(run)                    # the run's street, current act's lanes
var board = Board.create(BoardDefinition.create(3), 2)         # tests/tools: 3-lane street, 2 open
```

**Spatial queries:**
```gdscript
board.get_tile_at(Vector2i(1, 0))           # Path tile at position (null for slots)
board.get_valid_stall_positions()            # Every placement slot, lane by lane, left to right
board.can_place_at(pos)                      # Is pos a placement slot
board.get_adjacent_positions(pos)            # Left/right neighbours in the same lane
board.get_tile_in_front_of(slot_pos)         # Walkway tile guests enter this slot's stall from
board.get_slots_behind(tile_pos)             # Slot behind a walkway tile
board.get_distance(from_pos, to_pos)         # Grid radius (Chebyshev), across lanes; -1 off the board
board.is_in_range(from_pos, to_pos, range)   # Area check (auras, area effects)
board.get_positions_in_range(center, range)  # Board cells (slots + path tiles) within range
board.get_tiles_in_range(center, range_val)  # Path tiles within range, route order
```

**Path navigation:**
```gdscript
path.get_spawn_tile()                        # First tile (index 0)
path.get_exit_tile()                         # Last tile
path.get_tile_at_index(index)                # Tile at specific index
path.get_next_index(current, direction)      # Next index (1=forward, -1=reverse)
```

**The run deck changes only through `RunState.add_card` / `add_cards` / `remove_card`**, which emit `EventBus.deck_changed`; deck views (the Hub's deck icon) follow that signal, never a hand refresh. A card gained into the deck can fly into a deck icon with `CardFlightLayer.fly_card(card, from_global_rect, deck_stack)` (non-blocking; the stack counts it as it lands, with a bump).

**Enhancements** (`data/enhancements/`, see `docs/guide-creating-enhancements.md`): a card gets 1 per application (`CardInstance.get_enhancement_limit()`; the `enhancement_limit` stat is the hook to raise it); a stall is built with its card's enhancements (`StallInstance.new(def, enhancements)`) and a Merge adds the played card's before the upgrade (`BoardSystem._merge_stall`), so both sets stack and the max Stock includes them on every path. Which stalls one fits is data (`applicable_to`); never check an enhancement's id. Its text fills `{param}` tokens from its added skills (`EnhancementDefinition.get_description`, area ranges live: Lively's `{range}` follows Conch). A `Serve:` knows the need it fulfilled (`EventBus.guest_served(guest, stall, need_type)`, `"need_type": "context"`). `card_modifiers` are rules of playing the card, not stall stats (`CardInstance.get_card_stat`: the card's ModifierStack plus its enhancements'): `"<kind>_play_cost"` (kinds `place` / `merge` / `cast` / `attach`, default 1; Pop-up's placement is 0), read only through `GameSession.get_play_cost`, which `is_valid_target` / `get_legal_actions` / `play_card` include, so a free play stays legal once the play is spent; and `place_tier` (Flagship +1): `place_stall` builds the stall straight at `CardInstance.get_placement_tier()` (`stall_placed` only), while a Merge is always 1 Tier (see the guide's "Card rules").

**Relics are unique**: the player owns one of each. Any source that offers or grants cards filters through `RunState.can_gain_card(def)` (the shop does); relics act only while placed. Engine code still copes with duplicates (relics are keyed by slot, never by id).

### JSON Data Files
- Each type has a `_schema.json` for validation
- Use `id` as the unique identifier (matches filename without extension)
- Ids are the snake_case of the player-facing display name (`locales/en.csv`, e.g. Tea Master = `tea_master`). When renaming an entity, update its id, filename, localization keys, references, and docs all at once so internal ids match display names.
- Use `_key` suffix for localization keys: `display_name_key`, `description_key`

### Events
- Emit signals through `EventBus` singleton
- Keep EventBus as pure signal hub (no logic)
- Signal names use past tense: `guest_served`, `card_played`

## Common Patterns

### Loading a Definition
```gdscript
var guest_def = ContentRegistry.get_definition("guests", "hungry_traveler")
```

### Creating an Instance
```gdscript
var guest = GuestInstance.new(guest_def)
```

### Emitting Events
```gdscript
EventBus.guest_served.emit(guest, stall)
```

## Testing

`bash tools/verify.sh` runs every gate: import/load check, GUT tests, data validation, gdlint (`src test tools`) and a seeded simulation smoke + determinism check. See `docs/testing.md`.

`bash tools/verify_ui.sh` (Layer 4, kept out of `verify.sh`) boots the real renderer under `xvfb-run` (Mesa lavapipe software Vulkan), clicks through start → interlude shop → board/overlays → victory, then a second run to game over (`tools/ui_smoke/`). It fails on any Godot error, timeout or blank screenshot, and writes numbered PNGs + `manifest.json` to `artifacts/ui_screenshots/` (gitignored). `--repeat` checks that the screenshots are byte-identical across two runs (game-board captures currently differ: the 3D street animates on a live clock, see `docs/testing.md`).

Soak / balance runs: `GODOT_DISABLE_LEAK_CHECKS=1 godot --headless --path . -s tools/sim/run_sim.gd -- --seeds=1..100 --policy=all --determinism --out=/tmp/sim.json`

Run the project to see console output from ContentRegistry showing:
- Number of definitions loaded per type
- Any parsing errors or warnings

The debug scene (`src/debug/debug_scene.tscn`) also tests instance classes:
- Creates instances from definitions
- Tests modifier stacks and stat calculations
- Verifies instance state management

## File Naming
- Definition classes: `<type>_definition.gd` (e.g., `guest_definition.gd`)
- Instance classes: `<type>_instance.gd` (e.g., `guest_instance.gd`)
- JSON data: `<id>.json` (e.g., `hungry_traveler.json`)
- Schemas: `_schema.json` in each data subdirectory

## Documentation
- `docs/design-doc.md` is the ground truth for game design (its "Build status" section tracks what the code does today)
- `docs/art-direction.md` is the art direction (visual style, camera, terraced board layout, palette and lighting, spirit character system, UI layout rules)
- `docs/glossary.md` is the canonical player-facing terminology (Coins vs Jade, Fee vs Price, outcomes, locked terms); all UI, card and content text follows it
- `docs/content-catalog.md` is the living catalog of every entity in `data/`, built only (stats, skills, decision puzzle per entity, overlap/strict-dominance audit, verified text bugs); update it with any data change
- `docs/content-backlog.md` is the only list of unbuilt content (stalls, relics, spells, guests, bosses, Imps, enhancements, status and keyword ideas, Hub and shop perks), bucketed Slice 1 / Confirmed for later / In discussion / Ideas / Cut with dated decision notes. Log new ideas there (Ideas); when a card ships, move its row to the catalog. No other doc lists unbuilt cards
- `docs/archetypes-and-themes.md` is the living reference for hero loops and pillars (Tamer / Hustler / Monk), naming and category rules, motif families, rename proposals, open design calls and the legacy sweep history (its unbuilt cards are in `docs/content-backlog.md`)
- Use the context7 MCP to look up latest documentation or best practices when needed

## Behavior
- Call out things that don't make sense when requested
- Don't implement hacky fixes, proactively recommend refactors, restructuring, or renaming if there are better ways (but confirm first)
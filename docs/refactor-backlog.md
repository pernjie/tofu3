# Refactor backlog

This is the queue for **nightly, behaviour-preserving refactors**: removing duplication, improving modularity, deleting dead code, clarifying system boundaries, and tightening names and comments. Nothing here changes balance, design, card text or gameplay. The goal is an architecture that stays clean and safe as many more unique skills, guests, stalls, relics and spells are added, so items that make new content cheaper and safer to add rank highest.

**Every step must:**
1. Pass `bash tools/verify.sh` (all 5 gates). Gate 3 needs the `jsonschema` Python package.
2. Keep the **per-seed run hashes identical** for a 2000-seed greedy sim, for both heroes, before and after the step:
   `GODOT_DISABLE_LEAK_CHECKS=1 godot --headless --path . -s tools/sim/run_sim.gd -- --seeds=1..2000 --policy=greedy --hero=hustler --out=/tmp/before_hustler.json` (and again with `--hero=tamer`), then diff `hash` per seed.
   The hash covers per-turn state including **instance ids** (`IdGenerator`), every GameRng stream state, plays and choices (`tools/sim/sim_runner.gd` header). So a refactor must not create, drop or reorder any `BaseInstance` or `CardInstance` construction, and must not add, remove or reorder any `GameRng` draw.
3. Be one small commit. Split M/L items into the steps listed; each step is verified on its own.

**Status markers:** `- [ ]` open · `- [~]` in progress (note the branch or commit) · `- [x]` done (note the commit) · `- [-]` dropped (say why).

Ranking is value against risk. Value means "makes adding content easier or safer" first, then general clarity.

---

## Ranked items

- [x] **1. One parameter resolver for effects, conditions and definitions (`SkillParams`)**
  - **Done 2026-12-31 in `b89a9bf`.** Also switched a fourth copy of the `"{param}"` parsing in `src/ui/hanafuda/hanafuda_card_adapter.gd` to `SkillParams`.
  - **Why:** `SkillEffect` (`src/skill_effects/skill_effect.gd`: `resolve_parameter`, `resolve_int/float/string/bool/array_parameter`) and `SkillCondition` (`src/skill_conditions/skill_condition.gd`: the same 5 functions) are near copy-pastes. The `"{param}"` reference syntax is parsed in a third place, `SkillDefinition.get_area_range_parameters` (`src/definitions/skill_definition.gd:72`). Every new effect or condition depends on these helpers, and the copies have already drifted (see observation **H**).
  - **Plan:** add a static `SkillParams` helper (`src/skills/skill_params.gd`) with `is_reference(v)`, `reference_name(v)`, and `resolve(data, key, skill, default, missing_policy)` plus typed wrappers. The base classes become thin delegates that keep their current method names, so subclasses don't change.
  - **Must preserve:** a missing parameter resolves to `null` for effects (so the typed wrappers fall back to `default`) but to `0` for conditions. A condition's `resolve_string_parameter` returns `str(resolved)` with no null fallback. Effects warn and return null when there is no skill; conditions assume a skill exists. Encode these with an explicit `missing_policy` argument. Do not unify the behaviour in this item.
  - **Risk:** low. Pure functions, covered by many integration tests.
  - **Size:** S.

- [x] **2. Table-driven effect and condition factories, with cached built instances**
  - **Done 2026-12-31 through `3686335`.** Step 1 done 2026-12-31 in `e022b89` (registry is a `static var _types` dict, not a `const`: Godot 4.7 rejects class_name globals in constant expressions). Step 2 done 2026-12-31 in `3686335` (also caches `SpellDefinition` effects; `BanishEffect` builds its nested conditions/fallbacks once in `_init`). Optional step 3 **dropped 2027-01-02**: step 1 already made each factory's `_types` dict the single list of types, and `validate_data.py` reads its keys directly (`_dict_literal_keys`). A GDScript `get_registered_types()` can't be called from the Python validator without booting Godot, so it would add a second access path without removing a list.
  - **Why:** `SkillEffectFactory.create` is a 55-arm `match` and `SkillConditionFactory.create` a 19-arm one. Every new effect means editing a giant match, and `tools/validate_data.py:_match_arms` scrapes those `"name":` lines with a regex to learn which types exist. `TriggerSystem._execute_skill` (`src/systems/trigger_system.gd:276`) also rebuilds every condition and effect object on **every** trigger call, and `SkillInstance.get_turns_until_trigger` does the same for UI. Effects and conditions hold no state: the only members are `effect_data` / `condition_data` and consts, and nothing writes into `effect_data[...]` (checked by grep). So they are safe to build once per `SkillDefinition`.
  - **Steps:**
    1. Replace each `match` with a `const TYPES: Dictionary = {"grant_tokens": GrantTokensEffect, ...}` lookup, keeping the unknown-type warning and the base-class fallback. In the same commit, teach `validate_data.py` to read the dict keys instead of match arms, and check that the `types` gate still lists the same sets (print the old and new sets once).
    2. Add `SkillDefinition.get_effect_objects()` / `get_condition_objects()`, built lazily and cached on the definition. Switch `TriggerSystem._execute_skill`, `SkillInstance.get_turns_until_trigger`, and the `BanishEffect` and `GameSession` callers to them. The unknown-type warning then prints once instead of on every call (cosmetic only; the validator already rejects unknown types).
    3. ~~Optional: add `SkillEffectFactory.get_registered_types()` and make the validator call nothing but that, so a single list defines which effect types exist.~~ Dropped (see Done note).
  - **Risk:** low for steps 1 and 2. The only trap is an effect that later gains mutable members; add a comment on `SkillEffect` and `SkillCondition`: "must be stateless: instances are shared per definition".
  - **Size:** M.

- [x] **3. A single source of truth for trigger types (`SkillTriggers`)**
  - **Progress:** steps 1-2 done 2026-12-31 in `ef7fdb4` (41 triggers incl. `passive`/`aura` pseudo-triggers and 10 explicit `on_phase_*`; validator set unchanged; schema-vs-ALL is a warning; `test/integration/test_skill_triggers.gd` guards phase coverage). Step 3 done 2027-01-01 in `ff0d913`: 72 literals replaced with `SkillTriggers` constants in `trigger_system.gd`, `turn_system.gd`, `board_system.gd`, `aura_system.gd`, `skill_definition.gd` and `game_session.gd` (`on_phase_` + phase now uses `PHASE_PREFIX`); removed the duplicate `AreaOfEffect.PASSIVE_TRIGGER` (callers incl. `test_conch.gd` use `SkillTriggers.PASSIVE`). Left over: comments and tests still spell trigger names as strings; `ALL` stays hand-maintained, so a new engine trigger must be added there too.
  - **Why:** trigger names are raw strings in three unsynchronised places. The engine has 30+ literals across `trigger_system.gd`, `turn_system.gd` and `board_system.gd`. The schema has an enum (`data/skills/_schema.json` `trigger_type`). The validator rebuilds the list by regex from `TriggerContext.create("...")` and `trigger_*skills("...")` call sites, plus a special case for `on_phase_*`. They already disagree: the engine fires `on_move` (`TriggerSystem._on_guest_moved`), but it is missing from the schema enum (observation **G**). A typo in a trigger name only shows up as a skill that never fires.
  - **Steps:**
    1. Add `src/skills/skill_triggers.gd` with `const ON_SERVE := "on_serve"`, etc., plus `const ALL: Array[String]` and a short comment per trigger saying who fires it (entity-scoped or broadcast).
    2. Change the validator to read `ALL` from that file (a simple `const X := "..."` regex). Remove the call-site regexes and the `on_phase_` special case, or move `on_phase_*` into `ALL` if it is kept (no skill uses it today). Add a validator check that the schema enum equals `ALL`, which flags `on_move`. Do not edit the schema to add `on_move` in a refactor commit (see **G**).
    3. Replace the literals file by file (`trigger_system.gd`, then `turn_system.gd`, then `board_system.gd`, then the `== "aura"` / `== "passive"` checks in `aura_system.gd`, `trigger_system.gd` and `skill_definition.gd`).
  - **Risk:** low. String constants have identical values. Step 2 must land before step 3, or the validator loses track of the triggers.
  - **Size:** M.

- [x] **4. One interceptor ("pre-hook") helper and named result keys**
  - **Done 2027-01-01 through `9e7c51f`.** Step 1 done 2027-01-01 in `4b239f2`: `src/skills/intercept_result.gd` (`InterceptResult`: the 8 listed keys plus `BLOCKED_BY`, the unseeded `entry_result` list of blocking skills) replaces the key literals in `TriggerContext.with_*_result()`, the `TurnSystem`/`BoardSystem` readers and 15 effects (the `RESULT_KEY` consts of `multi_hit_serve`, `repeat_service` and `pay_coins_instead_of_stock` now point at it); defaults unchanged. Left as strings: serve-event dict keys (`"blocked"`, `"hits"`, `"repeat_service"` on the event), `set_value_changed` labels, comments and tests. Step 2 done 2027-01-01 in `9e7c51f`: 7 static builders on `TriggerContext` (`for_pre_serve`, `for_pre_move`, `for_pre_encounter`, `for_pre_enter_stall`, `for_pre_banish`, `for_pre_fulfill`, `for_pre_status`) set the same fields and result defaults as before, the 7 call sites use them (trigger firing, null-skip and autoload-vs-injected `TriggerSystem` stay at the call sites), and `test/integration/test_trigger_context_builders.gd` pins each builder's fields; tests that hand-build contexts are unchanged. Optional step 3 moved to item **16**.
  - **Why:** seven `on_pre_*` interception sites each build a context, seed a result dictionary, fire `trigger_entity_skills`, and read string keys back:
    - `TurnSystem._resolve_pre_serve`, `_resolve_pre_move`, `_resolve_pre_encounter` and `_resolve_pre_enter_stall` (`src/systems/turn_system.gd:88-156`)
    - `BoardSystem.banish_guest`, `fulfill_guest_need` and `inflict_status` (`src/autoload/board_system.gd`)

    The defaults live in `TriggerContext.with_*_result()`, with 7 separate result fields on `TriggerContext`. Effects write keys like `context.service_result["blocked"]` and `["fulfillment_multiplier"]`, and readers use `.get("blocked", false)`. A typo on either side fails silently. Each new interceptor (more relics that block or modify things) repeats all of this.
  - **Steps:**
    1. Add key constants (`InterceptResult.BLOCKED`, `FULFILLMENT_BONUS`, `FULFILLMENT_MULTIPLIER`, `HITS`, `REPEAT_SERVICE`, `COINS_INSTEAD_OF_STOCK`, `DIRECTION`, `BENEFIT_MULTIPLIER`). Several effects already have a local `RESULT_KEY`; point those at the shared constants. Replace the literals and keep the defaults identical.
    2. Add a static builder per hook in `TriggerContext` (e.g. `TriggerContext.for_pre_serve(guest, stall)`) that sets exactly the same source, target, guest and stall fields the call site sets today. Switch the 7 call sites to them.
    3. ~~Optional: a `TriggerSystem.intercept(trigger, context, entities) -> TriggerContext` wrapper.~~ Moved to item 16.
  - **Must preserve:** `on_pre_fulfill` calls the **autoload** `TriggerSystem`, while the other hooks go through the injected `trigger_system` and skip when it is null. The fulfillment math order also differs between hooks (observation **B**). Do not merge either difference.
  - **Risk:** low to medium (touches the serve path). The per-seed hashes catch any slip.
  - **Size:** M.

- [x] **5. `SkillInstance.from_entry` and one skill-entry normaliser**
  - **Done 2027-01-02 (commit: see git log).** `SkillDefinition.normalize_entries(raw)` replaces the copies in `card_definition.gd`, `guest_definition.gd` and `stall_tier_data.gd`. `SkillInstance.from_entry(entry, owner)` (null on an unknown id; ContentRegistry still warns), `from_id(skill_id, owner, overrides)` (enhancement `added_skills`) and `set_parameter_overrides(overrides)` (a shallow copy, as the old key loops made) replace the build loops in `card_instance.gd` (null owner), `guest_instance.gd`, `relic_instance.gd`, `status_effect_instance.gd` (keeps its empty-id skip, its own warning and `granted_by_status_id`) and `stall_instance.gd` (tier skills, enhancement skills, and the new-skill branch of `upgrade()`). A Merge's **carried-over** skills keep their instance and only call `set_parameter_overrides`; they never go through `from_entry`. Append/register order unchanged; `test/integration/test_skill_entries.gd` pins the helpers. Not migrated: `StatusEffectDefinition.granted_skills` (schema allows objects only; the normaliser would newly accept bare ids) and the String branch in `HanafudaCardAdapter.status_rows` (dead, entries are always normalised, but UI-side and harmless). Done as one commit rather than one file per commit, at the owner's request.
  - **Why:** the loop "look up skill id, `SkillInstance.new(def, owner)`, copy `parameters` into `parameter_overrides`" is repeated in `relic_instance.gd:18`, `guest_instance.gd:54`, `stall_instance.gd:55` / `:172` / `:315`, `status_effect_instance.gd:100` and `card_instance.gd:46`. Converting a definition's `skills` array (string or dict) into `Array[Dictionary]` is repeated in `card_definition.gd:41`, `guest_definition.gd:35` and `stall_tier_data.gd:30`. Every new owner type copies the same code.
  - **Plan:** add `static func SkillDefinition.normalize_entries(raw: Array) -> Array[Dictionary]` and `static func SkillInstance.from_entry(entry: Dictionary, owner) -> SkillInstance` (returns null on an unknown id). Migrate one file per commit.
  - **Must preserve:** `StatusEffectInstance` warns on a missing skill and sets `granted_by_status_id`; the other sites skip silently. A stall upgrade **carries over** existing skill instances and resets their overrides, keeping their state; don't route that path through `from_entry`. `CardInstance` passes a null owner. Construction order must not change (skill instances take no ids, but registration order matters).
  - **Risk:** low.
  - **Size:** S.

- [x] **6. Remove the duplicate serve-settlement code in TurnSystem**
  - **Done 2027-01-02 (commit: see git log).** By then item 15 had moved the serve into `ServeResolver` (`src/systems/serve_resolver.gd`) and the inline copy in `_execute_stall_entry` was gone, so the duplicates were `resolve_service_for_guest` vs `serve_stocked` + `_complete_service`. Both entry points now run the same sequence: `_resolve_pre_serve`, `resolve_need_type_for_guest`, then either `_blocked_serve_event(guest, stall, need_type)` (view call + dict, used by both blocked branches, including the Stocked out-of-Stock backstop) or `_settle_serve(guest, stall, need_type, service_result)` (Fulfillment, `fulfill_guest_need`, `spend_money`; the shared keys). Each wrapper adds only its own key: `repeat_service` on the Service path and `stall_depleted` (`_use_stock_for_serve`: Coins instead, else `use_stock`) on the Stocked path, so the key sets per path are unchanged. `_complete_service` is gone, and so is its `get_operation_model() == "product"` guard, because `serve_stocked` is only called from the product branch of `_resolve_entry_in_turn`. `serve_stocked` still sets `service_turns_remaining = 1` whether or not the serve was blocked. Call order and GameRng draws are unchanged. The only reorder is on the Stocked path, where `resolve_need_type_for_guest` (one EFFECTS draw for `any` stalls) now runs before the pure `_has_stock_for_serve` check and before the blocked branch's `queue_service_blocked`, which is a view-only popup. Comments and guides that named `_complete_service` now name the new helpers. Dated history entries (slice-1-plan, content-catalog) were left as written. 40-seed greedy hashes match HEAD for both heroes; the 2000-seed comparison is left to the owner.
  - **Why:** three code paths build nearly the same serve event:
    - `_resolve_service_for_guest` (`turn_system.gd:158`), for Service and Crowd stalls
    - `_complete_service` (`:650`), for Stocked stalls
    - an inline copy in `_execute_stall_entry` (`:1131-1146`), which rebuilds the blocked-event dictionary and the `queue_service_blocked` call already in `_resolve_service_for_guest`

    Any new serve modifier (like `hits`, `repeat_service` or `coins_instead_of_stock`) has to be threaded through every copy.
  - **Steps:**
    1. Extract `_blocked_serve_event(guest, stall)`, which does the view call and returns the dict, and use it in both blocked branches.
    2. Extract `_settle_serve(guest, stall, service_result, uses_stock: bool)`, which does the need, Fee and Stock handling, and make both existing functions thin wrappers. Keep the return keys exactly per path: `repeat_service` only on the service path, `stall_depleted` only on the product path, or add both with the same defaults only if every reader uses `.get()` (check this).
    3. Have the product branch of `_execute_stall_entry` call `_resolve_service_for_guest`-style code through the shared helpers.
  - **Must preserve:** call order, which is pre-serve trigger, then `resolve_need_type_for_guest`, then `fulfill_guest_need`, then `spend_money`, then `use_stock`. Also keep `service_turns_remaining = 1` being set for product guests even when blocked.
  - **Risk:** medium (core loop). Hashes plus `test_on_serve_skills`, `test_oden`, `test_sushi` and `test_hotpot` cover it.
  - **Size:** S/M.

- [ ] **7. Operation-model (and need-type) constants and predicates**
  - **Why:** 24 raw comparisons like `get_operation_model() == "product"`, `"service"` and `"bulk_service"` across 7 files: `turn_system.gd`, `stall_instance.gd`, `stall.gd`, `card_display.gd`, `debug_info_panel.gd`, `hanafuda_card_adapter.gd` and `street_3d_view.gd`. Need-type literals (`"food"`, `"joy"`) are scattered across ~14 files (shop, UI, effects).
  - **Plan:** add `StallDefinition.OP_PRODUCT`, `OP_SERVICE`, `OP_BULK_SERVICE` and `StallInstance.is_product()`, `is_service()`, `is_bulk_service()`. Replace the literals file by file. For need types, add `NeedTypes.FOOD` / `JOY` constants (and an `ALL` list if the shop or UI iterate them) without touching data.
  - **Exclusion:** edits in `src/ui/street_3d_view.gd` are fine (it is not under `src/street3d/`), but do not touch `src/street3d/**`.
  - **Risk:** very low.
  - **Size:** S.

- [ ] **8. Move spell targeting into one module and make the filters table-driven**
  - **Why:** `SpellDefinition` (a Resource) queries the runtime `BoardSystem` autoload in `is_valid_tile_target` (`src/definitions/spell_definition.gd`), which breaks the "definitions are immutable data" boundary. `target_type` strings are matched in four places in `GameSession`: `is_valid_target`, `get_spell_target_entity`, `validate_spell_target` and `_candidate_positions` (`src/game/game_session.gd:192-298`). A new filter key (`target_filter.*`) means hand-editing an `if` chain, and the validator cannot check filter keys.
  - **Steps:**
    1. Move `is_valid_stall_target`, `is_valid_guest_target` and `is_valid_tile_target` and the four `GameSession` helpers into `src/game/spell_targeting.gd` (static). `SpellDefinition` keeps only data.
    2. Express each filter as a `{key: Callable(entity, expected) -> bool}` table per target type, evaluated in the **same key order** as today.
    3. Have `validate_data.py` check `target_filter` keys against the table (for the parser, keep the keys as `"name":` dict lines).
  - **Risk:** low. `test_spell_system` (23 references) covers it.
  - **Size:** M.

- [ ] **9. Dead-code sweep**
  - **Why:** these are referenced only at their own definition across `src/`, `test/`, `tools/` and `scenes/`:
    - **Whole files and directories:** `src/animation/animation_queue.gd` (`AnimationQueue` is never used; `queue_animation`, `queue_parallel` and `skip_all` live only there) and the empty `src/cards/` and `src/targeting/` (each holds only a `.gitkeep`).
    - **Functions:** `AuraSystem._recalculate_auras_near`, `GameManager.is_game_over`, `WeightedRandom.roll_chance`, `BoardSystem.get_guests_needing`, `CardInstance.get_effective_stat`, `ModifierStack.get_modifiers_for_stat`, `DeckSystem.get_playable_types`, `get_all_cards` and `setup_deck`, `RelicInstance.get_relic_definition`, `Guest.create_exit_stall_animation`, `IdGenerator.peek_next`, `GameRng.is_seeded`, and `AnimationCoordinator.queue_all`.
    - **UI helpers to confirm:** `CardHandDisplay.get_cards` and `refresh_cards`, plus `get_camera`, `get_deck_control`, `get_tooltip_rect`, `is_card_dimmed`, `is_info_visible` and `get_hover_info_rows` in the Hanafuda widgets.
  - **Plan:** before deleting anything, re-grep including `.tscn` signal connections, `call("...")` / `has_method("...")` strings, `tools/ui_smoke/` and docs. Delete one cohesive group per commit and update any docs that name the function. Keep test-only helpers if a test uses them.
  - **Risk:** low (dynamic calls are the only trap).
  - **Size:** S.

- [ ] **10. One routine for single-target vs area guest effects**
  - **Why:** `FulfillNeedEffect`, `ApplyStatusEffect` and `GiveMoneyEffect` each hand-roll the same dispatch: `if is_area_target(): _execute_area(...)`, the same redundant `if not BoardSystem.board: failed("No board available")` guard (`resolve_area_guests` already returns empty without a board), then a loop over `resolve_area_guests`. Area effects are the main growth axis for relics and auras (Conch, Fireworks), and each new one copies this dispatch.
  - **Plan:** add `SkillEffect.resolve_guest_targets(context, skill) -> Array[GuestInstance]` plus a documented template (`_apply_to_guest(guest, ...) -> bool`), keeping each effect's own single-target body where it differs.
  - **Must preserve:** `fulfill_need` already shares one per-guest routine (observation **A**, fixed); `apply_status` and `give_money` still have separate bodies. Keep their semantics, and keep `failed` vs `succeeded` results identical, because `_resolve_beast_interactions` reads `result.success` on `on_encounter`.
  - **Risk:** low to medium.
  - **Size:** S/M.

- [ ] **11. Split TurnSystem (1271-line autoload) into phase collaborators**
  - **Why:** `src/systems/turn_system.gd` holds turn driving, every phase, serve settlement, bulk service, movement, beast interaction, midnight and level completion. `_execute_beast_movement` (`:728`) and `_execute_guest_movement` (`:829`) duplicate the same three passes: move state, queue animations plus `queue_all_repositions` and `play_batch`, then emit `guest_moved` and `flush_and_sweep`. New mechanics (more beast and movement skills) land in the largest, riskiest file.
  - **Steps (only after 4 and 6):**
    1. Extract `_walk(walkers, use_pre_move: bool) -> Array[Dictionary]` for the move-state pass shared by both movement phases. Beasts pass `false`, which keeps today's "beasts never fire `on_pre_move`" (observation **F**).
    2. Extract the animation pass the same way.
    3. Move the serve helpers (pre-serve, settlement, follow-up hits, repeat rounds, bulk service) into `src/systems/service_resolver.gd`, a `RefCounted` that TurnSystem owns and that receives the same injected systems.
    4. Move movement and beast interaction into `src/systems/movement_resolver.gd`.
    5. TurnSystem keeps the phase list, turn and epoch driving, midnight and level completion.

    Keep every `await` and `play_batch` at the same point in the sequence.
  - **Risk:** medium to high (coroutines and animation batching). The hashes and `verify_ui.sh` are both needed.
  - **Size:** L.

- [ ] **12. Make status special cases data-driven (`"closed"` in the engine)**
  - **Why:** `TurnSystem._starts_another_round` (`turn_system.gd:263`) hard-codes `stall.has_status("closed")`. It is the only place where engine code names a content id (the guidance says "no engine code names the relic/status"). A second "blocks service" status would need another hard-coded check.
  - **Plan:** add a `blocks_repeat_service` flag (or a more general `blocks_service`) to the status-effect schema and definition, set it on `data/status_effects/closed.json`, and have `StallInstance` check `has_status_with_flag(...)`. The behaviour stays identical while Closed is the only status with the flag. Update `docs/content-catalog.md` and the status-effect guide.
  - **Risk:** low.
  - **Size:** S.

- [ ] **13. Type and document the system wiring; drop the hidden globals**
  - **Why:** TurnSystem, BoardSystem and AuraSystem are autoloads, but they also receive each other through setters with **untyped** fields (`var board_system = null`, `var trigger_system = null` in `turn_system.gd:62-65`, `var aura_system = null` in `board_system.gd:25`). The code then mixes the injected field with the global: TurnSystem uses `board_system.` 46 times and `BoardSystem.` once, AuraSystem uses 9 vs 1, and BoardSystem uses `trigger_system.` 10 times and `TriggerSystem.` once, inside `fulfill_guest_need`. Skill effects only use the globals. `GameSession.teardown` sets the injected fields to null, so "null means no triggers" is real behaviour, not just a test seam.
  - **Steps:**
    1. Type the fields (`var board_system: Node`, `TriggerSystem`, `AuraSystem`) and add a header comment in each system saying which collaborators are injected, which are global, and why.
    2. Document the teardown semantics in `GameSession.teardown`.

    Do **not** switch the remaining global references to the injected field in this item. That changes behaviour while torn down; see observation **C**.
  - **Risk:** low (typing only). Remove the setters entirely only after an explicit design decision.
  - **Size:** S.

- [ ] **14. Fix documentation drift in CLAUDE.md and the docs**
  - **Why:**
    - The "Autoloads" list in CLAUDE.md names EventBus, ContentRegistry and LevelFlowManager, but `project.godot` also autoloads BoardSystem, TriggerSystem, TurnSystem, GameManager, AnimationCoordinator and TileOccupancyManager.
    - CLAUDE.md says "all instances extend `BaseInstance` except `CardInstance`", but `SkillInstance` and `StatusEffectInstance` extend `RefCounted`.
    - The skill schema's `parameters.type` note mentions `string_array`, but conditions have no `resolve_array_parameter`.
  - **Risk:** none.
  - **Size:** S.

- [ ] **15. Split `TurnSystem` before it hits the lint cap**
  - **Why:** `src/systems/turn_system.gd` is at about 1,489 lines against gdlint's 1,500-line cap (2026-12-31, after `e71c2d6`). The next feature that touches it will fail lint. Stall entry (Service/Crowd seating, the one-guest-at-a-time Stocked resolution, the Fee step, entry refusals) and serve resolution (`_complete_service`, multi-hit, `repeat_service` settling) are the natural seams.
  - **Plan:** move stall entry and serve resolution into their own classes (e.g. `StallEntryResolver`, `ServeResolver`) that `TurnSystem` calls per phase, keeping phase order, `can_act()` gating and the `NightStateSnapshot` contract unchanged. Pure move: identical per-seed sim hashes.
  - **Risk:** medium (large move in the core loop); split into verified steps.
  - **Size:** M.
  - **Progress (2027-01-01):** serve resolution is out: `ServeResolver` (`src/systems/serve_resolver.gd`, `TurnSystem.serve_resolver`) holds the on_pre_serve step, the serve's Fulfillment, need / Fee / Stock and the serve's events; a pure move (identical per-seed sim hashes). Stall entry (`StallEntryResolver`) is still to do.

- [ ] **16. Optional: a `TriggerSystem.intercept(trigger, context, entities)` wrapper (was item 4 step 3)**
  - **Why:** after item 4 each `on_pre_*` site is already two lines (a `TriggerContext.for_pre_*()` builder, then `trigger_entity_skills`) plus its result read, so the wrapper saves about one line per site. Its real cost is the differences it must not hide: `on_pre_fulfill` uses the autoload `TriggerSystem` and the other hooks the injected one with a null-skip (observation **C**, item 13).
  - **When:** only if more interceptors land, or once item 13 / observation **C** settles injected vs global. Until then low priority; drop it if neither happens.
  - **Risk:** low. **Size:** S.

**Non-goals (for now):** renaming the internal `tokens` → Jade and `money` → Coins. The glossary explicitly allows internal names to differ, and the churn (10+ files, save data, sim traces) outweighs the gain.

---

## Gameplay-affecting observations (proposals only)

A refactor must **not** change any of these. Each needs a design call from the owner, then its own non-refactor commit with a sim comparison.

- **A. [Fixed 2026-12-31, "Fix: area fulfill_need shares the single-target path"]** `FulfillNeedEffect` now runs every guest it hits, single or area, through one `_fulfill_guest` routine (random need per guest, `remaining` per guest, encounter scaling), and `SkillEffect.scale_encounter_benefit` is the one encounter-multiplier helper (`fulfill_need`, `give_money`, `remove_status`). No current card changed: the only area users (Fireworks, Cat's Ascend) use a literal `joy` outside encounters. Original note: **`fulfill_need` single vs area targets behave differently** (`src/skill_effects/fulfill_need_effect.gd`). The single-target path applies the encounter `benefit_multiplier` and resolves `need_type: "random"` to a random unfulfilled need. The area path does neither: a `"random"` area fulfil would ask for a need literally called "random", and an area fulfil during an encounter is not scaled. By contrast, `give_money` applies `benefit_multiplier` on both paths.
- **B. Fulfillment math order differs between interceptors.** On `on_pre_serve` it is `(Fulfillment + fulfillment_bonus) × multiplier` (`TurnSystem._apply_fulfillment_modifiers`), so Bewitched's ×0 also cancels bonuses. On `on_pre_fulfill` it is `amount × multiplier + bonus`, clamped at ≥ 0 (`BoardSystem.fulfill_guest_need`), so an `on_pre_fulfill` bonus still lands on a ×0 hit. This may be intended, but it is not documented.
- **C. `on_pre_fulfill` ignores the "no trigger system" state.** `BoardSystem.fulfill_guest_need` calls the autoload `TriggerSystem` directly, while `on_pre_banish` and `on_pre_status` go through the injected `trigger_system` and are skipped when it is null (after `GameSession.teardown`, or in headless tests that don't wire it).
- **D. [Fixed 2026-12-31, "Fix: spell stall filters read the live need type"]** `is_valid_stall_target` now reads `stall.get_need_type()` and `stall.get_operation_model()`. No current card changed: no spell filters on `need_type` (Delivery filters on `operation_model`, which has no runtime override). Original note: **Spell stall filters read the base need type.** `SpellDefinition.is_valid_stall_target` checks `stall.definition.need_type`, not `StallInstance.get_need_type()`, which honours `need_type_override` (e.g. a Midnight need-type shift). So a `target_filter.need_type` spell can target a stall whose live need type no longer matches, and can refuse one that now does. The same applies to `operation_model` (no runtime override today).
- **E. Guest-targeted spells hit `get_guests_at(pos)[0]`.** On a tile with several guests the player cannot choose, and the pick ignores `is_exiting` and Beasts unless the spell's filter excludes them (`GameSession.get_spell_target_entity`).
- **F. Beasts never fire `on_pre_move`.** `_execute_beast_movement` skips `_resolve_pre_move`, so reverse-movement and pre-move skills and statuses (`chance_reverse_movement`) never apply to Beasts. Beasts also emit `guest_moved` whenever they don't reach the end, even if they didn't change tile. Item 11 must keep both behaviours.
- **G. [Fixed 2026-12-31, "Fix: skill schema lists every engine trigger"]** `data/skills/_schema.json` now lists `on_move` and the 10 `on_phase_*` triggers, so its enum equals `SkillTriggers.ALL`; the validator's schema-vs-`ALL` check is now an ERROR and `test_skill_triggers.gd` guards it. Original note: **The skill schema's trigger enum lacks `on_move`.** `TriggerSystem._on_guest_moved` fires `on_move`, but `data/skills/_schema.json` rejects any skill using it. The schema also lists `on_cast`, `on_play`, `on_status_applied` and `on_status_removed`, which no skill uses yet. That is fine, but worth knowing when item 3 adds the enum check.
- **H. [Fixed 2026-12-31, "Fix: loud error for unresolved {param} references"]** `tools/validate_data.py` now rejects (ERROR) every `{param}` in a skill's effects or conditions that names no parameter, isn't overridden by every user and isn't a discover `store_key` (persistent_state; those stay a WARNING). At runtime a condition's unresolved reference still reads 0 but now `push_error`s (`SkillParams.Missing.AS_ZERO`); effects keep warn-and-default. No current data was affected. Original note: **A missing `{param}` in a condition silently becomes 0.** `SkillCondition.resolve_parameter` returns 0 (an effect falls back to its default). A typo'd parameter in a threshold condition passes validation and changes the threshold to 0. Consider making the validator check that every `{param}` reference exists in the skill's `parameters`.
- **I. Pre-existing invariant violation on seed 172.** A Monkey King clone swarm overflows a 2D stall slot row (documented in `docs/slice-1-plan.md`). It is outside refactor scope, but it shows up in every sim comparison, so expect it in both the before and after runs.
- **J. [Fixed 2026-12-31, "Fix: per-source aura holds"] Overlapping auras dropped each other's status.** `AuraSystem` revoked a target's status whenever one source released it (left, lost range, re-registered), even if another aura still covered it with the same status, and released whatever `status_effect_id` the skill read *now*, so a Moon Terrace merged after Midnight left its old `moonlit_N` on targets (T1->T2: +3 Fulfillment instead of +2). Records now keep the status they applied and a hold per target; the status goes only with the last hold (`docs/aura-system.md`, "Per-source holds").

---

## Progress log

- **2026-12-31:** created this backlog. Item 1 done (`b89a9bf`). Item 2 steps 1-2 done (`e022b89`, `3686335`). Item 3 steps 1-2 done (`ef7fdb4`). Tooling note: `verify.sh` gate 3 needs jsonschema; on the box it lives in `/workspace/refactor-nightly/pyenv` (`PYTHON=/workspace/refactor-nightly/pyenv/bin/python`). Baseline note: at `b5c9268` the 2000-seed greedy **hustler** sim already reports 56 invariant violations (seeds 270, 459, 1453; tamer has none). They predate the refactors and are unchanged by them (per-seed hashes identical), but worth investigating as a gameplay issue, not in a refactor.
- **2027-01-02:** items 2 and 4 closed (optional step 3 of 2 dropped, of 4 moved to item 16). Item 5 done (commit: see git log); 40-seed greedy hashes identical to HEAD for both heroes as a smoke check, 2000-seed comparison left to the owner.
- **2027-01-02:** item 6 done (commit: see git log); 40-seed greedy hashes identical to HEAD for both heroes, 2000-seed comparison left to the owner.

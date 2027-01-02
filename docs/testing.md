# Integration Testing

Integration tests verify skill effects by firing triggers through real systems and asserting on state changes. No mocks, no visual scene required.

## Why This Works

The architecture separates logic from visuals. All BoardSystem action methods mutate state first, then guard visual operations behind `if board_view:` (the `BoardView` contract; null when headless). TriggerSystem.trigger_skills() is synchronous. This means we can fire triggers, let effects execute through real systems, and check the resulting state — all without a scene tree or animation playback.

## Automated Verification (`tools/verify.sh`)

`tools/verify.sh` is the verification entry point. It runs five gates in sequence, **never stops early** (every gate runs even if an earlier one fails), prints a summary table, and exits non-zero if any gate fails. It can be run from any directory; it `cd`s to the repo root itself.

```bash
bash tools/verify.sh        # or ./tools/verify.sh
```

| Gate | Command | Fails when |
|------|---------|------------|
| 1 import | `godot --headless --path . --import`, then a load check that `load()`s every `.gd`/`.tscn`/`.tres` under `src/`, `test/`, `scenes/` and `tools/` | Either step exits non-zero/times out, or output contains `SCRIPT ERROR`, `Parse Error`, `Compile Error`, failed resource loads, etc. |
| 2 tests | `GODOT_DISABLE_LEAK_CHECKS=1 godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit` (reads `.gutconfig.json`, so all of `test/integration/` and `test/unit/`) | Exit code non-zero, any failing test, zero tests ran, or script errors. Reports tests / pass / fail / pending+risky counts. |
| 3 data | `python3 tools/validate_data.py` | The validator reports any ERROR (see below). |
| 4 lint | `gdlint src test tools` (not `addons/`), rules from `.gdlintrc` | gdlint reports any problem. Prints the problem count and the most common rule violations. |
| 5 sim | `tools/sim/run_sim.gd -- --seeds=1..5 --policy=all --determinism` (see [Seeded simulation](#seeded-simulation-toolssim)) | Any run logs an error, breaks an invariant, hangs, or produces a different run hash when replayed with the same seed. ~1s. |

The import step alone doesn't compile ordinary scripts. Only `class_name` scripts get scanned, so a syntax error elsewhere would pass. That's why gate 1 also runs a load check. Its helper GDScript is generated in the log directory and runs on the first frame, after autoloads are registered. Nothing is added to the project.

**Exit codes:** `0` if every gate passed, `1` if any gate failed. A missing tool (godot, gdlint, python3/jsonschema) marks its gate FAIL with a message rather than aborting the run.

**Logs:** every run writes one full log per gate to a fresh temp dir (`/tmp/tofu3-verify.XXXXXX/`): `1_import.log`, `2_tests.log`, `3_data.log`, `4_lint.log`, `5_sim.log` and the simulator's JSON report `5_sim.json`. The paths are printed under the summary table. Nothing is written inside the repo except Godot's own `.godot/` cache, which is gitignored.

**Environment overrides:**

| Variable | Default | Purpose |
|----------|---------|---------|
| `GODOT` | `godot` | Godot binary (e.g. the macOS app bundle path) |
| `GDLINT` | `gdlint` | gdlint binary |
| `PYTHON` | `python3` | Python interpreter used for gate 3 |
| `VERIFY_TIMEOUT` | `600` | Per-command timeout in seconds (needs `timeout` from coreutils; `0` disables) |
| `VERIFY_LOG_DIR` | new `mktemp -d` dir | Where gate logs are written |
| `VERIFY_SIM_SEEDS` | `1..5` | Seeds for gate 5 (`A..B` or `A,B,C`) |

```bash
# macOS, using the app bundle binary:
GODOT="/Users/pern/Downloads/Godot.app/Contents/MacOS/Godot" bash tools/verify.sh
```

### Prerequisites

- **Godot 4.7** (4.7.2-stable) on `PATH` as `godot`, or set `GODOT=...`. GUT 9.7.1 is vendored in `addons/gut/`; nothing to install.
- **gdtoolkit 4.x** for `gdlint` (`pip install "gdtoolkit==4.*"`).
- **Python 3** with **`jsonschema`** (`pip install jsonschema`).

### Data validation (`tools/validate_data.py`)

The validator checks every content file that `ContentRegistry` would load: `data/<type>/**/*.json`, skipping files that start with `_`. It mirrors the loaders in `src/`:

- **JSON**: every file parses and has an object root.
- **Schema**: each file is validated against `data/<type>/_schema.json`, which applies to nested dirs like `data/stalls/<hero>/<rarity>/` too. Every content type has a schema; a type with content but no schema would be reported as a NOTE. A `"$schema"` pointer to a missing file is a WARNING.
- **Ids**: each file has an `id`. Ids are unique per type and across stall/spell/relic card ids. An id that doesn't match its filename is a WARNING.
- **Assets**: every `res://` path (and relative asset-like path) exists on disk. A missing art/audio file (images, audio, fonts, or anything under `visual`, `particle_effect`, `sprite_sheet`, `icon_path`, `portrait_path`) is a WARNING, since WIP content uses placeholder art. Any other missing resource is an ERROR.
- **Cross-references**:
  - skill ids (guest/stall-tier/relic/spell skills, `granted_skills`, `added_skills`); hero `mechanics` ids are unique per hero (a mechanic checks its own `parameters`: `HeroMechanic.get_parameter_errors`, `test_hero_mechanics.gd`)
  - status effect ids (`apply_status`, `spawn_next_from_queue`, `modify_reputation.per_stack_of`, `has_status`, aura `status_effect_id`, spell `target_filter.has_status`)
  - guest ids (`summon_guest`, `add_to_beast_queue`, `discover`/`summon_beast_choice` pools, level `guest_groups`/`boss_guests`)
  - hero `starting_deck`/`exclusive_cards` card ids, card `hero_id`s, run act levels/bosses
  - `{param}` placeholders are resolved the same way `SkillInstance.get_parameter` does (default, then per-entity overrides). A placeholder that can only come from runtime `persistent_state` is a WARNING. Placeholders in spell effects can never resolve, because spells run with no SkillInstance, so they are ERRORs.
- **Types**: effect, condition, trigger and `on_turn_end_effects` types must be implemented in code. The known types are read from `src/` at run time: the `SkillEffectFactory` and `SkillConditionFactory` match arms, the `TriggerSystem`/`AuraSystem` dispatch sites and `TurnSystem.Phase`, and `StatusEffectSystem._tick_effect`. Non-empty `on_apply_effects`/`on_remove_effects` are WARNINGs, because no code executes them.

Severity: **ERROR** means genuinely broken (bad JSON, schema violation, missing non-art resource, missing data id, unknown type). **WARNING** means suspicious but possibly intentional. **NOTE** is informational (missing schemas, unreferenced skills). The exit code is `1` on any ERROR and `0` otherwise. Flags: `--warnings-as-errors`, `--no-notes`, `--color=auto|always|never`.

### Lint (`.gdlintrc`)

gdlint reads `.gdlintrc` at the repo root. It disables the style-only rules this codebase doesn't follow (`class-definitions-order`, `unused-argument`, `max-returns`, `no-elif-return`). It raises `max-line-length` to 120 (a tab counts as 1), `max-public-methods` to 50 and `max-file-lines` to 1500. Naming rules and the bug-catching rules stay on (`unused-variable`, `comparison-with-itself`, `duplicated-load`, `expression-not-assigned`, ...). `addons/` (vendored GUT) is excluded. Each rule's reason is in the file's comments.

## Determinism

Every gameplay random draw goes through `GameRng` (`src/utils/game_rng.gd`): one `RandomNumberGenerator` per domain, seeded from `(run seed, domain name)`.

| Domain | Used for |
|--------|----------|
| `GameRng.LEVEL` | Guest group / boss selection (`RunProgression.prepare_level`), spawn-order shuffle |
| `GameRng.DECK` | Draw pile shuffles |
| `GameRng.SHOP` | Offerings, rarity rolls, price offsets, pre-enhancement rolls |
| `GameRng.EFFECTS` | Chance effects, random targets/needs, discover/beast-choice option shuffles, `summon_from_queue` |

Domains are independent: rerolling the shop doesn't change the next deck shuffle. `GameRng.seed_run(seed)` reseeds every stream and resets `IdGenerator`, so instance ids (`guest_12`, `card_3`) come out the same on every run of a seed. `RunProgression.start_run(hero, run, seed)` calls it; with no seed, the streams are seeded from entropy and the seed is printed. `ContentRegistry` loads files in sorted order, so `get_all_of_type()`, and so the shop pools, has the same order on every filesystem. Bots keep their own `RandomNumberGenerator` and never draw from game streams.

Rules for new code: never call the global `randi()`/`randf()`/`randi_range()`, `Array.shuffle()` or `Array.pick_random()` in gameplay code, never iterate a directory without sorting it, and never put `get_instance_id()` or wall-clock time into game state. `TestHeadlessRuns.test_unrelated_global_rng_use_does_not_change_the_run` and gate 5 catch regressions.

Tests can now seed chance-based effects: call `GameRng.seed_run(n)` in `before_each` (the turn test base does).

## Headless sessions and choices

`GameSession` (`src/game/game_session.gd`) is the level controller that `game.gd` uses. Tests and the simulator use it directly, with no scene. It builds the run's current level, enforces the card-play rules and drives turns:

```gdscript
RunProgression.start_run("tamer", "standard_run", 4242)
var session := GameSession.new()
session.choice_provider = BotChoiceProvider.new()   # FIRST policy
add_child(session)
session.setup_level()                 # no BoardView: headless
session.start_level()
await session.wait_for_player_action()
for action in session.get_legal_actions():   # {card, target}
    ...
await session.play_card(card, pos)    # false if a rule blocks it
session.end_turn()
await session.settle()                # let in-flight turn coroutines finish
session.teardown()
```

Card-play rules live in `GameSession` only. A card can be played when it is PLAYER_ACTION, no other action is resolving, the card is in hand, the target is valid for the card type, and the turn has the plays that play uses (`GameSession.get_play_cost`: 1, or 0 for a kind of play a card stat frees, such as a Pop-up's placement; DeckSystem's per-turn play limit is 1 by default, raised by `grant_bonus_play`). `is_valid_target`, `get_targets` and `get_legal_actions` all include the play cost, so a free placement stays legal once the play is spent. A rejected play changes nothing and doesn't use up the turn's play.

Deferred choices (relic discover, `beast_call`) go through `session.choice_provider`. `BotChoiceProvider` has `Policy.FIRST` and `Policy.RANDOM` (with its own seed), plus `scripted_choices`: a queue of option ids picked when they are offered. It records every call in `history` (`kind`, `offered`, `chosen`, `scripted`). `test/helpers/session_test_base.gd` starts a seeded run, parks a session in the first PLAYER_ACTION, and has `give_card()`, `free_slot()` and `next_turn()` helpers.

`RunProgression` (`src/game/run_progression.gd`) has the between-level rules: win tokens (5, +1 if no reputation was lost), card resets and level advancement. `complete_level(won)` returns `NEXT_LEVEL`, `VICTORY` or `DEFEAT`, so a full multi-level run can play out with no scene switching.

## Seeded simulation (`tools/sim/`)

`tools/sim/run_sim.gd` plays full runs headlessly: interlude shop, then level, then shop, until victory or defeat. Each run uses a bot policy and checks the Layer 2 invariants (`test/helpers/invariant_checker.gd`) at every phase boundary. Only at boundaries: `turn_ended` is not one (TriggerSystem runs `on_turn_end` skills inside that emit, e.g. Fireworks fulfilling guests, and TurnSystem sweeps their Ascends right after), so the turn end is checked on entering TURN_END and on entering the next turn (or by `check_final`).

```bash
GODOT_DISABLE_LEAK_CHECKS=1 godot --headless --path . -s tools/sim/run_sim.gd -- \
    --seeds=1..100 --policy=all --determinism --out=/tmp/sim.json
```

| Option | Default | Meaning |
|--------|---------|---------|
| `--seeds=A..B` / `--seeds=A,B,C` | `1..10` | Seeds to run |
| `--policy=greedy\|random_legal\|all` | `greedy` | Bot policy |
| `--hero=ID`, `--run=ID` | `tamer`, `standard_run` | Hero and run definition |
| `--max-turns=N` | `60` | Turns per level before the driver flags a hang |
| `--determinism` | off | Run every seed twice and compare run hashes |
| `--out=FILE` | stdout | Where to write the JSON report |
| `--trace-dir=DIR` | none | Write each run's trace, which is the hash input, to `DIR/<policy>_<seed>.txt` (plus `_repeat.txt` when hashes differ) |
| `--verbose` | off | Keep the game's `print()` output (muted by default) |

Exit code `0` means every run was clean: no engine/script errors, no invariant violations, no hangs, and identical hashes if `--determinism` was set. `1` means at least one problem, `2` means bad arguments. The last stdout line is a `SIM_SUMMARY ok=... | <policy>: runs= win_rate= ...` digest.

`run_sim.gd` is a thin `SceneTree` entry. It waits one frame and then loads `sim_cli.gd`, because scripts passed with `-s` are compiled before autoloads are registered and can't reference `GameManager`, `BoardSystem`, etc.

**Policies** (`tools/sim/bot_policy.gd`):
- `greedy` plays the highest-scoring legal card whenever it can. Upgrades score highest, then new stalls (weighted by adjacent path tiles, demand for the stall's need, and closeness to spawn), then relics, then spells. In the shop it buys the best affordable cards by rarity minus price, and buys enhancements for the first eligible card. It takes the first option on every choice.
- `random_legal` plays a uniformly random legal card (ending the turn 20% of the time), takes random shop actions (buy, enhance, reroll, remove, stop) and makes random choices.

**Report** (JSON): `ok`, `seeds`, `seed_min`/`seed_max`, `determinism_checked`, `elapsed_sec`, and per policy:
`runs`, `victories`, `defeats`, `run_errors`, `win_rate`, `levels` (per level: `played`, `won`, `win_rate`, `avg_turns`, and `groups`: `played`, `won`, `win_rate` per planned guest group id, for per-group balance checks; not part of the run hash), `avg_levels_won`, `avg_turns`, `avg_cards_played`, `avg_final_tokens`, `avg_final_reputation`, `errors`, `warnings`, `invariant_violations`, `hangs`, `nondeterministic_seeds`, `failed_seeds` (with the first issues), and `per_seed` (`seed`, `outcome`, `levels_won`, `turns`, `level_turns`, `final_tokens`, `final_reputation`, `cards_played`, `choices`, `shop_actions`, `errors`, `invariant_violations`, `hash`, `deterministic`).

**Run hash**: SHA-256 over a trace with one line per event:
- a state snapshot at every PLAYER_ACTION: turn, tokens and reputation; every guest's instance id, path index, money, needs and statuses; stalls with tier, stock and occupants; relics with persistent state; the hand with card instance ids; draw pile size; queues
- every play, choice and shop offer or action
- every level result, with the `GameRng` stream states

If two runs of a seed hash differently, rerun with `--trace-dir` and diff the two trace files. The first differing line shows where the runs split.

**Errors**: the simulator installs a Godot `Logger` (`tools/sim/error_counter.gd`, an API added in Godot 4.5), so `push_error()` and GDScript runtime errors are counted even when the game carries on. Two engine backstops report this way on purpose: a Night that reaches the hard turn cap (`DawnCutoff.MAX_TURNS_AFTER_MIDNIGHT`, 40 turns past Midnight: Dawn ends it, see [game-loop.md](game-loop.md#how-a-night-ends)) and a trigger chain that hits `TriggerSystem.MAX_TRIGGER_DEPTH` (10). The driver's own `--max-turns` (60) sits above the cap, so a capped Night shows up as an error, not a hang.

**Invariants in full runs**: the strict economy checks (`strict_reputation`, `strict_tokens`, `strict_guest_money`) are off, because real content grants tokens, changes reputation and moves money. All structural and bookkeeping invariants apply.

**Where it runs**:
- `verify.sh` gate 5 runs seeds 1–5 for both policies, each twice.
- `test/integration/test_run_progression.gd` (`TestHeadlessRuns`) covers fixed-seed multi-level runs, hash equality, seed divergence and global-RNG isolation through `tools/sim/sim_runner.gd`.
- A 100-seed soak of both policies with `--determinism` takes about 22s.

## Rendered UI smoke test (`tools/verify_ui.sh`, Layer 4)

`tools/verify_ui.sh` boots the real game with the Forward+ renderer (not `--headless`) under `xvfb-run` with Mesa's software Vulkan (lavapipe: `apt install mesa-vulkan-drivers`, no GPU needed), drives the actual scenes with real input and saves numbered PNG screenshots. It is **not** part of `tools/verify.sh`, which stays fast and headless. A run takes about 5.5 minutes (the 3D street under llvmpipe; the defeat run is about 150s of it, roughly 4–7s per skipped-animation End Turn), plus about 2s for `godot --import`.

```bash
bash tools/verify_ui.sh                        # -> artifacts/ui_screenshots/ (gitignored)
bash tools/verify_ui.sh --repeat               # run twice, require byte-identical screenshots (see note below)
bash tools/verify_ui.sh --out=/tmp/shots --seed=3
```

| Option | Env | Default | Meaning |
|--------|-----|---------|---------|
| `--out=DIR` | `VERIFY_UI_OUT` | `artifacts/ui_screenshots` | Screenshot dir. The runner writes `manifest.json` and a `.gdignore` there (inside the project) and deletes its own old `NN_*.png` / `FAILED_*.png` files |
| `--seed=N` | `VERIFY_UI_SEED` | `3` | Run seed. It must draw `beast_call` within ~8 turns |
| `--repeat` | `VERIFY_UI_REPEAT=1` | off | Second run into the log dir; fails if any PNG differs |
| | `VERIFY_UI_TIMEOUT` | `600` | Overall timeout per run in seconds (the runner exits 1; `timeout` kills it 60s later as a backstop). A clean run takes about 330s under llvmpipe, so 600 leaves margin |
| | `VERIFY_UI_LOG_DIR` | new `mktemp -d` | Logs: `import.log`, `ui_smoke_first.log`, `ui_smoke_repeat.log` |
| | `GODOT` | `/usr/local/bin/godot`, else `godot` | Godot binary |

**Prerequisites**: `xvfb-run` (`apt install xvfb`) and Mesa (`libgl1-mesa-dri`). Without `xvfb-run` it uses an existing `$DISPLAY`.

**Scenario** (`tools/ui_smoke/ui_smoke.gd`). Every click and key goes through `Viewport.push_input`, so it hits `_input`, the GUI and `_gui_input` like a real mouse or keyboard event. The run seed comes from `LevelFlowManager.default_run_seed`, so Hero Select's Begin button itself starts the seeded run.

| # | Screenshot | How it gets there |
|---|------------|-------------------|
| 01 | `start_screen` | `change_scene_to_file(start_screen.tscn)` |
| 02–03 | `hero_select_default`, `hero_select_tamer` | Click Start; checks Hero Select lists the heroes in data order (`hustler`, `tamer`) with the first selected, then clicks the Tamer (checks the details panel follows). Begin starts a seeded `tamer` run (the beast choice step needs its starting `beast_call`) |
| 04–13 | `interlude_shop_day1`, `interlude_gong_hover`, `interlude_deck_view`, `interlude_deck_remove_card`, `interlude_guest_lineup`, `interlude_guest_lineup_zoom`, `interlude_kosatsu_boss_info`, `hub_pause_menu`, `hub_abandon_confirm`, `interlude_after_purchase` | The Dawn Hub. Hover the Next Night gong (its "Next Night" tag), click the deck-stack icon (checks the deck view shows one Tall Hanafuda card per deck card), Remove Card (choosing mode), Cancel, Close; Guests (checks the 3D lineup's entries and strips match the Night's bag grouped by guest, ×N badges included), click a guest (checks it zooms in and the info panel names it), Right (the next guest), Esc (zooms out, the view stays open, no pause menu), Esc (the view closes, no pause menu); click the kōsatsu notice (checks it is posted before the boss's Night with the boss's wording, and opens the boss's info panel), ×; click the corner gear (checks the pause menu opens), Abandon Run (checks the confirmation opens), Esc (the question closes, the menu stays), Esc; then click the first affordable card on the merchant's cloth |
| 14–17 | `game_initial_board`, `game_boss_tooltip`, `night_pause_menu`, `night_abandon_confirm` | Click the gong; checks the End gong is in its calm playable state and the Top HUD shows the live Reputation, Jade and Arriving numbers and the time-of-day dial (night number, Dusk, caption; hovers the Reputation charm and the dial for their tooltips, then the Boss pill: same boss check as the Hub), then the same gear / Abandon Run / Esc check as the Hub |
| 18–19 | `game_card_hover_tooltip`, `game_tier_preview_overlay` | Hover a stall card (checks the keyword stack starts with Product Stall / Service Stall; captured without parking the mouse); right-click it, Esc |
| 20–21 | `game_placement_mode`, `game_after_stall_played` | Click a stall card, then a valid slot. Before placing, it clicks a hand card that overlaps a valid slot (if any) and checks nothing is placed. After placing, checks the End gong is lit (nothing left to play) |
| 22 | `game_after_end_turn` | Click the End gong |
| 23–24 | `game_drag_to_place`, `game_after_drag_place` | Drag a stall card onto an empty slot (button held; checks the drag target under the card), capture, release |
| 25–26 | `game_spirits_walking`, `game_spirits_served` | Click-place a product stall when one is playable, then End Turn until `EventBus.guest_served` fires (capturing the street mid-turn once) |
| 27–28 | `game_beast_choice_overlay`, `game_after_beast_summoned` | Click `beast_call`, then a path tile; the real `UiChoiceProvider` overlay appears; click the first beast |
| 29 | `game_guest_queue_overlay` | Tab opens it; clicking the Top HUD's Arriving badge closes it |
| 30–33 | `game_debug_console`, `interlude_shop_day2`, `interlude_boss_night_lineup`, `run_end_win` | Backtick, type `win`, Enter: the debug console's win command on every level, with a real strike of the Hub's Next Night gong after each, until the Run End screen (checks it is the winning mood). On the boss Night's Hub it checks the kōsatsu is gone and opens Guests (checks the lineup ends with the act's boss), then closes it. Then click Title |
| 34 | `run_end_loss` | Click Start again, check Hero Select's default, Begin with it (a `hustler` run, same seed), press `\` (skip animations), then click End Turn / the Next Night gong without playing cards until reputation runs out (Night 2, about 24 End Turns); checks the Run End is the lost mood. Then click Title |

**Fails when**: a step times out (30s per screen/transition, `--step-timeout=` on the runner), a click target is missing, hidden or disabled, a screenshot fails to save or read back, a screenshot is blank (luma stddev < 2 or < 16 colours over a sampled grid), any visible Label/Button shows a raw localization key (`SOME_KEY`), the in-process `Logger` (`tools/sim/error_counter.gd`) records an engine/script error, or the wrapper finds an `ERROR:` / `SCRIPT ERROR:` line in the log. On failure the runner saves `FAILED_<step>.png` and logs the control under the mouse.

**Known exit noise**: Godot prints `N ObjectDB instances were leaked at exit` (4.5: `ObjectDB instances leaked at exit`) and `N resources still in use at exit` at shutdown, in the headless sim too. The cause is the `BaseInstance.skill_instances` <-> `SkillInstance.owner` reference cycle. The wrapper reports these as `shutdown_leak_lines` and doesn't count them as errors.

**Output**: per run, the step table with timings, `exit`, `time`, `screenshots`, `godot_errors`, `warnings` (the llvmpipe V-Sync warning is ignored), the `UI_SMOKE_SUMMARY` line and the screenshot paths. `manifest.json` has the seed, renderer/adapter, steps, `screens_covered`/`screens_missing` and per-screenshot size, luma stddev and colour count. The mouse is parked in a corner and tweens get 0.6s to settle before each capture. Screens without the 3D street are deterministic for a seed: before each menu capture (Title, Hero Select, Hub, Run End) the smoke freezes their animation clocks (backdrop lantern flicker, the Hub gong's breathing, the Run End fireworks). Game-board captures are not byte-identical across runs: the street animates on a live clock (sky, lantern flicker, idle spirits). So `--repeat` fails on those until captures freeze the clock (`Street3DView.render_at(t)` exists for that).

Run the runner directly (needs a display):

```bash
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method forward_plus \
    -s tools/ui_smoke/run_ui_smoke.gd -- --out=/tmp/shots --seed=3 --timeout=600 --step-timeout=30
```

## Running Tests

### Headless (Linux / CI)

With `godot` (4.7) on `PATH`:

```bash
# First-time setup / after adding class_name scripts (imports GUT class names):
godot --headless --path . --import

# Run all tests (uses .gutconfig.json):
GODOT_DISABLE_LEAK_CHECKS=1 godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit

# Run a single test file:
GODOT_DISABLE_LEAK_CHECKS=1 godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit \
    -gtest=res://test/integration/test_on_serve_skills.gd

# Data validation and lint on their own:
python3 tools/validate_data.py
gdlint src test
```

`GODOT_DISABLE_LEAK_CHECKS=1` cuts the leak-report noise at exit. `-gexit` makes sure the process exits when the run finishes.

### macOS

Godot is not on PATH — use the full path to the binary inside the app bundle:

```bash
GODOT="/Users/pern/Downloads/Godot.app/Contents/MacOS/Godot"

# First-time setup (imports GUT class names):
"$GODOT" --headless --import --path "$PWD"

# Run all tests:
"$GODOT" -d -s --path "$PWD" addons/gut/gut_cmdln.gd

# Run a single test file:
"$GODOT" -d -s --path "$PWD" addons/gut/gut_cmdln.gd -gtest=res://test/integration/test_on_serve_skills.gd

# Run multiple test files:
"$GODOT" -d -s --path "$PWD" addons/gut/gut_cmdln.gd -gtest=res://test/integration/test_on_serve_skills.gd,res://test/integration/test_on_midnight_skills.gd
```

The `-gtest` flag accepts `res://` paths (Godot resource paths, not filesystem paths). Separate multiple files with commas.

## Directory Structure

```
test/
  helpers/
    test_base.gd                    # Base class — setup/teardown + helpers
    turn_test_base.gd               # Drives TurnSystem through full turns/levels
    invariant_checker.gd            # Phase-boundary invariants (also used by tools/sim)
    session_test_base.gd            # Seeded run + GameSession parked in PLAYER_ACTION
    test_plain_guest.gd             # Test-only guest with no ability (F3 J3, 5 Coins) for mechanics tests
  integration/
    test_game_rng.gd                # GameRng streams, deterministic ids, content order
    test_game_session.gd            # Card-play rules, ChoiceProvider, turn driving
    test_run_progression.gd         # Run flow rules + seeded multi-level runs / run hashes
    test_turn_invariants.gd         # Layer 2 full-turn/level invariants
    test_on_spawn_skills.gd         # on_spawn triggers
    test_noble_and_taster.gd        # Full turns: Noble skips Free stalls, Taster Fulfillment-1 entry
    test_on_serve_skills.gd         # on_serve, on_pre_serve triggers (Playful Child's hidden Hopscotch skip)
    test_pilgrim_first_serve.gd     # Pilgrim: new stalls serve it with +1 Fulfillment
    test_on_ascend_skills.gd        # on_ascend triggers
    test_on_enter_stall_skills.gd   # on_enter_stall triggers
    test_on_pass_stall_skills.gd    # on_pass_stall triggers (Hungry Traveler's +1 Food need)
    test_on_encounter_skills.gd     # on_encounter, on_interact triggers
    test_on_need_fulfilled_skills.gd # on_need_fulfilled triggers
    test_on_restock_skills.gd       # on_restock triggers (relic skills)
    test_status_effects.gd          # Status application, stacking, granted skills
    test_charge_statuses.gd         # Trigger-consumed charges (Wet, Lost, Bewitched, Spooked, Numb)
    test_time_status_decay.gd       # Time-status decay + fresh-application grace (test-only status)
    test_skill_conditions.gd        # Condition evaluation in isolation
```

Tests are grouped by **trigger type**, which maps directly to how skills fire. Within each file, **inner classes** group tests for individual guests/skills.

## Organisation Principles

### Group by trigger, not by entity

A guest's skill fires on a specific trigger. The peddler's `restock_on_deplete` fires `on_serve` — so that test goes in `test_on_serve_skills.gd`, not a hypothetical `test_peddler.gd`.

This keeps related tests together. All `on_serve` skills (from guests, stalls, status-granted skills) live in one file. When debugging a trigger pipeline, you look in one place.

### One inner class per skill (or per entity when closely related)

```gdscript
# test/integration/test_on_serve_skills.gd
extends "res://test/helpers/test_base.gd"

class TestPeddlerRestock:
    extends "res://test/helpers/test_base.gd"

    func test_restocks_when_stall_depleted():
        # ...

    func test_does_not_restock_when_stall_has_stock():
        # ...

class TestZenGardenDebuffBonus:
    extends "res://test/helpers/test_base.gd"

    func test_bonus_fulfillment_when_guest_has_debuff():
        # ...
```

Each inner class extends the base so it gets its own `before_each`/`after_each` isolation. The outer file also extends the base (GUT requirement for file-level structure).

### Name tests after the behaviour, not the method

```gdscript
# Good
func test_restocks_when_stall_depleted():
func test_does_not_restock_when_stall_has_stock():
func test_charms_adjacent_guests_on_ascend():

# Bad
func test_restock_on_deplete():
func test_dancer_ascend_bewitch():
```

### Test both the positive and negative case

Every conditional skill needs at least two tests: one where the condition passes and one where it doesn't. This catches both false-negative and false-positive execution.

## Base Class API

All tests extend `res://test/helpers/test_base.gd`, which provides:

### Lifecycle

`before_each()` resets all state between tests:

| System | Reset Method | What It Clears |
|--------|-------------|----------------|
| AnimationCoordinator | `skip_animations = true`, `clear_batch()` | Prevents animation queueing from blocking |
| BoardSystem | `clear_level()`, `relics.clear()` | active_guests, stalls, guest_queue, beast_queue, board |
| TriggerSystem | `clear_all()` | Skill registry, trigger depth, deferred requests |
| GameManager | Direct assignment | tokens = 100, reputation = 10 |
| StatusEffectSystem | Fresh instance each test | Clean status state, wired to TriggerSystem and BoardSystem |

`after_each()` disconnects non-autoload systems from BoardSystem and explicitly frees the StatusEffectSystem node (using `free()`, not `queue_free()`, to avoid orphan accumulation in GUT's test runner).

### Default Board

The real Act 1 street: one lane of 6 placement slots (`Board.create(BoardDefinition.create(1), 1)`). The route is entry `(0,0)` -> walkway `(1,0)`..`(6,0)` -> exit `(7,0)`; slot `(x,1)` sits behind walkway tile `(x,0)`, and guests there enter its stall. Slots are adjacent to their left/right neighbours only (`(1,1)` and `(6,1)` have one neighbour). Adjacency stays in the lane, but areas and auras ("within N tiles") are the grid radius around the source's own cell and cross lanes: on a multi-lane board a stall's or relic's radius 1 also covers the 3 walkway tiles of the next lane behind it. For multi-lane scenarios assign `BoardSystem.board = Board.create(BoardDefinition.create(2), 2)` (see `test/integration/test_board.gd`, `test_area_of_effect.gd`, `test_fireworks.gd`).

```
slots           (1,1) (2,1) (3,1) (4,1) (5,1) (6,1)
route   (0,0) — (1,0) — (2,0) — (3,0) — (4,0) — (5,0) — (6,0) — (7,0)
        entry                                                   exit
```

### Instance Helpers

```gdscript
# Create instances from real JSON definitions
var guest = create_guest("elder")        # -> GuestInstance
var stall = create_stall("barley_tea")   # -> StallInstance
var relic = create_relic("gourd")          # -> RelicInstance

# Place on board and register skills with TriggerSystem
register_guest(guest, Vector2i(1, 0))     # path tile
register_stall(stall, Vector2i(2, 1))     # placement slot behind walkway tile (2,0)
register_relic(relic, Vector2i(1, 1))     # placement slot behind walkway tile (1,0)
```

`register_guest` sets `current_tile` and derives `path_index` from the board layout. `register_stall` sets `board_position` and adds to `BoardSystem.stalls`. `register_relic` creates a standalone `Tile` for position tracking (relics go on placement slots, not path tiles).

### Trigger Helpers

```gdscript
# fire() — triggers ALL registered skills for a trigger type (global triggers)
var results = fire("on_restock", TriggerContext.create("on_restock") \
    .with_stall(stall).with_source(stall))

# fire_for() — triggers only skills owned by the specified entities
# Use this for entity-specific triggers to match production behaviour
var results = fire_for("on_spawn", TriggerContext.create("on_spawn") \
    .with_guest(guest).with_source(guest), [guest])
```

In production, most triggers use `trigger_entity_skills()` (entity-filtered), not `trigger_skills()` (global). Use `fire_for()` to match this behaviour. Use `fire()` only for truly global triggers like `on_restock` (where relic skills have `global: true`) or `on_turn_start`/`on_level_start`.

## Writing Tests by Entity Type

### Guest skills

Guests are the most common entity with skills. The pattern is always: create the guest, register it, set up any required context (other guests, stalls, status effects), fire the trigger, assert on state.

```gdscript
func test_slow_service_applies_modifier_on_spawn():
    var guest = create_guest("elder")
    register_guest(guest, Vector2i(1, 0))

    fire_for("on_spawn", TriggerContext.create("on_spawn") \
        .with_guest(guest).with_source(guest), [guest])

    var multiplier = guest.get_stat("service_duration_multiplier", 1)
    assert_gt(multiplier, 1, "Old man should have increased service duration")
```

**Key considerations:**
- Guest needs are in `guest.current_needs` (dict of need_type -> remaining amount)
- Use `guest.get_stat(stat_name, base_value)` to check modifier effects
- For AoE effects, place multiple guests at known positions and check adjacency
- Beasts use the same `GuestInstance` class but have `interact` needs and reverse movement

### Stall skills

Stalls have tier-based skills — the skill list changes when the stall upgrades. Tier 1 is the default.

```gdscript
func test_zen_garden_debuff_bonus_bonus():
    var guest = create_guest("hungry_traveler")
    var stall = create_stall("zen_garden")
    register_guest(guest, Vector2i(2, 0))
    register_stall(stall, Vector2i(2, 1))

    # Apply a debuff so the condition passes
    BoardSystem.inflict_status(guest, "bewitched", 1)

    var context = TriggerContext.create("on_pre_serve") \
        .with_guest(guest).with_stall(stall).with_source(stall) \
        .with_target(guest).with_service_result()
    fire_for("on_pre_serve", context, [guest, stall])

    assert_gt(context.service_result["fulfillment_bonus"], 0,
        "Restorative yoga should add fulfillment bonus for debuffed guest")
```

**Key considerations:**
- Stalls have two operation models: `product` (stock-based, like barley_tea) and `service` (capacity-based, like stone_stacking)
- Use `stall.current_stock` for product stalls, `stall.current_occupants` for service stalls
- `stall.get_service_duration()` returns the tier-specific duration
- To test upgraded stall skills, call `BoardSystem.upgrade_stall(stall)` before registering skills

### Relic skills

Relics persist across levels and fire on placement or level-wide triggers. The `create_relic` and `register_relic` helpers are provided by the base class.

```gdscript
func test_doubles_first_restock():
    var gourd = create_relic("gourd")
    register_relic(gourd, Vector2i(1, 1))
    var stall = create_stall("barley_tea")
    register_stall(stall, Vector2i(2, 1))
    var tier_data = stall.get_current_tier_data()
    var restock_amount = tier_data.restock_amount
    stall.current_stock = restock_amount

    # on_restock is global, so fire() works
    fire("on_restock", TriggerContext.create("on_restock") \
        .with_stall(stall).with_source(stall))

    assert_eq(stall.current_stock, restock_amount * 2,
        "Gourd should double the first restock")
```

**Key considerations:**
- Relics use `on_place` triggers (fired once on placement) and passive triggers (like `on_restock`)
- Relic skills often have `global: true` — they fire regardless of which entity triggered the event. Use `fire()` for these.
- `register_relic` creates a standalone `Tile` (not from the board) since relics sit on placement slots, not path tiles
- Test relic effects by setting up the relic, then triggering the event from another entity
- Relics can have skill state (e.g. `gourd_double_restock` tracks `restock_count`) — access via `relic.skill_instances[0].get_state(key)`
- Card-draw relics (Magic Brush's `draw_cards`) need cards in `deck_system.draw_pile` (test_base's DeckSystem starts empty). `deck_system.start_turn()` + `fire("on_turn_start", ...)` mirrors TurnSystem's turn start (draw, then the once-per-turn reset)

### Status effect granted skills

Status effects can grant temporary skills. The full chain: apply status -> skill gets registered -> trigger fires -> effect executes.

```gdscript
func test_bewitched_registers_block_fulfillment_skill():
    var guest = create_guest("hungry_traveler")
    register_guest(guest, Vector2i(2, 0))

    BoardSystem.inflict_status(guest, "bewitched", 8)

    var status = guest.get_status("bewitched")
    assert_not_null(status, "Guest should have bewitched status")
    # Verify the granted skill exists on the guest
    var has_block_skill = false
    for skill in guest.skill_instances:
        if skill.definition.id == "bewitched_block_fulfillment":
            has_block_skill = true
            break
    assert_true(has_block_skill,
        "Bewitched should grant bewitched_block_fulfillment skill")
```

**Key considerations:**
- `BoardSystem.inflict_status()` applies the status AND emits `status_applied`, which triggers StatusEffectSystem to grant skills and register them with TriggerSystem
- Use `guest.get_status(status_id)` to check status presence and `.stacks` for stack count
- Use `guest.has_status(status_id)` for simple boolean checks

## Trigger Type Reference

Each trigger requires specific context fields. Use the wrong fields and conditions/effects won't find their data.

### on_spawn
Fires when a guest appears on the board. Entity-filtered to the spawned guest.
```gdscript
fire_for("on_spawn", TriggerContext.create("on_spawn") \
    .with_guest(guest).with_source(guest), [guest])
```

### on_serve / on_pre_serve
`on_pre_serve` fires before service (for interception — blocking, modifying fulfillment). `on_serve` fires after service completes. Both use entity-filtered triggers with `[guest, stall]`.
```gdscript
# Pre-serve (interception)
var context = TriggerContext.create("on_pre_serve") \
    .with_guest(guest).with_stall(stall).with_source(stall) \
    .with_target(guest).with_service_result()
fire_for("on_pre_serve", context, [guest, stall])

# Post-serve
fire_for("on_serve", TriggerContext.create("on_serve") \
    .with_guest(guest).with_stall(stall).with_source(stall) \
    .with_target(guest), [guest, stall])
```
Check `context.service_result["blocked"]`, `context.service_result["fulfillment_multiplier"]`, and `context.service_result["fulfillment_bonus"]` after pre-serve triggers.

### on_ascend
Fires when a guest ascends (exits satisfied). AoE effects typically use this. Entity-filtered.
```gdscript
fire_for("on_ascend", TriggerContext.create("on_ascend") \
    .with_guest(guest).with_source(guest), [guest])
```

### on_enter_stall
Fires when a guest enters a stall for service. Entity-filtered to both guest and stall.
```gdscript
fire_for("on_enter_stall", TriggerContext.create("on_enter_stall") \
    .with_guest(guest).with_stall(stall).with_source(guest), [guest, stall])
```

### on_need_fulfilled
Fires when a specific need is fulfilled. Entity-filtered to the guest (and source if it's a BaseInstance). The `amount` field is the fulfillment amount — conditions like `amount_check` compare against it.
```gdscript
fire_for("on_need_fulfilled", TriggerContext.create("on_need_fulfilled") \
    .with_guest(guest).with_need_type("food").with_amount(2) \
    .with_source(stall), [guest, stall])
```

### on_encounter / on_interact
Two-phase beast interaction. `on_encounter` fires first (beast's skills only — e.g. `encounter_fulfill_need`, `encounter_banish`). If any effect succeeds, `on_interact` fires (both beast and guest skills — e.g. `apply_status_on_interact`, `steal_money`). Hanzaki's `encounter_banish` always succeeds on a guest that isn't already leaving (Banish, or the 1 Wet fallback even when Samurai blocks it), so it always spends 1 Encounter.

To check that an Encounter is spent (the beast's `interact` need drops), call `TurnSystem._resolve_beast_interactions(beast)` after `TurnSystem.set_board_system(BoardSystem)` and `TurnSystem.set_trigger_system(TriggerSystem)` (reset both to null in `after_each`); see `TestBeastEncounterSpending` in `test_on_encounter_skills.gd`.
```gdscript
# on_encounter — only the beast's skills fire
fire_for("on_encounter", TriggerContext.create("on_encounter") \
    .with_guest(target).with_source(beast).with_target(target), [beast])

# on_interact — both beast and guest skills fire
fire_for("on_interact", TriggerContext.create("on_interact") \
    .with_guest(target).with_source(beast).with_target(target), [beast, target])
```
Context convention: `guest` = the regular guest being interacted with, `source` = the beast, `target` = the regular guest.

### on_pre_fulfill
Fires before need fulfillment resolves inside `BoardSystem.fulfill_guest_need()`. Entity-filtered to the guest (and source if provided). Universal — fires for all fulfillment regardless of source (stalls, spells, skills).
```gdscript
var context = TriggerContext.create("on_pre_fulfill") \
    .with_guest(guest).with_need_type("food").with_amount(2) \
    .with_target(guest).with_fulfillment_result()
# Optionally: context.with_source(stall)
fire_for("on_pre_fulfill", context, [guest])
```
Check `context.fulfillment_result["blocked"]`, `context.fulfillment_result["fulfillment_multiplier"]`, and `context.fulfillment_result["fulfillment_bonus"]` after pre-fulfill triggers.

### on_place
Fires when a stall or relic is placed. Entity-filtered to the placed entity.
```gdscript
# Stall
fire_for("on_place", TriggerContext.create("on_place") \
    .with_stall(stall).with_tile(tile).with_source(stall), [stall])

# Relic
fire_for("on_place", TriggerContext.create("on_place") \
    .with_tile(relic.tile).with_source(relic), [relic])
```

### on_restock
Fires when a stall is restocked. Entity-filtered to the stall, but relic skills with `global: true` also fire.
```gdscript
# Use fire() since global relic skills need to fire too
fire("on_restock", TriggerContext.create("on_restock") \
    .with_stall(stall).with_source(stall))
```

### on_turn_start / on_turn_end
Fires at turn boundaries. Amount is the turn number. Global (not entity-filtered).
```gdscript
fire("on_turn_start", TriggerContext.create("on_turn_start") \
    .with_amount(turn_number))
```
Periodic skills (`every_n_turns`) read `TurnSystem.current_turn`, not the context amount, so set it before firing and restore it in `after_each()` (see `test_fireworks.gd`):
```gdscript
TurnSystem.current_turn = 3
fire("on_turn_end", TriggerContext.create("on_turn_end").with_amount(3))
```

### on_level_start
Fires at the beginning of a level. No entity context. Global.
```gdscript
fire("on_level_start", TriggerContext.create("on_level_start"))
```

## Asserting on State

### Stat modifiers
```gdscript
# Check a modified stat (base_value is what it would be without modifiers)
var speed = guest.get_stat("movement_speed", guest.definition.base_stats.movement_speed)
assert_eq(speed, 2, "Guest should have modified speed")
```

### Guest needs
```gdscript
# Check remaining needs
assert_eq(guest.current_needs["food"], 0, "Food should be fulfilled")
assert_eq(guest.current_needs.get("joy", 0), 1, "Joy should be partially fulfilled")
```

### Stall stock
```gdscript
assert_eq(stall.current_stock, 3, "Stall should be fully stocked")
assert_gt(stall.current_stock, 0, "Stall should have been restocked")
```

### Status effects
```gdscript
assert_true(guest.has_status("bewitched"), "Guest should be bewitched")
assert_eq(guest.get_status("bewitched").stacks, 5, "Should have 5 stacks")
```

### Board state
```gdscript
assert_eq(BoardSystem.active_guests.size(), 3, "Should have 3 guests on board")
assert_eq(GameManager.tokens, 105, "Should have earned 5 tokens")
```

### Service result (pre-serve interception)
```gdscript
assert_true(context.service_result["blocked"], "Service should be blocked")
assert_eq(context.service_result["fulfillment_bonus"], 2, "Should add bonus")
```

### Fulfillment result (pre-fulfill interception)
```gdscript
assert_true(context.fulfillment_result["blocked"], "Fulfillment should be blocked")
assert_eq(context.fulfillment_result["fulfillment_bonus"], -1, "Should reduce by 1")
assert_eq(context.fulfillment_result["fulfillment_multiplier"], 1.0, "Multiplier unchanged")
```

### Guest flags
```gdscript
assert_true(guest.force_ascend, "Guest should be forced to ascend")
assert_true(guest.is_banished, "Guest should be banished")
assert_true(guest.is_exiting, "Guest should be marked as exiting")
```

### Skill state
```gdscript
var skill = relic.skill_instances[0]
assert_eq(skill.get_state("restock_count", -1), 1, "Should track restock count")
```

## What Tests Don't Cover

- **Visual regression**: GUT tests skip animations entirely. `tools/verify_ui.sh` renders the real screens and checks they aren't blank or showing raw keys, but it doesn't diff them against golden images.
- **UI interactions**: GUT doesn't cover them. Card-play rules and choices go through `GameSession` and `BotChoiceProvider`. `tools/verify_ui.sh` clicks through one fixed path (see [Rendered UI smoke test](#rendered-ui-smoke-test-toolsverify_uish-layer-4)), but it doesn't touch drag-and-drop, the remove-card/enhancement popups or the relic discover overlay.

Full turns and levels (`turn_test_base.gd`, `session_test_base.gd`) and full runs (`tools/sim`) run headlessly: GUT tests are coroutines inside the scene tree, so `await play_batch()` works. Chance-based effects can be tested deterministically by seeding `GameRng`. Deferred effects (`discover`, `summon_beast_choice`) can be tested by giving the session a `BotChoiceProvider`.

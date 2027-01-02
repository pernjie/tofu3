# Opening level (Night 1)

A design reference for the run's first Night: what it should teach, what it does today, and the starter guests' abilities. **Pern Jie's decisions are ground truth.** Each item is marked:
- **Decided:** Pern Jie's call
- **Proposed:** a suggestion awaiting a call
- **Open:** listed in [Open decisions](#open-decisions)

Player-facing words follow [docs/glossary.md](glossary.md). Entity stats live in [docs/content-catalog.md](content-catalog.md); hero pools and starter decks in [docs/archetypes-and-themes.md](archetypes-and-themes.md).

**Contents**
1. [Goal](#goal)
2. [Current state (verified)](#current-state-verified)
3. [Starter guest abilities (Decided)](#starter-guest-abilities-decided)
4. [Night 1 package (Decided)](#night-1-package-decided)
5. [Rejected ideas](#rejected-ideas)
6. [Hero redesign (from scratch)](#hero-redesign-from-scratch)
7. [Open decisions](#open-decisions)
8. [Changelog](#changelog)

---

## Goal

Night 1 should offer interesting decisions, the way Slay the Spire's first act does: basic enemies with distinct mechanics, a varying draw order, and different starter cards per hero.

Rules for each starter guest:
- It is a small puzzle with more than one solution.
- Its text is short, uses no new keyword and doesn't break the normal rules.
- It makes flavor sense.
- It teaches one mechanic.

---

## Current state (verified)

Checked against `data/` and the code on 2027-01-01 (the Hustler's deck rechecked 2027-01-02, with the Usher), after the data part of the [Night 1 package](#night-1-package-decided) landed. Of the [Starter guest abilities](#starter-guest-abilities-decided), all three are built (2027-01-01): the Hungry Traveler's (`pass_restocking_food_need`), the Playful Child's (`served_skip_next_tile`, the hidden Hopscotch status) and the Pilgrim's (`served_new_stall_bonus`).

### Run flow

Hero Select → the Hub (the first shop) → Night 1 (`level_flow_manager.gd`: `start_new_run` opens the Hub, its Next Night gong opens the Night). The Hub's Guests view already shows Night 1's group (`RunProgression.get_guest_preview`). It shows which guests come and how many, but not their order.

### Heroes (`data/heroes/`)

| Hero | Jade · Reputation | Opening hand | Starter deck |
|---|---|---|---|
| Hustler (`hustler`, Hero Select #1, default) | 10 · 10 | 3 | Barley Tea ×3, Stone Stacking ×3, Usher ×1 (7 cards; this row listed 6 cards until 2027-01-02, missing the Imp) |
| Tamer (`tamer`, #2) | 8 · 10 | 3 | Barley Tea ×3, Stone Stacking ×3, Roof Raising ×1, Beast Call ×1 (8 cards) |

### Hand and plays (`src/systems/deck_system.gd`, `src/systems/turn_system.gd`)

- The opening hand of 3 is drawn at Night setup. Turn 1's turn start draws 1 more, so there are 4 cards in hand before the first play.
- Draw 1 per turn; 1 card play per turn. The hand holds at most 10 cards, and the deck never reshuffles.
- The deck is shuffled each Night (the `DECK` stream), so the draw order varies.
- Turn order: turn start (Restock cooldowns tick, draw), service, movement, stall entry, guest spawn, then the player's action. So the player sees each new arrival before playing a card. The arrival can't act until the next turn.

### Starter stalls (`data/stalls/neutral/common/`)

| Stall | Type | Need | Fee | Fulfillment | Tier 1 / 2 / 3 |
|---|---|---|---|---|---|
| Barley Tea (`barley_tea`) | Stocked | Food | Free | 1 / 2 / 3 per visit | Fulfillment 1 / 2 / 3; Stock 2 and Restocks 3 turns after it runs out at every tier (was Fulfillment 1, Stock 2 / 3 / 4, Restock 2) |
| Stone Stacking (`stone_stacking`) | Service | Joy | Free | 2 | 1 seat (Cap 1); serving takes 3 / 2 / 1 turns |

Merge: placing a stall card onto the same stall raises its tier (`game_session.gd`). Upgrading a Stocked stall also refills its Stock to the new tier's amount and clears any Restock countdown (`StallInstance.upgrade`).

### Starter spells (`data/spells/`)

- **Roof Raising** (`roof_raising`): "Upgrade the target stall." Common, neutral, in the Tamer's starter deck.
- **Beast Call** (`beast_call`): choose 1 of 3 beasts (Baku, Nine-Tailed Fox, Hanzaki, Tanuki, Akashita, Qilin) and Summon it on a path tile. Rare, Tamer-only.

### The street (`data/runs/standard_run.json`)

Act 1 (Nights 1-4, then the boss Night 5) opens one lane: entry, 6 walkway tiles, exit, with 6 placement slots. One guest Arrives from the queue per turn (`TurnSystem._execute_guest_spawn`).

### Night 1 guests (`data/levels/level_1.json`, `data/guests/`)

| Guest | Needs | Coins | Speed |
|---|---|---|---|
| Hungry Traveler (`hungry_traveler`) | Food 3 | 3 | 1 |
| Playful Child (`playful_child`) | Joy 3 | 3 | 1 |
| Pilgrim (`pilgrim`) | Food 3, Joy 3 (was Food 2, Joy 2) | 5 | 1 |

One group is picked by weight from the `LEVEL` stream, and its guests arrive in shuffled order (`RunProgression.prepare_level`, `build_guest_queue`). Night 1 has no boss.

| Group (`id`) | Weight | Guests |
|---|---|---|
| `hungry_crowd` | 3 | Hungry Traveler ×4, Playful Child ×2 (was ×5 / ×1) |
| `playful_crowd` | 3 | Playful Child ×4, Hungry Traveler ×2 (was ×5 / ×1) |
| `mixed` | 3 | Playful Child ×2, Hungry Traveler ×2, Pilgrim ×1 |
| `wanderers` | 2 | Pilgrim ×3, Hungry Traveler ×1, Playful Child ×1 (was Pilgrim ×5) |

### Winning (`src/game/run_progression.gd`)

Winning a Night gives +5 Jade (`LEVEL_COMPLETION_TOKENS`), plus 1 more if no Reputation was lost that Night (`FLAWLESS_BONUS_TOKENS`).

### Playtest observation

With the old numbers, all tier-1 stalls were usually optimal on Night 1: a Merge used up a card without adding a stop. The [Night 1 balance study](night1-balance-study.md) confirmed it (a Merge was never strictly better in any of the 4 groups) and led to the [Night 1 package](#night-1-package-decided).

---

## Starter guest abilities (Decided)

**Decided (Pern Jie, 2026-12-31 and 2027-01-01). All three are built (2027-01-01).** These are intrinsic guest skills (the Child's skill applies a status, Hopscotch, that does the skip). The card shows no ability name.

### Hungry Traveler (Food)

**Decided (Pern Jie, 2026-12-31; wording and rulings 2027-01-01). Built 2027-01-01.** "When this passes a Restocking Food stall, +1 Food need." (was "Passes an empty Food stall: +1 Food need. Once."; "Restocking" capitalized 2027-01-01 to match the locked term Restock)

- **Teaches:** Stock and Restock timing.
- **Solutions:** more Teas; upgrading Tea for Stock; spacing Teas so their Restocks line up.
- **Rulings (Pern Jie, 2027-01-01):**
  1. **Every pass counts, no once-limit** (Pern Jie, 2027-01-01, replacing the first ruling of the same day, "once per Traveler, shown by a Hangry mark"): Pern Jie doesn't want a hidden rule, and the card text says nothing about once. Each time a Traveler passes a restocking Food stall it gets +1 Food need: a second restocking stall further on, or the same stall again on a later turn (the Traveler stood still or walked back), each add another +1.
  2. **Fed or not** (Pern Jie, 2027-01-01, replacing "only while it still needs Food"; reason: simpler text). A Traveler whose Food need is met gets +1 Food need again (Food 4/4 becomes 4/5): it is hungry again, so it stays on the street instead of Ascending. A Traveler fed in full with no other need Ascends at the sweep right after its serve, so this shows only on one that still has another need to meet.
  3. **"Restocking"**: a Stocked stall serving Food, at 0 Stock and waiting for its Restock. A full Service stall, an unaffordable stall, a stall skipped for another reason and a stall with Stock don't count.
  4. **"Passes"**: the stall behind the tile the Traveler is on, which it doesn't get into.
- **Exact definition (built):** in STALL_ENTRY the Traveler could try the stall behind its walkway tile (it is on the street, not seated, not Encountered this turn and able to act) and doesn't get in; that is a pass (`EventBus.guest_passed_stall`, trigger `on_pass_stall`, see [docs/game-loop.md](game-loop.md#passing-a-stall)). It counts if the stall serves Food and is restocking (`StallInstance.is_restocking()`: Stocked, 0 Stock, Restock countdown running). It then gets +1 Food need (the need itself grows: 0/3 becomes 0/4), every time. The check runs at the Traveler's own entry check, so a Tea the guests ahead drained in the same phase counts. The +1 pops up over the guest (`BoardView.queue_need_changed`, shown by every `modify_need` effect, on the live 3D street and the 2D board: "+1 Food need") and the new total shows in its hover rows.
- **Edge cases (built):**
  - **Speed 2+ / skipped tiles:** only the tile where the Traveler ends its move counts. It never stands in front of the stalls on tiles it walks over, so it had no chance to enter them whatever their Stock.
  - **Walking backwards (Lost) or not moving:** it passes the stall on the tile it is on again, and that pass counts again (+1 each turn the stall is still restocking).
  - **Never stopping at a tile, leaving the board:** nothing; the entry and exit tiles have no stall.
  - **A stall that Restocks this turn:** Restocks happen at TURN_START, so the stall has Stock by STALL_ENTRY and the Traveler enters it. A stall that runs out during STALL_ENTRY counts for every guest checked after it ran out.
  - **A stall that serves 0** (the planned bad feng-shui spot) still spends Stock, so once emptied it counts like any other. Nothing blocks this.
  - **Both empty and unaffordable:** counts. The Stock is checked before the Fee, so the stall is restocking whatever the Traveler's Coins.
  - **Summons and clones:** the arrival rule applies unchanged. A guest makes no entry try on the turn it arrives, so it passes nothing that turn; from the next turn it reacts normally. A clone starts with the original's remaining needs (extra Food need included) and gains its own +1s from then on.
- **Balance note:** the [Night 1 balance study](night1-balance-study.md) modeled the once-per-Traveler version, so its Night 1 numbers may shift with every pass counting. Pern Jie chose not to rerun it.

### Playful Child (Joy)

**Decided (Pern Jie, 2026-12-31; rulings 2027-01-01). Built 2027-01-01.** "After this is served, it skips the next tile."

- After being served it moves 2 tiles, skipping one. It isn't capped.
- **Teaches:** serving duration and spacing. Don't put the stall you want it to use right after a Stone Stacking, or accept the skip.
- It differs from the Ninja (speed 2) because it happens only after being served.
- **Rulings (Pern Jie, 2027-01-01):**
  1. **The skip is the Ninja's speed:** +1 movement speed on its next move, so it moves 2 tiles and only the landing tile counts for entry.
  2. **Served** = a stall finished serving it: a Stocked serve, a Service serve or a Crowd serve, counted once per serve, also when its Joy is still unmet after it (a tier-1 Stone gives 2 of 3). Spells that fulfill needs (Blessing) are not a serve.
  3. **Spent on its next actual move**, not after one turn: if it doesn't move (seated, can't act), the skip waits.
  4. **Stacks, uncapped:** two serves before a move skip 2 tiles on that move.
  5. **A skipped tile isn't passed:** no entry try there and no "passes a stall" trigger (the Hungry Traveler's), the same as the Ninja. Past the end of the street it simply leaves.
- **Exact definition (built):** the skill `served_skip_next_tile` (`on_serve`, `EventBus.guest_served`: one per completed, unblocked serve, from `ServeResolver.emit_serve_events` for every stall type) applies 1 **Hopscotch** (`hopscotch`): a buff charge (`stack_type: "trigger"`, `max_stacks: "unlimited"`) giving +1 `movement_speed` per stack, which `GuestInstance.get_movement_speed` reads through the modifier stack exactly like the Ninja's base speed 2. Its granted skill `hopscotch_hop` (`on_move`) spends every stack (`consume_status_stacks` `"amount": "all"`) after the move. `on_move` fires only for a guest that changed tile and is still on the street, so a seated guest, an arrival, an Encountered guest or one that walked off the end keeps it or takes it off the board. Hopscotch is a hidden status (`"hidden": true`, Pern Jie 2027-01-01): no badge, popup, hover or keyword row and no name or description anywhere, so the Child's only player-facing text is "After this is served, it skips the next tile." (its granted skill has no card text either).
- **Edge cases (built):**
  - **Timing:** a Service or Crowd serve finishes in SERVICE_RESOLUTION and the Child leaves the stall the same turn, so it skips in that turn's GUEST_MOVEMENT. A Stocked serve happens at entry; the Child stays seated until next turn's SERVICE_RESOLUTION and skips on that turn's move.
  - **A serve that offers another round** (repeat service) is a serve per round, so each round adds a stack.
  - **A blocked serve** (a Closed stall) serves nothing and isn't Served: no Hopscotch.
  - **Crowd:** the Sumo Ring's Banish after its serve doesn't undo the survivor's Hopscotch (it was Served once).
  - **Lost:** Hopscotch lengthens whichever way it walks; a backwards move spends it too.
  - **Summons and clones:** the arrival rule applies unchanged: an arrival can't move, so a Hopscotch it gains waits. Clones copy statuses as usual ([Clones copy statuses](status-effect-system.md#clones-copy-statuses)).
  - **Any guest:** Hopscotch works on any guest, so a future source could give it to another; it works the same (and stays hidden).
- **Balance note:** the sim's `greedy` bot (Hustler, seeds 1-500) drops from 2.402 to 2.18 avg Nights won (runs won 4 → 2; Night 2 won 468 → 450, Night 3 180 → 120 of those reaching it). A control run with the skill removed but the engine changes kept gives 2.402, so the drop is the skip itself. The bot predates the skip and doesn't plan spacing around it, so it likely overstates the cost; the Child is on Nights 1-4, where the Joy stalls a served Child walks over add up. Night 1 stays 100% for the bot.

### Pilgrim (both needs)

**Decided (Pern Jie, 2027-01-01). Built 2027-01-01; revised the same day to new stalls only.** "New stalls serve this with +1 Fulfillment." (was "First guest at a new stall: fulfills 1 more.", which avoided "+1 Serving" because it read like an extra portion; reworded 2027-01-01 with the Serving → Fulfillment rename, the stall being the one that serves the bonus). "First offering" is only a designer-side label; the card shows no ability name.

- **Needs: Food 3, Joy 3** (from Food 2, Joy 2) to pay for the bonus. Coins are unchanged (5). Tested in the [Night 1 balance study](night1-balance-study.md) with a perfect-information model, not the sim's `greedy` bot, which favors merging (it scores upgrades above new stalls, `tools/sim/bot_policy.gd`) and so misreads Night 1. The Pilgrim's 3/3 also applies on Nights 2–3, where it appears in five groups.
- **Teaches:** card timing. Solutions: save a card to place just ahead of the Pilgrim; build where the guests ahead won't reach the stall first; hold a slot open for it.
- **Why new stalls only (Pern Jie, 2027-01-01):** the first version also counted upgraded stalls. An upgraded stall being new again was hard to track; Merge already has a job on Night 1 from the [Night 1 package](#night-1-package-decided) (the Tea scales on Fulfillment); and with new stalls only, the slot cap creates a tension: hold a slot for the Pilgrim or fill it now. The [Night 1 balance study](night1-balance-study.md) assumed upgrades counted; it is not rerun: Pern Jie will playtest instead.
- **Rulings (Pern Jie, 2027-01-01):**
  1. **New stalls only:** a stall is new from when it is built until a guest is served there, and never new again: an upgrade (Merge, or a spell such as Roof Raising) and a Restock don't reset it. A stall merged before anyone was served there is still new.
  2. **Any guest's serve uses it up**, a Fulfillment-0 or Bewitched-zeroed one too. A blocked serve (a Closed stall) doesn't.
  3. **Several guests finishing at a multi-seat stall on the same turn:** only the first in seating order gets the bonus.
  4. **Multi-piece serves** (Sushi): +1 per visit, not per piece. **Hotpot:** each round is its own serve, so round 1 uses it up.
  5. **Clones** get their own copy of the skill; the state lives on the stall.
- **Exact definition (built):** the skill `served_new_stall_bonus` (`on_pre_serve`, condition `stall_unserved`, effect `modify_fulfillment` `bonus` 1 with `once_per_serve`). The stall holds the state: `StallInstance.has_served` is false when the stall is created and never reset (not by `upgrade()`, which Merge and Roof Raising use, nor by `restock()`). `ServeResolver` sets it on every unblocked serve, for every guest, as the serve settles: Stocked serves one guest at a time in STALL_ENTRY, Service and Crowd serves in seating order in SERVICE_RESOLUTION Phase 1, so the next guest's `on_pre_serve` already sees the stall served (ruling 3). `once_per_serve` puts the bonus in `service_result.serve_bonus`, which `ServeResolver` adds to the serve's first hit only, before the multiplier: a Sushi course is (1 + 1), 1, 1 (ruling 4), while `fulfillment_bonus` (Zen Garden, Dango) still lands on every piece. Like Zen Garden's bonus it is scaled by the serve's multiplier (Bewitched zeroes it) and doubled by Refreshed on that hit.
- **Edge cases (built):**
  - **Two Pilgrims at a Stocked stall:** only the first gets it (Stocked stalls fully resolve one guest before the next).
  - **Paper Offerings (serves any need):** the bonus goes to whichever need the serve picks. Its Banish-triggered Restock doesn't make it new again.
  - **Summons and clones:** the arrival rule applies unchanged. A clone's copy and the original compete for each stall's first serve.
- **What the player sees (built):** no 3D marker. In a Night whose lineup has a guest with a skill that uses the `stall_unserved` condition (read from the skills, never from the Pilgrim's id; the whole Night's lineup, `BoardSystem.night_lineup`, so the row never flickers as guests arrive), hovering a stall no one has been served at yet shows a "New · No one served yet." row (`UI_STALL_NEW` / `UI_STALL_NEW_LINE`, `Street3DView`). When the bonus applies, "+1" pops over the guest just before its Need-fulfilled popup (`BoardView.queue_serve_bonus`, from `ServeResolver` for any `once_per_serve` bonus; it shows what the bonus added after the multiplier, so a Bewitched-zeroed serve shows none).
- **Balance note:** the sim's `greedy` bot (Hustler, seeds 1-500) goes from 2.18 to 2.348 avg Nights won (runs won 2 → 3; Night 2 won 450 → 478, Night 3 120 → 161, Night 4 18 → 32). Night 1 stays 100% for the bot. The bot doesn't time cards for the Pilgrim; its merges and fresh builds simply hit the bonus sometimes. New stalls only: 2.348 → 2.318 (19 of 500 seeds changed, 17 one Night fewer and 2 one Night more; runs won 3 → 3; Night 2 won 478 → 473, Night 3 161 → 153, Night 4 32 → 30, Night 5 3 → 3).

---

## Night 1 package (Decided)

**Decided (Pern Jie, 2027-01-01) for the Hustler.** The evidence, the options compared and the caveats are in [docs/night1-balance-study.md](night1-balance-study.md).

| Piece | Decision | Status |
|---|---|---|
| Barley Tea | Food, Free, Stock 2, Restock 3 at every tier; serves 1 / 2 / 3 Food at tiers 1 / 2 / 3 (it scales on Fulfillment, not Stock) | **Built** (`barley_tea.json`) |
| Stone Stacking | Unchanged: 2 Joy, 1 seat, serving takes 3 / 2 / 1 turns | Unchanged |
| Hungry Traveler, Playful Child | Unchanged: Food 3 / Joy 3, 3 Coins | Unchanged |
| Pilgrim | Food 3, Joy 3, 5 Coins | **Built** (`pilgrim.json`) |
| Night 1 groups | As in [Night 1 guests](#night-1-guests-datalevelslevel_1json-dataguests) above | **Built** (`level_1.json`) |
| Entry card (was the reach card) | The **Usher**, an Imp played onto a stall: "When a guest can't enter its stall because it's full or out of Stock, the guest waits there for up to 2 turns. It enters if the stall can take it. While waiting, the guest doesn't pass its stall." The 7th card of the Hustler's Night 1 deck (Barley Tea ×3, Stone Stacking ×3, Usher ×1). It replaced the Barker (the reach, built 2027-01-01), whose reach now lives only in the Fragrant enhancement. Rules: [game-loop.md](game-loop.md), "Waiting at a full stall" | **Built** (`data/imps/usher.json`, 2027-01-02; [guide-creating-imps.md](guide-creating-imps.md)) |
| Feng shui good / bad spot | +1 / −1 Fulfillment to the stall on it, moves every Night ([The Hustler](#the-hustler)) | **Built** for the Hustler (Bright Star / Dark Star, 2027-01-01) |
| Starter guest abilities | Traveler's +1 Food need, skip, First offering ([above](#starter-guest-abilities-decided)) | Traveler's **built** (`pass_restocking_food_need`, 2027-01-01, every pass counts, fed or not); Child's skip **built** (`served_skip_next_tile` + Hopscotch, 2027-01-01); First offering **built** (`served_new_stall_bonus`, 2027-01-01) |

**Why:** the stop count limited every guest (needs of 3, Tea Fulfillment 1 and a single pass), so a Merge always cost more than it gave. Scaling the Tea on Fulfillment makes "one tall Tea or several small ones" a real choice. The Stone keeps its speed curve, which already gives Joy crowds a Merge decision. Restock 3 keeps the Tea's empty turns longer than the reach card's one-tile window, so reach helps without erasing the Traveler's Stock lesson. With all pieces in, best play in the model is flawless in 92–100% of seeds, while fixed rules that don't know the arrival order miss best play in most seeds.

**Rulings (Pern Jie, 2027-01-01):**
- A stall on the bad spot may serve 0. It still uses Stock, and a Tea emptied that way still triggers the Traveler's +1 Food need. There is no minimum: placing it there is the player's own mistake.
- **Dropped:** a test of the package without feng shui and without the reach card. Each hero will have its own modification to help it; it is enough that the package works for the Hustler.

**The reach card landed (2027-01-01)** as the Barker, the Hustler's starter Imp, so Night 1 ran the study's full Hustler package. The built rules differed from the study's model in two ways: a reached guest walks to the stall's tile and leaves from there (the study kept it on its own tile), and the Traveler's ability has no once-limit (below). Pern Jie chose not to rerun the study.

**The Usher replaced the Barker (2027-01-02, Pern Jie).** Night 1's 7th card is now a wait, not a reach: guests at a full or empty stall wait up to 2 turns instead of walking past. The study modeled the reach, so its Night 1 numbers no longer describe the built package; not rerun. How it meets the Traveler's Stock lesson: the Tea's Restock 3 is longer than the 2-turn wait, so a guest that reaches a Tea the turn it runs dry still passes it (after waiting, with the Traveler's +1 Food on that final try), while one that arrives a turn later gets in on the Restock. Sim (greedy, 500 seeds): Night 1 stays 100%.

**The study modeled the once-per-Traveler version** of the Traveler's ability ("hangry", once). The built ability has no once-limit (every pass counts, [ruling 1](#hungry-traveler-food)), so a Traveler can now gain more than +1 Food need and the study's Night 1 numbers may shift. Pern Jie chose not to rerun the study (2027-01-01).

---

## Rejected ideas

Recorded so they aren't proposed again.

| Guest | Idea | Why rejected |
|---|---|---|
| Hungry Traveler | One bite each | Not interesting |
| Hungry Traveler | Ravenous | Too strong |
| Playful Child | Fidgety (skips a busy stall) | Does nothing: an occupied stall already can't be entered |
| Playful Child | Restless | Only one solution (upgrade) |
| Playful Child | Giggles | A positive effect, while the others were negative |
| Playful Child | Noisy | Too punishing |
| Playful Child | Sticky fingers, shy, one more go, five more minutes | Too close to Hotpot, or too wordy |
| Playful Child | Always served in 1 turn; 1 Joy per turn seated | Removes or delays the duration lesson |
| Playful Child | Overexcited | No flavor sense: an excited child wouldn't run past a Joy stall |
| Pilgrim | Eats first, middle way, stamp book, any Food/Joy order or alternation rule | Too close to the Tengu boss, which swaps needs (rejected twice) |
| Pilgrim | A timer: leaves after about 7 turns | Not sold |
| Pilgrim | Travels in pairs | Too hard |
| Pilgrim | Blesses the next guest | The bonus helps others, not its own bigger needs |
| Pilgrim | Alms: never enters stalls with a Fee | Does nothing on Night 1 (both starter stalls are Free) |
| Pilgrim | Rests after eating | Changes nothing |
| Pilgrim | Spreads the word (+1 Reputation) | A reward, not a puzzle |
| Pilgrim | Gathering resolve | Shallow |
| Pilgrim | Content | Any layout works |

**General principles** for other guests:
- No "+1 need" on a second guest: that's the Hungry Traveler's.
- No longer service: that's the Elder's (`slow_service`).
- No movement-speed changes: that's the Ninja's (speed 2).

---

## Hero redesign (from scratch)

**Decided (Pern Jie, 2027-01-01).** The heroes are being redesigned from scratch. The older hero backlogs (formerly in [docs/archetypes-and-themes.md](archetypes-and-themes.md#heroes), in [docs/content-backlog.md](content-backlog.md) since 2027-01-02) are reference only, not binding.

### The split (Decided)

Each hero is defined by what it changes. **Decided (Pern Jie, 2027-01-02, 4:31 PM): heroes 2 and 3 are the Tamer and the Monk**, as described in [archetypes-and-themes.md](archetypes-and-themes.md#heroes) (the Tamer is `data/heroes/tamer.json`; the Monk has no hero file yet).

| # | Hero | Works on | Scope |
|---|---|---|---|
| 1 | Hustler (starter) | **Supply**: the stalls | What you build, where you build it and how you run it. It deepens the base game rather than bending it |
| 2 | Tamer | **Demand**: the guests | Who arrives, when, and what they want |
| 3 | Monk | **Restraint** | It wins by doing less (fewer stalls, smaller needs, empty space). It inverts the game, so it comes last |

### The Hustler

**Decided: identity.** A superstitious merchant. A "ruthless" angle was considered and dropped as a weak gameplay theme. Its pieces:
- **Feng shui**, with omens folded in, as the core.
- An **Imp** as its starter action: the **Usher** (built 2027-01-02, replacing the first Imp, the Barker), a card played onto a stall that stays there for the Night ([guide-creating-imps.md](guide-creating-imps.md)). Imps replace the old working name "Staff".
- Charms (an unbuilt card from the old backlog) was thought to fit the Hustler's superstition theme. **Settled (Pern Jie 2027-01-02): Charms is a Tamer card**, confirmed for later (see [content-backlog.md](content-backlog.md#charms)).

**Decided: the core.** The feng shui reading marks a good spot and a bad spot on the street. A stall on the good spot gets a bonus; one on the bad spot gets a penalty. Chosen because it's simple and suits a starter hero.
- **Decided (Pern Jie, 2027-01-01):** the good and bad spots move every Night, not every turn.
- **Decided (Pern Jie, 2027-01-01):** the good spot gives +1 to what the stall serves; the bad spot gives −1. **Ruling (2027-01-01):** a stall on the bad spot may serve 0, still uses Stock and still triggers hangry; there is no minimum. A tier-1 Barley Tea (1 Food per visit) serves 2 Food on the good spot and 0 on the bad spot. The bad spot can hold something that doesn't serve, such as a relic.
- Variety in the bonus comes later, through upgrades and relics, not from the omen.
- **Built (2027-01-01, Pern Jie's rulings):** the good spot is the **Bright Star** (`bright_star`, +1 Fulfillment), the bad spot the **Dark Star** (`dark_star`, −1). Both go on placement slots only, one of each every Night in every act, on distinct slots. Neither lands on a slot held by a relic kept from an earlier Night, and neither repeats the slot it had last Night. They are rolled in `RunProgression.prepare_level` on the mechanic's own GameRng stream, so guest queues and the Tamer are unchanged. The effect is a stall status (an `add` modifier, floored at 0 by `get_fulfillment`). It applies per piece on Sushi, a Merge keeps it, it can't be cleansed and a relic on a spot gets none. The spots show on the street from the start of the Night (pad marks and hover: the Bright Star's gold under-glow with rising motes, the Dark Star's shadowy pool with blue-green ghost fires, both spilling round a built stall's base). There is no Hub preview. Code: the generic hero-mechanic hook ([guide-creating-hero-mechanics.md](guide-creating-hero-mechanics.md)), `FengShuiMechanic`, `SlotStatusSystem`.

**Future design space, future relic ideas and ideas considered but not core:** moved to [content-backlog.md](content-backlog.md) on 2027-01-02, as Hustler Ideas rows with their reasons.

---

## Open decisions

Pern Jie will settle these unhurriedly; settled ones are marked Decided.

1. **Open: Heroes.** The Hustler's core, its cadence (every Night) and its bonus (+1 / −1 to what the stall serves) are decided ([Hero redesign](#hero-redesign-from-scratch)). The Hustler's starter Imp is the Usher (the entry wait, 2027-01-02; it replaced the Barker, the reach card), in its Night 1 deck ([Night 1 package](#night-1-package-decided)). Where Charms belongs is **settled: Tamer** (Pern Jie 2027-01-02, see [content-backlog.md](content-backlog.md#charms)). Heroes 2 and 3 are **the Tamer and the Monk** (Pern Jie 2027-01-02, 4:31 PM). Still open: their strengths and deliberate weaknesses under the split. Each hero's signature starter card should interact with the three starter puzzles in its own way.
2. **Open: The shop before Night 1.** Whether to keep it, now that heroes may have different starter cards. It was originally there for variety.
3. **Open: Starting Jade.** 10 may be too much.
4. **Open: A starter "rescue" action per hero.** A spell in the deck, or a hero power.
5. **Decided (Pern Jie, 2027-01-01): The Night 1 guest groups.** Regrouped in the [Night 1 package](#night-1-package-decided): hungry 4 + 2, playful 4 + 2, mixed unchanged, wanderers 3 Pilgrims + 1 Traveler + 1 Child.
6. **Open: Edge cases with First offering.** How Paper Offerings (serves any need) and any other edge cases that come up interact with it.

---

## Changelog

- 2027-01-01: created. Records the Night 1 goal, the verified current state, the starter guest abilities (Hungry Traveler and Playful Child decided 2026-12-31; Pilgrim decided 2027-01-01, needs untested; none implemented), the rejected ideas and the open decisions. Docs only.
- 2027-01-01: added [Hero redesign (from scratch)](#hero-redesign-from-scratch) (Pern Jie): the heroes are redesigned from scratch and the old hero backlogs are reference only; the split by what each hero changes (Hustler supply, hero 2 demand, hero 3 restraint); the Hustler as a superstitious merchant with a feng shui core whose good and bad spots move every Night. Logged the omen bonus-kind proposal, future relic ideas and ideas considered but not core. Open decision 1 updated; a pointer added to the Heroes section of [docs/archetypes-and-themes.md](archetypes-and-themes.md#heroes). Docs only.
- 2027-01-01: decided the Hustler's feng shui bonus (Pern Jie): +1 to what the stall serves on the good spot, −1 on the bad spot; the bad spot can hold a non-serving card such as a relic. Replaced the omen bonus-kind proposal (variety comes later, through upgrades and relics), logged future feng shui design space and clarified that the charms shop means relics bought in the shop. Open decision 1 updated. Docs only.
- 2027-01-01: corrected the Hustler's charms mention: it is the Charms stall idea from the old backlog ([docs/archetypes-and-themes.md](archetypes-and-themes.md), Tamer Beasts row), not a shop. Where Charms belongs added to open decision 1. Docs only.
- 2027-01-01: recorded the [Night 1 package](#night-1-package-decided) (Pern Jie): Barley Tea Fulfillment 1 / 2 / 3 with Stock 2 and Restock 3, Pilgrim Food 3 / Joy 3, Night 1 groups regrouped (open decision 5 settled). Data built; the reach card, feng shui and the guest abilities are decided but not built. Recorded the bad-spot ruling (a stall there may serve 0) and the dropped no-feng-shui test. Evidence in the new [docs/night1-balance-study.md](night1-balance-study.md).
- 2027-01-01: **built the Hungry Traveler's ability** (Pern Jie's final wording and rulings): "Passes a restocking Food stall: +1 Food need." (was "Passes an empty Food stall: +1 Food need. Once."), once per Traveler shown by the Hangry mark, only while it needs Food, restocking and passes defined in [Hungry Traveler](#hungry-traveler-food) with the edge cases. Current state, the Night 1 package table and its "until the unbuilt pieces land" note updated. Sim (greedy Hustler, seeds 1–500, indicative): avg Nights won 2.456 → 2.406; Night 1 stays 100%, Night 2 94.2% → 93.6%, Night 3 41.0% → 38.7%, Night 4 30.6% → 27.6%, Night 5 8.5% → 8.0%.
- 2027-01-01: **removed the Hungry Traveler's once-limit** (Pern Jie: no hidden rule). Every pass of a restocking Food stall while it still needs Food adds +1 Food need; the other rulings stand. The Hangry mark status and the `marker` status type are gone, and the skill is renamed `hangry_pass_restocking` → `pass_restocking_food_need`. The +1 now shows through a generic need-change popup (`BoardView.queue_need_changed`, every `modify_need` effect): drawn on the 2D board; the live 3D street (`Street3DView`) keeps the default no-op until the 3D side adds its popup. The [Night 1 balance study](night1-balance-study.md) modeled the once version; not rerun (Pern Jie's choice). Sim (greedy Hustler, seeds 1–500, indicative): avg Nights won 2.406 → 2.402 (2 of 500 seeds changed: 108 and 300, each one Night fewer); Night 1 100% → 100%, Night 2 93.6% → 93.6%, Night 3 38.7% → 38.5%, Night 4 27.6% → 27.2%, Night 5 8.0% → 8.2% (4 of 50 → 4 of 49); run wins 4 → 4.
- 2027-01-01: **the +1 shows on the live 3D street**: `Street3DView.queue_need_changed` pops "+1 Food need" over the guest, replacing the no-op noted above, and `BoardView.queue_need_changed` is now abstract. Added a balance note to [Hungry Traveler](#hungry-traveler-food): the Night 1 balance study modeled the once version (not rerun, Pern Jie's choice).
- 2027-01-01: **built the Playful Child's ability**, "Served: Skip the next tile." (Pern Jie's rulings): each completed serve (Stocked, Service or Crowd; not a spell) applies 1 Hopscotch, an uncapped buff charge of +1 movement speed per stack, all spent on its next actual move (`on_move`, `consume_status_stacks` `"all"`, new). Skipped tiles are never passed, like the Ninja's. `EventBus.guest_moved` now fires only for a guest that changed tile. Sim (greedy Hustler, seeds 1-500): avg Nights won 2.402 → 2.18 (see the balance note).
- 2027-01-01: **built the Pilgrim's ability**, "First guest at a new or upgraded stall: +1 Fulfillment." (Pern Jie's rulings): `served_new_stall_bonus` (`on_pre_serve`, `stall_unserved`, `modify_fulfillment` `once_per_serve`) and `StallInstance.has_served`; see [Pilgrim](#pilgrim-both-needs).
- 2027-01-01: **Hopscotch is hidden** (Pern Jie): the new `"hidden": true` status flag keeps it off every player-facing surface, so the Child's only text is its card line; the Traveler's text capitalizes Restocking ("Passes a Restocking Food stall: +1 Food need.").
- 2027-01-01: **the Pilgrim's bonus is for new stalls only** (Pern Jie): "First guest at a new stall: fulfills 1 more." An upgrade (Merge, Roof Raising) no longer makes a stall new again (`StallInstance.upgrade()` no longer clears `has_served`); the "upgraded while seated" ruling is dropped. The reason and the note that the [Night 1 balance study](night1-balance-study.md) assumed upgrades counted (not rerun; Pern Jie will playtest) are in [Pilgrim](#pilgrim-both-needs). Instead of a 3D marker: a "New" hover row on unserved stalls in Nights whose lineup reads the `stall_unserved` condition, and a "+1" popup over the guest for any `once_per_serve` bonus (`BoardView.queue_serve_bonus`, 2D board and live 3D street). Sim (greedy Hustler, seeds 1–500): avg Nights won 2.348 → 2.318.
- 2027-01-01: **the Hungry Traveler gains Food need fed or not** (Pern Jie; reason: simpler text). The "if it still needs Food" condition is gone: "When this passes a Restocking Food stall, +1 Food need." Ruling 2 of [Hungry Traveler](#hungry-traveler-food) replaced; `pass_restocking_food_need` loses its `need_threshold` condition (the condition type stays: Spooked, Numb and `encounter_fulfill_need` use it). A fed Traveler still on the street (it has another need) gets +1 Food need again and stays instead of Ascending.
- 2027-01-01: **built the Hustler's feng shui** (Bright Star +1 / Dark Star −1 Fulfillment, Pern Jie's rulings): see [The Hustler](#the-hustler). Night 1 package row marked built.
- 2027-01-01: built the reach card as the **Barker**, the first **Imp** (a new card type: played onto a stall with the turn's play, stays until the Night ends, replaced by a new Imp; [guide-creating-imps.md](guide-creating-imps.md)). It is the 7th card of the Hustler's Night 1 deck. Pern Jie's rulings: reach is same lane only and not an area (no Conch); own stall first, then ahead before behind (Lost flips), nearest first; live Stock and seats in turn order; the guest walks to the stall's tile and leaves from there, passing nothing; only its own stall can be passed; no printed order and no hover preview. The Night 1 study was not rerun. Sim (greedy, 500 seeds): Hustler 2.856 → 2.836 avg Nights won (Night 1 stays 100%).
- 2027-01-02: **Charms settled: Tamer** (Pern Jie; open decision 1 and the Hustler note updated; see [content-backlog.md](content-backlog.md#charms)). The Hustler's future design space, future relic ideas and ideas considered but not core moved to [content-backlog.md](content-backlog.md), now the only list of unbuilt content. Docs only.
- 2027-01-02: the Hustler's future design space line and its Charms note no longer restate the ideas; they point to [content-backlog.md](content-backlog.md), the only list of unbuilt content (Pern Jie reconfirmed 2027-01-02). Docs only.
- 2027-01-02: **heroes 2 and 3 are the Tamer and the Monk** (Pern Jie, 4:31 PM), matching [archetypes-and-themes.md](archetypes-and-themes.md#heroes) and `data/heroes/` (the Monk has no hero file yet). [The split](#the-split-decided) table names them; its Works on and Scope columns are unchanged (the Tamer writes into the queue: demand; the Monk wins by doing less: restraint). Open decision 1 updated. This settles the content backlog's old Conflict 1. Docs only.
- 2027-01-02: **the Usher replaces the Barker** as the Hustler's starter Imp (Pern Jie's approved design). "When a guest can't enter its stall because it's full or out of Stock, the guest waits there for up to 2 turns. It enters if the stall can take it. While waiting, the guest doesn't pass its stall." Deck: Barley Tea ×3, Stone Stacking ×3, Usher ×1 (the Current state row, which listed 6 cards, fixed). The reach stays in the game as the Fragrant enhancement. Night 1 package row, the reach-card note and open decision 1 updated; the Night 1 study (which modeled the reach) not rerun. Sim (greedy, seeds 1–500): Hustler avg Nights won 2.690 → 2.710 (Night 1 100% → 100%, Night 2 99.0% → 99.2%, Night 3 61.6% → 61.9%, Night 4 14.8% → 16.9%, Night 5 0% → 0%); Tamer 2.132 → 2.132 (unchanged, no Usher).

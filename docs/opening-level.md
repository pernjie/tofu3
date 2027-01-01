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

Checked against `data/` and the code on 2027-01-01, after the data part of the [Night 1 package](#night-1-package-decided) landed. None of the abilities in [Starter guest abilities](#starter-guest-abilities-decided) are in data or code yet: all three starter guests have `"skills": []`.

### Run flow

Hero Select → the Hub (the first shop) → Night 1 (`level_flow_manager.gd`: `start_new_run` opens the Hub, its Next Night gong opens the Night). The Hub's Guests view already shows Night 1's group (`RunProgression.get_guest_preview`). It shows which guests come and how many, but not their order.

### Heroes (`data/heroes/`)

| Hero | Jade · Reputation | Opening hand | Starter deck |
|---|---|---|---|
| Hustler (`hustler`, Hero Select #1, default) | 10 · 10 | 3 | Barley Tea ×3, Stone Stacking ×3 (6 cards) |
| Tamer (`tamer`, #2) | 8 · 10 | 3 | Barley Tea ×3, Stone Stacking ×3, Roof Raising ×1, Beast Call ×1 (8 cards) |

### Hand and plays (`src/systems/deck_system.gd`, `src/systems/turn_system.gd`)

- The opening hand of 3 is drawn at Night setup. Turn 1's turn start draws 1 more, so there are 4 cards in hand before the first play.
- Draw 1 per turn; 1 card play per turn. The hand holds at most 10 cards, and the deck never reshuffles.
- The deck is shuffled each Night (the `DECK` stream), so the draw order varies.
- Turn order: turn start (Restock cooldowns tick, draw), service, movement, stall entry, guest spawn, then the player's action. So the player sees each new arrival before playing a card. The arrival can't act until the next turn.

### Starter stalls (`data/stalls/neutral/common/`)

| Stall | Type | Need | Fee | Serving | Tier 1 / 2 / 3 |
|---|---|---|---|---|---|
| Barley Tea (`barley_tea`) | Stocked | Food | Free | 1 / 2 / 3 per visit | Serving 1 / 2 / 3; Stock 2 and Restocks 3 turns after it runs out at every tier (was Serving 1, Stock 2 / 3 / 4, Restock 2) |
| Stone Stacking (`stone_stacking`) | Service | Joy | Free | 2 | 1 seat (Cap 1); serving takes 3 / 2 / 1 turns |

Merge: placing a stall card onto the same stall raises its tier (`game_session.gd`). Upgrading a Stocked stall also refills its Stock to the new tier's amount and clears any Restock countdown (`StallInstance.upgrade`).

### Starter spells (`data/spells/`)

- **Roof Raising** (`roof_raising`): "Upgrade target stall." Common, neutral, in the Tamer's starter deck.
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

**Decided (Pern Jie, 2026-12-31 and 2027-01-01). Not yet implemented.** These are intrinsic guest skills, not statuses. The card shows no ability name.

### Hungry Traveler (Food)

**Decided (Pern Jie, 2026-12-31).** "Passes an empty Food stall: +1 Food need. Once."

- **Teaches:** Stock and Restock timing.
- **Solutions:** more Teas; upgrading Tea for Stock; spacing Teas so their Restocks line up.
- "Once" prevents snowballing.

### Playful Child (Joy)

**Decided (Pern Jie, 2026-12-31).** "Served: Skip the next tile."

- After being served it moves 2 tiles, skipping one. It isn't capped.
- **Teaches:** serving duration and spacing. Don't put the stall you want it to use right after a Stone Stacking, or accept the skip.
- It differs from the Ninja (speed 2) because it happens only after being served.

### Pilgrim (both needs)

**Decided (Pern Jie, 2027-01-01).** "First offering". Draft wording: "Gets +1 as a stall's first guest after it's built or upgraded." The wording can still be trimmed. "First offering" is only a designer-side label; the card shows no ability name.

- **Rulings:** an upgrade by Merge or by a spell such as Roof Raising counts as new. A Restock does not.
- **Needs: Food 3, Joy 3** (from Food 2, Joy 2) to pay for the bonus. Coins are unchanged (5). **Decided, built in data 2027-01-01** (`data/guests/pilgrim.json`; the ability itself is not built). Tested in the [Night 1 balance study](night1-balance-study.md) with a perfect-information model, not the sim's `greedy` bot, which favors merging (it scores upgrades above new stalls, `tools/sim/bot_policy.gd`) and so misreads Night 1. The Pilgrim's 3/3 also applies on Nights 2–3, where it appears in five groups.
- **Teaches:** card timing and upgrading. Solutions: save a card to place just ahead of the Pilgrim; Merge a stall just before it arrives; build where the guests ahead won't reach the stall first.
- It also gives Merge a real job on Night 1.

---

## Night 1 package (Decided)

**Decided (Pern Jie, 2027-01-01) for the Hustler.** The evidence, the options compared and the caveats are in [docs/night1-balance-study.md](night1-balance-study.md).

| Piece | Decision | Status |
|---|---|---|
| Barley Tea | Food, Free, Stock 2, Restock 3 at every tier; serves 1 / 2 / 3 Food at tiers 1 / 2 / 3 (it scales on Serving, not Stock) | **Built** (`barley_tea.json`) |
| Stone Stacking | Unchanged: 2 Joy, 1 seat, serving takes 3 / 2 / 1 turns | Unchanged |
| Hungry Traveler, Playful Child | Unchanged: Food 3 / Joy 3, 3 Coins | Unchanged |
| Pilgrim | Food 3, Joy 3, 5 Coins | **Built** (`pilgrim.json`) |
| Night 1 groups | As in [Night 1 guests](#night-1-guests-datalevelslevel_1json-dataguests) above | **Built** (`level_1.json`) |
| Reach card | A card played onto a stall: "Guests 1 tile away can enter too" (the study assumed once each, own tile first) | **Decided, not built** |
| Feng shui good / bad spot | +1 / −1 to what the stall serves, moves every Night ([The Hustler](#the-hustler)) | **Decided, not built** |
| Starter guest abilities | Hangry, skip, First offering ([above](#starter-guest-abilities-decided)) | **Decided, not built** |

**Why:** the stop count limited every guest (needs of 3, Tea Serving 1 and a single pass), so a Merge always cost more than it gave. Scaling the Tea on Serving makes "one tall Tea or several small ones" a real choice. The Stone keeps its speed curve, which already gives Joy crowds a Merge decision. Restock 3 keeps the Tea's empty turns longer than the reach card's one-tile window, so reach helps without erasing the Traveler's Stock lesson. With all pieces in, best play in the model is flawless in 92–100% of seeds, while fixed rules that don't know the arrival order miss best play in most seeds.

**Rulings (Pern Jie, 2027-01-01):**
- A stall on the bad spot may serve 0. It still uses Stock, and a Tea emptied that way still triggers hangry. There is no minimum: placing it there is the player's own mistake.
- **Dropped:** a test of the package without feng shui and without the reach card. Each hero will have its own modification to help it; it is enough that the package works for the Hustler.

**Until the unbuilt pieces land,** Night 1 runs the new numbers without feng shui, the reach card or the guest abilities, a setup the study did not test.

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

**Decided (Pern Jie, 2027-01-01).** The heroes are being redesigned from scratch. The older hero backlogs in [docs/archetypes-and-themes.md](archetypes-and-themes.md#heroes) are reference only, not binding.

### The split (Decided)

Each hero is defined by what it changes. Heroes 2 and 3 have no identities yet.

| # | Hero | Works on | Scope |
|---|---|---|---|
| 1 | Hustler (starter) | **Supply**: the stalls | What you build, where you build it and how you run it. It deepens the base game rather than bending it |
| 2 | *(none yet)* | **Demand**: the guests | Who arrives, when, and what they want |
| 3 | *(none yet)* | **Restraint** | It wins by doing less (fewer stalls, smaller needs, empty space). It inverts the game, so it comes last |

### The Hustler

**Decided: identity.** A superstitious merchant. A "ruthless" angle was considered and dropped as a weak gameplay theme. Its pieces:
- **Feng shui**, with omens folded in, as the core.
- **Staff** as its starter action (a starter spell card).
- Charms (the unbuilt Stocked Joy stall idea from the old backlog, v1 Charm Workshop / omamori) fits the Hustler's superstition theme; where it belongs is open.

**Decided: the core.** The feng shui reading marks a good spot and a bad spot on the street. A stall on the good spot gets a bonus; one on the bad spot gets a penalty. Chosen because it's simple and suits a starter hero.
- **Decided (Pern Jie, 2027-01-01):** the good and bad spots move every Night, not every turn.
- **Decided (Pern Jie, 2027-01-01):** the good spot gives +1 to what the stall serves; the bad spot gives −1. **Ruling (2027-01-01):** a stall on the bad spot may serve 0, still uses Stock and still triggers hangry; there is no minimum. A tier-1 Barley Tea (1 Food per visit) serves 2 Food on the good spot and 0 on the bad spot. The bad spot can hold something that doesn't serve, such as a relic.
- Variety in the bonus comes later, through upgrades and relics, not from the omen.

**Future design space (logged, not core):**
- Feng shui upgrades and relics.
- Stalls that feng shui affects more strongly.
- Staff cards that interact with the spots.

**Future relic ideas (logged, not core):**
- Yin and yang: an effect when your stalls are balanced.
- Lucky and unlucky numbers (8 good, 4 bad): kept small, likely one relic.
- Relics that add more lucky spots or strengthen their effects.

**Considered, not core:**
- Qi flowing from the entrance: overlaps the restraint hero's empty-space theme.
- The five elements: too much for the starter hero; maybe later on a few cards.

---

## Open decisions

Pern Jie will settle these unhurriedly; settled ones are marked Decided.

1. **Open: Heroes.** The Hustler's core, its cadence (every Night) and its bonus (+1 / −1 to what the stall serves) are decided ([Hero redesign](#hero-redesign-from-scratch)). The reach card is decided for the Hustler's Night 1 deck ([Night 1 package](#night-1-package-decided), not built). Still open: the Hustler's starter Staff card (whether it is the reach card isn't settled), where Charms belongs and heroes 2 and 3 (identity, strengths and deliberate weaknesses). Each hero's signature starter card should interact with the three starter puzzles in its own way.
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
- 2027-01-01: recorded the [Night 1 package](#night-1-package-decided) (Pern Jie): Barley Tea Serving 1 / 2 / 3 with Stock 2 and Restock 3, Pilgrim Food 3 / Joy 3, Night 1 groups regrouped (open decision 5 settled). Data built; the reach card, feng shui and the guest abilities are decided but not built. Recorded the bad-spot ruling (a stall there may serve 0) and the dropped no-feng-shui test. Evidence in the new [docs/night1-balance-study.md](night1-balance-study.md).

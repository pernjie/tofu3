# Night 1 balance study

The study behind the approved Night 1 package for the Hustler: why going wide used to win every Night 1, the options compared, the model and its limits, and the results. The decisions themselves are recorded in [docs/opening-level.md](opening-level.md); this doc is the evidence and the reasoning.

Player-facing terms follow [docs/glossary.md](glossary.md). Entity stats live in [docs/content-catalog.md](content-catalog.md).

**Contents**
1. [Status](#status)
2. [The problem](#the-problem)
3. [Method](#method)
4. [Options compared](#options-compared)
5. [Results](#results)
6. [Why Restock 3 matters](#why-restock-3-matters)
7. [The reach card as a teaching tool](#the-reach-card-as-a-teaching-tool)
8. [Food vs Joy: does the package bake in an imbalance?](#food-vs-joy-does-the-package-bake-in-an-imbalance)
9. [Counter-arguments](#counter-arguments)
10. [Follow-ups (open, not decided)](#follow-ups-open-not-decided)
11. [Changelog](#changelog)

---

## Status

**Approved by Pern Jie (2027-01-01) for the Hustler.**

| Piece | Status |
|---|---|
| Barley Tea: Food, Free, Stock 2, **Restock 3** at every tier, **Fulfillment 1/2/3** | **Built** (`data/stalls/neutral/common/barley_tea.json`) |
| Stone Stacking: 2 Joy, 1 seat, serving takes 3/2/1 turns | Unchanged |
| Hungry Traveler Food 3, 3 Coins; Playful Child Joy 3, 3 Coins | Unchanged |
| Pilgrim **Food 3, Joy 3**, 5 Coins | **Built** (`data/guests/pilgrim.json`, was Food 2, Joy 2) |
| Night 1 groups (below) | **Built** (`data/levels/level_1.json`) |
| Reach card ("Guests 1 tile away can enter this stall too, once each") | **Decided, not built** |
| Feng shui good / bad spot (+1 / −1 to what the stall serves, moves every Night) | **Built** 2027-01-01 for the Hustler: Bright Star / Dark Star, ±1 Fulfillment (per piece on Sushi), floored at 0; the study's uniform roll plus three rules it didn't model: never under a relic kept from an earlier Night, never last Night's slot, one of each in every act ([opening-level.md](opening-level.md#the-hustler)) |
| Guest abilities: Traveler hangry, Child skip, Pilgrim First offering | Traveler hangry **built** 2027-01-01 ("When this passes a Restocking Food stall, if it still needs Food, +1 Food need.", [opening-level.md](opening-level.md#hungry-traveler-food)), then changed the same day to **every pass counts** (no once-limit), which this study did not model; Child skip **built** 2027-01-01 ("After this is served, it skips the next tile.", [opening-level.md](opening-level.md#playful-child-joy): next move 2 tiles after a serve, as modeled here; serves before a move stack, which this study may not have modeled); Pilgrim First offering **built** 2027-01-01 ("First guest at a new or upgraded stall: +1 Fulfillment.", as modeled here; only the first guest in seating order when several finish together, +1 per visit on a multi-piece serve), then changed the same day to **new stalls only** ("New stalls serve this with +1 Fulfillment.", [opening-level.md](opening-level.md#pilgrim-both-needs)), which this study did not model: it assumed upgrades counted. Not rerun: Pern Jie will playtest instead |

Night 1 groups (`level_1.json`):

| Group (`id`) | Weight | Guests |
|---|---|---|
| `hungry_crowd` | 3 | Hungry Traveler ×4, Playful Child ×2 (was ×5 / ×1) |
| `playful_crowd` | 3 | Playful Child ×4, Hungry Traveler ×2 (was ×5 / ×1) |
| `mixed` | 3 | Playful Child ×2, Hungry Traveler ×2, Pilgrim ×1 (unchanged) |
| `wanderers` | 2 | Pilgrim ×3, Hungry Traveler ×1, Playful Child ×1 (was Pilgrim ×5) |

**Rulings (Pern Jie, 2027-01-01):**
- A stall on the bad spot may serve 0. It still uses Stock, and a Tea emptied that way still triggers hangry. There is no minimum: placing it there is the player's own mistake.
- **Dropped:** a planned test of the package without feng shui and without the reach card. Each hero will have its own modification to help it; it is enough that the package works for the Hustler.

Until the reach card, feng shui and the guest abilities are built, Night 1 in the game runs the new numbers without them. The study's results assume all three.

---

## The problem

In playtests, Night 1 had no interesting decisions: the best play was always to go wide with tier-1 stalls and never merge. The goal is a first Night that is simple but has real choices that change from run to run.

Constraints (Pern Jie): no card strictly better or worse than another; a stall scales on one axis and upgrades improve its upside, never its downside; each starter guest has more than one solution; guest abilities stay short, add no keyword and don't break the normal rules.

### Why wide won (before the package)

1. **Stops were the currency.** Each guest passes each stall once, and the needs (3) were bigger than one visit's Fulfillment (Tea 1, Stone 2). A Hungry Traveler needed all 3 Teas, a Playful Child 2 of the 3 Stones, a 3/3 Pilgrim every Tea plus 2 Stones. With Stock or speed scaling, a Merge added nothing per visit and removed a stop every later guest needed.
2. **Slots weren't scarce.** 6 starter cards fill 6 slots. All 6 are drawn by turn 3 (3 in the opening hand, 1 more at turn 1's start, then 1 per turn) and playable by turn 6, so every card lands either way and a freed slot is worth nothing.
3. **Timing was easy.** A stall played on turn t at slot k meets guest n (arriving on turn n) if t < n + k, so filling left to right reaches everyone.
4. **The Tea's gap was fixed.** A T1 Tea (Stock 2, Restock 2) empties on turn T, is empty at turn T+1's stall entry and refills at the start of T+2, so it serves 2 of every 3 back-to-back Food guests. Every Tea sees the same guest order, so the same guest finds every Tea empty.
5. **It was the documented design:** [docs/game-balance.md](game-balance.md) said "Early game, go wide". That section now points here.

---

## Method

A scratch re-implementation of one Act 1 Night (one lane, 6 slots), written for this study and not part of the repo. It follows `TurnSystem`'s phase order: turn start (Restock countdowns tick, draw), service, movement, stall entry (Service stalls seat first, then each guest at a Stocked stall resolves in arrival order), guest spawn, then the player's one play.

What it models: Stock and Restock, seats and duration, Free stalls and Fees, the draw rules (opening hand 3, +1 at turn 1, +1 per turn, no reshuffle), Merges (which also refill Stock and clear the Restock countdown, as `StallInstance.upgrade` does), Reputation lost per guest who reaches the end with needs left. Decided but unbuilt pieces were modelled from their wording:
- **Hangry** (Traveler): passes an empty Food stall, +1 Food need, once. Only the Food stall behind its own tile counts. (The draft wording at the time; built 2027-01-01 as "Passes a restocking Food stall: +1 Food need.", only while it needs Food. First built once per Traveler, matching this model; Pern Jie then removed the once-limit (2027-01-01, no hidden rule), so every pass counts and a Traveler can gain more than +1. This study was not rerun for that, so its Night 1 numbers may shift.)
- **Skip** (Child): after being served, its next move is 2 tiles.
- **First offering** (Pilgrim): +1 to what a stall serves it if it is the stall's first guest after the stall is built or upgraded.
- **Feng shui:** a random good and bad slot each Night, +1 / −1 to what a stall there serves, floored at 0 (a 0-Fulfillment stall still admits guests and spends Stock, as the engine does for Fulfillment-0 stalls).
- **Reach card:** a card played onto a stall; guests on the walkway tile in front of either neighbouring slot can also enter it, once each. Entry order: the stall behind the guest's own tile first, then the one ahead, then the one behind.
- Also tested as alternatives: a **"waits one turn" card** (a guest who can't get into that stall waits in front of it one turn, once), Oden as a 7th card (Fee 1, Fulfillment 2, Stock 1, Restock 3, a Coin instead of Stock), a 4th Tea.

### Two kinds of player

- **Best play (perfect information).** An exhaustive search over every legal play each turn (place, merge, attach, or stop playing for the rest of the Night), knowing the whole draw order and arrival order. It gives the best possible result, an upper bound on skill, not what a real player gets.
- **Rule players (see the group, not the order).** Fixed rules with no knowledge of the arrival or draw order:
  - **Recipe:** the better, per seed, of two rules: (1) stack the group's main need on the good spot, reach on it, the other cards leftmost; (2) stack the main need far down the lane (the good spot if it is slot 4 or later, else the rightmost slot that isn't the bad spot), reach on it, the other need on the first turns.
  - **Wide:** fill left to right, skip the bad spot, main need first, reach on the first stall of the main need, merge only when the lane is full.

### Metrics

- **Rep lost:** average Reputation lost per Night (core guests who leave with needs left).
- **Flawless:** share of seeds with 0 Rep lost.
- **Merge helps:** share of seeds where some line with a Merge beats the best line with no Merge.
- **Reach helps:** share of seeds where best play with the reach card beats best play on the same draw order with the card removed.
- **Only on Tea / Stone:** share of seeds where every optimal line attaches reach to that stall type.
- **Optimal shape:** the final board as sorted Tea tiers, Stone tiers and the reach target (`T3 S111 rT` = one T3 Tea, three T1 Stones, reach on the Tea), and the share of seeds where that shape is among the optimal ones.
- **Rule matches best:** share of seeds where the rule player scores as well as best play.

### Caveats

- **Few seeds.** 40 seeds per cell in rounds 1–2, 20 in round 3, 12 in round 4 and for 7-card decks in round 2 (25 for the reach and wait cards in option a). Read Rep as about ±0.15 and percentages as about ±15 points at 12–20 seeds. Cells with different decks shuffle differently, so a 7-card row is not the same draws as its 6-card row.
- **Best play is an oracle.** It knows the order; a real player sees only the group (the Hub's Guests view) and each arrival before their play.
- **The rule players are crude.** A strong human lands between the rule players and best play, so the gap between them overstates the decisions left.
- **Unbuilt pieces are modelled from wording,** not code. Their final rulings may differ.
- **Model versions.** Round 2's reach and wait cards used an earlier entry order in which a guest in front of its own empty Tea did not try a neighbouring reach stall; round 3 fixed that. Round 4 ran in a fast mode that skipped the no-Merge and no-reach searches, so only its best-play and rule-player columns are reported.
- The sim's `greedy` bot (`tools/sim/bot_policy.gd`) was not used for these results: it scores upgrades above new stalls, so it misreads Night 1.

---

## Options compared

**Starter stall scaling:**

| Name | Barley Tea T1 / T2 / T3 | Stone Stacking T1 / T2 / T3 |
|---|---|---|
| (a) old data | Fulfillment 1, Stock 2 / 3 / 4, Restock 2 | Fulfillment 2, 1 seat, 3 / 2 / 1 turns |
| (b) duration | Fulfillment 1, Stock 2 / 4 / 6, Restock 2 | as (a) |
| (b) seats | Fulfillment 1, Stock 2 / 4 / 6, Restock 2 | Fulfillment 2, 3 turns, 1 / 2 / 3 seats |
| (c) Fulfillment | Fulfillment 1 / 2 / 3, Stock 2, Restock 2 | Fulfillment 2 / 3 / 4, 1 seat, 3 turns |
| mix | Fulfillment 1 / 2 / 3, Stock 2, Restock 2 | as (a) |
| **mix_r3 (approved)** | **Fulfillment 1 / 2 / 3, Stock 2, Restock 3** | **as (a)** |

**Guest setups:** "old data" (no abilities, Pilgrim 2/2, no feng shui); "abilities" (the three abilities, Pilgrim 3/3, no feng shui); "feng shui" (old guests plus the good and bad spot); **"decided"** (abilities, Pilgrim 3/3 and feng shui). In round 3–4 tables, `base` = decided plus the reach card as a 7th card; `j4` = Child Joy 4; `t4-j4` = Traveler Food 4 and Child Joy 4.

**Groups:** the old `hungry_crowd` (5 Travelers, 1 Child), `playful_crowd` (5 Children, 1 Traveler), `mixed` (2 Children, 2 Travelers, 1 Pilgrim), `wanderers` (5 Pilgrims); and the new **hungry 4+2** (4 Travelers, 2 Children), **playful 4+2** (4 Children, 2 Travelers), **wanderers 3+1+1** (3 Pilgrims, 1 Traveler, 1 Child).

---

## Results

### Round 1: the old groups, 6 starter cards (40 seeds)

Rep lost with best play / share of seeds where a Merge helps:

| Setup | Option | hungry crowd | playful crowd | mixed | wanderers |
|---|---|---|---|---|---|
| Old data | (a), (b) duration, (b) seats | 1.00 / 0% | 2.00 / 0% | 0.65 / 0% | 0.00 / 0% |
| Old data | (c) | 1.00 / 0% | 2.00 / 0% | 0.53 / 13% | 0.00 / 0% |
| Abilities | (a) | 1.00 / 0% | 2.30 / 0% | 0.82 / 3% | 1.00 / 0% |
| Abilities | (c) | 1.00 / 0% | 2.30 / 0% | 0.72 / 13% | 1.00 / 0% |
| Feng shui | (a) | 1.00 / 0% | 0.23 / 78% | 0.15 / 10% | 0.00 / 100% |
| Feng shui | (c) | 0.78 / 23% | 1.00 / 3% | 0.05 / 20% | 0.00 / 100% |
| Decided | (a) | 1.00 / 0% | 0.23 / 78% | 0.38 / 13% | 0.03 / 40% |
| Decided | (b) duration | 1.00 / 0% | 0.23 / 78% | 0.38 / 13% | 0.07 / 35% |
| Decided | (b) seats | 1.00 / 0% | 0.03 / 97% | 0.15 / 35% | 0.07 / 35% |
| Decided | (c) | 0.78 / 23% | 1.00 / 0% | 0.15 / 35% | 0.00 / 42% |
| Decided | mix | 0.78 / 23% | 0.17 / 82% | 0.07 / 42% | 0.00 / 42% |

Readings:
- **Old data:** going wide was right in every seed of every group, and even best play's result depended only on the group in three of four (hungry −1, playful −2, wanderers 0 in every seed). In the hungry crowd a naive "leftmost slot" player matched best play in every seed.
- **The decided abilities alone don't create Merge decisions.** Without feng shui, Pilgrim 3/3 turns the 5-Pilgrim group from always flawless into always −1, with Merges never helping: a Merge removes a stop all five Pilgrims need in order to give one of them +1.
- **Feng shui is what breaks "always wide":** the good spot makes stacking Merges there worth +1 a serve, and the bad spot turns a 6th stall into a wasted card. It risks a fixed rule of "stack on the good spot".
- **Only value scaling changes the stop math** for Food. Stone's speed curve is already Merge-neutral at T3 (3 cards, 3× the guests per turn), which is what gives the playful crowd its Merge decision; value scaling on the Stone kills it (playful 0% under (c)).
- **The Traveler's three listed solutions didn't work under (a) or (b):** there were only 3 Teas; upgrading a Tea for Stock removed one of the 3 stops it needs; spacing Teas failed because every Tea sees the same order, and a late Tea is missed by the early Travelers.

### Round 2: groups, guest needs, a 7th card (decided setup)

Groups and needs (40 seeds; Rep lost with best play / Merge helps / flawless):

| Variant | Option | Result |
|---|---|---|
| hungry 4+2 | (a) | 0.63 / 0% / 38% |
| hungry 4+2 | mix | 0.30 / 33% / 70% |
| playful 4+2 | (a), mix | 0.07 / 45% / 93% |
| playful 4+2 | (c) | 0.53 / 0% / 47% |
| wanderers 3+1+1 | (a) | 0.50 / 28% / 50% |
| wanderers 3+1+1 | mix | 0.05 / 72% / 95% |
| Child Joy 2, playful crowd | (a), (c), mix | 0.00 / 0%; going wide alone was flawless in every seed |
| Traveler Food 2, hungry crowd | (a) | 0.00 / 23%; going wide alone was flawless in 78% of seeds |

So Child Joy 2 and Traveler Food 2 make Night 1 trivial, while regrouping the 5+1 crowds to 4+2 keeps both the decisions and some losses.

A 7th card with option (a) (Rep lost with best play: hungry crowd / playful crowd / mixed / wanderers):

| Deck | Seeds | Result |
|---|---|---|
| 6 starter cards | 40 | 1.00 / 0.23 / 0.38 / 0.03 |
| + a 4th Tea | 12 | 0.17 / 0.42 / 0.08 / 0.00; Merge helps in 42 / 58 / 42 / 50% |
| + Oden | 12 | 0.00 / 0.42 / 0.00 / 0.00 |
| + reach card (earlier entry order) | 25 | 0.00 / 0.04 / 0.08 / 0.00 |
| + waits-one-turn card | 25 (wanderers 12) | 0.00 / 0.08 / 0.00 / 0.00 |

With 7 stall cards the 6-slot cap binds on Night 1 itself. A first-shop Oden makes the Food side of Night 1 flawless: guests with 3–5 Coins always pay the extra Coin, so it never runs out.

### Round 3: the reach card with mix and mix_r3 (`base` unless noted, 20 seeds)

Rep lost with best play (flawless) · without Merges · without reach (same draws) · Merge helps · reach helps · reach only on Tea / Stone · top optimal shape:

| Option | Group | Result |
|---|---|---|
| mix | hungry crowd | 0.00 (100%) · 0.65 · 0.55 · 65% · 55% · 45% / 0% · `T3 S12 rT` 100% |
| mix | playful crowd | 0.05 (95%) · 0.50 · 0.25 · 45% · 20% · 0% / 25% · `T3 S3 rS` 95% |
| mix | mixed | 0.00 (100%) · 0.15 · 0.05 · 15% · 5% · 0% / 10% · `T3 S111 rS` 100% |
| mix | wanderers | 0.00 (100%) · 0.00 · 0.00 · 0% · 0% · 0% / 0% · `T3 S111 rT` 100% |
| mix_r3 | hungry crowd | 0.25 (75%) · 1.50 · 1.30 · 90% · 90% · 90% / 0% · `T3 S12 rT` 95% |
| mix_r3 | hungry 4+2 | 0.10 (90%) · 0.95 · 0.80 · 75% · 65% · 35% / 15% · `T3 S111 rT` 85% |
| mix_r3 | playful crowd | 0.05 (95%) · 0.50 · 0.25 · 45% · 20% · 0% / 25% · `T3 S3 rS` 95% |
| mix_r3 | playful 4+2 | 0.00 (100%) · 0.10 · 0.10 · 10% · 10% · 0% / 10% · `T3 S3 rS` 90% |
| mix_r3 | mixed | 0.05 (95%) · 0.25 · 0.10 · 20% · 5% · 0% / 10% · `T3 S111 rS` 100% |
| mix_r3 | wanderers | 0.00 (100%) · 0.50 · 0.05 · 50% · 5% · 5% / 0% · `T3 S111 rT` 100% |
| mix_r3, `j4` | playful crowd | 2.00 (0%) · 2.00 · 2.20 · 0% · 20% · 0% / 20% |
| mix_r3, `j4` | mixed | 0.45 (55%) · 0.70 · 0.50 · 25% · 5% · 0% / 5% |
| mix, `t4-j4` | hungry crowd | 0.45 (55%) · 1.00 · 1.00 · 55% · 55% · 55% / 0% |
| mix, `t4-j4` | playful crowd | 2.00 (0%) · 2.80 · 2.45 · 80% · 45% · 0% / 40% |
| mix, `t4-j4` | mixed | 0.55 (45%) · 1.25 · 0.85 · 65% · 30% · 15% / 5% |
| mix, `t4-j4` | wanderers | 0.00 (100%) · 0.00 · 0.00 · 0% · 0% · 0% / 0% |

Readings:
- With mix (Restock 2) and the reach card, Night 1 is close to always flawless and one board shape is optimal in 95–100% of seeds per group: solved.
- **Child Joy 4 breaks the playful crowd** (2.00 lost with best play in every seed): 5 Children each needing two Stone serves is too many. Child Joy stays 3.
- **Optimal shapes are one recipe per group:** a T3 Tea with reach for Food crowds, a T3 Stone with reach for Joy crowds, a T3 Tea with three T1 Stones for the mixed groups. The recipe changes by group, not by seed.

### Round 4: rule players vs best play, reach card in (`base`, 12 seeds)

Rep lost with best play (flawless) · Recipe rule: Rep lost (matches best) · Wide rule: Rep lost (matches best):

| Option | Group | Best play | Recipe rule | Wide rule |
|---|---|---|---|---|
| mix | hungry crowd | 0.00 (100%) | 0.25 (75%) | 1.50 (0%) |
| mix | hungry 4+2 | 0.00 (100%) | 0.75 (42%) | 1.75 (0%) |
| mix | playful crowd | 0.00 (100%) | 0.50 (58%) | 2.67 (0%) |
| mix | playful 4+2 | 0.00 (100%) | 0.83 (42%) | 2.00 (0%) |
| mix | mixed | 0.00 (100%) | 1.00 (25%) | 1.83 (0%) |
| mix | wanderers 3+1+1 | 0.00 (100%) | 0.92 (17%) | 2.33 (0%) |
| **mix_r3** | **hungry 4+2** | **0.08 (92%)** | **1.17 (25%)** | **2.17 (0%)** |
| mix_r3 | hungry crowd | 0.25 (75%) | 0.83 (42%) | 1.92 (0%) |
| **mix_r3** | **playful 4+2** | **0.00 (100%)** | **0.83 (42%)** | **2.00 (0%)** |
| mix_r3 | playful crowd | 0.00 (100%) | 0.50 (58%) | 2.67 (0%) |
| **mix_r3** | **mixed** | **0.08 (92%)** | **1.08 (25%)** | **2.00 (0%)** |
| **mix_r3** | **wanderers 3+1+1** | **0.00 (100%)** | **1.58 (0%)** | **2.67 (0%)** |

The bold rows are the approved package. In round 4 the top optimal shapes were `T3 S111 rT` 92% (hungry 4+2), `T3 S3 rS` 92% (playful 4+2), `T3 S111 rT` 100% (mixed and wanderers 3+1+1).

Readings:
- **Solvable:** best play is flawless in 92–100% of seeds.
- **Wide is no longer the default:** the wide rule never matches best play and loses about 2 Reputation.
- **The decisions are real:** a rule that knows the recipe but not the order still misses best play in 58–100% of the package's seeds. The difference is where and when to build the tall stall, relative to the good and bad spots and the arrivals: best play often builds it late in the lane so it is finished before guests reach it, and uses the early slots and turns for the other need.
- **Restock 3 is the key number:** with Restock 2 the recipe rule matched best play in up to 75% of seeds (hungry crowd).

---

## Why Restock 3 matters

With Restock 2, a T1 Tea is empty for exactly one turn's stall entry. A guest one tile later arrives exactly one turn later, so a reach Tea always catches the guest who met the gap. Worse, the guests in range drain the refill on the turn it lands, so a reach Tea goes from 2 serves every 3 turns to 2 every 2. **Reach erases the Traveler's lesson** (Stock and Restock timing) instead of adding a solution: in round 3 the hungry crowd was flawless with best play in every seed under mix.

With Restock 3 the Tea is empty for two turns and reach covers one of them, so misses still happen, hangry still bites, and the player chooses between reach, a bigger Tea and timing. In round 3 reach helped in 90% of hungry-crowd seeds under mix_r3 (1.30 Rep lost without it, 0.25 with it) without solving the group.

A Stone gains far less from reach: with back-to-back guests it is seat-limited (one guest per 3 / 2 / 1 turns), and reach adds no seats. In the hungry crowd every optimal line put reach on the Tea in 90% of seeds (mix_r3); in the playful crowd every optimal line put it on the Stone in 25%.

---

## The reach card as a teaching tool

Judged on what it teaches, not on raw strength (Pern Jie: Night 1 should be solvable; strength is tuned with numbers).

**What it teaches:**
- **The entry rule,** by making one visible exception to it (guests enter only the stall behind their tile).
- **Stock and seat timing:** it catches guests who pass while a Tea is empty or a seat is busy.
- **Tall vs wide:** reach pays more on a bigger stall, which ties the card to Merging.

**Decisions it adds:**
- Which stall and slot to attach it to, and when to play it (it costs a build turn).
- Whether to reach the good-spot stall.
- The Pilgrim: reach widens a fresh stall's window, so the guest ahead may take it first, or it lets the Pilgrim step in a tile early and be first.
- The Child: a reach Stone behind the Child's landing tile cancels the skip.

**Decisions it removes:** spacing Teas so their gaps fall on non-Food guests; part of the Child's Stone-spacing puzzle.

**Hangry salvage is still good teaching,** provided hangry counts only the stall behind the Traveler's own tile:
- The player sees +1 Food as the Traveler passes the empty Tea; a tile later the Traveler enters the refilled Tea anyway.
- On a T1 Tea the salvage only cancels the +1, so the Traveler is 1 Food worse off than if it had been fed on time. On a T2 or T3 reach Tea it comes out +1 or +2 ahead.
- Two clear lessons: preventing the miss (Stock, timing) beats recovering from it, and recovery pays more on a merged Tea.
- A less visible case: a guest can also enter from the tile *before* the stall, drain the Tea a turn early and move the gap. Showing the reach range on hover would help.

**Rules the card needs (decided wording "Guests 1 tile away can enter too"; the details below are suggestions):**
- "Once each", or one Tea becomes three visits per guest.
- An entry order when a guest can reach two stalls (the study used: own tile, then ahead, then behind).
- If built on the shared area radius, radius 1 around a slot also covers the next lane's walkway on 2–3 lane streets, and Conch's +1 range would widen it. Decide whether that is wanted before Act 2.
- Enhancements today are applied to deck cards in the Hub, so a card attached to a stall on the board is a new card kind (or a spell granting a Night-long skill).

---

## Food vs Joy: does the package bake in an imbalance?

**Per turn, no. Per visit, yes,** and per visit is what bites, because each guest passes each stall once and the lane has 6 slots.

With guests arriving back to back, one stall delivers (per visit / per turn):

| Tier | Barley Tea (package) | Stone Stacking |
|---|---|---|
| T1 | 1 / 0.67 (0.50 with Restock 3) | 2 / 0.67 |
| T2 | 2 / 1.33 (1.00 with Restock 3) | 2 / 1.00 |
| T3 | 3 / 2.00 (1.50 with Restock 3) | 2 / 2.00 |

Per turn = Fulfillment × the share of back-to-back guests served: Stock ÷ (Stock + Restock − 1) for Stocked stalls, min(1, seats ÷ duration) for Service stalls. The study compared the mix at Restock 2; the Restock 3 figures in brackets were computed for this doc with the same formula.

**Across the pool the split already exists** (numbers from `data/stalls/`):
- **Food Commons scale per visit** (Oden 2/3/4, Smelly Tofu 3/4/5, Sushi 3/4/5 pieces) and also per turn (Pickles, Red Bean by Stock; Mooncakes, Spicy Skewers by Restock).
- **Joy Commons all scale per turn** (Footbath by duration, Paper Boats and Teahouse by seats) and serve at most 2 per visit. Zen Garden's per-visit bonus is conditional (debuffed guests). The unconditional per-visit Joy scalers are Rare or Epic: Silk Market 2/3/4 and Spirit Medium 1/2/3; Ghost Stories serves 4 at every tier.
- At T3, Food and Joy Commons are about even per turn: about 2.0 for Spicy Skewers, Stone Stacking, Footbath and Paper Boats.
- **Joy carries hidden costs:** a seated guest loses (duration − 1) moves and bunches up at later 1-seat stalls; Food has Delivery to refill Stock, and Joy has nothing that frees a seat.

**The level data is Joy-heavy from Night 2.** Expected need per Night, weighted by group:

| Night | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Food (study, before the package) | 8.9 | 9.3 | 13.3 | 5.1 | 10.5 |
| Joy (study, before the package) | 8.9 | 11.6 | 12.8 | 22.3 | 17.4 (+ Tengu's Joy 10) |
| Food (recomputed for this doc from the package data) | 9.5 | 10.7 | 14.2 | 5.1 | 10.5 |
| Joy (recomputed for this doc from the package data) | 9.5 | 13.0 | 13.7 | 22.3 | 17.4 (+ Tengu's Joy 10) |

(The Night 2–3 rise comes from the Pilgrim's 3/3, which also appears in `hungry_elders`, `dancing_moon`, `tasting_menu`, `samurai_raid` and `noble_caravan`.)

The big single needs are Joy too: Spider Lady 8, Lantern Bearer 5, Elder 4, Drunkard 4. At 2 Joy per visit those cost 2–4 stops; the biggest Food needs (Samurai 4, Peddler 4) take 1–2.

**So the package doesn't create the asymmetry; it extends one the pool and level data already have.** Food becomes "fewer, bigger stops" and Joy "more, faster stops", which makes Joy the harder need for big guests. Even on Night 1, Traveler Food 3 fits a T3 Tea exactly, while Child Joy 3 against Stone's 2 always wastes 1 and needs 2 stops.

**What would keep the two needs comparable (suggestions, not decided):**
1. Keep per-turn delivery per card close at each tier across the two needs.
2. Give each need both paths at Common. Food already has both; **Joy needs a Common per-visit scaler.** The unbuilt Charms idea (a Tamer card since 2027-01-02, see [content-backlog.md](content-backlog.md#charms)) could be that: a mirror of Barley Tea.
3. Size Joy needs to Joy's 2-per-visit grain (multiples of 2), or accept that Joy guests take more stops. Not on Night 1: Child Joy 4 made the playful crowd lose 2 Reputation in every seed.

Making the starters themselves symmetric doesn't work: both on speed was the old data, under which wide always won; both on value (option c) kills the Stone's Merge decision (playful crowd 0%).

---

## Counter-arguments

- **The board shape is still a per-group recipe.** "Merge the main need into one T3 stall far down the lane, put reach on it, spread the other need" is optimal in 85–100% of seeds. What changes from run to run is placement and timing, not whether to Merge.
- **It leans on feng shui and the reach card,** neither built yet. Until they are, Night 1 runs the new numbers without them, which the study did not test. (The test without them was dropped by decision; other heroes will get their own help.)
- **Restock 3 weakens the Tea for every hero on every Night,** including Nights and heroes without reach.
- **Pilgrim 3/3 is global:** it also raises the Food and Joy needs of five Night 2–3 groups.
- **The rule players are crude,** so the real decision gap is smaller than round 4 suggests, and the seed counts are small.
- **A first-shop Oden** made the Food side of old-data Night 1 flawless in round 2; the pre-Night-1 shop is still an open decision.

---

## Follow-ups (open, not decided)

Per Pern Jie, later Commons can be tuned after Night 1 works, so these did not drive the package:
- **Spicy Skewers T2 vs Barley Tea T2:** Tea T2 is now Fulfillment 2, Free, Stock 2, Restock 3; Skewers T2 is Fulfillment 2, Fee 1, Stock 2, Restock 2 plus 4 Numb. Check that neither is strictly better.
- **Pickles and Red Bean vs Barley Tea:** they shared the Tea's old chassis (Fulfillment 1, Stock 2/3/4, Restock 2). Tea now scales on Fulfillment with Restock 3, so the catalog's "same chassis" note no longer holds; recheck the three as a group.
- **A Common per-visit Joy scaler** (e.g. the backlog's Charms), with Joy needs sized to the 2-per-visit grain.
- **The reach card's details** (entry order, "once each", multi-lane reach, how it attaches) when it is built.
- **Re-run this study** once the reach card, feng shui and the guest abilities are built, against the real engine.

---

## Changelog

- 2027-01-01: created. Records the Night 1 study (four model rounds), the approved package (Pern Jie) and what remains unbuilt or open.
- 2027-01-02: the Charms suggestion points to its [content-backlog.md](content-backlog.md#charms) row (a Tamer card since 2027-01-02) instead of the Hustler's opening-level note. Docs only.

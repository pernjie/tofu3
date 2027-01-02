# Content backlog

**This is the only list of unbuilt content.** It covers every card and content idea that is not in `data/` yet: stalls, relics, spells, guests, bosses, Beasts, Imps, enhancements, statuses that are still ideas, Hub and shop systems and perks, and keywords. Built content is in [content-catalog.md](content-catalog.md), and that doc is built-only: it mirrors `data/`. Design rules (the [Core Design Principles](archetypes-and-themes.md#core-design-principles), the [Naming Standard](archetypes-and-themes.md#naming-standard), [category rules](archetypes-and-themes.md#category-rules), motif families) live in [archetypes-and-themes.md](archetypes-and-themes.md), and player-facing words follow [glossary.md](glossary.md).

**Rules**
- **No other doc lists unbuilt cards.** Other docs link here. Put a new idea in [Ideas](#ideas), with a dated note.
- **When a decision is made, the row moves to the right bucket** and gets a dated line in its Decision note. Don't delete rows: a rejected idea moves to [Cut](#cut) with its reason.
- **When a card ships, its row leaves this doc** and the card gets a row in [content-catalog.md](content-catalog.md) (same commit as its JSON).
- When a row needs long reasoning, keep a short note in the row and put the reasoning in [Design notes](#design-notes) under the card's name.

**Buckets**
1. **[Slice 1](#slice-1):** locked for the Act 1 vertical slice ([slice-1-plan.md](slice-1-plan.md)) and not built yet.
2. **[Confirmed for later](#confirmed-for-later):** kept by a decision, but not in Slice 1 (or the slice isn't decided).
3. **[In discussion](#in-discussion):** the designer is weighing it now. "Slice 1 candidate" marks a row that may join Slice 1.
4. **[Ideas](#ideas):** logged but not reviewed under the current heroes.
5. **[Cut](#cut):** rejected, one line each, kept for the record with the reason.

Within each bucket, rows are grouped by owner: Hustler, Tamer, Monk, Neutral, Unassigned.

**Columns**
- **Name:** a backlog name. It is a proposal until the card ships (see the [Naming Standard](archetypes-and-themes.md#naming-standard)).
- **Type:** stall (and its model or need where known), relic, spell, Imp, guest, boss, Beast, enhancement, status, keyword, Hub or shop system, or "golden payoff" (an archetype's payoff card, see [golden payoffs](archetypes-and-themes.md#neutral-and-shared-backlog)).
- **Owner:** Hustler / Tamer / Monk / Neutral / Unassigned. **Tamer** and **Monk** are heroes 2 and 3 (decided 2027-01-02, 4:31 PM; [opening-level.md, The split](opening-level.md#the-split-decided)). Their rows come from the old hero pools.
- **Mechanic:** one line, as written in its source. Legacy numbers were real-time: read "every 3 s" as "each turn" and a radius as "within N tiles" (the shared grid radius, `CLAUDE.md` Board System).
- **Source:** `v1` = the Unity build (`pernjie/tofu`), with its v1 name; `v2` = the Godot 4.4 build (`pernjie/tofu2`); `v3` = this repo's docs (which one is named) or a new proposal; `Claude proposal (chat)` = suggested in a design chat and in no doc before 2027-01-02.
- **Decision note:** dated and short. "Old: adapt / port / open / idea" is the row's status in the old hero backlog tables ([archetypes-and-themes.md](archetypes-and-themes.md#heroes) before 2027-01-02). "Kept 2026-12-27" is the legacy review's blanket keep.

**How rows were bucketed (2027-01-02).** The old hero backlogs (Hustler, Tamer and Monk tables) were declared "reference only, not binding" on 2027-01-01 ([opening-level.md](opening-level.md#hero-redesign-from-scratch)). So their unbuilt rows are **Ideas**, with their old status in the note, unless a decision since then says otherwise (most of those decisions came on 2027-01-02). The old hero-level locks (the Zodiac Rondel, the Nian → Happy Nian arc, the Pure Land and the Karma hero relic) were brought in as fleshed-out Ideas on 2027-01-02 (4:31 PM). The Neutral and shared backlog is not a hero backlog, so its card-level decisions stand: its kept items stay **Confirmed for later** (2027-01-02, 4:31 PM), except Rice Wine, whose owner is now the Tamer (4:33 PM). The nine v1 stalls and decorations that were never logged were first logged as Ideas for review; the designer then decided them (2027-01-02, 3:36 PM and 3:44 PM; the later call wins): Scroll Archive is **Confirmed for later** (Tamer); Theatre (as Dinner Show), Windchimes, Bubble Tea Mascot (as Welcome Tea), Cat Statue and Mushroom World (as Forgetting Soup) are **In discussion**, with the new Spring Rolls appetiser row from Seaweed Snack; Bento Station, Seaweed Snack and Sake Bar are **Cut**. Cat Cafe moved from Confirmed for later to In discussion the same afternoon. At 3:50 PM Fried Tentacles (now Mochi Toss) became **Confirmed for later** (Hustler, a confirmed direction: the Cat build's main enabler); Nap Pods is still an Idea.

**Hustler shop today (2027-01-02):** 7 stalls (Oden, Sushi, Roasted Chestnuts (Neutral), Unagi, Hotpot, Festival Drum, Portraits). The target is **about 16** (Pern Jie 2027-01-02). The approved Hustler Slice 1 pool (12 Hustler stalls in three packs, 2027-01-02) is in [Slice 1 / Hustler](#hustler).

---

## Conflicts to resolve

The designer settles these. Each item gives both sides and where each is written; the backlog doesn't pick one. A settled conflict leaves this list: its decision goes into the rows and notes it touches, and into the [Changelog](#changelog).

1. **Matchmaker's owner.** It sits in the old Monk backlog (Karma pillar, [archetypes-and-themes.md](archetypes-and-themes.md#monk-3-the-way-of-emptiness) before 2027-01-02). Today's decision: keep it, owner open between Hustler and Monk. The owner here is "Monk (open: Hustler or Monk)".
2. **Fortune Slips' Bad Fortune.** The 2026-12-27 rework, locked as a backlog proposal ([archetypes-and-themes.md, Rubric and card decisions](archetypes-and-themes.md#rubric-and-card-decisions-2026-12-27-follow-up)), says Bad Fortune applies **2 Bewitched**. Today's proposal (2027-01-02) is "the guest **loses 2 Coins**", since Bewitched is the Tamer's.
3. **Gift Wrap vs the base shop.** The old Hustler backlog had Gift Wrap as a Hustler shop perk (offers pre-enhanced for +1 Price, "v1's default shop"). Since f5ec81d (2027-01-02), the **base shop does this for every hero** (pre-enhanced stalls at +1 Jade, [shop-system.md](shop-system.md#pre-enhanced-stalls)). It's bucketed In discussion ("possibly redundant"). Cut it, or redefine it as a Hustler upgrade of the base rule?
4. **Shop weighting and bans vs "the shop never weights offers".** The Monk's Karma hero relic row says "the design doc adds shop weighting and bans", and the Shop bans row (Ideas, Monk; from the design doc's [RNG mitigation](design-doc.md#rng-mitigation) and Monk Frog lists, removed there 2027-01-02) proposes "ban cards from appearing in the shop, or adjust shop weighting". The 2026-12-31 decision says "the shop never weights offers toward an archetype the player is building" ([golden payoffs](archetypes-and-themes.md#neutral-and-shared-backlog)). Does a player-chosen ban or weighting count as the forbidden weighting?
5. **Queasy and Unwinding.** The legacy sweep rejected them ([Discarded / Left Behind](archetypes-and-themes.md#discarded--left-behind): "vague or no v3 hook"). But the design doc's status table parked them until 2027-01-02, and its open question still asks what "healthy, queasy, unwinding" do ([design-doc.md](design-doc.md#open-questions)). Healthy was also retired with the enhancement on 2027-01-02. They're bucketed **Cut**. Clear the design doc's open question, or revive them?
6. **Corrupted monk.** The sweep rejected the v1 Corrupted Monk enemy because it "breaks the Monk framing" ([Discarded](archetypes-and-themes.md#discarded--left-behind), tone rules). The design doc's one-liner ("every X turns, reset 1") was then re-logged in Future guest ideas (2026-12-28). It's bucketed **Ideas** (the more conservative bucket). Cut it, or keep the mechanic under another name?
7. **Nap Pods: built or not?** The design doc's build status marks "Rest pods (delay until midnight)" as **Built** (as Teahouse). But the shipped Teahouse doesn't hold guests. v1 Nap Pods held guests until Midnight and then released them (the 2027-01-02 v1 sweep). It's logged as an **Idea**.
8. **Lantern names.** The motif rule says to avoid more lantern-named cards, with the one exception of Lanterns, whose lanterns are the enhancements ([Mechanical subthemes](archetypes-and-themes.md#mechanical-subthemes--reserved-motifs)). Lantern Riddles was cut today for that reason. But the golden payoff **Lantern Festival** (2026-12-31) uses the name, and the glossary's optional idea "Enhancement → Lantern" ([glossary.md](glossary.md#optional-ideas-not-chosen-not-locked)) would rename the card type to the Lanterns stall's word. Rename Lantern Festival? Drop the glossary idea?

---

## Slice 1

Locked for the Act 1 vertical slice and not built yet. Tracked in [slice-1-plan.md](slice-1-plan.md) (Interest and Hold in its [Between-Night Hub](slice-1-plan.md#between-night-hub-minimal-slice-1-twist)). The slice was reopened on 2027-01-02 (4:31 PM): the 2026-12-27 lock's "festival games out of Slice 1" is superseded.

### Hustler

**Hustler Slice 1 pool (approved by the designer, 2027-01-02).** Three synergy packs: **Coins**, **Restock** and **Cats**. The pool is 6 Food and 6 Joy Hustler stalls plus the Hustler relics below. Neutral cards (Roasted Chestnuts, Gourd, Money Toad, Conch, the neutral spells and enhancements) stay in the pool regardless. The unbuilt cards are the rows in the table below (moved here 2027-01-02 from Confirmed for later and In discussion); the built ones are in [content-catalog.md](content-catalog.md). Stats of the unbuilt cards are still to be designed, and every card in the pool will be rebalanced.
- **Food (6):** Oden (built; Coins drain), Hotpot (built; Coins drain), Banquet (Coins payoff), Mochi Toss (the Restock + Cats bridge), Noodles (Restock payoff), Unagi (built; Restock).
- **Joy (6):** Festival Drum (built; Coins + Cats: it pays summoned Cats), Ring Toss (Coins pump), Portraits (built; Coins payoff), Toys (Restock), Cat Cafe (the Cats source; its need is **Joy**), Prawn Fishing (the designer's call; no pack).
- **Relics:** Coins: Beckoning Cat, Red Envelope (both built). Restock: Magic Brush (built), the fresh-restock relic, Treasure Bowl (**a relic**; this settles its stall-or-relic question). Cats / area: Cat Statue, Fireworks (built), Windchimes.
- **Sushi leaves the Hustler Slice 1 pool:** it fits no pack, and it shares Smelly Tofu's numbers ([audit N6](content-catalog.md#near-duplicate-chassis-same-numbers-different-skill)). Its data isn't changed yet (it is still `hero_id: "hustler"`, so today's Hustler shop still offers it). **Open question:** should it become a neutral card?
- **Later slice (noted only; no bucket moved):** the enhancement pack (Lanterns, Bao Shop, Dumplings); Welcome Tea (open question: a Cat whose only need is 1 Food could Ascend on arrival); Private Show; Fortune Slips.

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Interest | Hub perk (Hustler Market) | Hustler | Night end: +1 Jade per 5 Jade held, max +2. **Shines:** holding 10 Jade (the Hustler starts with 10) for +2 a Night. **Trap:** saving while the shop offers the card the next Night needs | v1, v2 (v1 coded an interest rate, then switched it off; no record why) | 2026-12-27: locked for Slice 1 (the Hub's minimal Hustler twist). 2027-01-02: not built (no interest code in `src/`). Passive vs relic: [open question 2](archetypes-and-themes.md#open-questions) |
| Hold | Hub perk (Hustler Market) | Hustler | Keep one shop offer for the next shop. **Shines:** a key card you can't afford yet, with Interest. **Trap:** holding a card instead of buying what keeps you alive tonight | v1 Freeze | 2026-12-27: locked for Slice 1. 2027-01-02: not built (shop state resets every visit, [shop-system.md](shop-system.md)) |
| Toys | Stall (Stocked Joy) | Hustler | The guest carries a toy that fulfills 1 Joy each turn for 2 turns. The ticks are **status fulfillments, not serves**: no Bright Star bonus on the ticks, and each tick is its own fulfillment for Snacking, Refreshed and Warm | v1 Toy Store (and its Toy keyword) | 2027-01-02: Hustler, **confirmed direction, Slice 1 candidate** (In discussion). 2027-01-02 (4:31 PM): Slice 1 reopened; the 2026-12-27 'festival games out of Slice 1' lock is superseded. Moved from In discussion to Slice 1. Stats not set. See [Design notes](#toys). 2027-01-02 (the Hustler Slice 1 pool, approved): the **Restock** pack |
| Prawn Fishing | Stall (Joy) | Hustler | 2 / 4 / 6 casts; each cast has a 50% chance to also catch 1 Food. A dual-need combo, **not** a Sushi clone | v1 Prawning Station | Old: port. 2027-01-02: Hustler, **Slice 1 candidate** (In discussion). 2027-01-02 (4:31 PM): Slice 1 reopened; the 2026-12-27 'festival games out of Slice 1' lock is superseded. Moved from In discussion to Slice 1. Fee and Stock not set. 2027-01-02 (the Hustler Slice 1 pool, approved): stays in the pool by the designer's call, in **no pack** |
| Banquet | Stall (Food) | Hustler | Fulfillment 4, Fee 3. Only guests with 3+ Food left may enter | v1 Fine Dining | Old: adapt. 2027-01-02: keep (confirmed). 2027-01-02 (the Hustler Slice 1 pool, approved): **moved to Slice 1** from Confirmed for later, the **Coins** pack (Coins payoff). Stats still to be designed; every card in the pool will be rebalanced |
| Ring Toss | Stall (Joy) | Hustler | Each Fee goes into a prize pot on the stall. Each serve has a chance that the guest wins the pot back as Coins (v1: 30 / 15 / 5% by tier as the pot grows). Guest-side prizes only: the player never stakes Jade | v1 Slot Machine (re-skinned; no gambling framing) | Old: adapt. 2027-01-02: keep (confirmed). 2027-01-02 (the Hustler Slice 1 pool, approved): **moved to Slice 1** from Confirmed for later, the **Coins** pack (Coins pump). Stats still to be designed; every card in the pool will be rebalanced |
| Mochi Toss | Stall (Stocked Food; the Cat build's main enabler, a restock bridge) | Hustler | *Mochi-maki*: fresh mochi thrown into the crowd, as at a roof-raising ceremony. Each Restock is a toss: each time it finishes restocking, guests nearby who still need Food get 1 / 2 / 3 Food, free (v1: within 1 tile; Fulfillment 1, Fee 1, Stock 4). The toss is no serve, so it needs no Coins: it still feeds Cats (summoned, 0 Coins, need 1 Food, a 1-Joy area burst on Ascend) | v1 Fried Tentacles (Angry Bull); design doc "on-restock effects: tentacles" (its design doc lines were removed 2027-01-02 for this row) | 2027-01-02: logged (Ideas, Unassigned; borderline: only in the design doc until then). 2027-01-02 (3:50 PM): **Hustler, confirmed direction**, confirmed for later, as the Cat build's main enabler and a restock bridge. v3 stats and range not set. Roasted Chestnuts' Snacking was proposed as a second Cat Food route but doesn't work on Cats (no Joy need; open question, 4:31 PM): see [Design notes](#cat-cafe-and-cat-statue). 2027-01-02 (the Hustler Slice 1 pool, approved): **moved to Slice 1** from Confirmed for later, the **Restock** and **Cats** bridge. Stats still to be designed; every card in the pool will be rebalanced. 2027-01-02 (8:56 PM): **renamed Mochi Toss** (was Fried Tentacles; the designer: "tentacles was always a weird one"). Same mechanic, rethemed as *mochi-maki*: each Restock tosses fresh mochi to nearby guests who still need Food, free, Cats included. The v1 source credit stays 2027-01-02: **model built** (`assets/models/stall_mochi_toss.glb`, `tools/blender/build_stall_mochi_toss.py`; look approved by the designer): a big banded wooden mortar with dough pulled up round an upright T-shaped mallet (kine), a mochi-blossom branch (mochibana), a tipped basket of big red, white and green mochi (the stock), a short red-and-cream curtain over the lamplit back wall. Not wired: it goes into `StreetModels.STALL_MODELS` (`kind` "tofu", `steam` "wisp") once the stall exists |
| Noodles | Stall (Stocked Food) | Hustler | The first serve after a Restock counts double. Base Stock must be 2+ | v1 Noodle Shop; design doc Angry Bull ("first item after a restock has double value") | Old: adapt ("while this stall restocks, its serves are ×2"). 2027-01-02: keep (confirmed), with the new rule. Its enabler: the fresh-restock relic (In discussion). See [Design notes](#noodles-and-the-fresh-restock-relic). 2027-01-02 (the Hustler Slice 1 pool, approved): **moved to Slice 1** from Confirmed for later, the **Restock** pack (Restock payoff). Stats still to be designed; every card in the pool will be rebalanced |
| Fresh-restock relic (unnamed) | Relic | Hustler | Stalls run on lower Stock but restock faster (v1 Fresh: "faster restock, Restock amount −1"). The enabler for Noodles | v1 Fresh (an enhancement) | 2027-01-02: logged as its own row, In discussion. Numbers not set. See [Design notes](#noodles-and-the-fresh-restock-relic). 2027-01-02 (the Hustler Slice 1 pool, approved): **moved to Slice 1** from In discussion, the **Restock** pack (a Restock relic; still unnamed). Stats still to be designed; every card in the pool will be rebalanced |
| Treasure Bowl (聚宝盆) | Relic (Restock golden payoff) | Hustler | Whenever a stall within 1 tile restocks, it restocks again (doubles, doesn't loop) | v3 (golden payoffs, 2026-12-31) | 2027-01-02: Hustler restock, In discussion. Open: stall or relic. 2027-01-02 (the Hustler Slice 1 pool, approved): **moved to Slice 1** from In discussion, the **Restock** pack. Stats still to be designed; every card in the pool will be rebalanced. **Settled: a relic**, not a stall (the open stall-or-relic question is closed) |
| Cat Cafe | Stall (Joy) | Hustler | Spawns Cats from the cafe itself (reuse the Cat Lady's Cat model). Supports the AoE build (the Cat's Ascend: +1 Joy to guests within 1 tile) | v1 Cat Cafe (its ideas shipped as the Cat and Cat Lady guests); design doc Fat Cat "Cat guest" | 2027-01-02: new Hustler stall, confirmed direction (was Confirmed for later). 2027-01-02 (3:44 PM): discussed again, so In discussion: one of two Cat sources for a Cat build (with Cat Statue), which the designer likes. Cats have 0 Coins, so they can only use Free stalls; today's Hustler shop has no Free Food stall. 3:50 PM: Mochi Toss (Confirmed for later) is the Cat build's main enabler; Roasted Chestnuts (with a Coin source) was proposed as a second route. 4:31 PM: that Cat-to-Cat chain **doesn't work** (Cats have no Joy need, so Snacking never fires on them): an open design question. Stats and spawn rule not designed. See [Design notes](#cat-cafe-and-cat-statue). 2027-01-02 (the Hustler Slice 1 pool, approved): **moved to Slice 1** from In discussion, the **Cats** pack (the Cats source stall). Stats still to be designed; every card in the pool will be rebalanced. Its need is **Joy** (it serves Joy; the Cats it spawns still need only Food) |
| Cat Statue | Relic | Hustler | Night start: adds Cats to the queue. v1: every 6 s, turned a guest within 1.5 (not mid-service) into a Cat | v1 Cat Statue (never loaded in v1) | 2027-01-02: logged for review (Ideas). 2027-01-02 (3:44 PM): the amplifier idea is rejected; Hustler relic, In discussion, the second Cat source beside Cat Cafe. Cats have 0 Coins, so they can only use Free stalls (route: Mochi Toss; the Roasted Chestnuts chain doesn't work, an open question, 4:31 PM). Its queued Cats get Welcome Tea (3:51 PM). How many Cats not set. Queued Cats write into the queue: 2027-01-02 (4:31 PM), **fine for the Hustler** (thematic; Beckoning Cat is the precedent). See [Design notes](#cat-cafe-and-cat-statue). 2027-01-02 (the Hustler Slice 1 pool, approved): **moved to Slice 1** from In discussion, the **Cats** pack (a Cats source relic). Stats still to be designed; every card in the pool will be rebalanced |
| Windchimes | Relic (Rare) | Hustler | Guests within 1 tile stop for 1 turn, once each, so guests clump for AoE. v1: guests within 0.5 were Lulled (0.75× speed) | v1 Windchimes (Fat Cat) | 2027-01-02: logged for review (Ideas). 2027-01-02 (3:36 PM): In discussion as a Hustler AoE relic, Rare. Risk: clogging. The old sweep rejected it by name (speed tweaks read as noise) and rejected Stunned. 2027-01-02 (4:31 PM): OK as a **new job, clumping guests** (not the rejected Stunned); stays In discussion. 2027-01-02: the stop can reuse the built **hold** (the generic `hold` skill behind the Usher's Waiting status: a guest status that grants it doesn't move, no Lost roll, no Moved; [game-loop.md](game-loop.md), "Waiting at a full stall"): a `time` status with 1 stack, applied once per guest. Open for its design: whether a held guest at a stall should pass it again each turn (today a guest that stays on a tile tries and passes its stall each turn). 2027-01-02 (the Hustler Slice 1 pool, approved): **moved to Slice 1** from In discussion, the **Cats / area** pack (it clumps guests for area effects). Stats still to be designed; every card in the pool will be rebalanced |

### Tamer

*None.*

### Monk

*None.*

### Neutral

*None.*

### Unassigned

*None.*

---

## Confirmed for later

### Hustler

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Dumplings | Stall (Food) | Hustler | +1 Fulfillment per other Dumplings on the street. Copies compete with Merge, which is the puzzle | v1 Themed Cafe (same-name scaling) | Old: adapt. 2027-01-02: keep (confirmed). It wants synergies such as a Franchise playstyle. Which slice isn't decided. 2027-01-02 (the Hustler Slice 1 pool): not in Slice 1. Noted for a later slice as the **enhancement pack** (Lanterns, Bao, Dumplings); bucket unchanged |
| Lanterns | Stall | Hustler | Grants lanterns (enhancements) to other stalls. The lantern name is earned because enhancements show as diegetic lanterns on stalls | v1 Lantern Stall | 2026-12-27: rescued from Discarded. 2027-01-01: moved from Neutral to Hustler. 2027-01-02: keep (confirmed). The old "once v3 has 6+ enhancements" gate is met (12 built). Lantern Riddles was cut as the same idea. 2027-01-02 (the Hustler Slice 1 pool): not in Slice 1. Noted for a later slice as the **enhancement pack** (Lanterns, Bao, Dumplings); bucket unchanged |
| Bao Shop (placeholder name) | Stall (rulebreaker) | Hustler | Eats enhancements to scale. Theme: fillings | v1 Bao Shop | 2027-01-01: a rulebreaker, moved to Hustler. 2027-01-02: keep (confirmed). The Bao theme is fillings; the Wishing Tree theme is KIV. Rename on port ("Shop" breaks the Naming Standard). Hook: it reads `StallInstance.enhancements` ([guide-creating-enhancements.md](guide-creating-enhancements.md)). 2027-01-02 (the Hustler Slice 1 pool): not in Slice 1. Noted for a later slice as the **enhancement pack** (Lanterns, Bao, Dumplings); bucket unchanged |
| Street Opera | Stall (Joy, rulebreaker) | Hustler | Adjacent copies merge into one wider stage: the model expands across the neighbouring slots instead of standing as separate stalls. Old text: Fulfillment +1 per guest inside; Capacity grows with each adjacent copy | v1 Big Stage (a Monk Frog stall) | 2026-12-31: intended direction. 2027-01-02: confirmed for later, not Slice 1. Rules and stats not designed. See [Design notes](#street-opera) |
| Riddles (retheme of v1 Escape Room) | Stall (Service Joy) | Hustler | Fulfillment 4 / 6 / 8, −1 per serve until the Night ends (so 4, 3, 2, 1, then 0 at T1). v1: Cap 1, Fee 1. The mirror of Rice Wine | v1 Escape Room (a Monk Frog stall) | 2027-01-02: confirmed, Hustler. It needs a retheme (too modern). Idea: the more people know about it, the less fun it is. Name options: **Riddles** or **Magic Tricks** (lantern names are reserved). 2027-01-02 (3:36 PM): re-confirmed, Hustler; the retheme is still pending. 2027-01-02: the retheme name is **Riddles** (Magic Tricks is dropped, so it doesn't clash with the Magic Brush relic). The more guests have heard a riddle, the less fun it is. Distinct from the cut Lantern Riddles (a lantern riddle game; lantern names are reserved) |

### Tamer

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Charms | Stall (Stocked Joy) | Tamer | The guest gets a charm. **Peace:** no Reputation loss if the guest drifts back. **Prosperity:** the guest can always afford Fees. **Protection:** ignores the next debuff (one charge). The charm type rotates each turn while the card is in hand or the shop, and locks when placed; a Merge keeps the locked charm | v1 Charm Workshop (Peace, Prosperity, Protection *omamori*) | Old: adapt (Tamer Beasts row, "could be Neutral"). 2027-01-02: **Tamer, confirmed for later**, all 3 charms kept. This settles [opening-level open decision 1](opening-level.md#open-decisions) and [open question 15](archetypes-and-themes.md#open-questions). See [Design notes](#charms) |
| Yakitori | Stall (Stocked Food) | Tamer | **Aura (1):** adjacent stalls are **Smoky** (+1 Restock turn on Stocked Stalls, +1 Duration on Service Stalls). Needs a new Smoky status. Fee, Fulfillment, Stock and rarity not set | v3 (2026-12-27 rubric decisions) | 2026-12-27: locked as a backlog proposal. 2027-01-02: Tamer, confirmed. 2027-01-02 (4:31 PM): stays Confirmed for later (the other old locks became Ideas). A second stall-debuff aura beside Smelly Tofu, so Blacksmith has a build-around role. See [Design notes](#yakitori-and-smoky) |
| Stargazing | Stall | Tamer | The source stall of the Celestial enhancement (it grants Celestial). A Midnight synergy stall. Its own serve isn't designed | v1 Moon Well | 2026-12-27: kept (Neutral review); renamed from Star Well (name the activity). 2027-01-02: owner **Tamer** (Midnight synergy stall). "Moon" is reserved for Midnight effects, hence "Star". 2027-01-02 (4:31 PM): stays Confirmed for later (the Neutral review's decisions stand) |
| Celestial | Enhancement | Tamer | +1 / 2 / 3 Fulfillment; Capacity set to 1 | v1 Moon Well's celestial enhancement | 2026-12-27: kept with Stargazing. 2027-01-02: goes with Stargazing (Tamer). 2027-01-02 (4:31 PM): stays Confirmed for later. The design doc's "moon well that grants celestial enhancements" is this row |
| Scroll Archive | Stall (Service Food; the Tamer's final payoff) | Tamer | v1: Fulfillment 1. The guest pays all their remaining Coins (so anyone can afford it) and gains v1 Bewitched (anything a beast fulfils for them is doubled); Duration shrinks by tier. v3 rules not set | v1 Scroll Archive (Angry Bull) | 2027-01-02: logged for review (Ideas). 2027-01-02 (3:36 PM): owner **Tamer**, confirmed for later as the Tamer's final payoff. The old sweep rejected it on tone ("punish poor guests"), and v1 Bewitched is v3's Trance, not v3's Bewitched. 2027-01-02 (4:31 PM): stays Tamer, Confirmed for later; **tone question deferred** (whether v1's "pays all remaining Coins" comes back). Close to Palm Reading (a Coin-based Fee) |
| Rice Wine | Stall (Food) | Tamer | Fulfillment +1 per serve, max 5; resets on restock. Pairs with the Drunkard | v1 Wine Bar (v1 started at 0 and gained +1 every 5 / 3 / 1 s while open) | Kept 2026-12-27 (Neutral review). 2027-01-02 (4:33 PM, correcting 4:31 PM): owner **Tamer** (was Neutral), stays Confirmed for later: the Tamer has more of the "big value" effects |

### Monk

*None.*

### Neutral

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Pagoda | Stall (rulebreaker) | Neutral | **No upgrade cap:** each upgrade adds a roof tier, so it stacks higher and higher on the 3D board. Upgrades carry across Nights | v3 | 2026-12-27: Decided. 2027-01-02: Neutral confirmed. 2027-01-02 (4:31 PM): stays Confirmed for later (the Neutral backlog's decisions stand). Check the name against the stall naming rule (a structure name) in the theme pass. See [Design notes](#pagoda) |
| Treasure Hall (placeholder name) | Stall | Neutral | Scales with the number of relics on the board | v1 Treasure Hall (counted decorations, which are v3 relics) | 2026-12-27: rescued for later. 2027-01-01: its own card, not an enhancement payoff. 2027-01-02: Neutral confirmed. Rename on port ("Hall" breaks the Naming Standard). 2027-01-02 (4:31 PM): stays Confirmed for later (the Neutral backlog's decisions stand) |
| Bottomless Jar | Relic | Neutral | Adjacent Stocked Stalls have a 50% chance not to use Stock | v1 Recycling Station | Kept 2026-12-27 (Neutral review). 2027-01-02 (4:31 PM): stays Confirmed for later (the Neutral backlog's decisions stand) |
| Snow Witch | Boss | Neutral | All stalls are Fulfillment 1; Snow Oni minions leave −1 miasma | v1 Snow Witch | 2026-12-27: keep all four v1 bosses (names may be revisited). A build-check boss. See [Design notes](#bosses). 2027-01-02 (4:31 PM): stays Confirmed for later (the Neutral backlog's decisions stand) |
| Giant Octopus | Boss | Neutral | Swallows the Arriving queue, then releases guests at its own current position as it moves down the street, ferrying them past the early stalls | v1 Angry Octopus | 2026-12-27: keep (clarified the same day). See [Design notes](#bosses). 2027-01-02 (4:31 PM): stays Confirmed for later (the Neutral backlog's decisions stand) |
| Bamboo | Boss | Neutral | Guests arrive poorer, then richer; minions raise Fees | v1 Bamboo | 2026-12-27: keep. It needn't stay bamboo-themed unless it ties to a bamboo motif (e.g. Bamboo Grove). 2027-01-02 (4:31 PM): stays Confirmed for later (the Neutral backlog's decisions stand) |
| Imperial Envoy | Boss | Neutral | Visits only Fee 3+ stalls; nearby guests can't enter stalls | v1 Jade Emperor's mechanics (the deity itself is cut) | 2026-12-27: keep. A build-check boss. Compare the design doc's Imperial emissaries guest (Ideas). 2027-01-02 (4:31 PM): stays Confirmed for later (the Neutral backlog's decisions stand) |
| Photographer | Guest | Neutral | A photo need; makes a stall Published | v1 Photographer | Kept 2026-12-27 (the three guests). A photo need would be a third need type; "Published" isn't defined. 2027-01-02 (4:31 PM): stays Confirmed for later (the Neutral backlog's decisions stand) |
| Martial Artist | Guest | Neutral | Arrives with 3 Parrying (a v1 stackable buff) | v1 Martial Artist | Kept 2026-12-27. Parrying isn't defined in v3. 2027-01-02 (4:31 PM): stays Confirmed for later (the Neutral backlog's decisions stand) |
| Patron | Guest | Neutral | Restores Reputation when served | v1 Kuroshin | Kept 2026-12-27; renamed from Kuroshin (tone) 2026-12-27. 2027-01-02 (4:31 PM): stays Confirmed for later (the Neutral backlog's decisions stand) |

### Unassigned

*None.*

---

## In discussion

### Hustler

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Fortune Slips | Stall (Joy) | Hustler | **Serve:** the guest draws an *omikuji*: 50 / 75 / 100% chance of **Good Fortune** (+2 Coins and +1 Fulfillment), otherwise **Bad Fortune**. Proposed 2027-01-02: Bad Fortune = the guest loses 2 Coins (was "apply 2 Bewitched"). At T3 Bad Fortune never fires. Fee and Fulfillment not set | v1 Lantern Wishing (a Monk Frog stall; renamed, lantern names are reserved) | 2026-12-27: reworked from a chance-of-Coins stall. 2027-01-02: Hustler, In discussion; Bewitched is the Tamer's (Conflicts 2). A fortune draw, never betting. See [Design notes](#fortune-slips). 2027-01-02 (the Hustler Slice 1 pool): not in Slice 1; noted for a later slice. Bucket unchanged |
| Palm Reading | Stall (Joy) | Hustler | Fulfillment 3; Fee = half the guest's Coins | v1 Palm Reading | Old: port. 2027-01-02: liked, In discussion. Open: does a 0- or 1-Coin guest paying 0 make it a Free stall (the Noble refuses Free stalls)? Rounding not set |
| Private Show | Stall (Service Joy) | Hustler | Fulfillment 6, but 1 when more than 1 / 2 / 3 guests are inside. Proposed starting point: Cap 2 / 3 / 4 against the "more than 1 / 2 / 3" threshold, Fee about 3, Duration 3 | v1 Lounge (it also reserved itself for bosses; its "drops to 1 when crowded" hook never ran in v1 code) | 2026-12-27: renamed from Private Room. 2027-01-02: liked, In discussion. See [Design notes](#private-show). 2027-01-02 (the Hustler Slice 1 pool): not in Slice 1; noted for a later slice. Bucket unchanged |
| Matcha | Stall (Food) | Hustler | **Serve:** restock 1 / 2 / 3 random Stocked Stalls | v1 Matcha House (a v1 Angry Bull stall) | Old: adapt. 2027-01-02: In discussion. The designer isn't sure it's fun; it may be more relic-like, and it overlaps Supply Cart |
| Gift Wrap | Shop perk | Hustler | Offers can arrive pre-enhanced for +1 Price | v1 (its default shop) | Old: port. 2027-01-02: In discussion, possibly redundant: the base shop has offered pre-enhanced stalls at +1 Jade since f5ec81d (Conflicts 3) |
| Dinner Show (proposed name; v1 Theatre) | Stall (Crowd Joy + Food) | Hustler | A Crowd stall: every seat must be full before the show starts, then every seated guest gets Joy + Food together (v1: Cap 3, Fee 3, 2 / 3 / 4 Joy and 2 / 3 / 4 Food) | v1 Theatre (Fat Cat's dinner show; not v1 Ancient Theatre, which became Ghost Stories) | 2027-01-02: logged for review (Ideas). 2027-01-02 (3:36 PM): Hustler, In discussion (liked). Proposed name Dinner Show, distinct from Street Opera. Stats not set. Close to Sumo Ring's Crowd chassis (each guest waits up to 3 turns), Matchmaker (waits for 2), Prawn Fishing and Fusion (dual need). 2027-01-02 (4:31 PM): the area-Joy proposal (guests within 1 tile outside also get 1 Joy) is **dropped**; the Crowd Joy + Food package is distinctive enough. See [Design notes](#dinner-show) |
| Spring Rolls (proposed name) | Stall (Food, appetiser) | Hustler | **Serve:** the guest's next Food serve is doubled, within a short time limit (about 2 turns) | v3 proposal 2027-01-02, from the cut v1 Seaweed Snack (Fat Cat) | 2027-01-02 (3:36 PM): Seaweed Snack is cut as is; the appetiser idea is logged In discussion (Hustler, Food). 3:44 PM: this rule. Open: reuse the Refreshed machinery (Teahouse's ×2, made Food-only, one-shot and timed)? With Sushi, does the whole course double (proposed: the whole serve)? Stats not set. See [Design notes](#spring-rolls) |
| Welcome Tea (proposed name; v1 Bubble Tea Mascot) | Relic | Hustler | Guests arrive with 1 Food or Joy fulfilled. v1 also gave Sugar Rush (faster movement); the speed boost is likely dropped | v1 Bubble Tea Mascot (an Angry Bull boss reward) | 2027-01-02: logged for review (Ideas). 2027-01-02 (3:36 PM): In discussion as a Hustler relic, rethemed as a welcome drink. Flag (3:36 PM): arrivals and needs may lean into the Tamer's lane. 2027-01-02 (4:31 PM): **fine for the Hustler** (thematic; Beckoning Cat is the precedent). Beside Beckoning Cat (guests arrive with +1 Coin). Name check: tea names are crowded (Teahouse, Barley Tea, Tea Master; Matchmaker left Tea Ceremony for that reason). 2027-01-02 (3:51 PM): it applies to **every guest arriving from the queue, including the Cats Cat Statue adds to it**; Cats summoned straight onto the street (Cat Cafe) don't get it, since they don't arrive from the queue. Not set: how it picks Food or Joy (a Cat's only need is 1 Food). 2027-01-02 (the Hustler Slice 1 pool): not in Slice 1; noted for a later slice. Bucket unchanged. **Open question:** a Cat's only need is 1 Food, so a Welcome Tea that fulfills 1 Food would make it Ascend on arrival (Cat Statue's queued Cats get Welcome Tea) |
| Dragon Turtle (proposed name) | Relic | Hustler | The Dark Star becomes a second Bright Star. A feng shui protection charm | v3 (designer proposal 2027-01-02) | 2027-01-02 (4:31 PM): proposed when Compass was cut as a duplicate of the built feng shui. One of opening-level's relics that strengthen the spots (Feng shui upgrades and relics, Ideas). Rarity and details not set |

### Tamer

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Forgetting Soup (proposed name; v1 Mushroom World) | Stall (Food; a Lost payoff) | Tamer | **Serve:** the guest's visited-stalls memory is reset, so it can enter stalls it has already been to again (an intended exception to one visit per Night). v1's walking backwards (Reminiscing) is dropped: that's Lost's job (the Tanuki's 25% charge). v1: Stocked, Fulfillment 2, Fee 2, Stock 2 | v1 Mushroom World (Fat Cat) | 2027-01-02: logged for review (Ideas). 2027-01-02 (3:36 PM): In discussion, needs a retheme; proposed name Forgetting Soup (a nod to Mengpo without naming her); likely Hustler. 3:44 PM: revisiting is useless without walking backwards, so the proposed owner is **Tamer**, as a Lost payoff. It breaks one visit per Night. 2027-01-02 (4:31 PM): the one-visit exception is **intended**: the Serve resets the guest's visited-stalls memory. See [Design notes](#forgetting-soup) |

### Monk

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Matchmaker | Stall (Service) + the placeholder guest | Monk (open: Hustler or Monk) | Cap 2; waits for 2 guests. The red thread of fate ties them: they become **Bonded** and share every fulfillment (rounded up). The placeholder `matchmaker` guest (no skills, in no pool) is the guest half of the pair | v1 Tea Ceremony and Soulbound | 2026-12-27: re-themed from Tea Ceremony; a planned [Thematic Synergy Pair](archetypes-and-themes.md#thematic-synergy-pairs). 2027-01-02: keep, In discussion; owner open (Conflicts 1). See [Design notes](#matchmaker) |

### Neutral

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Cameo | Keyword | Neutral | A card or guest that leaves after one Night. For temporary event cards. **Not** an Imp label (Imp cards stay in the deck) | v1 keyword | 2026-12-27: kept as "optional, later". Adopting it needs a glossary call. 2027-01-02 (4:31 PM): the Neutral backlog's decisions stand, so it stays In discussion. Woodblock Print depends on it |

### Unassigned

*None.*

---

## Ideas

### Hustler

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Treasure Ship | Relic | Hustler | Stall offers can come ×2 for 1.5× Price, rarely ×3 for 2× | v2 Wholesale (it rolled this on every offer) | Old: port. Renamed from Wholesale 2026-12-27 (that name is now an enhancement). A ×2 is a guaranteed T2 Merge, so keep it Hustler-only. See [Design notes](#treasure-ship) |
| Linear rerolls | Shop perk | Hustler | Rerolls cost 1, 2, 3… (today's shop doubles: 1, 2, 4, 8) | v1, v2 (both had linear rerolls) | Old: port |
| Fifth offer | Shop perk | Hustler | A fifth shop offer | v2 (its 3 + 2 layout) | Old: port. The design doc's "more shop options" (RNG mitigation) is this row |
| Sell Back | Shop perk | Hustler | Remove a card and gain +1 Jade instead of paying (Remove Card costs 2 Jade today) | v1 (sold placed vendors for 1 token) | Old: adapt |
| Jade from triggers | Hero rule | Hustler | The Hustler earns Jade from stall and relic triggers, never from guests' Coins | v1 (Billboard, Rabbit Amulet paid tokens from triggers; v1 also tried "guest payments become income" and disabled it); design doc Fat Cat ("every X fulfils, gain tokens") | Old: adapt. The `grant_tokens` effect exists, unused. Fits the glossary's never-convert rule. [Open question 3](archetypes-and-themes.md#open-questions) |
| Merchant Seal (placeholder; alt Golden Abacus) | Relic | Hustler | Chance to Promote nearby stalls; every 5 Promotions, +1 Jade | v1 Billboard | Old: adapt. 2026-12-27: re-themed from Posters (rejected as unthematic for a relic). "Promote" isn't defined in v3 |
| Red Envelopes (rename pending) | Spell | Hustler | +2 Coins to every guest in one lane | v3 | Old: adapt. 2026-12-28: flagged for a rename (the Red Envelope relic shipped under the singular name) |
| Lion Dance (name only) | Spell or relic | Hustler | The name is free for a future Hustler spell or relic; no mechanic yet | v3 (its AoE Coin stall shipped as Festival Drum, 2026-12-28); design doc performances | 2026-12-28: name freed. Part of the Hustler's Lunar New Year share |
| Tour Group | Spell or other (category TBD) | Hustler | Night start: the first 3 Arriving guests arrive Excited | v1 Tour Agency (guests 25% faster, often Excited; never offered in v1) | Old: adapt. 2026-12-27: category TBD (a tour group isn't a mystical relic object). Needs the Excited status (Ideas, Unassigned) |
| Lucky Mirror | Relic | Hustler | A stall's enhancements also apply to its neighbours | v1 Tengu Totem ("enhancements are shared"; the bagua mirror goes in flavour) | Old: adapt. Check Franchise against it |
| Franchise | Enhancement or rule | Hustler | A stall's enhancement or buff is shared with the other stalls of the same type | v3 (2027-01-01); design doc Fat Cat combos ("Franchise: big mall, stage") | 2027-01-01: logged, not designed. 2027-01-02: a Hustler idea; check it against Lucky Mirror. Dumplings wants a Franchise playstyle |
| Supply Cart | Relic | Hustler | Stocked Stalls within 1 tile restock +1 and 1 turn sooner | v1 Supplier (in v1 code +2 restock and ×0.75 restock time; never reachable); design doc Angry Bull restock relics ("buff restock amount") | Old: adapt. Matcha overlaps it |
| Greeter | Imp (open) | Hustler | The next 3 guests served at this stall get +1 Fulfillment tonight | v1 Receptionist contract | Old: open (2027-01-01). It changes numbers, not how the stall meets guests, so it doesn't fit the [Imp rule](#imps) as written: re-home (as a Spell?) or rework |
| Grand Opening | Imp (open) | Hustler | The stall you place this turn gets +1 Fulfillment and −1 Fee tonight | v1 Opening Marketer contract (Opening Promo) | Old: open. Same question as the Greeter |
| Cook | Imp (open) | Hustler | +1 Fulfillment at this stall tonight | v3 (v2 sweep) | Old: open. Same question as the Greeter |
| Runner | Imp (open) | Hustler | Restock this stall now, and its Restock is 1 shorter tonight | v3 (v2 sweep; uses v2's unused courier art idea) | Old: open. Same question as the Greeter |
| Cashier | Imp (open) | Hustler | −1 Fee at this stall tonight | v3 (v2 sweep) | Old: open. Same question as the Greeter |
| Extra Hands | Spell | Hustler | +2 plays next turn | v1 Intern contract (+3 actions) | Old: adapt. Size it for 1 play per turn. It stays a Spell |
| Feng shui upgrades and relics | Design space | Hustler | Upgrades and relics that vary the Bright Star / Dark Star bonus (variety comes from these, not from the omen) | [opening-level.md](opening-level.md#the-hustler) future design space | 2027-01-01: logged, not core |
| Feng-shui-sensitive stalls | Stalls | Hustler | Stalls that feng shui affects more strongly | opening-level future design space | 2027-01-01: logged, not core |
| Spot Imps | Imps | Hustler | Imps that interact with the Bright Star and Dark Star spots | opening-level future design space | 2027-01-01: logged, not core |
| Yin and yang | Relic | Hustler | An effect when your stalls are balanced | opening-level future relic ideas | 2027-01-01: logged, not core |
| Lucky and unlucky numbers | Relic | Hustler | 8 is good, 4 is bad. Kept small, likely one relic | opening-level future relic ideas | 2027-01-01: logged, not core |
| Five elements | Theme (a few cards) | Hustler | The five elements, maybe on a few cards later | opening-level, considered but not core | 2027-01-01: too much for the starter hero as a core |
| Qi flow | Mechanic | Hustler | Qi flowing from the entrance | opening-level, considered but not core | 2027-01-01: not core; it overlaps the restraint hero's empty-space theme |
| Toy emporium | Relic | Hustler | Upgrades toy effects, and stocks the toy merchant every turn | design doc Relics and rewards | Logged. Depends on Toys. The design doc's other toy combos are the rows below |
| Toy game stand | Stall (festival game) | Hustler | A 50% chance to win a random toy | design doc Fat Cat combos (Toys) | Logged 2027-01-02 when the design doc's Fat Cat lists were removed. Depends on Toys. Tone: a festival game, never betting (design doc Content to review) |
| Two-toy upgrade | Upgrade | Hustler | An upgrade that sells 2 toys | design doc Fat Cat combos (Toys) | Logged 2027-01-02. Depends on Toys |
| Road toys | Rule or relic | Hustler | Gain 1 Jade when a guest is fulfilled on the road | design doc Fat Cat combos (Toys) | Logged 2027-01-02. Depends on Toys (a toy's ticks fulfill on the road, not at a stall) |
| Toy merchant | Stall or guest | Hustler | A toy merchant (the Toy emporium stocks it every turn) | design doc Fat Cat combos (Toys) | Logged 2027-01-02. Depends on Toys |
| Toy box | Relic | Hustler | Toys have double effect, but guests can't enter stalls | design doc Fat Cat combos (Toys) | Logged 2027-01-02. Depends on Toys |
| Luck stat and lucky relics | Hero rule + relics | Hustler | A luck stat, with a relic that gives stats based on luck; a lucky-cat relic that improves percentages | design doc Fat Cat core ideas; build status "Relic: lucky cat / luck" | Logged 2027-01-02. No luck stat exists; Beckoning Cat (+1 Coin) and Money Toad are the built lucky relics |
| Pay to activate | Hero rule | Hustler | Pay Jade to trigger minions, or to activate a stall that turn | design doc Fat Cat core ideas | Logged 2027-01-02 |
| Temporary Jade | Rule | Hustler | Jade that doesn't last ("temporary tokens") | design doc Fat Cat core ideas | Logged 2027-01-02 |
| Tech tree | Hero system | Hustler | A possible tech tree | design doc Fat Cat core ideas | Logged 2027-01-02 |
| Restock builder | Stall | Hustler | On restock, create a stall in an empty slot | design doc Fat Cat stall and economy ideas | Logged 2027-01-02 |
| Reroll-powered stall | Stall | Hustler | Gains power if you rerolled this turn | design doc Fat Cat stall and economy ideas | Logged 2027-01-02. Rerolls happen only in the Hub today, not during a Night |
| Mini copy | Stall or spell | Hustler | Create a mini copy of an existing stall | design doc Fat Cat stall and economy ideas | Logged 2027-01-02. Close to Shadow merchant (Unassigned) |
| Useless-stall theme | Theme | Hustler | A theme of useless stalls (a question in its source) | design doc Fat Cat stall and economy ideas | Logged 2027-01-02 |
| Richer neighbourhood | Rule | Hustler | Move neighbourhood to get richer guests | design doc Fat Cat stall and economy ideas | Logged 2027-01-02 |
| Shared purse | Relic | Hustler | Every guest shares one pool of Coins | design doc Fat Cat combos (money) | Logged 2027-01-02. Red Envelope (built) passes an Ascending guest's Coins on |
| Joy elixir | Spell or relic | Hustler | Changes all Food needs to Joy | design doc Fat Cat combos ("Joy only") | Logged 2027-01-02. The reverse of All Food (Unassigned); close to Peaches (Monk: one guest's needs become Joy) |
| Restock trade-off stall (unnamed) | Stall (Stocked) | Hustler | **Restock:** Stock goes down, Fulfillment goes up ("On restock: stock down, value up?") | v3 design-doc.md Fat Cat stall and economy ideas (removed in 06dd4cf; git history) | Added by the 2027-01-02 completeness audit. The line was a question in the source |

### Tamer

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Zodiac Rondel | Hub station / hero system | Tamer | The Tamer's signature subsystem, beside the Pact shrine in the Hub. 12 signs. Before each Night, advance 1, 2 or 3 steps; pacts can advance it too. Each sign is a Night-long upside + downside built from existing levers (the Midnight threshold, Parade size, Fee or Fulfillment changes, bonus plays, statuses on Arriving guests, Encounters); start with 12 upside / downside pairs from those levers before writing new effects. An Act has 5 Nights, so at most 15 steps: reaching sign 12 by Act end needs mostly 3s unless pacts push it (the push-your-luck tension). A 6-sign Act 1 version if needed. The last sign brings the New Year choice, and the cycle culminates in the Nian | v3 (no legacy repo had a rondel) | Old: adapt, "Locked" 2026-12-27; exact mechanics (the 12 signs, advance rules, how pacts nudge it) deferred to the Tamer rebalance pass. 2027-01-02 (4:31 PM): brought in as a fleshed-out Idea. Rondel length: [open question 6](archetypes-and-themes.md#open-questions). See [Design notes](#zodiac-rondel-and-the-nian) |
| Pact shrine | Hub station | Tamer | The Tamer's Pact shrine in the Between-Night Hub, beside the Rondel | v3 ([Between-Night Hub](archetypes-and-themes.md#between-night-hub-decided-direction)) | 2026-12-27: Hub direction. Not designed |
| Nian and Happy Nian | Beast (the Rondel's capstone) | Tamer | A big-Food beast that ends the Rondel's cycle (v1: needs 4 Food). Once satisfied, it turns **permanently** into **Happy Nian**, who gives every guest +1 Coin, +1 Food and +1 Joy: a threat you calm, then a run-long blessing. In v1 the satisfied Nian was replaced in the deck by Happy Nian, which blessed every guest when it walked. The Tamer owns the zodiac and the Nian (the Lunar New Year split); Fireworks (Hustler, built) is the folk tool against it | v1 Nian | Old: adapt; the arc was "kept" (Decided 2026-12-27). 2027-01-02 (4:31 PM): brought in as a fleshed-out Idea. Open: can Fireworks calm it, making it a cross-hero card ([open question 7](archetypes-and-themes.md#open-questions))? See [Design notes](#zodiac-rondel-and-the-nian) |
| New Year choice | Rondel event | Tamer | At the last sign: take the Nian, take Fireworks, or take Jade | v1 New Year event (−2 money / Fireworks / Nian) | Old: adapt. A Rondel mechanic, not an Event Night |
| Sign heralds | Non-guest entity | Tamer | The current sign's animal walks with the Parade | v3 (v2 sweep) | Old: adapt |
| Rabbit Amulet | Relic | Tamer | Night end: +3 Jade if 3+ of your stalls have a Midnight: trigger | v1 Jade Rabbit Money | Old: port |
| Kappa Favor | Spell | Tamer | Fulfill 2 needs of one guest; a Kappa joins the Parade | v2 Fulfill Need (it spawned a Kappa) | Old: adapt |
| Last Batch | Spell | Tamer | Fully restock every Stocked Stall; none can restock again tonight | v2 Restock Vendor + Discontinued | Old: adapt |
| Tanuki Trick | Spell | Tamer | +1 play now; a Tanuki arrives next turn | v3 (v2 sweep) | Old: adapt |
| Hairpin | Relic | Tamer | Midnight comes earlier; −1 play each Night | v1 Hairclip (it had the downside Midnight Bell dropped) | Old: adapt. A pact-flavoured Midnight Bell |
| Harpoon (rename pending) | Spell | Tamer | Close one of your stalls tonight; fulfill 1 need on a guest per beast on the street and in the Parade | v1 Harpoon ("whale fulfil") | Old: adapt. 2026-12-27: soften the weapon framing; name TBD in the theme pass |
| Old Umbrella | Relic | Tamer | Guests and stalls within 1 tile can't gain debuffs; at Midnight it joins the Parade as a beast | v1 Strange Umbrella and its Umbrella Demon (*kasa-obake*; v1's transform trigger was unfinished) | Old: adapt |
| Wounded: | Condition keyword | Tamer | An upside that switches on once Reputation is below its start | v2 Peddler (Apothecary acted only below max lives) | Old: adapt |
| Century Eggs | Stall (Stocked Food) | Tamer | Unvisited for 2 turns, an egg hatches a beast into the Parade | v1 Mythical Breeder (hatched a Cockatrice) | Old: adapt. Hatch a v3 beast instead |
| Haunted Broom | Stall + beast | Tamer | The stall adds a broom yokai to the Parade; its Encounters fulfill 2 of any need, then add 1 need to another guest | v1 Whimsical Shack and Broom Demon (needs scaled with the Night's guest count) | Old: adapt |
| Jade Flask | Relic | Tamer | Trap a beast: it leaves the street, +1 Jade | v1 Jade Flask ("monsters get trapped for 1 money"); design doc Bull relics ("trap a beast for tokens") | Old: adapt |
| Fireflies | Non-guest entity | Tamer | Walks the route from Arriving and gives +1 Joy to each guest it passes. Non-core | v1 Butterfly Farm (spawned butterflies, 1 / 2 / 3 Joy); design doc relic "Butterfly farm" | Old: adapt |
| Golden Rope | Relic | Tamer | Before Midnight, bind one guest; it fulfills 1 need of any kind each turn | v1 Golden Rope (every 3 s) | Old: adapt. Strong, so Midnight-gated |
| Palm Fan | Relic | Tamer | Blow every guest on the street back into Arriving, once per Night | v1 Leaf Fan (after 3 restocks) | Old: adapt. Re-key its trigger off Restock (Midnight or Banish). The Princess Iron Fan is an Ox tie |
| Mooncakes tiering | Tuning (shipped card) | Tamer | Midnight Fulfillment ×2 / ×3 / ×4 by tier (today ×2 at every tier) | v1 Mooncake Stand | Old: adapt. A tuning lever for a built card |
| Star Sword (rename pending) | Relic | Tamer | A guest with 3+ debuffs is Banished | v1 Stars Sword (the Taoist seven-star sword in flavour) | Old: adapt. 2026-12-27: soften the weapon framing; tone: a *poof* |
| Stone Lion | Relic | Tamer | Banish a guest with a debuff within 1 tile, once per turn | v1 Stone Guardian; design doc stall review (stone lions as a relic) | Old: adapt |
| Sweep | Relic (boss-tier) | Tamer | At Midnight, Banish every guest with exactly 1 need left | v1 Grass Sword | Old: adapt |
| Hyakki Yagyō | Golden payoff (Beasts) | Tamer | The Night Parade of a Hundred Demons: Beasts fulfill 1 of each guest's needs as they walk past | v3 (golden payoffs, 2026-12-31) | Logged 2026-12-31, not designed |
| Second Midnight | Golden payoff (Midnight) | Tamer | When the Parade ends, every Midnight effect fires again | v3 (golden payoffs, 2026-12-31) | Logged 2026-12-31, not designed |
| Mountain Witch | Beast | Tamer | Gives money. The design doc's Statuses list also names a witch among the beasts that add negatives | design doc Bull beasts and Statuses | Logged |
| Ox Head | Beast | Tamer | Destroys a negative status (the design doc also lists it as a Banishing beast) | design doc Bull beasts and Destroy list | Logged |
| Phoenix | Beast | Tamer | Restocks stalls | design doc Bull beasts | Logged |
| Charge beast (unnamed) | Beast | Tamer | Gains charge when passing a relic; converts guests to any need | design doc Bull beasts | Logged |
| Beast explosion | Beast mechanic | Tamer | (No detail beyond the name) | design doc Beasts | Logged |
| Beast march | Beast mechanic | Tamer | Spawn a random beast every turn; lose Reputation | design doc Beasts | Logged |
| Cursed feast | Beast mechanic | Tamer | Turn a guest into a beast | design doc Beasts | Logged. **Tone flag** (design doc Content to review: does it fit "guests are honoured"?) |
| Big-need beasts | Beasts | Tamer | More beasts with big needs (every beast needs 3 interactions or fewer today) | design doc Beasts | Logged |
| Fighting beasts | Beasts | Tamer | Lindon-style fighting beasts | design doc Beasts | Logged |
| Beast circus and cucumber rolls | Stalls | Tamer | Stalls that create beasts; the beast circus also scales off them | design doc Angry Bull (Beasts); build status "Monster circus, cucumber rolls" | Logged 2027-01-02 when the design doc's Angry Bull lists were removed. Built cousins: Pickles (a Kappa per restock), Parade Deck (+1 Fulfillment per beast) |
| Longer beast effects (unnamed) | Relic | Tamer | Beast effects last longer (no detail beyond the line; e.g. the statuses a Beast's Encounter gives, such as Bewitched, last longer) | design doc Angry Bull (Beasts relics: "beast effects last longer"; the design doc also says beasts synergise with long status durations) | Logged 2027-01-02: the last of that relic line without a row ("add a beast" is Parade Scroll and Parade Offering, built; "whale" is Harpoon; "trap a beast for tokens" is Jade Flask) |
| Midnight enhancement | Enhancement | Tamer | An enhancement whose stall gains value after Midnight | design doc Angry Bull (Midnight: "gain value after midnight: mooncake, new enhancements") | Logged 2027-01-02. Mooncakes and Moon Terrace are the built Midnight stalls |
| Bounty guest | Guest | Tamer | Gives 5 Jade when Banished | design doc Angry Bull (Destroy: "give 5 tokens when banished") | Logged 2027-01-02. Jade from a trigger, not from Coins |
| Reborn guest | Guest | Tamer | Comes back after it is Banished ("reborn in deck": read the deck as the Arriving queue) | design doc Angry Bull (Destroy) | Logged 2027-01-02 |
| +1 play per Reputation lost | Hero rule | Tamer | The hero gains +1 play for each Reputation lost | design doc build status ("Bull: +1 action per health lost") | Logged 2027-01-02. The build-status clash "Health and actions" kept the code's rule (1 play per turn, no loss trigger). Close to Wounded: |
| Pixiu | Beast | Tamer | A greedy Coin beast: the Qilin's Coin boon and its curse moved to a folklore-fit creature | v3 archetypes-and-themes.md (Qilin call, option C "Swap the beast"; Gilded Burden row "Pixiu/Taotie swap") | Added by the 2027-01-02 completeness audit. Option C was not the chosen answer to the Qilin call (the designer likes the Qilin's Coin boon) |

### Monk

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Calligraphy | Stall (Joy) | Monk | Fee 1: reduce the guest's needs by 1 / 2 / 3, at least 1 left. Reduces, never fulfills | v1 Calligraphy | Old: port |
| Temple Gate | Relic | Monk | Each guest walking past has one need reduced by 1, once per guest, at least 1 left | v1 Torii Gate (a torii is Shinto; the Zen *sanmon* fits) | Old: adapt |
| Lotus Pond and Calm | Stall (Joy) + status | Monk | **Serve:** +1 / 2 / 3 **Calm**. Calm: at turn start, reduce 1 random need, lose 1 stack | v1 Lotus Garden and Zen | Old: adapt. "Calm" avoids a clash with Zen Garden |
| Prayer Beads | Relic | Monk | Guests within 1 tile who would gain a debuff gain Calm instead. It counters Tamer-style downsides | v1 Harmony Statue; design doc relic "if units gain negative effects, gain 1 joy instead" (same trigger) | Old: adapt. A statue name would read as a worshipped figure. Merged with the design doc relic idea 2027-01-02 |
| Ascetic | Guest | Monk | Needs are halved at each stall visit. An enemy-pool guest that Monk reducers love | v1 Nymph (30 / 30 needs, halved); design doc guests tier 2 | Old: adapt |
| Meditate | Need or status | Monk | Fulfilled by passing the walkway tile in front of an empty slot | v1 Meditation need | Old: adapt. A third need type or a status: [open question 9](archetypes-and-themes.md#open-questions) |
| Bamboo Grove | Stall (Joy) | Monk | Fulfillment +1 per empty slot in its lane | v1 Bamboo Forest (counted bamboo on the map) | Old: adapt |
| Fruit Tree | Relic | Monk | Night end: +1 Reputation if 2+ slots are empty | v1 Fruit Trees (restored 1 health) | Old: adapt |
| Let Go | Hero action or card | Monk | Discard a card to reduce a need by 1, or gain 1 Calm. The Monk's card outlet | v3 (v2 sweep); renamed from Offer 2026-12-27 | Old: adapt. [Open question 12](archetypes-and-themes.md#open-questions) |
| Monk → Zen Master | Guest conversion | Monk | A guest who stays: all needs become Meditate, progress kept. As a Zen Master, guests within 1 tile get fulfillment ×2. Monks stay core guests so Nights end cleanly | v1 Monk and Enlightened Monk; v2 Daitengu's need collapse | Old: adapt. Renamed from Enlightened Monk 2026-12-27. Player text avoids "convert" |
| Temple Stay | Stall (Service) | Monk | Only guests with exactly 1 need left may enter; they leave their Coins as alms and stay as monks | v1 Monastery ("claim remaining money and spawn a monk") | Old: adapt |
| Peaches | Stall (Stocked, never restocks) | Monk | **Serve:** all the guest's remaining needs become Joy, progress kept | v1 Peach Garden | Old: adapt. Need-merging on a stall |
| Split Mirror | Relic (boss-tier) | Monk | Guests Arrive split into one-need guests, Coins shared | v1 Eight Mirror / Split Soul | Old: adapt. It feeds Temple Stay and reducers |
| Followers | Status | Monk | A buff that copies itself to one adjacent guest each turn | v1 Mystical Mask; design doc "belief that cultists spread" (reframed) | Old: adapt. 2026-12-27: fold it into Calm spreading, or use it only to spread the invitation to stay. v1 also had an unused guest-fusion effect |
| Spreading blessings (unnamed) | Rule | Monk | A guest's positive statuses spread from guest to guest; a guest catches the same status at most once per Night | v3 (2027-01-01) | Logged 2027-01-01. Settle it against Followers in the theme pass |
| Chosen belief (unnamed; v1-era "Dark sect") | Night-start choice | Monk | At the start of each Night, choose a belief (a status) that cultists spread | design doc Monk Frog (Combos: "Dark sect: at start of level, select a belief (status) that cultists spread") | Logged 2027-01-02. The spreading half is Followers (reframed) and Spreading blessings; this row keeps the Night-start choice of which status spreads. Avoid "cult" wording (Monk framing; see the cultists Guests row) |
| Wooden Fish | Relic | Monk | Overflow Fulfillment passes to a random guest within 2 tiles that still has that need | v1 Pagoda's Karmic Ripple (area grew by tier) | Old: port. Renamed Pagoda → Prayer Wheel → Wooden Fish (2026-12-27) |
| Karmic Vessel | Status | Monk | This guest's overflow goes to another guest | v1 status | Old: adapt. The carried version of Wooden Fish |
| Pass It On | Spell | Monk | Move 1 need from this guest to an adjacent guest | v3 (v2 sweep) | Old: adapt |
| Balance Stone | Relic | Monk | Turn start: your lowest-Fulfillment stall +1, your highest −1 | v1 Comma Jewel (a regalia name) | Old: adapt. The middle way |
| Karma hero relic | Hero relic | Monk | The Monk's shop twist. Counts Free serves and reductions each Night and pays out as shop discounts and free rerolls (v1: Free Reroll and 50%-off Shop Discount statuses), shown at the Hub's Temple Courtyard with its altar. Jade stays the only currency, under the hood: no second shop currency. The design doc's Monk Frog ideas: a shop discount for each guest who leaves with money or doesn't spend, a spendable resource, Free services plus passive income; and the design doc adds shop weighting and bans (Conflicts 4). The relic-heavy Karma build is its own build path, apart from the empty-lane Meditate build (Monk relics still occupy slots) | v1 Free Reroll and Shop Discount statuses; design doc (shop weighting and bans); design doc Monk Frog (a shop discount for each guest who leaves with money or doesn't spend; a spendable resource; Free services plus passive income) | Old: adapt, "Locked: Jade stays" (2026-12-27). 2027-01-02 (4:31 PM): brought in as a fleshed-out Idea. See [Design notes](#karma-hero-relic) |
| Temple Courtyard | Hub station | Monk | Karma discounts and its altar, plus a Fate preview of the next Night's arrivals | v3 ([Between-Night Hub](archetypes-and-themes.md#between-night-hub-decided-direction)) | 2026-12-27: Hub direction. Not designed |
| Shop bans | Shop system | Monk | Ban cards from appearing in the shop (like Brotato), or adjust shop weighting | design doc Monk Frog and RNG mitigation | Logged (Conflicts 4) |
| Community grant | Relic | Monk | Every Free service gains a bonus | design doc Monk Frog and Relics and rewards | Logged. Close to the Karma hero relic |
| Rice Porridge | Stall (Food, Free) | Monk | Serves only guests with 0 Coins or a debuff, Fulfillment ×2 | v1 Soup Kitchen (v1 code admits only 0-Coin guests) | Old: adapt. Temple congee, framed as hospitality |
| Zen Garden (name reserved) | Stall | Monk | A future Monk card about relieving negative thoughts. Today's Zen Garden (`zen_garden`) is a Tamer stall | v3 (2027-01-01) | 2027-01-01: name reserved; no rename now |
| Magpie Bridge | Relic | Monk | A guest about to drift back returns to the street entry instead, once per guest | v1 Magpie Bridge and Karma Reset (never reachable in v1); design doc relic "descended guests return to the start, once" | Old: port. The Naihe bridge works as flavour too |
| Pure Land (display name proposal: Lotus Lane) | Second realm | Monk | The Monk's signature subsystem. A misty lotus lane drawn above the market street, off the snake route, so everything stays on one screen. It has more slots than a street lane, all starting empty, and a short walkway; guests enter only through Monk effects. At its end a monk (or a guest with no needs left) Ascends; anyone else reincarnates: back to the street entry with 1 need less. That one rule ties together the Pure Land, reincarnation, empty slots and conversion. "Pure Land" is a design codename (a doctrinal term): the player sees a plain place name | v3 (v2's separate decoration row is the layout precedent: a second row on one screen reads fine) | Old: adapt, "kept" (Pern Jie) and "Locked" (2026-12-27). 2027-01-02 (4:31 PM): brought in as a fleshed-out Idea. Open: cap it at one row in Acts 2–3 or let it replace the back lane, and is Lotus Lane the name ([open question 14](archetypes-and-themes.md#open-questions))? See [Design notes](#pure-land) |
| Stacking buffs and transfer | Statuses | Monk | Stackable buffs (Calm, Savoring, Excited) and transfer (copy or move a guest's buffs) | v1 (Excited, Savoring, Healthy, Parrying); v2 copied all statuses onto clones | Old: adapt. Warm (Cozy, 2027-01-02) is a built stacking charge buff. [Open question 11](archetypes-and-themes.md#open-questions) |
| Koi Pond | Stall (Joy) | Monk | **Serve:** +1 / 2 / 3 to the guest's next Joy fulfillment | v1 Koi Pond (Happy Koi: an overflowing serve gave the stall itself +1 / 2 / 3 for 8 s) | Old: adapt |
| Fate | Hub / hero system | Monk | Look at the next 3 Arriving guests and reorder them. Expansion: a run-long Monk guest bag | v1 guest deck; v2 run-long bag; design doc hero power "rearrange the queue" and Monk Frog "choose and sort the guest list" | Old: adapt. [Open question 13](archetypes-and-themes.md#open-questions) |
| Quiet Arrivals | Spell | Monk | The next 2 Arriving guests arrive with −1 need | v2 Charm Next | Old: adapt |
| One with everything | Relic or rule | Monk | Add 1 to all numbers | design doc Monk Frog signature ideas | Logged 2027-01-02 when the design doc's Monk Frog lists were removed |
| Run-start options | Hero rule | Monk | Extra options at the run start (like Slay the Spire's Neow) | design doc Monk Frog signature ideas | Logged 2027-01-02. The Tamer's run-start Pact "Bargain" was removed ([Cut](#cut)) |
| Rich-leaver Reputation | Relic or rule | Monk | Gain Reputation when guests leave with more Coins than they came with | design doc Monk Frog signature ideas | Logged 2027-01-02 |
| Golden path | Rule or relic | Monk | A fixed path for guests | design doc Monk Frog guest control | Logged 2027-01-02 |
| Silence | Spell | Monk | Silence a guest's abilities | design doc Monk Frog guest control | Logged 2027-01-02 |
| Removal relic | Relic | Monk | A guest fulfilled within range is removed from circulation | design doc Monk Frog guest control | Logged 2027-01-02 |
| Tier 2 start | Rule or relic | Monk | Night start: buff a single Tier 2 stall (easy to target) | design doc Monk Frog stall and map ideas | Logged 2027-01-02 |
| Average shop | Shop system | Monk | A shop that is always the average of everything fulfilled | design doc Monk Frog stall and map ideas | Logged 2027-01-02 |
| Sanzu river | Theme | Monk | The Buddhist Sanzu river as a Monk motif | design doc Monk Frog stall and map ideas | Logged 2027-01-02. The premise keeps the river off the board (art and story only); the Pure Land is the Monk's other-realm idea |
| Restart potion | Spell | Monk | A potion that lets you choose to restart | design doc Monk Frog stall and map ideas | Logged 2027-01-02. v3 has no potions |
| One-stall build, with Bamboo Flute | Golden payoff (the Way of Emptiness) | Monk | Needs all four: a stall that serves any need; enough seats (Crowd / Bulk or Pagoda tiers); a way to pull guests to it (**Bamboo Flute** relic: guests in a lane are drawn to its highest-tier stall); a payoff for empty slots. It should be hard to assemble | v3 (golden payoffs, 2026-12-31) | Logged 2026-12-31, not designed |
| Incense (reserved theme) | Theme | Monk | Incense is kept for its own future spirit or Monk theme; cleanses use bath, steam and herbal motifs instead | v3 archetypes-and-themes.md (Incense section, motif table) | Added by the 2027-01-02 completeness audit. No card designed |

### Neutral

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Borrow-a-Serve relic (unnamed) | Relic | Neutral | On play, pick a stall card in hand; the relic applies that stall's Serve effect directly to guests in some form. Only valid stall cards can be picked: ones whose Serve works without the stall behind it (its Fee, Stock or seat) | v3 (2026-12-31) | Logged 2026-12-31, not designed. See [Design notes](#borrow-a-serve-relic) |
| Woodblock Print | Spell | Neutral | Add a Cameo copy of a card in hand. Pairs with the borrow-a-Serve relic | v3 (golden payoffs, other copy ideas) | Logged 2026-12-31. Depends on Cameo (In discussion) |
| Echo Bell | Relic | Neutral | The first Serve each turn at an adjacent stall resolves twice | v3 (golden payoffs, other copy ideas) | Logged 2026-12-31 |
| Upgrade spread | Stall or relic | Neutral | When this stall upgrades, adjacent stalls do too. Pairs with Pagoda | v3 (golden payoffs, other copy ideas) | Logged 2026-12-31 |

### Unassigned

**Payoffs, rules and keywords**

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Lantern Festival | Golden payoff (AoE) | Unassigned | Area effects also count as a Serve, so "Serve:" triggers fire on every guest hit | v3 (golden payoffs, 2026-12-31) | Logged. AoE is the Hustler's Spectacle family; the name breaks the lantern rule (Conflicts 8) |
| Double Happiness (囍) | Relic (Statuses golden payoff) | Unassigned | Whenever a guest gains a status, they gain it twice (good and bad) | v3 (golden payoffs, 2026-12-31) | Logged |
| Half-fulfilled trigger | Trigger / rule | Unassigned | Something happens once a guest passes half fulfilled, once per guest, like a boss phase change. It makes a positioning puzzle out of which stall takes the guest over the line and what is next to it (e.g. a guest that gets rowdy and adds 1 to each need of adjacent guests). One fixed printed line (half) that the need pips show. Fits bosses and elite guests, plus a stall or relic that cares about it | design doc Backlog (2027-01-02) | Logged 2027-01-02, not designed. The engine has a fulfilment-ratio condition (Candied Fruit) but no threshold-crossing event |
| Instant tag | Keyword | Unassigned | An instant tag for cards | design doc Card and rules mechanics | Logged |
| Summon tag | Keyword | Unassigned | A summon tag for cards that deal no damage | design doc Card and rules mechanics | Logged. The summon effect exists; no card tag |
| Cards usable two ways | Rule | Unassigned | Play early for a weaker effect | design doc Card and rules mechanics | Logged |
| Permanent changes | Rule | Unassigned | Make temporary changes permanent; your stat changes are permanent | design doc Card and rules mechanics | Logged. Partial today: Dango's growth, a few relic cases |
| Deck boost | Rule | Unassigned | A boost to the deck, like the soul in Slay the Spire 2 | design doc Card and rules mechanics | Logged |
| Missions | System | Unassigned | Missions, e.g. earn 40 Jade, have 10 cards in hand | design doc Card and rules mechanics | Logged |
| Cards that grow in hand | Card rule | Unassigned | Cards that stay in hand and gain value | design doc Backlog | Logged (a question in its source) |
| Cursed stall | Stall | Unassigned | A cursed stall you are forced to play | design doc Backlog | Logged |
| Full-house stall | Stall | Unassigned | More value when Capacity is full | design doc Backlog | Logged |
| Different default cards | Starter cards | Unassigned | Different default (starter) cards | design doc Backlog | Logged (a question in its source). Related: [opening-level open decisions](opening-level.md#open-decisions) |
| Early-game destroy stall | Stall | Unassigned | Banish the last guest on restock | design doc Backlog | Logged |
| Restock-carrier stall | Stall | Unassigned | A stall that lets a guest restock the next stall they visit | design doc Backlog | Logged. The Peddler guest restocks already |
| Eat the entire stock | Interaction (guest or effect; open) | Unassigned | Something eats a stall's entire Stock at once | design doc Angry Bull, Restock ("Interaction: eat the entire stock") | 2027-01-02 (3:50 PM): logged so it isn't lost when the design doc's Tentacles build-status row was removed. Close to Merchant (consumes 2 Stock per visit) |
| Nezha | Card | Unassigned | Swap stall positions | design doc Backlog | Logged. Rearrange (moving stalls) was cut; a swap within a Night is different |
| Magic House | Stall | Unassigned | On upgrade, return the last spell played to hand | design doc Starting deck (Angry Bull) | Logged |
| Need-swap enhancement | Enhancement | Unassigned | An enhancement that swaps which need the stall fulfills | design doc More enhancement ideas | Logged |
| Top-earner enhancement | Enhancement | Unassigned | If this stall makes the most money, restore Reputation at the end of the level | design doc More enhancement ideas | Logged |
| Shop: adjacent item free | Shop system | Unassigned | When you buy from the shop, you also get the adjacent item for free | design doc Shop | Logged |
| Shop: stock-market rondel | Shop system | Unassigned | A stock-market rondel mechanic for buying | design doc Shop | Logged ("later" in its source) |
| Shop: combine cards | Shop system | Unassigned | Remove, enhance or combine cards in the shop (today merging happens only on the board) | design doc Shop | Logged |
| Blessing shrine | Shop system | Unassigned | Pay Jade for a specific blessing (like Blue Prince) | design doc RNG mitigation | Logged |
| Journey to the West treasures | Relic name list | Unassigned | A list of legendary treasures with possible effects, as relic name ideas | design doc [Treasures](design-doc.md#treasures-relic-name-ideas) | A name reference, not rows. Its Content to review flags some for tone |
| Adjacency scoring (unnamed) | System | Unassigned | A street-wide adjacency bonus theme, like Harmonies or Forest Shuffle: which stalls stand next to which scores | v3 design-doc.md Map and positioning | Added by the 2027-01-02 completeness audit |
| Multi-path maps | Map system | Unassigned | Maps with more than one guest path, for parallel resource management and targeting | v3 design-doc.md Map and positioning; v1 Assets/Resources/Rooms/Maze.asset (possiblePaths, bossPaths) | Added by the 2027-01-02 completeness audit. Today's street is one snake route |
| Heavenly court | Bonus level | Unassigned | A bonus level in the imperial palace (the heavenly court), reached by an exceptional run | v3 design-doc.md Levels | Added by the 2027-01-02 completeness audit |

**Stall upgrades** (the design doc's vendor-upgrade list; no upgrade system beyond tiers and enhancements exists)

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Second helping | Upgrade | Unassigned | The guest can eat again | design doc Stall upgrades | Logged. Hotpot ships a repeat round |
| Idle income | Upgrade | Unassigned | An idle stall gains Jade | design doc Stall upgrades | Logged |
| Tip box | Upgrade | Unassigned | Take the guest's remaining Coins if they are happy | design doc Stall upgrades | Logged. Check tone (Scroll Archive was rejected for taking Coins; it's now Confirmed for later as the Tamer's final payoff, with its tone question deferred, 2027-01-02, 4:31 PM) |
| Aroma | Upgrade | Unassigned | Increases hunger and makes people spend more | design doc Stall upgrades | Logged |
| Faster cooldown | Upgrade | Unassigned | Faster utility cooldown | design doc Stall upgrades | Logged |
| Queueing | Upgrade | Unassigned | Add queueing | design doc Stall upgrades | Logged |
| Free sample | Upgrade | Unassigned | +1 Food before the actual meal | design doc Stall upgrades | Logged |
| Slow guests | Upgrade | Unassigned | Slow guests that visit | design doc Stall upgrades | Logged. The sweep rejected slows as noise in a turn game |
| Discount codes | Upgrade | Unassigned | Give discount codes | design doc Stall upgrades | Logged |
| Dragon's blessing | Upgrade | Unassigned | The guest gains Coins | design doc Stall upgrades | Logged |

**Utility, decorations and relic ideas** (the design doc's pools)

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Money tree | Relic | Unassigned | A money tree decoration | design doc Utility and decorations | Logged |
| Excitement | Relic | Unassigned | Make guests Excited (value more) | design doc Utility and decorations | Logged. Needs Excited |
| Double then reset | Relic | Unassigned | Needs fulfil double, but needs reset after 3 turns (tune) | design doc Utility and decorations | Logged |
| Portal | Relic | Unassigned | A portal | design doc Utility and decorations | Logged |
| Food-Joy balance | Relic | Unassigned | A buff if there is an equal number of Food and Joy in range | design doc Utility and decorations | Logged. Close to Yin and yang |
| Midnight fireworks | Relic | Unassigned | Fireworks that cost Jade and fill the core-guest queue to the Midnight threshold | design doc Utility and decorations | Logged. Not the built Fireworks relic |
| Shadow merchant | Relic | Unassigned | Duplicate a stall every turn | design doc Relics and rewards | Logged |
| Double money | Relic | Unassigned | Guests get double Coins | design doc Relics and rewards | Logged |
| Expand the map | Relic | Unassigned | Expand the map (a portal to Shangri-La?) | design doc Relics and rewards | Logged. Close to the Pure Land |
| Midnight stall buff | Relic | Unassigned | Buff surrounding stalls at Midnight | design doc Relics and rewards; Bull "on midnight, give an enhancement to adjacent stalls" | Logged |
| Super upgrade | Relic | Unassigned | Unlocks a super upgrade but limits the number of stalls | design doc Relics and rewards | Logged |
| Double positive statuses | Relic | Unassigned | Double positive statuses' value | design doc Relics and rewards | Logged. Close to Double Happiness |
| All Food | Relic | Unassigned | Turn all guests' needs into Food | design doc Relics and rewards | Logged |
| First buy bonus | Relic | Unassigned | The first stall you buy each turn gets a bonus | design doc Relics and rewards | Logged |
| Tier 2 purchases | Relic | Unassigned | Tier 1 stalls you buy arrive at Tier 2 | design doc Relics and rewards | Logged. Partly covered by the built Flagship enhancement (places at Tier 2) |
| Reputation into Jade | Relic | Unassigned | Every time you lose 1 Reputation, gain 2 Jade | design doc Relics and rewards | Logged |
| Double merchant cut | Relic | Unassigned | Double merchant cut this level, minus one each turn after | design doc Relics and rewards | Logged. Check against "Coins never become Jade" |
| Wet fulfils | Relic | Unassigned | Wet guests fulfil 1 | design doc Relics and rewards | Logged |
| Fountain | Relic | Unassigned | Applies Wet, and Wet becomes +1 Joy when it expires (add another Wet guest) | design doc Relics and rewards | Logged |
| Spooking Banish | Relic | Unassigned | A Banish spooks nearby guests | design doc Relics and rewards | Logged (a question in its source) |
| Free-play relic (unnamed) | Relic | Unassigned | A kind of play costs no play, e.g. "Merges don't use your play" or the first spell each turn | v3 guide-creating-enhancements.md Card rules (the `<kind>_play_cost` hook) | Added by the 2027-01-02 completeness audit |

**Hero powers and spells** (the design doc's pools)

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Split needs evenly | Hero power | Unassigned | Split all needs evenly | design doc Hero powers | Logged. "Rearrange the queue" is in Fate |
| Affect a type | Hero power | Unassigned | Affect all units of a type, wherever they are | design doc Hero powers | Logged |
| Target the untouched | Hero power | Unassigned | Target a guest with no needs fulfilled | design doc Hero powers | Logged |
| Sacrifice a stall | Hero power | Unassigned | Sacrifice a stall to buff | design doc Hero powers | Logged |
| Shuffle back | Hero power | Unassigned | Shuffle all units back into the deck | design doc Hero powers | Logged. Clashes with the no-reshuffle deck |
| Food grants Joy | Spell | Unassigned | Every Food stall grants Joy to its current guests | design doc Spells | Logged |
| Serve for all | Spell | Unassigned | Grant a stall's on-serve effect to all stalls, then the stall shuts down | design doc Spells | Logged. A cousin of the borrow-a-Serve relic |
| Upgrade in hand | Spell | Unassigned | Upgrade a random stall in hand by 1 tier | design doc Spells | Logged. Roof Raising upgrades a placed stall instead |
| Transform | Spell | Unassigned | Transform another stall into this one (stacking, like Claw) | design doc Spells | Logged |
| Active hero power | Hero system | Unassigned | Each hero gets one active hero power (v1 meant its starting contracts to be this) | v3 archetypes-and-themes.md open question 12 | Added by the 2027-01-02 completeness audit. An open question in the source |
| Starter rescue action | Hero rule | Unassigned | Each hero starts with a "rescue" action: a spell in the deck or a hero power | v3 opening-level.md open decision 4 | Added by the 2027-01-02 completeness audit. An open decision in the source |
| Imp sacrifice | Spell | Unassigned | Remove an Imp from its stall for a payoff (removal cause "sacrificed"); cards can react to an Imp's removal | v3 guide-creating-imps.md "Sacrifice and other removals"; src/systems/imp_system.gd header | Added by the 2027-01-02 completeness audit. The engine names the cause; no card uses it |
| Healing Mist | Spell | Unassigned | Target a Food stall: fulfill 2 Food for guests within 1 tile, and the stall gains Blessed | v3 guide-creating-spells.md (worked example) | Added by the 2027-01-02 completeness audit. A guide example, not a design |

**Bosses from the lore reference**

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Vermilion Bird of the South | Boss or relic | Unassigned | Fiery charisma; summons every 5 s (read: every N turns) | design doc [Four Guardians](design-doc.md#four-guardians-possible-bosses-or-relics) | Logged |
| Black Tortoise of the North | Boss or relic | Unassigned | Wisdom of the ages; cannot gain statuses | design doc Four Guardians | Logged. Close to the Samurai and Blacksmith (status-blocking) |
| Azure Dragon of the East, White Tiger of the West | Boss or relic | Unassigned | Themes only (tranquil aura; protective guardian), no mechanic | design doc Four Guardians | Logged |
| Four Perils (Hundun, Qiongqi, Taowu, Taotie) | Boss or Beast (names only) | Unassigned | Lore names only; Taotie is the glutton | v3 design-doc.md Lore "Four Perils" | Added by the 2027-01-02 completeness audit. No mechanic |
| Other pantheons | Name list | Unassigned | The Twelve Heavenly Generals, the Twenty-Eight Constellations, the 8 auspicious symbols (worshipped deities stay offscreen) | v3 design-doc.md "Other pantheons" | Added by the 2027-01-02 completeness audit. No mechanic |

**Stall themes to fill gaps** (the design doc's [Stall fit review](design-doc.md#stall-fit-review): South and Southeast Asia are nearly absent; Joy stalls are thinner on theme)

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Satay | Stall (Food) | Unassigned | Southeast Asian food; no mechanic yet | design doc Stall fit review | Logged |
| Kueh | Stall (Food) | Unassigned | Southeast Asian food; no mechanic yet | design doc Stall fit review | Logged |
| Pandan cakes | Stall (Food) | Unassigned | Southeast Asian food; no mechanic yet | design doc Stall fit review | Logged |
| Durian | Stall (Food) | Unassigned | Southeast Asian food; pairs naturally with Smelly Tofu's aura | design doc Stall fit review | Logged |
| Chai | Stall (Food) | Unassigned | South Asian drink; no mechanic yet | design doc Stall fit review | Logged |
| Marigold garlands | Stall (Joy) | Unassigned | South Asian garland seller; no mechanic yet | design doc Stall fit review | Logged |
| Gamelan | Stall (Joy) | Unassigned | A performance; no mechanic yet | design doc Stall fit review | Logged. Street performers are a Hustler motif |
| Storyteller | Stall (Joy) | Unassigned | A performance; no mechanic yet | design doc Stall fit review | Logged. Ghost Stories already tells *kaidan* |
| Steam Bath | Stall (cleanse) | Unassigned | A cleanse stall in the bath, steam and herbal motif, named beside the Footbath | v3 archetypes-and-themes.md (Incense section) | Added by the 2027-01-02 completeness audit. Named only; no rule |

**Hero brainstorm ideas** (the design doc's v1-era Angry Bull, Fat Cat and Monk Frog lists and its build status; logged 2027-01-02 when those lists were removed, where they had no row yet)

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Auto-restock stall (breeder) | Stall | Unassigned | Restocks itself when its Stock runs out (an auto-restock engine) | design doc Angry Bull (Restock); build status "Breeder (auto restock)" | Logged 2027-01-02. The `restock_on_deplete` skill exists; no stall uses it. Not v1 Mythical Breeder (that is Century Eggs). Restock is Hustler / Neutral since 2026-12-27 |
| Instant first restock | Relic | Unassigned | The first Restock is instant | design doc Angry Bull (Restock relics); build status "Relics: restock buffs" | Logged 2027-01-02. v1 Vine Basket (the card is Magic Brush since 2027-01-02) did this (a dropped quirk). The other half, "buff restock amount", is Supply Cart (Hustler) |
| Restock boy | Guest | Unassigned | Only visits stalls to restock them | design doc Angry Bull (Restock units); build status "Restock boy" | Logged 2027-01-02. Partly covered by the Peddler (restocks an empty stall on serve). The AoE restock unit is Akashita (built) and the Phoenix (Tamer) |
| Enhancing guest | Guest | Unassigned | Gives an enhancement to the stalls it visits | design doc Angry Bull (Enhancements: "a unit gives enhancements on visit") | Logged 2027-01-02. Lanterns (Hustler, Confirmed for later) grants lanterns from a stall |
| Multi-enhancement stall | Stall | Unassigned | A stall card that can hold more than one enhancement | design doc Angry Bull (Enhancements); build status "Vendor with multiple enhancements" | Logged 2027-01-02. A Merged stall already holds every card's set; a card holds 1 (`enhancement_limit` is the hook) |
| Enhancement Reputation relic | Relic | Unassigned | Restore Reputation when gaining an enhancement | design doc Angry Bull (Enhancements relic) | Logged 2027-01-02 |
| Balloon | Stall or relic (open) | Unassigned | Removes or destroys statuses | design doc Angry Bull (Statuses); build status "Balloon" | Logged 2027-01-02. Footbath and Baku cleanse today |
| Status hard counters | Guests | Unassigned | Counters to status builds: many small guests; a guest whose positive statuses take away a need and whose negative statuses add one | design doc Angry Bull (Statuses hard counter) | Logged 2027-01-02 |
| Tier 4 | Rule | Unassigned | Stalls upgrade past Tier 3 ("upgrade stalls to tier 4", "add an extra stall tier") | design doc Fat Cat core ideas and Monk Frog stall ideas | Logged 2027-01-02. The code caps at T3 (the build-status clash "Max tier" kept T3). Pagoda (Neutral, Confirmed for later) is the uncapped rulebreaker |
| Worker placement | System | Unassigned | Worker placement ("send leaders") | design doc Fat Cat stall ideas and Monk Frog stall ideas | Logged 2027-01-02. Imps (built) are the nearest thing; no worker stands on the board |
| Lucky gambler | Guest | Unassigned | A gambler that always wins | design doc Fat Cat combos (money and gambling) | Logged 2027-01-02. Tone: fortune, never betting (design doc content guidelines) |
| Free rerolls from beasts | Shop system | Unassigned | Beasts grant free rerolls | design doc build status ("RNG: free rerolls from monsters") | Logged 2027-01-02. The build-status clash "Shop" kept paid, escalating rerolls. The Karma hero relic (Monk) also pays free rerolls |
| Imperial hero | Hero | Unassigned | A possible hero themed on feng shui, with a rule for each quadrant of the street | v3 design-doc.md Heroes "Imperial (idea)", Map and positioning | Added by the 2027-01-02 completeness audit. Feng shui itself went to the Hustler (2027-01-01, built) |

**v1 stalls and decorations never logged** (from the 2027-01-02 v1 sweep). Nap Pods is still under the designer's review (Mochi Toss, v1 Fried Tentacles, was confirmed for later, Hustler, at 3:50 PM). The nine others were decided on 2027-01-02 (3:36 / 3:44 PM) and moved out of Ideas (see "How rows were bucketed" at the top)

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Nap Pods | Stall (Service Joy) | Unassigned | Free, Cap 4 / 6 / 8. Holds guests until Midnight, then releases them with Excited + Savoring; closed after Midnight | v1 Nap Pods (Angry Bull) | 2027-01-02: logged as a note. The design doc marks "Rest pods" built as Teahouse, but Teahouse doesn't hold guests (Conflicts 7). The Midnight family is Tamer |

**Statuses that are ideas** (the design doc's status table)

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Excited | Status (buff) | Unassigned | +1 Joy from all sources; walks faster | design doc Needs and statuses; v1 | Logged. Tour Group, Nap Pods and the Monk's stacking buffs use it |
| Savoring | Status (buff) | Unassigned | +1 Food from all sources (v1: stacks, until the day ends) | design doc Needs and statuses; v1 Seaweed Snack | Logged. Close to Snacking and Warm. Seaweed Snack itself was cut 2027-01-02 (its appetiser idea is Spring Rolls, In discussion) |
| Divine Shield | Status | Unassigned | Blocks the next fulfilment | design doc Needs and statuses (the Apathetic group) | Logged |
| Uptight | Status | Unassigned | Can only be fulfilled 1 at a time | design doc Needs and statuses; v1 Samurai's dropped quirk | Logged |
| Hungry and Bored | Statuses | Unassigned | "Has a Food need" and "has a Joy need" as statuses | design doc Needs and statuses | Logged 2027-01-02 when the status table's idea rows were removed. Today a need is a need pip, not a status |
| Cursed | Status | Unassigned | A curse status (e.g. the Exorcist's stall, cursed for 2 turns) | design doc Needs and statuses ("stun, cursed and poisoned ... are ideas"); build status "Cursed" | Logged 2027-01-02. No shipped status has a curse tag since High Hopes dropped it (2026-12-27) |
| Poisoned | Status | Unassigned | Poisoned Stock: Fulfillment 0 until the next restock (the Plaguebearer, the Snake sprite) | design doc Needs and statuses; build status | Logged 2027-01-02. Keep "poison" out of card text. Stunned (Stun) is [Cut](#cut) |
| Stealthed | Status | Unassigned | Can't enter stalls while it lasts; the v1 Ninja became Stealthed at random | v1 Assets/Resources/Units/Tier 1/Ninja (Stealthy), Statuses/UnitStatuses/Stealthed | Added by the 2027-01-02 completeness audit. The built Ninja is speed 2 instead. Close to Wet (skip the next stall) |
| Corrosion | Status (stall debuff) | Unassigned | Stacks; −1 Fulfillment per stack (a stacking Smelly) | v2 EFFECT_IMPLEMENTATION_GUIDELINES.md (worked example) | Added by the 2027-01-02 completeness audit. A guide example, not a design |
| Well Fed, Blessed, Overcharged | Statuses (names only) | Unassigned | Placeholder status names in guide examples; no rules | v3 guide-creating-spells.md, guide-creating-stalls.md | Added by the 2027-01-02 completeness audit. Names only |

**Guests** (from the design doc's pools and the old Future guest ideas; no puzzle is stated unless noted)

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Merchant | Guest | Unassigned | Consumes 2 Stock per visit | v3 (Future guest ideas, 2026-12-28); supersedes the design doc's Cowherder ("consumes 2 each time"; variant Pet dog) and the Glutton idea | Proposed for later slices 2026-12-28. It fits any Stocked stall, not only Food. Not the Merchant guest built and replaced by the Noble on 2026-12-28 |
| Tax Collector | Guest | Unassigned | Gains 1 Coin every turn | design doc guests tier 2 | Proposed for later slices 2026-12-28 |
| Beggar | Guest | Unassigned | Has no Coins | design doc guests tier 2 | Proposed for later slices 2026-12-28. **Tone flag:** does a Beggar fit "guests are honoured"? The summoned Cat already plays the 0-Coin role |
| Hopper | Guest | Unassigned | At Midnight, its needs double (variant: Stargazer) | design doc guests tier 2 | Logged. v1 Weretiger's rule, parked here |
| Mushroom | Guest | Unassigned | Spawns a smaller spirit at every stall it visits (variant: Medium, a wandering ghost) | design doc guests tier 2 | Logged |
| Scholar | Guest | Unassigned | Needs fill faster at upgraded stalls | design doc guests tier 2 (its "Merchant" variant is unrelated to the Merchant above) | Logged |
| Sumo | Guest | Unassigned | Takes up 2 Capacity | design doc guests tier 2 | Logged. The name overlaps the shipped Sumo Ring |
| Geisha | Guest | Unassigned | While present, the stall is slower (variant: Musician) | design doc guests tier 2 | Logged. Partly covered: the Elder doubles service time |
| Summoner | Guest | Unassigned | Guests arrive faster (variant: Herald) | design doc guests tier 2 | Logged. Partly covered: the Lantern Bearer |
| Judge Yanluo | Guest | Unassigned | Shuts down the first stall with Fulfillment 1 or less | design doc guests tier 3+ | Logged. **Tone:** keep him dignified, a visiting official |
| Imperial emissaries (朝使) | Guest | Unassigned | Seek increasingly higher-value stalls | design doc guests tier 3+ | Logged. Compare the Imperial Envoy boss (Fee 3+ access) |
| Heavenly maiden | Guest | Unassigned | Resets all surrounding needs | design doc guests tier 3+ | Logged. It covers v1 Baby Dragon's need reset (cut) |
| No-Face (needs an original name) | Guest | Unassigned | Adds 1 hunger every turn | design doc guests tier 3+ | Logged. "No-Face" is a well-known film character: rename before building |
| Ancestor | Guest | Unassigned | Needs fulfilled for nearby guests go to this guest instead | design doc guests tier 3+ | Logged. **Tone:** ancestor spirits are honoured visitors |
| Exorcist | Guest | Unassigned | The stall it visits is cursed for 2 turns (tune) | design doc guests tier 3+ | Logged. The Closed status exists for it; "Cursed" is a design doc status idea |
| Plaguebearer | Guest | Unassigned | The stall's Stock is poisoned: Fulfillment 0 until the next restock | design doc guests tier 3+ | Logged. "Poisoned" is a design doc status idea; keep "poison" out of card text |
| Critic | Sprite | Unassigned | Reduces Capacity if it is 1 or less; evolves into Village elder | design doc Sprites | Logged |
| Gourmand | Sprite (Food) | Unassigned | Refining taste; evolves into a chef | design doc Sprites | Logged. Its "Toriko" evolution names a manga character: rename |
| Inspector | Sprite | Unassigned | Inspects a need; evolves into Asura | design doc Sprites | Logged |
| Oni | Sprite | Unassigned | After a visit, removes an enhancement | design doc Sprites | Logged |
| Snake | Sprite | Unassigned | Poisons Stock; evolves into Naga | design doc Sprites | Logged |
| Iwana bōzu | Sprite (Joy) | Unassigned | Makes its surroundings Wet | design doc Sprites | Logged |
| Pandaman (needs a new name) | Sprite | Unassigned | No ability ("tier 3?") | design doc Sprites | Logged. The name is a manga character's: rename |
| Leech | Sprite | Unassigned | Steals 1 need from each guest in the queue | design doc Sprites | Logged |
| Keukegen | Sprite | Unassigned | +1 need to the next guest | design doc Sprites | Logged |
| Smaller Kuro | Guest | Unassigned | Banishes itself to become a smaller Kuro | design doc more guest ideas | Logged |
| Self-destructing guest | Guest | Unassigned | Destroys itself if not fulfilled after a while | design doc more guest ideas | Logged |
| Batch spawner | Guest | Unassigned | Things that spawn in batches, e.g. spawns babies on fulfil | design doc more guest ideas | Logged. Partly covered by the Monkey King's clones |
| Corrupted monk | Guest | Unassigned | Every X turns, resets 1 need | design doc more guest ideas | Logged. The old sweep rejected the v1 Corrupted Monk enemy as breaking the Monk framing (Conflicts 6) |
| Claustrophobe | Guest | Unassigned | If there are stalls on both sides, gains a need | design doc more guest ideas | Logged |
| Werewolf, partygoers, cultists | Guests (names only) | Unassigned | Names only: a werewolf type as a hard counter to Midnight; partygoers that interact with Midnight; cultists | design doc guest one-liners and Bull Midnight | Logged. Followers is the Monk's Followers row; avoid "cult" wording (Monk framing) |
| Dog and Chicken | Summon (critter) | Unassigned | More summoned spirit critters beside the Cat Lady's Cat | v3 art-direction.md Spirit critters ("a dog and a chicken are planned") | Added by the 2027-01-02 completeness audit. No rule; the critter rig supports them |
| Relic-disabling curse | Guest | Unassigned | A guest whose curse turns off a relic's skills for a while | v3 guide-creating-relics.md Modifier Support | Added by the 2027-01-02 completeness audit |
| Macaque | Guest (Monkey King minion) | Unassigned | Turns into a copy of the guest it meets | v1 Assets/Resources/Units/Bosses/Tier 1/MonkeyKing/Macaque (Copy Unit) | Added by the 2027-01-02 completeness audit. The built Monkey King clones itself; its v1 minion isn't in v3 |
| Kotengu | Guest (Tengu minion) | Unassigned | All its needs switch to Joy, then back, alternating each day | v1 Assets/Resources/Units/Bosses/Tier 1/Daitengu/Kotengu (Capricious) | Added by the 2027-01-02 completeness audit. The built Tengu has no minions |
| Baby Octopus | Guest (Giant Octopus minion) | Unassigned | Triggers "On Fulfilled" abilities (v1 text) | v1 Assets/Resources/Units/Bosses/Tier 3/AngryOctopus/BabyOctopus (Trigger On Fulfilled) | Added by the 2027-01-02 completeness audit. The Giant Octopus row doesn't mention it |
| Pickpocket | Guest | Unassigned | Steals another guest's Coins (up to all they hold) | v1 Assets/Resources/Units/Others/Pickpocket (Steal Money); GuestGroups Level 12 (Pickpocket) | Added by the 2027-01-02 completeness audit. Tone check: it takes guests' Coins |
| Salaryman | Guest | Unassigned | Pays half Fees (50% off at stalls) | v1 Assets/Resources/Units/Others/Salaryman (Percentage Discount Code) | Added by the 2027-01-02 completeness audit. v2's Salaryman ("Adult") is a plain guest |
| Generous guest | Guest | Unassigned | Pays double Coins at stalls | v1 Assets/Resources/Units/Others/Noble (Generous) | Added by the 2027-01-02 completeness audit. The built Noble has a different rule (never enters Free stalls) |
| Bull Demon | Guest | Unassigned | Spooks the guests around it | v1 Assets/Resources/Units/Tier 1/BullDemon (Apply Spooked) | Added by the 2027-01-02 completeness audit. The v2 art name is in the old sweep's Dead code list; the v1 rule is not |
| Little Empress | Guest | Unassigned | Food Rage: moves faster until her Food is fulfilled | v1 Assets/Resources/Units/Tier 1/LittleEmpress (Food Rager), Statuses/UnitStatuses/FoodRage | Added by the 2027-01-02 completeness audit. The old sweep rejected speed tweaks as noise |
| Soul summoner | Guest | Unassigned | "Become Soul": summons a soul that raises the reward by 1 | v1 Assets/Resources/Skills/UnitSkills/BecomeSoul (no unit used it) | Added by the 2027-01-02 completeness audit |
| Thankful guest | Guest | Unassigned | Once served, the stall serves faster | v1 Assets/Resources/Skills/UnitSkills/PayTip ("Thankful"; no unit used it) | Added by the 2027-01-02 completeness audit |
| Upgrading guest | Guest | Unassigned | Upgrades the stall it visits | v1 Assets/Resources/Skills/UnitSkills/ApplyUpgrading (no unit used it) | Added by the 2027-01-02 completeness audit |
| Reputation-fed guest | Guest | Unassigned | Gains fulfillment whenever you earn Reputation | v1 Assets/Resources/Skills/UnitSkills/ReputationalFulfilment (no unit used it) | Added by the 2027-01-02 completeness audit |

---

## Cut

One line each, for the record. Cut items don't come back without a new decision.

### Hustler

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Lucky Mallet | Relic | Hustler | Guests within 1 tile gain +1 Coin each turn | v1 Magic Mallet (*uchide no kozuchi*) | Cut 2026-12-27: it did Beckoning Cat's job, a Coin-pump relic (no duplicate job) |
| Rearrange | Spell | Hustler | Move a stall | v1 (paid to move vendors; a "Moving" event) | Cut 2026-12-27: v3 places every stall fresh each Night, so it does nothing |
| Caishen's Shrine | Stall (Big money golden payoff) | Hustler | Fulfillment equals the guest's Coins, no cap | v3 (golden payoffs, 2026-12-31) | Cut 2027-01-02: the same as Portraits |
| Lantern Riddles | Stall (festival game) | Hustler | A lantern riddle game | Claude proposal (chat); design doc Stall fit review | Cut 2027-01-02: the same as Lanterns |
| Sparklers | Stall | Hustler | An AoE Joy spectacle | Claude proposal (chat) | Cut 2027-01-02: samey AoE |
| Acrobats | Stall | Hustler | An AoE Joy performance | Claude proposal (chat) | Cut 2027-01-02: samey AoE |
| Dragon Dance | Stall | Hustler | An AoE Joy performance | Claude proposal (chat) | Cut 2027-01-02: samey AoE |
| Goldfish Scooping | Stall (festival game) | Hustler | A multi-catch game | Claude proposal (chat); design doc Stall fit review; Hustler motif list | Cut 2027-01-02: a Sushi reskin |
| Compass (more lucky spots) | Relic | Hustler | Night start: mark 2 lucky slots; stalls placed there get +1 Fulfillment or −1 Fee | v3 (v2 sweep); [opening-level.md](opening-level.md#the-hustler) future relic ideas (2027-01-01) | Old: adapt. Merged with opening-level's "relics that add more lucky spots or strengthen their effects" 2027-01-02. Cut 2027-01-02 (4:31 PM): duplicate of the built feng shui hero mechanic. Dragon Turtle (In discussion) is the new feng shui relic idea; the rest of the line stays in Feng shui upgrades and relics (Ideas) |

### Tamer

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Dojo duel | Stall | Tamer | 2 guests enter; the one with fewer remaining needs is Banished | v1 Dojo | Rescued 2026-12-27, then cut the same day: the shipped Sumo Ring has the same rule and stays the canonical Banish duel |
| Pact "Bargain" | Run-start system | Tamer | A run-start boon + cost | v1 Starting Scenario | Removed 2027-01-02; the name belongs to the Bargain enhancement |

### Monk

*None.*

### Neutral

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Economical | Enhancement | Neutral | Price −1 / Value −1 (built as a Fee cut) | v1 Economical | Retired 2027-01-02: strictly worse than Bargain |
| Healthy | Enhancement | Neutral | Removes 1 debuff on serve | v1 Nutritious / Healthy | Retired 2027-01-02: cleansing stays the Monk's |
| v1 enhancement set | Enhancements | Neutral | Artisan, Modest, Roomy, Snappy, Trendy, Bountiful, Exotic, Fresh (stat-for-stat trades) | v1 | Superseded 2027-01-02 by the built 2027-01-02 set (12 cards). Fresh's idea lives on as the fresh-restock relic (In discussion) |
| Event Nights | System | Neutral | Guest, Event and Boss days; the design doc's "Special events, which are fun" (v1 ideas: a free reroll or discount, moving stalls, a beast, New Year, a Merchant, a photographer); the design doc's Fat Cat gambling events and paying to reroll events | v1; design doc Events and Fat Cat core ideas | Discarded for now 2026-12-27. The New Year choice lives on in the Rondel, the Merchant and Photographer as guests |
| Duplicate event | Event | Neutral | Double or halve your Jade; copy or remove a stall | v1 | Rejected 2026-12-27: an all-or-nothing gamble |

### Unassigned

| Name | Type | Owner | Mechanic | Source | Decision note |
|---|---|---|---|---|---|
| Stunned | Status | Unassigned | Can't move for a while | v1, v2 | Rejected 2026-12-27: Lost covers movement disruption; v2's timing was buggy. (Windchimes' one-turn stop, In discussion 2027-01-02, is not Stunned: 2027-01-02 (4:31 PM), a new clumping job) |
| v1 slows | Statuses | Unassigned | Slowed, Lulled, Bombed, Rubik's Cube | v1 | Rejected 2026-12-27: speed tweaks read as noise in a turn game. (Windchimes is In discussion as a Hustler relic that stops guests instead of slowing them, 2027-01-02; 2027-01-02 (4:31 PM): a new clumping job, not Stunned) |
| Messy, Queasy, Unwinding | Statuses | Unassigned | Enhancement side-effects and a v1 debuff | v1; design doc status table | Rejected 2026-12-27: vague, no v3 hook (Conflicts 5) |
| Scary Grove | Relic | Unassigned | Spreading vines that Spook | v1 Scary Grove and Vines | Rejected 2026-12-27: terrain spread doesn't fit fixed slots |
| Baby Dragon | Guest | Unassigned | A starting penalty that resets nearby needs | v1 | Rejected 2026-12-27: the Heavenly maiden covers need resets |
| Exile Gate | Relic | Unassigned | Remove guests with no Coins | v1 Exile Gate; design doc Destroy list | Rejected 2026-12-27 on tone: it punishes poor guests |
| Jade Emperor and Jade Dragon | Boss | Unassigned | The Jade Emperor boss | v1 | Rejected 2026-12-27: a worshipped deity on screen. Its mechanics are the Imperial Envoy's |
| Cockatrice, Weretiger | Beast, guest | Unassigned | v1 creatures | v1 | Rejected 2026-12-27: Western creatures. Weretiger's rule is parked as the Hopper |
| Bento Station | Stall (Service Food) | Unassigned | Cap 1, Fulfillment 2 / 3 / 4, Fee 2 / 3 / 4. When a serve overfills the guest's Food, the stall's next serve is instant | v1 Bento Station (Monk Frog) | Cut 2027-01-02 (3:36 PM): not interesting. Logged for review earlier that day; the old sweep had rejected its Bento Service status |
| Seaweed Snack | Stall (Stocked Food) | Unassigned | Fulfillment 1, Fee 1, Stock 3. **Serve:** +1 Savoring (stacks; every later Food fulfillment +1 per stack) | v1 Seaweed Snack (Fat Cat) | Cut as is 2027-01-02 (3:36 PM). Its appetiser idea lives on as Spring Rolls (In discussion, Hustler) |
| Sake Bar | Stall (Stocked Food) | Unassigned | **Serve:** the guest becomes Tipsy (slower; each step a 30% chance to Stun) | v1 Sake Bar (Fat Cat) | Cut 2027-01-02 (3:36 PM), no reason recorded. The old sweep had rejected Tipsy and Stunned; Rice Wine stays the drink stall |

---

## Design notes

Long reasoning moved here from the rows (most of it from [archetypes-and-themes.md](archetypes-and-themes.md) before 2027-01-02).

### Pagoda

(2026-12-27)
- **Elegant single-axis scaling** ([Core Design Principle 2](archetypes-and-themes.md#core-design-principles)): it stays the uncapped roof-stacking rulebreaker, with no multi-axis clauses like "Capacity +1 every 3 tiers". Like Slay the Spire's Searing Blow, it scales high on one axis and needs other tools to shine.
- **Upgrades should carry across Nights** for the true Searing Blow feel. Cards otherwise reset to their printed tier each Night, so this is a deliberate exception.
- **Redesign the roof-stacking proportions** so tiers stack more gracefully instead of shrinking from large to small too quickly, and so a tall Pagoda doesn't block the lanes behind it (e.g. slimmer stacked eaves). Keep the stacking visible.
- It took the name freed when the Monk's Karma relic was renamed (now Wooden Fish). v3 shows card level as physical roof tiers, so the uncapped upgrades are visible.
- This is a design note, not card text.

### Bosses

(2026-12-27)
- **Imperial Envoy and Snow Witch stay in the backlog.** Monitor them and plan hero counterplay as the full stall and relic pool is built: Fee 3+ access for the Envoy; multi-hit, reduction and Banish tools for the Snow Witch. They are build-check bosses in the Slay the Spire sense, so judge them against the final planned pool, not today's stalls.
- **Giant Octopus (clarified):** it swallows the Arriving queue and releases guests at its own current position as it moves down the street, so the guests it ferries skip the early stalls.
- All four are kept; their names may be revisited ([open question 15](archetypes-and-themes.md#open-questions)). The Bamboo boss needn't stay bamboo-themed unless it ties to a bamboo motif.

### Imps

**Imp rule (Decided, Pern Jie 2026-12-27 as the "Staff rule"; renamed and built 2027-01-01).** An **Imp** (formerly "Staff" / "Hire Staff") is played onto one of your stalls with the turn's play and no other cost. It attaches a status to that stall until Night end; the card then **stays in your deck** for later Nights. It is never consumed for the run, and it is not a Cameo card. It takes no slot and isn't a stall or relic; a Merge keeps it and it leaves with its stall. A stall holds one Imp (stall data `max_imps`, default 1, kept open as design space) and a new Imp replaces the old one. **An Imp changes how a stall meets guests, not its numbers.** The type is generic (any hero could have Imps); only Hustler content exists. On the board, each Imp shows as a small glowing orb spirit by its stall's marker bar. In v1, contracts were one-use cards held in a few slots, and each hero was meant to start with one as its hero power; v3 keeps the stall buff and drops the one-use rule. Glossary: [Imp](glossary.md#imps). Code: `ImpSystem`, [guide-creating-imps.md](guide-creating-imps.md).

The Barker (reach) shipped 2027-01-01 as the Hustler's starter Imp, replacing the v3 "+1 Capacity" Barker idea; the **Usher** (the wait: guests at a full or empty stall wait up to 2 turns) replaced it on 2027-01-02 and is built (see [content-catalog.md](content-catalog.md#imps-1)); the reach lives on as the Fragrant enhancement. The ex-Staff ideas (Greeter, Grand Opening, Cook, Runner, Cashier) change numbers, so they don't fit the rule as written: each is open to re-home (a Spell?) or rework. Extra Hands stays a Spell.

### Street Opera

**Intended direction (Pern Jie 2026-12-31, to design later):** a rulebreaker where adjacent copies *merge into one wider stage*: the model visibly expands horizontally across the neighbouring slots instead of sitting as separate stalls. Rules and stats aren't designed. The old text (Fulfillment +1 per guest inside; Capacity grows with each adjacent copy) is the v1 Big Stage's. Renamed from Big Stage because "Stage" is a banned suffix. Confirmed for later, not Slice 1 (2027-01-02). The design doc's Fat Cat "big stage that takes up a quadrant" is the same seed.

### Toys

**Rules (2027-01-02):** a Stocked Joy stall. The guest carries a toy that fulfills 1 Joy each turn for 2 turns. The ticks are status fulfillments, not serves: the Bright Star bonus doesn't apply to them, and each tick is its own fulfillment for Snacking, Refreshed and Warm. So it combos with Roasted Chestnuts' Snacking (the 2026-12-27 note: Snacking combos with Fireworks in Slice 1, and with Toys and Prawn Fishing later). **2027-01-02 (4:31 PM):** Toys and Prawn Fishing are in the Slice 1 bucket: the slice is reopened, superseding the 2026-12-27 lock's "festival games out of Slice 1".

**The design doc's toy combos (Fat Cat)** are Hustler Ideas rows: Toy game stand, Two-toy upgrade, Road toys, Toy merchant, Toy box and Toy emporium.

### Fortune Slips

**Reworked (Pern Jie 2026-12-27):** it was a chance-of-Coins stall ("50 / 75 / 100% chance the guest finds +1 / 2 / 3 Coins"), too close to the AoE Coin pump (then Lion Dance, shipped as Festival Drum 2026-12-28). It became a true *omikuji* fortune draw on every serve: Festival Drum is the AoE Coin pump, Fortune Slips is a per-guest good-or-bad omen. At T3 (100%) Bad Fortune never fires, so the Merge buys out the risk. Framed as a fortune draw, never betting (the Hustler's Avoid column). Renamed from v1 Lantern Wishing because lantern names are reserved. The design doc's "fortune sticks" festival game is this card. **2027-01-02:** Bad Fortune proposed as "the guest loses 2 Coins", since Bewitched is the Tamer's (Conflicts 2).

### Private Show

v1 Lounge also reserved itself for bosses. Renamed from Private Room (2026-12-27): the stall names the activity, not the room. **2027-01-02 starting point:** Cap 2 / 3 / 4 against the "more than 1 / 2 / 3 guests inside" threshold, so it serves full Fulfillment while it isn't crowded; Fee about 3; Duration 3. It's a boss killer (a single big guest gets 6). It fits Premium and Flagship; Grand (more seats) is its trap, because extra seats invite the crowd that drops it to 1.

### Noodles and the fresh-restock relic

**2027-01-02:** Noodles is kept with the rule "the first serve after a Restock counts double". Its base Stock must be 2+ (at Stock 1, every serve is the first after a Restock, so the rule would always be on). It wants a low-Stock, faster-restock Hustler relic as its enabler: more Restocks a Night means more doubled serves. That relic comes from v1's Fresh enhancement ("faster restock, Restock amount −1") and is logged as its own In discussion row. The old Noodles text ("while this stall restocks, its serves are ×2") is superseded.

**2027-01-02 (the Hustler Slice 1 pool, approved):** Noodles and the fresh-restock relic moved to [Slice 1](#slice-1) in the **Restock** pack, beside Unagi, Toys, Mochi Toss (the Restock + Cats bridge), Magic Brush and Treasure Bowl (settled as a relic). Stats are still to be designed.

### Charms

**2027-01-02 (Tamer, confirmed for later):** all 3 charms are kept. **Peace:** no Reputation loss if the guest drifts back. **Prosperity:** the guest can always afford Fees. **Protection:** ignores the next debuff (one charge; the old text was "ignores debuffs"). The charm type rotates each turn while the card is in hand or the shop, and locks when the stall is placed; a Merge keeps the locked charm. It lets the Tamer take downsides safely. History: the old Tamer Beasts row said it "could be Neutral" ([open question 15](archetypes-and-themes.md#open-questions): Tamer or Neutral?), and opening-level's 2027-01-01 hero redesign said it fits the Hustler's superstition theme, with its place open (open decision 1). Both are settled by this decision.

### Yakitori and Smoky

A second stall-debuff aura beside Smelly Tofu (adjacent stalls −1 Fulfillment), so Blacksmith (immune to every status, good and bad) has a real build-around role ([Status-blocking](archetypes-and-themes.md#status-blocking-steel--forge-decided)). Today the only harmful stall status in shipped data is Smelly, so Blacksmith is near-dominated by Stone Stacking at T1 (catalog audit D1). Part of the Strong flavours family. It needs a new **Smoky** status (stall debuff: +1 Restock turn on Stocked Stalls, +1 Duration on Service Stalls). Fee, Fulfillment, Stock, rarity and pool aren't set. Open call 8 still asks whether Blacksmith needs a body buff before Yakitori ships.

### Zodiac Rondel and the Nian

- **The Rondel (old, "locked" 2026-12-27):** 12 signs. Before each Night, the player advances 1, 2 or 3 steps, and pacts can also advance it. Each sign is a Night-long upside + downside, built from existing levers: the Midnight threshold, Parade size, Fee or Fulfillment changes, bonus plays, statuses on Arriving guests, Encounters. Start with 12 upside / downside pairs from existing levers before writing new effects. No legacy repo had a rondel.
- **Math:** an Act has 5 Nights, so at most 15 steps. Reaching sign 12 by Act end needs mostly 3s unless pacts push the Rondel: that is the push-your-luck tension. A 6-sign Act 1 version was suggested if needed. Rondel length is [open question 6](archetypes-and-themes.md#open-questions).
- **The Nian:** v1 had it, a big-Food beast that, once satisfied, turns **permanently** into **Happy Nian**, who gives every guest +1 Coin, +1 Food and +1 Joy. Keep the arc: a threat you calm, then a run-long blessing. In v1, the satisfied Nian was replaced in the deck by Happy Nian, which blessed every guest when it walked.
- **Start small:** 12 upside / downside pairs from existing levers before writing new effects. The Rondel and a **Pact shrine** are the Tamer's Hub stations. Around it: the **New Year choice** at the last sign (take the Nian, take Fireworks, or take Jade; v1's New Year event, a Rondel mechanic, not an Event Night) and **Sign heralds** (the current sign's animal walks with the Parade).
- **The Nian's place:** the Tamer owns the zodiac and the Nian (the Lunar New Year split, 2026-12-27); Fireworks (Hustler, built) is the folk tool against it, and whether Fireworks can calm it is [open question 7](archetypes-and-themes.md#open-questions).
- The exact Rondel and Pact mechanics were deferred to a Tamer rebalance pass ([open question 17](archetypes-and-themes.md#open-questions)).
- **2027-01-02 (4:31 PM):** the old hero-level locks were reference only (2027-01-01), but the designer brought the Rondel and the Nian arc in as **fleshed-out Ideas** (Tamer); their rows carry the full mechanics above.

### Pure Land

(Proposal, kept by Pern Jie 2026-12-27; the Monk's signature subsystem, from [archetypes-and-themes.md](archetypes-and-themes.md#monk-3-the-way-of-emptiness).)
- A misty lotus lane drawn **above** the market street, **off the snake route**, so everything stays on one screen. More slots than a street lane, all starting empty, and a short walkway. Guests enter only through Monk effects.
- At its end, a monk (or a guest with no needs left) Ascends. Anyone else **reincarnates**: back to the street entry with 1 need less. That one rule ties together the Pure Land, reincarnation, empty slots and conversion (guests who stay as monks).
- v2's separate decoration row showed that a second row on one screen reads fine.
- **Framing:** "Pure Land" is a doctrinal term, so it's a design codename; the player sees a plain place name (proposal: **Lotus Lane**, a misty lotus terrace above the street). See [Monk framing](archetypes-and-themes.md#monk-framing-decided).
- **Monk rules it leans on:** reduction is not fulfillment (the "1 need less" fires no "Need fulfilled:" or "Serve:" triggers); Meditate is a third need type or a status (open).
- **Open:** in Acts 2–3, cap it at one row or let it replace the back lane? Is Lotus Lane the display name? ([open question 14](archetypes-and-themes.md#open-questions))
- **2027-01-02 (4:31 PM):** brought in as a fleshed-out Idea (Monk); the old "Locked" was reference only.

### Karma hero relic

(Old: adapt, "Locked: Jade stays" 2026-12-27.) The Monk's shop twist through its hero relic:
- It counts **Free serves and reductions** each Night and pays out as **shop discounts and free rerolls**. v1 had Free Reroll and 50%-off Shop Discount statuses.
- **Jade stays the only currency**, under the hood: no second shop currency (the glossary's one-currency rule).
- In the Hub it lives at the Monk's **Temple Courtyard** (Karma discounts and its altar, plus a Fate preview of the next Night's arrivals).
- The design doc's Monk Frog ideas for it: a shop discount for each guest who leaves with money or doesn't spend; a spendable resource; Free services plus passive income. The design doc also adds shop weighting and bans ([Conflicts](#conflicts-to-resolve) 4). Community grant (Ideas, Monk) is close.
- Per [Core Design Principle 4](archetypes-and-themes.md#core-design-principles), the relic-heavy Karma build and the empty-lane Meditate build are separate build paths (Monk relics still occupy slots). Monk "Free" payoffs (karma, rewards for Free serves) should be Monk-only.
- **2027-01-02 (4:31 PM):** brought in as a fleshed-out Idea (Monk).

### Matchmaker

Re-themed from Tea Ceremony (Pern Jie 2026-12-27): it ties into the red-thread motif (`prop_thread_spool.glb`) and avoids crowding Teahouse, Barley Tea and Tea Master. The shared name with the placeholder Matchmaker guest (`matchmaker`, vanilla F2 J2, 3 Coins, no skills, in no pool) is deliberate: a guest + stall [Thematic Synergy Pair](archetypes-and-themes.md#thematic-synergy-pairs) around the red thread of fate. The split of mechanics between guest and stall is still to design; check the guest's mechanic against the [Spider / Silk](archetypes-and-themes.md#spider--silk-decided) thread rule (call 13). Keep the guest out of Act 1 until it's designed. **2027-01-02:** kept; owner open between Hustler and Monk.

### Borrow-a-Serve relic

(Logged 2026-12-31.) Aim: emergent synergies from reusing Serve effects off-stall. Open: what "in some form" means (which guests, how often, whether the card is used up or stays in hand), and how Serve effects that assume a stall and its Fee, Stock or Capacity behave without one. Expect more edge cases. Pern Jie 2026-12-31: only valid stall cards can be picked, meaning ones whose Serve effect works on a guest without needing the stall behind it.

### Treasure Ship

Renamed from Wholesale (Pern Jie 2026-12-27): the treasure ship is a listed Hustler motif, and a mystical object fits the relic category rule. v2 Wholesale rolled bundles on every offer; v3 keeps them as a Hustler-only relic, because in v3 a ×2 is a guaranteed T2 Merge.

### Cat Cafe and Cat Statue

v1 Cat Cafe became guests, not a stall: the shipped Cat and Cat Lady (v1 Cat Cafe, v2 Cat Owner). **2027-01-02:** a new Hustler stall summons the Cat (reuse the Cat Lady's Cat model) and supports the AoE build, since the Cat's Ascend gives Joy to guests around it. The summoned Cat is non-core with 0 Coins. Bucketed Confirmed for later as a confirmed direction.

**2027-01-02 (3:44 PM):** the designer discussed both again, so both rows are In discussion. The amplifier idea for Cat Statue is rejected. Instead there are two Cat sources for a **Cat build**, which the designer likes:
- **Cat Cafe** (Hustler stall) spawns Cats from the cafe itself.
- **Cat Statue** (Hustler relic) adds Cats to the queue at Night start. (v1's never-loaded Cat Statue turned a nearby guest into a Cat.)

Cats have 0 Coins, so they can only use Free stalls. The shipped Cat needs only Food (F1), and today's Hustler shop has no Free Food stall (Oden, Sushi, Roasted Chestnuts, Unagi, Hotpot all charge a Fee), so a Cat build needs a Free Food source or a Coin source. Not set: how many Cats each makes, and whether queued Cats count as core guests (Dawn's drift-back Reputation loss) or as Summons (Beckoning Cat gives +1 Coin only to queue arrivals that aren't Summons). Cat Statue's queue additions touch the Tamer's lane; **2027-01-02 (4:31 PM):** arrival effects and queue additions are fine for the Hustler (thematic; Beckoning Cat, which changes arrivals, is the precedent). The same call covers Welcome Tea.

**2027-01-02 (3:50 PM): Cat Food routes.** The fact above stands: Cats have 0 Coins, so a Fee keeps them out. The designer adds two routes:
- **Mochi Toss** (Hustler, Confirmed for later) is the Cat build's **main enabler**: each time it finishes restocking, it tosses mochi to guests nearby who still need Food (1 / 2 / 3 Food). That's no serve, so no Fee.
- **Roasted Chestnuts** (Neutral, built: Fulfillment 0, Fee 1) was proposed as a second route: it gives a Cat Snacking without filling its Food, so a later Joy burst would fill it, a **Cat-to-Cat chain** (one Cat's Ascend burst feeds the next Snacking Cat, which Ascends and bursts in turn). Its Fee of 1 needs Coins first, from **Festival Drum** (other guests within 1 tile of its serve gain Coins) or **Red Envelope** (an Ascending guest's Coins go to the guests with the fewest).

**Correction (2027-01-02 (4:31 PM)): the Cat-to-Cat chain does not work.** Cats have no Joy need: the shipped Cat needs only 1 Food (`data/guests/cat.json`). Snacking fires only on a Joy fulfillment above 0 ([content-catalog.md](content-catalog.md), Snacking: `amount_check` > 0), and a guest gets 0 of a need it doesn't have (`GuestInstance.fulfill_need` returns 0 at or below 0). So a Joy burst on a Snacking Cat fulfills 0 Joy and adds no Food. (A Snacking guest with Joy left, a core guest, does get the Food.) Mochi Toss stays the Cat build's Food route.

**Open design question:** should Roasted Chestnuts feed Cats at all, and if so how: Cats with a Joy need, Snacking firing on any Joy hit (even one that fulfills 0), or a Cat-specific rule?

**2027-01-02 (3:51 PM): Welcome Tea and Cats.** Welcome Tea applies to every guest arriving from the queue, so Cat Statue's queued Cats get it too. Cats summoned straight onto the street (Cat Cafe) don't, since they don't arrive from the queue.

**2027-01-02 (the Hustler Slice 1 pool, approved):** Cat Cafe, Cat Statue and Mochi Toss moved to [Slice 1](#slice-1) in the **Cats** pack (Mochi Toss bridges Restock and Cats), beside Windchimes, Fireworks and Festival Drum (which pays summoned Cats). Cat Cafe's need is **Joy** (the Cats it spawns still need only Food). Still open: how many Cats each makes, whether queued Cats are core or Summons, and the Roasted Chestnuts question above. Welcome Tea stays In discussion for a later slice; if it fulfilled a Cat's 1 Food, the Cat would Ascend on arrival (an open question).

### Dinner Show

**2027-01-02 (3:36 PM):** v1 Theatre (Fat Cat's dinner show), liked, Hustler, In discussion. A Crowd stall: all seats must be full before the show starts, then the seated guests get Joy + Food together. Proposed name Dinner Show, distinct from Street Opera (the merging stage). Open: whether an unfilled show times out like Sumo Ring's Crowd wait (each guest waits up to 3 turns; a timed-out wait still counts as the visit), and its stats. **2027-01-02 (4:31 PM):** the area-Joy proposal (guests within 1 tile outside also get 1 Joy, the AoE piece) was **dropped**: the Crowd Joy + Food package is distinctive enough, so it doesn't join the samey-AoE Joy stalls cut that day.

### Spring Rolls

**2027-01-02 (3:36 PM):** Seaweed Snack is cut as is (stacking Savoring), but an appetiser idea is logged In discussion (Hustler, Food), proposed name Spring Rolls. **3:44 PM:** the proposal is "**Serve:** the guest's next Food serve is doubled", with a short time limit (about 2 turns). Open:
- Reuse the Refreshed machinery? Refreshed (Teahouse) is ×2 on every later fulfillment all Night; this would be Food-only, one-shot and timed.
- With Sushi, does the whole course double? Proposed: the whole serve (a multi-hit serve is one serve of several fulfillments).
- Close to Noodles (the first serve after a Restock counts double), which doubles on the stall's side rather than the guest's.

### Forgetting Soup

**2027-01-02 (3:36 PM):** v1 Mushroom World is In discussion and needs a retheme. Proposed: drop the walking backwards (Reminiscing), which is Lost's job (from the Tanuki), and keep "**Serve:** the guest can visit stalls they've already been to again". Proposed name Forgetting Soup, a nod to Mengpo without naming her. Likely Hustler. **3:44 PM:** revisiting is useless without backward movement, so the proposed owner is **Tamer**, as a Lost payoff (Lost: a charge, 25% chance to walk backwards, from the Tanuki). It is a deliberate exception to one visit per Night. **2027-01-02 (4:31 PM):** the exception is **intended**. The Serve **resets the guest's visited-stalls memory** (`GuestInstance.entered_stalls`), so it can enter stalls it has already been to again; read as a reset, it clears every stall (this one included), and stalls the guest enters afterwards are remembered again as usual. It still pays off only when the guest walks back (Lost).

### Old staging suggestions

Recorded 2026-12-27 in the old hero backlogs. Superseded for the first slice by the [Slice 1 lock](archetypes-and-themes.md#slice-1-lock-decided) and by the 2027-01-01 hero redesign; kept for reference.
- **Hustler.** Starter kit (about 6 cards, all on existing effects): Interest, Beckoning Cat, Fortune Slips, Palm Reading, Greeter, Grand Opening. Second pool: festival games, Feng Shui, the Coin-scaling stalls and the shop perks.
- **Tamer.** Starter kit: the Rondel (a 6-sign Act 1 version if needed), Kappa Favor, Last Batch, Hairpin, Charms, Fireflies. Second pool: the Nian arc, eggs and brooms, Banish relics.
- **Monk.** Starter kit: Calligraphy, Temple Gate, Lotus Pond, Temple Stay with Monk / Zen Master, Magpie Bridge, the Karma relic. Second pool: the Pure Land, Wooden Fish and Matchmaker (Bonded) karma, Fate, Split Mirror. Per [Core Design Principle 4](archetypes-and-themes.md#core-design-principles), the empty-lane Meditate build and the relic-heavy Karma build are separate build paths (Monk relics still occupy slots).

---

## Changelog

- 2027-01-02: **the Usher is built** (the Hustler's starter Imp, replacing the Barker; [content-catalog.md](content-catalog.md#imps-1)). Removed the Ideas row Wait card ("waits one turn", the v3 Night 1 study's wait alternative to reach): the Usher is that card, built with a 2-turn wait. The Imps note says the Barker was replaced; the Windchimes row notes it can reuse the built hold (`hold` skill, Waiting status).

- 2027-01-02: created as the single list of unbuilt content. Moved every unbuilt row here from the hero backlog tables, the Neutral and shared backlog, Future guest ideas and Archetype golden payoffs in [archetypes-and-themes.md](archetypes-and-themes.md); the Backlog section and Slice 1 backlog cards of [content-catalog.md](content-catalog.md) (Interest and Hold's puzzle notes are in their rows); the Backlog and open ideas of [design-doc.md](design-doc.md), plus its Content pools, Stall fit review gaps, status ideas, More enhancement ideas, Shop, Card and rules mechanics and Four Guardians; [slice-1-plan.md](slice-1-plan.md)'s Between-Night Hub; and [opening-level.md](opening-level.md)'s future design space and relic ideas. Added the v1 stalls never logged (Theatre, Bento Station, Seaweed Snack, Mushroom World, Sake Bar, Windchimes, Scroll Archive, Bubble Tea Mascot, Cat Statue, Fried Tentacles, a Nap Pods note) as Ideas for review. Applied Pern Jie's decisions of 2027-01-02: Charms (Tamer, all 3 charms, rotating type), Toys and Prawn Fishing (Slice 1 candidates), Fortune Slips, Palm Reading, Private Show, Matcha, Matchmaker, Treasure Bowl and Gift Wrap (In discussion), Dumplings, Noodles (new rule), Lanterns, Bao Shop, Street Opera, Escape Room (retheme), Ring Toss and Banquet (Confirmed for later), the fresh-restock relic (new row), Stargazing + Celestial to Tamer, Yakitori, Treasure Hall and Pagoda confirmed, Franchise a Hustler idea; Lantern Riddles, Sparklers, Acrobats, Dragon Dance, Goldfish Scooping and Caishen's Shrine cut. Shadow Puppets (a design doc backlog line) is built, so it isn't listed. Then applied the designer's later calls of 2027-01-02 (3:36 PM and 3:44 PM; 3:44 wins where they overlap): Escape Room re-confirmed (retheme pending); Scroll Archive Confirmed for later (the Tamer's final payoff); In discussion: Dinner Show (v1 Theatre), Spring Rolls (a new appetiser row from Seaweed Snack), Windchimes (Rare relic), Welcome Tea (v1 Bubble Tea Mascot), Cat Statue (Cats into the queue) and Cat Cafe (a confirmed direction, now In discussion), all Hustler, and Forgetting Soup (v1 Mushroom World, Tamer, a Lost payoff); Bento Station, Seaweed Snack (as is) and Sake Bar cut. Conflicts 14 rewritten for Forgetting Soup; 15 to 18 added (Windchimes vs Stunned, Scroll Archive's tone, Dinner Show's AoE, Hustler arrival and queue relics vs the Tamer). Then the designer's calls of 2027-01-02 (3:50 PM, and the 3:51 PM correction): Fried Tentacles moved from Ideas (Unassigned) to Confirmed for later (Hustler, a confirmed direction: the Cat build's main enabler and a restock bridge), and its design doc one-liner and build-status row were removed in favour of the row; "Eat the entire stock" (from that build-status row and the Angry Bull brainstorm) added to Ideas (Unassigned); the Cat Food routes (Fried Tentacles; Roasted Chestnuts' Snacking with Festival Drum or Red Envelope Coins) added to the Cat Cafe and Cat Statue note and rows; Welcome Tea applies to every guest arriving from the queue, Cat Statue's Cats included, and not to Cats summoned straight onto the street (3:51 PM); Conflicts 19 added (the Cat-to-Cat chain vs Snacking in the code). Docs only.
- 2027-01-02: the designer reconfirmed (3:57 PM) that the other docs keep no copies of unbuilt cards or ideas, only a link here. Before [design-doc.md](design-doc.md)'s hero brainstorm lists (Angry Bull, Fat Cat, Monk Frog, Imperial), Content pools lists, status-table idea rows, enhancement, shop, card-rule and RNG idea lists and unbuilt build-status rows were removed, each idea was checked against a row here; 46 rows were added where none existed. **Hustler Ideas (16):** Toy game stand, Two-toy upgrade, Road toys, Toy merchant, Toy box (the Toys combos, formerly only in the Toys design note), Luck stat and lucky relics, Pay to activate, Temporary Jade, Tech tree, Restock builder, Reroll-powered stall, Mini copy, Useless-stall theme, Richer neighbourhood, Shared purse, Joy elixir. **Tamer Ideas (5):** Beast circus and cucumber rolls, Midnight enhancement, Bounty guest, Reborn guest, +1 play per Reputation lost. **Monk Ideas (10):** One with everything, Run-start options, Rich-leaver Reputation, Golden path, Silence, Removal relic, Tier 2 start, Average shop, Sanzu river, Restart potion. **Unassigned Ideas (15):** a new Hero brainstorm ideas group (Auto-restock stall, Instant first restock, Restock boy, Enhancing guest, Multi-enhancement stall, Enhancement Reputation relic, Balloon, Status hard counters, Tier 4, Worker placement, Lucky gambler, Free rerolls from beasts) and three status rows (Hungry and Bored, Cursed, Poisoned). Sources added to existing rows: Supply Cart, Noodles, Mountain Witch, Jade from triggers, the Karma hero relic, Fountain and the Event Nights cut. Conflicts 5 (a stale catalog reference), 9 and 10 updated for the removed design doc text; the Toys design note points to the new rows; the Cat build changelog line states the 3:51 PM Welcome Tea rule. Docs only.
- 2027-01-02: rechecked the design doc's removed Angry Bull beast relic line and Monk Frog combo line against the rows here. "Add a beast" is built (Parade Scroll, Parade Offering), "whale" is Harpoon and "trap a beast for tokens" is Jade Flask; two rows were added to Ideas where none existed: Longer beast effects (Tamer) and Chosen belief (Monk, the Night-start choice of the v1-era "Dark sect"; its spreading half is Followers). Docs only.
- 2027-01-02: completeness audit. Swept every v3 doc, data file, locale, tool and src comment and the docs' git history; the v1 Unity repo (pernjie/tofu: Units, GuestGroups, Skills, Statuses, Contracts, Heroes, Keywords, Scenarios, Rooms, Props, LevelGroups, plus the earlier vendor and decoration mapping); and the v2 Godot repo (pernjie/tofu2: resources, scenes, scripts and its four docs) for content ideas in neither this file nor the [catalog](content-catalog.md), matching on mechanic, not name. 33 rows were added to Ideas, each noted "Added by the 2027-01-02 completeness audit". From v3 (19): **Hustler:** Restock trade-off stall. **Tamer:** Pixiu. **Monk:** Incense (reserved theme). **Unassigned:** Adjacency scoring, Multi-path maps, Heavenly court, Wait card, Free-play relic, Active hero power, Starter rescue action, Imp sacrifice, Healing Mist, Four Perils, Other pantheons, Steam Bath, Imperial hero, Well Fed / Blessed / Overcharged, Dog and Chicken, Relic-disabling curse. From v1 (13, all Unassigned): Stealthed, Macaque, Kotengu, Baby Octopus, Pickpocket, Salaryman, Generous guest, Bull Demon, Little Empress, Soul summoner, Thankful guest, Upgrading guest, Reputation-fed guest. From v2 (1): Corrosion. No existing row was changed. Docs only.
- 2027-01-02: applied the designer's decisions of 2027-01-02 (4:31 PM, with a 4:33 PM correction), settling 11 of the 19 conflicts. **Heroes 2 and 3** are the Tamer and the Monk ([opening-level.md](opening-level.md#the-split-decided) updated; the Owner column note says so). **Old hero-level locks** (Zodiac Rondel, Nian → Happy Nian, Pure Land, Karma hero relic) stay Ideas, now fleshed out with their full mechanics from the pre-06dd4cf hero tables, and new Pure Land and Karma hero relic design notes; Yakitori stays Confirmed for later (Tamer). **The Neutral backlog's decisions stand:** its kept items stay Confirmed for later (Cameo stays In discussion); **Rice Wine** moved to the Tamer, Confirmed for later (4:33 PM: the Tamer has more of the "big value" effects). **Slice 1 reopened:** Toys and Prawn Fishing moved from In discussion to Slice 1 (Hustler), superseding the 2026-12-27 "festival games out of Slice 1" lock ([slice-1-plan.md](slice-1-plan.md) and the [Slice 1 lock](archetypes-and-themes.md#slice-1-lock-decided) point here). **Compass cut** (a duplicate of the built feng shui hero mechanic); **Dragon Turtle** added In discussion (Hustler relic: the Dark Star becomes a second Bright Star). **Forgetting Soup:** the one-visit exception is intended; its Serve resets the guest's visited-stalls memory. **Windchimes:** a new clumping job, not Stunned; stays In discussion (the Stunned and v1 slows Cut notes say so). **Scroll Archive:** stays Tamer, Confirmed for later; tone question deferred. **Dinner Show:** the area-Joy proposal dropped. **Welcome Tea and Cat Statue:** arrival and queue effects are fine for the Hustler (Beckoning Cat precedent). **Cat-to-Cat chain:** corrected: it doesn't work (Cats have no Joy need, and Snacking fires only on a Joy fulfillment above 0); recorded as an open design question in the Cat Cafe and Cat Statue note, and the Cat Cafe, Cat Statue and Fried Tentacles rows. The settled conflicts left the list; the rest were renumbered (old → new: 4 → 1, 5 → 2, 8 → 3, 9 → 4, 10 → 5, 11 → 6, 12 → 7, 13 → 8) and every "Conflicts N" reference outside the Changelog follows the new numbers. Earlier Changelog lines keep the numbers of their day. Docs only.
- 2027-01-02: applied the designer's approved changes (docs only here; the relic rename also changed data). **Vine Basket is now Magic Brush** (`magic_brush`; the relic naming rule; [content-catalog.md](content-catalog.md)): this file's mentions of the shipped card follow, and the Instant first restock row keeps "v1 Vine Basket", the v1 card's name, and notes the new one. **Escape Room's retheme is Riddles** (Magic Tricks dropped to avoid a clash with Magic Brush); the row is renamed, still Confirmed for later. **The Hustler Slice 1 pool is approved:** three synergy packs (Coins, Restock, Cats), 6 Food and 6 Joy Hustler stalls and the Hustler relics, neutral cards kept; written out in [Slice 1 / Hustler](#hustler). Moved to Slice 1 / Hustler: Banquet, Ring Toss, Fried Tentacles and Noodles (from Confirmed for later); the fresh-restock relic, Treasure Bowl (now a relic: its stall-or-relic question is settled), Cat Cafe (its need is Joy), Cat Statue and Windchimes (from In discussion). Toys (Restock) and Prawn Fishing (no pack) got their pack notes. **Sushi leaves the Hustler Slice 1 pool** (no pack; audit N6); its data is unchanged, and whether it goes neutral is an open question. Noted for a later slice, buckets unchanged: the enhancement pack (Lanterns, Bao Shop, Dumplings), Welcome Tea (open question: a Cat could Ascend on arrival), Private Show, Fortune Slips. The Noodles and Cat Cafe design notes record the moves. Stats of the moved cards are still to be designed. No row was dropped.
- 2027-01-02: applied the designer's approved changes (docs only here; the stall rename also changed data). **Fried Tentacles is now Mochi Toss** (2027-01-02, 8:56 PM: "tentacles was always a weird one"): same mechanic, rethemed as *mochi-maki* (fresh mochi thrown into the crowd at a roof-raising ceremony), so each Restock is a toss that feeds nearby guests who still need Food, free, Cats included. Still Slice 1 / Hustler; the row keeps its v1 Fried Tentacles source credit and gets the dated note, and every current-state mention follows (the Food list, the Cat Cafe and Cat Statue rows, the Restock pack note and the Cat Cafe and Cat Statue design notes). **Mochi is now Dango** (`dango`, the shipped Tamer stall; [content-catalog.md](content-catalog.md)): the Permanent changes row follows. Earlier Changelog lines keep the old names.

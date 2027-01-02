# Archetypes and themes

A living design reference for hero pools, archetypes, motif families, naming and category rules. **Pern Jie's decisions are ground truth.** Each item is marked:
- **Decided:** Pern Jie's call
- **Agreed:** proposed, and Pern Jie didn't object
- **Proposed:** a suggestion awaiting a call
- **Open:** listed in [Open Design Calls](#open-design-calls-living-checklist)

What each entity *does* (stats, skills, puzzles, dominance audit) lives in [docs/content-catalog.md](content-catalog.md). Player-facing words follow [docs/glossary.md](glossary.md). Content in the design doc's "Lore and naming reference" (`docs/design-doc.md`) is **placeholder inspiration**. Its names aren't meant to be used as-is. **Every unbuilt card and content idea lives in [content-backlog.md](content-backlog.md)** (since 2027-01-02): this doc keeps the heroes' loops, themes, pillars, signature subsystems, naming and motif rules and the legacy sweep history, but no longer lists unbuilt cards.

**Slice 1 (locked, 2026-12-27):** the first vertical slice is a Hustler-first, 5-Night Act 1 that ends at the **Act 1 boss: Tengu or the Monkey King**, rolled at run start and previewed from Night 1 (scope changed 2026-12-28 from "Boss 1: Tengu"). Progress is tracked in [docs/slice-1-plan.md](slice-1-plan.md); the locked card list is in [Slice 1 lock](#slice-1-lock-decided).

**Contents**
1. [Core Design Principles](#core-design-principles)
2. [Heroes](#heroes): order and codenames, [Between-Night Hub](#between-night-hub-decided-direction), [Hustler](#hustler-1-starter-night-market-tycoon), [Slice 1 lock](#slice-1-lock-decided), [Tamer](#tamer-2-pact-maker--night-parade), [Monk](#monk-3-the-way-of-emptiness), [Neutral and shared](#neutral-and-shared-backlog) (golden payoff guidelines), [draft pool mapping](#draft-pool-mapping-draft-not-wired). Unbuilt cards: [content-backlog.md](content-backlog.md)
3. [Legacy Sweep Summary (v1 & v2 → v3)](#legacy-sweep-summary-v1-tofu--v2-tofu2--v3), including [Puzzle-column decisions](#puzzle-column-decisions-2026-12-27) and [Rubric and card decisions](#rubric-and-card-decisions-2026-12-27-follow-up)
4. [Naming convention](#naming-convention)
5. [Naming Standard](#naming-standard)
6. [Category rules](#category-rules)
7. [Mechanical subthemes & reserved motifs](#mechanical-subthemes--reserved-motifs), [Thematic Synergy Pairs](#thematic-synergy-pairs)
8. [Rename proposals](#rename-proposals)
9. [Open Design Calls](#open-design-calls-living-checklist)
10. [Changelog](#changelog)

---

## Core Design Principles

**Decided (Pern Jie, 2026-12-27).** Every hero, card and backlog idea in this doc is judged against these:

1. **Emergent synergies over forced ones.** Never write explicit parasitic bonuses like "bonus Fulfillment to Lost guests": that is the developer forcing the player to do things, and it isn't fun. Write clean, general rules whose mechanics naturally interlock, so players delight in discovering synergies themselves (e.g. Spider Lady + Silk Market, or a guest that only enters Fulfillment-1 stalls + a rapid 1-Fulfillment stall that can serve many times). See [Thematic Synergy Pairs](#thematic-synergy-pairs).
2. **Elegant card text and single-axis scaling.** Keep card text clean and readable, with no clunky clauses like "Capacity +1 every 3 tiers". Scaling in a single dimension is a perfectly reasonable, deliberate balance constraint: like Slay the Spire's Searing Blow, a card can scale sky-high on one axis but only ever affects one target, so it can't win everything alone and players must pair it with other tools.
3. **Spell vs. Stall vs. Relic.**
   - **Stall** = an ongoing board engine guests enter turn after turn (occupies a slot, merges to upgrade, shapes routing).
   - **Relic** = a persistent passive rule-bender on the board (occupies a slot, never serves directly, warps nearby stalls and guests).
     - **Exception: Fireworks (Decided, Pern Jie 2026-12-27).** Fireworks is a relic that hits guests in an area around its slot on a timer. No guest ever enters it and it never merges, so it is a relic, not a stall.
   - **Spell** = a one-shot, targeted, timing-based intervention that takes **no** board slot (e.g. Roof Raising, Delivery, Beast Call, Blessing). Only make an effect a Spell when timing and targeting are the core puzzle.
4. **Multi-archetype heroes.** Not every card in a hero's pool needs to align with one archetype. As in Slay the Spire, a hero supports multiple distinct builds that players choose between during a run. Example: Monk relics still occupy slots, so an empty-lane Meditate build and a relic-heavy Karma build are separate build paths, rather than everything serving empty slots. To design an archetype, see [guide-designing-archetypes.md](guide-designing-archetypes.md).
5. **Let players fall into traps and learn (Decided, Pern Jie 2026-12-27).** Don't smooth cards until they are safe everywhere. A card's puzzle is learning when it shines and when it is a trap, and skilled players learn to exploit the edge cases. Sharp failure modes are what make finding the right board and placement rewarding: clogging a Hotpot, a 1-Food guest who still pays for and eats a whole Sushi course, draining a rich guest's Coins early at Oden. Every card gets an honest **Skip / Trap** answer (Principle 6), recorded in the catalog's **Puzzle (Shines / Trap)** column ([content-catalog.md](content-catalog.md)). That answer is a real in-play trap where one exists; it is never a trap invented to fill the cell.
6. **Rarity & Puzzle Rubric (Decided, Pern Jie 2026-12-27).**
   - **Rarity sets the job.** **Starters and Commons** are foundational role-players with broad utility. **Rares** are sharper synergies and tradeoffs. **Epics** are narrow, high-ceiling build-arounds that players should often skip unless their deck fits. *Sanity check:* a Common that is too narrow, or an Epic that is too generic, is probably in the wrong rarity tier.
   - **Not every card needs a literal self-sabotage trap.** Slay the Spire's Pommel Strike and Shrug It Off are clean role-players, and that is fine. Pern Jie: don't force a trap onto a card that doesn't have one. Each card answers three questions:
     - **Shines:** a concrete situation where it is strong.
     - **Skip / Trap:** either a real in-play trap, or a real reason a winning run passes on it (wrong deck, wrong timing, anti-synergy). Vanilla starters may say **Vanilla baseline**.
     - **No duplicate job:** if two cards give the same Shines and Skip answers, one of them is redundant (as Lucky Mallet was to Beckoning Cat; see [Cut](content-backlog.md#cut)).

---

## Heroes

**Being redesigned from scratch (Pern Jie, 2027-01-01):** see [docs/opening-level.md](opening-level.md#hero-redesign-from-scratch). The old hero backlogs are reference only, not binding. Their unbuilt rows moved to [content-backlog.md](content-backlog.md) on 2027-01-02, as Ideas unless decided since.

### Hero order and codenames (Decided)

**Order (locked):** #1 **Hustler** (the starter: it plays the base loop straight) → #2 **Tamer** → #3 **Monk** (it inverts the game, so it comes last). Each hero should be **more unique and expansive**, not cut down: the [content backlog](content-backlog.md) records every kept idea, and staging (a starter kit first, expansion pools later) is a release order, not a cut.

Hero animals and masks are **placeholders, not locked**. Use the codenames in design talk. The repo ids stay until a rename pass.

| # | Codename | Repo id | Rule it bends | Pillars | Motif family | Avoid |
|---|---|---|---|---|---|---|
| 1 | **Hustler** (Night-Market Tycoon) | `hustler` | Coins stop being just a gate, the shop becomes a market you work, and slots gain identity | **Feng Shui** placement; the **Jade economy** (interest, surplus, shop perks, bundles); **Coin-pumping** guests and pricey **Coin-scaling** stalls; **festival games** and Joy spectacle; **Restock** engines (moved from Tamer; generic restock tools are Neutral); **Imps** (formerly Staff): cards played onto one of your stalls for the Night that change how it meets guests (the card stays in the deck; the Usher is the one built) | Square-hole coins, the beckoning cat, fortune slips, palm reading, goldfish scooping, prawn fishing, ring toss, the Lunar New Year celebrations (red envelopes, lion dance, fireworks), street performers, the treasure ship | Betting or gambling framing: it is fortune and festival games (design doc content guidelines). Shopkeepers or human workers on the board (an Imp is a small spirit by its stall, not a worker) |
| 2 | **Tamer** (Pact-Maker / Night Parade) | `tamer` | The queue stops being only the night's: the Tamer writes into it, and borrows power that comes due later | Mythical beasts and **the Parade**; **boon + downside** tradeoffs; **pacts** (borrowing from evil entities); the **Midnight** archetype; **non-guest entities** in the Arriving queue and the Parade (moved from Monk); the **Zodiac Rondel** and the **Nian Beast**; **Banish**. *Restock is no longer a Tamer pillar*; only beast-linked restock stays (Pickles, Akashita, Paper Offerings) | The Night Parade, the ox hour and Midnight, the zodiac and the Nian (its half of Lunar New Year), moon festival food, pungent and spicy street food, sumo, eel and fugu thrill-eating | Coins and luck as a payoff (Hustler); Free and karma payoffs (Monk) |
| 3 | **Monk** (The Way of Emptiness) | *(planned; no hero JSON)* | Inverts the base game: win by leaving slots empty and shrinking needs, not by filling the street | **Reducing needs** (not fulfilling them); **empty-slot scaling**; the **Pure Land** second realm (**kept**, Pern Jie); **converting guests into monks** who meditate at empty slots (chain conversion, built on need-merging); **reincarnation** loops; **positive status stacking and transfer**; **Karma** (Karmic Ripple); optional **Fate** (queue curation); Free service and Cleanse; a shop twist through its hero relic (Jade stays under the hood; no second shop currency) | Rock gardens, temple tea, vegetarian temple fare, wooden fish (*mokugyo*), lotus, prayer beads, stone stacking, the temple gate, a misty lotus terrace, free hospitality to quiet spirits | Heavy doctrine; "cult", "sect" and "poverty" wording; worshipped figures on screen |

**Lunar New Year split (Decided, Pern Jie 2026-12-27).** The Tamer owns the zodiac and the Nian (the Zodiac Rondel and its capstone beast). The Hustler owns the festival celebrations: Red Envelopes, Lion Dance, Fireworks and the Festival Drum (the Lion Dance's AoE Coin stall shipped as Festival Drum on 2026-12-28, so the Lion Dance name is free for a future spell or relic). Fireworks can still calm the Nian as a cross-hero card (Open question 7).

### Monk framing (Decided)

Pern Jie asked whether to drop the Buddhism/monk aspect, given the game's Japanese/Chinese focus. **Decision: keep it.** Frame it as **Zen/Chan temple-fair culture and monastic hospitality**, which is native to both Japanese and Chinese tradition:
- rock gardens, temple tea and vegetarian fare
- wooden fish, lotus, prayer beads, stone stacking
- monks offering free hospitality to quiet spirits

Keep worshipped figures (the Buddha, bodhisattvas) **offscreen**: presences, blessings and relics only, never characters. Avoid doctrine-heavy terms. The design doc's Monk Frog row (its Heroes table) and motifs line still list "cults" and "poverty"; read those as "followers / assembly" and "simplicity / alms" until that row is rewritten.

The newer Monk pillars follow the same rules:
- **Conversion is an invitation, not proselytizing.** A guest *chooses to stay* (a temple stay, taking up meditation). Player-facing text should avoid "convert" (proposal: the guest "stays as a monk").
- **"Pure Land" is a design codename.** It is a doctrinal term, so the player sees a plain place name (proposal: **Lotus Lane**, a misty lotus terrace above the street).
- Alms and Free service read as generosity, never as "poor" guests.

### Implementation status (verified)

| Fact | Evidence |
|---|---|
| **Hero pools are wired (2026-12-28; Tamer stalls 2027-01-01).** Tagged: Hustler Festival Drum, Hotpot, Oden, Portraits, Sushi, Unagi, Beckoning Cat, Fireworks, Red Envelope, Magic Brush; Tamer every stall in `data/stalls/tamer/` (21), Midnight Bell, Weaver's Shuttle, Parade Offering, Parade Scroll, Beast Call. Neutral `hero_id: ""`: the starters, Roasted Chestnuts, Gourd, Money Toad, Conch, Roof Raising, Delivery, Blessing and both enhancements (see [draft pool mapping](#draft-pool-mapping-draft-not-wired)) | `data/**`; counts in [catalog Heroes](content-catalog.md#heroes-2-in-data) |
| The shop keeps a card if `ShopSystem.is_in_hero_pool(card.hero_id, hero)`: neutral, or the run's own hero (enhancements too). `tools/validate_data.py` checks every `hero_id` names a hero (or is `""`), that starting decks hold no other hero's cards, and each hero's pool health | `shop_system.gd` (`is_in_hero_pool`, `_build_pool`); `validate_data.py` (`check_hero_pools`) |
| The stall folders are only filing. ContentRegistry loads subfolders recursively and ignores the folder name; `hero_id` decides the pool (Unagi moved to `data/stalls/hustler/rare/`, Hotpot ships in `data/stalls/hustler/rare/`, Oden and Sushi ship in `data/stalls/hustler/common/`, Portraits ships in `data/stalls/hustler/epic/`; every stall in `data/stalls/tamer/` is tagged Tamer since 2027-01-01) | `content_registry.gd:80-97` |
| `exclusive_cards` is parsed but **never read**; both heroes have it empty. (`passive_skills`, also never read, was replaced 2027-01-01 by `mechanics`: a hero's own rule as one script on the generic `HeroMechanic` hook, the Hustler's feng shui first; [guide-creating-hero-mechanics.md](guide-creating-hero-mechanics.md).) The shop uses `hero_id`; `validate_data.py` requires any listed exclusive card to carry the hero's `hero_id` | `hero_definition.gd`; `data/heroes/*.json` |
| **Hero Select (2026-12-28):** Start → Hero Select lists every hero by `select_order` (Hustler 1, selected by default; Tamer 2). A run started without a hero defaults to the first (`RunProgression.get_default_hero_id`). The simulator still defaults to `--hero=tamer` | `src/ui/screens/hero_select/`, `level_flow_manager.gd`, `run_progression.gd`, `tools/sim/sim_cli.gd` |
| Monk has no hero file | `data/heroes/` holds only `tamer.json`, `hustler.json` |

**Gap against the locked order:** closed for the slice's entry point: the Hustler is hero #1 on Hero Select and the default. Its own pool is Oden, Unagi, Beckoning Cat, Red Envelope and Magic Brush until the rest of the Slice 1 cards land.

### Starting decks (verified, `data/heroes/`)

| Hero | Reputation · Jade | Opening hand | Deck (8 / 6 cards) |
|---|---|---|---|
| Tamer (`tamer`) | 10 · 8 | 3 | Barley Tea ×3, Stone Stacking ×3, Roof Raising ×1, Beast Call ×1 |
| Hustler (`hustler`) | 10 · 10 | 3 | Barley Tea ×3, Stone Stacking ×3 |

### Between-Night Hub (Decided direction)

**Pern Jie's direction (2026-12-27).** Instead of a bare Shop screen between Nights, use a **single unified Between-Night Hub** screen. It has a shared core plus **one signature hero centerpiece station**:
- **Shared core (every hero):** the Shop (card offers), the deck and upgrades, and the Next Night gong. The hub still includes the shop.
- **Hustler:** its bustling **Market** (its shop perks).
- **Tamer:** the **Zodiac Rondel** and a **Pact shrine**.
- **Monk:** a **Temple Courtyard**.

Keep it **one snappy screen**, not a multi-room town menu. The unbuilt Hub stations and perks are rows in [content-backlog.md](content-backlog.md) (Hub station and shop perk rows, under each hero).

### How to read the hero backlogs

The hero backlog tables moved to [content-backlog.md](content-backlog.md) (2027-01-02). Its header explains the Source and Decision note columns (`v1` / `v2` / `v3`; the old `port` / `adapt` statuses) and how legacy real-time numbers read in turns and tiles.

### Hustler (#1, starter): Night-Market Tycoon

**Loop.** The Hustler plays the base loop straight (place stalls, serve guests, earn Jade, shop), then rewards playing it *richly*:
- **Coins become a resource.** Pump guests' Coins up, then cash them in at stalls whose Fulfillment or Fee scales with Coins. Coins still never become Jade.
- **The shop becomes a market you work.** Interest on saved Jade, bundles, held offers and cheaper rerolls.
- **Slots gain identity (Feng Shui).** Some slots are lucky tonight, so *where* a stall goes matters beyond adjacency.

**Signature subsystem: the Feng Shui street and the Jade ledger.** Each Night, a compass marks lucky slots, and Jade held at Night end earns interest. Both are visible one-rule additions that don't change how guests walk, which is why this hero is the starter.

**Backlog:** the Hustler's unbuilt cards (the Jade economy and shop perks, Coin-scaling stalls, festival games, Feng Shui relics, restock engines, Imps) are in [content-backlog.md](content-backlog.md), grouped under Hustler in each bucket. Its shipped cards (Beckoning Cat, Red Envelope, Festival Drum, Portraits, Hotpot, Sushi, Oden, Fireworks, Magic Brush, Unagi, the Usher, and the Neutral Conch and Roasted Chestnuts) and the Noble are in [content-catalog.md](content-catalog.md); their design history is in this doc's changelog and the [catalog changelog](content-catalog.md#changelog).

**Imp rule (Decided, Pern Jie 2026-12-27 as the "Staff rule"; renamed and built 2027-01-01).** An **Imp** is played onto one of your stalls with the turn's play, stays there until the Night ends and stays in the deck; it changes how a stall meets guests, not its numbers. The full rule is in [guide-creating-imps.md](guide-creating-imps.md) and the backlog's [Imps design note](content-backlog.md#imps); the glossary entry is [Imp](glossary.md#imps).

**Suggested staging:** moved to the backlog's [Old staging suggestions](content-backlog.md#old-staging-suggestions).

**Review outcome (Decided, Pern Jie 2026-12-27).** Every reviewed Hustler mechanic was kept, and the Staff cards became **Imps**. The ones since shipped (Hotpot, Sushi, Portraits, Oden, Fireworks; the [audit](#audit-decisions-2026-12-27) locked **Oden**, was Roast Duck) are in [content-catalog.md](content-catalog.md). The unbuilt ones are rows in [content-backlog.md](content-backlog.md), with the review's re-theme, the audit's renames and later cuts in their Decision notes.

### Slice 1 lock (Decided)

**Pern Jie (2026-12-27): "lock the rest for the first slice".** The first vertical slice is a **Hustler-first, 5-Night Act 1** (one lane, 6 slots; Nights 1-4 plus the Night 5 boss) that ends at **Boss 1: Tengu** (`tengu`, locked; **changed 2026-12-28:** Night 5 rolls Tengu or the Monkey King at run start, and a Boss preview shows the rolled boss from Night 1). Progress is tracked in [docs/slice-1-plan.md](slice-1-plan.md).
- **New cards:** Beckoning Cat (Rare relic; +1 Coin to non-summoned guests, revised by Pern Jie and built 2026-12-28), Festival Drum (Rare Joy stall; replaced the Lion Dance proposal, built 2026-12-28), Hotpot (Rare Food stall; built 2026-12-29), Sushi (Common Food stall; re-locked as a fixed-price forced course and built 2026-12-29), Oden (Food stall), Portraits (Epic Joy stall; re-scaled to +1 Fulfillment per 3 / 2 / 1 remaining Coins and built 2026-12-29), Fireworks (Rare periodic AoE relic; locked and built 2026-12-30: every 3 turns, radius 1), Roasted Chestnuts (Neutral Common Stocked Food stall; locked and built 2026-12-31: Fulfillment 0, Serve: 1 / 2 / 3 Snacking), **Red Envelope** (Rare relic; pulled into Slice 1 by Pern Jie 2026-12-28, built the same day) and **Conch** (Rare relic; areas and auras reach 1 tile further; queued 2026-12-28, locked and built 2026-12-30 as a **Neutral** card, so it sits in both shops). **Oden's stats are locked** (revised 2026-12-28, built the same day), and so are **Sushi's** (Pern Jie 2026-12-29) and **Roasted Chestnuts'** (Pern Jie 2026-12-31); all three are in [content-catalog.md](content-catalog.md); the rest are mechanics with stats still to set.
- **Live-data tweaks locked alongside the slice (2026-12-27):** the Magic Brush rework and the Hanzaki and Baku downsides change shipped cards. **Implemented 2026-12-28** ([Slice 1 plan checklist](slice-1-plan.md#live-data-tweaks-locked-2026-12-27)).
- **Guests:** the shipped core guests, plus the **Noble** (`noble`, refuses Free stalls; replaced the Merchant on 2026-12-28, Pern Jie) and the **Taster** (`taster`, the Fulfillment-1-only guest).
- **Between-Night Hub (minimal Slice 1 twist):** Interest and Hold, on top of the shared shop core. Not built yet: their rows are in the backlog's [Slice 1](content-backlog.md#slice-1) bucket.
- **Not in Slice 1:** every other card, including the rest of the festival games and every Imp but the Hustler's starter (the Barker, built 2027-01-01, replaced by the Usher 2027-01-02). The unbuilt ones are rows in the [backlog](content-backlog.md). **Superseded in part (Pern Jie, 2027-01-02, 4:31 PM):** Slice 1 is reopened, and two festival games (Toys, Prawn Fishing) joined it: see the backlog's [Slice 1](content-backlog.md#slice-1) bucket. **2027-01-02:** the Hustler Slice 1 pool is approved (three synergy packs: Coins, Restock and Cats); it is listed only in the backlog's [Slice 1 / Hustler](content-backlog.md#hustler) section.

### Tamer (#2): Pact-Maker / Night Parade

**Loop.** The Tamer writes into the street's queues and borrows against the future:
- **Pacts.** Power now, with a named creditor (a beast in the Parade or an entity in the Arriving queue) or a lockout later.
- **Beasts.** Every beast is a boon + downside, and Tamer cards turn the Parade into fuel.
- **Midnight.** Pull it earlier and stack payoffs behind it.

**Signature subsystem: the Zodiac Rondel (locked).**
- 12 signs. Before each Night, the player advances **1, 2 or 3** steps, and pacts can also advance it.
- Each sign is a Night-long upside + downside, built from existing levers: the Midnight threshold, Parade size, Fee or Fulfillment changes, bonus plays, statuses on Arriving guests, Encounters.
- **Math:** an Act has 5 Nights, so at most 15 steps. Reaching sign 12 by Act end needs mostly 3s, unless pacts push the Rondel. That is the push-your-luck tension.
- The cycle culminates in the **Nian Beast**. v1 had it: a big-Food beast that, once satisfied, turns **permanently** into **Happy Nian**, who gives every guest +1 Coin, +1 Food and +1 Joy. Keep that arc: a threat you calm, then a run-long blessing.

**Non-guest entities (moved from Monk).** They live in the Parade or the Arriving queue. They must be **non-core**, so they don't delay Midnight (which counts core guests) or cost Reputation.

**Restock moves out.** Generic restock goes to Neutral (Delivery, Gourd) and Hustler (Magic Brush, Unagi). Beast-linked restock stays Tamer: **Pickles** (a Kappa per restock), **Akashita** (a beast's boon), **Paper Offerings** (a Banish payoff).

**Backlog:** the Tamer's unbuilt cards are in [content-backlog.md](content-backlog.md), under Tamer in each bucket; the Rondel's math is in its [design note](content-backlog.md#zodiac-rondel-and-the-nian). Shipped Tamer cards are in [content-catalog.md](content-catalog.md). **Suggested staging:** moved to the backlog's [Old staging suggestions](content-backlog.md#old-staging-suggestions).

**Rebalance & Rondel Design Note (Decided, Pern Jie 2026-12-27).**
- **Kept:** every reviewed Tamer mechanic (all unbuilt: rows in [content-backlog.md](content-backlog.md)). The v1 Dojo duel, rescued into Banish in the review, turned out to be the same rule as the shipped Sumo Ring (`sumo_ring`), so it is cut as a duplicate (2026-12-27). Sumo Ring stays the canonical Banish duel: sumo is the more specific, visually iconic night-market activity.
- **Planned later pass:** the kit is getting crowded and messy, so it gets a dedicated **rebalance pass**, which also sorts out the exact mechanics of the **Zodiac Rondel** (the 12 signs, advance rules, how pacts nudge it) and the **Pact** cards (see Open questions 5 and 6). Until then, the Tamer rows in the [content backlog](content-backlog.md) are a backlog, not a final kit.

### Monk (#3): The Way of Emptiness

**Loop.** The Monk inverts the base game. Other heroes fill slots with stalls to fulfill needs. The Monk:
- leaves slots **empty** and scales off them
- **shrinks** needs instead of fulfilling them
- invites guests to **stay as monks**, who meditate at empty slots and make neighbours' fulfillments count double
- sends guests who slip through **round again** (reincarnation)
- lets the patient cross over through the **Pure Land**

**Signature subsystem: the Pure Land (kept, Pern Jie).** Proposal:
- A misty lotus lane drawn **above** the market street, **off the snake route**, so everything stays on one screen.
- It has more slots than a street lane, all starting empty, and a short walkway. Guests enter only through Monk effects.
- At its end, a monk (or a guest with no needs left) Ascends. Anyone else **reincarnates**: back to the street entry with 1 need less.
- That one rule ties together the Pure Land, reincarnation, empty slots and conversion.
- v2's separate decoration row showed that a second row on one screen reads fine.

**Rules to settle first:**
- **Reduction is not fulfillment.** It fires no "Need fulfilled:" or "Serve:" triggers. v1's Karmic Ripple also skipped on-fulfil triggers, and the rule makes the Monk a natural Monkey King counter.
- **Meditate** is either a third need type or a status (open).
- Decide whether a buff stack means strength or duration.
- **A card outlet.** One play a turn with no reshuffle clogs a hand that wants empty slots.

**Backlog:** the Monk's unbuilt cards are in [content-backlog.md](content-backlog.md), under Monk in each bucket. The Monk has no hero file; Footbath, Zen Garden and Candied Fruit (drafted Monk) are Tamer cards since 2027-01-01. **Suggested staging:** moved to the backlog's [Old staging suggestions](content-backlog.md#old-staging-suggestions).

**Review outcome and theme note (Decided, Pern Jie 2026-12-27).**
- **Kept:** every reviewed Monk mechanic (all unbuilt: rows in [content-backlog.md](content-backlog.md), with the review's re-themes and the audit's renames in their Decision notes). The Tea Ceremony → **Matchmaker** re-theme pairs with the placeholder Matchmaker guest as a planned [Thematic Synergy Pair](#thematic-synergy-pairs).
- **Planned later pass:** Monk's themes need a consolidation and rebalance pass (Pern Jie: "we need to review the themes later").

### Neutral and shared backlog

**Backlog:** the Neutral and shared unbuilt cards are in [content-backlog.md](content-backlog.md), under Neutral (owner moves are in their Decision notes). The enhancement set (all twelve built 2027-01-02), Gourd, Delivery, Roasted Chestnuts and Conch are in [content-catalog.md](content-catalog.md). The [Pagoda](content-backlog.md#pagoda) and [boss](content-backlog.md#bosses) design notes moved with their rows.

**Archetype golden payoffs (ideas, logged for Pern Jie 2026-12-31; not designed or decided).** The payoff card a build drafts toward. Guidelines: it scales off the archetype's own resource with no cap; it does almost nothing outside its archetype (narrow, so never strictly better than another card); it is Rare or Epic and a spectacle when it fires. True infinite loops can't happen (a skill can't re-fire from its own effects), so "broken" means unbounded scaling across turns and Nights, or copies of copies. **Decided (Pern Jie 2026-12-31): the shop never weights offers toward an archetype the player is building;** finding the synergies is the point. To design an archetype, work through the checklist in [guide-designing-archetypes.md](guide-designing-archetypes.md).

The payoff ideas are rows in [content-backlog.md](content-backlog.md) (Type "Golden payoff", and the other copy ideas beside them).

### Future guest ideas (unbuilt)

Moved to [content-backlog.md](content-backlog.md) (2027-01-02): the guest ideas are Ideas rows under Unassigned, with their tone and name flags.

### Draft pool mapping (DRAFT, not wired)

**Partly wired (2026-12-28).** The heading keeps its old name so links stay stable. Tagged 2026-12-28: the **Hustler** row (Unagi, Magic Brush, plus Oden, Red Envelope, Beckoning Cat and Festival Drum, shipped 2026-12-28) and the **Tamer** cards that need beasts to work (Pickles, Parade Deck, Spirit Medium, Parade Offering, Parade Scroll, Beast Call). **Tagged 2027-01-01 (Pern Jie):** the rest of the Tamer column, plus Footbath, Zen Garden and Candied Fruit (drafted Monk), Shadow Puppets and Weaver's Shuttle (drafted Neutral): every stall in `data/stalls/tamer/`, Midnight Bell and Weaver's Shuttle are Tamer. The Hustler shop now holds 7 stalls (its 6 plus Roasted Chestnuts) and no common Joy stall, which `tools/validate_data.py` ("Hero shop pools") reports as a warning. The table below is the draft as written, not the live tags (see [Implementation status](#implementation-status-verified)).

This is a starting draft for when `hero_id` gets used. It maps existing cards to **Neutral**, **Hustler**, **Tamer** or **Monk** by what the mechanic does today. Moving a card means setting its `hero_id` (and optionally its folder).

| Pool | Stalls | Relics | Spells | Enhancements |
|---|---|---|---|---|
| **Neutral** | Barley Tea, Stone Stacking (starters); Shadow Puppets (pure adjacency); Roasted Chestnuts (Snacking, built 2026-12-31) | Weaver's Shuttle, Money Toad (positional Coin top-up, built 2026-12-31), Gourd (restock tool) | Roof Raising, Delivery (restock tool) | Bargain, Express, Grand, Wholesale, Cozy (shipped 2027-01-02) |
| **Hustler** | Unagi (restock ramp); Festival Drum (AoE Coin pump, built 2026-12-28) | Magic Brush (restock card draw: first Restock each turn draws 1 card); Beckoning Cat (Rare Coin pump, built 2026-12-28). Money Toad (the Coin top-up that replaced Lucky Frog, 2026-12-31) stays Neutral | — | — |
| **Tamer** | Pickles, Red Bean, Smelly Tofu, Spicy Skewers, Paper Boats, Ghost Stories, Teahouse, Mooncakes, Dango, Moon Terrace, Silk Market, Parade Deck, Spirit Medium, Sumo Ring, Pufferfish, Paper Offerings, Blacksmith | Parade Offering, Parade Scroll, Midnight Bell | Beast Call | — |
| **Monk** | Footbath, Zen Garden, Candied Fruit (a finisher reduces what's left) | — | Blessing (fulfill a need) | — (Healthy, the cleanse enhancement, retired 2027-01-02) |

Notes on the draft:
- **Restock moved (2026-12-27).** Restock is no longer a Tamer pillar. Generic tools (Gourd, Delivery) are Neutral. Engines (Magic Brush, Unagi) are Hustler. Beast-linked restock (Pickles, Paper Offerings; Akashita is a beast) stays Tamer.
- **Hustler is still the biggest gap.** Restock gives it 1 stall and 1 relic. None of its other pillars (Feng Shui, Jade, Coins, festival games, staff) has a player card. The `grant_tokens` (Jade) effect exists, but no content uses it (`src/skill_effects/grant_tokens_effect.gd`). The only Joy AoE is the enemy-side Cat. See the Hustler starter kit.
- **Tamer holds 17 of 22 shopable stalls.** If pools are wired as drafted, the Monk shop would offer 4 stalls (3 Monk + Shadow Puppets) and the Hustler shop 2 (Unagi + Shadow Puppets). Wire pools **after** each hero has 6 or more cards of its own.
- **Free stalls sit with Tamer today** (Paper Boats, Pickles, Paper Offerings, Moon Terrace). Free is a Monk pillar. Their Free is incidental to a Tamer tradeoff, so they stay Tamer. Monk "Free" *payoffs* (karma, rewards for Free serves) should be Monk-only.
- **Zen Garden** (`zen_garden`) rewards debuffs, which is a Tamer tradeoff *payoff*. Under the Zen Garden name (applied 2026-12-27), it reads as Monk: calm for the troubled. **Resolved 2027-01-01 (Pern Jie):** the card is Tamer; the name Zen Garden is reserved for a future Monk card (relieving negative thoughts), with no rename now.

---

## Legacy Sweep Summary (v1 `tofu` & v2 `tofu2` → v3)

Both legacy repos have now been swept: v1 by a full read of its assets and effect scripts, v2 by the earlier v2 sweep report. **Everything worth keeping is in [content-backlog.md](content-backlog.md) (since 2027-01-02; the hero backlogs before that) or listed here. Both old repos can be safely forgotten.** v1 stalls the sweep missed were logged there as Ideas on 2027-01-02.

- **v1 `tofu`** (Unity, last commit 2025-05-12). The ancestor of most v3 content and all three heroes.
  - It ran in real time, on free-form rooms (Maze, Two Lanes, Three Lanes) with portals.
  - The player's deck was the **guest deck**: the shop sold stalls, decorations, enhancements, contracts *and guests*.
  - A run was 15 levels in 3 tiers, with bosses on levels 5, 10 and 15 and Event days in between.
  - Stalls and decorations were filtered per hero (Angry Bull, Fat Cat, Monk Frog), but the hero files themselves were empty stubs: no deck and no power.
- **v2 `tofu2`** (Godot 4.4, 2025-07 to 08). Turn-based, with no heroes. The direct ancestor of v3's Tamer content.

### Design review decisions (2026-12-27)

Pern Jie reviewed this summary in four parts (Hustler, Tamer, Monk, then Neutral / enhancements / bosses / Discarded). **Decided:**
- **Hustler:** every reviewed mechanic kept. Staff cards (now **Imps**) are reusable once-per-Night cards that stay in the deck. The v1 Billboard relic is re-themed from "Posters" to **Merchant Seal** (placeholder mystical name; alt Golden Abacus).
- **Tamer:** every reviewed mechanic kept. The v1 Dojo duel was rescued into Banish here, but it turned out to be the same rule as the shipped Sumo Ring, so the audit cut it as a duplicate (2026-12-27). A dedicated rebalance pass, including the exact Zodiac Rondel and Pact mechanics, comes later.
- **Monk:** every reviewed mechanic kept. **Pagoda → Prayer Wheel** (Karma overflow relic; renamed **Wooden Fish** in the audit); **Tea Ceremony → Matchmaker** (Bonded, red thread of fate; with the placeholder Matchmaker guest, now a planned Thematic Synergy Pair).
- **Neutral:** **Pagoda** added as a flagship uncapped-upgrade rulebreaker. **Bao Shop, Treasure Hall and Lanterns** (v1 Lantern Stall) rescued for later (once v3 has 6+ enhancements). **Event Nights discarded for now.** The other reviewed Neutral cards are kept (Roasted Chestnuts has shipped; the rest are backlog rows, "Kept 2026-12-27"; the eight v1 enhancements were superseded by the 2027-01-02 set). Walk Backwards stays discarded.
- **Themes get reviewed later:** a theme pass across the heroes (Monk's themes especially, plus placeholder names such as Merchant Seal, and the Matchmaker pair's mechanics) and the Tamer rebalance are planned passes, not open questions.

### Audit decisions (2026-12-27)

A follow-up audit of the backlog against the [Core Design Principles](#core-design-principles). **Decided (Pern Jie):**
- **Principles:** added the four [Core Design Principles](#core-design-principles) (emergent synergies, single-axis scaling, Spell vs Stall vs Relic, multi-archetype heroes) and the [Thematic Synergy Pairs](#thematic-synergy-pairs) list.
- **Between Nights:** a single [Between-Night Hub](#between-night-hub-decided-direction) screen (the shared shop core plus one hero centerpiece station) replaces the bare Shop screen.
- **Cut:** the Dojo duel, a duplicate of the shipped Sumo Ring (`sumo_ring`), which stays the canonical Banish duel stall.
- **Renamed:** Roast Duck → **Oden** (name and theme locked), Wholesale → **Treasure Ship**, Private Room → **Private Show** (Hustler); Prayer Wheel → **Wooden Fish**, Offer → **Let Go**, Enlightened Monk → **Zen Master** (Monk); Star Well → **Stargazing** (Neutral); Kuroshin → **Patron** (guest).
- **Theme pass notes:** soften the weapon framing of Star Sword and Harpoon (names TBD); the Bamboo boss needn't stay bamboo-themed; Tour Group's category is TBD (a spell or other non-relic); Followers folds into Calm spreading or the invitation to stay.
- **Lunar New Year split:** the Tamer owns the zodiac and the Nian; the Hustler owns the festival celebrations (Red Envelopes, Lion Dance, Fireworks).
- **Matchmaker:** the shared guest / stall name is a planned Thematic Synergy Pair (red thread of fate), not a clash; the mechanic split is still to design.
- **Pagoda:** single-axis scaling, upgrades that carry across Nights, and re-proportioned roof stacking (see the Pagoda design note).
- **Bao Shop, Treasure Hall, Lanterns (v1 Lantern Stall):** exact mechanics recorded (eats enhancements; scales with relics on the board; grants lanterns, i.e. enhancements). The lantern name is earned on Lanterns.
- **Bosses:** Imperial Envoy and Snow Witch stay as build-check bosses, judged against the final planned pool; the Giant Octopus releases guests at its own current position.
- **Doc sync:** Keep / Port now lists Red Envelopes, Lion Dance, Tanuki Trick, Sign heralds and Pass It On; the Event Nights bullet no longer attributes the v1 event list to the design doc.

### Puzzle-column decisions (2026-12-27)

Pern Jie asked for a column in the main tables listing each confirmed item's puzzle (when it shines, when it is a trap) to track overlaps and spot synergies over time. It is the **Puzzle (Shines / Trap)** column in [content-catalog.md](content-catalog.md). **Decided (Pern Jie):**
- **Let players fall into traps and learn:** added as [Core Design Principle 5](#core-design-principles). Emergent synergies (Principle 1) and elegant single-axis text (Principle 2) stand.
- **Cut:** Rearrange. It was a legacy of v1, where stall placements stayed fixed across levels; v3 places stalls fresh each Night.
- **Fireworks** is a periodic AoE **relic**, not a stall, and isn't tied to Midnight. It combos with per-hit triggers such as Roasted Chestnuts. See the Principle 3 exception.
- **Hotpot:** the guest starts a new service automatically while it still has Coins and Food left; each round is a separate duration, not one combined duration.
- **Oden** (salvaged from Roast Duck / v1 Hot Dog Stand): high base Fulfillment (e.g. 3+) at a low base Fee, plus +1/2/3 extra Fee if the guest can pay it. Great on the last slot or for poor guests; a trap ahead of Coin-scalers. *Superseded by the locked stats below (Fulfillment 2/3/4, Fee 1).*
- **Tengu** is locked as **Boss 1** for the Act 1 vertical slice ([Slice 1 lock](#slice-1-lock-decided)).
- **Fulfillment-1-only guest:** named **Taster** (`taster`; Decided, Pern Jie 2026-12-27). "Picky Guest" is **rejected**; Gourmet, Scholar and Ascetic were ruled out because they already name other design-doc concepts ([call 14](#open-design-calls-living-checklist)).
- **Slice 1** is locked ([Slice 1 lock](#slice-1-lock-decided), tracked in [docs/slice-1-plan.md](slice-1-plan.md)).

### Rubric and card decisions (2026-12-27, follow-up)

**Decided (Pern Jie):**
- **Rarity & Puzzle Rubric:** added as [Core Design Principle 6](#core-design-principles). Commons are broad role-players, Rares sharper tradeoffs, Epics narrow build-arounds; the Puzzle column answers Shines, Skip / Trap and No duplicate job. Don't force a trap onto a card that doesn't have one.
- **Cut:** Lucky Mallet. It duplicated Beckoning Cat as a Coin-pump relic.
- **Oden stats locked:** Common · Stocked · Food · Fee 1 (never Free) · Fulfillment 2/3/4 · Stock 3 · Restock 3 · **Serve:** the guest spends up to 1/2/3 extra Coins if they can pay it. Smelly Tofu keeps the 3/4/5 raw-Fulfillment crown ([call 17](#open-design-calls-living-checklist), decided). *Revised 2026-12-28 (Pern Jie): Stock 1 · Restock 3 · Serve: Guest pays 1 extra Coin instead of Stock, if able; see the Hustler table.*
- **Roasted Chestnuts** stays on Joy: it combos with Fireworks in Slice 1, and with Toys and Prawn Fishing later. "Combos with Sushi" was a misspeak ([call 16](#open-design-calls-living-checklist), closed). Its stall type and stats were locked and built on 2026-12-31 (Pern Jie; see its [catalog row](content-catalog.md#common-12-shopable-5-each)).
- **Fortune Slips reworked** into an *omikuji* Good Fortune / Bad Fortune draw (50/75/100% Good: +2 Coins and +1 Fulfillment; otherwise Bad: 2 Bewitched), so it no longer shares Lion Dance's Coin-pump job.
- **Yakitori** added as a backlog proposal: a second stall-debuff aura (Smoky: +1 Restock turn / +1 Duration) beside Smelly Tofu, giving Blacksmith a real build-around role.
- **Magic Brush rework:** "+1 card play" is cut; it becomes "First Restock each turn: draw 1 card", ending its overlap with Weaver's Shuttle. Implemented 2026-12-28.
- **Parade Scroll vs Beast Call:** overlap resolved. The Scroll fixes a beast at placement (predictable, run-long, after Midnight); Beast Call rerolls every cast (immediate, tactical, 1 of 3).
- **Beast downsides:** Hanzaki spends 1 Encounter and applies 1 Wet when a guest's remaining needs exceed its Banish threshold; Baku also applies 1 Lost. Kappa is kept as-is (purely Pickles' downside, in no beast pool). Implemented 2026-12-28 ([call 7](#open-design-calls-living-checklist), decided).

### Keep / Port

The 2026-12-27 sweep's record. Every unbuilt item it kept or ported is a row in [content-backlog.md](content-backlog.md), with its source (`v1` / `v2` / `v3`) and its old port / adapt status; the list of them moved there on 2027-01-02. What stays here is the lineage of shipped content.

- **Shipped since the sweep** (lineage only): Beckoning Cat (v1), Red Envelope (new, 2026-12-28), Festival Drum (v3 Lion Dance, re-themed), the Noble (v1; replaced the Merchant guest), Portraits, Hotpot, Sushi, Oden (all v1; Oden salvaged from Roast Duck / v1 Hot Dog Stand), Fireworks (v1; a periodic AoE relic), Conch (v1), Roasted Chestnuts (v1), the Barker (the first Imp, v3; replaced 2027-01-02 by the Usher, the wait) and the 2027-01-02 enhancement set (superseding the eight v1 enhancements)
- **Already renamed or adapted into v3** (lineage only; nothing to do):
  - **Stalls:** Ghost Stories (v1 and v2 Ancient Theatre), Blacksmith (v1 Katana Workshop, v2 Blacksmith), Mooncakes, Pickles, Red Bean, Smelly Tofu (v1, v2), Spicy Skewers (v1 and v2 Rice Cake), Paper Boats (v1 and v2 Water Puppets), Zen Garden (v1 Yoga Space, v2 Onsen), Footbath (v1 Fish Spa), Pufferfish (v1 Fugu Stall), Unagi (v1 Grilled Eels), Silk Market (v1), Dango (v1 Moon Mochi; renamed from Mochi 2027-01-02), Candied Fruit (v1 Candied Fruits), Sumo Ring (v1 Dojo), Shadow Puppets (v1), Paper Offerings (v1 Altar), Parade Deck (v1 Monster House), Teahouse (v2 Rest Pavilion), Barley Tea and Stone Stacking (v2 starters)
  - **Relics and spells:** Parade Scroll (v1 Mystic Scroll), Gourd (v1 Red Gourd, v2 Gourd), Magic Brush (v1 and v2 Vine Basket; renamed 2027-01-02), Midnight Bell (v1 Hairclip), Parade Offering (v1 Four Souls Marble), Money Toad (replaced Lucky Frog, itself v1 Frog Statue, 2026-12-31), Beast Call (v2 Summon Monster), Blessing (v2 Fulfill Need), Delivery (v2 Restock Vendor)
  - **Beasts and guests:** all seven beasts (v1, v2), Tengu (v1 and v2 Daitengu), Monkey King (v1, v2), Samurai, Spider Lady, Ninja, Lantern Bearer, Cat and Cat Lady (v1 Cat Cafe, v2 Cat Owner), Dancer, Drunkard, Elder (Old Man), Tea Master (Seamstress), Peddler (Apothecary) (v2)
  - **Statuses:** Bewitched (v1 Charmed), Trance (v1 Pig Curse), Wet (v1), Spooked (v1, v2), Smelly (v1, v2), Refreshed (v2 Rested), High Hopes (v2 Testy)

### Discarded / Left Behind

**Superseded by v3 systems**
- v1 real-time play (seconds, walking speeds, pathfinding): replaced by v3's turns on one snake route.
- v1 free-form rooms, the Maze and portals: replaced by 1–3 terraced lanes.
- v1 guest deck as the player's deck (buying guests, drawing them through portals): replaced by a deck of stalls, relics and spells. It survives only as Monk Fate.
- v1 "Monster" keyword (beasts shuffled in, drawn after Midnight): this became v3's Parade, so it is shipped.
- v1 guest payments as player income, a tax rate and stall salaries: v1 had already switched them off, and the glossary says Coins never become Jade. v3 has no upkeep.
- v1 placed stalls that persist, sell and move between days: v3 stalls return to the deck every Night. Selling survives as Sell Back. Moving (Rearrange) was cut on 2026-12-27: v3 places every stall fresh each Night.
- v1 per-tier and per-day price creep, and contracts as their own shop slot: replaced by v3 rarity prices. Contracts became Hustler staff (reusable once-per-Night spells).
- v2 Reputation as the shop currency, with separate lives: v3 splits Jade (shop) from Reputation (health).
- v2 separate decoration row: v3 relics compete for stall slots. It survives only as the layout precedent for the Pure Land.
- v2 random bundles on every offer: Hustler-only Treasure Ship bundles instead (v2 Wholesale).
- v2 cumulative guest bag as the default: kept only as a Monk Fate option.
- v2 monsters spawned straight onto the board: replaced by the Parade.
- v2 "5 − unhappy" score screen: cosmetic.

**Old versions of shipped content.** The lineage list above is superseded by v3's numbers. Dropped quirks worth knowing:
- v1 Samurai (needs fulfilled 1 at a time; that idea survives as Uptight)
- v1 Candied Fruits (+1 Food per Food fulfilled)
- v1 Tanuki (steals all Coins)
- v1 Qilin (Growing Boredom)
- v1 Baku (debuffs become Joy)
- v1 Weaver (restores 1 Reputation; the name now belongs to Weaver's Shuttle)
- v1 Red Gourd (slower restock, +1 stock to neighbours)
- v1 Vine Basket (first restock instant; the card is Magic Brush since 2027-01-02)
- v2 Pickle Stand (identical tiers)

**Rejected mechanics**
- Stunned (v1, v2): Lost covers movement disruption, and v2's timing was buggy.
- v1 slows (Slowed, Lulled, Bombed, Rubik's Cube, Windchimes): speed tweaks read as noise in a turn game. Wet and Lost own routing. (Windchimes was reviewed again on 2027-01-02: see the [content backlog](content-backlog.md).)
- v2 Wet as slower service, pulsing Smelly, one-shot Tingling, flat Testy, Rowdy eviction: v3's versions are sharper (v2 sweep).
- v2 Fulfill Need's double randomness (random guest *and* random need): pick the guest; Kappa Favor keeps the pact.
- Event Nights (v1 Guest, Event and Boss days, and the design doc's one-line "Special events, which are fun"; the v1 event ideas were a choice between Nights of a free reroll or a discount, moving stalls, a beast, New Year, a Merchant, a photographer): **discarded for now** (Pern Jie 2026-12-27), alongside the Duplicate event below. Parts live on elsewhere: the New Year choice is a Tamer Rondel mechanic, the Merchant an unbuilt guest idea ([content backlog](content-backlog.md); the Merchant guest built on 2026-12-28 was replaced by the Noble), the Photographer a Neutral guest.
- v1 Duplicate event (double or halve your Jade; copy or remove a stall): an all-or-nothing gamble.
- v1 Dojo duel (2 guests enter; the one with fewer remaining needs is Banished): rescued in the review, then **cut as a duplicate** (2026-12-27). The shipped Sumo Ring (`sumo_ring`) has the same rule and stays the canonical Banish duel stall.
- v1 Reminiscing (Mushroom World: walk backwards): Lost covers it. (Mushroom World was reviewed again on 2027-01-02: see the [content backlog](content-backlog.md).)
- Rearrange (v1 paid to move vendors, and had a "Moving" event): **cut** (Pern Jie 2026-12-27). It came from a game where stall placements stayed fixed across levels; v3 places every stall fresh each Night, so moving one is useless.
- Lucky Mallet (v1 Magic Mallet; Hustler relic: guests within 1 slot gain +1 Coin each turn): **cut** (Pern Jie 2026-12-27). It duplicated Beckoning Cat as a Coin-pump relic (Core Design Principle 6: no duplicate job).
- v1 Seaweed Snack (Prepared Palate), Tipsy, Messy, Bento Service and the enhancement side-effects (Queasy, Unwinding): vague or no v3 hook. (Seaweed Snack, Sake Bar (Tipsy) and Bento Station were reviewed again on 2027-01-02: see the [content backlog](content-backlog.md).)
- v1 Scary Grove (spreading vines that spook): terrain spread doesn't fit fixed slots.
- v1 Baby Dragon (a starting penalty that resets nearby needs): the Heavenly maiden guest idea (backlog) covers need resets.

**Rejected for tone or content rules**
- v1 Jade Emperor boss and Jade Dragon: a worshipped deity on screen (content guidelines). The mechanics are kept as the Imperial Envoy.
- v1 Exile Gate (remove guests with no Coins) and Scroll Archive (take a guest's remaining Coins): they punish poor guests ("guests are honoured"). (Scroll Archive was reviewed again on 2027-01-02: see the [content backlog](content-backlog.md).)
- v1 Slot Machine framing: no gambling. The mechanic is kept as Ring Toss.
- v1 Corrupted Monk enemy: breaks the Monk framing.
- v1 Pig Curse ("becomes a pig"): it mocks a guest. Its rule shipped as Trance.
- v1 names Torii Gate, Eight Mirror, Grass Sword and Comma Jewel: Shinto and imperial-regalia sacred objects. The mechanics are kept under plain names.
- v1 Cockatrice and Weretiger: Western creatures. Weretiger's rule is parked in the backlog as the Hopper.
- v1 off-theme names (Escape Room, Nap Pods, Hot Dog Stand, Art Gallery, Lounge, Wine Bar, Bubble Tea Mascot, Billboard): their mechanics are kept in the [backlog](content-backlog.md) under new names, or dropped.

**Dead code and scaffolding**
- v1 hero assets: names and one-line jokes only.
- v1 tutorial and test units and groups.
- v1 effects that were never wired (Completeness, Yearning, No Salary; guest fusion is noted under Monk Followers).
- v2 bugs (the Kappa never satisfied, Akashita's dead restock, the Gourd data bug, the Drunkard's dead hook, unreachable bosses, the deck persisting between runs): v3's versions work.
- v2 unused art names (Rabbit Amulet, Bull Demon, Courier Girl and others): concept seeds only, already noted.

**Rescued in the 2026-12-27 review** (moved back into the backlogs, no longer discarded)
- v1 Dojo's duel (2 guests enter; the one with fewer needs is Banished) → Tamer Banish, as the Dojo duel. **Later cut (2026-12-27)** as a duplicate of the shipped Sumo Ring (`sumo_ring`), which has the same rule (see Rejected mechanics).
- v1 Bao Shop, Treasure Hall and Lantern Stall (now Lanterns) (eats enhancements to scale; scales with the number of relics on the board; grants lanterns, i.e. enhancements, to other stalls) → the backlog, for later: Bao Shop and Lanterns in the Hustler's (once v3 has 6+ enhancements), Treasure Hall in the Neutral one (2027-01-01).

### Open questions

These merge the still-relevant v2-sweep questions with new ones from v1. Already-locked items are dropped; items settled in the 2026-12-27 review are marked **Decided** in place so their numbering stays stable.

1. **Staging, not cuts.** Should the Hustler ship with the suggested starter kit (Jade, Coins, staff), with festival games and Feng Shui as its second pool? Same question for the Tamer and Monk kits.
2. **Interest.** Use the passive "+1 per 5 Jade, max +2", or a relic? Bundles: relic or passive? (v1 coded interest and switched it off; there's no record why.)
3. **Coins → Jade.** Keep "never convert" strictly (Jade only from triggers), or make a deliberate Hustler exception? v1 tried "guest payments are income" and disabled it.
4. **Staff timing. Decided (Pern Jie 2026-12-27):** staff cards (now **Imps**, 2027-01-01) are reusable once-per-Night cards that stay in the deck across Nights; they are not Cameo cards (Cameo stays an optional later keyword for temporary event cards). Done: the glossary entry is **Imp**.
5. **Pacts.** Does every Tamer spell carry a creditor, or only a named sub-family? (Settled in the Tamer rebalance pass, item 17.)
6. **Rondel length.** A 12-sign cycle with the Nian at the end (reachable only with mostly 3-step advances, unless pacts push), or a shorter Act 1 cycle? (Settled in the Tamer rebalance pass, item 17.)
7. **Nian.** v1's arc (a threat you satisfy, which then blesses every Night as Happy Nian) is **kept** (Decided 2026-12-27). Still open: can the Hustler's Fireworks calm it, making Fireworks a cross-hero card?
8. **Non-guest entities.** Confirm they are non-core: they don't delay Midnight, don't count in Arriving and cost no Reputation.
9. **Meditate.** A third need type (with glossary, icon and UI cost), or a Monk status layered on core needs?
10. **Reduction.** Confirm that reducing a need never fires "Need fulfilled:", which makes the Monk the Monkey King counter.
11. **Buff stacking and transfer.** Copy (explosive) or move (bounded)? Which Monk buffs stack, and does a stack mean strength or duration?
12. **The Monk's card outlet.** A hero action ("Let Go") or Let Go cards? And should every hero get one active **hero power**, as v1 intended with its starting contracts?
13. **Fate depth.** Reorder Arriving only, or a run-long Monk guest bag (v1's guest deck)?
14. **Pure Land in Acts 2–3.** Cap it at one row, or let it replace the back lane? Is **Lotus Lane** the display name?
15. **Smaller calls.** Charms: Tamer or Neutral? **Settled (Pern Jie 2027-01-02): Tamer** (see its [backlog row](content-backlog.md#confirmed-for-later)). Should Zen Garden move toward v2's Onsen (a Fulfillment-0 floor with a big debuff bonus)? **Decided (Pern Jie 2026-12-27):** Event Nights are discarded for now (see Discarded / Left Behind); all four v1 bosses are kept (Snow Witch, Giant Octopus, Bamboo, Imperial Envoy), and their names may be revisited (e.g. Bamboo).
16. **Design doc follow-ups (outside this doc).** The build-status "Rice cake → Dango" row (in v1 and v2, Rice Cake was the Tingling stall, so it's Spicy Skewers), the Monk Frog "cults/poverty" row, and the hero tables that still list Angry Bull first.
17. **Planned later passes (Decided, Pern Jie 2026-12-27; scheduled work, not open questions).** A **Tamer rebalance pass** that also fixes the exact Zodiac Rondel and Pact mechanics (items 5 and 6); a **Monk theme consolidation and rebalance pass**; and a **theme review** across the heroes, covering placeholder names (Merchant Seal, Bao Shop, Treasure Hall), softer names for Star Sword and Harpoon, the Bamboo boss's theme, Tour Group's category, and the split of mechanics in the Matchmaker guest + stall [Thematic Synergy Pair](#thematic-synergy-pairs).

---

## Naming convention

This follows `docs/design-doc.md:61` strictly.

1. **Use the real word only when it is widely recognizable and pronounceable:** takoyaki, sumo, satay, dango, kappa, qilin, sake, zazen, tanuki, tengu, baku.
2. **Use plain English when the real word is obscure,** and keep the real word in the flavour text. So: no *misemono*, *noren*, *jorōgumo*, *takigyō*, *hyōshigi* or *mori-shio* as display names. Example: "Candied Fruit" (*tanghulu*, candied hawthorn on a stick).
3. **Drop filler words:** Spirit, Magic, Mystical, Ancient.
4. **Creatures keep their own names** (Kappa, Qilin, Nine-Tailed Fox, Hanzaki, Akashita).
5. **Keep titles to 1-2 words** and name the thing itself, not the structure it's sold from. See the [Naming Standard](#naming-standard) (this replaces the old "noun plus a plain stall word" rule).
6. Never use a silly or flattening stand-in ("fried balls", "wrestling").
7. Display names live in `locales/en.csv` (`keys,en`, keyed by each definition's `display_name_key`, registered in `project.godot`). Hyphens and casing are set there ("Nine-Tailed Fox", "Weaver's Shuttle"). An entity with no row falls back to its prettified id, so add a row whenever the id doesn't read as the name. When renaming an entity, update its id, filename, localization keys, references, and docs all at once so internal ids match display names.

---

## Naming Standard

**Decided (Pern Jie, 2026-12-27).** Every stall, relic, spell, guest and status follows these rules:

- **1-2 everyday English words**, sayable aloud at a night market (a widely known real word is fine, per the convention above).
- **Stalls name the food or activity directly:** Mooncakes, Smelly Tofu, Footbath, Ghost Stories. Drop **Stand, Stall, Tent, Platform, Stage, Booth**. Keep a place word only when it's part of the everyday phrase: **Teahouse**, **Sumo Ring**, **Zen Garden**.
- **No stiff or archaic phrasing:** Drunkard (not Sake Reveller), Elder (not Village Elder), Delivery (not Porter's Delivery), Midnight Bell (not Ox-Hour Bell).
- **Basic guests telegraph their need.** The two basic starter guests are a complementary pair: **Hungry Traveler** (Food) and **Playful Child** (Joy). A basic guest's name keeps a clear need cue (a word, or a prop cue), never a generic word like "Child" alone.

`test/integration/test_display_names.gd` enforces the stall rule (1-2 words, no structure word) for every stall.

**Still outside the standard (not renamed; flagged for a later call):** Weaver's Shuttle, Parade Offering, Roof Raising, Tea Master, Lantern Bearer, Cat Lady, Spider Lady, Nine-Tailed Fox, Monkey King, Stone Stacking, Paper Boats, Shadow Puppets. All are already 2 words (or a hyphenated creature name) with no structure suffix; they're listed because they read as phrases or titles rather than plain nouns. Creature names (Nine-Tailed Fox, Monkey King) are covered by rule 4 and are likely fine as they are.

---

## Category rules

### Stalls
**An activity a guest enters for, or buys something at** (`docs/design-doc.md:117`).
- **Stocked Stalls** sell food, drink or a take-away item.
- **Service Stalls** offer something to watch, play, rest, make, pray or bathe at.
- Static names (shrine, altar, hall, statue) read as relics. Name the activity instead (see [renames](#rename-proposals)).

### Relics
**Static objects that must feel mystical, legendary or unique**, not mundane everyday props.
- Yes: legendary artifacts, mirrors, bells, shuttles, seals, guardian statues, enchanted gourds, scrolls.
- No: plain curtains, ordinary baskets of nothing, shop signage.
- Relics take a placement slot for the whole run (`game_session.gd:249-252,363-371`), so a relic must be worth a permanent slot.
- Relics don't tier or merge, so a relic's numbers are fixed (no "+1/2/3 by tier"). Fireworks, the periodic AoE relic, follows this too ([Core Design Principle 3](#core-design-principles)).
- **Relics are unique** (Pern Jie 2026-12-30, like Slay the Spire): the player owns at most one of each, and no offer shows a relic the run already owns (deck, hand or placed). So a relic is never designed around stacking copies; a relic that wants "more" gets its own number (Conch's `range_bonus`).
- Current relics checked against this rule:
  - **Loom** was a craft *activity*, not a legendary object → renamed **Weaver's Shuttle** (`weavers_shuttle`, applied 2026-12-27)
  - **Vine Basket** was borderline mundane (an ordinary basket) → renamed **Magic Brush** (`magic_brush`, 2027-01-02, designer-approved): the magic brush of the folk tale of Ma Liang, whose paintings come to life. The mechanic is unchanged (the first Restock each turn draws 1 card)
  - Gourd (a magic gourd from folk-epic), Midnight Bell and Parade Scroll (`parade_scroll`) fit
  - Money Toad fits: the **Jin Chan** (金蟾), the three-legged money toad of Chinese folklore, a lucky statue that sits by a shop's till with a coin in its mouth to bring in wealth. It replaced Lucky Frog (2026-12-31, Pern Jie), whose upgrade trigger had no thematic link; the toad's job (topping up a guest 1 Coin short of a Fee) is the till-side charm made literal
  - Moonlit Offering fit, but its name clashed with the Moonlit status → renamed **Parade Offering** (`parade_offering`, applied 2026-12-27)

### Units

| Kind | Rule | Template | Current members |
|---|---|---|---|
| **Spirit Guests** | Mostly **human roles** on the shared spirit template (`docs/art-direction.md:174`). Basic Food-only or Joy-only guests must **telegraph their need through name and prop** | Basic Spirit Guest | 13 core guests |
| **Pets** | **Cozy companions** (cats, dogs) on a small companion template, separate from human spirits and from beasts. Non-core, so it costs nothing if one leaves wanting. Tiny needs, a cute boon | Small companion template (new) | Cat (summoned by Cat Lady). **Cat Lady + Cat pairing: keep** (Pern Jie likes it; no strong reason to change. The hero animals are placeholders, so a pet cat no longer collides with a hero) |
| **Mythical Beasts** | Mythical **creatures**. Every beast carries a **boon + downside** tradeoff. They walk against the flow in the Parade | Not the guest template (`docs/art-direction.md:257`) | Akashita, Baku, Hanzaki, Kappa, Nine-Tailed Fox, Qilin, Tanuki. Until 2026-12-28, Kappa, Baku and Hanzaki broke the boon+downside rule (catalog audit). **Decided 2026-12-27:** Hanzaki and Baku get downsides (in data 2026-12-28); Kappa is the exception, kept as Pickles' downside with no boon of its own |
| **Bosses** | In between: **legendary folk-epic figures or yokai lords**. Beloved folk-epic figures like the Monkey King are fine. **Solemn, actively worshipped pantheon deities stay offscreen** | Tinted, larger Basic Spirit today (`docs/art-direction.md:554`) | Tengu (**Boss 1** of the Act 1 vertical slice, locked 2026-12-27), Monkey King |

#### Basic guests: names and props that telegraph the need (names applied 2026-12-27; props Proposed)

"Festival Child" or "Child" alone isn't enough; the name or the prop must hint Food or Joy. Hungry Traveler and Playful Child are the complementary Food/Joy starter pair. **The names below are applied** (display names in `locales/en.csv`; ids unchanged). The props are still proposals, except where a built prop is noted.

| Original | Needs | Name today | Prop that hints the need |
|---|---|---|---|
| Hungry Ghost | F3 | **Hungry Traveler** (was Hungry Ghost: too scary, and no pair with the Joy guest; "Hungry" says Food) | **Built:** a bowl of plain white rice held out and chopsticks raised (`prop_rice_bowl`, `prop_chopsticks`): he has only plain rice and wants something to go with it |
| Playful Spirit | J3 | **Playful Child** (was Pinwheel Child; "Playful" says Joy and pairs with Hungry Traveler) | **Built:** a big four-colour paper pinwheel raised in one paw (`prop_pinwheel`) |
| Wandering Shade | F3 J3 (F2 J2 until 2027-01-01) | **Pilgrim** ("Shade" is a Western underworld term) | **Built:** a deep, peaked straw pilgrim's hat (`prop_sugegasa`) and a tall staff with a swaying brass bell (`prop_pilgrim_staff`). The rice-ball bundle and paper fan were set aside as too busy |
| Old Man | F1 J4 | **Elder** (was Village Elder) | **Built:** bushy white brows, a drooping moustache and a narrow sage's beard (`prop_elder_beard`), and a bent walking stick (`prop_walking_stick`); a go board and teacup stay ideas |
| Drunkard | J4 | **Drunkard** (was Sake Reveller: too stiff) | **Built:** the lacquered *hyōtan* gourd (`prop_medicine_gourd`, moved from the Apothecary 2026-12-27), a sake flask. A sake cup and festival headband stay ideas |
| Apothecary | F4 | **Peddler**: he restocks stalls, which isn't an apothecary's job | **Built:** a tall woven back basket piled above his head with a cloth bundle, daikon radishes and a straw mat (`prop_peddler_basket`) |

#### Monkey King: honest assessment (Proposed: keep)

- **Who he is:** Sun Wukong is the folk-epic hero of *Journey to the West*. He is a trickster whose 72 transformations and hair-clones are canonical, so the clone ability is exactly on theme.
- **How games treat him:** he is one of the most adapted figures in games and media, as a playable or boss character. Examples: *Black Myth: Wukong* (2024), *League of Legends*, *Smite*, *Warframe*, *Lego Monkie Kid*, and the inspiration for *Dragon Ball*.
- **Worship:** some temples revere him as Qitian Dasheng (the "Great Sage Equal to Heaven"), notably in Taiwan, Fujian, Singapore and Malaysia. Even there he is a folk-epic figure with a trickster personality, not a solemn pantheon deity like Guanyin or the Jade Emperor.
- **Verdict: low risk. Keep him as a boss,** with these guardrails:
  - Play him true to the novel: proud, mischievous, a hungry and fun-loving guest.
  - Never humiliate or mock him; he leaves satisfied (Ascend), not defeated.
  - Keep the novel's Buddhist figures (Tathāgata, Guanyin, Tang Sanzang as a holy figure) offscreen.
  - Don't put temple iconography on his model.

---

## Mechanical subthemes & reserved motifs

One image family per mechanic. Don't spend a family on an unrelated mechanic.

| Family | Mechanic | Current carriers | Rule / note |
|---|---|---|---|
| **Night Parade** (Tamer) | Beasts, beast payoffs | Beast Call, Parade Scroll, Parade Offering, Parade Deck, Spirit Medium, Pickles (Kappa) | Every beast has a boon + downside |
| **Moon / Midnight** (Tamer) | Midnight timing and payoffs | Mooncakes, Moon Terrace, Dango (*tsukimi dango*, the moon-viewing offering), Silk Market, Teahouse (closes), Midnight Bell; Red Bean pulls Midnight earlier | Reserve "Moon/Moonlit" for Midnight effects (Moonlit Offering broke this; renamed Parade Offering 2026-12-27) |
| **Sent on its way** (Tamer) | Banish | Sumo Ring, Pufferfish, Hanzaki, Paper Offerings (payoff); Samurai (immune) | Tone: a playful *poof*, never harm (glossary) |
| **Harvest & porters** (Hustler / Neutral) | Restock | Gourd, Delivery (Neutral); Magic Brush, Unagi (Hustler); Peddler (enemy) | Restock left the Tamer pillars (2026-12-27). Beast-linked restock stays Tamer: Pickles (Kappa), Akashita, Paper Offerings (Banish payoff) |
| **Strong flavours** (Tamer tradeoffs) | Big Fulfillment plus a debuff | Smelly Tofu (Smelly), Spicy Skewers (Numb), Ghost Stories (Spooked) | Planned: Yakitori ([backlog](content-backlog.md#yakitori-and-smoky), 2026-12-27) |
| **Steel / Forge** | Status-blocking | Blacksmith (stall), Samurai (guest) | See below. "Forge" is reserved here, so the upgrade spell was renamed Roof Raising (`roof_raising`, applied 2026-12-27) |
| **Water, where intuitive** | Wet | Paper Boats, Akashita | Not forced. See below. Hanzaki (giant salamander) applies 1 Wet on a failed Banish (in data 2026-12-28) |
| **Bath, steam, herbal** | Cleanse | Footbath, Baku (the dream-eater) | Not incense (reserved) |
| **Incense** | *(reserved)* | none | Reserved for its own future spirit/Monk theme |
| **Spider & silk** | Midnight need-switch | Spider Lady, Silk Market (and Tengu's swaps) | See below; also a [Thematic Synergy Pair](#thematic-synergy-pairs) |
| **Fox fire & dance** | Bewitched | Nine-Tailed Fox, Dancer, Red Bean | Red Bean framing: the sweet aroma lures the next guest in early |
| **Trickster** | Lost | Tanuki | Baku's drowsy 1 Lost (in data 2026-12-28) |
| **Ghost stories** | Spooked | Ghost Stories | |
| **Fortune** (Hustler) | Coins, Jade, chance | Qilin (Coins); Money Toad (Neutral relic: the Jin Chan tops up a guest 1 Coin short of a Fee, shipped 2026-12-31); `grant_tokens` (unused) | Needs content: see the Hustler rows in the [content backlog](content-backlog.md) |
| **Spectacle** (Hustler) | Joy AoE | Cat (enemy-side pet) | Player content: Festival Drum (AoE Coins on Serve, shipped 2026-12-28), Fireworks (every 3 turns, 1 Joy to every guest within 1 tile, shipped 2026-12-30) and Conch (areas and auras reach 1 tile further, shipped 2026-12-30). Every Spectacle area is the shared grid radius around the card's own slot and crosses lanes (Pern Jie 2026-12-30). **Conch is Neutral** (Pern Jie 2026-12-30), so the family's amplifier also feeds the Tamer's auras (Moon Terrace's Moonlit, Smelly Tofu's Smelly) and widens the guests' areas (Cat, Dancer); more AoE synergies are planned later |
| **Stillness** (Monk) | Free service, reduce needs, calm | Stone Stacking, Blessing, Candied Fruit; Free stalls | |
| **Processions & heralds** | Summon | Cat Lady, Lantern Bearer, Monkey King clones | Lantern is the setting and the UI; avoid more lantern-named cards (exception: the backlog Lanterns, whose lanterns *are* the enhancements) |
| **Market opening** | Bonus plays | Weaver's Shuttle (was Loom). Magic Brush left this family when its card-draw rework shipped (2026-12-28) | |
| **Carpentry, roof-raising** | Upgrade / Merge | Roof Raising | Upgrades visibly add roof tiers |

**Reserved and banned words**
- "Spirit": never in card names (**Agreed**). Every guest is a spirit, so the word tells the player nothing. Applied 2026-12-27: Playful Spirit, Spirit Hall, Spirit Attuned and Spirit Touch now display as Playful Child, Spirit Medium, Trance and Blessing (their ids keep the word).
- "Magic", "Mystical", "Ancient": banned as filler.
- "Moon" / "Moonlit": Midnight effects only.
- "Incense": the future Monk/spirit theme only.
- "Forge" / "Steel": status-blocking only.
- Shrine, altar, hall, statue: object words. On a stall, name the activity instead.

### Thematic Synergy Pairs

Small, **emergent** guest + stall pairs that share a theme and interlock through general rules, so they are a delight when players figure them out:
- **Spider Lady + Silk Market** (shipped): both want Joy before Midnight and switch to Food after Midnight.
- **Matchmaker guest + Matchmaker (red-thread) stall** (planned): a guest + stall pair built around the red thread of fate (see the [Matchmaker row and design note](content-backlog.md#matchmaker) and [Spider / Silk](#spider--silk-decided)). The exact split of mechanics between guest and stall is still to design.
- **The Taster + a rapid 1-Fulfillment stall** (Slice 1; the Taster is built, 2026-12-28, and Sushi 2026-12-29): the **Taster** (`taster`), a guest that only enters stalls with Fulfillment 1, paired with a Fulfillment-1 stall that serves many hits: **Sushi** (`sushi`, Fulfillment 1, 3/4/5 pieces a visit, each a separate hit; the Taster's F2 is filled by two pieces). The name is **Decided: Taster** (call 14): "Picky Guest" was rejected, and Gourmet, Scholar and Ascetic already name other guest ideas (backlog rows). Emergent edges with shipped cards: Smelly Tofu drops a Fulfillment-2 neighbour to 1 and opens it to this guest; Moonlit and Mooncakes at Midnight lift Fulfillment 1 to 2 and shut it out.

Keep these emergent: each half works on its own through a general rule. **Never write forced status-check bonuses** (e.g. "bonus Fulfillment to Lost guests"). See [Core Design Principles](#core-design-principles).

### Status-blocking (Steel / Forge) (Decided)

Blocking **all** statuses, buffs included, is an **intentional double-edged puzzle, not a bug**.
- Samurai ignores Refreshed and Trance as well as debuffs.
- Blacksmith refuses Moonlit as well as Smelly.
- Blacksmith's immunity is interesting because many harmful stall statuses will come from the beast tradeoff archetype. Because it also ignores buffs, it isn't always the right pick.
- **Card text must say so plainly:** "Ignores all statuses, good and bad."
- **Today's gap (verified):** the only harmful stall status in shipped data is Smelly (Closed only ever hits the Teahouse itself). Until more exist, Blacksmith is near-dominated by Stone Stacking at T1 (catalog audit D1).
- **Planned (backlog proposal, locked 2026-12-27; not in data):** **Yakitori**, a second stall-debuff aura alongside Smelly Tofu, so Blacksmith has a real build-around role. Its rule is in its [backlog row](content-backlog.md#yakitori-and-smoky).

### Water vs Seafood (Decided)

- Don't force street seafood (Unagi, Pufferfish) into a "water" motif. They are street food, and their mechanics (escalating restock, Banish) stay.
- Don't force Wet onto minor monsters. **Kappa applying Wet is too big a downside for a minor monster** (it has 1 Encounter and comes free from Pickles), or Wet would need a nerf. Kappa keeps coin theft.
- Group water effects only where intuitive: Paper Boats (lantern boats) and Akashita (rain-cloud yokai) both apply Wet.

### Incense (Decided)

Incense is reserved for its own future spirit/Monk theme. Cleanse uses cozy bath, steam and herbal motifs instead: Footbath, Steam Bath.

### Pufferfish poison joke (Decided: keep)

It stays a playful fugu thrill-eating gag, especially charming for ghosts (a flavour idea: "already a ghost, still nervous").

*Honest view:* it works. Fugu dares are a well-known, light-hearted food culture, and the Banish is a *poof*, not a death. Two guardrails keep it inside "guests are honoured":
- Show the reaction (lips tingle, the spirit bolts), not illness.
- Keep the word "poison" out of card text. The glossary's Banish row says "poisoned pufferfish", which is fine as internal shorthand.

### Spider / Silk (Decided)

Spider Lady and Silk Market are a **coherent Midnight need-switch subtheme**: Joy before Midnight, Food after. **"Jorōgumo" is not a display name** because it is obscure. It is fine in flavour text ("a beauty by day, the spider who feeds at night").
- Keep other thread imagery off unrelated mechanics. The Seamstress's "exactly 2" is not a switch, so she was renamed **Tea Master** (`tea_master`, applied 2026-12-27) and no longer carries the thread spool.
- The spool now belongs to the **Matchmaker** (`matchmaker`), a placeholder guest with no skills that is in no level, run, discover pool or the Parade. Its red thread is the red thread of fate, not silk; when it gets a mechanic, check it against this rule (Open call 13).
- **Matchmaker pair (2026-12-27):** the Monk's Tea Ceremony was re-themed to a **Matchmaker** stall (Bonded, the same red thread of fate). The shared name and motif with the placeholder guest are deliberate: a planned [Thematic Synergy Pair](#thematic-synergy-pairs), not an accidental clash. The exact split of mechanics between guest and stall is still to design.
- The Loom relic was renamed **Weaver's Shuttle** for the category rule (applied 2026-12-27).

### Moon Shrine: does the puzzle still hold? (Open, with recommendation)

**Pern Jie's intent:** hide a powerful post-Midnight effect behind a weak body, boosting Midnight strategies (like an earlier Midnight). It was designed before relics could occupy stall slots, when adjacency was the positioning puzzle.

**What the code does now (verified):**
- Relics are placed on **the same placement slots** (`game_session.gd:249-252`) and stay there **for the whole run** (`:363-371`).
- Relics *can* carry auras (`docs/aura-system.md:183`), so a relic aura would still be positional.
- Stalls go back to the deck every night and are re-placed.
- Midnight, by default, comes only when the last core guest leaves the queue (`turn_system.gd:301,1087-1090`), so the payoff window is the night's tail.

**Assessment:**
1. **The puzzle still holds, and is arguably sharper.** Every slot now competes with relics, so a weak-bodied stall is a real cost, which is the point. As a stall it at least pays rent: Free Joy, Fulfillment 1, cap 1.
2. **Staying a stall is what keeps it interesting:**
   - **Tier scaling** (+1 / +2 / +3 Moonlit by tier) is the Midnight scaling lever; a relic can't tier.
   - **Re-placement every night** means its sandwich position adapts to each night's street; a relic's position is fixed for the run.
   - It costs a card play every night, which is the "weak card in hand" tension the design wants.
3. **The real weakness isn't the category, it's the window.** With Midnight at the tail by default, the aura works for only a few turns unless the player has the Midnight Bell or Red Bean. That is good synergy, but it is also a 2%-per-pick epic that does almost nothing alone.

**Recommendation:** keep it a **stall**.
- Rename it to an activity: **Moon Terrace** (`moon_terrace`; moon viewing is *tsukimi*, kept in flavour). **Applied 2026-12-27.**
- Fix the text to state +1 / +2 / +3.
- Optionally let the body grow a little by tier (e.g. cap 1 / 2 / 2) so T2/T3 feel worth it before Midnight.
- Don't make it a relic.

### Qilin and Gilded Burden (Resolved 2026-12-27: option A, High Hopes)

Every mythical beast has a boon + downside. Pern Jie likes the Coin-giving boon.

**What Gilded Burden does (verified):**
- It is a passive debuff (tags `debuff`, max 99; the unused `curse` tag was removed 2026-12-27). The Qilin adds 1 stack per Encounter, on top of +3 Coins (×2 on Spirit Attuned guests).
- **If that guest drifts back, the player loses 1 Reputation per stack, on top of the normal −1** (`high_hopes_extra_penalty`, trigger `on_descended`).
- No effect on Ascend or Banish.
- Cleansable (Fish Spa, Baku); Samurai blocks it.
- The Qilin's card text names High Hopes and its Reputation penalty (fixed 2026-12-27).

**Options:**

| Option | What changes | Pros | Cons |
|---|---|---|---|
| **A. Reframe** (keep the mechanic) | Rename the status to a non-curse, plain-English name: **High Hopes** ("The qilin's omen raised their hopes: if they leave wanting, −1 more Reputation"). Drop the `curse` tag; keep it a debuff so cleanse still works | Qilin stays purely auspicious; the downside becomes *your* failure to live up to the omen. Keeps the Coin boon, the cleanse/Samurai interplay and the "Coins now, but you must finish them" puzzle. Data-only change | The penalty can still stack hard (3 Encounters, or 5 with Moonlit Offering) |
| B. Change the downside | e.g. "Encounter: +3 Coins and +1 Food need" (a feast to celebrate the omen) | Lighter and more readable; no Reputation spike | Loses the clean "pay it forward" risk; Food-heavy nights get harder in a less legible way |
| C. Swap the beast | Move Coin + curse to a greedy creature (e.g. Pixiu); design a new Qilin | Folklore-perfect | Costs a new beast and art, and loses the Qilin Coin boon Pern Jie likes |

**Recommendation: A (High Hopes).** It fixes the tone with no balance change. Revisit B only if sims show Reputation spikes from stacked Qilin Encounters.

**Resolved 2026-12-27 (option A):** `high_hopes` displays as **High Hopes**, the drifted-back penalty skill text says High Hopes, the `curse` tag is removed from `data/status_effects/high_hopes.json`, and the Qilin's card text names High Hopes and its Reputation penalty ("Apply 1 High Hopes (-1 Reputation per stack if drifted back)").

---

## Rename proposals

Only names that follow the [naming convention](#naming-convention) and the [Naming Standard](#naming-standard). The earlier sweep's obscure picks are replaced below. Every table shows the **name today**; where the Naming Standard pass later shortened a name, the intermediate name is noted.

### Agreed (Pern Jie didn't object): applied 2026-12-27

Every row below is live as a display name in `locales/en.csv`. Ids and filenames are unchanged.

| Original | Now | Why |
|---|---|---|
| Dojo | **Sumo Ring** | The crowd waits for a bout (Crowd), and the loser is pushed out (Banish) |
| Rest House | **Teahouse** | Flat name; closes at Midnight |
| Candy Nuts Stand | **Candied Fruit** (was Candied Hawthorn Stand) | Plain English; *tanghulu* (candied hawthorn) in flavour |
| Warm Water | **Barley Tea** (was Barley Tea Stand) | Design doc stall review |
| Magic Mochi Stand | **Dango** (was Mochi Stand, then Mochi) | Drop "Magic" (ties to Midnight). Renamed Dango on 2027-01-02 (see [below](#designer-approved-renames-applied-2027-01-02)) |
| Ancient Theatre | **Ghost Stories** (was Ghost Story Stage) | Drop "Ancient"; Spooked = ghost stories (*kaidan* in flavour) |
| Mystical Scroll | **Parade Scroll** (was Night Parade Scroll) | Drop "Mystical"; it adds a beast to the Parade |
| Fish Spa | **Footbath** (was Herbal Footbath) | Modern spa; cleanse via bath, steam and herbs (incense reserved) |
| Yoga Mats | **Zen Garden** (was Zazen Garden) | Modern gym; "Zen Garden" is the everyday phrase (*zazen* in flavour; Monk-leaning) |
| Playful Spirit, Spirit Hall, Spirit Attuned, Spirit Touch | drop "Spirit" (exact names below) | Agreed rule |
| Charmed | **Bewitched** | Locked in the glossary |
| "Moonlit 1/2/3", "Nine Tailed Fox", "Ox Hour Bell" | **Moonlit**, **Nine-Tailed Fox**, **Midnight Bell** (was Ox-Hour Bell) | Display fixes via `locales/`; the bell then took the plain game term |

### Proposed: applied 2026-12-27

Applied with the first choice of every row (the alternatives were not used), then shortened where noted by the Naming Standard pass. All are live as display names in `locales/en.csv`; ids and filenames were renamed to match on 2026-12-27 (see the changelog). "Original" is the old display name.

| Original | Now | Replaces sweep name | Why |
|---|---|---|---|
| **Loom** (relic) | **Weaver's Shuttle** (the celestial weaver's shuttle; Qixi legend in flavour). Alt: **Dawn Drum** | Opening Noren (obscure, and a mundane curtain) | Relics must be mystical objects; a shuttle starts the weave on turn 1 |
| **Beast Shrine** | **Parade Deck** (was Parade Viewing Stand) | Misemono Tent (obscure) | Guests watch the Night Parade, and its Fulfillment counts beasts in the Parade |
| **Whispering Altar** | **Paper Offerings** (was Paper Offering Stall; joss paper in flavour) | Joss Paper Stall ("joss" is regional) | It sells something (Stocked, Any need); offerings burned as a spirit is sent on its way tie Banish to Restock |
| **Spirit Hall** | **Spirit Medium** (was Medium's Tent); status Spirit Attuned → **Trance** | Kagura Stage (obscure) | A trance makes the "can't enter stalls, beasts' gifts ×2" rule legible |
| **Moon Shrine** | **Moon Terrace** (was Moon Viewing Platform; *tsukimi* in flavour) | Moon Rabbit Statue relic (rejected: stays a stall) | Name the activity |
| Silk Market | **Silk Market** (kept; was briefly Silk Weaving Tent) | Jorōgumo's Weaving Tent (obscure) | "Silk Market" is the everyday phrase; ties to Spider Lady |
| Moonlit Offering | **Parade Offering** | Night Parade Banner (a banner is mundane) | It doesn't apply Moonlit |
| Forge Ahead | **Roof Raising** | Ridgepole Raising (obscure) | "Forge" is reserved for blocking; upgrades add roof tiers |
| Instant Restock | **Delivery** (was Porter's Delivery) | (same) | "Instant Restock" was a mechanical name |
| Spirit Touch | **Blessing** | Blessing Slip (*ofuda*) | Drop "Spirit"; Monk-leaning |
| Playful Spirit | **Playful Child** (was Pinwheel Child) | Festival Child (doesn't hint Joy) | Telegraph Joy; pairs with Hungry Traveler |
| Wandering Shade | **Pilgrim** | (same) | "Shade" is Western |
| Old Man / Drunkard / Apothecary | **Elder** (was Village Elder) / **Drunkard** (was Sake Reveller) / **Peddler** | (same) | See basic-guest table |
| Seamstress | **Tea Master** (wants it *exactly* right) | Calligrapher (also fine) | Keeps thread imagery on the spider/silk family |
| Gilded Burden | **High Hopes** | Pixiu/Taotie swap | See Qilin |

### Naming Standard pass: applied 2026-12-27

Every display name this pass changed (rows in `locales/en.csv`; the ids below are the current ones, renamed to match on 2026-12-27). "Before" is the name shown just before the pass.

| Id | Before | Now |
|---|---|---|
| `mooncakes` | Mooncake Stand | **Mooncakes** |
| `pickles` | Pickle Stand | **Pickles** |
| `red_bean` | Red Bean Stand | **Red Bean** |
| `smelly_tofu` | Smelly Tofu Stand | **Smelly Tofu** |
| `spicy_skewers` | Spicy Skewer Stand | **Spicy Skewers** |
| `dango` | Mochi Stand | **Dango** (was Mochi until 2027-01-02) |
| `pufferfish` | Pufferfish Stand | **Pufferfish** |
| `unagi` | Unagi Stand | **Unagi** |
| `barley_tea` | Barley Tea Stand | **Barley Tea** |
| `candied_fruit` | Candied Hawthorn Stand | **Candied Fruit** |
| `footbath` | Herbal Footbath | **Footbath** |
| `zen_garden` | Zazen Garden | **Zen Garden** |
| `ghost_stories` | Ghost Story Stage | **Ghost Stories** |
| `paper_offerings` | Paper Offering Stall | **Paper Offerings** |
| `spirit_medium` | Medium's Tent | **Spirit Medium** |
| `silk_market` | Silk Weaving Tent | **Silk Market** |
| `moon_terrace` | Moon Viewing Platform | **Moon Terrace** |
| `parade_deck` | Parade Viewing Stand | **Parade Deck** |
| `elder` | Village Elder | **Elder** |
| `drunkard` | Sake Reveller | **Drunkard** |
| `midnight_bell` | Ox-Hour Bell | **Midnight Bell** |
| `parade_scroll` | Night Parade Scroll | **Parade Scroll** |
| `delivery` | Porter's Delivery | **Delivery** |
| `hungry_traveler` | Hungry Ghost | **Hungry Traveler** (follow-up) |
| `playful_child` | Pinwheel Child | **Playful Child** (follow-up) |

### Designer-approved renames: applied 2027-01-02

Each rename changed the id, filename, skill ids, locale keys, tests and docs together; the mechanic is unchanged. Old names stay only in changelog lines and rename notes, and join the retired names in `test/integration/test_display_names.gd`.

| Id (before → now) | Before | Now | Why |
|---|---|---|---|
| `vine_basket` → `magic_brush` | Vine Basket | **Magic Brush** | Relics are mystical objects: the magic brush of the folk tale of Ma Liang, whose paintings come to life |
| `mochi` → `dango` | Mochi | **Dango** | *Tsukimi dango*: rice dumplings stacked as a moon-viewing offering, so it pairs with Moon Terrace and the Midnight family. It frees "mochi" for the backlog's Mochi Toss (*mochi-maki*) |

### Rejected or superseded sweep suggestions (for the record)

These came from the earlier sweep and are now overruled:
- Water means Wet everywhere, and Kappa applies Wet: **rejected** (Water vs Seafood).
- Fish Spa → Incense Purification: **rejected** (incense is reserved).
- Blacksmith → Guardian Lions relic, debuffs only: **rejected** (blocking all statuses is intended; Blacksmith stays a stall).
- Samurai blocks only debuffs: **rejected** (same reason).
- Moon Shrine → relic: **not recommended** (see above).
- Monkey King → Shōjō or Nurarihyon: **not recommended** (obscure names; Monkey King is low risk).
- Hero animals only on their own hero's content (Lucky Frog, since replaced by Money Toad; Cat Lady, Cat): **moot.** Hero animals are placeholders, and the Cat Lady + Cat pairing is kept.

---

## Open Design Calls (living checklist)

| # | Call | Options | Recommendation |
|---|---|---|---|
| 1 | Moon Shrine: stall or relic | Keep stall / move to relic | **Keep stall**, fix text, maybe grow its body by tier. **Rename applied 2026-12-27:** Moon Terrace |
| 2 | Qilin downside | A reframe as High Hopes / B change the downside / C swap the beast | **Resolved 2026-12-27: A.** High Hopes applied; the `curse` tag is removed, and the Qilin's card names High Hopes and its Reputation penalty |
| 3 | Exact renames: Loom, Beast Shrine, Whispering Altar, Spirit Hall (+ Attuned) | See Proposed table | **Resolved 2026-12-27:** Weaver's Shuttle, Parade Deck, Paper Offerings, Spirit Medium + Trance (applied with the rest of the Agreed and Proposed tables) |
| 4 | Hero pool wiring | Set `hero_id` now / wait | **Partly wired 2026-12-28 (Slice 1):** Hustler cards and the Tamer's beast-engine cards are tagged and Hero Select exists. **2027-01-01 (Pern Jie):** every stall in `data/stalls/tamer/` plus Midnight Bell and Weaver's Shuttle are tagged Tamer; `validate_data.py`'s pool check now warns that the Hustler shop has no common Joy stall |
| 5 | Basic guest names and props | See basic-guest table | **Names resolved 2026-12-27:** Hungry Traveler, Playful Child (the Food/Joy starter pair), Pilgrim, Elder, Drunkard, Peddler. Props still open, except the Drunkard's gourd |
| 6 | Zen Garden (`zen_garden`) pool | Tamer (debuff payoff) / Monk (calm for the troubled) | **Resolved 2027-01-01 (Pern Jie): Tamer.** The name Zen Garden is reserved for a future Monk card (relieving negative thoughts); no rename now |
| 7 | Beasts missing boon+downside: Kappa (no boon), Baku and Hanzaki (no downside) | See catalog "Weak or missing puzzles" | **Decided (Pern Jie 2026-12-27):** Hanzaki: if a guest's remaining needs exceed its Banish threshold, it still spends 1 Encounter and applies 1 Wet. Baku: also applies 1 Lost. Kappa: kept as-is (no boon; purely Pickles' downside, in no beast pool; still off Wet). Hanzaki and Baku implemented 2026-12-28 ([Slice 1 plan checklist](slice-1-plan.md#live-data-tweaks-locked-2026-12-27)) |
| 8 | Blacksmith's body until harmful stall statuses exist | Fee 1 / Fulfillment 3 / wait for beast stall debuffs | Clear text now (done 2026-12-27), plus a small buff (Fee 1). **Planned 2026-12-27:** Yakitori (backlog proposal, Smoky aura) becomes the second harmful stall status. Still open: whether Blacksmith needs a body buff before Yakitori ships |
| 9 | Pets template (Cat; future dog) | Separate small companion template / reuse the guest template | Separate template |
| 10 | Late-placed "Midnight:" stalls (Rest House never closed; Mooncakes and Silk Market never triggered) | Intended timing puzzle / add catch-up | **Resolved 2026-12-26: catch-up added.** A stall placed after Midnight fires its Midnight: skill once on placement (see catalog rules) |
| 11 | Monk hero file and starting deck | Create `data/heroes/monk.json` | After the first Monk cards exist |
| 12 | Hustler identity | First cards: Coin and Jade effects (`grant_tokens`), chance, festival games, Joy AoE | Hustler is the locked #1 starter. Build its cards from the Hustler rows of the [content backlog](content-backlog.md); remaining questions are in the [Legacy Sweep Summary](#open-questions) |
| 13 | Matchmaker (`matchmaker`) design | Mechanic, rarity/tier, which Nights or pools it joins | Placeholder today (vanilla F2 J2, 3 Coins, no skills, in no pool), holding the red thread spool. Keep it out of Act 1 until designed; check its mechanic against the Spider/Silk thread rule. **Thematic Synergy Pair (2026-12-27):** the guest pairs with the Monk's Matchmaker stall (re-themed Tea Ceremony, Bonded) around the red thread of fate; the shared name is deliberate. Still open: how the mechanics split between guest and stall (see [Thematic Synergy Pairs](#thematic-synergy-pairs)) |
| 14 | Fulfillment-1-only guest name | Gourmet / Scholar / other ("Picky Guest" rejected) | **Decided: Taster** (`taster`; Pern Jie 2026-12-27). Gourmet, Scholar and Ascetic were ruled out because each already names a distinct guest idea (the Scholar, the Ascetic and the Gourmand sprite, which Gourmet would echo; rows in [content-backlog.md](content-backlog.md), from the design doc's guest pools) |
| 15 | Fireworks period and area | Every N turns; range in slots of its lane | **Closed (Pern Jie 2026-12-30): period 3, radius 1, fires at turn end, the count restarts each Night** (first burst on turn 3, then 6, 9...). The area is the shared grid radius around its slot, across lanes (the unified area rule, same day), not "slots of its lane". Built 2026-12-30 on the generic `every_n_turns` condition. Not tied to Midnight (Decided). Watch the Monkey King (every hit clones) and Tengu (one hit flips its Joy) |
| 16 | Roasted Chestnuts trigger and need type | Keep "next Joy fulfillment" / make it fire per serve | **Closed (Pern Jie 2026-12-27): stays on Joy.** "Combos with Sushi" was a misspeak; it combos with Fireworks in Slice 1, and with Toys and Prawn Fishing later. Its stall type and stats were locked and built 2026-12-31 (Pern Jie: Stocked, Fulfillment 0, Serve: 1 / 2 / 3 Snacking, firing on every Joy fulfillment above 0; see its [catalog row](content-catalog.md#common-12-shopable-5-each)) |
| 17 | Oden extras | Extra Fee only / extra Fee buys extra Fulfillment | **Decided (Pern Jie 2026-12-27): extras are a pure Coin drain, and the base Fulfillment drops to 2/3/4.** Oden is Common · Stocked · Food · Fee 1 (never Free) · Fulfillment 2/3/4 · Stock 3 · Restock 3 · Serve: the guest spends up to 1/2/3 extra Coins if they can pay it. Smelly Tofu keeps the 3/4/5 raw-Fulfillment crown, so Oden no longer beats it at a lane end. **Revised 2026-12-28 (Pern Jie):** the extras became "Guest pays 1 extra Coin instead of Stock, if able" (Stock 1 · Restock 3); the extra Coin still buys no Fulfillment and Fulfillment stays 2/3/4, so this call's outcome stands |
| 18 | ~~Does the Merchant's double Fee also double Oden's extras?~~ | A: no, only the Fee doubles / B: the extras double too | **Retired (2026-12-28): no longer applicable.** The Merchant guest was replaced by the Noble (Pern Jie), who never enters Free stalls and pays the normal Fee, so no guest multiplies Fees and Oden's extras need no rule for one. The proposal (A) was never confirmed. Kept here for the record |
| 19 | End gong while a **Pop-up** can still be placed | A: keep the gong's meaning, "every play spent" glows even with a lit Pop-up (built) / B: the gong stays calm while any card is still playable, free or not (changes the End gong spec in art-direction.md) | **Closed (2027-01-02): B.** The gong glows only once nothing is left to play (`GameSession.has_playable_card()`, the legal-action rule at each play's cost; no card id is checked), so a Pop-up that can still be placed, or any future play that uses none, keeps it calm; plays left with no card that can use them light it. Pass 3 had built A. End gong spec updated in [art-direction.md](art-direction.md#end-gong-locked) |

---

## Changelog

- 2026-12-26: created. Records Pern Jie's decisions (codenames; Monk framing; status-block intent; Water vs Seafood; incense reserved; Pufferfish gag kept; Spider/Silk; no "Spirit" in names; Cat Lady + Cat kept) and opens the calls above.
- 2026-12-26: call 10 resolved (Midnight catch-up on late placement).
- 2026-12-27: applied the Agreed and Proposed rename tables as display names in `locales/en.csv` (ids and filenames unchanged); the Proposed rows use their first choice. Also fixed Moonlit (one name for `moonlit_1..3`) and Lucky Frog (status `lucky_frog_buff`, was "Lucky Frog Buff"; later Prosperous, removed with the relic 2026-12-31). Resolved call 3 and the names in call 5; calls 1, 2 and 6 keep only their non-name parts. Props: the lacquered gourd moved from the Apothecary (Peddler) to the Drunkard (Sake Reveller); the thread spool moved from the Seamstress (Tea Master) to the new Matchmaker placeholder (`data/guests/matchmaker.json`, no skills, in no pool); opened call 13 for its design.
- 2026-12-27: applied the 1-2 word **Naming Standard** (approved by Pern Jie) and added its section. Stalls drop Stand/Stall/Tent/Platform/Stage: Mooncakes, Pickles, Red Bean, Smelly Tofu, Spicy Skewers, Mochi, Pufferfish, Unagi, Barley Tea, Candied Fruit, Footbath, Zen Garden, Ghost Stories, Paper Offerings, Spirit Medium, Silk Market (reverted from Silk Weaving Tent), Moon Terrace, Parade Deck. Guests: Elder (was Village Elder), Drunkard (was Sake Reveller); Pinwheel Child kept as the exception. Relics: Midnight Bell (was Ox-Hour Bell), Parade Scroll (was Night Parade Scroll). Spell: Delivery (was Porter's Delivery). Naming convention rule 5 now points to the standard. Rename tables show today's names; added the Naming Standard pass table and the list of names still outside the standard (not renamed).
- 2026-12-27: basic Food/Joy starter pair (approved by Pern Jie): Hungry Ghost → **Hungry Traveler** (`hungry_ghost`; "Ghost" felt scary) and Pinwheel Child → **Playful Child** (`playful_spirit`), so the two starter guests read as a complementary pair that names the two basic needs. Rewrote the Naming Standard as four short rules, replacing the Pinwheel Child exception with the basic-guest rule. Updated the basic-guest table, rename tables, the "Spirit" note and call 5.
- 2026-12-27: consolidated the legacy repos (v1 `tofu`, Unity; v2 `tofu2`, Godot) into this doc. Rewrote Heroes in the locked order (#1 Hustler, #2 Tamer, #3 Monk), each with its loop, signature subsystem, pillars, a sourced backlog (`v1`/`v2`/`v3`; `shipped`/`port`/`adapt`) and a suggested starter kit; added a Neutral backlog. Dropped Restock as a Tamer pillar: generic restock is now Neutral (Gourd, Delivery) or Hustler (Vine Basket, Unagi), and beast-linked restock stays Tamer (draft pool mapping and the Harvest & porters motif row updated). Moved non-guest queue entities to Tamer and added the Zodiac Rondel and Nian. Monk pillars now include the Pure Land (kept), conversion, reincarnation, status stacking and transfer, Karma and Fate, with framing rules for conversion and the Pure Land's display name. Added the Legacy Sweep Summary (Keep / Port, Discarded / Left Behind, Open questions) and updated call 12. Docs only.
- 2026-12-27: recorded Pern Jie's 4-part design review of the Legacy Sweep Summary (added a Design review decisions section). **Hustler:** every reviewed mechanic kept; Staff cards are reusable once-per-Night spells that stay in the deck (Staff rule, hero-table pillar, Cameo row and Open question 4 updated; glossary follow-up noted); the v1 Billboard relic is **Merchant Seal** (placeholder; alt Golden Abacus), replacing Posters. **Tamer:** every reviewed mechanic kept; the v1 Dojo duel rescued from Discarded into Banish (name TBD); added the Rebalance & Rondel Design Note. **Monk:** every reviewed mechanic kept; Pagoda → **Prayer Wheel**; Tea Ceremony → **Matchmaker** (Bonded, red thread), with its name overlap with the placeholder Matchmaker guest flagged in the Spider / Silk section and call 13; theme pass noted. **Neutral:** added **Pagoda** (uncapped-upgrade rulebreaker); rescued Bao Shop, Treasure Hall and Lantern Stall for later (once v3 has 6+ enhancements); discarded Event Nights for now; kept all four v1 bosses (Open question 15). Open question 7 records the Nian arc as kept; added item 17 for the planned later passes. Docs only.
- 2026-12-27: recorded Pern Jie's backlog audit (added [Audit decisions](#audit-decisions-2026-12-27)). Added [Core Design Principles](#core-design-principles), [Thematic Synergy Pairs](#thematic-synergy-pairs) and the [Between-Night Hub](#between-night-hub-decided-direction) direction. Cut the Dojo duel as a duplicate of the shipped Sumo Ring. Renamed Roast Duck → **Oden** (locked), Wholesale → **Treasure Ship**, Private Room → **Private Show**, Prayer Wheel → **Wooden Fish**, Offer → **Let Go**, Enlightened Monk → **Zen Master**, Star Well → **Stargazing**, Kuroshin → **Patron**; noted Star Sword / Harpoon softening, the Bamboo boss theme, Tour Group's category and the Followers fold. Recorded the Lunar New Year split, the Matchmaker guest + stall pair, the Pagoda design note, Bao Shop / Treasure Hall / Lantern Stall mechanics, boss notes (Envoy and Snow Witch as build checks; Giant Octopus releases guests at its own position). Synced Keep / Port (added Red Envelopes, Lion Dance, Tanuki Trick, Sign heralds, Pass It On) and fixed the Event Nights bullet, which wrongly credited the design doc with the v1 event list. Docs only.
- 2026-12-27: renamed the backlog Neutral stall Lantern Stall → **Lanterns** (v1 Lantern Stall), dropping the banned "Stall" suffix per the [Naming Standard](#naming-standard). Docs only.
- 2026-12-27: entity ids, filenames and CSV keys renamed to match the display names applied above, so no entity has an id that conflicts with its name (Pern Jie). Heroes: `angry_bull` → `tamer`, `fat_cat` → `hustler` (folder `data/stalls/tamer/`). The full old → new list is in the [content catalog changelog](content-catalog.md#changelog). Earlier changelog lines keep the ids they had at the time.
- 2026-12-27: recorded the [Puzzle-column decisions](#puzzle-column-decisions-2026-12-27). Added Core Design Principle 5 (let players fall into traps and learn) and the Fireworks exception to Principle 3. Cut Rearrange (removed from the Hustler table and Keep / Port; added to Rejected mechanics). Fireworks is now a periodic AoE relic, not tied to Midnight. Hotpot re-serves in separate sequential rounds. Oden has a high base Fulfillment at a low base Fee. Tengu is locked as Boss 1. Added the [Slice 1 lock](#slice-1-lock-decided) (tracked in [docs/slice-1-plan.md](slice-1-plan.md)), Slice 1 tags on its backlog rows, the Fulfillment-1-only guest naming note ("Picky Guest" rejected; Gourmet / Scholar proposed), and calls 14-17. Docs only.
- 2026-12-27: call 14 **Decided: Taster** (`taster`; Pern Jie) for the Fulfillment-1-only guest; Gourmet, Scholar and Ascetic were ruled out because they already name other design-doc concepts. Updated the Slice 1 lock, the Puzzle-column decisions and the Thematic Synergy Pair. Docs only.
- 2026-12-27: recorded the [Rubric and card decisions](#rubric-and-card-decisions-2026-12-27-follow-up) (Pern Jie). Added Core Design Principle 6 (Rarity & Puzzle Rubric: Shines, Skip / Trap, No duplicate job; don't force traps) and reworded Principle 5 to match. **Cut** Lucky Mallet (duplicated Beckoning Cat; struck through in the Hustler table, noted in Keep / Port and Rejected mechanics). **Oden stats locked** (Fee 1, Fulfillment 2/3/4, Stock 3, Restock 3, extras drain up to 1/2/3 Coins); call 17 decided. Roasted Chestnuts stays on Joy (Fireworks now; Toys, Prawn Fishing later); call 16 closed. **Fortune Slips** reworked into a Good / Bad Fortune omikuji draw. Added **Yakitori** (Smoky stall aura) as a Tamer backlog proposal for Blacksmith; call 8 updated. **Vine Basket** rework locked (draw 1 card on the first Restock each turn), pending implementation. Parade Scroll vs Beast Call overlap resolved (verified against `data/relics/parade_scroll.json` and its skills). **Beast downsides** locked for Hanzaki (Wet on a failed Banish) and Baku (1 Lost); Kappa kept; call 7 decided. Motif rows updated (Strong flavours, Water, Trickster; Market opening now says Weaver's Shuttle, not the stale Loom). Shipped data is unchanged; the live-data tweaks are tracked in [docs/slice-1-plan.md](slice-1-plan.md#live-data-tweaks-locked-2026-12-27). Docs only.
- 2026-12-28: the **Taster** (`taster`) and a **Merchant** guest (pays Fees x2, 12 Coins) were built (stats in the [catalog](content-catalog.md#spirit-guests-15-core--summoned-cat), progress in [slice-1-plan.md](slice-1-plan.md)). Call 18 (Merchant vs Oden extras) was opened as a proposal: only the Fee doubles.
- 2026-12-28: **the Merchant guest was replaced by the Noble** (Pern Jie): `noble`, T3 · Rare · F3 J3 · 10 Coins, never enters Free stalls. Hustler table row, Keep / Port and the Slice 1 lock updated. Call 18 **retired** (no guest multiplies Fees any more). Added the [Future guest ideas](#future-guest-ideas-unbuilt) catalogue (unbuilt, not decided): the Merchant idea (2 Stock per visit), Tax Collector, Beggar and the design doc's other unbuilt guests.
- 2026-12-28: the three live-data tweaks shipped: Vine Basket draws 1 card on the first Restock each turn (no more +1 card play), Hanzaki's failed or blocked Banish spends 1 Encounter and applies 1 Wet, Baku also applies 1 Lost. "Pending implementation" / "not in data" notes updated.
- 2026-12-28: **Slice 1 bucket 2.** Hero Select from Start (heroes ordered by the new `select_order`; Hustler first and default). Act 1's boss is rolled at run start (Tengu or the Monkey King) and previewed from Night 1; the slice's Night 5 scope changed from "pin Tengu". Hero pools partly wired from the [draft mapping](#draft-pool-mapping-draft-not-wired): Hustler Unagi, Vine Basket; Tamer Pickles, Parade Deck, Spirit Medium, Parade Offering, Parade Scroll, Beast Call; the rest stays neutral so the Hustler shop isn't starved. Implementation status and open call 4 updated.
- 2026-12-28: **Oden revised and built** (Pern Jie): from extra-Coins-for-nothing (Stock 3, extras drained up to 1/2/3 Coins for no Fulfillment) to **Serve: Guest pays 1 extra Coin instead of Stock, if able**, Stock 1 / Restock 3; Fee 1 and Fulfillment 2/3/4 unchanged. Hustler table row (now shipped), Slice 1 lock, the 2026-12-27 decision record, call 17 and the implementation-status rows updated; the old direction is marked superseded. **Red Envelope** (Hustler Rare relic: Guest Ascends: Spread their remaining Coins to other guests on the board, 1 at a time, poorest first) pulled into Slice 1 and added to the Hustler Coins rows; it is not built.
- 2026-12-28: **Red Envelope built** (`red_envelope`, Hustler Rare relic): **Guest Ascends:** Spread their remaining Coins to other guests, 1 at a time (poorest first). Ties go to the guest furthest along the route; Beasts neither trigger it nor receive; the Coins move (a transfer), they are never copied. Hustler Coins row (now shipped), Slice 1 lock, hero-pool facts and the draft mapping updated. The backlog **Red Envelopes** spell is flagged for a future rename.
- 2026-12-28: **Beckoning Cat revised and built** (`beckoning_cat`, Hustler **Rare** relic; Pern Jie): **Guests Arrive with +1 Coin** (was +2 in the backlog). Pern Jie then moved it Common → Rare and ruled that summons don't count ("move it to rare, and also summons dont count"). Built on global `on_spawn`, `give_money` and `guest_flag_check` (`is_mythical_beast` `invert`; `is_summoned` `invert`, read from the new generic `GuestInstance.summoned` flag that BoardSystem's summon calls set). Only guests Arriving from the Night's queue get it (wave guests, bosses, a queued guest Red Bean pulls in early); summoned and copied guests and Beasts get nothing; two copies stack. Hustler Coins row (now shipped), Slice 1 lock, hero-pool facts and the draft mapping updated.
- 2026-12-28: **Festival Drum built** (`festival_drum`, Hustler **Rare** Joy stall; Pern Jie re-themed the v3 **Lion Dance** proposal into it): Free · Fulfillment 1 · Cap 1 · Dur 2 · **Serve:** Other guests within 1 tile gain +1/+2/+3 Coins. Hustler Coins row (now shipped), Slice 1 lock, Lunar New Year split, Spectacle family, Keep / Port and the draft mapping updated; the **Lion Dance** name is free for a future spell or relic. **Conch** queued for Slice 1 (after Fireworks); its range hooks are `SkillEffect.resolve_area_range` and `AuraSystem.get_aura_range`. Beckoning Cat's card text now ends "Not summons."
- 2026-12-30: **areas of effect unified** (Pern Jie): every area and aura is the grid radius around the source's own cell (a stall's or relic's slot, a guest's tile) and crosses lanes; "within N tiles" means Chebyshev distance N. Fixed the stale "within N slots in the same lane" legacy reading and Festival Drum's "centred on the walkway tile in front of the stall, same lane" wording. Conch's "range stays in-lane" note is void: it widens the shared radius (`AreaOfEffect.get_range`).
- 2026-12-30: **Fireworks locked and built** (`fireworks`, Hustler **Rare** relic; Pern Jie): "Every 3 turns: guests within 1 tile gain 1 Joy." [Call 15](#open-design-calls-living-checklist) closed: period 3, radius 1, turn end, the count restarts each Night. Festival games row now shipped; Spectacle family updated (Festival Drum and Fireworks shipped, Conch next). New generic building block: the `every_n_turns` condition.
- 2026-12-30: **Conch locked and built** (`conch`; Pern Jie): **Neutral** Rare relic (was a Hustler backlog card), "Areas and auras reach 1 tile further." Guest areas widen too (Cat, Dancer); more AoE synergies planned later. Hustler Games row marked shipped, Slice 1 lock "New cards" updated, Spectacle family updated (Conch is Neutral, so the Tamer's Moon Terrace and Smelly Tofu benefit too). New category rule: **relics are unique** (one of each; no offer shows an owned relic).
- 2026-12-31: **Money Toad replaces Lucky Frog** (Pern Jie): Neutral Common relic `money_toad`, "Guests within 1 tile who are 1 Coin short of a Fee get 1 Coin." Theme: the Jin Chan (金蟾), the three-legged money toad by a shop's till with a coin in its mouth. Lucky Frog (`lucky_frog`), its skill and the Prosperous status are removed. Relic category check, Neutral pool, Fortune and Carpentry families, the naming-standard list, Status-blocking and legacy lineage updated; Lucky Frog no longer needs a Coin effect to move to Hustler.
- 2026-12-31: **Roasted Chestnuts locked and built** (`roasted_chestnuts`, **Neutral Common** Stocked Food stall; Pern Jie): Fee 1 · Fulfillment 0 · Stock 2 · Restock 2, "Serve: the guest gains 1 / 2 / 3 Snacking." New guest buff **Snacking**: "Whenever this guest's Joy is fulfilled, they also get +1 Food per stack" (every Joy fulfillment above 0, one Food fulfillment of the current stacks, Beasts immune). Updated its [Neutral backlog row](#neutral-and-shared-backlog) (shipped; supersedes "next Joy"), the Slice 1 card list and the draft pool mapping; recorded the loop design note. The engine rule it relied on is built the same day: a skill can't fire again from something it caused itself (`TriggerSystem`; see the [catalog changelog](content-catalog.md)).
- 2027-01-01: **Staff → Imp** (Pern Jie): the card type is built as the **Imp** and the Barker (reach) ships as the Hustler's starter. Imp rule (was the Staff rule) updated: replacement, `max_imps` data setting, and the small Imp figure on the board replacing "No worker stands on the board". Hustler table rows renamed; the number-changing ex-Staff ideas (Greeter, Grand Opening, Cook, Runner, Cashier) are left open as Imps; Extra Hands stays a Spell.
- 2027-01-01: **Tamer pool tags** (Pern Jie). Every stall in `data/stalls/tamer/` (the 18 that were neutral, with Pickles, Spirit Medium and Parade Deck) and the relics Midnight Bell and Weaver's Shuttle now carry `hero_id: "tamer"`; the Hustler shop keeps its own cards plus the neutral Roasted Chestnuts, Gourd, Money Toad, Conch, Roof Raising, Delivery, Blessing and both enhancements, and has no common Joy stall (a `validate_data.py` warning). Updated Implementation status, the draft pool mapping, the Monk Free row and Open Design Calls 4 and 6. **Zen Garden:** the current stall is a Tamer card; the name is reserved for a future Monk card (relieving negative thoughts), no rename now. **Bao Shop and Lanterns** moved from the Neutral backlog to a new Hustler Enhancements row (the enhancements themselves stay Neutral), and Bao Shop is a **rulebreaker** (eats enhancements); **Treasure Hall** stays Neutral as its own card (scales with relics on the board), not an enhancement payoff. Logged as ideas for later: Hustler **Franchise** (a stall's enhancement or buff is shared with other stalls of the same type) and a Monk **spreading-blessings** row (positive guest statuses spread guest to guest; a guest catches the same status at most once per Night). Docs and tags only; no other design change.
- 2027-01-02: added [guide-designing-archetypes.md](guide-designing-archetypes.md), a checklist for designing a hero archetype (core: theme, guest matchups, golden payoff; plus the decision it creates, its axis, on-ramp, rarity, timing, bridges, hero mechanics, card-type spread, break risks, two kinds of weakness and the standing rules), linked from the [golden payoff notes](#neutral-and-shared-backlog) and the end of [Core Design Principle 4](#core-design-principles). No archetypes defined. Docs only.
- 2027-01-02: **Tamer Pact "Bargain" removed** from the backlog (the run-start boon + cost system, v1 Starting Scenario): its Pacts row, the review's kept list and the Keep / Port Pacts line. The name now belongs to the Bargain enhancement. **New enhancement set** (approved 2027-01-02): the Neutral backlog row and the draft pool mapping now list it; Economical and Healthy are retired (the Monk pool, Bath motif and Gilded Burden notes no longer name Healthy). Spec in [content-catalog.md](content-catalog.md#enhancements-12)
- 2027-01-02: **the enhancement set's Epics shipped** (pass 3: Pop-up, Flagship); the 2027-01-02 set row is now shipped. Opened call 19 (the End gong while a Pop-up can still be placed).
- 2027-01-02: **call 19 closed: B** (the End gong glows only once nothing is left to play; a Pop-up that can still be placed keeps it calm). The art-direction End gong spec follows.
- 2027-01-02: **unbuilt cards moved to [content-backlog.md](content-backlog.md)**, now the only list of unbuilt content. The Hustler, Tamer and Monk backlog tables, the Neutral and shared backlog table, the golden payoff list, Future guest ideas, the suggested staging, the Boss notes and the Pagoda design note moved there (long reasoning under its Design notes; the Imp rule is summarised here and in full there). The headings stay, with pointers, so links still work. The loops, signature subsystems, pillars, Slice 1 lock, review outcomes, draft pool mapping and legacy sweep history stay. Open question 15 (Charms) settled: Tamer (Pern Jie 2027-01-02). Discarded items back under review (Windchimes, Mushroom World, Seaweed Snack, Sake Bar, Bento Station, Scroll Archive, Nap Pods, Bubble Tea Mascot) are noted. Docs only.
- 2027-01-02: **the remaining lists of unbuilt cards removed** (Pern Jie reconfirmed 2027-01-02: only [content-backlog.md](content-backlog.md) lists them; every removed item was checked against a backlog row first). The Hustler, Tamer and Monk review outcomes, the Slice 1 lock's "Not in Slice 1" line, the Between-Night Hub stations, the Backlog pointers (Tamer, Monk, Neutral, golden payoffs, Future guest ideas) and the Design review's Neutral kept list no longer name unbuilt cards. Keep / Port keeps only the lineage of shipped content (a new "Shipped since the sweep" line); its unbuilt lists are backlog rows. The Discarded list stays as history; its parentheticals that restated backlog status are now plain pointers, and its design doc references (Hopper, Heavenly maiden, the status table) point to the backlog. Call 14, the Taster pair, the Monk framing note and the doc intro no longer cite design doc sections that moved. Yakitori's mechanic is only in its backlog row. Docs only.
- 2027-01-02: **Slice 1 lock superseded in part** (Pern Jie, 4:31 PM): Slice 1 is reopened and Toys and Prawn Fishing joined it; the [Slice 1 lock](#slice-1-lock-decided) notes it and points to the backlog. Heroes 2 and 3 confirmed as the Tamer and the Monk ([opening-level.md](opening-level.md#the-split-decided)). Docs only.
- 2027-01-02: **Vine Basket renamed Magic Brush** (`magic_brush`, designer-approved): relics are mystical objects, and the magic brush is Ma Liang's. Removed from "Still outside the standard"; the relic check under [Category rules](#relics) records the rename; current-state mentions follow (earlier changelog lines keep the old name). The [Slice 1 lock](#slice-1-lock-decided) points to the approved Hustler Slice 1 pool in the backlog.
- 2027-01-02: **Mochi renamed Dango** (`dango`, designer-approved): *tsukimi dango*, the moon-viewing offering, pairs with Moon Terrace in the Moon / Midnight family; the mechanic is unchanged. The new [Designer-approved renames](#designer-approved-renames-applied-2027-01-02) table records it beside Vine Basket → Magic Brush; the 2026-12-27 rename tables show the name today; the naming-rule examples use dango; current-state mentions follow (earlier changelog lines keep the old name). "Mochi" is now free for the backlog's Mochi Toss (*mochi-maki*, was Fried Tentacles; [content-backlog.md](content-backlog.md)).

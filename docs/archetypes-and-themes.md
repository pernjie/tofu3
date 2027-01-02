# Archetypes and themes

A living design reference for hero pools, archetypes, motif families, naming and category rules. **Pern Jie's decisions are ground truth.** Each item is marked:
- **Decided:** Pern Jie's call
- **Agreed:** proposed, and Pern Jie didn't object
- **Proposed:** a suggestion awaiting a call
- **Open:** listed in [Open Design Calls](#open-design-calls-living-checklist)

What each entity *does* (stats, skills, puzzles, dominance audit) lives in [docs/content-catalog.md](content-catalog.md). Player-facing words follow [docs/glossary.md](glossary.md). Content in the design doc's planned sections (`docs/design-doc.md`, "Content pools", "Backlog", "Lore and naming reference") is **placeholder inspiration**. Its names aren't meant to be used as-is.

**Slice 1 (locked, 2026-12-27):** the first vertical slice is a Hustler-first, 5-Night Act 1 that ends at the **Act 1 boss: Tengu or the Monkey King**, rolled at run start and previewed from Night 1 (scope changed 2026-12-28 from "Boss 1: Tengu"). Progress is tracked in [docs/slice-1-plan.md](slice-1-plan.md); the locked card list is in [Slice 1 lock](#slice-1-lock-decided).

**Contents**
1. [Core Design Principles](#core-design-principles)
2. [Heroes](#heroes): order and codenames, [Between-Night Hub](#between-night-hub-decided-direction), [Hustler](#hustler-1-starter-night-market-tycoon), [Slice 1 lock](#slice-1-lock-decided), [Tamer](#tamer-2-pact-maker--night-parade), [Monk](#monk-3-the-way-of-emptiness), [Neutral backlog](#neutral-and-shared-backlog), [draft pool mapping](#draft-pool-mapping-draft-not-wired)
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
     - **No duplicate job:** if two cards give the same Shines and Skip answers, one of them is redundant (as Lucky Mallet was to Beckoning Cat; see the [Hustler backlog](#hustler-1-starter-night-market-tycoon)).

---

## Heroes

**Being redesigned from scratch (Pern Jie, 2027-01-01):** see [docs/opening-level.md](opening-level.md#hero-redesign-from-scratch). The hero backlogs below are reference only, not binding.

### Hero order and codenames (Decided)

**Order (locked):** #1 **Hustler** (the starter: it plays the base loop straight) → #2 **Tamer** → #3 **Monk** (it inverts the game, so it comes last). Each hero should be **more unique and expansive**, not cut down: the backlogs below record every kept idea, and staging (a starter kit first, expansion pools later) is a release order, not a cut.

Hero animals and masks are **placeholders, not locked**. Use the codenames in design talk. The repo ids stay until a rename pass.

| # | Codename | Repo id | Rule it bends | Pillars | Motif family | Avoid |
|---|---|---|---|---|---|---|
| 1 | **Hustler** (Night-Market Tycoon) | `hustler` | Coins stop being just a gate, the shop becomes a market you work, and slots gain identity | **Feng Shui** placement; the **Jade economy** (interest, surplus, shop perks, bundles); **Coin-pumping** guests and pricey **Coin-scaling** stalls; **festival games** and Joy spectacle; **Restock** engines (moved from Tamer; generic restock tools are Neutral); **Imps** (formerly Staff): cards played onto one of your stalls for the Night that change how it meets guests (the card stays in the deck; the Barker is the first) | Square-hole coins, the beckoning cat, fortune slips, palm reading, goldfish scooping, prawn fishing, ring toss, the Lunar New Year celebrations (red envelopes, lion dance, fireworks), street performers, the treasure ship | Betting or gambling framing: it is fortune and festival games (design doc content guidelines). Shopkeepers or human workers on the board (an Imp is a small spirit by its stall, not a worker) |
| 2 | **Tamer** (Pact-Maker / Night Parade) | `tamer` | The queue stops being only the night's: the Tamer writes into it, and borrows power that comes due later | Mythical beasts and **the Parade**; **boon + downside** tradeoffs; **pacts** (borrowing from evil entities); the **Midnight** archetype; **non-guest entities** in the Arriving queue and the Parade (moved from Monk); the **Zodiac Rondel** and the **Nian Beast**; **Banish**. *Restock is no longer a Tamer pillar*; only beast-linked restock stays (Pickles, Akashita, Paper Offerings) | The Night Parade, the ox hour and Midnight, the zodiac and the Nian (its half of Lunar New Year), moon festival food, pungent and spicy street food, sumo, eel and fugu thrill-eating | Coins and luck as a payoff (Hustler); Free and karma payoffs (Monk) |
| 3 | **Monk** (The Way of Emptiness) | *(planned; no hero JSON)* | Inverts the base game: win by leaving slots empty and shrinking needs, not by filling the street | **Reducing needs** (not fulfilling them); **empty-slot scaling**; the **Pure Land** second realm (**kept**, Pern Jie); **converting guests into monks** who meditate at empty slots (chain conversion, built on need-merging); **reincarnation** loops; **positive status stacking and transfer**; **Karma** (Karmic Ripple); optional **Fate** (queue curation); Free service and Cleanse; a shop twist through its hero relic (Jade stays under the hood; no second shop currency) | Rock gardens, temple tea, vegetarian temple fare, wooden fish (*mokugyo*), lotus, prayer beads, stone stacking, the temple gate, a misty lotus terrace, free hospitality to quiet spirits | Heavy doctrine; "cult", "sect" and "poverty" wording; worshipped figures on screen |

**Lunar New Year split (Decided, Pern Jie 2026-12-27).** The Tamer owns the zodiac and the Nian (the Zodiac Rondel and its capstone beast). The Hustler owns the festival celebrations: Red Envelopes, Lion Dance, Fireworks and the Festival Drum (the Lion Dance's AoE Coin stall shipped as Festival Drum on 2026-12-28, so the Lion Dance name is free for a future spell or relic). Fireworks can still calm the Nian as a cross-hero card (Open question 7).

### Monk framing (Decided)

Pern Jie asked whether to drop the Buddhism/monk aspect, given the game's Japanese/Chinese focus. **Decision: keep it.** Frame it as **Zen/Chan temple-fair culture and monastic hospitality**, which is native to both Japanese and Chinese tradition:
- rock gardens, temple tea and vegetarian fare
- wooden fish, lotus, prayer beads, stone stacking
- monks offering free hospitality to quiet spirits

Keep worshipped figures (the Buddha, bodhisattvas) **offscreen**: presences, blessings and relics only, never characters. Avoid doctrine-heavy terms. The design doc's Monk Frog row and motifs line still list "cults" and "poverty" (`docs/design-doc.md:238,350`); read those as "followers / assembly" and "simplicity / alms" until that row is rewritten.

The newer Monk pillars follow the same rules:
- **Conversion is an invitation, not proselytizing.** A guest *chooses to stay* (a temple stay, taking up meditation). Player-facing text should avoid "convert" (proposal: the guest "stays as a monk").
- **"Pure Land" is a design codename.** It is a doctrinal term, so the player sees a plain place name (proposal: **Lotus Lane**, a misty lotus terrace above the street).
- Alms and Free service read as generosity, never as "poor" guests.

### Implementation status (verified)

| Fact | Evidence |
|---|---|
| **Hero pools are wired (2026-12-28; Tamer stalls 2027-01-01).** Tagged: Hustler Festival Drum, Hotpot, Oden, Portraits, Sushi, Unagi, Beckoning Cat, Fireworks, Red Envelope, Vine Basket; Tamer every stall in `data/stalls/tamer/` (21), Midnight Bell, Weaver's Shuttle, Parade Offering, Parade Scroll, Beast Call. Neutral `hero_id: ""`: the starters, Roasted Chestnuts, Gourd, Money Toad, Conch, Roof Raising, Delivery, Blessing and both enhancements (see [draft pool mapping](#draft-pool-mapping-draft-not-wired)) | `data/**`; counts in [catalog Heroes](content-catalog.md#heroes-2-in-data) |
| The shop keeps a card if `ShopSystem.is_in_hero_pool(card.hero_id, hero)`: neutral, or the run's own hero (enhancements too). `tools/validate_data.py` checks every `hero_id` names a hero (or is `""`), that starting decks hold no other hero's cards, and each hero's pool health | `shop_system.gd` (`is_in_hero_pool`, `_build_pool`); `validate_data.py` (`check_hero_pools`) |
| The stall folders are only filing. ContentRegistry loads subfolders recursively and ignores the folder name; `hero_id` decides the pool (Unagi moved to `data/stalls/hustler/rare/`, Hotpot ships in `data/stalls/hustler/rare/`, Oden and Sushi ship in `data/stalls/hustler/common/`, Portraits ships in `data/stalls/hustler/epic/`; every stall in `data/stalls/tamer/` is tagged Tamer since 2027-01-01) | `content_registry.gd:80-97` |
| `exclusive_cards` is parsed but **never read**; both heroes have it empty. (`passive_skills`, also never read, was replaced 2027-01-01 by `mechanics`: a hero's own rule as one script on the generic `HeroMechanic` hook, the Hustler's feng shui first; [guide-creating-hero-mechanics.md](guide-creating-hero-mechanics.md).) The shop uses `hero_id`; `validate_data.py` requires any listed exclusive card to carry the hero's `hero_id` | `hero_definition.gd`; `data/heroes/*.json` |
| **Hero Select (2026-12-28):** Start → Hero Select lists every hero by `select_order` (Hustler 1, selected by default; Tamer 2). A run started without a hero defaults to the first (`RunProgression.get_default_hero_id`). The simulator still defaults to `--hero=tamer` | `src/ui/screens/hero_select/`, `level_flow_manager.gd`, `run_progression.gd`, `tools/sim/sim_cli.gd` |
| Monk has no hero file | `data/heroes/` holds only `tamer.json`, `hustler.json` |

**Gap against the locked order:** closed for the slice's entry point: the Hustler is hero #1 on Hero Select and the default. Its own pool is Oden, Unagi, Beckoning Cat, Red Envelope and Vine Basket until the rest of the Slice 1 cards land.

### Starting decks (verified, `data/heroes/`)

| Hero | Reputation · Jade | Opening hand | Deck (8 / 6 cards) |
|---|---|---|---|
| Tamer (`tamer`) | 10 · 8 | 3 | Barley Tea ×3, Stone Stacking ×3, Roof Raising ×1, Beast Call ×1 |
| Hustler (`hustler`) | 10 · 10 | 3 | Barley Tea ×3, Stone Stacking ×3 |

### Between-Night Hub (Decided direction)

**Pern Jie's direction (2026-12-27).** Instead of a bare Shop screen between Nights, use a **single unified Between-Night Hub** screen. It has a shared core plus **one signature hero centerpiece station**:
- **Shared core (every hero):** the Shop (card offers), the deck and upgrades, and the Next Night gong. The hub still includes the shop.
- **Hustler:** its bustling **Market** (Treasure Ship bundles, Hold, Sell Back, Interest, rerolls).
- **Tamer:** the **Zodiac Rondel** (advance 1/2/3 before the Night) and a **Pact shrine**.
- **Monk:** a **Temple Courtyard** (Karma discounts and its altar, plus a **Fate** preview of the next Night's arrivals).

Keep it **one snappy screen**, not a multi-room town menu.

### How to read the hero backlogs

- **Source:** `v1` = the Unity build (`pernjie/tofu`); `v2` = the Godot 4.4 build (`pernjie/tofu2`); `v3` = this repo, its design doc and brain dump, or a new proposal. A note that says **v3 proposal** marks a new idea that is in no legacy repo.
- **Status:** `shipped` = already in v3; `port` = lift largely as-is; `adapt` = needs a re-skin or redesign for v3 (turns, lanes, same-lane adjacency, the glossary).
- **Names** follow the [Naming Standard](#naming-standard) and are **proposals** unless shipped. Legacy names are in the notes.
- Legacy numbers were real-time (seconds, radii). Read "every 3 s" as "each turn" and a radius as "within N tiles": the shared grid radius around the source's own cell, across lanes (Pern Jie 2026-12-30; `CLAUDE.md`, Board System).

### Hustler (#1, starter): Night-Market Tycoon

**Loop.** The Hustler plays the base loop straight (place stalls, serve guests, earn Jade, shop), then rewards playing it *richly*:
- **Coins become a resource.** Pump guests' Coins up, then cash them in at stalls whose Fulfillment or Fee scales with Coins. Coins still never become Jade.
- **The shop becomes a market you work.** Interest on saved Jade, bundles, held offers and cheaper rerolls.
- **Slots gain identity (Feng Shui).** Some slots are lucky tonight, so *where* a stall goes matters beyond adjacency.

**Signature subsystem: the Feng Shui street and the Jade ledger.** Each Night, a compass marks lucky slots, and Jade held at Night end earns interest. Both are visible one-rule additions that don't change how guests walk, which is why this hero is the starter.

| Pillar | Idea | Src | Status | Note |
|---|---|---|---|---|
| Jade | **Interest** (hero passive: Night end, +1 Jade per 5 held, max +2) | v1, v2 | adapt | v1 coded an interest rate, then switched it off. The cap keeps saving in tension with buying |
| Jade | **Treasure Ship** (relic: stall offers can come ×2 for 1.5× Price, rarely ×3 for 2×) | v2 | port | v2 Wholesale, which rolled this on every offer. **Renamed from Wholesale (Pern Jie 2026-12-27):** the treasure ship is a listed Hustler motif, and a mystical object fits the relic category rule. In v3 a ×2 is a guaranteed T2 Merge, so keep it Hustler-only |
| Jade | **Shop perks**: linear rerolls (1, 2, 3…), **Hold** an offer for the next shop, a fifth offer, **Gift Wrap** (offers can arrive pre-enhanced for +1 Price) | v1, v2 | port | Both legacy shops had linear rerolls. Hold = v1's Freeze; Gift Wrap = v1's default shop; the fifth offer = v2's 3 + 2 layout |
| Jade | **Sell Back** (remove a card and gain +1 Jade instead of paying) | v1 | adapt | v1 sold placed vendors for 1 token |
| Jade | **Jade from triggers** (rule: Hustler earns Jade from stall and relic triggers, never from guests' Coins) | v1 | adapt | v1 paid tokens from triggers (Billboard, now Merchant Seal; Rabbit Amulet). v1 also tried "guest payments become income" and disabled it. Fits the glossary's never-convert rule |
| Jade | **Merchant Seal** (relic: chance to Promote nearby stalls; every 5 Promotions, +1 Jade). Alt name: **Golden Abacus** | v1 | adapt | v1 Billboard. **Decided (Pern Jie 2026-12-27):** the earlier "Posters" name was rejected as unthematic for a relic; the mechanic is kept. Merchant Seal is a **placeholder mystical name** |
| Coins | **Beckoning Cat** (Rare relic: Guests Arrive with +1 Coin) | v1 | shipped | v1 Lucky Cat (+3). The basic Coin pump. Check against the placeholder hero name. **Slice 1. Revised to +1 Coin (was +2), moved Common → Rare and summons excluded (all Pern Jie 2026-12-28); built 2026-12-28** (`beckoning_cat`, [catalog row](content-catalog.md#relics-10)) on generic blocks (global `on_spawn`, `guest_flag_check` not a Beast and not summoned, `give_money`). Only guests Arriving from the Night's queue get the Coin: wave guests, bosses, and a queued guest Red Bean pulls in early. Summoned guests don't count (Lantern copies stay at 1, Cat Lady's Cat at 0, a Monkey King clone copies the original's current Coins and gets nothing more); Beasts get nothing; two copies stack |
| Coins | **Red Envelopes** (spell: +2 Coins to every guest in one lane) | v3 | adapt | v3 proposal; reuses the existing give-Coins effect. **Flagged for a future rename** (2026-12-28): the Red Envelope relic below shipped under the singular name |
| Coins | **Red Envelope** (Rare relic: **Guest Ascends:** Spread their remaining Coins to other guests, 1 at a time (poorest first)) | — | shipped | **Pulled into Slice 1 (Pern Jie 2026-12-28). Built 2026-12-28** (`red_envelope`, [catalog row](content-catalog.md#relics-10)) on the generic `spread_money` effect. A transfer: each Coin leaves the ascending guest and goes to the poorest guest still on the street (ties: furthest along the route, then the earlier arrival); Beasts neither trigger it nor receive. It adds no Coins, so it is a Coin *recycler* beside the Coin pumps (Beckoning Cat, Lion Dance). Not the Red Envelopes spell above (+2 Coins to a lane): the two names sit close, so the spell is flagged for a rename. **Slice 1** |
| Coins | **Festival Drum** (Rare Joy stall: **Serve:** Other guests within 1 tile gain +1/+2/+3 Coins) | v3 | shipped | Was the v3 **Lion Dance** proposal (v2 sweep: Serve: +2 Coins to guests within 1 step). **Re-themed and built 2026-12-28 (Pern Jie)** (`festival_drum`, [catalog row](content-catalog.md#rare-10-3-each)): Free · Fulfillment 1 · Cap 1 · Dur 2, +1/+2/+3 Coins by tier on the generic area `give_money` (the shared grid radius 1 around the stall's own slot: the 3 walkway tiles in front and, on a multi-lane street, the 3 of the lane behind; range 1 from the skill, read through `AreaOfEffect.get_range`). Not the served guest, not Beasts; summoned guests are paid. Also Spectacle. **Slice 1.** The **Lion Dance** name is free for a future Hustler spell or relic |
| Coins | **Fortune Slips** (Joy: Serve: the guest draws an omikuji. 50/75/100% chance of **Good Fortune** (+2 Coins and +1 Fulfillment); otherwise **Bad Fortune** (apply 2 Bewitched)) | v1 | adapt | v1 Lantern Wishing (a Monk Frog stall). Renamed because lantern names are reserved. **Reworked (Pern Jie 2026-12-27):** it was a chance-of-Coins stall ("50/75/100% chance the guest finds +1/2/3 Coins"), too close to the AoE Coin pump (then Lion Dance, shipped as Festival Drum 2026-12-28). Now it is a true *omikuji* fortune draw on every serve: Festival Drum is the AoE Coin pump, Fortune Slips is a per-guest good-or-bad omen. At T3 (100%) Bad Fortune never fires, so the Merge buys out the risk. Base Fee and Fulfillment not set. Framed as a fortune draw, never betting (see the Hustler's Avoid column). Not in Slice 1 |
| Coins | ~~**Lucky Mallet**~~ (relic: guests within 1 slot gain +1 Coin each turn) | v1 | **cut** | v1 Magic Mallet (*uchide no kozuchi*), which covered a large radius. **Cut (Pern Jie 2026-12-27):** it did the same job as Beckoning Cat, a relic that pumps Coins (Principle 6, no duplicate job). Kept here for the record |
| Coins | **Noble** (guest: many Coins, refuses Free stalls) | v1 | adapt | v1 Noble (12 Coins). An enemy-pool guest that Coin-scaling stalls love. **Slice 1. Built 2026-12-28** (`noble`: T3 · Rare · F3 J3 · 10 Coins; never enters Free stalls; [catalog row](content-catalog.md#spirit-guests-15-core--summoned-cat)). **Swapped 2026-12-28 (Pern Jie):** the Noble replaces the Merchant (pays double Fees, 12 Coins), which was built and retired the same day. The Merchant name now belongs to a different, unbuilt idea (2 Stock per visit) in [Future guest ideas](#future-guest-ideas-unbuilt) |
| Scaling | **Portraits** (Epic Joy stall: **Serve:** +1 Fulfillment per 3 / 2 / 1 remaining Coins) | v1 | shipped | v1 Art Gallery. **Slice 1. Re-scaled and built 2026-12-29 (Pern Jie)** (`portraits`, [catalog row](content-catalog.md#epic-6-167-each)): Fee 1 · Fulfillment 1 · Cap 1 · Dur 2 at every tier; Fulfillment = 1 + floor(remaining Coins / 3 / 2 / 1), where remaining Coins are the guest's Coins after paying the live Fee. Replaces the old "Fulfillment = 50/100/150% of the guest's Coins, capped (e.g. 5)" proposal: no percentages to round and no cap; the divisor is the tier axis. Built on the generic `scale_fulfillment_by_guest_coins` effect (no engine code names the stall). The Coin-pump payoff for Beckoning Cat, Festival Drum and Red Envelope |
| Scaling | **Palm Reading** (Joy: Fulfillment 3; Fee = half the guest's Coins) | v1 | port | Fortune telling, so it reads as Hustler, not betting |
| Scaling | **Hotpot** (Rare Food Service stall: **Serve:** If the guest still needs Food, can pay the Fee, and this round fed them, they start another round) | v1 | shipped | v1 Buffet Room ("guests continue eating if possible"). **Decided (Pern Jie 2026-12-27):** sequential re-service, each round its own separate duration (not one combined duration). Its trap is clogging: a rich, hungry guest holds the slot for many rounds. **Slice 1. Built 2026-12-29** (`hotpot`, [catalog row](content-catalog.md#rare-10-3-each)): Service · Food · Fee 1 · Fulfillment 2 · Dur 2 · Cap 1 / 2 / 3 by tier, on the generic `repeat_service` effect (no engine code names the stall). Pern Jie 2026-12-29: starting another round is not an entry, so entry refusals (Wet) are not re-run and a Drunkard's new round does not reset the other guests |
| Scaling | **Banquet** (Food: Fulfillment 4, Fee 3; only guests with 3+ Food left may enter) | v1 | adapt | v1 Fine Dining (entry gate by remaining need) |
| Scaling | **Sushi** (Common Stocked Food stall: Fee 2 · Fulfillment 1 · Stock 2 · Restock 3. **Serves 3 / 4 / 5 pieces of 1 Fulfillment each**) | v1 | shipped | v1 Sushi Bar. Slice 1 framing: multi-hit, each piece a separate low-Fulfillment hit, so it pairs with per-hit payoffs and is the stall half of the Taster pair ([Thematic Synergy Pairs](#thematic-synergy-pairs)). **Re-locked and built 2026-12-29 (Pern Jie)** (`sushi`, [catalog row](content-catalog.md#common-12-shopable-5-each)): the Fee 2 is paid **once per visit**, one visit uses 1 Stock, and the tier scales only the piece count, on the generic `multi_hit_serve` effect (no engine code names the stall). The course is forced: the guest eats every piece even once Food is full (needs are not clamped). Fee, Stock and Serve: triggers fire once per visit; each piece is its own fulfillment with its own Need fulfilled (Refreshed and Numb per piece; the Monkey King clones per piece; Tengu flips after the first). *Superseded:* the v1 framing (a Coin sink for rich guests that ate 3/4/5 Stock, paying the Fee for each piece, until full), dropped so it no longer duplicates Hotpot. Trap: a 1-Food guest still pays for and eats the whole course. **Slice 1** |
| Scaling | **Oden** (Common Stocked Food: Fee 1 · Fulfillment 2/3/4 · Stock 1 · Restock 3. **Serve:** Guest pays 1 extra Coin instead of Stock, if able) | v1 | shipped | v1 Hot Dog Stand, salvaged from Roast Duck. **Name and theme locked (Pern Jie 2026-12-27)**, replacing Roast Duck. **Stats revised and re-locked (Pern Jie 2026-12-28):** from extra-Coins-for-nothing (Stock 3 · Restock 3; the guest spent up to 1/2/3 extra Coins for no Fulfillment) to **pay 1 extra Coin instead of Stock**, Stock 1 / Restock 3. **Built 2026-12-28** (`oden`, [catalog row](content-catalog.md#common-12-shopable-5-each)). The base Fee is 1 and never Free, so 0-Coin guests stay on Barley Tea. The extra Coin buys no Fulfillment, so Smelly Tofu keeps the raw-Fulfillment crown (3/4/5 at Fee 2), which still resolves [call 17](#open-design-calls-living-checklist). A guest with a Coin left after the Fee pays it and the Stock stays; a guest without one spends the Stock and Oden Restocks for 3 turns. *Superseded by the revision:* the 2026-12-27 direction (it shone for poor guests and on the last Food slot, and was a trap ahead of Coin-scalers because it drained rich guests' Coins). Now it shines with rich guests and Coin pumps, which keep its 1 Stock open, and poor 1-Coin guests are its trap. **Slice 1**. Intent: a cheap base dish that poor guests can enjoy, while guests with extra Coins pay a little more (in v1, guests with money added random toppings to their hot dog). Theme: a simmering broth pot where anyone can grab a cheap skewer. Pairs with Coin pumps |
| Scaling | **Private Show** (Joy: Fulfillment 6, but 1 when more than 1/2/3 guests are inside) | v1 | adapt | v1 Lounge (it also reserved itself for bosses). Renamed from Private Room (2026-12-27): the stall names the activity, not the room |
| Games | **Ring Toss** (Joy: each Fee goes into a prize pot on the stall; each serve has a chance the guest wins the pot back as Coins) | v1 | adapt | Re-skin of v1 Slot Machine (win chance 30/15/5% by tier as the pot grows). Guest-side prizes only: the player never stakes Jade |
| Games | **Prawn Fishing** (Joy: 2/4/6 casts; each has a 50% chance to also catch 1 Food) | v1 | port | v1 Prawning Station. A real night-market game; chance with a floor |
| Games | **Toys** (Stocked Joy: the guest carries a toy that fulfills 1 Joy each turn for 2 turns) | v1 | adapt | v1 Toy Store and its Toy keyword. The design doc's toy combos live here |
| Games | **Fireworks** (Rare **relic**: "Every 3 turns, fulfill 1 Joy for guests within 1 tile.") | v1 | shipped | v1 Fireworks. **Decided (Pern Jie 2026-12-27):** a periodic AoE **relic**, not a stall, and **not tied to Midnight** (the old "Joy, opens only at Midnight" row was ambiguous). **Locked and built 2026-12-30 (Pern Jie)** (`fireworks`, [catalog row](content-catalog.md#relics-10); [call 15](#open-design-calls-living-checklist) closed): period 3, radius 1, fires at turn end, the count restarts each Night (turns 3, 6, 9...). Every hit is a separate 1-Joy fulfillment (Refreshed 2, Spooked 0, Need fulfilled per guest: the Monkey King clones, Tengu flips), so it combos with per-hit triggers such as Roasted Chestnuts. Beasts are skipped. Built on the generic `every_n_turns` condition and the shared area `fulfill_need`. Also Spectacle. It is also the folk tool against the Nian (see Open questions). **Slice 1** |
| Games | **Conch** (**Neutral** Rare relic: "All areas reach +1 tile.") | v1 | shipped | v1 Conch Shell ("AoE effects double in size"). **Locked and built 2026-12-30 (Pern Jie): Neutral, not Hustler** (both shops; the Tamer's Moon Terrace and Smelly Tofu benefit too), Rare, and **guest areas widen too** (the Cat's Ascend Joy, the Dancer's 8 Bewitched); more AoE synergies are planned later. Active only while placed. Built on the generic `passive` trigger and `area_range_bonus` effect (`conch_area_range`), summed by `AreaOfEffect.get_range_bonus`; area and aura card text shows the live reach ("within 2 tiles", "Aura (2)"). See its [catalog row](content-catalog.md#relics-11). Kept in this table because the Spectacle family is where its payoffs live. **Earlier note (2026-12-30):** with the unified area rule (Pern Jie: every area and aura is the grid radius around the source's own cell, across lanes), Conch adds 1 to that shared radius, so its wider areas cross lanes like every other area; the old "range stays in-lane" note is void. At radius 2 an aura reaches the next lanes' stall rows (stall rows are 2 apart). Engine hook: every area effect and aura reads its range through `AreaOfEffect.get_range` (`src/skills/area_of_effect.gd`), the one place Conch adds its bonus. The old open questions (guest areas, rarity) are closed above |
| Games | **Tour Group** (relic: Night start, the first 3 Arriving guests arrive Excited) | v1 | adapt | v1 Tour Agency (guests arrive 25% faster, often Excited). Excited is a design-doc status idea. **Category TBD (2026-12-27):** a tour group isn't a mystical relic object, so it fits better as a spell or another non-relic |
| Games | **Street Opera** (Joy: Fulfillment +1 per guest inside; Capacity grows with each adjacent copy) | v1 | adapt | v1 Big Stage (a Monk Frog stall). Renamed: "Stage" is a banned suffix. **Intended direction (Pern Jie 2026-12-31, to design later):** a rulebreaker where adjacent copies *merge into one wider stage*: the model visibly expands horizontally across the neighbouring slots instead of sitting as separate stalls. Rules and stats not designed yet |
| Feng Shui | **Compass** (relic: Night start, mark 2 lucky slots; stalls placed there get +1 Fulfillment or −1 Fee) | v3 | adapt | v3 proposal (v2 sweep). Slot identity rather than more adjacency, which other cards already own. The *luopan* goes in flavour |
| Feng Shui | **Lucky Mirror** (relic: a stall's enhancements also apply to its neighbours) | v1 | adapt | v1 Tengu Totem ("enhancements are shared"); the bagua mirror goes in flavour |
| Enhancements | **Bao Shop** (**rulebreaker**: eats enhancements to scale), **Lanterns** (v1 Lantern Stall; grants lanterns, i.e. enhancements, to other stalls) | v1 | adapt | **Moved from the Neutral backlog to the Hustler (Pern Jie 2027-01-01);** the enhancements themselves stay Neutral. **Bao Shop is a rulebreaker (eats enhancements; Pern Jie 2027-01-01).** **Later: once v3 has 6+ enhancements.** Rescued from Discarded (Pern Jie 2026-12-27). The lantern theme is earned on Lanterns: enhancements are shown as diegetic lanterns on stalls, so the reserved-lantern rule doesn't block it. Renamed from v1 Lantern Stall to drop the banned "Stall" suffix (Naming Standard). Bao Shop is a placeholder v1 name: rename on port (Shop breaks the Naming Standard) |
| Enhancements | **Franchise** (a stall's enhancement or buff is shared with other stalls of the same type) | v3 | idea | v3 proposal, **logged for Pern Jie 2027-01-01, not designed or decided.** Check it against Lucky Mirror (which shares enhancements with neighbours) before it is designed |
| Feng Shui | **Dumplings** (Food: +1 Fulfillment per other Dumplings on the street) | v1 | adapt | v1 Themed Cafe and same-name scaling. Copies compete with Merge, which is the puzzle |
| Restock | Vine Basket, Unagi | v1, v2 | shipped | Restock **engines** move to the Hustler pool (see the draft mapping). **Vine Basket rework locked (Pern Jie 2026-12-27), not yet in data:** cut "+1 card play"; it becomes "**First Restock each turn:** draw 1 card". That ends its overlap with Weaver's Shuttle (both gave bonus plays). Shipped data still grants +1 play; tracked in the [Slice 1 plan](slice-1-plan.md#live-data-tweaks-locked-2026-12-27) |
| Restock | **Supply Cart** (relic: Stocked Stalls within 1 slot restock +1 and 1 turn sooner) | v1 | adapt | v1 Supplier (Well Supplied) |
| Restock | **Noodles** (Food: while this stall restocks, its serves are ×2) | v1 | adapt | v1 Noodle Shop |
| Restock | **Matcha** (Food: Serve: restock 1/2/3 random Stocked Stalls) | v1 | adapt | v1 Matcha House (a v1 Angry Bull stall); moves with Restock |
| Imps | **Barker** (Imp: "Guests 1 tile away can enter its stall too.") | v3 | shipped | **Built 2027-01-01** as the Hustler's starter Imp and the Night 1 reach card ([guide-creating-imps.md](guide-creating-imps.md)). Replaces the v3 "+1 Capacity" Barker idea |
| Imps | **Greeter** (was staff: the next 3 guests served at this stall get +1 Fulfillment tonight) | v1 | open | v1 Receptionist contract. Changes numbers, not how the stall meets guests, so it doesn't fit the Imp rule as written: re-home (Spell?) or rework (open) |
| Imps | **Grand Opening** (was staff: the stall you place this turn gets +1 Fulfillment and −1 Fee tonight) | v1 | open | v1 Opening Marketer contract (Opening Promo). Same open question as the Greeter |
| Imps | **Extra Hands** (spell: +2 plays next turn) | v1 | adapt | v1 Intern contract (+3 actions). Size it for 1 play per turn. Stays a Spell |
| Imps | **Cook / Runner / Cashier** (was staff: +1 Fulfillment / restock now and Restock −1 / Fee −1, tonight) | v3 | open | v3 proposals (v2 sweep). Runner uses v2's unused courier art idea. Same open question as the Greeter |

**Imp rule (Decided, Pern Jie 2026-12-27 as the "Staff rule"; renamed and built 2027-01-01).** An **Imp** (formerly "Staff" / "Hire Staff") is played onto one of your stalls with the turn's play and no other cost. It attaches a status to that stall until Night end; the card then **stays in your deck** for later Nights. It is never consumed for the run, and it is not a Cameo card. It takes no slot and isn't a stall or relic; a Merge keeps it and it leaves with its stall. A stall holds one Imp (stall data `max_imps`, default 1, kept open as design space) and a new Imp replaces the old one. An Imp changes how a stall meets guests, not its numbers. The type is generic (any hero could have Imps); only Hustler content exists. **On the board:** no worker or shopkeeper stands there, but each Imp shows as a small glowing orb spirit by its stall's marker bar, off the stall's face (2027-01-01; the old "No worker stands on the board" line meant no persistent staff figure). In v1, contracts were one-use cards held in a few slots, and each hero was meant to start with one as its hero power; v3 keeps the stall buff and drops the one-use rule. The glossary entry is **Imp** ([glossary](glossary.md#imps)). Code: `ImpSystem`, [guide-creating-imps.md](guide-creating-imps.md).

**Suggested staging.** Starter kit (about 6 cards, all on existing effects): Interest, Beckoning Cat, Fortune Slips, Palm Reading, Greeter, Grand Opening. Second pool: festival games, Feng Shui, the Coin-scaling stalls and the shop perks. *Superseded for the first slice by the [Slice 1 lock](#slice-1-lock-decided); the cards it doesn't take stay in the backlog.*

**Review outcome (Decided, Pern Jie 2026-12-27).** Every reviewed Hustler mechanic is kept: Interest, Treasure Ship bundles, Hold / Gift Wrap / Sell Back, Hotpot, Sushi, Banquet, Portraits, Palm Reading, Oden, Private Show, Ring Toss, Prawn Fishing, Toys, Fireworks, the Feng Shui Compass / Rearrange / Lucky Mirror / Dumplings (Rearrange was later cut, see [Puzzle-column decisions](#puzzle-column-decisions-2026-12-27)), and the Staff cards (now **Imps**). The review's only change was a re-theme: the v1 Billboard relic is **Merchant Seal** (placeholder; alt Golden Abacus), not Posters. The [audit](#audit-decisions-2026-12-27) then renamed Wholesale → **Treasure Ship** and Private Room → **Private Show**, locked **Oden** (was Roast Duck), and left Tour Group's category TBD.

### Slice 1 lock (Decided)

**Pern Jie (2026-12-27): "lock the rest for the first slice".** The first vertical slice is a **Hustler-first, 5-Night Act 1** (one lane, 6 slots; Nights 1-4 plus the Night 5 boss) that ends at **Boss 1: Tengu** (`tengu`, locked; **changed 2026-12-28:** Night 5 rolls Tengu or the Monkey King at run start, and a Boss preview shows the rolled boss from Night 1). Progress is tracked in [docs/slice-1-plan.md](slice-1-plan.md).
- **New cards:** Beckoning Cat (Rare relic; +1 Coin to non-summoned guests, revised by Pern Jie and built 2026-12-28), Festival Drum (Rare Joy stall; replaced the Lion Dance proposal, built 2026-12-28), Hotpot (Rare Food stall; built 2026-12-29), Sushi (Common Food stall; re-locked as a fixed-price forced course and built 2026-12-29), Oden (Food stall), Portraits (Epic Joy stall; re-scaled to +1 Fulfillment per 3 / 2 / 1 remaining Coins and built 2026-12-29), Fireworks (Rare periodic AoE relic; locked and built 2026-12-30: every 3 turns, radius 1), Roasted Chestnuts (Neutral Common Stocked Food stall; locked and built 2026-12-31: Fulfillment 0, Serve: 1 / 2 / 3 Snacking), **Red Envelope** (Rare relic; pulled into Slice 1 by Pern Jie 2026-12-28, built the same day) and **Conch** (Rare relic; areas and auras reach 1 tile further; queued 2026-12-28, locked and built 2026-12-30 as a **Neutral** card, so it sits in both shops). **Oden's stats are locked** (revised 2026-12-28, built the same day; see its row), and so are **Sushi's** (Pern Jie 2026-12-29; see its row) and **Roasted Chestnuts'** (Pern Jie 2026-12-31; see its row); the rest are mechanics with stats still to set.
- **Live-data tweaks locked alongside the slice (2026-12-27):** the Vine Basket rework and the Hanzaki and Baku downsides change shipped cards. **Implemented 2026-12-28** ([Slice 1 plan checklist](slice-1-plan.md#live-data-tweaks-locked-2026-12-27)).
- **Guests:** the shipped core guests, plus the **Noble** (`noble`, refuses Free stalls; replaced the Merchant on 2026-12-28, Pern Jie) and the **Taster** (`taster`, the Fulfillment-1-only guest).
- **Between-Night Hub (minimal Slice 1 twist):** Interest and Hold, on top of the shared shop core.
- **Not in Slice 1** (stay in the backlog): Fortune Slips, Palm Reading, the Imp cards (except the Barker, built 2027-01-01 as the Hustler's starter), Treasure Ship, the other shop perks, Feng Shui and the rest of the festival games.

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

**Restock moves out.** Generic restock goes to Neutral (Delivery, Gourd) and Hustler (Vine Basket, Unagi). Beast-linked restock stays Tamer: **Pickles** (a Kappa per restock), **Akashita** (a beast's boon), **Paper Offerings** (a Banish payoff).

| Pillar | Idea | Src | Status | Note |
|---|---|---|---|---|
| Rondel | **Zodiac Rondel** (12 signs, advance 1/2/3 before each Night) | v3 | adapt | Locked. Start with 12 upside/downside pairs from existing levers before writing new effects. No legacy repo had a rondel |
| Rondel | **Nian** and **Happy Nian** (the Rondel's capstone beast) | v1 | adapt | v1: Nian needs 4 Food; satisfied, it is replaced in the deck by Happy Nian, which blesses every guest when it walks |
| Rondel | **New Year** choice (at the last sign: take the Nian, take Fireworks, or take Jade) | v1 | adapt | v1 New Year event (−2 money / Fireworks / Nian). A Rondel mechanic, not an Event Night, so it stays kept while Event Nights are discarded |
| Rondel | **Sign heralds** (the current sign's animal walks with the Parade) | v3 | adapt | v3 proposal (v2 sweep). A non-guest entity |
| Rondel | **Rabbit Amulet** (relic: Night end, +3 Jade if 3+ of your stalls have a Midnight: trigger) | v1 | port | v1 Jade Rabbit Money. The moon rabbit keeps it in the Midnight family |
| Pact | **Kappa Favor** (spell: fulfill 2 needs of one guest; a Kappa joins the Parade) | v2 | adapt | v2 Fulfill Need spawned a Kappa. v3's Blessing kept the boon, dropped the Kappa and stays Monk |
| Pact | **Last Batch** (spell: fully restock every Stocked Stall; none can restock again tonight) | v2 | adapt | v2 Restock Vendor + Discontinued |
| Pact | **Tanuki Trick** (spell: +1 play now; a Tanuki arrives next turn) | v3 | adapt | v3 proposal (v2 sweep) |
| Pact | **Hairpin** (relic: Midnight comes earlier; −1 play each Night) | v1 | adapt | v1 Hairclip had the downside that v3's Midnight Bell dropped. A pact-flavoured Midnight Bell |
| Pact | **Harpoon** (spell: Close one of your stalls tonight; fulfill 1 need on a guest per beast on the street and in the Parade) | v1 | adapt | v1 Harpoon ("whale fulfil"). **Soften the weapon framing (2026-12-27):** a weapon aimed at guests clashes with "guests are honoured"; name TBD in the theme pass |
| Pact | **Old Umbrella** (relic: guests and stalls within 1 slot can't gain debuffs; at Midnight it joins the Parade as a beast) | v1 | adapt | v1 Strange Umbrella and its Umbrella Demon (the *kasa-obake*). v1's transform trigger was unfinished |
| Pact | **Wounded:** condition (an upside that switches on once Reputation is below its start) | v2 | adapt | v2 Peddler (Apothecary) acted only below max lives |
| Beasts | **Century Eggs** (Stocked Food: unvisited for 2 turns, an egg hatches a beast into the Parade) | v1 | adapt | v1 Mythical Breeder hatched a Cockatrice; hatch a v3 beast instead |
| Beasts | **Haunted Broom** (a stall adds a broom yokai to the Parade; its Encounters fulfill 2 of any need, then add 1 need to another guest) | v1 | adapt | v1 Whimsical Shack and Broom Demon, whose needs scaled with that night's guest count |
| Beasts | **Jade Flask** (relic: trap a beast; it leaves the street, +1 Jade) | v1 | adapt | v1 Jade Flask ("monsters get trapped for 1 money"); already in the design doc |
| Beasts | **Fireflies** (non-guest entity in Arriving: walks the route, +1 Joy to each guest it passes) | v1 | adapt | v1 Butterfly Farm spawned butterflies (1/2/3 Joy). Non-core |
| Beasts | **Charms** (Stocked Joy: the guest gets a charm: no Reputation loss if it drifts back, or always affords Fees, or ignores debuffs) | v1 | adapt | v1 Charm Workshop (Peace, Prosperity and Protection charms, i.e. *omamori*). Lets the Tamer take downsides safely. Could be Neutral |
| Beasts | Parade Deck, Parade Offering, Parade Scroll, Beast Call, Spirit Medium | v1, v2 | shipped | Ancestors: v1 Monster House, Four Souls Marble, Mystic Scroll and Pig Curse; v2 Summon Monster. **Parade Scroll vs Beast Call: overlap resolved (Pern Jie 2026-12-27).** Parade Scroll fixes one beast when placed, so it is predictable and run-long (it walks every Night, after Midnight). Beast Call rerolls on every cast and summons at once: tactical, 1 of 3. Verified in data: both draw 3 random offers from the same 6-beast pool; the Scroll's pick is then stored and added to the Parade each Night start (`parade_scroll_discover` on place, `parade_scroll_summon` on Night start) |
| Beasts | **Beast downsides** (Hanzaki, Baku; Kappa kept) | v3 | adapt | **Locked (Pern Jie 2026-12-27), in data 2026-12-28.** **Hanzaki:** if a guest's remaining needs exceed its Banish threshold (or it can't be Banished, like the Samurai), the Encounter still spends 1 Encounter and applies 1 Wet. **Baku:** its Encounter also applies 1 Lost (drowsy after it eats their dream). **Kappa:** kept as-is: it isn't in the Beast Call or Parade Scroll pool, and it exists purely as Pickles' downside. Done in the [Slice 1 plan checklist](slice-1-plan.md#live-data-tweaks-locked-2026-12-27) |
| Tradeoff | **Yakitori** (Stocked Food. **Aura (1):** adjacent stalls are **Smoky**: +1 Restock turn on Stocked Stalls, +1 Duration on Service Stalls) | v3 | adapt | **Backlog proposal, locked 2026-12-27 (Pern Jie); not in data.** A second stall-debuff aura beside Smelly Tofu (adjacent stalls −1 Fulfillment), so Blacksmith (immune to every status) has a real build-around role (see [Status-blocking](#status-blocking-steel--forge-decided)). Strong-flavours family. Needs a new Smoky status. Fee, Fulfillment, stock, rarity and pool not set (draft pool: Tamer, beside Smelly Tofu and Blacksmith) |
| Midnight | **Golden Rope** (relic: before Midnight, bind one guest; it fulfills 1 need of any kind each turn) | v1 | adapt | v1 Golden Rope (every 3 s). Strong, so Midnight-gated |
| Midnight | **Palm Fan** (relic: blow every guest on the street back into Arriving, once per Night) | v1 | adapt | v1 Leaf Fan (after 3 restocks). Re-key the trigger off Restock (Midnight or Banish). The Princess Iron Fan is in the Bull Demon King's household: an Ox tie |
| Midnight | **Mooncakes** tiering (Midnight Fulfillment ×2/×3/×4 by tier) | v1 | adapt | v1 scaled by tier; v3 is ×2 at every tier. A tuning lever |
| Banish | **Star Sword** (relic: a guest with 3+ debuffs is Banished) | v1 | adapt | v1 Stars Sword; the Taoist seven-star sword goes in flavour. Tone: a *poof*. **Soften the weapon framing (2026-12-27):** a weapon aimed at guests clashes with "guests are honoured"; name TBD in the theme pass |
| Banish | **Stone Lion** (relic: Banish a guest with a debuff within 1 slot, once per turn) | v1 | adapt | v1 Stone Guardian. The design doc already plans stone lions as a relic |
| Banish | **Sweep** (boss-tier relic: at Midnight, Banish every guest with exactly 1 need left) | v1 | adapt | v1 Grass Sword ("banish all units with 1 remaining need") |
| Banish | Sumo Ring, Pufferfish, Paper Offerings, Hanzaki | v1, v2 | shipped | v1 Dojo, Fugu Stall, Altar, Hanzaki. **Sumo Ring is the canonical Banish duel stall:** the rescued v1 Dojo duel had the same rule (2 guests enter; the one with fewer remaining needs is Banished), so it was cut as a duplicate (2026-12-27) |

**Suggested staging.** Starter kit: the Rondel (a 6-sign Act 1 version if needed), Kappa Favor, Last Batch, Hairpin, Charms, Fireflies. Second pool: the Nian arc, eggs and brooms, Banish relics.

**Rebalance & Rondel Design Note (Decided, Pern Jie 2026-12-27).**
- **Kept:** every reviewed Tamer mechanic: the Zodiac Rondel and Pact nudges, Nian → Happy Nian, Rabbit Amulet, Kappa Favor, Last Batch, Old Umbrella, Harpoon, "Wounded:", Century Eggs, Haunted Broom, Jade Flask, Fireflies, Charms, Palm Fan, Golden Rope, and Star Sword / Stone Lion / Sweep. The v1 Dojo duel, rescued into Banish in the review, turned out to be the same rule as the shipped Sumo Ring (`sumo_ring`), so it is cut as a duplicate (2026-12-27). Sumo Ring stays the canonical Banish duel: sumo is the more specific, visually iconic night-market activity.
- **Planned later pass:** the kit is getting crowded and messy, so it gets a dedicated **rebalance pass**, which also sorts out the exact mechanics of the **Zodiac Rondel** (the 12 signs, advance rules, how pacts nudge it) and the **Pact** cards (see Open questions 5 and 6). Until then, the rows above are a backlog, not a final kit.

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

| Pillar | Idea | Src | Status | Note |
|---|---|---|---|---|
| Reduce | **Calligraphy** (Joy, Fee 1: reduce the guest's needs by 1/2/3, at least 1 left) | v1 | port | v1 Calligraphy. Reduces, never fulfills |
| Reduce | **Temple Gate** (relic: each guest walking past has one need reduced by 1, once per guest, at least 1 left) | v1 | adapt | v1 Torii Gate. A torii is Shinto; the Zen temple gate (*sanmon*) fits the Monk framing |
| Reduce | **Lotus Pond** (Joy: Serve: +1/2/3 **Calm**; Calm: at turn start, reduce 1 random need, lose 1 stack) | v1 | adapt | v1 Lotus Garden and Zen ("reduces 1 random need every 5 s"). "Calm" avoids a clash with Zen Garden |
| Reduce | **Prayer Beads** (relic: guests within 1 slot who would gain a debuff gain Calm instead) | v1 | adapt | v1 Harmony Statue. A statue name would read as a worshipped figure. It counters Tamer-style downsides |
| Reduce | **Ascetic** (guest: needs halved at each stall visit) | v1, v3 | adapt | v1 Nymph (30/30 needs, halved); the design doc's Ascetic. An enemy-pool guest Monk reducers love |
| Empty | **Meditate** (fulfilled by passing the walkway tile in front of an empty slot) | v1 | adapt | v1 Monk guests had a Meditation need, met by standing on an empty build tile. The board already answers "the tile in front of this slot" |
| Empty | **Bamboo Grove** (Joy: Fulfillment +1 per empty slot in its lane) | v1 | adapt | v1 Bamboo Forest counted bamboo on the map. Counting empty slots is a v3 proposal |
| Empty | **Fruit Tree** (relic: Night end, +1 Reputation if 2+ slots are empty) | v1 | adapt | v1 Fruit Trees restored 1 health. The empty-slot gate is a v3 proposal |
| Empty | **Let Go** (hero action or card: discard a card to reduce a need by 1, or gain 1 Calm) | v3 | adapt | v3 proposal (v2 sweep). The card outlet. Renamed from Offer (Pern Jie 2026-12-27) |
| Convert | **Monk** → **Zen Master** (a guest who stays: all needs become Meditate, progress kept; once a Zen Master, guests within 1 step get fulfillment ×2) | v1, v2 | adapt | v1 Monk and Enlightened Monk (aura: nearby fulfillments doubled). Renamed from Enlightened Monk (Pern Jie 2026-12-27). v2 Daitengu's need collapse is the merge primitive. Monks stay **core** guests so Nights end cleanly |
| Convert | **Temple Stay** (Service: only guests with exactly 1 need left may enter; they leave their Coins as alms and stay as monks) | v1 | adapt | v1 Monastery ("claim remaining money and spawn a monk"). Name the activity, not the building |
| Convert | **Peaches** (Stocked, never restocks: Serve: all the guest's remaining needs become Joy, progress kept) | v1 | adapt | v1 Peach Garden. Need-merging on a stall |
| Convert | **Split Mirror** (boss-tier relic: guests Arrive split into one-need guests, Coins shared) | v1 | adapt | v1 Eight Mirror / Split Soul. It feeds Temple Stay and reducers. The v1 name is an imperial regalia object |
| Convert | **Followers** (a buff that copies itself to one adjacent guest each turn) | v1 | adapt | v1 Mystical Mask (a spreading status); the design doc's "belief that cultists spread", reframed. v1 also had an unused guest-fusion effect (merge several guests' needs into one). **Note (2026-12-27):** rather than adding a redundant second ticking positive status, fold it into **Calm spreading** (a card or relic that spreads Calm to adjacent guests), or repurpose it strictly for spreading the Monk's invitation to stay as a monk |
| Convert | **Spreading blessings** (unnamed: a guest's positive statuses spread from guest to guest; a guest catches the same status at most once per Night) | v3 | idea | v3 proposal, **logged for Pern Jie 2027-01-01, not designed or decided.** The once-per-Night guard keeps the spread from looping. Close to Followers (above): settle which one the Monk keeps in the theme pass |
| Karma | **Wooden Fish** (relic: overflow Fulfillment passes to a random guest within 2 slots that still has that need) | v1 | port | v1 Pagoda's Karmic Ripple (area grew by tier). Renamed Pagoda → Prayer Wheel in the review (freeing the Pagoda name for the Neutral uncapped-upgrade card), then **Prayer Wheel → Wooden Fish** (Pern Jie 2026-12-27): the wooden fish (*mokugyo*) is a Zen/Chan motif already in the Monk family, and its rhythmic ripple fits Karma overflow; the prayer wheel leaned Tibetan |
| Karma | **Karmic Vessel** (status: this guest's overflow goes to another guest) | v1 | adapt | v1 status. The carried, per-guest version of Wooden Fish |
| Karma | **Matchmaker** (Service, Cap 2, waits for 2 guests: the red thread of fate ties them, they become **Bonded** and share every fulfillment, rounded up) | v1 | adapt | v1 Tea Ceremony and Soulbound. Re-themed from Tea Ceremony (Pern Jie 2026-12-27): it ties into the red-thread motif (`prop_thread_spool.glb`) and avoids crowding Teahouse / Barley Tea / Tea Master. **Planned [Thematic Synergy Pair](#thematic-synergy-pairs) (2026-12-27):** the shared name with the placeholder Matchmaker guest (`matchmaker`, no skills, in no pool) is deliberate, a guest + stall pair around the red thread of fate, not an accidental clash. The exact split of mechanics between guest and stall is still to design (see [Spider / Silk](#spider--silk-decided), call 13) |
| Karma | **Pass It On** (spell: move 1 need from this guest to an adjacent guest) | v3 | adapt | v3 proposal (v2 sweep) |
| Karma | **Balance Stone** (relic: turn start, your lowest-Fulfillment stall +1, your highest −1) | v1 | adapt | v1 Comma Jewel (a regalia name). The middle way |
| Karma | **Karma** hero relic (counts Free serves and reductions each Night; pays out as shop discounts and free rerolls) | v1, v3 | adapt | Locked: Jade stays. v1 had Free Reroll and 50%-off Shop Discount statuses; the design doc adds shop weighting and bans |
| Free | **Rice Porridge** (Food, Free: serves only guests with 0 Coins or a debuff, Fulfillment ×2) | v1 | adapt | v1 Soup Kitchen. Temple congee, framed as hospitality |
| Free | Footbath, Zen Garden, Candied Fruit, Blessing | v1, v2 | shipped | Monk draft pool. **Footbath, Zen Garden and Candied Fruit are Tamer cards (tagged 2027-01-01, Pern Jie);** the name **Zen Garden** is reserved for a future Monk card (relieving negative thoughts), no rename now. Ancestors: v1 Fish Spa, Yoga Space, Candied Fruits, Nutritious; v2 Fulfill Need |
| Rebirth | **Magpie Bridge** (relic: a guest about to drift back returns to the street entry instead, once per guest) | v1 | port | v1 Magpie Bridge and Karma Reset; the design doc's "descended guests return to the start, once". The Naihe bridge works as flavour too |
| Rebirth | **Pure Land** (second realm; display name proposal **Lotus Lane**) | v3 | adapt | Locked. Layout above; reincarnation at its end |
| Stack | **Stacking buffs** (Calm, Savoring, Excited) and **transfer** (copy or move a guest's buffs) | v1, v2 | adapt | v1 had many stackable buffs (Excited, Savoring, Healthy, Parrying). Warm (the Cozy enhancement, 2027-01-02) is a stacking charge buff. v3's Refreshed is max 1. v2 copied all statuses onto clones |
| Stack | **Koi Pond** (Joy: Serve: +1/2/3 to the guest's next Joy fulfillment) | v1 | adapt | v1 Koi Pond (Happy Koi) |
| Fate | **Fate** (look at the next 3 Arriving guests and reorder them; expansion: a run-long Monk guest bag) | v1, v2 | adapt | v1's deck *was* the guest deck (bought guests, arrive-first/last ordering, one-Night Cameo guests); v2 grew a run-long bag |
| Fate | **Quiet Arrivals** (spell: the next 2 Arriving guests arrive with −1 need) | v2 | adapt | v2 Charm Next (a status waiting for the next arrival) |

**Suggested staging.** Starter kit: Calligraphy, Temple Gate, Lotus Pond, Temple Stay with Monk / Zen Master, Magpie Bridge, the Karma relic. Second pool: the Pure Land, Wooden Fish and Matchmaker (Bonded) karma, Fate, Split Mirror. Per [Core Design Principle 4](#core-design-principles), the empty-lane Meditate build and the relic-heavy Karma build are separate build paths (Monk relics still occupy slots).

**Review outcome and theme note (Decided, Pern Jie 2026-12-27).**
- **Kept:** every reviewed Monk mechanic: Calligraphy, Temple Gate, Lotus Pond / Calm, Prayer Beads, Ascetic, the Pure Land, Bamboo Grove, Fruit Tree, Let Go / hero power, Meditate and Monk → Zen Master, Temple Stay, Peaches, Split Mirror, Followers, Karmic Vessel, Balance Stone, Rice Porridge, Magpie Bridge, the Karma hero relic, Koi Pond and stackable buffs, Fate / Quiet Arrivals.
- **Re-themed:** the Karma overflow relic **Pagoda → Prayer Wheel → Wooden Fish** (the pagoda motif now belongs to the Neutral Pagoda card; Wooden Fish replaced Prayer Wheel in the audit), and **Tea Ceremony → Matchmaker** (red thread of fate; with the placeholder Matchmaker guest it is a planned [Thematic Synergy Pair](#thematic-synergy-pairs)).
- **Audit renames (2026-12-27):** Offer → **Let Go**, Enlightened Monk → **Zen Master**; Followers to fold into Calm spreading or the invitation to stay (see its row).
- **Planned later pass:** Monk's themes need a consolidation and rebalance pass (Pern Jie: "we need to review the themes later").

### Neutral and shared backlog

| Idea | Src | Status | Note |
|---|---|---|---|
| Enhancements: the **2027-01-02 set** (Common: Bargain, Express, Grand, Wholesale, Cozy; Rare: Premium, Lively, Fusion; Epic: Pop-up, Flagship) | v1, v3 | shipped | Approved 2027-01-02; all ten shipped 2027-01-02: the Commons (pass 1), the Rares (pass 2), the Epics (pass 3). Spec: [content-catalog.md](content-catalog.md#enhancements-10), rules: [guide-creating-enhancements.md](guide-creating-enhancements.md). It supersedes the v1 names (Artisan, Modest, Roomy, Snappy, Trendy, Bountiful, Exotic, Fresh) and retired the shipped Economical (strictly worse than Bargain) and Healthy (v1 Nutritious; cleansing stays the Monk's) |
| **Celestial** enhancement (+1/2/3 Fulfillment, Capacity set to 1) and its source stall, **Stargazing** | v1 | adapt | v1 Moon Well; "Moon" is reserved for Midnight effects. Renamed from Star Well (2026-12-27): the stall names the activity, not the structure |
| Gourd, Delivery | v1, v2 | shipped | Generic restock tools, now Neutral |
| **Bottomless Jar** (relic: adjacent Stocked Stalls have a 50% chance not to use stock) | v1 | adapt | v1 Recycling Station |
| **Roasted Chestnuts** (Common Stocked Food stall: Fee 1 · Fulfillment 0 · Stock 2 · Restock 2. "Serve: the guest gains 1 / 2 / 3 Snacking.") | v1 | shipped | v1 Popcorn Stand. **Slice 1.** **Locked and built 2026-12-31 (Pern Jie):** Neutral (both shops), Common, Stocked, Fulfillment 0 (it feeds no Food on the spot); tiers differ only in the Snacking granted. **Snacking** (guest buff, lasts the Night, stacks with no max, a repeat visit adds more): "Whenever this has Joy fulfilled, also fulfill 1 Food per stack." It fires on **every** Joy fulfillment above 0 (each hit of a multi-hit stall, each Fireworks burst, area Joy, spells; Spooked's 0 does not count) and adds **one** Food fulfillment of the current stacks through the shared fulfill path, so Numb −1 applies once (1 stack + Numb gives nothing), Refreshed doubles it and per-hit triggers see it; excess over the remaining Food is wasted. Beasts cannot gain it. The earlier "Joy is **next** fulfilled" wording ([call 16](#open-design-calls-living-checklist)) is superseded by this lock; it still combos with Fireworks in Slice 1, and later with Toys and Prawn Fishing. **Design note:** Food never gives Joy today, and a future card that gives Joy on Food fulfillment still can't loop with Snacking: the engine rule "a skill can't fire again from something it caused itself" is built (2026-12-31), so that Joy doesn't re-fire the same guest's Snacking. See its [catalog row](content-catalog.md#common-12-shopable-5-each) |
| **Rice Wine** (Food: Fulfillment +1 per serve, max 5; resets on restock) | v1 | adapt | v1 Wine Bar. Pairs with the Drunkard |
| **Cameo** keyword (a card or guest that leaves after one Night) | v1 | adapt | v1 keyword. An **optional, later** keyword for temporary event cards. **Not** an Imp label: Imp cards stay in the deck (see the Imp rule). Needs a glossary call if adopted |
| Bosses: **Snow Witch** (all stalls Fulfillment 1; Snow Oni minions leave −1 miasma), **Giant Octopus** (swallows the Arriving queue, then releases guests at its own current position as it progresses down the street, ferrying them past the early stalls), **Bamboo** (guests arrive poorer, then richer; minions raise Fees), **Imperial Envoy** (visits only Fee 3+ stalls; nearby guests can't enter stalls) | v1 | adapt | v1 Snow Witch, Angry Octopus, Bamboo and the Jade Emperor's mechanics (the deity itself is cut). **Decided (2026-12-27):** keep all four; names may be revisited (the Bamboo boss needn't stay bamboo-themed unless it ties to a bamboo motif, e.g. Bamboo Grove). See the boss notes below |
| **Pagoda** (flagship rulebreaker stall: **no upgrade cap**; each upgrade adds a roof tier, so it stacks higher and higher on the 3D board) | v3 | adapt | v3 proposal, **Decided (Pern Jie 2026-12-27)**. v3 shows card level as physical roof tiers, so the uncapped upgrades are visible (like Slay the Spire's Searing Blow). Takes the name freed when the Monk's Karma relic was renamed (now Wooden Fish). Check the name against the stall naming rule (a structure name) in the theme pass. See the Pagoda design note below |
| **Treasure Hall** (scales with the number of relics on the board) | v1 | adapt | Rescued from Discarded for later (Pern Jie 2026-12-27). **Its own card, not an enhancement payoff (Pern Jie 2027-01-01):** it stays Neutral while Bao Shop and Lanterns moved to the [Hustler backlog](#hustler-1-starter-night-market-tycoon). Treasure Hall is a placeholder v1 name: rename on port (Hall breaks the Naming Standard) |
| Guests not yet in the design doc: **Photographer** (a photo need; makes a stall Published), **Martial Artist** (3 Parrying), **Patron** (restores Reputation when served) | v1 | adapt | Most other v1 guests already sit in the design doc's content pools. Patron was Kuroshin (tone rename, 2026-12-27) |
| **Unnamed relic: borrow a stall's Serve** (on play, pick a stall card in hand; the relic applies that stall's Serve effect directly to guests in some form) | v3 | idea | v3 proposal, **logged for Pern Jie 2026-12-31, not designed or decided.** Aim: emergent synergies from reusing Serve effects off-stall. Open: what "in some form" means (which guests, how often, whether the card is used up or stays in hand), and how Serve effects that assume a stall and its Fee, Stock or Capacity behave without one. Expect more edge cases. **Pern Jie 2026-12-31:** only valid stall cards can be picked, meaning ones whose Serve effect works on a guest without needing the stall behind it (its Fee, Stock or seat) |

**Archetype golden payoffs (ideas, logged for Pern Jie 2026-12-31; not designed or decided).** The payoff card a build drafts toward. Guidelines: it scales off the archetype's own resource with no cap; it does almost nothing outside its archetype (narrow, so never strictly better than another card); it is Rare or Epic and a spectacle when it fires. True infinite loops can't happen (a skill can't re-fire from its own effects), so "broken" means unbounded scaling across turns and Nights, or copies of copies. **Decided (Pern Jie 2026-12-31): the shop never weights offers toward an archetype the player is building;** finding the synergies is the point. To design an archetype, work through the checklist in [guide-designing-archetypes.md](guide-designing-archetypes.md).
- **Restock: Treasure Bowl** (聚宝盆): whenever a stall within 1 tile restocks, it restocks again (doubles, not loops).
- **Beasts: Hyakki Yagyō** (the Night Parade of a Hundred Demons): Beasts fulfill 1 of each guest's needs as they walk past.
- **Big money: Caishen's Shrine** (the God of Wealth): a stall whose Fulfillment equals the guest's Coins, no cap. Coins still never become Jade.
- **AoE: Lantern Festival:** area effects also count as a Serve, so "Serve:" triggers fire on every guest hit.
- **Statuses: Double Happiness** (囍, relic): whenever a guest gains a status, they gain it twice (good and bad).
- **Midnight: Second Midnight:** when the Parade ends, every Midnight effect fires again.
- **Monk: the one-stall build** (Way of Emptiness). Needs all four: a stall that serves any need, enough seats (Crowd/Bulk or Pagoda tiers), a way to pull guests to it (e.g. **Bamboo Flute**: guests in a lane are drawn to its highest-tier stall), and a payoff for empty slots (e.g. +Fulfillment per empty slot in its lane). Should be hard to assemble.
- Other copy/double ideas: **Woodblock Print** (spell: add a Cameo copy of a card in hand; pairs with the borrow-a-Serve relic), **Echo Bell** (relic: the first Serve each turn at an adjacent stall resolves twice), **upgrade spread** (when this stall upgrades, adjacent stalls do too; pairs with Pagoda).

**Boss notes (2026-12-27).**
- **Imperial Envoy and Snow Witch stay in the backlog.** Monitor and plan hero counterplay as the full stall and relic pool is built out: Fee 3+ access for the Envoy; multi-hit, reduction and Banish tools for the Snow Witch. They are build-check bosses in the Slay the Spire sense, so judge them against the final planned pool, not today's 24 stalls.
- **Giant Octopus (clarified):** it swallows the Arriving queue and releases guests at its own current position as it progresses down the street, so the guests it ferries skip the early stalls.

**Pagoda design note (2026-12-27).**
- **Elegant single-axis scaling** ([Core Design Principle 2](#core-design-principles)): it stays the uncapped roof-stacking rulebreaker, with no multi-axis clauses like "Capacity +1 every 3 tiers". Like Searing Blow, it scales high on one axis and needs other tools to shine.
- **Upgrades should carry across Nights** for the true Searing Blow feel. Cards otherwise reset to their printed tier each Night, so this is a deliberate exception.
- **Redesign the roof-stacking proportions** so tiers stack more gracefully instead of shrinking from large to small too quickly, and so a tall Pagoda doesn't block the lanes behind it (e.g. slimmer stacked eaves). Find a way that keeps the stacking visible.
- This is a design note, not card text.

### Future guest ideas (unbuilt)

**Unbuilt, not decided.** A catalogue of guest ideas for future slices, so they aren't lost. Nothing here is in `data/` or scheduled; each still needs a design pass against the [Core Design Principles](#core-design-principles) and the tone rules ("spirits are guests to be honoured", `docs/design-doc.md`). Mechanics are quoted from their source; where the source states no puzzle, the cell says so.

**Proposed for later slices**

| Idea | Mechanic | Puzzle / notes |
|---|---|---|
| **Merchant** | Consumes 2 Stock per visit | Supersedes the design doc's Cowherder ("consumes 2 each time") and the Glutton idea, because it fits any Stocked stall, not only Food (Paper Offerings is Stocked and serves any need). Not the Merchant guest built and replaced on 2026-12-28 (that one paid double Fees; see the [Noble](#hustler-1-starter-night-market-tycoon) row). No puzzle written yet |
| **Tax Collector** | Gains 1 Coin every turn (design doc tier 2) | No puzzle stated in the design doc |
| **Beggar** | 0 Coins ("has no money", design doc tier 2) | **Tone review flag:** the design doc's Content to review asks whether a Beggar fits "guests are honoured". No puzzle stated. The summoned Cat already plays the 0-Coin role (non-core) |

**From `docs/design-doc.md` (guests: tier 2)**

| Idea | Mechanic (as written) | Puzzle / notes |
|---|---|---|
| Cowherder (variant: Pet dog) | Consumes 2 each time | Superseded by the Merchant idea above |
| Hopper (variant: Stargazer) | On Midnight, needs are doubled | No puzzle stated |
| Mushroom (variant: Medium: wandering ghost) | Spawns a smaller spirit at every stall visited | No puzzle stated |
| Ascetic | Needs are halved at every stall visit | Also in the [Monk backlog](#monk-3-the-way-of-emptiness) (Reduce: an enemy-pool guest Monk reducers love) |
| Scholar (variant listed as "Merchant") | Needs fill faster at upgraded stalls | No puzzle stated. The design doc's "Merchant" variant is unrelated to the Merchant idea above |
| Sumo | Takes up 2 capacity | No puzzle stated. Name overlaps the shipped Sumo Ring stall |
| Geisha (variant: Musician) | While present, the store is slower | Partly covered: the Elder doubles service time (design doc build status: Partial) |
| Summoner (variant: Herald) | Guests arrive faster | Partly covered: the Lantern Bearer (Partial) |

**From `docs/design-doc.md` (guests: tier 3 and up)**

| Idea | Mechanic (as written) | Puzzle / notes |
|---|---|---|
| Judge Yanluo | Shuts down the first stall with 1 Fulfillment or less | **Tone:** keep him dignified, a visiting official rather than a joke (design doc Content to review) |
| Imperial emissaries (朝使) | Seek increasingly higher-value stalls | No puzzle stated. Compare the backlog boss Imperial Envoy ([Neutral backlog](#neutral-and-shared-backlog): Fee 3+ access) |
| Heavenly maiden | Resets all surrounding needs | No puzzle stated |
| No-Face | Adds 1 hunger every turn | No puzzle stated. **Name:** "No-Face" is a well-known film character; needs an original name before it is built |
| Ancestor | Needs fulfilled for nearby units go to this unit instead | **Tone:** ancestor spirits are honoured visitors (design doc) |
| Exorcist | Visited stall is cursed for 2 turns (tune) | The Closed status exists for it to use (design doc build status) |
| Plaguebearer | Stall's stock is poisoned and has 0 Fulfillment until the next restock | No puzzle stated |

**From `docs/design-doc.md` (sprites and one-liners)**

- **Sprites** (no puzzles stated): Critic (evolves into Village elder; reduces capacity if 1 or less), Gourmand (food; refining taste), Inspector (Asura; inspects a need), Oni (after a visit, removes an enhancement), Snake (Naga; poisons stock), Iwana bōzu (joy; makes surroundings wet), Pandaman (no ability), Leech (steals 1 need from each unit in the queue), Keukegen (+1 need to the next unit). **Names:** the design doc's "Toriko / chef" evolution and "Pandaman" name existing manga characters; rename them before building
- **One-liners** (no mechanics beyond the line): a guest that Banishes itself to become a smaller Kuro; a guest that destroys itself if not fulfilled after a while; spawn babies on fulfil (partly covered by the Monkey King's clones); Corrupted monk ("every X turns, reset 1"); Claustrophobia (if there are stalls on both sides, gain a need); werewolf, partygoers, followers, cultists (names only)
- **Already in the [Neutral backlog](#neutral-and-shared-backlog):** Photographer, Martial Artist, Patron (v1 guests not in the design doc)

### Draft pool mapping (DRAFT, not wired)

**Partly wired (2026-12-28).** The heading keeps its old name so links stay stable. Tagged 2026-12-28: the **Hustler** row (Unagi, Vine Basket, plus Oden, Red Envelope, Beckoning Cat and Festival Drum, shipped 2026-12-28) and the **Tamer** cards that need beasts to work (Pickles, Parade Deck, Spirit Medium, Parade Offering, Parade Scroll, Beast Call). **Tagged 2027-01-01 (Pern Jie):** the rest of the Tamer column, plus Footbath, Zen Garden and Candied Fruit (drafted Monk), Shadow Puppets and Weaver's Shuttle (drafted Neutral): every stall in `data/stalls/tamer/`, Midnight Bell and Weaver's Shuttle are Tamer. The Hustler shop now holds 7 stalls (its 6 plus Roasted Chestnuts) and no common Joy stall, which `tools/validate_data.py` ("Hero shop pools") reports as a warning. The table below is the draft as written, not the live tags (see [Implementation status](#implementation-status-verified)).

This is a starting draft for when `hero_id` gets used. It maps existing cards to **Neutral**, **Hustler**, **Tamer** or **Monk** by what the mechanic does today. Moving a card means setting its `hero_id` (and optionally its folder).

| Pool | Stalls | Relics | Spells | Enhancements |
|---|---|---|---|---|
| **Neutral** | Barley Tea, Stone Stacking (starters); Shadow Puppets (pure adjacency); Roasted Chestnuts (Snacking, built 2026-12-31) | Weaver's Shuttle, Money Toad (positional Coin top-up, built 2026-12-31), Gourd (restock tool) | Roof Raising, Delivery (restock tool) | Bargain, Express, Grand, Wholesale, Cozy (shipped 2027-01-02) |
| **Hustler** | Unagi (restock ramp); Festival Drum (AoE Coin pump, built 2026-12-28) | Vine Basket (restock card draw: first Restock each turn draws 1 card); Beckoning Cat (Rare Coin pump, built 2026-12-28). Money Toad (the Coin top-up that replaced Lucky Frog, 2026-12-31) stays Neutral | — | — |
| **Tamer** | Pickles, Red Bean, Smelly Tofu, Spicy Skewers, Paper Boats, Ghost Stories, Teahouse, Mooncakes, Mochi, Moon Terrace, Silk Market, Parade Deck, Spirit Medium, Sumo Ring, Pufferfish, Paper Offerings, Blacksmith | Parade Offering, Parade Scroll, Midnight Bell | Beast Call | — |
| **Monk** | Footbath, Zen Garden, Candied Fruit (a finisher reduces what's left) | — | Blessing (fulfill a need) | — (Healthy, the cleanse enhancement, retired 2027-01-02) |

Notes on the draft:
- **Restock moved (2026-12-27).** Restock is no longer a Tamer pillar. Generic tools (Gourd, Delivery) are Neutral. Engines (Vine Basket, Unagi) are Hustler. Beast-linked restock (Pickles, Paper Offerings; Akashita is a beast) stays Tamer.
- **Hustler is still the biggest gap.** Restock gives it 1 stall and 1 relic. None of its other pillars (Feng Shui, Jade, Coins, festival games, staff) has a player card. The `grant_tokens` (Jade) effect exists, but no content uses it (`src/skill_effects/grant_tokens_effect.gd`). The only Joy AoE is the enemy-side Cat. See the Hustler starter kit.
- **Tamer holds 17 of 22 shopable stalls.** If pools are wired as drafted, the Monk shop would offer 4 stalls (3 Monk + Shadow Puppets) and the Hustler shop 2 (Unagi + Shadow Puppets). Wire pools **after** each hero has 6 or more cards of its own.
- **Free stalls sit with Tamer today** (Paper Boats, Pickles, Paper Offerings, Moon Terrace). Free is a Monk pillar. Their Free is incidental to a Tamer tradeoff, so they stay Tamer. Monk "Free" *payoffs* (karma, rewards for Free serves) should be Monk-only.
- **Zen Garden** (`zen_garden`) rewards debuffs, which is a Tamer tradeoff *payoff*. Under the Zen Garden name (applied 2026-12-27), it reads as Monk: calm for the troubled. **Resolved 2027-01-01 (Pern Jie):** the card is Tamer; the name Zen Garden is reserved for a future Monk card (relieving negative thoughts), with no rename now.

---

## Legacy Sweep Summary (v1 `tofu` & v2 `tofu2` → v3)

Both legacy repos have now been swept: v1 by a full read of its assets and effect scripts, v2 by the earlier v2 sweep report. **Everything worth keeping is in the hero backlogs above or listed here. Both old repos can be safely forgotten.**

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
- **Neutral:** **Pagoda** added as a flagship uncapped-upgrade rulebreaker. **Bao Shop, Treasure Hall and Lanterns** (v1 Lantern Stall) rescued for later (once v3 has 6+ enhancements). **Event Nights discarded for now.** Bottomless Jar, Roasted Chestnuts, Rice Wine, Cameo (optional, later), the eight enhancements + Celestial and its source stall (now Stargazing), all four bosses and the three guests are kept. Walk Backwards stays discarded.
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
- **Roasted Chestnuts** stays on Joy: it combos with Fireworks in Slice 1, and with Toys and Prawn Fishing later. "Combos with Sushi" was a misspeak ([call 16](#open-design-calls-living-checklist), closed). Its stall type and stats were locked and built on 2026-12-31 (Pern Jie; see its [Neutral backlog row](#neutral-and-shared-backlog)).
- **Fortune Slips reworked** into an *omikuji* Good Fortune / Bad Fortune draw (50/75/100% Good: +2 Coins and +1 Fulfillment; otherwise Bad: 2 Bewitched), so it no longer shares Lion Dance's Coin-pump job.
- **Yakitori** added as a backlog proposal: a second stall-debuff aura (Smoky: +1 Restock turn / +1 Duration) beside Smelly Tofu, giving Blacksmith a real build-around role.
- **Vine Basket rework:** "+1 card play" is cut; it becomes "First Restock each turn: draw 1 card", ending its overlap with Weaver's Shuttle. Implemented 2026-12-28.
- **Parade Scroll vs Beast Call:** overlap resolved. The Scroll fixes a beast at placement (predictable, run-long, after Midnight); Beast Call rerolls every cast (immediate, tactical, 1 of 3).
- **Beast downsides:** Hanzaki spends 1 Encounter and applies 1 Wet when a guest's remaining needs exceed its Banish threshold; Baku also applies 1 Lost. Kappa is kept as-is (purely Pickles' downside, in no beast pool). Implemented 2026-12-28 ([call 7](#open-design-calls-living-checklist), decided).

### Keep / Port

Details are in each hero's backlog.

- **Hustler:**
  - **Coins:** Beckoning Cat (v1; Rare relic, +1 Coin, summons excluded, built 2026-12-28), Red Envelopes (v3; flagged for a rename), Red Envelope (new; relic, built 2026-12-28), Festival Drum (v3 Lion Dance, re-themed; Rare Joy stall, built 2026-12-28), Fortune Slips (v1; reworked 2026-12-27 into a Good / Bad Fortune draw), Noble (v1; built 2026-12-28, replacing the Merchant). Lucky Mallet (v1) was cut (2026-12-27) as a duplicate of Beckoning Cat
  - **Coin-scaling stalls:** Portraits, Palm Reading, Hotpot, Banquet, Sushi, Oden, Private Show (all v1). Sushi shipped 2026-12-29 as a fixed-price multi-hit course (Fee 2 per visit), so it no longer scales with Coins
  - **Festival games:** Ring Toss (v1 Slot Machine), Prawn Fishing (v1), Toys (v1), Fireworks (v1; now a periodic AoE relic), Conch (v1), Tour Group (v1; category TBD), Street Opera (v1)
  - **Feng Shui:** Compass (v3), Lucky Mirror (v1), Dumplings (v1). Rearrange (v1) was cut (2026-12-27)
  - **Restock:** Supply Cart, Noodles, Matcha (all v1)
  - **Imps** (formerly Staff; played onto a stall for the Night, the card stays in the deck): Barker (built 2027-01-01); Greeter, Grand Opening (v1 contracts), Cook, Runner, Cashier (v3), all open as Imps (they change numbers); Extra Hands stays a Spell
  - **Jade from triggers:** Merchant Seal (v1 Billboard; placeholder mystical name, alt Golden Abacus)
  - **Shop:** Treasure Ship bundles (v2 Wholesale), linear rerolls (v1, v2), Hold (v1), Gift Wrap (v1), a fifth offer (v2), Sell Back (v1), Interest (v1, v2)
- **Tamer:**
  - **Rondel:** the Zodiac Rondel and Pact nudges (v3), the Nian → Happy Nian arc and the New Year choice (v1), Sign heralds (v3), Rabbit Amulet (v1)
  - **Pacts:** Kappa Favor and Last Batch (v2), Tanuki Trick (v3), Hairpin, Harpoon and Old Umbrella (v1), the Wounded: condition (v2)
  - **Beasts and the Parade:** Century Eggs, Haunted Broom, Jade Flask, Fireflies, Charms (all v1)
  - **Midnight:** Golden Rope, Palm Fan, Mooncakes tiering (all v1)
  - **Banish:** Star Sword, Stone Lion, Sweep (all v1; Star Sword's weapon framing to soften). The v1 Dojo duel is already covered by the shipped Sumo Ring (cut as a duplicate)
  - *Rebalance pass pending* (see the Tamer Rebalance & Rondel Design Note)
- **Monk:**
  - **Reduction:** Calligraphy, Temple Gate, Lotus Pond and Calm, Prayer Beads, Ascetic (all v1)
  - **Meditation and conversion:** Meditate, Monk → Zen Master (v1 Enlightened Monk), Temple Stay, Peaches, Split Mirror, Followers (all v1; Followers to fold into Calm spreading or the invitation to stay), need-merging (v2 Daitengu)
  - **Empty slots:** Bamboo Grove, Fruit Tree (v1), Let Go / hero power (v3)
  - **Karma:** Wooden Fish (v1 Pagoda's Karmic Ripple), Karmic Vessel, Matchmaker and Bonded (v1 Tea Ceremony and Soulbound; a planned Thematic Synergy Pair with the Matchmaker guest), Balance Stone, Rice Porridge (all v1), Pass It On (v3)
  - **Rebirth:** Magpie Bridge (v1), the Pure Land (v3)
  - **Fate:** the guest deck (v1), the run-long bag and next-arrival statuses (v2 Charm Next, as Quiet Arrivals)
  - **Buffs:** stackable buffs (v1), status copy (v2), Koi Pond (v1)
  - **Shop:** the Karma hero relic's discount and free-reroll statuses (v1)
  - *Theme consolidation and rebalance pass pending* (see the Monk review note)
- **Neutral:**
  - **Enhancements:** eight from v1 (already in the design doc); Celestial and its source stall Stargazing (v1 Moon Well)
  - **Enhancement payoffs (later: once v3 has 6+ enhancements; Hustler since 2027-01-01):** Bao Shop (eats enhancements), Lanterns (v1 Lantern Stall; grants lanterns, i.e. enhancements) (both v1; Bao Shop renames on port)
  - **Treasure Hall** (scales with relics on the board; v1; Neutral, its own card, not an enhancement payoff; renames on port)
  - **Stalls and relics:** Bottomless Jar, Roasted Chestnuts (built 2026-12-31), Rice Wine (all v1)
  - **Rulebreaker:** Pagoda (v3; uncapped single-axis upgrades stacking roof tiers, carried across Nights)
  - **Systems:** the Cameo keyword (v1; optional, later, for temporary event cards)
  - **Bosses:** Snow Witch, Giant Octopus (releases swallowed guests at its own position), Bamboo, Imperial Envoy (all v1; all four kept, names may be revisited)
  - **Guests:** Photographer, Martial Artist, Patron (v1 Kuroshin)
- **Already renamed or adapted into v3** (lineage only; nothing to do):
  - **Stalls:** Ghost Stories (v1 and v2 Ancient Theatre), Blacksmith (v1 Katana Workshop, v2 Blacksmith), Mooncakes, Pickles, Red Bean, Smelly Tofu (v1, v2), Spicy Skewers (v1 and v2 Rice Cake), Paper Boats (v1 and v2 Water Puppets), Zen Garden (v1 Yoga Space, v2 Onsen), Footbath (v1 Fish Spa), Pufferfish (v1 Fugu Stall), Unagi (v1 Grilled Eels), Silk Market (v1), Mochi (v1 Moon Mochi), Candied Fruit (v1 Candied Fruits), Sumo Ring (v1 Dojo), Shadow Puppets (v1), Paper Offerings (v1 Altar), Parade Deck (v1 Monster House), Teahouse (v2 Rest Pavilion), Barley Tea and Stone Stacking (v2 starters)
  - **Relics and spells:** Parade Scroll (v1 Mystic Scroll), Gourd (v1 Red Gourd, v2 Gourd), Vine Basket (v1, v2), Midnight Bell (v1 Hairclip), Parade Offering (v1 Four Souls Marble), Money Toad (replaced Lucky Frog, itself v1 Frog Statue, 2026-12-31), Beast Call (v2 Summon Monster), Blessing (v2 Fulfill Need), Delivery (v2 Restock Vendor)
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
- v1 Vine Basket (first restock instant)
- v2 Pickle Stand (identical tiers)

**Rejected mechanics**
- Stunned (v1, v2): Lost covers movement disruption, and v2's timing was buggy.
- v1 slows (Slowed, Lulled, Bombed, Rubik's Cube, Windchimes): speed tweaks read as noise in a turn game. Wet and Lost own routing.
- v2 Wet as slower service, pulsing Smelly, one-shot Tingling, flat Testy, Rowdy eviction: v3's versions are sharper (v2 sweep).
- v2 Fulfill Need's double randomness (random guest *and* random need): pick the guest; Kappa Favor keeps the pact.
- Event Nights (v1 Guest, Event and Boss days, and the design doc's one-line "Special events, which are fun"; the v1 event ideas were a choice between Nights of a free reroll or a discount, moving stalls, a beast, New Year, a Merchant, a photographer): **discarded for now** (Pern Jie 2026-12-27), alongside the Duplicate event below. Parts live on elsewhere: the New Year choice is a Tamer Rondel mechanic, the Merchant an unbuilt guest idea ([Future guest ideas](#future-guest-ideas-unbuilt); the Merchant guest built on 2026-12-28 was replaced by the Noble), the Photographer a Neutral guest.
- v1 Duplicate event (double or halve your Jade; copy or remove a stall): an all-or-nothing gamble.
- v1 Dojo duel (2 guests enter; the one with fewer remaining needs is Banished): rescued in the review, then **cut as a duplicate** (2026-12-27). The shipped Sumo Ring (`sumo_ring`) has the same rule and stays the canonical Banish duel stall.
- v1 Reminiscing (Mushroom World: walk backwards): Lost covers it.
- Rearrange (v1 paid to move vendors, and had a "Moving" event): **cut** (Pern Jie 2026-12-27). It came from a game where stall placements stayed fixed across levels; v3 places every stall fresh each Night, so moving one is useless.
- Lucky Mallet (v1 Magic Mallet; Hustler relic: guests within 1 slot gain +1 Coin each turn): **cut** (Pern Jie 2026-12-27). It duplicated Beckoning Cat as a Coin-pump relic (Core Design Principle 6: no duplicate job).
- v1 Seaweed Snack (Prepared Palate), Tipsy, Messy, Bento Service and the enhancement side-effects (Queasy, Unwinding): vague or no v3 hook. The design doc's status table still parks Queasy and Unwinding.
- v1 Scary Grove (spreading vines that spook): terrain spread doesn't fit fixed slots.
- v1 Baby Dragon (a starting penalty that resets nearby needs): the design doc's Heavenly Maiden covers need resets.

**Rejected for tone or content rules**
- v1 Jade Emperor boss and Jade Dragon: a worshipped deity on screen (content guidelines). The mechanics are kept as the Imperial Envoy.
- v1 Exile Gate (remove guests with no Coins) and Scroll Archive (take a guest's remaining Coins): they punish poor guests ("guests are honoured").
- v1 Slot Machine framing: no gambling. The mechanic is kept as Ring Toss.
- v1 Corrupted Monk enemy: breaks the Monk framing.
- v1 Pig Curse ("becomes a pig"): it mocks a guest. Its rule shipped as Trance.
- v1 names Torii Gate, Eight Mirror, Grass Sword and Comma Jewel: Shinto and imperial-regalia sacred objects. The mechanics are kept under plain names.
- v1 Cockatrice and Weretiger: Western creatures. Weretiger's rule is parked in the design doc as Hopper.
- v1 off-theme names (Escape Room, Nap Pods, Hot Dog Stand, Art Gallery, Lounge, Wine Bar, Bubble Tea Mascot, Billboard): their mechanics are kept above under new names, or dropped. Billboard's mechanic is now the **Merchant Seal** relic (placeholder name).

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
15. **Smaller calls.** Charms: Tamer or Neutral? Should Zen Garden move toward v2's Onsen (a Fulfillment-0 floor with a big debuff bonus)? **Decided (Pern Jie 2026-12-27):** Event Nights are discarded for now (see Discarded / Left Behind); all four v1 bosses are kept (Snow Witch, Giant Octopus, Bamboo, Imperial Envoy), and their names may be revisited (e.g. Bamboo).
16. **Design doc follow-ups (outside this doc).** The build-status "Rice cake → Mochi" row (in v1 and v2, Rice Cake was the Tingling stall, so it's Spicy Skewers), the Monk Frog "cults/poverty" row, and the hero tables that still list Angry Bull first.
17. **Planned later passes (Decided, Pern Jie 2026-12-27; scheduled work, not open questions).** A **Tamer rebalance pass** that also fixes the exact Zodiac Rondel and Pact mechanics (items 5 and 6); a **Monk theme consolidation and rebalance pass**; and a **theme review** across the heroes, covering placeholder names (Merchant Seal, Bao Shop, Treasure Hall), softer names for Star Sword and Harpoon, the Bamboo boss's theme, Tour Group's category, and the split of mechanics in the Matchmaker guest + stall [Thematic Synergy Pair](#thematic-synergy-pairs).

---

## Naming convention

This follows `docs/design-doc.md:61` strictly.

1. **Use the real word only when it is widely recognizable and pronounceable:** takoyaki, sumo, satay, mochi, kappa, qilin, sake, zazen, tanuki, tengu, baku.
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

**Still outside the standard (not renamed; flagged for a later call):** Weaver's Shuttle, Parade Offering, Roof Raising, Tea Master, Lantern Bearer, Cat Lady, Spider Lady, Nine-Tailed Fox, Monkey King, Vine Basket, Stone Stacking, Paper Boats, Shadow Puppets. All are already 2 words (or a hyphenated creature name) with no structure suffix; they're listed because they read as phrases or titles rather than plain nouns. Creature names (Nine-Tailed Fox, Monkey King) are covered by rule 4 and are likely fine as they are.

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
  - **Vine Basket** is borderline mundane: it needs mystical flavour ("a basket that never empties"), or a rename. Its rework (First Restock each turn: draw 1 card; shipped 2026-12-28) suits "a basket that never empties"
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
| **Moon / Midnight** (Tamer) | Midnight timing and payoffs | Mooncakes, Moon Terrace, Mochi, Silk Market, Teahouse (closes), Midnight Bell; Red Bean pulls Midnight earlier | Reserve "Moon/Moonlit" for Midnight effects (Moonlit Offering broke this; renamed Parade Offering 2026-12-27) |
| **Sent on its way** (Tamer) | Banish | Sumo Ring, Pufferfish, Hanzaki, Paper Offerings (payoff); Samurai (immune) | Tone: a playful *poof*, never harm (glossary) |
| **Harvest & porters** (Hustler / Neutral) | Restock | Gourd, Delivery (Neutral); Vine Basket, Unagi (Hustler); Peddler (enemy) | Restock left the Tamer pillars (2026-12-27). Beast-linked restock stays Tamer: Pickles (Kappa), Akashita, Paper Offerings (Banish payoff) |
| **Strong flavours** (Tamer tradeoffs) | Big Fulfillment plus a debuff | Smelly Tofu (Smelly), Spicy Skewers (Numb), Ghost Stories (Spooked) | Planned: Yakitori (Smoky stall aura; backlog, 2026-12-27) |
| **Steel / Forge** | Status-blocking | Blacksmith (stall), Samurai (guest) | See below. "Forge" is reserved here, so the upgrade spell was renamed Roof Raising (`roof_raising`, applied 2026-12-27) |
| **Water, where intuitive** | Wet | Paper Boats, Akashita | Not forced. See below. Hanzaki (giant salamander) applies 1 Wet on a failed Banish (in data 2026-12-28) |
| **Bath, steam, herbal** | Cleanse | Footbath, Baku (the dream-eater) | Not incense (reserved) |
| **Incense** | *(reserved)* | none | Reserved for its own future spirit/Monk theme |
| **Spider & silk** | Midnight need-switch | Spider Lady, Silk Market (and Tengu's swaps) | See below; also a [Thematic Synergy Pair](#thematic-synergy-pairs) |
| **Fox fire & dance** | Bewitched | Nine-Tailed Fox, Dancer, Red Bean | Red Bean framing: the sweet aroma lures the next guest in early |
| **Trickster** | Lost | Tanuki | Baku's drowsy 1 Lost (in data 2026-12-28) |
| **Ghost stories** | Spooked | Ghost Stories | |
| **Fortune** (Hustler) | Coins, Jade, chance | Qilin (Coins); Money Toad (Neutral relic: the Jin Chan tops up a guest 1 Coin short of a Fee, shipped 2026-12-31); `grant_tokens` (unused) | Needs content: see the [Hustler backlog](#hustler-1-starter-night-market-tycoon) |
| **Spectacle** (Hustler) | Joy AoE | Cat (enemy-side pet) | Player content: Festival Drum (AoE Coins on Serve, shipped 2026-12-28), Fireworks (every 3 turns, 1 Joy to every guest within 1 tile, shipped 2026-12-30) and Conch (areas and auras reach 1 tile further, shipped 2026-12-30). Every Spectacle area is the shared grid radius around the card's own slot and crosses lanes (Pern Jie 2026-12-30). **Conch is Neutral** (Pern Jie 2026-12-30), so the family's amplifier also feeds the Tamer's auras (Moon Terrace's Moonlit, Smelly Tofu's Smelly) and widens the guests' areas (Cat, Dancer); more AoE synergies are planned later |
| **Stillness** (Monk) | Free service, reduce needs, calm | Stone Stacking, Blessing, Candied Fruit; Free stalls | |
| **Processions & heralds** | Summon | Cat Lady, Lantern Bearer, Monkey King clones | Lantern is the setting and the UI; avoid more lantern-named cards (exception: the backlog Lanterns, whose lanterns *are* the enhancements) |
| **Market opening** | Bonus plays | Weaver's Shuttle (was Loom). Vine Basket left this family when its card-draw rework shipped (2026-12-28) | |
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
- **Matchmaker guest + Matchmaker (red-thread) stall** (planned): a guest + stall pair built around the red thread of fate (see the Monk [Matchmaker row](#monk-3-the-way-of-emptiness) and [Spider / Silk](#spider--silk-decided)). The exact split of mechanics between guest and stall is still to design.
- **The Taster + a rapid 1-Fulfillment stall** (Slice 1; the Taster is built, 2026-12-28, and Sushi 2026-12-29): the **Taster** (`taster`), a guest that only enters stalls with Fulfillment 1, paired with a Fulfillment-1 stall that serves many hits: **Sushi** (`sushi`, Fulfillment 1, 3/4/5 pieces a visit, each a separate hit; the Taster's F2 is filled by two pieces). The name is **Decided: Taster** (call 14): "Picky Guest" was rejected, and Gourmet, Scholar and Ascetic already name other design-doc concepts. Emergent edges with shipped cards: Smelly Tofu drops a Fulfillment-2 neighbour to 1 and opens it to this guest; Moonlit and Mooncakes at Midnight lift Fulfillment 1 to 2 and shut it out.

Keep these emergent: each half works on its own through a general rule. **Never write forced status-check bonuses** (e.g. "bonus Fulfillment to Lost guests"). See [Core Design Principles](#core-design-principles).

### Status-blocking (Steel / Forge) (Decided)

Blocking **all** statuses, buffs included, is an **intentional double-edged puzzle, not a bug**.
- Samurai ignores Refreshed and Trance as well as debuffs.
- Blacksmith refuses Moonlit as well as Smelly.
- Blacksmith's immunity is interesting because many harmful stall statuses will come from the beast tradeoff archetype. Because it also ignores buffs, it isn't always the right pick.
- **Card text must say so plainly:** "Ignores all statuses, good and bad."
- **Today's gap (verified):** the only harmful stall status in shipped data is Smelly (Closed only ever hits the Teahouse itself). Until more exist, Blacksmith is near-dominated by Stone Stacking at T1 (catalog audit D1).
- **Planned (backlog proposal, locked 2026-12-27; not in data):** **Yakitori**, a second stall-debuff aura (adjacent stalls are Smoky: +1 Restock turn / +1 Duration) alongside Smelly Tofu, so Blacksmith has a real build-around role. See the [Tamer backlog](#tamer-2-pact-maker--night-parade).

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
| Magic Mochi Stand | **Mochi** (was Mochi Stand) | Drop "Magic"; the moon rabbit pounding mochi goes in flavour (ties to Midnight) |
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
| `mochi` | Mochi Stand | **Mochi** |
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
| 12 | Hustler identity | First cards: Coin and Jade effects (`grant_tokens`), chance, festival games, Joy AoE | Hustler is the locked #1 starter. Build its suggested starter kit first (see the [Hustler backlog](#hustler-1-starter-night-market-tycoon)); remaining questions are in the [Legacy Sweep Summary](#open-questions) |
| 13 | Matchmaker (`matchmaker`) design | Mechanic, rarity/tier, which Nights or pools it joins | Placeholder today (vanilla F2 J2, 3 Coins, no skills, in no pool), holding the red thread spool. Keep it out of Act 1 until designed; check its mechanic against the Spider/Silk thread rule. **Thematic Synergy Pair (2026-12-27):** the guest pairs with the Monk's Matchmaker stall (re-themed Tea Ceremony, Bonded) around the red thread of fate; the shared name is deliberate. Still open: how the mechanics split between guest and stall (see [Thematic Synergy Pairs](#thematic-synergy-pairs)) |
| 14 | Fulfillment-1-only guest name | Gourmet / Scholar / other ("Picky Guest" rejected) | **Decided: Taster** (`taster`; Pern Jie 2026-12-27). Gourmet, Scholar and Ascetic were ruled out because each already names a distinct concept in `docs/design-doc.md`: Scholar (needs fill faster at upgraded stalls), Ascetic (needs halved at every stall visit) and the Gourmand food sprite (refining taste), which Gourmet would echo |
| 15 | Fireworks period and area | Every N turns; range in slots of its lane | **Closed (Pern Jie 2026-12-30): period 3, radius 1, fires at turn end, the count restarts each Night** (first burst on turn 3, then 6, 9...). The area is the shared grid radius around its slot, across lanes (the unified area rule, same day), not "slots of its lane". Built 2026-12-30 on the generic `every_n_turns` condition. Not tied to Midnight (Decided). Watch the Monkey King (every hit clones) and Tengu (one hit flips its Joy) |
| 16 | Roasted Chestnuts trigger and need type | Keep "next Joy fulfillment" / make it fire per serve | **Closed (Pern Jie 2026-12-27): stays on Joy.** "Combos with Sushi" was a misspeak; it combos with Fireworks in Slice 1, and with Toys and Prawn Fishing later. Its stall type and stats were locked and built 2026-12-31 (Pern Jie: Stocked, Fulfillment 0, Serve: 1 / 2 / 3 Snacking, firing on every Joy fulfillment above 0; see its [row](#neutral-and-shared-backlog)) |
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
- 2027-01-02: **Tamer Pact "Bargain" removed** from the backlog (the run-start boon + cost system, v1 Starting Scenario): its Pacts row, the review's kept list and the Keep / Port Pacts line. The name now belongs to the Bargain enhancement. **New enhancement set** (approved 2027-01-02): the Neutral backlog row and the draft pool mapping now list it; Economical and Healthy are retired (the Monk pool, Bath motif and Gilded Burden notes no longer name Healthy). Spec in [content-catalog.md](content-catalog.md#enhancements-10)
- 2027-01-02: **the enhancement set's Epics shipped** (pass 3: Pop-up, Flagship); the 2027-01-02 set row is now shipped. Opened call 19 (the End gong while a Pop-up can still be placed).
- 2027-01-02: **call 19 closed: B** (the End gong glows only once nothing is left to play; a Pop-up that can still be placed keeps it calm). The art-direction End gong spec follows.

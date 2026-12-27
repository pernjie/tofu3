# Slice 1 plan: Act 1 vertical slice (living tracker)

**Locked by Pern Jie (2026-12-27): "lock the rest for the first slice".** Tick boxes as work lands, in the same commit as the change. Design decisions live in [archetypes-and-themes.md](archetypes-and-themes.md#slice-1-lock-decided); what each card does, and its **Puzzle (Shines / Trap)**, lives in [content-catalog.md](content-catalog.md). The one-line puzzles below match the catalog's cells; if they disagree, the catalog wins.

Legend: `[x]` in the repo today (verified against `data/` on 2026-12-27) · `[ ]` to build or wire.

---

## Scope

- [ ] **Hustler-first, 5-Night Act 1 vertical slice, ending at Boss 1: Tengu**
  - [x] Act 1 is 5 Nights: `data/runs/standard_run.json` Act 1 = `level_1`-`level_4` plus the boss Night `level_5`, on 1 open lane of 6 slots
  - [ ] Hustler is reachable from Start. Today Start always begins a Tamer run (`level_flow_manager.gd:39`); the Hustler runs only in the simulator (`--hero=hustler`). Needs a hero select, or a Hustler default for the slice
  - [ ] Night 5 always brings Tengu (see [Boss 1](#guests))
  - [ ] Decide whether the new cards get `hero_id: "hustler"`. Today every card is `hero_id: ""` (neutral), and the shop's hero filter (`shop_system.gd:203`) is unused

## Shipped core cards (in the repo)

Every card in `data/` is neutral (`hero_id: ""`; Beast Call has no key, which defaults to neutral), so all of them are open to the Hustler today. Stats and puzzles: [content-catalog.md](content-catalog.md).

**Hustler starting deck** (`data/heroes/hustler.json`: 10 Reputation, 10 Jade, opening hand 3)
- [x] Barley Tea ×3 (`barley_tea`, starter, unshopable)
- [x] Stone Stacking ×3 (`stone_stacking`, starter, unshopable)

**Stalls (22 shopable)**
- [x] Common: Footbath, Mooncakes, Paper Boats, Pickles, Red Bean, Teahouse, Smelly Tofu, Spicy Skewers, Zen Garden
- [x] Rare: Ghost Stories, Parade Deck, Blacksmith, Sumo Ring, Pufferfish, Silk Market, Unagi, Paper Offerings
- [x] Epic: Candied Fruit, Mochi, Moon Terrace, Shadow Puppets, Spirit Medium

**Relics (7)**
- [x] Gourd, Weaver's Shuttle, Lucky Frog (common); Parade Offering, Parade Scroll, Midnight Bell, Vine Basket (rare)

**Spells (4)**
- [x] Beast Call (rare; Tamer starting deck), Roof Raising, Delivery, Blessing (common)

**Enhancements (2)**
- [x] Economical, Healthy

*Slice note:* most shipped shop stalls are drafted for the Tamer pool ([draft pool mapping](archetypes-and-themes.md#draft-pool-mapping-draft-not-wired)). In a Hustler slice deck with no beast source, Parade Deck, Spirit Medium and Pickles' Kappas work against you (see their Puzzle cells).

## New Slice 1 cards (to build)

Mechanics are proposals from the [Hustler backlog](archetypes-and-themes.md#hustler-1-starter-night-market-tycoon); no stats are final. Each needs JSON, skills, `locales/en.csv` rows, tests and a catalog row (moved out of the catalog's [Slice 1 backlog table](content-catalog.md#slice-1-backlog-cards-mechanics-defined-not-in-data)).

- [ ] **Beckoning Cat** (Hustler relic): guests Arrive with +2 Coins
  - Puzzle: **Shines** feeding Coin-scalers (Portraits, Oden, Sushi, Hotpot). **Trap:** a run-long slot in a Free-stall deck; Kappas steal the Coins back
- [ ] **Lion Dance** (Hustler Joy stall): Serve: +2 Coins to guests within 1 step
  - Puzzle: **Shines** with a busy walkway upstream of Coin-scalers. **Trap:** an empty walkway, or placed after your Coin-scalers
  - Open: "within 1 step" of the stall or of the served guest
- [ ] **Hotpot** (Hustler Food Service stall): when a service ends, the guest automatically starts a new one while it still has Coins for the Fee and Food left; each round is a separate duration (not one combined duration)
  - Puzzle: **Shines** as the last Food stop for a rich, very hungry guest. **Trap:** clogging: one guest holds it for many rounds (worse with an Elder or Drunkard); every round clones the Monkey King
- [ ] **Sushi** (Hustler Food Stocked stall): multi-hit. The guest eats 3/4/5 stock in one visit, paying the Fee for each piece; each piece is a separate low-Serving hit
  - Puzzle: **Shines** for rich, hungry guests, with Well Rested (×2 per piece) and the Taster. **Trap:** a 1-Food guest wastes the rest of the stock; Tingling cuts every piece; Tengu flips after the first piece
- [ ] **Oden** (Hustler Food stall): high base Serving (e.g. 3+) at a low base Fee; +1/2/3 extra Fee if the guest can pay it
  - Puzzle: **Shines** on the last slot or for poor guests (5 Coins and 5 Food left with one slot to go: take Oden). **Trap:** ahead of Coin-scalers, where it drains rich guests' Coins
  - Open: do the extras add Serving? If not, Oden at a lane end beats Smelly Tofu ([call 17](archetypes-and-themes.md#open-design-calls-living-checklist))
- [ ] **Portraits** (Hustler Joy stall): Serving = 50/100/150% of the guest's Coins, capped (e.g. 5)
  - Puzzle: **Shines** after Coin pumps, on rich guests (Tengu, Lantern Bearer and Spider Lady have 8 Coins). **Trap:** after Oden, Hotpot, Sushi or Kappas drained the Coins
  - Open: is the Fee paid before the Coins are read, and how do halves round
- [ ] **Fireworks** (Hustler **relic**, not a stall): periodically fulfill 1 Joy for every guest in an area around its slot; not tied to Midnight. Each hit is a separate fulfillment, so it combos with per-hit triggers such as Roasted Chestnuts
  - Puzzle: **Shines** on a crowded walkway with per-hit payoffs (Roasted Chestnuts; Well Rested makes each hit exactly 2 for the Tea Master). **Trap:** every hit clones the Monkey King; one hit flips Tengu's Joy to Food mid-lane; Spooked guests take 0
  - Open: period and area (relics don't tier; [call 15](archetypes-and-themes.md#open-design-calls-living-checklist))
- [ ] **Roasted Chestnuts** (Neutral Stocked stall): when the guest's Joy is next fulfilled, also +1/2/3 Food
  - Puzzle: **Shines** before Joy stops or Fireworks for guests who need both Food and Joy. **Trap:** Food-only guests never trigger it; Joy-only guests get Food they don't need
  - **Discrepancy to settle ([call 16](archetypes-and-themes.md#open-design-calls-living-checklist)):** the slice discussion framed it as a per-hit combo with Sushi and Fireworks. As written in the backlog, it fires on the guest's next **Joy** fulfillment, so Fireworks (Joy hits) triggers it, but Sushi (Food hits) never does. Its own need type is also unstated. Not changed here; decide before building

## Guests

**Shipped core guests:** all 13 are in `data/guests/`, and every one appears in Act 1, the only act in `standard_run`. Nights are from `data/levels/`.
- [x] Hungry Traveler (Nights 1-3), Playful Child (1-4), Pilgrim (1-3)
- [x] Elder (2, 4, 5), Cat Lady (2, 4, 5; summons the Cat), Dancer (2, 4)
- [x] Drunkard (3, 5), Ninja (3, 5), Peddler (3, 5), Samurai (3, 5)
- [x] Tea Master (4), Lantern Bearer (4, 5), Spider Lady (4)
- [x] Non-core also shipped: the Cat (summoned), 7 Mythical Beasts (Kappa via Pickles; the other six via Beast Call or Parade Scroll), and the Monkey King (the other Night 5 boss). The Matchmaker (`matchmaker`) is a placeholder in no level or pool

**New guests**
- [ ] **Merchant** (Hustler enemy-pool guest): many Coins, pays double Fees
  - Puzzle: **Beat by** Coin-scalers before Fees drain him. **Punishes** Oden, Hotpot and Sushi at double Fee
- [ ] **Taster** (`taster`; Neutral guest): enters only stalls with Serving 1
  - Puzzle: **Beat by** Serving-1 stalls (Barley Tea, Red Bean, Teahouse, Candied Fruit, Sushi pieces); Smelly Tofu drops a neighbour to 1. **Punishes** Moonlit, Lucky Frog and Mooncakes at Midnight (they lift 1 to 2)
  - Name: **Decided: Taster** (Pern Jie 2026-12-27; [call 14](archetypes-and-themes.md#open-design-calls-living-checklist)). Gourmet, Scholar and Ascetic were ruled out because they already name other concepts in `docs/design-doc.md` (Scholar: needs fill faster at upgraded stalls; Ascetic: needs halved at every stall visit; the Gourmand food sprite: refining taste, which Gourmet would echo). "Picky Guest" was rejected earlier
- [ ] Place the Merchant and the Taster in Act 1 guest groups (`data/levels/`)

**Boss 1: Tengu** (`tengu`)
- [x] Implemented in data: T5 legendary boss, J10, 8 Coins. **Joy fulfilled:** remaining Joy becomes Food; **Food fulfilled:** remaining Food becomes Joy (`data/guests/tengu.json`)
- [ ] **Wire it as the slice's Boss 1.** Today `level_5.json` lists `boss_guests: ["tengu", "monkey_king"]`, and `RunProgression.prepare_level` picks one at random from the LEVEL stream (`run_progression.gd:58-59`); the boss arrives first. "Wire" means Night 5 of the slice always brings Tengu (drop the Monkey King from the slice's Night 5, or give the slice its own run/level), reachable from a Hustler run, then balance-checked against Hustler decks (below)
- Puzzle: **Beat by** a lane that alternates Joy and Food with big single servings. **Punishes** two same-need stalls in a row, and small hits (Fireworks, Sushi pieces) that flip it at the wrong moment

## Between-Night Hub (minimal Slice 1 twist)

The shared core (shop, deck, Next Night) plus the Hustler's two Market perks ([Between-Night Hub](archetypes-and-themes.md#between-night-hub-decided-direction)):
- [ ] **Interest:** Night end, +1 Jade per 5 held, max +2
  - Puzzle: **Shines** holding 10 Jade (the Hustler starts with 10). **Trap:** saving while the shop offers the card the next Night needs
- [ ] **Hold:** keep one shop offer for the next shop
  - Puzzle: **Shines** for a key card you can't afford yet, with Interest. **Trap:** holding instead of buying what keeps you alive tonight

## Verification / playtest checklist

- [ ] **Archetype coverage:** a Hustler deck can win the slice with each of a Coin-pump build (Beckoning Cat, Lion Dance → Portraits), a Coin-drain build (Oden, Hotpot, Sushi) and a multi-hit build (Sushi, Fireworks, Roasted Chestnuts)
- [ ] **Trap puzzles are real and learnable:** playtests hit each new card's trap at least once, and the card's text and preview make the cause readable (a clogged Hotpot, Sushi stock wasted on a 1-Food guest, Oden placed before Portraits, Fireworks cloning the Monkey King)
- [ ] **No new strict dominance:** audit Oden against Smelly Tofu, the Coin pumps against each other, and Fireworks against Lion Dance ([audit](content-catalog.md#overlap--strict-dominance-audit))
- [ ] **Tengu fight balance:** with Hustler decks, sims show a fair win rate on Night 5 (`run_sim.gd --hero=hustler`), and Tengu's alternation is beatable on one 6-slot lane without beasts
- [ ] **Every new card has:** JSON, skills, `locales/en.csv` rows, a catalog row with its Puzzle cell, and tests
- [ ] **Tests pass:** `bash tools/verify.sh` (import, GUT, data validation, gdlint, sim smoke + determinism) and `bash tools/verify_ui.sh` for the Hustler run from Start

## Changelog

- 2026-12-27: created. Slice 1 locked (Pern Jie): Hustler-first 5-Night Act 1 ending at Boss 1: Tengu; 8 new cards, 2 new guests, Interest and Hold. Shipped lists verified against `data/`.
- 2026-12-27: the Serving-1-only guest is named **Taster** (`taster`; Pern Jie). Gourmet, Scholar and Ascetic were ruled out because they already name other design-doc concepts; "Picky Guest" stays rejected. Docs only.

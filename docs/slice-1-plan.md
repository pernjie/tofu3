# Slice 1 plan: Act 1 vertical slice (living tracker)

**Locked by Pern Jie (2026-12-27): "lock the rest for the first slice".** Tick boxes as work lands, in the same commit as the change. Design decisions live in [archetypes-and-themes.md](archetypes-and-themes.md#slice-1-lock-decided); what each card does, and its **Puzzle (Shines / Trap)**, lives in [content-catalog.md](content-catalog.md). The one-line puzzles below match the catalog's cells; if they disagree, the catalog wins.

Legend: `[x]` in the repo today (verified against `data/` on 2026-12-27) · `[ ]` to build or wire.

---

## Scope

- [ ] **Hustler-first, 5-Night Act 1 vertical slice, ending at the Act 1 boss: Tengu or the Monkey King, rolled at run start and previewed from Night 1**
  - [x] Act 1 is 5 Nights: `data/runs/standard_run.json` Act 1 = `level_1`-`level_4` plus the boss Night `level_5`, on 1 open lane of 6 slots
  - [x] Hustler is reachable from Start. **Done 2026-12-28:** Start → **Hero Select** (`src/ui/screens/hero_select/`) lists every hero in `data/heroes/` by its `select_order` (Hustler 1, selected by default; Tamer 2), with name, description, Reputation / Jade / opening hand, starting deck and the shop cards only that hero finds; Begin starts the run. Runs started without a hero (hold-R with no run, the game scene launched directly) default to the first hero, the Hustler
  - [x] Night 5 brings **Tengu or the Monkey King**, rolled at run start, with a Boss preview from Night 1 (see [Act 1 boss](#guests)). Scope changed 2026-12-28 from "always Tengu": both bosses stay, and the preview lets the player draft for the rolled one
  - [x] Decide whether the new cards get `hero_id: "hustler"`. **Decided and wired 2026-12-28:** yes (Roasted Chestnuts stays neutral). The shop's hero filter is live: hero cards are tagged now (see [Shipped core cards](#shipped-core-cards-in-the-repo))

## Shipped core cards (in the repo)

**Hero pools (wired 2026-12-28).** The shop offers a hero the neutral cards (`hero_id: ""`) plus its own. Tagged now, from the [draft pool mapping](archetypes-and-themes.md#draft-pool-mapping-draft-not-wired): **Hustler** Unagi, Vine Basket; **Tamer** the beast-engine cards that do nothing (or harm) without beasts: Pickles, Parade Deck, Spirit Medium, Parade Offering, Parade Scroll, Beast Call. Every other card stays neutral **for now**: wiring the whole draft would leave the Hustler shop 5 stalls with no common Food (the draft's own note says to wait for 6+ cards per hero). The rest of the draft's Tamer column moves when the bucket 4 Hustler cards land. Pool counts and health: [catalog Heroes](content-catalog.md#heroes-2-in-data); `tools/validate_data.py` gates them ("Hero shop pools"). Stats and puzzles: [content-catalog.md](content-catalog.md).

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
- [x] Beast Call (rare; Tamer starting deck; Tamer-only in the shop), Roof Raising, Delivery, Blessing (common)

**Enhancements (2)**
- [x] Economical, Healthy

*Slice note:* most shipped shop stalls are drafted for the Tamer pool ([draft pool mapping](archetypes-and-themes.md#draft-pool-mapping-draft-not-wired)). In a Hustler slice deck with no beast source, Parade Deck, Spirit Medium and Pickles' Kappas work against you (see their Puzzle cells), so since 2026-12-28 they are Tamer-only and the Hustler shop no longer offers them.

## New Slice 1 cards (to build)

Mechanics are proposals from the [Hustler backlog](archetypes-and-themes.md#hustler-1-starter-night-market-tycoon); no stats are final except Oden's (locked 2026-12-27). Each needs JSON, skills, `locales/en.csv` rows, tests and a catalog row (moved out of the catalog's [Slice 1 backlog table](content-catalog.md#slice-1-backlog-cards-mechanics-defined-not-in-data)).

- [ ] **Beckoning Cat** (Hustler relic): guests Arrive with +2 Coins
  - Puzzle: **Shines** feeding Coin-scalers (Portraits, Sushi, Hotpot). **Trap:** a run-long slot in a Free-stall deck; Kappas steal the Coins back; Oden's extras drain them for no Serving
  - No duplicate: Lucky Mallet, the other Coin-pump relic, was cut (Pern Jie 2026-12-27)
- [ ] **Lion Dance** (Hustler Joy stall): Serve: +2 Coins to guests within 1 step
  - Puzzle: **Shines** with a busy walkway upstream of Coin-scalers. **Trap:** an empty walkway, or placed after your Coin-scalers
  - Open: "within 1 step" of the stall or of the served guest
- [ ] **Hotpot** (Hustler Food Service stall): when a service ends, the guest automatically starts a new one while it still has Coins for the Fee and Food left; each round is a separate duration (not one combined duration)
  - Puzzle: **Shines** as the last Food stop for a rich, very hungry guest. **Trap:** clogging: one guest holds it for many rounds (worse with an Elder or Drunkard); every round clones the Monkey King
- [ ] **Sushi** (Hustler Food Stocked stall): multi-hit. The guest eats 3/4/5 stock in one visit, paying the Fee for each piece; each piece is a separate low-Serving hit
  - Puzzle: **Shines** for rich, hungry guests, with Well Rested (×2 per piece) and the Taster. **Trap:** a 1-Food guest wastes the rest of the stock; Tingling cuts every piece; Tengu flips after the first piece
- [ ] **Oden** (Hustler Food stall). **Stats locked (Pern Jie 2026-12-27):** Common · Stocked · Food · Fee 1 (never Free, so 0-Coin guests stay on Barley Tea) · Serving 2/3/4 · Stock 3 · Restock 3 · **Serve:** the guest spends up to 1/2/3 extra Coins if they can pay it
  - Puzzle: **Shines** as cheap, steady Food for poor guests (Peddler, Lantern copies) and as the last Food stop; T1 is exactly 2 for the Tea Master. **Trap:** ahead of Fee-2+ stalls and Coin-scalers, where it drains Coins (at T3 up to 4 per guest). **Skip:** for raw Serving, take Smelly Tofu (+1 at every tier)
  - **Decided ([call 17](archetypes-and-themes.md#open-design-calls-living-checklist)):** the extras buy no Serving, and Smelly Tofu keeps the 3/4/5 raw-Serving crown
  - Watch: from T2 it may near-dominate Spicy Skewers outside debuff builds (same T1 Fee 1 / Serving 2). Its extras pay the player nothing, so in the "Coin-drain build" below Oden is a cost to place around, not a payoff ([catalog row](content-catalog.md#slice-1-backlog-cards-mechanics-defined-not-in-data))
- [ ] **Portraits** (Hustler Joy stall): Serving = 50/100/150% of the guest's Coins, capped (e.g. 5)
  - Puzzle: **Shines** after Coin pumps, on rich guests (the Noble has 10 Coins; Tengu, Lantern Bearer and Spider Lady have 8). **Trap:** after Oden, Hotpot, Sushi or Kappas drained the Coins
  - Open: is the Fee paid before the Coins are read, and how do halves round
- [ ] **Fireworks** (Hustler **relic**, not a stall): periodically fulfill 1 Joy for every guest in an area around its slot; not tied to Midnight. Each hit is a separate fulfillment, so it combos with per-hit triggers such as Roasted Chestnuts
  - Puzzle: **Shines** on a crowded walkway with per-hit payoffs (Roasted Chestnuts; Well Rested makes each hit exactly 2 for the Tea Master). **Trap:** every hit clones the Monkey King; one hit flips Tengu's Joy to Food mid-lane; Spooked guests take 0
  - Open: period and area (relics don't tier; [call 15](archetypes-and-themes.md#open-design-calls-living-checklist))
- [ ] **Roasted Chestnuts** (Neutral stall): when the guest's Joy is next fulfilled, also +1/2/3 Food
  - Puzzle: **Shines** before Joy stops or Fireworks for guests who need both Food and Joy. **Trap:** Food-only guests never trigger it; Joy-only guests get Food they don't need
  - **Decided (Pern Jie 2026-12-27; [call 16](archetypes-and-themes.md#open-design-calls-living-checklist) closed):** it stays on Joy. It combos with Fireworks in Slice 1, and with Toys and Prawn Fishing later
  - Open: its own stall type (Stocked in the proposal) and stats, set when it is built

## Live-data tweaks (locked 2026-12-27)

Pern Jie locked these changes to **shipped** cards on 2026-12-27. **All three are in `data/` since 2026-12-28** (skill JSON, card text from the skill `description` fields, tests, [catalog](content-catalog.md) rows). No `locales/en.csv` change was needed: these cards' text is generated from their skills, and the Wet and Lost hover rows already exist.

- [x] **Implement live-data tweaks**
  - [x] **Vine Basket** (`vine_basket`): cut "+1 card play" (`vine_basket_bonus_play`, `grant_bonus_play`); it becomes "**First Restock each turn:** draw 1 card". Resolves the Weaver's Shuttle overlap (catalog audit O2). **Done 2026-12-28:** `vine_basket_draw` (new `draw_cards` effect through `DeckSystem.draw_cards`: hand limit 10, empty draw pile draws nothing) with the same once-per-turn gate, reset by `vine_basket_reset`. `vine_basket_bonus_play` removed; `grant_bonus_play` kept for Weaver's Shuttle. Text: "First Restock each turn: Draw 1 card. Any stall."
  - [x] **Hanzaki** (`hanzaki`): if a guest's remaining needs exceed its Banish threshold, it still spends 1 Encounter and applies 1 Wet. An Encounter only counts if one of its skills succeeds (`turn_system.gd`, `_resolve_beast_interactions`). **Done 2026-12-28:** the `banish` effect gained optional `conditions` (the threshold) and `fallback_effects` (1 Wet), run when the Banish doesn't happen, including a blocked one; with a fallback the effect always succeeds, so the Encounter is spent. **Samurai (settled):** both cases (needs above the threshold, or below it but Banish-immune) spend 1 Encounter; Samurai ignores the Wet. Pre-encounter blocking (`on_pre_encounter`, no shipped user) still skips the guest with no Encounter spent. Text: "Encounter: Banish target if it has equal or fewer needs than Encounters left. If not Banished, apply 1 Wet. Always spends 1 Encounter."
  - [x] **Baku** (`baku`): its Encounter also applies 1 Lost (`lost`: 25% chance to walk backwards; since 2026-12-28 a charge, spent on the guest's next movement check). Settle the order (remove a debuff, then apply Lost) so Baku never eats its own Lost. **Done 2026-12-28:** effects run remove 1 debuff → fulfill 1 random need → apply 1 Lost. Text: "Encounter: Remove 1 debuff from target, fulfill 1 random need, then apply 1 Lost. If target has a debuff."
  - **Closed (Pern Jie, 2026-12-28):** the 1 Wet (Hanzaki, Akashita) and 1 Lost (Baku) used to be near-cosmetic: an Encountered guest neither moves nor enters a stall that turn (`interacted_this_turn`), and a 1-stack time status ticked off at that turn's end. Fixed with a general engine rule instead of raising stacks: **a freshly applied time status skips its first end-of-turn tick** (re-applying to a status the guest already has does not re-arm the skip). So the 1 Wet blocks the guest's next-turn stall entry and the 1 Lost is live for its next-turn move, and both expire at that turn's end. They stay at 1 stack. Side effect: every time status lasted one turn longer, and Paper Boats' 1 Wet (applied in SERVICE_RESOLUTION, before that turn's walk and entry) blocked the next two stalls instead of one.
  - **Superseded the same day (Pern Jie delegated the call, 2026-12-28): the five guest debuffs are trigger-consumed charges.** A debuff badge now always means "how many more times this triggers": Wet 1 per blocked stall entry, Lost 1 per movement check, Bewitched 1 per serve checked, Spooked / Tingling 1 per lowered Joy / Food fulfillment; no turn decay. So 1 Wet skips exactly 1 stall from any source (Paper Boats is back to one), and Hanzaki / Akashita / Baku's 1 stack waits for the guest's next stall / move instead of a turn window. The fresh-application grace stays in the engine for future `time` statuses ([charges](status-effect-system.md#trigger-consumed-charges-stack_type-trigger), [catalog](content-catalog.md#status-effects-14-files))
- No change: **Kappa** (kept as-is: in no beast pool, purely Pickles' downside), **Parade Scroll** and **Beast Call** (overlap resolved as designed), **Blacksmith** (it waits on the backlog Yakitori)
- Not live-data tweaks (new cards, outside Slice 1): Fortune Slips' Good / Bad Fortune rework and Yakitori are backlog proposals ([catalog backlog](content-catalog.md#backlog-not-in-game-data-yet))

## Guests

**Shipped core guests:** all 15 are in `data/guests/` (13 original plus the Slice 1 Noble and Taster below), and every one appears in Act 1, the only act in `standard_run`. Nights are from `data/levels/`.
- [x] Hungry Traveler (Nights 1-3), Playful Child (1-4), Pilgrim (1-3)
- [x] Elder (2, 4, 5), Cat Lady (2, 4, 5; summons the Cat), Dancer (2, 4)
- [x] Drunkard (3, 5), Ninja (3, 5), Peddler (3, 5), Samurai (3, 5)
- [x] Tea Master (4), Lantern Bearer (4, 5), Spider Lady (4)
- [x] Non-core also shipped: the Cat (summoned), 7 Mythical Beasts (Kappa via Pickles; the other six via Beast Call or Parade Scroll), and the Monkey King (the other Night 5 boss). The Matchmaker (`matchmaker`) is a placeholder in no level or pool

**New guests**
- [x] **Noble** (`noble`; Hustler enemy-pool guest): many Coins, refuses Free stalls. **Built 2026-12-28, replacing the Merchant** (Pern Jie; the Merchant paid double Fees with 12 Coins and was retired the same day; its name moves to a different, unbuilt idea in [Future guest ideas](archetypes-and-themes.md#future-guest-ideas-unbuilt)). T3 · Rare · F3 J3 · 10 Coins · speed 1 · **Never enters Free stalls** (`noble_refuses_free`: `on_pre_enter_stall` + `stall_stat_check` on the stall's live Fee, then `block_entry`, mirroring the Taster). The richest non-boss guest
  - Puzzle: **Beat by** stalls with a Fee (Red Bean, Spicy Skewers, Smelly Tofu, Footbath, Teahouse, Ghost Stories…); Healthy (+1 Fee) opens a Free Stocked stall to him. **Punishes** the Hustler's all-Free starter lane (Barley Tea, Stone Stacking), the other Free stalls, and anything that drops a Fee to 0 (Economical on Spicy Skewers, Mooncakes at Midnight). **Tension** with poor guests who need Free stalls (Peddler, Cat, Lantern copies)
  - Balance: Coins are not his constraint (6 needs at Fee = Serving cost 6 of his 10); the sim gives identical results at 8, 9 and 10 Coins (below), so 10 keeps him the richest non-boss guest for future Coin-scalers at no balance cost
- [x] **Taster** (`taster`; Neutral guest): enters only stalls with Serving 1. **Built 2026-12-28:** T2 · Common · F2 J1 · 3 Coins · speed 1 (`taster_serving_one_only`: `on_pre_enter_stall` + the new `stall_stat_check` condition on the stall's live Serving, then `block_entry`)
  - Puzzle: **Beat by** Serving-1 stalls (Barley Tea, Pickles, Red Bean, Teahouse, Zen Garden, Moon Terrace, Mooncakes before Midnight, Candied Fruit, Sushi pieces); Smelly Tofu drops a Serving-2 neighbour to 1. **Punishes** Moonlit, Lucky Frog and Mooncakes at Midnight (they lift 1 to 2). Her 1 Joy is the real test: the Hustler's starter Joy, Stone Stacking, is Serving 2
  - Name: **Decided: Taster** (Pern Jie 2026-12-27; [call 14](archetypes-and-themes.md#open-design-calls-living-checklist)). Gourmet, Scholar and Ascetic were ruled out because they already name other concepts in `docs/design-doc.md` (Scholar: needs fill faster at upgraded stalls; Ascetic: needs halved at every stall visit; the Gourmand food sprite: refining taste, which Gourmet would echo). "Picky Guest" was rejected earlier
- [x] Place the Noble and the Taster in Act 1 guest groups (`data/levels/`): the Taster in `tasting_menu` (Night 2: 2 Tasters, 2 Pilgrims, Hungry Traveler, Playful Child) and `tasting_night` (Night 4: 3 Tasters, Tea Master, Elder, Playful Child); the Noble in `noble_caravan` (Night 3: 2 Nobles, 2 Pilgrims, Hungry Traveler, Playful Child) and `noble_retinue` (Night 5: 3 Nobles, 2 Drunkards, Peddler). These are the Merchant's old groups (`merchant_caravan`, `merchant_guild`) with the guest swapped and the same compositions. Each group has weight 2
  - **Sim check (2026-12-28, greedy Hustler bot, `run_sim.gd --hero=hustler`, seeds 1-2000; per-group win rate = Nights won / Nights played with that group, from the report's `levels.<id>.groups`):**
    - Night 3: `noble_caravan` **31.9%** (97/304), inside the other groups' 28.8-33.3%: `ninja_raid` 33.0% (90/273), `peddler` 28.8% (118/410), `rowdy_night` 33.3% (152/457), `samurai_raid` 32.6% (100/307)
    - Night 5: `noble_retinue` **4.0%** (1/25), inside 0.0-11.8%: `boss_disruptive` 11.4% (5/44), `samurai_ninja` 0.0% (0/31), `spawners` 11.8% (2/17). Night 5 samples are tiny (a run rarely gets there)
    - Taster groups, same run: Night 2 `tasting_menu` 84.2% (374/444) vs 83.8-93.2%; Night 4 `tasting_night` 14.7% (14/95) vs 8.3-35.4%
    - For comparison, the Merchant's `merchant_caravan` was **37.5%** (114/304), **above** Night 3's 28.8-33.3%. The earlier entry here called it inside the range ("38% vs 29-33%"); that was wrong. `merchant_guild` was 6.7% (2/30), inside
  - **Caveat (larger sample, seeds 1-8000):** `noble_caravan` is **33.7%** (400/1188), **above** the other Night 3 groups' 28.2-30.8% (`ninja_raid` 29.7%, `peddler` 29.4%, `rowdy_night` 30.8%, `samurai_raid` 28.2%). `noble_retinue` is 6.8% (5/74), inside Night 5's 3.6-8.6%. With ~300 runs per group, seeds 1-2000 can't separate gaps this small (about ±2.6 points), so Night 3 may be slightly easy with the Noble. Tried and **not applied** (each is inside on 1-8000 but below the range on 1-2000): a Peddler for Hungry Traveler (30.3% / 27.3%), for a Pilgrim (29.6% / 26.3%) or for Playful Child (28.3% / 25.7%), or a 7th guest, Playful Child (29.7% / 24.7%). If the larger sample is the one to trust, the Peddler-for-Hungry-Traveler swap is the closest fit, and it also adds the Noble / poor-guest tension. **Pern Jie's call**
  - **Coins don't move the numbers:** 8, 9 and 10 Coins give identical results on all 8000 seeds (he never runs short; access is his constraint), so he keeps 10

**Act 1 boss: Tengu or the Monkey King, rolled at run start** (`level_5.json` keeps `boss_guests: ["tengu", "monkey_king"]`)
- [x] **Tengu** (`tengu`) in data: T5 legendary boss, J10, 8 Coins. **Joy fulfilled:** remaining Joy becomes Food; **Food fulfilled:** remaining Food becomes Joy (`data/guests/tengu.json`)
  - Puzzle: **Beat by** a lane that alternates Joy and Food with big single servings. **Punishes** two same-need stalls in a row, and small hits (Fireworks, Sushi pieces) that flip it at the wrong moment
- [x] **Monkey King** (`monkey_king`) in data: T5 legendary boss, F3 J3, 8 Coins. **Need fulfilled, needs remain:** clones itself
  - Puzzle: **Beat by** few, big fulfillments or a Banish. **Punishes** every small hit while needs remain (Fireworks, Sushi pieces, Blessing)
- [x] **Rolled at run start, Slay the Spire-style boss preview (2026-12-28; scope changed from "pin Tengu").** `RunProgression.start_run` → `roll_act_bosses` picks every act's boss once from the run's seeded **RUN** stream (a new `GameRng` domain, so the roll never shifts any Night's guest group or spawn order) into `RunState.act_bosses` (`{act: boss id}`; scales to more acts). `prepare_level` on the act's boss Night uses that boss (it still arrives first); a level with `boss_guests` but no pre-rolled boss (tests, custom levels) picks fresh from LEVEL as before. Same seed → same boss, whatever the hero
- [x] **Boss preview from Night 1:** a Boss pill (`src/ui/hanafuda/hanafuda_boss_badge.gd`: "NIGHT 5 BOSS" over the boss's name) sits top-right in the gameplay Top HUD and in the Between-Night shop header. Hover: its needs and Coins, one row per ability line and a drafting hint; click / tap: the boss's full guest card. The bosses' ability text is now `GUEST_TENGU_DESC` / `GUEST_MONKEY_KING_DESC` in `locales/en.csv` (the generic skill text didn't name the needs)
- [ ] Balance-check both bosses against Hustler decks once the bucket 4 cards land (below)

## Between-Night Hub (minimal Slice 1 twist)

The shared core (shop, deck, Next Night) plus the Hustler's two Market perks ([Between-Night Hub](archetypes-and-themes.md#between-night-hub-decided-direction)):
- [ ] **Interest:** Night end, +1 Jade per 5 held, max +2
  - Puzzle: **Shines** holding 10 Jade (the Hustler starts with 10). **Trap:** saving while the shop offers the card the next Night needs
- [ ] **Hold:** keep one shop offer for the next shop
  - Puzzle: **Shines** for a key card you can't afford yet, with Interest. **Trap:** holding instead of buying what keeps you alive tonight

## Verification / playtest checklist

- [ ] **Archetype coverage:** a Hustler deck can win the slice with each of a Coin-pump build (Beckoning Cat, Lion Dance → Portraits), a Coin-drain build (Oden, Hotpot, Sushi) and a multi-hit build (Sushi, Fireworks, Roasted Chestnuts). Roasted Chestnuts triggers on Joy, so it pairs with Fireworks there, not Sushi
- [ ] **Trap puzzles are real and learnable:** playtests hit each new card's trap (or its Skip reason, per the [Rarity & Puzzle Rubric](archetypes-and-themes.md#core-design-principles)) at least once, and the card's text and preview make the cause readable (a clogged Hotpot, Sushi stock wasted on a 1-Food guest, Oden placed before Portraits, Fireworks cloning the Monkey King)
- [ ] **No new strict dominance:** audit Oden against Spicy Skewers (Smelly Tofu settled by call 17), the Coin pumps against each other, and Fireworks against Lion Dance ([audit](content-catalog.md#overlap--strict-dominance-audit))
- [ ] **Night 5 boss balance:** with Hustler decks, sims show a fair Night 5 win rate against both rolled bosses (`run_sim.gd --hero=hustler`): Tengu's alternation and the Monkey King's clones are each beatable on one 6-slot lane without beasts. The sim report doesn't split Night 5 by boss yet
- [ ] **Every new card has:** JSON, skills, `locales/en.csv` rows, a catalog row with its Puzzle cell, and tests
- [ ] **Tests pass:** `bash tools/verify.sh` (import, GUT, data validation, gdlint, sim smoke + determinism) and `bash tools/verify_ui.sh` for the Hustler run from Start. Since 2026-12-28 the UI smoke goes Start → Hero Select; its first run picks the Tamer (it plays Beast Call), its second run begins with the default Hustler

## Changelog

- 2026-12-27: created. Slice 1 locked (Pern Jie): Hustler-first 5-Night Act 1 ending at Boss 1: Tengu; 8 new cards, 2 new guests, Interest and Hold. Shipped lists verified against `data/`.
- 2026-12-27: the Serving-1-only guest is named **Taster** (`taster`; Pern Jie). Gourmet, Scholar and Ascetic were ruled out because they already name other design-doc concepts; "Picky Guest" stays rejected. Docs only.
- 2026-12-27: Oden stats locked (Pern Jie: Common · Stocked · Food · Fee 1 · Serving 2/3/4 · Stock 3 · Restock 3 · extras drain up to 1/2/3 Coins; call 17 decided). Roasted Chestnuts stays on Joy, combos with Fireworks (call 16 closed; the discrepancy note is gone). Beckoning Cat notes Lucky Mallet's cut. Added the [Live-data tweaks](#live-data-tweaks-locked-2026-12-27) checklist (Vine Basket rework, Hanzaki and Baku downsides). The dominance check now targets Oden vs Spicy Skewers. Docs only.
- 2026-12-28: built the **Taster** (T2 · Common · F2 J1 · 3 Coins; enters only Serving-1 stalls) and a **Merchant** guest (T3 · Rare · F3 J3 · 12 Coins; pays Fees x2), placed in four new Act 1 groups (Nights 2-5). New building blocks: the `stall_stat_check` condition, and a `fee_multiplier` guest stat for the Merchant (removed with it, next entry). Oden's "Merchant extras" question was opened as a proposal (call 18).
- 2026-12-28: **the Merchant guest was replaced by the Noble** (Pern Jie): T3 · Rare · F3 J3 · 10 Coins · never enters Free stalls (`noble_refuses_free`). Removed `merchant_double_fee`, the `fee_multiplier` stat and `StallInstance.get_fee_for_guest` (nothing else used them), so Fees are plain `get_cost_to_guest` again. Groups renamed to `noble_caravan` (Night 3) and `noble_retinue` (Night 5), with the same compositions and weights. Removed Oden's call-18 "Merchant extras" note (call 18 retired). Recorded per-group sim rates (the sim now reports them) and corrected the old Merchant Night 3 claim. The Merchant idea (2 Stock per visit) moved to [Future guest ideas](archetypes-and-themes.md#future-guest-ideas-unbuilt).
- 2026-12-28: shipped the three [Live-data tweaks](#live-data-tweaks-locked-2026-12-27): Vine Basket draws 1 card on the first Restock each turn (new `draw_cards` effect; `vine_basket_bonus_play` removed, `grant_bonus_play` kept for Weaver's Shuttle), Hanzaki's failed or blocked Banish spends 1 Encounter and applies 1 Wet (`banish` gained `conditions` / `fallback_effects`; `validate_data.py` now checks nested blocks), Baku also applies 1 Lost after its cleanse. Tests, catalog, guides and skill-descriptions updated. Flagged an open question: 1-stack Encounter statuses expire before they matter (closed by the next entry).
- 2026-12-28: closed the 1 Wet / 1 Lost question (Pern Jie): new engine rule, **a freshly applied time status skips its first end-of-turn tick**; re-applying to an existing status does not re-arm it. Hanzaki, Akashita and Baku keep 1 stack, which now lasts through the guest's next turn. All time statuses last one turn longer; Paper Boats' 1 Wet now blocks two stalls. Status hover text updated ("starting the turn after it's applied"). Tests in `test_time_status_decay.gd`.
- 2026-12-28: **the five guest debuffs became trigger-consumed charges** (Pern Jie delegated the call: "you decide what's intuitive"). Wet, Lost, Bewitched, Spooked and Tingling are `stack_type: "trigger"` with no turn decay, so a debuff badge always means "how many more times this triggers". Each granted skill ends with the new generic `consume_status_stacks` effect, spent after the trigger call resolves (`TriggerSystem.after_trigger`), so the last stack still works and other skills on that trigger (Zen Garden) still see it. What one trigger is: Wet 1 per blocked stall entry, kept if another rule also blocked it (Closed, Noble at a Free stall, Taster, Trance); Lost 1 per movement check (once per turn's walk, whatever the speed; reversed or not); Bewitched 1 per serve checked (Stocked on entry, Service / Crowd on completion; blocked or not); Spooked / Tingling 1 per lowered Joy / Food fulfillment (none when there is nothing to lower). Paper Boats is back to skipping exactly the next stall; Hanzaki / Akashita's 1 Wet skips the next stall the guest would enter however far ahead, Baku's 1 Lost risks its next move. TriggerSystem now defers unregistering a skill during a trigger call to the end of the outermost call (no mutation mid-iteration). `stack_type: "time"` and the fresh-application grace stay for future statuses (tested with a test-only status). `validate_data.py` checks every charge status has a spender. Locale text, catalog, status-effect-system, game-loop, guides and skill-descriptions updated; tests in `test_charge_statuses.gd`. **Sim (greedy, 2000 seeds, vs 59452a9):** Hustler run victories 8 → 7, Nights 1-5 win rates 100 / 87.3 / 31.0 / 19.7 / 7.5% → 100 / 87.4 / 31.2 / 20.1 / 6.4%; Tamer 5 → 5, 100 / 83.5 / 28.9 / 20.3 / 5.1% → 100 / 83.5 / 28.7 / 22.1 / 4.7%: within noise. Big stacks (Fox / Dancer 8 Bewitched, Tanuki 5 Lost, Ghost Stories / Spicy Skewers 4) now last until they bite; the greedy bot rarely builds around them, so revisit their numbers in a targeted balance pass.

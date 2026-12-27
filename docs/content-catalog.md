# Content catalog

A living table of every entity in `data/`, with each entity's decision puzzle and an audit for overlaps and strict dominance. Every number below comes from `data/**/*.json` and the code that runs it (`src/skill_effects/`, `src/skill_conditions/`, `src/systems/`). Terms follow [docs/glossary.md](glossary.md). Hero pools, themes, renames and open calls live in [docs/archetypes-and-themes.md](archetypes-and-themes.md).

**Names:** entities are listed by their player-facing display name, with the id in backticks (the snake_case of that name). Display names come from `locales/en.csv` (keyed by `display_name_key`); an entity with no row falls back to its prettified id (`BaseDefinition.get_display_name`). When renaming an entity, update its id, filename, localization keys, references, and docs all at once so internal ids match display names.

**Design rule (Pern Jie): "Slay the Spire: there are no bad cards."**
- Every entity asks the player a clear, unique decision: a tradeoff, a placement, a timing or a synergy.
- No entity may be strictly better than another on every axis at once. The axes are stats, Fee, stock, tier scaling, synergy, rarity and shop odds.

**Contents**
1. [Rules that shape every puzzle](#rules-that-shape-every-puzzle)
2. [Stalls (24)](#stalls-24)
3. [Relics (7)](#relics-7)
4. [Spells (4)](#spells-4)
5. [Spirit Guests (13 core + summoned Cat)](#spirit-guests-13-core--summoned-cat)
6. [Bosses (2)](#bosses-2)
7. [Mythical Beasts (7)](#mythical-beasts-7)
8. [Status effects (14 files)](#status-effects-14-files)
9. [Enhancements (2)](#enhancements-2)
10. [Heroes (2 in data)](#heroes-2-in-data)
11. [Overlap & Strict-Dominance Audit](#overlap--strict-dominance-audit)
12. [Actual data/text bugs to fix](#actual-datatext-bugs-to-fix)
13. [Backlog (not in game data yet)](#backlog-not-in-game-data-yet)
14. [How to maintain this doc](#how-to-maintain-this-doc)
15. [Changelog](#changelog)

---

## Rules that shape every puzzle

These are verified engine rules. Most dominance calls below depend on them.

- **A Fee is only ever a gate.** A guest must hold at least the Fee in Coins to enter (`stall_instance.gd:187-213`, `can_serve_guest`). The Coins go nowhere, and the player never receives them. A higher Fee is therefore pure downside unless guests have Coins to spare. Fees can't go below 0, and neither can Serving (`stall_instance.gd:110-120`).
- **Jade** comes only from winning a night: 5, plus 1 if no Reputation was lost that night (`run_progression.gd:13-14,124-125`).
- **Banish is a win for the player.** The guest leaves with no Reputation loss (`turn_system.gd:612-618`), and it no longer counts toward finishing the night. A core guest who **drifts back** costs 1 Reputation (`turn_system.gd:598-609`). Summoned non-core guests (the Cat, beasts) cost nothing.
- **Stocked Stalls:** placing or upgrading a stall fills its stock. When stock hits 0, a restock timer starts, and a restock sets stock back to the restock amount; it doesn't add to it (`stall_instance.gd:229-246`). Timer restocks happen at turn start.
- **Every restock fires "Restock:" triggers**: timer, Delivery, Akashita, Peddler, Paper Offerings and the Gourd's bonus. The Gourd's bonus adds stock on top (stock + restock amount) and then fires the triggers. It can't re-trigger itself (`bonus_restock_effect.gd`; the Gourd marks itself spent first).
- **Midnight** comes, by default, when the last core guest leaves the Arriving queue (`midnight_threshold_fraction = 0.0`, `turn_system.gd:301,1087-1090`). The Midnight Bell moves it to 50%. Red Bean pulls guests out of the queue early, so it also brings Midnight sooner.
- **"Midnight:" skills fire once per stall, relic or guest.** Ones already on the street fire at Midnight. A stall or relic placed **after** Midnight, or a guest who arrives after it, fires its own Midnight: skills once, on placement or arrival (`trigger_system.gd`, `_catch_up_midnight`). So a late Mooncakes doubles and turns Free at once, a late Silk Market switches to Food, and a late Teahouse is Closed on arrival. A guest catches up after its own Arrive skills, on every arrival path: the Arriving queue, the Parade, Red Bean pulls, summons (Cat, Beast Call, Lantern Bearer minis) and clones. So a Spider Lady who arrives after Midnight (Midnight Bell, Red Bean, a Lantern Bearer mini) wants Food from the start. Queued guests never fire early: their skills only register when they arrive. The catch-up never re-fires other entities' skills, and entities that arrive during the Midnight moment itself catch up once, not twice. A Merge never re-fires either: the Midnight changes survive the upgrade. A clone copies its original's remaining needs, so a clone of a switched Spider Lady keeps her Food and has no Joy left to switch. Midnight-only **auras** (Moon Terrace) also switch on when placed late (`aura_system.gd`).
- **The Parade:** beasts in the Parade queue enter one per turn after Midnight, from the exit, walking against the flow (`turn_system.gd:1093-1104`). **Beast Call** summons immediately, onto any walkway tile, at any time.
- **Encounters:** a beast meets guests who are on its walkway tile and not inside a stall. Each guest can be met once per turn. An Encounter only counts, and uses up 1 of the beast's Encounters, if at least one of its Encounter skills succeeds (`turn_system.gd:893-953`). "Interact:" follow-ups run only after a successful Encounter.
- **Relics take a placement slot** (`game_session.gd:249-252`) and stay there for the rest of the run (`game_session.gd:363-371`). Act 1 has only 6 slots, so every relic competes with stalls for space.
- **Cards reset each night.** Stalls go back to the deck at their printed tier. Spells go to the discard pile and come back next night. Relics leave the deck for good (`deck_system.gd:95-100`, `run_progression.gd:127-131`).
- **Adjacency** means left/right in the same lane only (`CLAUDE.md`, Board System).
- **Card text fills `{param}` placeholders** from the skill entry's `parameters` (a stall tier's, guest's or relic's), falling back to the skill's defaults (`SkillDefinition.format_description` / `describe_entries`). Stall text is per tier (`StallDefinition.get_tier_description`). Skill text without placeholders is still pasted verbatim, and `tools/validate_data.py` rejects placeholders that name no parameter. A stall's, guest's or relic's top-level `description` replaces all of its skill text.
- **Shop odds** (`shop_system.gd:7-16,193-216`, `weighted_random.gd:19-39`): the shop rolls a rarity first (common 60, rare 30, epic 8, legendary 2), then picks uniformly inside that rarity. No legendary cards exist, so legendary rolls fall back to epic. Per stall pick, that gives:
  - common stalls (9): about **6.7% each**
  - rare stalls (8): **3.75% each**
  - epic stalls (5): **2% each**

  The extra slot picks spell, relic or enhancement with equal odds, then rolls rarity the same way. That gives:
  - **Beast Call 40%** of spell rolls; each common spell 20%
  - each common relic 20%; each rare relic 10%
  - Economical 60% / Healthy 40%

  Base Price is 3 / 4 / 6 Jade for common / rare / epic (`base_definition.gd:3-8`), shifted by −2…+1 (`PRICE_OFFSETS`).

---

## Stalls (24)

Columns:
- **Stats** read T1 / T2 / T3. A single value means the same at every tier.
- **Stocked:** Stock · Restock turns. **Service:** Capacity · Duration (turns).
- Each rarity heading gives the chance per shop stall pick (see above).
- **Folder:** 22 stalls sit in `data/stalls/tamer/`, but every stall has `hero_id: ""`, so all are neutral in the shop (see [archetypes doc](archetypes-and-themes.md#implementation-status-verified)).

### Starters (unshopable, `shopable: false`; in both heroes' starting decks)

| Name (id) | Rarity | Type | Need | Fee | Serving | Stock/Restock or Cap/Dur | Skills (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|---|---|---|---|---|
| Barley Tea (`barley_tea`) | Common (starter) | Stocked | Food | Free | 1 | Stock 2/3/4 · Restock 2 | none | Baseline filler that every guest can afford, including the 0-coin Cat. Spend a play on it now or hold the slot for a better card. Your first Merge practice | Vanilla by design (the Strike/Defend of Tofu). Same numbers as Pickles; Red Bean is the same plus 1 Fee |
| Stone Stacking (`stone_stacking`) | Common (starter) | Service | Joy | Free | 2 | Cap 1 · Dur 3/2/1 | none | Free Joy that any guest can afford. Merging it buys speed (T3 serves in 1 turn), not room | Vanilla by design. At T1 its numbers match Paper Boats and Blacksmith exactly (see audit) |

### Common (9 shopable, about 6.7% each)

| Name (id) | Type | Need | Fee | Serving | Stock/Restock or Cap/Dur | Skills (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|---|---|---|---|
| Footbath (`footbath`) | Service | Joy | 2 | 2 | Cap 2 · Dur 3/2/1 | **Serve:** remove all debuffs from the guest (aura-tagged ones excepted) | Wash guests clean after your debuff stalls or a Fox/Tanuki/Akashita Encounter. It works against Zen Garden and Baku, which want debuffs. Fee 2 shuts out poor guests | Cleanse overlap (Healthy, Baku). Renamed from Fish Spa (2026-12-27) |
| Mooncakes (`mooncakes`) | Stocked | Food | 1 | 1 | Stock 4 · Restock 4/3/2 | **Midnight:** Serving ×2 and Fee becomes Free (`midnight_feast`, value_multiplier 2) | Weak early, strong in the tail. Placed after Midnight it doubles and turns Free at once. The Midnight Bell lengthens the payoff | Text now says Serving and Free (fixed 2026-12-27) |
| Paper Boats (`paper_boats`) | Service | Joy | Free | 2 | Cap 1/2/3 · Dur 3 | **Serve:** apply **1** Wet (blocks stall entry; loses 1 stack per turn). That is usually exactly the next stall | Every guest it serves skips the next stall. Place it before a stall they should bypass (a full or Smelly one), never right before your best stall | Same T1 numbers as Stone Stacking |
| Pickles (`pickles`) | Stocked | Food | Free | 1 | Stock 2/3/4 · Restock 2 | **Restock:** a Kappa joins the Parade (every restock) | Free food that fills the Parade with coin thieves. It is good with Parade Deck (queued beasts count) and bad without beast payoffs. Restock speed doubles as Kappa speed | Same numbers as Barley Tea. Text now says the Parade (fixed 2026-12-27) |
| Red Bean (`red_bean`) | Stocked | Food | 1 | 1 | Stock 2/3/4 · Restock 2 | **Restock:** the next queued guest arrives now, with **3 Bewitched** (`spawn_next_from_queue`) | Tempo control: pull guests in early, which also **brings Midnight sooner**. It feeds Zen Garden and Baku, but floods the street | Barley Tea numbers plus 1 Fee. Text now says Arriving (fixed 2026-12-27) |
| Teahouse (`teahouse`) | Service | Joy | 1 | 1 | Cap 2/3/4 · Dur 4 | **Serve:** Well Rested (×2 on every later fulfillment, all night). **Midnight:** becomes Closed (no entry, no service) | Put it at the head of the lane so guests carry ×2 into every later stall. It is dead after Midnight. Well Rested makes a Serving-1 stall serve exactly 2, which Ascends the Tea Master. Samurai ignores it | Placed after Midnight, it is Closed at once (catch-up). Renamed from Rest House (2026-12-27) |
| Smelly Tofu (`smelly_tofu`) | Stocked | Food | 2 | 3/4/5 | Stock 2 · Restock 3 | **Aura (1):** adjacent stalls get Smelly (−1 Serving; doesn't stack) | The biggest common Food number, but it taxes its neighbours. Put it at a lane end or beside Blacksmith (immune), a relic or a Serving-0 stall. It drags Shadow Puppets down | Flagship tradeoff ✅ |
| Spicy Skewers (`spicy_skewers`) | Stocked | Food | 1 | 2 | Stock 2 · Restock 3/2/1 | **Serve:** apply **4** Tingling (−1 to each Food fulfillment for 4 turns) | Cheap, fast Food that sabotages the guest's next Food stops. Put it last in the Food run, before Zen Garden, or follow it with Footbath | OK |
| Zen Garden (`zen_garden`) | Service | Joy | 1 | 1 | Cap 1 · Dur 2 | **Before serving:** +**1/2/3** fulfillment if the guest has any debuff (`zen_garden_debuff_bonus` bonus by tier) | The debuff payoff. Place it after Spicy Skewers, Ghost Stories, Paper Boats, Red Bean or beasts. Nearly worthless on clean guests; cap 1 is the bottleneck | Renamed from Yoga Mats (2026-12-27); Monk pool call still open |

### Rare (8, 3.75% each)

| Name (id) | Type | Need | Fee | Serving | Stock/Restock or Cap/Dur | Skills (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|---|---|---|---|
| Ghost Stories (`ghost_stories`) | Service | Joy | 2 | 4 | Cap 2/3/4 · Dur 3 | **Serve:** apply 4 Spooked (−1 to each Joy fulfillment for 4 turns) | Big Joy now, less Joy later. Put it last in the Joy run, or follow it with Zen Garden | Renamed from Ancient Theatre (2026-12-27) |
| Parade Deck (`parade_deck`) | Service | Joy | 2 | 0 + 1 per beast (dynamic `*`) | Cap 1/2/3 · Dur 2 | **Turn start:** +1 Serving per beast **in the Parade queue and on the street** (`scale_stat_by_beast_count_effect.gd:27-30`) | Serving 0 until beasts exist. Pickles' queued Kappas count **before** Midnight, so early value is possible | Renamed from Beast Shrine (2026-12-27) |
| Blacksmith (`blacksmith`) | Service | Joy | 2 | 2 | Cap 1/2/3 · Dur 3 | **Before any status:** block it, buffs included (`always` condition). Blocks Smelly, Moonlit, Lucky Frog (status) | Neighbour for Smelly Tofu, but it also refuses Moonlit and Lucky Frog. Blocking buffs is an intended double edge (archetypes doc) | **Near-dominated** at T1 by Stone Stacking (see audit). The only harmful stall status in shipped data is Smelly |
| Sumo Ring (`sumo_ring`) | **Crowd** (`bulk_service`) | Joy | 2 | 2 | Cap 2 · Dur 4/3/2 | Waits for 2 guests (each waits up to 3 turns, and the timer resets when another enters), then serves both. **After the Crowd serve:** Banish the guest with the lowest remaining need of this stall's type (ties: the later arrival) | Pair guests on purpose. Banishing is a removal with no Reputation loss, so it pairs with Paper Offerings. Samurai is immune. A lone guest may wait and get nothing | Renamed from Dojo (2026-12-27) |
| Pufferfish (`pufferfish`) | Stocked | Food | 3/4/5 | 2/3/4 | Stock 3 · Restock 3 | **Serve with stock left at 0:** Banish that guest | Every third buyer is Banished, a free removal. Merging raises the Fee too (T2 = 4 shuts out Hungry Travelers), so tiering up is a real tradeoff | Fugu thrill-eating gag kept (archetypes doc) |
| Silk Market (`silk_market`) | Service | Joy → Food at Midnight | 1/2/3 | 2/3/4 | Cap 2 · Dur 2 | **Midnight:** this stall becomes a Food stall (placed after Midnight: Food at once) | Joy before Midnight, Food after. It mirrors Spider Lady's switch. The Fee climbs with tier | Kept as Silk Market (it was briefly Silk Weaving Tent on 2026-12-27) |
| Unagi (`unagi`) | Stocked | Food | 2 | 3/3/4 | Stock 1, then +1 per previous restock this night (1, 1, 2, 3…) · Restock 4/3/2 | **Restock:** +1 stock per earlier restock (`state_bonus_stock`; counter resets each night) | Slow starter that ramps all night. Play it early; extra restocks (Delivery, Akashita, the Gourd's bonus) speed the ramp. T2 adds only restock speed | OK |
| Paper Offerings (`paper_offerings`) | Stocked | **Any** (picks one of the guest's unfulfilled needs at random) | Free | 4 | Stock 1/2/3 · **never auto-restocks** | **Banish (any guest, anywhere):** restock this stall | A Banish battery: one big serving, refilled by Sumo Ring, Pufferfish and Hanzaki. Dead weight in a deck without Banish | Renamed from Whispering Altar (2026-12-27) |

### Epic (5, 2% each)

| Name (id) | Type | Need | Fee | Serving | Stock/Restock or Cap/Dur | Skills (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|---|---|---|---|
| Candied Fruit (`candied_fruit`) | Stocked | Food | **3/2/1** (falls with tier) | 1 | Stock 2 · Restock 4 | **Serve:** if the guest's Food is at least 50% fulfilled, fulfill all remaining Food | A finisher: place it late in the lane, after other Food. Merging makes it cheaper (inverse Fee scaling). A Fee of 3 at T1 shuts out poor guests | Renamed from Candy Nuts Stand (2026-12-27) |
| Mochi (`mochi`) | Stocked | Food | 1 | 1 (+ run bonus) | Stock 1 · Restock 5/4/3 | **Each restock after Midnight:** +1 to a bonus that every Mochi serve adds for **the rest of the run** (`GameManager.persistent_data`, run-scoped, shared by all copies; `game_manager.gd:10,84`) | A long investment, terrible early. It wants extra restocks after Midnight (Delivery, Akashita) and a longer post-Midnight window (Midnight Bell). The card's Serving never shows the bonus | Text now says Serving and the rest of the run (fixed 2026-12-27). Renamed from Magic Mochi Stand (2026-12-27) |
| Moon Terrace (`moon_terrace`) | Service | Joy | Free | 1 | Cap 1 · Dur 2 | **Aura (1), after Midnight:** adjacent stalls get Moonlit **+1/+2/+3** Serving by tier (not itself) | A weak body that hides post-Midnight power. Sandwich it between your two best stalls. It competes with relics for slots (archetypes doc, open call) | Text now states +1/+2/+3 Serving by tier (fixed 2026-12-27). Renamed from Moon Shrine (2026-12-27); its status now reads "Moonlit" |
| Shadow Puppets (`shadow_puppets`) | Service | Joy | 1 | `*` = average of adjacent stalls' Serving (rounded down; 0 with no neighbours; recalculated each turn start) | Cap 2/3/4 · Dur 4 | `average_adjacent_value` (any need type counts) | Place it between your two highest-Serving stalls, Food included. Smelly neighbours drag it down; Moonlit neighbours lift it | OK |
| Spirit Medium (`spirit_medium`) | Service | Joy | 1 | 1/2/3 | Cap 3 · Dur 2 | **Serve:** Trance (`trance`). The guest can **never enter another stall**, and beasts' Encounter boons on them are ×2 (fulfill, Coins, cleanse count; not the beasts' statuses) | Commits guests to the Parade. Only worth it late in the lane or when beasts, spells or the Cat will finish them. Otherwise they drift back (−1 Reputation) | Huge hidden downside. Trance now has description text (fixed 2026-12-27). Renamed from Spirit Hall (2026-12-27) |

---

## Relics (7)

All relics: `hero_id: ""`, permanent once placed, and they take a slot for the rest of the run. Odds per relic roll: commons 20% each, rares 10% each.

| Name (id) | Rarity | Skills (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|
| Gourd (`gourd`) | Common | **First restock each night (any stall):** add a second full restock on top (stock + restock amount) | Which stall restocks first? Aim it at your best Serving or Unagi. The bonus is a real restock: Pickles, Red Bean, Unagi, Mochi and Vine Basket fire for it too | "Once per level" → Night |
| Weaver's Shuttle (`weavers_shuttle`) | Common | **Turn 1:** +1 card play | Opening tempo: two stalls down before the first guests. It needs no build, but does nothing after turn 1. Is that worth a permanent slot? | Overlaps Vine Basket (audit). Renamed from Loom (2026-12-27) |
| Lucky Frog (`lucky_frog`) | Common | **First upgrade each night (any stall):** apply the Lucky Frog status (`lucky_frog_buff`, +1 Serving; max 1) | Rewards a Merge or Roof Raising every night. Choose which stall gets the +1 | Text now states +1 Serving (fixed 2026-12-27). Status now reads "Lucky Frog" (was "Lucky Frog Buff") |
| Parade Offering (`parade_offering`) | Rare | **Arrive (beasts only):** +2 Encounters | Every beast does more: more boons, and more Bewitched, Lost, Wet and Kappa theft | Renamed from Moonlit Offering (2026-12-27), which clashed with the Moonlit status. Text now says Arrive and Encounters (fixed 2026-12-27) |
| Parade Scroll (`parade_scroll`) | Rare | **Play:** choose 1 of 3 beasts from Baku, Nine-Tailed Fox, Hanzaki, Tanuki, Akashita, Qilin. **Night start:** add the chosen beast to the Parade (it walks after Midnight). Mid-night play catches up at once | A permanent, fixed beast every night. Pick the one whose boon/downside suits your whole run | Overlaps Beast Call (audit). Renamed from Mystical Scroll (2026-12-27). Text now says the Parade (fixed 2026-12-27) |
| Midnight Bell (`midnight_bell`) | Rare | **Night start:** Midnight comes when the queued core guests drop to 50% (`set_midnight_threshold` 0.5) | It doubles the post-Midnight window for Mooncakes, Moon Terrace, Mochi and Silk Market, and brings the Parade earlier. It also closes the Teahouse earlier | Renamed from Ox Hour Bell (2026-12-27) |
| Vine Basket (`vine_basket`) | Rare | **Restock (any stall), once per turn:** +1 card play (resets at turn start) | A restock-tempo engine: build Stocked stalls that restock often. Delivery becomes free (it gives its play back) | Overlaps Weaver's Shuttle (audit) |

---

## Spells (4)

Spells return every night (to the discard pile, then reset).

| Name (id) | Rarity | Target | Effect (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|---|
| Beast Call (`beast_call`) | Rare (40% of spell rolls) | A walkway tile | Choose 1 of 3 from Baku, Nine-Tailed Fox, Hanzaki, Tanuki, Akashita, Qilin. Summon it **now** on that tile, even before Midnight | Which beast, where and when. The only way to get a beast before Midnight or into a precise spot. In the Tamer starting deck | Same pool as Parade Scroll (audit). No `hero_id` key (defaults to neutral) |
| Roof Raising (`roof_raising`) | Common | An upgradeable stall | Upgrade it one tier (refills stock) | A Merge without a duplicate. Which stall's tier is worth a play? It triggers Lucky Frog | Renamed from Forge Ahead (2026-12-27): "Forge" is reserved for status-blocking |
| Delivery (`delivery`) | Common | A Stocked stall | Restock it (sets stock to full) and fire "Restock:" triggers | Refill and trigger: a Kappa, a Red Bean pull, a Mochi growth, a Vine Basket play. Wasted on a nearly full stall | Text now says Stocked Stall (fixed 2026-12-27) |
| Blessing (`blessing`) | Common | A walkway tile with a guest | Fulfill 1 random unfulfilled need of one guest there | A last-second save for a guest about to drift back, or a finisher for guests in Trance | Renamed from Spirit Touch (2026-12-27) |

---

## Spirit Guests (13 core + summoned Cat)

Needs are F = Food, J = Joy. Speed is in tiles per turn. "Nights" are the levels whose guest groups include the guest (`data/levels/`).

| Name (id) | Tier · rarity | Needs · Coins · Speed | Skills (actual) | Nights | Unique decision puzzle | Flags |
|---|---|---|---|---|---|---|
| Hungry Traveler (`hungry_traveler`) | T1 · C | F3 · 3 · 1 | none | 1–3 | Food-only baseline with a tight budget: three Fee-1 meals, or Free food | **Vanilla.** No puzzle beyond its need/budget. Renamed from Hungry Ghost (2026-12-27); Food half of the starter pair with Playful Child |
| Playful Child (`playful_child`) | T1 · C | J3 · 3 · 1 | none | 1–4 | Joy-only mirror of Hungry Traveler | **Vanilla.** Renamed from Playful Spirit, then Pinwheel Child (2026-12-27); the pinwheel prop that says Joy isn't built yet |
| Pilgrim (`pilgrim`) | T1 · C | F2 J2 · 5 · 1 | none | 1–3 | Needs both; the only T1 rich enough for Fee-2 stalls | **Vanilla.** Renamed from Wandering Shade (2026-12-27) |
| Elder (`elder`) | T2 · C | F1 J4 · 3 · 1 | **Arrive:** his service takes twice as long | 2, 4, 5 | Clogs Service stalls: give him high-Serving, high-capacity stalls so he doesn't block others | Text now says Arrive: (fixed 2026-12-27). Renamed from Old Man (2026-12-27) |
| Cat Lady (`cat_lady`) | T2 · R | J2 · 2 · 1 | **Arrive:** summon a Cat | 2, 4, 5 | Cheap Joy guest whose Cat needs Free Food | Pairing kept (archetypes doc) |
| Dancer (`dancer`) | T2 · R | J3 · 3 · 1 | **Ascend:** 8 Bewitched on guests within 1 walkway step | 2, 4 | Satisfying her hurts the guests beside her. Time her Ascend for when the walkway near her is empty | OK (text says Bewitched since 2026-12-27) |
| Drunkard (`drunkard`) | T3 · C | J4 · 4 · 1 | **Enter a stall:** reset the service timer of the other guests **in that stall** (`reset_service_durations_effect.gd`) | 3, 5 | Every stall he enters restarts the guests already being served there. Keep him out of busy Service Stalls: let him enter empty ones, or give him one big Joy serving (Ghost Stories, Well Rested) | **Prop:** holds the lacquered gourd (`prop_medicine_gourd`) |
| Ninja (`ninja`) | T3 · C | F2 J2 · 4 · **2** | none (speed stat) | 3, 5 | Moves 2 tiles a turn, so he passes stalls fast. Wet, Lost and long stalls matter more | Weak puzzle (speed only) |
| Peddler (`peddler`) | T3 · C | F4 · 2 · 1 | **Served when stock hits 0:** restock that stall | 3, 5 | Helps you, but only 2 Coins: route him to a Free stall that is about to empty | Renamed from Apothecary (2026-12-27). **Prop:** none (plain spirit; the gourd moved to the Drunkard) |
| Samurai (`samurai`) | T3 · R | F4 J2 · 6 · 1 | Ignores **all** statuses (buffs too) and can't be Banished | 3, 5 | Counters debuff and Banish builds, and also ignores Well Rested and Trance. You need raw Serving | Intended double edge; text now says "Ignores all statuses, good and bad" (fixed 2026-12-27) |
| Tea Master (`tea_master`) | T4 · R | F3 J3 · 3 · 1 | **Need fulfilled by exactly 2:** Ascend at once | 4 | Tune a Serving to exactly 2 (Stone Stacking, Paper Boats, Spicy Skewers, Well Rested on Serving 1) | Renamed from Seamstress (2026-12-27). **Prop:** a tea master's cap and a clay teapot (`prop_rikyu_cap`, `prop_teapot`) |
| Lantern Bearer (`lantern_bearer`) | T4 · R | F2 J5 · 8 · 1 | **Arrive:** summon 2 copies of one random queued guest type (not a boss or Lantern Bearer). Each has one of that type's needs at 1 and 1 Coin; the queue is unchanged | 4, 5 | Two extra 1-need core guests with 1 Coin: they want Free stalls, and each drift back costs Reputation | Text: see bugs |
| Spider Lady (`spider_lady`) | T4 · R | J8 · 8 · 1 | **Midnight:** all remaining Joy becomes Food (arriving after Midnight: Food at once) | 4 | Plan two halves: Joy before Midnight, Food after. The Silk Market follows her. With the Midnight Bell or Red Bean she can arrive after Midnight, already wanting 8 Food | OK |
| Cat (`cat`, summoned) | T0 · C, not core | F1 · **0** · 1 | **Ascend:** +1 Joy to guests within 1 walkway step | 2, 4, 5 (via Cat Lady) | 0 Coins, so only Free Food feeds it (Barley Tea, Pickles, Paper Offerings, Mooncakes after Midnight). Feed it near Joy guests. It costs nothing if it leaves wanting | Pet template (archetypes doc) |
| Matchmaker (`matchmaker`, **placeholder**) | T2 · C | F2 J2 · 3 · 1 | none | **none:** not in any level, run, discover pool or the Parade, so Act 1 is unchanged | Placeholder unit, no puzzle yet | **Prop:** holds the red thread spool (`prop_thread_spool`). Design pending: planned as the guest half of a Matchmaker guest + stall **Thematic Synergy Pair** around the red thread of fate ([archetypes doc](archetypes-and-themes.md#thematic-synergy-pairs)) |

The Matchmaker (`data/guests/matchmaker.json`, added 2026-12-27) is a placeholder: a vanilla F2 J2 body that exists so the thread-spool prop has a guest. It is not counted in the 13 core guests above. It is planned to pair with the Monk's backlog Matchmaker stall (Bonded, the red thread of fate) as a Thematic Synergy Pair; how the mechanics split between guest and stall is still to design (see [archetypes doc](archetypes-and-themes.md#thematic-synergy-pairs)).

## Bosses (2)

Night 5 (`level_5.json`) picks one boss at random, and it arrives first (`run_progression.gd:58-59,101-103`).

| Name (id) | Tier · rarity | Needs · Coins | Skills (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|---|
| Tengu (`tengu`) | T5 · Legendary | J10 · 8 | **Joy fulfilled:** remaining Joy becomes Food. **Food fulfilled:** remaining Food becomes Joy | Alternate Joy and Food stalls along its route, with big single servings | OK |
| Monkey King (`monkey_king`) | T5 · Legendary | F3 J3 · 8 | **Need fulfilled, needs remain:** clone itself (current needs and Coins; the clone can clone too) | Finish it in as few fulfillments as possible (big Serving, finishers), or the clones snowball into Reputation losses | Sensitivity assessed in archetypes doc |

## Mythical Beasts (7)

All are non-core, have 0 Coins and speed 1, arrive from the exit, and walk against the flow. Their need is Encounters (`interact` in data).

| Name (id) | Encounters | Boon | Downside | How it enters | Unique decision puzzle | Flags |
|---|---|---|---|---|---|---|
| Akashita (`akashita`) | 3 | **Arrive:** restock every Stocked Stall that isn't full (fires "Restock:" triggers) | **Encounter:** 1 Wet on the guest (always succeeds) | Beast Call, Scroll | A mass restock, but Wet guests skip their next stall | OK |
| Baku (`baku`) | 3 | **Encounter (guest has a debuff):** remove 1 debuff and fulfill 1 random need | none on itself; only meets debuffed guests | Beast Call, Scroll | Pair it with your own debuff stalls | **No downside** (audit) |
| Hanzaki (`hanzaki`) | 3 | **Encounter:** Banish the guest if the guest's total remaining needs ≤ Hanzaki's remaining Encounters | none | Beast Call, Scroll | Sweep up nearly finished guests, so their thresholds shrink (3, 2, 1) | **No downside** (audit). Tone: "devour" framing |
| Kappa (`kappa`) | **1** | none on itself (the boon lives on Pickles) | **Encounter:** steal 1 Coin (it keeps it) | Pickles only | Each Kappa can price one guest out of a Fee stall | **No boon** (audit). Wet rejected for Kappa (archetypes doc) |
| Nine-Tailed Fox (`nine_tailed_fox`) | 3 | **Encounter (guest has Joy):** fulfill 2 Joy | **Then:** 8 Bewitched (25% chance each serve fails, for 8 turns) | Beast Call, Scroll | Big Joy, but the guest becomes unreliable. Best on guests close to done | Displays as "Nine-Tailed Fox" (hyphen fixed 2026-12-27) |
| Qilin (`qilin`) | 3 | **Encounter:** +3 Coins (×2 on guests in Trance) | **Encounter:** +1 High Hopes (`high_hopes`; −1 extra Reputation per stack if the guest drifts back) | Beast Call, Scroll | Coins let guests afford Fee stalls, but you must then finish them. Cleanse removes the burden; Samurai blocks it | Text now names High Hopes and its Reputation penalty (fixed 2026-12-27). Renamed from Gilded Burden (2026-12-27); the `curse` tag is removed |
| Tanuki (`tanuki`) | 3 | **Encounter (guest has Food):** fulfill 2 Food | **Encounter:** 5 Lost (25% chance to walk backwards, for 5 turns). It applies even to Joy-only guests | Beast Call, Scroll | Feeds Food guests, but scatters every guest it meets | OK |

---

## Status effects (14 files)

"Time" statuses lose 1 stack per turn; "passive" ones last until removed. All 14 now have player-facing description text in `locales/en.csv` (`description_key`), shown on the Hanafuda hover stack and the street hover (2026-12-27).

| Status (id) | Kind | On | Effect (actual) | Sources |
|---|---|---|---|---|
| Bewitched (`bewitched`) | Debuff, time, max 10 | Guest | 25% chance a serve fails | Red Bean (3), Nine-Tailed Fox (8), Dancer (8) |
| Closed (`closed`) | Debuff, passive | Stall | Blocks entry and service | Teahouse at Midnight |
| High Hopes (`high_hopes`) | Debuff (tag `debuff`), passive, max 99 | Guest | **Drifted back:** −1 Reputation per stack, on top of the normal −1 | Qilin |
| Lost (`lost`) | Debuff, time | Guest | 25% chance to walk backwards | Tanuki (5) |
| Lucky Frog (`lucky_frog_buff`) | Buff, passive, max 1 | Stall | +1 Serving | Lucky Frog |
| Moonlit (`moonlit_1..3`) | Buff, passive, aura | Stall | +1 / +2 / +3 Serving (one status id per tier) | Moon Terrace T1/T2/T3 |
| Smelly (`smelly`) | Debuff, passive, aura, max 1 | Stall | −1 Serving | Smelly Tofu |
| Trance (`trance`) | Buff, passive | Guest | Can't enter stalls; Encounter boons ×2 | Spirit Medium |
| Spooked (`spooked`) | Debuff, time | Guest | −1 to each Joy fulfillment | Ghost Stories (4) |
| Tingling (`tingling`) | Debuff, time | Guest | −1 to each Food fulfillment | Spicy Skewers (4) |
| Well Rested (`well_rested`) | Buff, passive | Guest | Fulfillment ×2 (applied before the ±1 modifiers) | Teahouse |
| Wet (`wet`) | Debuff, time | Guest | Blocks stall entry | Paper Boats (1), Akashita (1) |

## Enhancements (2)

Both apply to Stocked Stalls only (`applicable_to.operation_models: ["product"]`). Service Stalls have no enhancements today. Shop stalls also roll a 5% chance to come pre-enhanced, under the same target rules (`EnhancementDefinition.can_apply_to`).

| Name (id) | Rarity | Effect (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|
| Economical (`economical`) | Common | −1 Serving, −1 Fee | Lower the gate for poor guests (Hungry Traveler, Peddler, Lantern copies), at the cost of Serving. Good on Smelly Tofu (2 → 1 Fee) or Pufferfish | Targets need Fee ≥ 1 and Serving ≥ 2 at every tier (`applicable_to.min_stats`), so Free and Serving-1 stalls are never offered, rolled or applied. Valid: Smelly Tofu, Spicy Skewers, Pufferfish, Unagi. Text now says Fee (fixed 2026-12-27) |
| Healthy (`healthy`) | Rare | +1 Fee; **Serve:** remove 1 debuff | Cleanse on a Food stall, paid for with the guest's Coins | Text now says Fee (fixed 2026-12-27) |

## Heroes (2 in data)

| Codename (repo id) | Reputation · Jade | Opening hand | Starting deck | Passive / exclusive | Status |
|---|---|---|---|---|---|
| **Tamer** (`tamer`) | 10 · 8 | 3 | Barley Tea ×3, Stone Stacking ×3, Roof Raising ×1, Beast Call ×1 | none / none | The only hero the game starts (`level_flow_manager.gd:39`) |
| **Hustler** (`hustler`) | 10 · 10 | 3 | Barley Tea ×3, Stone Stacking ×3 | none / none | Reachable only through the simulator (`--hero=hustler`) |
| **Monk** (planned) | n/a | n/a | n/a | n/a | No hero JSON |

---

## Overlap & Strict-Dominance Audit

Verdicts:
- **Strictly dominates:** A is at least as good as B on every axis and better on one, with no synergy or availability reason to pick B.
- **Near-dominated:** dominated except in a narrow situation.
- **Overlapping role:** they compete for the same job, but each has a real reason to exist.
- **Fine:** a real tradeoff exists.

No pair in the current data is a clean **strict dominance**. Fee is pure downside and Serving is pure upside, but every close pair is separated by a skill, a tier curve, shop availability or a synergy. The near misses are below.

### Near-dominated / trap

| # | Pair | Numbers | Verdict | Why it isn't strict, and the suggestion |
|---|---|---|---|---|
| D1 | **Blacksmith** (rare) vs **Stone Stacking** (starter) | T1 both: Joy, Serving 2, Dur 3, Cap 1. Blacksmith adds Fee 2 plus immunity to every status | **Near-dominated at T1** | Its immunity only helps next to Smelly Tofu, the only harmful stall status in shipped data. Closed only ever hits the Teahouse itself. It also blocks Moonlit and Lucky Frog. At T2/T3 it trades Stone Stacking's speed (Dur 2/1) for capacity (2/3): equal throughput at T3. Pern Jie's intent: Blacksmith matters because the beast tradeoff archetype will add harmful stall statuses. Until those exist, give it more body (e.g. Fee 1, or Serving 3) or make its card say "Ignores all statuses, good and bad" so the puzzle is legible. *Suggestion only* |

### Near-duplicate chassis (same numbers, different skill)

| # | Pair | Numbers | Verdict |
|---|---|---|---|
| N1 | **Barley Tea / Pickles / Red Bean** | Food, Serving 1, Stock 2/3/4, Restock 2 for all three. Fee: Free / Free / 1 | **Fine.** Pickles is Barley Tea plus a Kappa per restock: worse without beast payoffs, better with Parade Deck. Red Bean adds 1 Fee and a tempo/Bewitched pull. Barley Tea is unshopable, so you can't buy the vanilla. Three stalls on one chassis is lazy, though: give Pickles or Red Bean its own curve (e.g. Red Bean Stock 3, Restock 3) |
| N2 | **Stone Stacking / Paper Boats / Blacksmith** | Identical at T1: Serving 2, Dur 3, Cap 1. Fee: Free / Free / 2 | Stone vs Boats: **fine** (Wet is the puzzle, and their T2/T3 curves diverge into speed vs capacity). Boats and Blacksmith share the whole Cap 1/2/3 · Dur 3 curve. Blacksmith vs Stone: see D1 |
| N3 | **Footbath vs Stone Stacking** | Same Serving 2 and Dur 3/2/1. Footbath: Fee 2, Cap 2, cleanse | **Fine.** Fee 2 against capacity and cleanse |
| N4 | **Pilgrim vs Ninja** | Both F2 J2. Pilgrim: 5 Coins, speed 1, T1. Ninja: 4 Coins, speed 2, T3 | **Fine,** but the Pilgrim is the vanilla version. See weak puzzles |

### Overlapping roles

| # | Group | Members (verified behaviour) | Verdict |
|---|---|---|---|
| O1 | **Beast choice: Beast Call vs Parade Scroll** | Both offer 1 of 3 from the **same 6-beast pool** (Baku, Fox, Hanzaki, Tanuki, Akashita, Qilin) with the same choice overlay. Beast Call: rare spell, 40% of spell rolls, in the Tamer starting deck. It summons **now**, on a chosen tile, even before Midnight, rerolls its 3 choices on every cast, and comes back every night. Scroll: rare relic, 10% of relic rolls, takes a permanent slot, locks one beast for the run, and adds it to the Parade every night (after Midnight, from the exit) | **Overlapping role, not dominance:** tactical vs permanent. The shared pool and overlay make them feel like the same card. Suggest a different pool for the Scroll (rarer or bigger beasts, or "2 beasts per night"), or naming both as Parade cards so the split reads as call now vs every night |
| O2 | **Bonus plays: Weaver's Shuttle vs Vine Basket** | Weaver's Shuttle: common, +1 play on turn 1 only. Vine Basket: rare, +1 play on any turn when a stall restocks (once per turn). On turn 1 the street has no stalls, so nothing restocks and Vine Basket gives nothing | **Overlapping role.** Vine Basket outclasses Weaver's Shuttle in any Stocked build over a night. Weaver's Shuttle's niche is a Service-heavy deck and guaranteed opening tempo. Both cost a permanent slot. Suggest giving Weaver's Shuttle something Vine can't (e.g. "Turn 1: +1 play and draw 1", or "the first stall each night is placed at T2") |
| O3 | **Cleanse: Footbath vs Healthy vs Baku** | Footbath: Joy service, Fee 2, removes **all** debuffs. Healthy: enhancement for Stocked stalls only, +1 Fee, removes **1** per serve. Baku: beast, only meets debuffed guests, removes 1 and fulfills 1 random need; after Midnight unless Beast Called | **Fine:** different delivery (Joy slot, Food slot, Parade). All three remove High Hopes and Bewitched. Zen Garden wants the opposite, which makes a good puzzle |
| O4 | **Restock sources** | Timer, Gourd (bonus once per night), Delivery (spell, refill + triggers), Akashita (all Stocked stalls on Arrive), Peddler (enemy guest), Paper Offerings (self, on Banish), Unagi (self-ramping), Vine Basket (payoff). Every source fires Restock: payoffs | **Fine** |
| O5 | **Beast amplifiers: Parade Offering vs Spirit Medium vs Parade Deck** | Parade Offering: +2 Encounters for every beast (more boon and more downside). Spirit Medium: ×2 boons on guests in Trance, who can't use stalls. Parade Deck: Serving per beast | **Fine:** three different levers |
| O6 | **Status-block mirror: Samurai vs Blacksmith** | Both `block_status` with the `always` condition | **Intended mirror** (guest vs stall) |
| O7 | **8 Bewitched: Dancer vs Nine-Tailed Fox** | Same status and stacks: an enemy Ascend vs a player beast | **Fine.** Bewitched has a consistent identity |
| O8 | **Midnight Food: Mooncakes vs Mochi** | Both Fee 1, Serving 1. Mooncakes: common, Stock 4, ×2 and Free at Midnight (at once if placed later). Mochi: epic, Stock 1, run-long growth | **Fine:** burst now vs run investment |

### Weak or missing puzzles (suggestions only)

| Entity | Problem | Proposal |
|---|---|---|
| Hungry Traveler / Playful Child | Vanilla baselines; the only decision is need type plus a 3-Coin budget | Fine as Night 1 teachers. The name and prop should telegraph the need (archetypes doc). Optional micro-skill for later Nights: Hungry Traveler "+1 Food need if it passes a Food stall without eating" (impatient hunger) |
| Pilgrim | Vanilla. 5 Coins is its only quirk | Lean into "the rich one": "Ascend: +1 Coin to guests within 1 step" (a generous pilgrim). That turns Fee stalls near it into a puzzle |
| Ninja | Speed is a stat, not a skill | Fine for a T3. Could add "ignores Wet" (a nimble runner) to make it a counter-unit |
| Stone Stacking / Barley Tea | Vanilla starters | Fine (StS starters). If the Monk adopts them, a Monk relic could reward Free stalls |
| Kappa | No boon on the beast itself (the boon is Pickles' free food) | Violates "every beast has boon + downside". Wet was rejected as too harsh. Small boon options: "Encounter: steal 1 Coin, then fulfill 1 Joy (a prank is fun)", or "Ascend: restock the nearest Pickles" |
| Baku | Pure boon (its condition is the only cost) | Options: "eats all statuses, buffs too" (it eats good dreams as well, hurting Well Rested and guests in Trance), or "Encounter: the guest also loses 1 Coin" |
| Hanzaki | Pure boon (Banish is a free removal) | Options: "Banished guests' stall loses 1 stock" (it muddies the water), or "Hanzaki blocks the walkway: guests on its tile can't move this turn" |
| Candied Fruit | Clear finisher, but cap/stock 2 and Restock 4 make it rare to trigger | Fine. Watch it in balance sims |

---

## Actual data/text bugs to fix

Each item was verified against data and code. Skill text fills `{param}` placeholders from parameters, but text written without them is pasted verbatim (`SkillDefinition.format_description`).

None open. The card-text, glossary and status-tooltip pass on 2026-12-27 fixed every row that was listed here (missing numbers, unnamed High Hopes, and the old glossary terms in card and UI text). Status descriptions now live in `locales/en.csv` (`description_key`), and the Hanafuda hover stack and street hover show those descriptions.

---

## Backlog (not in game data yet)

An index only, so overlap audits catch duplicates before a card is built. The full backlog (source, status, mechanics and decisions) lives in [archetypes-and-themes.md](archetypes-and-themes.md#heroes). Names are backlog names, not display names. Audit a backlog card against this catalog's closest shipped entity before it ships: for example, the shipped **Sumo Ring** (`sumo_ring`) already covers the v1 Dojo duel, so that duel was cut as a duplicate.

| Pool | Planned additions (by category) |
|---|---|
| **Hustler** | Stalls: Fortune Slips, Lion Dance, Portraits, Palm Reading, Hotpot, Banquet, Sushi, **Oden**, **Private Show**, Ring Toss, Prawn Fishing, Toys, Fireworks, Street Opera, Dumplings, Noodles, Matcha. Relics: **Treasure Ship**, Merchant Seal, Beckoning Cat, Lucky Mallet, Conch, Compass, Lucky Mirror, Supply Cart; Tour Group (category TBD). Spells: Red Envelopes, Rearrange, Extra Hands, Staff cards (Greeter, Grand Opening, Barker, Cook, Runner, Cashier). Systems: Interest, shop perks (rerolls, Hold, Gift Wrap, fifth offer, Sell Back). Guest: Merchant |
| **Tamer** | Stalls: Century Eggs, Charms, Haunted Broom. Relics: Rabbit Amulet, Hairpin, Old Umbrella, Jade Flask, Golden Rope, Palm Fan, Star Sword, Stone Lion, Sweep. Spells: Kappa Favor, Last Batch, Tanuki Trick, Harpoon. Systems: Zodiac Rondel, Nian / Happy Nian, New Year choice, Sign heralds, Bargain, the Wounded: condition, Fireflies (non-guest entity). Tuning: Mooncakes tiering |
| **Monk** | Stalls: Calligraphy, Lotus Pond (Calm), Bamboo Grove, Temple Stay, Peaches, **Matchmaker** (Bonded), Rice Porridge, Koi Pond. Relics: Temple Gate, Prayer Beads, Fruit Tree, Split Mirror, **Wooden Fish**, Balance Stone, Magpie Bridge, the Karma hero relic. Spells and outlets: **Let Go**, Pass It On, Quiet Arrivals. Guests and statuses: Ascetic, Monk → **Zen Master**, Meditate, Followers, Karmic Vessel, stackable buffs. Systems: the Pure Land, Fate |
| **Neutral** | Stalls: **Stargazing** (source of Celestial), Roasted Chestnuts, Rice Wine, Pagoda (uncapped upgrades), Bao Shop, Treasure Hall, Lanterns (v1 Lantern Stall) (later). Relic: Bottomless Jar. Enhancements: Artisan, Modest, Roomy, Snappy, Trendy, Bountiful, Exotic, Fresh, Celestial. Keyword: Cameo (optional) |
| **Bosses** | Snow Witch, Giant Octopus, Bamboo, Imperial Envoy |
| **Guests** | Photographer, Martial Artist, **Patron**; the Matchmaker (`matchmaker`) placeholder gets its mechanic as the guest half of the Matchmaker Thematic Synergy Pair |

---

## How to maintain this doc

- **Update it in the same commit as any change to `data/**/*.json`, or to a skill effect/condition that changes what a card does.** Change the row, re-check its audit entry, and add a changelog line.
- Re-verify against data, not memory. Quick dump:
  `for f in $(find data -name '*.json' ! -name '_schema.json' | sort); do python3 -I -c "import json,sys;print(sys.argv[1], json.dumps(json.load(open(sys.argv[1]))))" "$f"; done`
- New entities need: every column filled with real parameter values, a **Unique decision puzzle** sentence, and an audit pass against the closest existing entity (same need, type and rarity).
- When a bug in [Actual data/text bugs](#actual-datatext-bugs-to-fix) is fixed, delete its row (don't strike it through) and note it in the changelog.
- Theme, hero-pool and naming decisions belong in [archetypes-and-themes.md](archetypes-and-themes.md); this doc records what the data *does*.

## Changelog

- 2026-12-26: created (from data at `d74445b`).
- 2026-12-26: fixed mechanic and text bugs. The Drunkard resets service only in the stall he enters. The Gourd's bonus restock fires "Restock:" skills. Economical targets need Fee ≥ 1 and Serving ≥ 2. "Midnight:" skills catch up when a stall or relic is placed after Midnight. Card text fills `{param}` placeholders, which fixes the Paper Boats, Spicy Skewer, Yoga Mats (per tier) and Beast Shrine text. The Nine-Tailed Fox, Tanuki and Akashita now have accurate text. Removed the unused `test_aura` / `test_aura_debuff` fixtures. Deleted the fixed bug rows and the resolved "Rules to confirm".
- 2026-12-27: "Midnight:" skills now catch up for guests too. A guest who arrives after Midnight (queue, Parade, Red Bean, summon or clone) fires its own Midnight: skills once on arrival, after its Arrive skills, so a late Spider Lady switches her Joy to Food at once. The Midnight broadcast now covers only what is on the street when it strikes, so a guest summoned during it fires once. Removed the "Guests aren't caught up" note.
- 2026-12-27: display names now come from `locales/en.csv` (a Godot CSV translation registered in `project.godot`); ids and filenames are unchanged. Renamed: Sumo Ring (`dojo`), Teahouse (`rest_house`), Candied Hawthorn Stand (`candy_nuts_stand`), Barley Tea Stand (`warm_water`), Mochi Stand (`magic_mochi_stand`), Ghost Story Stage (`ancient_theatre`), Herbal Footbath (`fish_spa`), Zazen Garden (`yoga_mats`), Parade Viewing Stand (`beast_shrine`), Paper Offering Stall (`whispering_altar`), Medium's Tent (`spirit_hall`), Moon Viewing Platform (`moon_shrine`), Silk Weaving Tent (`silk_market`); Night Parade Scroll (`mystical_scroll`), Weaver's Shuttle (`loom`), Parade Offering (`moonlit_offering`), Ox-Hour Bell (`ox_hour_bell`); Roof Raising (`forge_ahead`), Porter's Delivery (`instant_restock`), Blessing (`spirit_touch`); Pinwheel Child (`playful_spirit`), Pilgrim (`wandering_shade`), Village Elder (`old_man`), Sake Reveller (`drunkard`), Peddler (`apothecary`), Tea Master (`seamstress`), Nine-Tailed Fox (`nine_tailed_fox`); statuses Bewitched (`charmed`), Trance (`spirit_attuned`), High Hopes (`gilded_burden`), Moonlit (`moonlit_1..3`), Lucky Frog (`lucky_frog_buff`). Card text now says Bewitched (Dancer, Red Bean), Trance (Medium's Tent), High Hopes and Lucky Frog. Fixed and deleted: the "Names shown as ids" list and the "Charmed" glossary-drift row. Props: the lacquered gourd moved from the Peddler to the Sake Reveller, the thread spool from the Tea Master to the new Matchmaker; the Peddler and Tea Master are plain spirits. Added the Matchmaker (`matchmaker`), a skill-less placeholder that is in no level, run, discover pool or Parade.
- 2026-12-27: applied the 1-2 word Naming Standard (see [archetypes doc](archetypes-and-themes.md#naming-standard)); display names only, ids unchanged. Stalls: Mooncakes (`mooncake_stand`), Pickles (`pickle_stand`), Red Bean (`red_bean_stand`), Smelly Tofu (`smelly_tofu_stand`), Spicy Skewers (`spicy_skewer_stand`), Mochi (`magic_mochi_stand`), Pufferfish (`pufferfish_stand`), Unagi (`unagi_stand`), Barley Tea (`warm_water`), Candied Fruit (`candy_nuts_stand`), Footbath (`fish_spa`), Zen Garden (`yoga_mats`), Ghost Stories (`ancient_theatre`), Paper Offerings (`whispering_altar`), Spirit Medium (`spirit_hall`), Silk Market (`silk_market`, back from Silk Weaving Tent), Moon Terrace (`moon_shrine`), Parade Deck (`beast_shrine`). Guests: Elder (`old_man`), Drunkard (`drunkard`); Pinwheel Child kept. Relics: Midnight Bell (`ox_hour_bell`), Parade Scroll (`mystical_scroll`). Spell: Delivery (`instant_restock`). Every row above now uses the new names; no card text named the old ones.
- 2026-12-27: basic Food/Joy starter pair: Hungry Traveler (`hungry_ghost`, was Hungry Ghost, which had no CSV row) and Playful Child (`playful_spirit`, was Pinwheel Child). Display names only (rows in `locales/en.csv`); ids, stats and skills unchanged. Every current reference above uses the new names; no card text named the old ones.
- 2026-12-27: card text, glossary and status tooltips. Card and skill text now states the missing numbers (Moon Terrace +1/+2/+3 Serving by tier, Lucky Frog +1 Serving, Mochi +1 Serving for the rest of the run, Lantern Bearer copies one Arriving guest type) and uses the glossary: Coins, Fee/Free, Serving, Arrive:, the Parade, Encounters, Stocked Stall, Crowd, Drifted back, Night. Samurai and Blacksmith now say they ignore all statuses, good and bad. The Qilin's card names High Hopes and its Reputation penalty, and the unused `curse` tag is gone from `gilded_burden`. All 14 statuses have descriptions in `locales/en.csv`; `STATUS_CLOSED_DESC` is quoted so its comma stays intact. Hover tooltips show status names and descriptions. UI text now says Night, Jade, Coins, Stocked Stall, Crowd and Encounters. Deleted the fixed rows under Actual data/text bugs to fix.
- 2026-12-27: docs only, no data change. Added the [Backlog (not in game data yet)](#backlog-not-in-game-data-yet) index (planned hero and Neutral additions by category, using the audit names: Oden, Treasure Ship, Private Show, Wooden Fish, Let Go, Zen Master, Stargazing, Patron), noting that the shipped Sumo Ring already covers the cut v1 Dojo duel. The Matchmaker (`matchmaker`) row and note now describe the planned Matchmaker guest + stall Thematic Synergy Pair (red thread of fate).
- 2026-12-27: docs only, no data change. The backlog Neutral stall Lantern Stall is now **Lanterns** (v1 Lantern Stall), dropping the banned "Stall" suffix per the [Naming Standard](archetypes-and-themes.md#naming-standard).
- 2026-12-27: ids now match display names (Pern Jie: no conflicting names). Every entity whose id differed from its display name was renamed to the snake_case of that name, with its filename, `locales/en.csv` keys and every reference in data, code, tests and docs. Stalls: `warm_water` → `barley_tea`, `rest_house` → `teahouse`, `yoga_mats` → `zen_garden`, `dojo` → `sumo_ring`, `pickle_stand` → `pickles`, `red_bean_stand` → `red_bean`, `ancient_theatre` → `ghost_stories`, `mooncake_stand` → `mooncakes`, `smelly_tofu_stand` → `smelly_tofu`, `spicy_skewer_stand` → `spicy_skewers`, `magic_mochi_stand` → `mochi`, `pufferfish_stand` → `pufferfish`, `unagi_stand` → `unagi`, `candy_nuts_stand` → `candied_fruit`, `fish_spa` → `footbath`, `whispering_altar` → `paper_offerings`, `spirit_hall` → `spirit_medium`, `moon_shrine` → `moon_terrace`, `beast_shrine` → `parade_deck`. Relics: `loom` → `weavers_shuttle`, `ox_hour_bell` → `midnight_bell`, `mystical_scroll` → `parade_scroll`, `moonlit_offering` → `parade_offering`. Spells: `forge_ahead` → `roof_raising`, `instant_restock` → `delivery`, `spirit_touch` → `blessing`. Guests: `hungry_ghost` → `hungry_traveler`, `playful_spirit` → `playful_child`, `wandering_shade` → `pilgrim`, `old_man` → `elder`, `apothecary` → `peddler`, `seamstress` → `tea_master`. Statuses: `charmed` → `bewitched`, `spirit_attuned` → `trance`, `gilded_burden` → `high_hopes`. Heroes: `angry_bull` → `tamer`, `fat_cat` → `hustler` (and the folder `data/stalls/angry_bull/` → `data/stalls/tamer/`). Skills that embedded an old id or name follow (for example `rest_house_grant_well_rested` → `teahouse_grant_well_rested`, `spirit_hall_apply_attuned` → `spirit_medium_apply_trance`, `restorative_yoga` → `zen_garden_debuff_bonus`, `dancer_ascend_charm` → `dancer_ascend_bewitch`). Display names, stats and behaviour are unchanged. Kept on purpose: `moonlit_1..3` (one Moonlit name for three tiered ids) and `lucky_frog_buff` (the status shares its name with the `lucky_frog` relic). The changelog lines above keep the ids they had at the time.

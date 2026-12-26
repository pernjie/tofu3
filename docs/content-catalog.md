# Content catalog

A living table of every entity in `data/`, with each entity's decision puzzle and an audit for overlaps and strict dominance. Every number below comes from `data/**/*.json` and the code that runs it (`src/skill_effects/`, `src/skill_conditions/`, `src/systems/`). Terms follow [docs/glossary.md](glossary.md). Hero pools, themes, renames and open calls live in [docs/archetypes-and-themes.md](archetypes-and-themes.md).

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
8. [Status effects (15 files)](#status-effects-15-files)
9. [Enhancements (2)](#enhancements-2)
10. [Heroes (2 in data)](#heroes-2-in-data)
11. [Overlap & Strict-Dominance Audit](#overlap--strict-dominance-audit)
12. [Actual data/text bugs to fix](#actual-datatext-bugs-to-fix)
13. [How to maintain this doc](#how-to-maintain-this-doc)
14. [Changelog](#changelog)

---

## Rules that shape every puzzle

These are verified engine rules. Most dominance calls below depend on them.

- **A Fee is only ever a gate.** A guest must hold at least the Fee in Coins to enter (`stall_instance.gd:187-213`, `can_serve_guest`). The Coins go nowhere, and the player never receives them. A higher Fee is therefore pure downside unless guests have Coins to spare. Fees can't go below 0, and neither can Serving (`stall_instance.gd:110-120`).
- **Jade** comes only from winning a night: 5, plus 1 if no Reputation was lost that night (`run_progression.gd:13-14,124-125`).
- **Banish is a win for the player.** The guest leaves with no Reputation loss (`turn_system.gd:612-618`), and it no longer counts toward finishing the night. A core guest who **drifts back** costs 1 Reputation (`turn_system.gd:598-609`). Summoned non-core guests (the Cat, beasts) cost nothing.
- **Stocked Stalls:** placing or upgrading a stall fills its stock. When stock hits 0, a restock timer starts, and a restock sets stock back to the restock amount; it doesn't add to it (`stall_instance.gd:229-246`). Timer restocks happen at turn start.
- **Restocks fire "Restock:" triggers** when they come from a timer, Instant Restock, Akashita, Apothecary or Whispering Altar. The Gourd's bonus does **not**: it adds stock silently (`bonus_restock_effect.gd`).
- **Midnight** comes, by default, when the last core guest leaves the Arriving queue (`midnight_threshold_fraction = 0.0`, `turn_system.gd:301,1087-1090`). The Ox-Hour Bell moves it to 50%. Red Bean Stand pulls guests out of the queue early, so it also brings Midnight sooner.
- **"Midnight:" stall skills fire once**, only on stalls already on the street (`trigger_system.gd:343-345`; there is no catch-up). A Mooncake Stand placed after Midnight never doubles, a Silk Market never switches, and a Rest House never closes. Midnight-only **auras** (Moon Shrine) do switch on when placed late (`aura_system.gd:146-147`).
- **The Parade:** beasts in the Parade queue enter one per turn after Midnight, from the exit, walking against the flow (`turn_system.gd:1093-1104`). **Beast Call** summons immediately, onto any walkway tile, at any time.
- **Encounters:** a beast meets guests who are on its walkway tile and not inside a stall. Each guest can be met once per turn. An Encounter only counts, and uses up 1 of the beast's Encounters, if at least one of its Encounter skills succeeds (`turn_system.gd:893-953`). "Interact:" follow-ups run only after a successful Encounter.
- **Relics take a placement slot** (`game_session.gd:249-252`) and stay there for the rest of the run (`game_session.gd:363-371`). Act 1 has only 6 slots, so every relic competes with stalls for space.
- **Cards reset each night.** Stalls go back to the deck at their printed tier. Spells go to the discard pile and come back next night. Relics leave the deck for good (`deck_system.gd:95-100`, `run_progression.gd:127-131`).
- **Adjacency** means left/right in the same lane only (`CLAUDE.md`, Board System).
- **Card text is never filled from parameters.** Skill text is pasted verbatim (`stall_definition.gd:26-33`, `card_definition.gd:22-28`, `guest_definition.gd:53-61`, `card_display.gd:242-249`). A stall's top-level `description` replaces all of its skill text.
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
- **Folder:** 22 stalls sit in `data/stalls/angry_bull/`, but every stall has `hero_id: ""`, so all are neutral in the shop (see [archetypes doc](archetypes-and-themes.md#implementation-status-verified)).

### Starters (unshopable, `shopable: false`; in both heroes' starting decks)

| Name (id) | Rarity | Type | Need | Fee | Serving | Stock/Restock or Cap/Dur | Skills (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|---|---|---|---|---|
| Warm Water (`warm_water`) | Common (starter) | Stocked | Food | Free | 1 | Stock 2/3/4 · Restock 2 | none | Baseline filler that every guest can afford, including the 0-coin Cat. Spend a play on it now or hold the slot for a better card. Your first Merge practice | Vanilla by design (the Strike/Defend of Tofu). Same numbers as Pickle Stand; Red Bean is the same plus 1 Fee |
| Stone Stacking (`stone_stacking`) | Common (starter) | Service | Joy | Free | 2 | Cap 1 · Dur 3/2/1 | none | Free Joy that any guest can afford. Merging it buys speed (T3 serves in 1 turn), not room | Vanilla by design. At T1 its numbers match Paper Boats and Blacksmith exactly (see audit) |

### Common (9 shopable, about 6.7% each)

| Name (id) | Type | Need | Fee | Serving | Stock/Restock or Cap/Dur | Skills (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|---|---|---|---|
| Fish Spa (`fish_spa`) | Service | Joy | 2 | 2 | Cap 2 · Dur 3/2/1 | **Serve:** remove all debuffs from the guest (aura-tagged ones excepted) | Wash guests clean after your debuff stalls or a Fox/Tanuki/Akashita Encounter. It works against Yoga Mats and Baku, which want debuffs. Fee 2 shuts out poor guests | Cleanse overlap (Healthy, Baku). Theme rename pending (see archetypes doc) |
| Mooncake Stand (`mooncake_stand`) | Stocked | Food | 1 | 1 | Stock 4 · Restock 4/3/2 | **Midnight:** Serving ×2 and Fee becomes Free (`midnight_feast`, value_multiplier 2) | Must be on the street **before** Midnight. Weak early, strong in the tail. The Ox-Hour Bell lengthens the payoff | Text says "value"/"Cost" (glossary) |
| Paper Boats (`paper_boats`) | Service | Joy | Free | 2 | Cap 1/2/3 · Dur 3 | **Serve:** apply **1** Wet (blocks stall entry; loses 1 stack per turn). That is usually exactly the next stall | Every guest it serves skips the next stall. Place it before a stall they should bypass (a full or Smelly one), never right before your best stall | **Text says 2 Wet** (bug). Same T1 numbers as Stone Stacking |
| Pickle Stand (`pickle_stand`) | Stocked | Food | Free | 1 | Stock 2/3/4 · Restock 2 | **Restock:** a Kappa joins the Parade (every restock) | Free food that fills the Parade with coin thieves. It is good with Beast Shrine (queued beasts count) and bad without beast payoffs. Restock speed doubles as Kappa speed | Same numbers as Warm Water. "beast queue" text (glossary) |
| Red Bean Stand (`red_bean_stand`) | Stocked | Food | 1 | 1 | Stock 2/3/4 · Restock 2 | **Restock:** the next queued guest arrives now, with **3 Bewitched** (`spawn_next_from_queue`) | Tempo control: pull guests in early, which also **brings Midnight sooner**. It feeds Yoga Mats and Baku, but floods the street | Warm Water numbers plus 1 Fee. "Charmed"/"Spawn" text |
| Rest House (`rest_house`) | Service | Joy | 1 | 1 | Cap 2/3/4 · Dur 4 | **Serve:** Well Rested (×2 on every later fulfillment, all night). **Midnight:** becomes Closed (no entry, no service) | Put it at the head of the lane so guests carry ×2 into every later stall. It is dead after Midnight. Well Rested makes a Serving-1 stall serve exactly 2, which Ascends the Seamstress. Samurai ignores it | Placed after Midnight, it never closes (no catch-up; confirm intended) |
| Smelly Tofu Stand (`smelly_tofu_stand`) | Stocked | Food | 2 | 3/4/5 | Stock 2 · Restock 3 | **Aura (1):** adjacent stalls get Smelly (−1 Serving; doesn't stack) | The biggest common Food number, but it taxes its neighbours. Put it at a lane end or beside Blacksmith (immune), a relic or a Serving-0 stall. It drags Shadow Puppets down | Flagship tradeoff ✅ |
| Spicy Skewer Stand (`spicy_skewer_stand`) | Stocked | Food | 1 | 2 | Stock 2 · Restock 3/2/1 | **Serve:** apply **4** Tingling (−1 to each Food fulfillment for 4 turns) | Cheap, fast Food that sabotages the guest's next Food stops. Put it last in the Food run, before Yoga Mats, or follow it with Fish Spa | **Text says 2 Tingling** (bug) |
| Yoga Mats (`yoga_mats`) | Service | Joy | 1 | 1 | Cap 1 · Dur 2 | **Before serving:** +**1/2/3** fulfillment if the guest has any debuff (`restorative_yoga` bonus by tier) | The debuff payoff. Place it after Spicy Skewer, Theatre, Paper Boats, Red Bean or beasts. Nearly worthless on clean guests; cap 1 is the bottleneck | **Text says +1 at every tier** (bug). Theme rename pending |

### Rare (8, 3.75% each)

| Name (id) | Type | Need | Fee | Serving | Stock/Restock or Cap/Dur | Skills (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|---|---|---|---|
| Ancient Theatre (`ancient_theatre`) | Service | Joy | 2 | 4 | Cap 2/3/4 · Dur 3 | **Serve:** apply 4 Spooked (−1 to each Joy fulfillment for 4 turns) | Big Joy now, less Joy later. Put it last in the Joy run, or follow it with Yoga Mats | Name has filler "Ancient" |
| Beast Shrine (`beast_shrine`) | Service | Joy | 2 | 0 + 1 per beast (dynamic `*`) | Cap 1/2/3 · Dur 2 | **Turn start:** +1 Serving per beast **in the Parade queue and on the street** (`scale_stat_by_beast_count_effect.gd:27-30`) | Serving 0 until beasts exist. Pickle Stand's queued Kappas count **before** Midnight, so early value is possible | **Text says "on board"** (bug). Name is a static object (rename open) |
| Blacksmith (`blacksmith`) | Service | Joy | 2 | 2 | Cap 1/2/3 · Dur 3 | **Before any status:** block it, buffs included (`always` condition). Blocks Smelly, Moonlit, Lucky Frog buff | Neighbour for Smelly Tofu, but it also refuses Moonlit and Lucky Frog. Blocking buffs is an intended double edge (archetypes doc) | **Near-dominated** at T1 by Stone Stacking (see audit). The only harmful stall status in shipped data is Smelly |
| Dojo (`dojo`) | **Crowd** (`bulk_service`) | Joy | 2 | 2 | Cap 2 · Dur 4/3/2 | Waits for 2 guests (each waits up to 3 turns, and the timer resets when another enters), then serves both. **After the Crowd serve:** Banish the guest with the lowest remaining need of this stall's type (ties: the later arrival) | Pair guests on purpose. Banishing is a removal with no Reputation loss, so it pairs with Whispering Altar. Samurai is immune. A lone guest may wait and get nothing | Rename to Sumo Ring agreed (archetypes doc) |
| Pufferfish Stand (`pufferfish_stand`) | Stocked | Food | 3/4/5 | 2/3/4 | Stock 3 · Restock 3 | **Serve with stock left at 0:** Banish that guest | Every third buyer is Banished, a free removal. Merging raises the Fee too (T2 = 4 shuts out Hungry Ghosts), so tiering up is a real tradeoff | Fugu thrill-eating gag kept (archetypes doc) |
| Silk Market (`silk_market`) | Service | Joy → Food at Midnight | 1/2/3 | 2/3/4 | Cap 2 · Dur 2 | **Midnight:** this stall becomes a Food stall (only if on the street at Midnight) | Joy before Midnight, Food after. It mirrors Spider Lady's switch. The Fee climbs with tier | Name: "market" in a market (rename proposed) |
| Unagi Stand (`unagi_stand`) | Stocked | Food | 2 | 3/3/4 | Stock 1, then +1 per previous restock this night (1, 1, 2, 3…) · Restock 4/3/2 | **Restock:** +1 stock per earlier restock (`state_bonus_stock`; counter resets each night) | Slow starter that ramps all night. Play it early; extra restocks (Instant Restock, Akashita) speed the ramp. T2 adds only restock speed | OK |
| Whispering Altar (`whispering_altar`) | Stocked | **Any** (picks one of the guest's unfulfilled needs at random) | Free | 4 | Stock 1/2/3 · **never auto-restocks** | **Banish (any guest, anywhere):** restock this stall | A Banish battery: one big serving, refilled by Dojo, Pufferfish and Hanzaki. Dead weight in a deck without Banish | Static name (rename open) |

### Epic (5, 2% each)

| Name (id) | Type | Need | Fee | Serving | Stock/Restock or Cap/Dur | Skills (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|---|---|---|---|
| Candy Nuts Stand (`candy_nuts_stand`) | Stocked | Food | **3/2/1** (falls with tier) | 1 | Stock 2 · Restock 4 | **Serve:** if the guest's Food is at least 50% fulfilled, fulfill all remaining Food | A finisher: place it late in the lane, after other Food. Merging makes it cheaper (inverse Fee scaling). A Fee of 3 at T1 shuts out poor guests | Rename to Candied Hawthorn Stand agreed |
| Magic Mochi Stand (`magic_mochi_stand`) | Stocked | Food | 1 | 1 (+ run bonus) | Stock 1 · Restock 5/4/3 | **Each restock after Midnight:** +1 to a bonus that every Mochi serve adds for **the rest of the run** (`GameManager.persistent_data`, run-scoped, shared by all copies; `game_manager.gd:10,84`) | A long investment, terrible early. It wants extra restocks after Midnight (Instant Restock, Akashita) and a longer post-Midnight window (Ox-Hour Bell). The card's Serving never shows the bonus | Text: see bugs. Filler word "Magic" |
| Moon Shrine (`moon_shrine`) | Service | Joy | Free | 1 | Cap 1 · Dur 2 | **Aura (1), after Midnight:** adjacent stalls get Moonlit **+1/+2/+3** Serving by tier (not itself) | A weak body that hides post-Midnight power. Sandwich it between your two best stalls. It competes with relics for slots (archetypes doc, open call) | Text has no numbers. Status shows as "Moonlit 1" |
| Shadow Puppets (`shadow_puppets`) | Service | Joy | 1 | `*` = average of adjacent stalls' Serving (rounded down; 0 with no neighbours; recalculated each turn start) | Cap 2/3/4 · Dur 4 | `average_adjacent_value` (any need type counts) | Place it between your two highest-Serving stalls, Food included. Smelly neighbours drag it down; Moonlit neighbours lift it | OK |
| Spirit Hall (`spirit_hall`) | Service | Joy | 1 | 1/2/3 | Cap 3 · Dur 2 | **Serve:** Spirit Attuned. The guest can **never enter another stall**, and beasts' Encounter boons on them are ×2 (fulfill, Coins, cleanse count; not the beasts' statuses) | Commits guests to the Parade. Only worth it late in the lane or when beasts, spells or the Cat will finish them. Otherwise they drift back (−1 Reputation) | Huge hidden downside. Attuned has no description text. "Spirit" in name |

---

## Relics (7)

All relics: `hero_id: ""`, permanent once placed, and they take a slot for the rest of the run. Odds per relic roll: commons 20% each, rares 10% each.

| Name (id) | Rarity | Skills (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|
| Gourd (`gourd`) | Common | **First restock each night (any stall):** add a second full restock on top (stock + restock amount) | Which stall restocks first? Aim it at your best Serving or Unagi. It doesn't fire "Restock:" payoffs again | "Once per level" → Night |
| Loom (`loom`) | Common | **Turn 1:** +1 card play | Opening tempo: two stalls down before the first guests. It needs no build, but does nothing after turn 1. Is that worth a permanent slot? | Overlaps Vine Basket (audit). Name reads as a craft activity (rename open) |
| Lucky Frog (`lucky_frog`) | Common | **First upgrade each night (any stall):** apply Lucky Frog Buff (+1 Serving; max 1) | Rewards a Merge or Forge Ahead every night. Choose which stall gets the +1 | Text has no number. Status name "Lucky Frog Buff" |
| Moonlit Offering (`moonlit_offering`) | Rare | **Arrive (beasts only):** +2 Encounters | Every beast does more: more boons, and more Bewitched, Lost, Wet and Kappa theft | Doesn't apply Moonlit (name clash). "Spawn"/"Interact" text |
| Mystical Scroll (`mystical_scroll`) | Rare | **Play:** choose 1 of 3 beasts from Baku, Nine-Tailed Fox, Hanzaki, Tanuki, Akashita, Qilin. **Night start:** add the chosen beast to the Parade (it walks after Midnight). Mid-night play catches up at once | A permanent, fixed beast every night. Pick the one whose boon/downside suits your whole run | Overlaps Beast Call (audit). Filler "Mystical". "queue" text |
| Ox-Hour Bell (`ox_hour_bell`) | Rare | **Night start:** Midnight comes when the queued core guests drop to 50% (`set_midnight_threshold` 0.5) | It doubles the post-Midnight window for Mooncake, Moon Shrine, Mochi and Silk Market, and brings the Parade earlier. It also closes Rest House earlier | Displays as "Ox Hour Bell" (no hyphen) |
| Vine Basket (`vine_basket`) | Rare | **Restock (any stall), once per turn:** +1 card play (resets at turn start) | A restock-tempo engine: build Stocked stalls that restock often. Instant Restock becomes free (it gives its play back) | Overlaps Loom (audit) |

---

## Spells (4)

Spells return every night (to the discard pile, then reset).

| Name (id) | Rarity | Target | Effect (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|---|
| Beast Call (`beast_call`) | Rare (40% of spell rolls) | A walkway tile | Choose 1 of 3 from Baku, Nine-Tailed Fox, Hanzaki, Tanuki, Akashita, Qilin. Summon it **now** on that tile, even before Midnight | Which beast, where and when. The only way to get a beast before Midnight or into a precise spot. In the Tamer starting deck | Same pool as Mystical Scroll (audit). No `hero_id` key (defaults to neutral) |
| Forge Ahead (`forge_ahead`) | Common | An upgradeable stall | Upgrade it one tier (refills stock) | A Merge without a duplicate. Which stall's tier is worth a play? It triggers Lucky Frog | Forge clashes with the Steel/Forge block motif (rename proposed) |
| Instant Restock (`instant_restock`) | Common | A Stocked stall | Restock it (sets stock to full) and fire "Restock:" triggers | Refill and trigger: a Kappa, a Red Bean pull, a Mochi growth, a Vine Basket play. Wasted on a nearly full stall | "product" text |
| Spirit Touch (`spirit_touch`) | Common | A walkway tile with a guest | Fulfill 1 random unfulfilled need of one guest there | A last-second save for a guest about to drift back, or a finisher for Attuned guests | "Spirit" in name |

---

## Spirit Guests (13 core + summoned Cat)

Needs are F = Food, J = Joy. Speed is in tiles per turn. "Nights" are the levels whose guest groups include the guest (`data/levels/`).

| Name (id) | Tier · rarity | Needs · Coins · Speed | Skills (actual) | Nights | Unique decision puzzle | Flags |
|---|---|---|---|---|---|---|
| Hungry Ghost (`hungry_ghost`) | T1 · C | F3 · 3 · 1 | none | 1–3 | Food-only baseline with a tight budget: three Fee-1 meals, or Free food | **Vanilla.** No puzzle beyond its need/budget |
| Playful Spirit (`playful_spirit`) | T1 · C | J3 · 3 · 1 | none | 1–4 | Joy-only mirror of Hungry Ghost | **Vanilla.** Name doesn't say Joy |
| Wandering Shade (`wandering_shade`) | T1 · C | F2 J2 · 5 · 1 | none | 1–3 | Needs both; the only T1 rich enough for Fee-2 stalls | **Vanilla.** Western term "Shade" |
| Old Man (`old_man`) | T2 · C | F1 J4 · 3 · 1 | **Arrive:** his service takes twice as long | 2, 4, 5 | Clogs Service stalls: give him high-Serving, high-capacity stalls so he doesn't block others | "Spawn:" text |
| Cat Lady (`cat_lady`) | T2 · R | J2 · 2 · 1 | **Arrive:** summon a Cat | 2, 4, 5 | Cheap Joy guest whose Cat needs Free Food | Pairing kept (archetypes doc) |
| Dancer (`dancer`) | T2 · R | J3 · 3 · 1 | **Ascend:** 8 Bewitched on guests within 1 walkway step | 2, 4 | Satisfying her hurts the guests beside her. Time her Ascend for when the walkway near her is empty | "Charmed" text |
| Drunkard (`drunkard`) | T3 · C | J4 · 4 · 1 | **Enter a stall:** reset the service timer of **every guest in every stall on the street** (`reset_service_durations_effect.gd`), not just his stall | 3, 5 | Every stall entry he makes delays the whole street. Let him enter few stalls: one big Joy serving (Theatre, Well Rested), or a moment when the stalls are empty | **Text says "at this stall"** (bug). Blunt name (rename proposed) |
| Ninja (`ninja`) | T3 · C | F2 J2 · 4 · **2** | none (speed stat) | 3, 5 | Moves 2 tiles a turn, so he passes stalls fast. Wet, Lost and long stalls matter more | Weak puzzle (speed only) |
| Apothecary (`apothecary`) | T3 · C | F4 · 2 · 1 | **Served when stock hits 0:** restock that stall | 3, 5 | Helps you, but only 2 Coins: route him to a Free stall that is about to empty | Mismatched name (rename proposed) |
| Samurai (`samurai`) | T3 · R | F4 J2 · 6 · 1 | Ignores **all** statuses (buffs too) and can't be Banished | 3, 5 | Counters debuff and Banish builds, and also ignores Well Rested and Attuned. You need raw Serving | Intended double edge; text should say so |
| Seamstress (`seamstress`) | T4 · R | F3 J3 · 3 · 1 | **Need fulfilled by exactly 2:** Ascend at once | 4 | Tune a Serving to exactly 2 (Stone Stacking, Paper Boats, Spicy Skewer, Well Rested on Serving 1) | OK |
| Lantern Bearer (`lantern_bearer`) | T4 · R | F2 J5 · 8 · 1 | **Arrive:** summon 2 copies of one random queued guest type (not a boss or Lantern Bearer). Each has one of that type's needs at 1 and 1 Coin; the queue is unchanged | 4, 5 | Two extra 1-need core guests with 1 Coin: they want Free stalls, and each drift back costs Reputation | Text: see bugs |
| Spider Lady (`spider_lady`) | T4 · R | J8 · 8 · 1 | **Midnight:** all remaining Joy becomes Food | 4 | Plan two halves: Joy before Midnight, Food after. Silk Market follows her | OK |
| Cat (`cat`, summoned) | T0 · C, not core | F1 · **0** · 1 | **Ascend:** +1 Joy to guests within 1 walkway step | 2, 4, 5 (via Cat Lady) | 0 Coins, so only Free Food feeds it (Warm Water, Pickle, Whispering Altar, Mooncake after Midnight). Feed it near Joy guests. It costs nothing if it leaves wanting | Pet template (archetypes doc) |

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
| Akashita (`akashita`) | 3 | **Arrive:** restock every Stocked Stall that isn't full (fires "Restock:" triggers) | **Encounter:** 1 Wet on the guest (always succeeds) | Beast Call, Scroll | A mass restock, but Wet guests skip their next stall | Generic "Apply status" text |
| Baku (`baku`) | 3 | **Encounter (guest has a debuff):** remove 1 debuff and fulfill 1 random need | none on itself; only meets debuffed guests | Beast Call, Scroll | Pair it with your own debuff stalls | **No downside** (audit) |
| Hanzaki (`hanzaki`) | 3 | **Encounter:** Banish the guest if the guest's total remaining needs ≤ Hanzaki's remaining Encounters | none | Beast Call, Scroll | Sweep up nearly finished guests, so their thresholds shrink (3, 2, 1) | **No downside** (audit). Tone: "devour" framing |
| Kappa (`kappa`) | **1** | none on itself (the boon lives on Pickle Stand) | **Encounter:** steal 1 Coin (it keeps it) | Pickle Stand only | Each Kappa can price one guest out of a Fee stall | **No boon** (audit). Wet rejected for Kappa (archetypes doc) |
| Nine-Tailed Fox (`nine_tailed_fox`) | 3 | **Encounter (guest has Joy):** fulfill 2 Joy | **Then:** 8 Bewitched (25% chance each serve fails, for 8 turns) | Beast Call, Scroll | Big Joy, but the guest becomes unreliable. Best on guests close to done | Generic text. Name shows "Nine Tailed Fox" |
| Qilin (`qilin`) | 3 | **Encounter:** +3 Coins (×2 on Attuned) | **Encounter:** +1 Gilded Burden (−1 extra Reputation per stack if the guest drifts back) | Beast Call, Scroll | Coins let guests afford Fee stalls, but you must then finish them. Cleanse removes the burden; Samurai blocks it | Text never names Gilded Burden. Downside framing (archetypes doc) |
| Tanuki (`tanuki`) | 3 | **Encounter (guest has Food):** fulfill 2 Food | **Encounter:** 5 Lost (25% chance to walk backwards, for 5 turns). It applies even to Joy-only guests | Beast Call, Scroll | Feeds Food guests, but scatters every guest it meets | Generic text |

---

## Status effects (15 files)

"Time" statuses lose 1 stack per turn; "passive" ones last until removed. None of the 15 has player-facing description text (no `description`, and `locales/` is empty).

| Status (id) | Kind | On | Effect (actual) | Sources |
|---|---|---|---|---|
| Charmed → **Bewitched** (`charmed`) | Debuff, time, max 10 | Guest | 25% chance a serve fails | Red Bean (3), Nine-Tailed Fox (8), Dancer (8) |
| Closed (`closed`) | Debuff, passive | Stall | Blocks entry and service | Rest House at Midnight |
| Gilded Burden (`gilded_burden`) | Debuff (tag `curse`), passive, max 99 | Guest | **Drifted back:** −1 Reputation per stack, on top of the normal −1 | Qilin |
| Lost (`lost`) | Debuff, time | Guest | 25% chance to walk backwards | Tanuki (5) |
| Lucky Frog Buff (`lucky_frog_buff`) | Buff, passive, max 1 | Stall | +1 Serving | Lucky Frog |
| Moonlit 1/2/3 (`moonlit_1..3`) | Buff, passive, aura | Stall | +1 / +2 / +3 Serving (one status id per tier) | Moon Shrine T1/T2/T3 |
| Smelly (`smelly`) | Debuff, passive, aura, max 1 | Stall | −1 Serving | Smelly Tofu |
| Spirit Attuned (`spirit_attuned`) | Buff, passive | Guest | Can't enter stalls; Encounter boons ×2 | Spirit Hall |
| Spooked (`spooked`) | Debuff, time | Guest | −1 to each Joy fulfillment | Ancient Theatre (4) |
| Tingling (`tingling`) | Debuff, time | Guest | −1 to each Food fulfillment | Spicy Skewer (4) |
| Well Rested (`well_rested`) | Buff, passive | Guest | Fulfillment ×2 (applied before the ±1 modifiers) | Rest House |
| Wet (`wet`) | Debuff, time | Guest | Blocks stall entry | Paper Boats (1), Akashita (1) |
| Test Aura Debuff (`test_aura_debuff`) | Debuff, passive, aura | Stall | −1 Serving | Only `test_aura` (unused test content; see bugs) |

## Enhancements (2)

Both apply to Stocked Stalls only (`applicable_to.operation_models: ["product"]`). Service Stalls have no enhancements today. Shop stalls also roll a 5% chance to come pre-enhanced.

| Name (id) | Rarity | Effect (actual) | Unique decision puzzle | Flags |
|---|---|---|---|---|
| Economical (`economical`) | Common | −1 Serving, −1 Fee | Lower the gate for poor guests (Hungry Ghost, Apothecary, Lantern copies), at the cost of Serving. Good on Smelly Tofu (2 → 1 Fee) or Pufferfish | **Trap targets:** on a Free stall the −1 Fee does nothing, and on a Serving-1 stall Serving becomes 0 (audit). Text says "price" |
| Healthy (`healthy`) | Rare | +1 Fee; **Serve:** remove 1 debuff | Cleanse on a Food stall, paid for with the guest's Coins | Text says "cost" |

## Heroes (2 in data)

| Codename (repo id) | Reputation · Jade | Opening hand | Starting deck | Passive / exclusive | Status |
|---|---|---|---|---|---|
| **Tamer** (`angry_bull`) | 10 · 8 | 3 | Warm Water ×3, Stone Stacking ×3, Forge Ahead ×1, Beast Call ×1 | none / none | The only hero the game starts (`level_flow_manager.gd:39`) |
| **Hustler** (`fat_cat`) | 10 · 10 | 3 | Warm Water ×3, Stone Stacking ×3 | none / none | Reachable only through the simulator (`--hero=fat_cat`) |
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
| D1 | **Blacksmith** (rare) vs **Stone Stacking** (starter) | T1 both: Joy, Serving 2, Dur 3, Cap 1. Blacksmith adds Fee 2 plus immunity to every status | **Near-dominated at T1** | Its immunity only helps next to Smelly Tofu, the only harmful stall status in shipped data. Closed only ever hits Rest House itself. It also blocks Moonlit and Lucky Frog. At T2/T3 it trades Stone Stacking's speed (Dur 2/1) for capacity (2/3): equal throughput at T3. Pern Jie's intent: Blacksmith matters because the beast tradeoff archetype will add harmful stall statuses. Until those exist, give it more body (e.g. Fee 1, or Serving 3) or make its card say "Ignores all statuses, good and bad" so the puzzle is legible. *Suggestion only* |
| D2 | **Economical** on Free or Serving-1 Stocked stalls | Warm Water, Pickle Stand, Whispering Altar: Fee already 0. Warm Water, Pickle, Red Bean, Mooncake, Candy Nuts, Magic Mochi: Serving 1 → 0 (`maxi(...,0)`) | **Trap** (the card is fine; these targets are strictly worse) | `get_eligible_cards` (`shop_system.gd:123-135`) offers these targets. Suggest restricting eligibility to Fee ≥ 1 and Serving ≥ 2, or greying them out with a warning |

### Near-duplicate chassis (same numbers, different skill)

| # | Pair | Numbers | Verdict |
|---|---|---|---|
| N1 | **Warm Water / Pickle Stand / Red Bean Stand** | Food, Serving 1, Stock 2/3/4, Restock 2 for all three. Fee: Free / Free / 1 | **Fine.** Pickle is Warm Water plus a Kappa per restock: worse without beast payoffs, better with Beast Shrine. Red Bean adds 1 Fee and a tempo/Bewitched pull. Warm Water is unshopable, so you can't buy the vanilla. Three stalls on one chassis is lazy, though: give Pickle or Red Bean its own curve (e.g. Red Bean Stock 3, Restock 3) |
| N2 | **Stone Stacking / Paper Boats / Blacksmith** | Identical at T1: Serving 2, Dur 3, Cap 1. Fee: Free / Free / 2 | Stone vs Boats: **fine** (Wet is the puzzle, and their T2/T3 curves diverge into speed vs capacity). Boats and Blacksmith share the whole Cap 1/2/3 · Dur 3 curve. Blacksmith vs Stone: see D1 |
| N3 | **Fish Spa vs Stone Stacking** | Same Serving 2 and Dur 3/2/1. Fish Spa: Fee 2, Cap 2, cleanse | **Fine.** Fee 2 against capacity and cleanse |
| N4 | **Wandering Shade vs Ninja** | Both F2 J2. Shade: 5 Coins, speed 1, T1. Ninja: 4 Coins, speed 2, T3 | **Fine,** but Shade is the vanilla version. See weak puzzles |

### Overlapping roles

| # | Group | Members (verified behaviour) | Verdict |
|---|---|---|---|
| O1 | **Beast choice: Beast Call vs Mystical Scroll** | Both offer 1 of 3 from the **same 6-beast pool** (Baku, Fox, Hanzaki, Tanuki, Akashita, Qilin) with the same choice overlay. Beast Call: rare spell, 40% of spell rolls, in the Tamer starting deck. It summons **now**, on a chosen tile, even before Midnight, rerolls its 3 choices on every cast, and comes back every night. Scroll: rare relic, 10% of relic rolls, takes a permanent slot, locks one beast for the run, and adds it to the Parade every night (after Midnight, from the exit) | **Overlapping role, not dominance:** tactical vs permanent. The shared pool and overlay make them feel like the same card. Suggest a different pool for the Scroll (rarer or bigger beasts, or "2 beasts per night"), or naming both as Parade cards so the split reads as call now vs every night |
| O2 | **Bonus plays: Loom vs Vine Basket** | Loom: common, +1 play on turn 1 only. Vine Basket: rare, +1 play on any turn when a stall restocks (once per turn). On turn 1 the street has no stalls, so nothing restocks and Vine Basket gives nothing | **Overlapping role.** Vine Basket outclasses Loom in any Stocked build over a night. Loom's niche is a Service-heavy deck and guaranteed opening tempo. Both cost a permanent slot. Suggest giving Loom something Vine can't (e.g. "Turn 1: +1 play and draw 1", or "the first stall each night is placed at T2") |
| O3 | **Cleanse: Fish Spa vs Healthy vs Baku** | Fish Spa: Joy service, Fee 2, removes **all** debuffs. Healthy: enhancement for Stocked stalls only, +1 Fee, removes **1** per serve. Baku: beast, only meets debuffed guests, removes 1 and fulfills 1 random need; after Midnight unless Beast Called | **Fine:** different delivery (Joy slot, Food slot, Parade). All three remove Gilded Burden and Bewitched. Yoga Mats wants the opposite, which makes a good puzzle |
| O4 | **Restock sources** | Timer, Gourd (silent bonus once per night), Instant Restock (spell, refill + triggers), Akashita (all Stocked stalls on Arrive), Apothecary (enemy guest), Whispering Altar (self, on Banish), Unagi (self-ramping), Vine Basket (payoff) | **Fine.** Note that Gourd is the only one that **doesn't** fire Restock: payoffs, a hidden rule worth stating on the card |
| O5 | **Beast amplifiers: Moonlit Offering vs Spirit Hall vs Beast Shrine** | Offering: +2 Encounters for every beast (more boon and more downside). Hall: ×2 boons on Attuned guests, who can't use stalls. Shrine: Serving per beast | **Fine:** three different levers |
| O6 | **Status-block mirror: Samurai vs Blacksmith** | Both `block_status` with the `always` condition | **Intended mirror** (guest vs stall) |
| O7 | **8 Bewitched: Dancer vs Nine-Tailed Fox** | Same status and stacks: an enemy Ascend vs a player beast | **Fine.** Bewitched has a consistent identity |
| O8 | **Midnight Food: Mooncake vs Magic Mochi** | Both Fee 1, Serving 1. Mooncake: common, Stock 4, ×2 and Free at Midnight (must be on the street). Mochi: epic, Stock 1, run-long growth | **Fine:** burst now vs run investment |

### Weak or missing puzzles (suggestions only)

| Entity | Problem | Proposal |
|---|---|---|
| Hungry Ghost / Playful Spirit | Vanilla baselines; the only decision is need type plus a 3-Coin budget | Fine as Night 1 teachers. The name and prop should telegraph the need (archetypes doc). Optional micro-skill for later Nights: Hungry Ghost "+1 Food need if it passes a Food stall without eating" (impatient hunger) |
| Wandering Shade | Vanilla. 5 Coins is its only quirk | Lean into "the rich one": "Ascend: +1 Coin to guests within 1 step" (a generous pilgrim). That turns Fee stalls near it into a puzzle |
| Ninja | Speed is a stat, not a skill | Fine for a T3. Could add "ignores Wet" (a nimble runner) to make it a counter-unit |
| Stone Stacking / Warm Water | Vanilla starters | Fine (StS starters). If the Monk adopts them, a Monk relic could reward Free stalls |
| Kappa | No boon on the beast itself (the boon is Pickle Stand's free food) | Violates "every beast has boon + downside". Wet was rejected as too harsh. Small boon options: "Encounter: steal 1 Coin, then fulfill 1 Joy (a prank is fun)", or "Ascend: restock the nearest Pickle Stand" |
| Baku | Pure boon (its condition is the only cost) | Options: "eats all statuses, buffs too" (it eats good dreams as well, hurting Well Rested and Attuned guests), or "Encounter: the guest also loses 1 Coin" |
| Hanzaki | Pure boon (Banish is a free removal) | Options: "Banished guests' stall loses 1 stock" (it muddies the water), or "Hanzaki blocks the walkway: guests on its tile can't move this turn" |
| Candy Nuts | Clear finisher, but cap/stock 2 and Restock 4 make it rare to trigger | Fine. Watch it in balance sims |

---

## Actual data/text bugs to fix

Each item was verified against data and code. Skill text is pasted verbatim, never filled from parameters (`stall_definition.gd:26-33`, `card_display.gd:242-249`).

### Wrong or missing numbers in card text

| Item | Text says | Data does |
|---|---|---|
| Paper Boats (`paper_boats_apply_wet`) | "Serve: Apply 2 Wet." | `stacks: 1` at every tier |
| Spicy Skewer (`spicy_skewer_apply_tingling`) | "Serve: Apply 2 Tingling." | `stacks: 4` at every tier |
| Yoga Mats (`restorative_yoga`) | "+1 fulfillment" | `bonus` 1 / 2 / 3 by tier; T2/T3 cards still say +1 |
| Moon Shrine (`moon_shrine_aura`) | "Apply Moonlit to nearby stalls. After midnight." | +1 / +2 / +3 Serving by tier (`moonlit_1..3`), never stated; Moonlit has no description |
| Beast Shrine (`beast_shrine_value`) | "+1 value per beast on board" | Counts the Parade queue **and** the street (`scale_stat_by_beast_count_effect.gd:27-30`) |
| Nine-Tailed Fox | "Encounter: Fulfill 1 of target's need. If target has that need." / "Interact: Apply status to target." | Fulfill **2 Joy**, then **8 Bewitched** |
| Tanuki | Same generic fulfill text / "Encounter: Apply status to target." | Fulfill **2 Food**; **5 Lost** on every Encounter |
| Akashita | "Spawn: Restock all product stalls." / "Encounter: Apply status to target." | Restock all Stocked Stalls that aren't full; **1 Wet** |
| Qilin (stall-level override) | "Encounter: Give 3 coins to target. Encounter: Apply status to target." | Never names **Gilded Burden** or its Reputation cost |
| Magic Mochi | Stall override: "Each restock after midnight permanently increases value by 1." Skill text: "Serve: +1 value per previous restock." | Only after-Midnight restocks count. The bonus lasts **the whole run** and is shared by every Mochi. The skill text is wrong; the override is right but says "value" |
| Lantern Bearer (`lantern_summon`) | "Summon 2 guests from the queue with 1 need and 1 money." | 2 copies of **one** random queued guest type (not a boss or Lantern Bearer). The queue is unchanged |
| Lucky Frog (`lucky_frog_upgrade_bonus`) | "Apply Lucky Frog Buff to stall." | +1 Serving, never stated |
| Spirit Hall / Rest House | "Serve: Apply Spirit Attuned." / "Serve: Apply Well Rested." | The player is never told: Attuned = can't enter stalls and Encounter boons ×2; Well Rested = ×2 fulfillment. **No status has description text** |
| Drunkard (`disruptive_entrance`) | "Enter: Reset service durations at this stall." | Resets every in-stall guest on the **whole street** (`reset_service_durations_effect.gd`; `guide-creating-guests.md:211` agrees with the code). Fix the text or scope the effect |
| Samurai / Blacksmith | "Block all status effects." | Correct, but it should say buffs are blocked too (intended; archetypes doc) |

### Glossary drift in shipped text

| Old term | Where (verified) | Use |
|---|---|---|
| "money" | `steal_money`, `encounter_give_money`, `lantern_summon`; `card_display.gd:175` "¢" | Coins |
| "Cost" / "cost" / "price" (stall charge) | `midnight_feast` "Cost becomes 0"; `healthy` "+1 cost"; `economical` "-1 price" | Fee / Free |
| "value" (stall serving) | `average_adjacent_value`, `beast_shrine_value`, `midnight_feast`, `mochi_stand_bonus_value`, `magic_mochi_stand` override, `economical` | Serving |
| "Spawn:" | `akashita_restock_all`, `cat_lady_summon`, `lantern_summon`, `slow_service`, `moonlit_offering_boost_interact`; "Spawn next queued guest" in `red_bean_spawn_charmed` | Arrive: |
| "beast queue" / "the queue" (beasts) | `pickle_stand_summon_kappa`, `mystical_scroll_summon` | the Parade |
| "Charmed" | `charmed.json` id and name, `dancer_ascend_charm`, `red_bean_spawn_charmed` | Bewitched |
| "Interact" | `apply_status_on_interact` ("Interact:"), `moonlit_offering_boost_interact` ("Interact need"), `card_display.gd:153` | Encounters |
| "product" | `akashita_restock_all`, `instant_restock` description, `hanafuda_card_adapter.gd:22` "Product Stall" | Stocked Stall |
| "bulk" | `banish_weakest_after_bulk` "After bulk serve:", `hanafuda_card_adapter.gd:24,120` "Bulk" | Crowd |
| "Descend:" | `gilded_burden_extra_penalty` | Drifted back |
| "level" | `gourd_double_restock`, `lucky_frog_upgrade_bonus` ("Once per level"), `ox_hour_bell_early_midnight`, `mystical_scroll_summon` ("Level start:") | Night |

The UI code items (`card_display.gd`, `hanafuda_card_adapter.gd`) are already tracked in the glossary's Known drift. They are listed here so one sweep can fix data and UI together.

### Names shown as ids

`locales/` is empty, so names fall back to `id.replace("_", " ").capitalize()` (`base_definition.gd:41-46`). That shows:
- "Moonlit 1", "Moonlit 2", "Moonlit 3" for one status
- "Nine Tailed Fox" and "Ox Hour Bell" (hyphens lost)
- "Lucky Frog Buff" and "Spirit Attuned" (internal names)
- "Charmed" instead of Bewitched

### Test content in shipped data

`data/skills/test_aura.json` and `data/status_effects/test_aura_debuff.json` are loaded by ContentRegistry, but no card, guest, src file, test or tool references them (`grep` over `src/ test/ tools/`). Move them to a test fixture or delete them.

### Rules to confirm (maybe unintended)

- **Rest House placed after Midnight never closes.** The same goes for a late Mooncake (never doubles) and a late Silk Market (never switches): "Midnight:" stall skills have no catch-up. This is a fine timing puzzle if intended; the card should then say "if on the street at Midnight".
- **Gourd's bonus restock fires no "Restock:" triggers.** Intended? (It makes Gourd + Pickle/Mochi/Vine weaker than it reads.)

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

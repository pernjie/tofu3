# Archetypes and themes

A living design reference for hero pools, archetypes, motif families, naming and category rules. **Pern Jie's decisions are ground truth.** Each item is marked:
- **Decided:** Pern Jie's call
- **Agreed:** proposed, and Pern Jie didn't object
- **Proposed:** a suggestion awaiting a call
- **Open:** listed in [Open Design Calls](#open-design-calls-living-checklist)

What each entity *does* (stats, skills, puzzles, dominance audit) lives in [docs/content-catalog.md](content-catalog.md). Player-facing words follow [docs/glossary.md](glossary.md). Content in the design doc's planned sections (`docs/design-doc.md`, "Content pools", "Backlog", "Lore and naming reference") is **placeholder inspiration**. Its names aren't meant to be used as-is.

**Contents**
1. [Heroes](#heroes)
2. [Naming convention](#naming-convention)
3. [Naming Standard](#naming-standard)
4. [Category rules](#category-rules)
5. [Mechanical subthemes & reserved motifs](#mechanical-subthemes--reserved-motifs)
6. [Rename proposals](#rename-proposals)
7. [Open Design Calls](#open-design-calls-living-checklist)
8. [Changelog](#changelog)

---

## Heroes

### Codenames (Decided)

Hero animals and masks are **placeholders, not locked**. Use the codenames in design talk. The repo ids stay until a rename pass.

| Codename | Repo id | Pillars | Motif family | Avoid |
|---|---|---|---|---|
| **Tamer** | `angry_bull` | Mythical beasts and **the Parade**; **big-upside/big-downside tradeoffs**; the **Midnight** archetype; **Banish**; **Restock** | The Night Parade, the ox hour and Midnight, moon festival food, pungent and spicy street food, sumo, eel and fugu thrill-eating | Coins and luck as a payoff (Hustler); Free and karma payoffs (Monk) |
| **Hustler** | `fat_cat` ("Fat Cat" is a placeholder name and can change) | **Coins and Jade** economy; **chance, luck, fortune**; **Joy AoE**; **festival games** | Square-hole coins, fortune slips, goldfish scooping, ring toss, lion dance, street performers, the treasure ship | Betting or gambling framing: it is fortune and festival games (design doc content guidelines) |
| **Monk** | *(planned; no hero JSON)* | **Reducing base needs**; **Free service and karma**; **Cleanse**; calm and simplicity | Rock gardens, temple tea, vegetarian temple fare, wooden fish (*mokugyo*), lotus, prayer beads, stone stacking, free hospitality to quiet spirits | Heavy doctrine; "cult", "sect" and "poverty" wording; worshipped figures on screen |

### Monk framing (Decided)

Pern Jie asked whether to drop the Buddhism/monk aspect, given the game's Japanese/Chinese focus. **Decision: keep it.** Frame it as **Zen/Chan temple-fair culture and monastic hospitality**, which is native to both Japanese and Chinese tradition:
- rock gardens, temple tea and vegetarian fare
- wooden fish, lotus, prayer beads, stone stacking
- monks offering free hospitality to quiet spirits

Keep worshipped figures (the Buddha, bodhisattvas) **offscreen**: presences, blessings and relics only, never characters. Avoid doctrine-heavy terms. The design doc's Monk Frog row and motifs line still list "cults" and "poverty" (`docs/design-doc.md:238,350`); read those as "followers / assembly" and "simplicity / alms" until that row is rewritten.

### Implementation status (verified)

| Fact | Evidence |
|---|---|
| Every card is neutral: 24 stalls, 7 relics, 3 spells and 2 enhancements have `hero_id: ""`. Beast Call has no `hero_id` key, which defaults to `""` | `data/**`; `card_definition.gd:40` |
| The shop **does** filter by hero: it keeps a card if `def.hero_id == hero_id or def.hero_id == ""` (enhancements too). The wiring exists; the data doesn't use it | `shop_system.gd:193-216` (filter at `:203`) |
| `data/stalls/angry_bull/` is only a folder. ContentRegistry loads subfolders recursively and ignores the folder name | `content_registry.gd:80-97` |
| `exclusive_cards` and `passive_skills` are parsed but **never read**. Both heroes have them empty | `hero_definition.gd:7-8,26-31`; `data/heroes/*.json` |
| There is no hero select. Start always begins a Tamer (`angry_bull`) run. Hustler is reachable only via the simulator (`--hero=fat_cat`) | `level_flow_manager.gd:39`, `game.gd:93`, `tools/ui_smoke/ui_smoke.gd:135`, `tools/sim/sim_cli.gd:9` |
| Monk has no hero file | `data/heroes/` holds only `angry_bull.json`, `fat_cat.json` |

### Starting decks (verified, `data/heroes/`)

| Hero | Reputation · Jade | Opening hand | Deck (8 / 6 cards) |
|---|---|---|---|
| Tamer (`angry_bull`) | 10 · 8 | 3 | Barley Tea ×3, Stone Stacking ×3, Roof Raising ×1, Beast Call ×1 |
| Hustler (`fat_cat`) | 10 · 10 | 3 | Barley Tea ×3, Stone Stacking ×3 |

### Draft pool mapping (DRAFT, not wired)

This is a starting draft for when `hero_id` gets used. It maps existing cards to **Neutral**, **Tamer**, **Hustler** or **Monk** by what the mechanic does today. Moving a card means setting its `hero_id` (and optionally its folder).

| Pool | Stalls | Relics | Spells | Enhancements |
|---|---|---|---|---|
| **Neutral** | Barley Tea, Stone Stacking (starters); Shadow Puppets (pure adjacency) | Weaver's Shuttle, Lucky Frog | Roof Raising | Economical |
| **Tamer** | Pickles, Red Bean, Smelly Tofu, Spicy Skewers, Paper Boats, Ghost Stories, Teahouse, Mooncakes, Mochi, Moon Terrace, Silk Market, Parade Deck, Spirit Medium, Sumo Ring, Pufferfish, Paper Offerings, Unagi, Blacksmith | Gourd, Vine Basket, Parade Offering, Parade Scroll, Midnight Bell | Beast Call, Delivery | — |
| **Hustler** | *none today* | *none today* (Lucky Frog could move here with a Coin effect) | — | — |
| **Monk** | Footbath, Zen Garden, Candied Fruit (a finisher reduces what's left) | — | Blessing (fulfill a need) | Healthy (cleanse) |

Notes on the draft:
- **Hustler has no card today.** None of its pillars (Coins, Jade, chance, Joy AoE, festival games) has a player card. The `grant_tokens` (Jade) effect exists, but no content uses it (`src/skill_effects/grant_tokens_effect.gd`). The Joy AoE that exists is the enemy-side Cat. Hustler is the biggest content gap.
- **Tamer holds 18 of 22 shopable stalls.** If pools are wired as drafted, the Monk shop would offer 4 stalls (3 Monk + Shadow Puppets) and the Hustler shop only 1 (Shadow Puppets). Wire pools **after** each hero has 6 or more cards of its own.
- **Free stalls sit with Tamer today** (Paper Boats, Pickles, Paper Offerings, Moon Terrace). Free is a Monk pillar. Their Free is incidental to a Tamer tradeoff, so they stay Tamer. Monk "Free" *payoffs* (karma, rewards for Free serves) should be Monk-only.
- **Zen Garden** (`yoga_mats`) rewards debuffs, which is a Tamer tradeoff *payoff*. Under the Zen Garden name (applied 2026-12-27), it reads as Monk: calm for the troubled. **Open** which pool it lands in.

---

## Naming convention

This follows `docs/design-doc.md:61` strictly.

1. **Use the real word only when it is widely recognizable and pronounceable:** takoyaki, sumo, satay, mochi, kappa, qilin, sake, zazen, tanuki, tengu, baku.
2. **Use plain English when the real word is obscure,** and keep the real word in the flavour text. So: no *misemono*, *noren*, *jorōgumo*, *takigyō*, *hyōshigi* or *mori-shio* as display names. Example: "Candied Fruit" (*tanghulu*, candied hawthorn on a stick).
3. **Drop filler words:** Spirit, Magic, Mystical, Ancient.
4. **Creatures keep their own names** (Kappa, Qilin, Nine-Tailed Fox, Hanzaki, Akashita).
5. **Keep titles to 1-2 words** and name the thing itself, not the structure it's sold from. See the [Naming Standard](#naming-standard) (this replaces the old "noun plus a plain stall word" rule).
6. Never use a silly or flattening stand-in ("fried balls", "wrestling").
7. Display names live in `locales/en.csv` (`keys,en`, keyed by each definition's `display_name_key`, registered in `project.godot`). Hyphens and casing are set there ("Nine-Tailed Fox", "Weaver's Shuttle"). An entity with no row falls back to its prettified id, so add a row whenever the id doesn't read as the name. Ids and filenames never change for a rename.

---

## Naming Standard

**Decided (Pern Jie, 2026-12-27).** Every stall, relic, spell, guest and status follows these rules:

- **1-2 everyday English words**, sayable aloud at a night market (a widely known real word is fine, per the convention above).
- **Stalls name the food or activity directly:** Mooncakes, Smelly Tofu, Footbath, Ghost Stories. Drop **Stand, Stall, Tent, Platform, Stage, Booth**. Keep a place word only when it's part of the everyday phrase: **Teahouse**, **Sumo Ring**, **Zen Garden**.
- **No stiff or archaic phrasing:** Drunkard (not Sake Reveller), Elder (not Village Elder), Delivery (not Porter's Delivery), Midnight Bell (not Ox-Hour Bell).
- **Basic guests telegraph their need.** The two basic starter guests are a complementary pair: **Hungry Traveler** (Food) and **Playful Child** (Joy). A basic guest's name keeps a clear need cue (a word, or a prop cue), never a generic word like "Child" alone.

`test/integration/test_display_names.gd` enforces the stall rule (1-2 words, no structure word) for every stall.

**Still outside the standard (not renamed; flagged for a later call):** Weaver's Shuttle, Parade Offering, Roof Raising, Tea Master, Lantern Bearer, Cat Lady, Spider Lady, Nine-Tailed Fox, Monkey King, Vine Basket, Lucky Frog, Stone Stacking, Paper Boats, Shadow Puppets. All are already 2 words (or a hyphenated creature name) with no structure suffix; they're listed because they read as phrases or titles rather than plain nouns. Creature names (Nine-Tailed Fox, Monkey King) are covered by rule 4 and are likely fine as they are.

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
- Current relics checked against this rule:
  - **Loom** was a craft *activity*, not a legendary object → renamed **Weaver's Shuttle** (`loom`, applied 2026-12-27)
  - **Vine Basket** is borderline mundane: it needs mystical flavour ("a basket that never empties"), or a rename
  - Gourd (a magic gourd from folk-epic), Midnight Bell and Parade Scroll (`mystical_scroll`) fit
  - Lucky Frog fits as a lucky charm
  - Moonlit Offering fit, but its name clashed with the Moonlit status → renamed **Parade Offering** (`moonlit_offering`, applied 2026-12-27)

### Units

| Kind | Rule | Template | Current members |
|---|---|---|---|
| **Spirit Guests** | Mostly **human roles** on the shared spirit template (`docs/art-direction.md:174`). Basic Food-only or Joy-only guests must **telegraph their need through name and prop** | Basic Spirit Guest | 13 core guests |
| **Pets** | **Cozy companions** (cats, dogs) on a small companion template, separate from human spirits and from beasts. Non-core, so it costs nothing if one leaves wanting. Tiny needs, a cute boon | Small companion template (new) | Cat (summoned by Cat Lady). **Cat Lady + Cat pairing: keep** (Pern Jie likes it; no strong reason to change. The hero animals are placeholders, so a pet cat no longer collides with a hero) |
| **Mythical Beasts** | Mythical **creatures**. Every beast carries a **boon + downside** tradeoff. They walk against the flow in the Parade | Not the guest template (`docs/art-direction.md:257`) | Akashita, Baku, Hanzaki, Kappa, Nine-Tailed Fox, Qilin, Tanuki. Kappa, Baku and Hanzaki currently break the boon+downside rule (catalog audit) |
| **Bosses** | In between: **legendary folk-epic figures or yokai lords**. Beloved folk-epic figures like the Monkey King are fine. **Solemn, actively worshipped pantheon deities stay offscreen** | Tinted, larger Basic Spirit today (`docs/art-direction.md:554`) | Tengu, Monkey King |

#### Basic guests: names and props that telegraph the need (names applied 2026-12-27; props Proposed)

"Festival Child" or "Child" alone isn't enough; the name or the prop must hint Food or Joy. Hungry Traveler and Playful Child are the complementary Food/Joy starter pair. **The names below are applied** (display names in `locales/en.csv`; ids unchanged). The props are still proposals, except where a built prop is noted.

| Original | Needs | Name today | Prop that hints the need |
|---|---|---|---|
| Hungry Ghost | F3 | **Hungry Traveler** (was Hungry Ghost: too scary, and no pair with the Joy guest; "Hungry" says Food) | **Built:** a bowl of plain white rice held out and chopsticks raised (`prop_rice_bowl`, `prop_chopsticks`): he has only plain rice and wants something to go with it |
| Playful Spirit | J3 | **Playful Child** (was Pinwheel Child; "Playful" says Joy and pairs with Hungry Traveler) | **Built:** a big four-colour paper pinwheel raised in one paw (`prop_pinwheel`) |
| Wandering Shade | F2 J2 | **Pilgrim** ("Shade" is a Western underworld term) | Rice-ball bundle on the staff (Food) and a paper fan (Joy) |
| Old Man | F1 J4 | **Elder** (was Village Elder) | A go board under his arm (Joy-heavy), and a small teacup |
| Drunkard | J4 | **Drunkard** (was Sake Reveller: too stiff) | **Built:** the lacquered *hyōtan* gourd (`prop_medicine_gourd`, moved from the Apothecary 2026-12-27), a sake flask. A sake cup and festival headband stay ideas |
| Apothecary | F4 | **Peddler**: he restocks stalls, which isn't an apothecary's job | Shoulder-pole baskets (not built; plain spirit today) |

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
| **Harvest & porters** (Tamer) | Restock | Gourd, Vine Basket, Unagi, Delivery, Akashita, Paper Offerings; Peddler (enemy) | |
| **Strong flavours** (Tamer tradeoffs) | Big Serving plus a debuff | Smelly Tofu (Smelly), Spicy Skewers (Tingling), Ghost Stories (Spooked) | |
| **Steel / Forge** | Status-blocking | Blacksmith (stall), Samurai (guest) | See below. "Forge" is reserved here, so the upgrade spell was renamed Roof Raising (`forge_ahead`, applied 2026-12-27) |
| **Water, where intuitive** | Wet | Paper Boats, Akashita | Not forced. See below |
| **Bath, steam, herbal** | Cleanse | Footbath, Healthy, Baku (the dream-eater) | Not incense (reserved) |
| **Incense** | *(reserved)* | none | Reserved for its own future spirit/Monk theme |
| **Spider & silk** | Midnight need-switch | Spider Lady, Silk Market (and Tengu's swaps) | See below |
| **Fox fire & dance** | Bewitched | Nine-Tailed Fox, Dancer, Red Bean | Red Bean framing: the sweet aroma lures the next guest in early |
| **Trickster** | Lost | Tanuki | |
| **Ghost stories** | Spooked | Ghost Stories | |
| **Fortune** (Hustler) | Coins, Jade, chance | Qilin (Coins); `grant_tokens` (unused) | Needs content |
| **Spectacle** (Hustler) | Joy AoE | Cat (enemy-side pet) | Needs player content (lion dance, fireworks) |
| **Stillness** (Monk) | Free service, reduce needs, calm | Stone Stacking, Blessing, Candied Fruit; Free stalls | |
| **Processions & heralds** | Summon | Cat Lady, Lantern Bearer, Monkey King clones | Lantern is the setting and the UI; avoid more lantern-named cards |
| **Market opening** | Bonus plays | Loom, Vine Basket | |
| **Carpentry, roof-raising** | Upgrade / Merge | Roof Raising, Lucky Frog | Upgrades visibly add roof tiers |

**Reserved and banned words**
- "Spirit": never in card names (**Agreed**). Every guest is a spirit, so the word tells the player nothing. Applied 2026-12-27: Playful Spirit, Spirit Hall, Spirit Attuned and Spirit Touch now display as Playful Child, Spirit Medium, Trance and Blessing (their ids keep the word).
- "Magic", "Mystical", "Ancient": banned as filler.
- "Moon" / "Moonlit": Midnight effects only.
- "Incense": the future Monk/spirit theme only.
- "Forge" / "Steel": status-blocking only.
- Shrine, altar, hall, statue: object words. On a stall, name the activity instead.

### Status-blocking (Steel / Forge) (Decided)

Blocking **all** statuses, buffs included, is an **intentional double-edged puzzle, not a bug**.
- Samurai ignores Well Rested and Trance as well as debuffs.
- Blacksmith refuses Moonlit and Lucky Frog (status) as well as Smelly.
- Blacksmith's immunity is interesting because many harmful stall statuses will come from the beast tradeoff archetype. Because it also ignores buffs, it isn't always the right pick.
- **Card text must say so plainly:** "Ignores all statuses, good and bad."
- **Today's gap (verified):** the only harmful stall status in shipped data is Smelly (Closed only ever hits the Teahouse itself). Until the beast archetype adds more, Blacksmith is near-dominated by Stone Stacking at T1 (catalog audit D1).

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
- Keep other thread imagery off unrelated mechanics. The Seamstress's "exactly 2" is not a switch, so she was renamed **Tea Master** (`seamstress`, applied 2026-12-27) and no longer carries the thread spool.
- The spool now belongs to the **Matchmaker** (`matchmaker`), a placeholder guest with no skills that is in no level, run, discover pool or the Parade. Its red thread is the red thread of fate, not silk; when it gets a mechanic, check it against this rule (Open call 13).
- The Loom relic was renamed **Weaver's Shuttle** for the category rule (applied 2026-12-27).

### Moon Shrine: does the puzzle still hold? (Open, with recommendation)

**Pern Jie's intent:** hide a powerful post-Midnight effect behind a weak body, boosting Midnight strategies (like an earlier Midnight). It was designed before relics could occupy stall slots, when adjacency was the positioning puzzle.

**What the code does now (verified):**
- Relics are placed on **the same placement slots** (`game_session.gd:249-252`) and stay there **for the whole run** (`:363-371`).
- Relics *can* carry auras (`docs/aura-system.md:183`), so a relic aura would still be positional.
- Stalls go back to the deck every night and are re-placed.
- Midnight, by default, comes only when the last core guest leaves the queue (`turn_system.gd:301,1087-1090`), so the payoff window is the night's tail.

**Assessment:**
1. **The puzzle still holds, and is arguably sharper.** Every slot now competes with relics, so a weak-bodied stall is a real cost, which is the point. As a stall it at least pays rent: Free Joy, Serving 1, cap 1.
2. **Staying a stall is what keeps it interesting:**
   - **Tier scaling** (+1 / +2 / +3 Moonlit by tier) is the Midnight scaling lever; a relic can't tier.
   - **Re-placement every night** means its sandwich position adapts to each night's street; a relic's position is fixed for the run.
   - It costs a card play every night, which is the "weak card in hand" tension the design wants.
3. **The real weakness isn't the category, it's the window.** With Midnight at the tail by default, the aura works for only a few turns unless the player has the Midnight Bell or Red Bean. That is good synergy, but it is also a 2%-per-pick epic that does almost nothing alone.

**Recommendation:** keep it a **stall**.
- Rename it to an activity: **Moon Terrace** (`moon_shrine`; moon viewing is *tsukimi*, kept in flavour). **Applied 2026-12-27.**
- Fix the text to state +1 / +2 / +3.
- Optionally let the body grow a little by tier (e.g. cap 1 / 2 / 2) so T2/T3 feel worth it before Midnight.
- Don't make it a relic.

### Qilin and Gilded Burden (Resolved 2026-12-27: option A, High Hopes)

Every mythical beast has a boon + downside. Pern Jie likes the Coin-giving boon.

**What Gilded Burden does (verified):**
- It is a passive debuff (tags `debuff`, max 99; the unused `curse` tag was removed 2026-12-27). The Qilin adds 1 stack per Encounter, on top of +3 Coins (×2 on Spirit Attuned guests).
- **If that guest drifts back, the player loses 1 Reputation per stack, on top of the normal −1** (`gilded_burden_extra_penalty`, trigger `on_descended`).
- No effect on Ascend or Banish.
- Cleansable (Fish Spa, Healthy, Baku); Samurai blocks it.
- The Qilin's card text names High Hopes and its Reputation penalty (fixed 2026-12-27).

**Options:**

| Option | What changes | Pros | Cons |
|---|---|---|---|
| **A. Reframe** (keep the mechanic) | Rename the status to a non-curse, plain-English name: **High Hopes** ("The qilin's omen raised their hopes: if they leave wanting, −1 more Reputation"). Drop the `curse` tag; keep it a debuff so cleanse still works | Qilin stays purely auspicious; the downside becomes *your* failure to live up to the omen. Keeps the Coin boon, the cleanse/Samurai interplay and the "Coins now, but you must finish them" puzzle. Data-only change | The penalty can still stack hard (3 Encounters, or 5 with Moonlit Offering) |
| B. Change the downside | e.g. "Encounter: +3 Coins and +1 Food need" (a feast to celebrate the omen) | Lighter and more readable; no Reputation spike | Loses the clean "pay it forward" risk; Food-heavy nights get harder in a less legible way |
| C. Swap the beast | Move Coin + curse to a greedy creature (e.g. Pixiu); design a new Qilin | Folklore-perfect | Costs a new beast and art, and loses the Qilin Coin boon Pern Jie likes |

**Recommendation: A (High Hopes).** It fixes the tone with no balance change. Revisit B only if sims show Reputation spikes from stacked Qilin Encounters.

**Resolved 2026-12-27 (option A):** `gilded_burden` displays as **High Hopes**, the drifted-back penalty skill text says High Hopes, the `curse` tag is removed from `data/status_effects/gilded_burden.json`, and the Qilin's card text names High Hopes and its Reputation penalty ("Apply 1 High Hopes (-1 Reputation per stack if drifted back)").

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

Applied with the first choice of every row (the alternatives were not used), then shortened where noted by the Naming Standard pass. All are live as display names in `locales/en.csv`; ids and filenames are unchanged. "Original" is the old display name.

| Original | Now | Replaces sweep name | Why |
|---|---|---|---|
| **Loom** (relic) | **Weaver's Shuttle** (the celestial weaver's shuttle; Qixi legend in flavour). Alt: **Dawn Drum** | Opening Noren (obscure, and a mundane curtain) | Relics must be mystical objects; a shuttle starts the weave on turn 1 |
| **Beast Shrine** | **Parade Deck** (was Parade Viewing Stand) | Misemono Tent (obscure) | Guests watch the Night Parade, and its Serving counts beasts in the Parade |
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

Every display name this pass changed (rows in `locales/en.csv`; ids unchanged). "Before" is the name shown just before the pass.

| Id | Before | Now |
|---|---|---|
| `mooncake_stand` | Mooncake Stand | **Mooncakes** |
| `pickle_stand` | Pickle Stand | **Pickles** |
| `red_bean_stand` | Red Bean Stand | **Red Bean** |
| `smelly_tofu_stand` | Smelly Tofu Stand | **Smelly Tofu** |
| `spicy_skewer_stand` | Spicy Skewer Stand | **Spicy Skewers** |
| `magic_mochi_stand` | Mochi Stand | **Mochi** |
| `pufferfish_stand` | Pufferfish Stand | **Pufferfish** |
| `unagi_stand` | Unagi Stand | **Unagi** |
| `warm_water` | Barley Tea Stand | **Barley Tea** |
| `candy_nuts_stand` | Candied Hawthorn Stand | **Candied Fruit** |
| `fish_spa` | Herbal Footbath | **Footbath** |
| `yoga_mats` | Zazen Garden | **Zen Garden** |
| `ancient_theatre` | Ghost Story Stage | **Ghost Stories** |
| `whispering_altar` | Paper Offering Stall | **Paper Offerings** |
| `spirit_hall` | Medium's Tent | **Spirit Medium** |
| `silk_market` | Silk Weaving Tent | **Silk Market** |
| `moon_shrine` | Moon Viewing Platform | **Moon Terrace** |
| `beast_shrine` | Parade Viewing Stand | **Parade Deck** |
| `old_man` | Village Elder | **Elder** |
| `drunkard` | Sake Reveller | **Drunkard** |
| `ox_hour_bell` | Ox-Hour Bell | **Midnight Bell** |
| `mystical_scroll` | Night Parade Scroll | **Parade Scroll** |
| `instant_restock` | Porter's Delivery | **Delivery** |
| `hungry_ghost` | Hungry Ghost | **Hungry Traveler** (follow-up) |
| `playful_spirit` | Pinwheel Child | **Playful Child** (follow-up) |

### Rejected or superseded sweep suggestions (for the record)

These came from the earlier sweep and are now overruled:
- Water means Wet everywhere, and Kappa applies Wet: **rejected** (Water vs Seafood).
- Fish Spa → Incense Purification: **rejected** (incense is reserved).
- Blacksmith → Guardian Lions relic, debuffs only: **rejected** (blocking all statuses is intended; Blacksmith stays a stall).
- Samurai blocks only debuffs: **rejected** (same reason).
- Moon Shrine → relic: **not recommended** (see above).
- Monkey King → Shōjō or Nurarihyon: **not recommended** (obscure names; Monkey King is low risk).
- Hero animals only on their own hero's content (Lucky Frog, Cat Lady, Cat): **moot.** Hero animals are placeholders, and the Cat Lady + Cat pairing is kept.

---

## Open Design Calls (living checklist)

| # | Call | Options | Recommendation |
|---|---|---|---|
| 1 | Moon Shrine: stall or relic | Keep stall / move to relic | **Keep stall**, fix text, maybe grow its body by tier. **Rename applied 2026-12-27:** Moon Terrace |
| 2 | Qilin downside | A reframe as High Hopes / B change the downside / C swap the beast | **Resolved 2026-12-27: A.** High Hopes applied; the `curse` tag is removed, and the Qilin's card names High Hopes and its Reputation penalty |
| 3 | Exact renames: Loom, Beast Shrine, Whispering Altar, Spirit Hall (+ Attuned) | See Proposed table | **Resolved 2026-12-27:** Weaver's Shuttle, Parade Deck, Paper Offerings, Spirit Medium + Trance (applied with the rest of the Agreed and Proposed tables) |
| 4 | Hero pool wiring | Set `hero_id` now / wait | **Wait** until Hustler and Monk have 6+ cards each, then wire using the draft mapping. Also add a hero select |
| 5 | Basic guest names and props | See basic-guest table | **Names resolved 2026-12-27:** Hungry Traveler, Playful Child (the Food/Joy starter pair), Pilgrim, Elder, Drunkard, Peddler. Props still open, except the Drunkard's gourd |
| 6 | Zen Garden (`yoga_mats`) pool | Tamer (debuff payoff) / Monk (calm for the troubled) | Monk (renamed Zen Garden 2026-12-27; the pool waits on call 4) |
| 7 | Beasts missing boon+downside: Kappa (no boon), Baku and Hanzaki (no downside) | See catalog "Weak or missing puzzles" | Add small tradeoffs; keep Kappa off Wet |
| 8 | Blacksmith's body until harmful stall statuses exist | Fee 1 / Serving 3 / wait for beast stall debuffs | Clear text now, plus a small buff (Fee 1) |
| 9 | Pets template (Cat; future dog) | Separate small companion template / reuse the guest template | Separate template |
| 10 | Late-placed "Midnight:" stalls (Rest House never closed; Mooncakes and Silk Market never triggered) | Intended timing puzzle / add catch-up | **Resolved 2026-12-26: catch-up added.** A stall placed after Midnight fires its Midnight: skill once on placement (see catalog rules) |
| 11 | Monk hero file and starting deck | Create `data/heroes/monk.json` | After the first Monk cards exist |
| 12 | Hustler identity | First cards: Coin and Jade effects (`grant_tokens`), chance, festival games, Joy AoE | Start with 1 relic + 2 stalls that use `grant_tokens` |
| 13 | Matchmaker (`matchmaker`) design | Mechanic, rarity/tier, which Nights or pools it joins | Placeholder today (vanilla F2 J2, 3 Coins, no skills, in no pool), holding the red thread spool. Keep it out of Act 1 until designed; check its mechanic against the Spider/Silk thread rule |

---

## Changelog

- 2026-12-26: created. Records Pern Jie's decisions (codenames; Monk framing; status-block intent; Water vs Seafood; incense reserved; Pufferfish gag kept; Spider/Silk; no "Spirit" in names; Cat Lady + Cat kept) and opens the calls above.
- 2026-12-26: call 10 resolved (Midnight catch-up on late placement).
- 2026-12-27: applied the Agreed and Proposed rename tables as display names in `locales/en.csv` (ids and filenames unchanged); the Proposed rows use their first choice. Also fixed Moonlit (one name for `moonlit_1..3`) and Lucky Frog (status `lucky_frog_buff`, was "Lucky Frog Buff"). Resolved call 3 and the names in call 5; calls 1, 2 and 6 keep only their non-name parts. Props: the lacquered gourd moved from the Apothecary (Peddler) to the Drunkard (Sake Reveller); the thread spool moved from the Seamstress (Tea Master) to the new Matchmaker placeholder (`data/guests/matchmaker.json`, no skills, in no pool); opened call 13 for its design.
- 2026-12-27: applied the 1-2 word **Naming Standard** (approved by Pern Jie) and added its section. Stalls drop Stand/Stall/Tent/Platform/Stage: Mooncakes, Pickles, Red Bean, Smelly Tofu, Spicy Skewers, Mochi, Pufferfish, Unagi, Barley Tea, Candied Fruit, Footbath, Zen Garden, Ghost Stories, Paper Offerings, Spirit Medium, Silk Market (reverted from Silk Weaving Tent), Moon Terrace, Parade Deck. Guests: Elder (was Village Elder), Drunkard (was Sake Reveller); Pinwheel Child kept as the exception. Relics: Midnight Bell (was Ox-Hour Bell), Parade Scroll (was Night Parade Scroll). Spell: Delivery (was Porter's Delivery). Naming convention rule 5 now points to the standard. Rename tables show today's names; added the Naming Standard pass table and the list of names still outside the standard (not renamed).
- 2026-12-27: basic Food/Joy starter pair (approved by Pern Jie): Hungry Ghost → **Hungry Traveler** (`hungry_ghost`; "Ghost" felt scary) and Pinwheel Child → **Playful Child** (`playful_spirit`), so the two starter guests read as a complementary pair that names the two basic needs. Rewrote the Naming Standard as four short rules, replacing the Pinwheel Child exception with the basic-guest rule. Updated the basic-guest table, rename tables, the "Spirit" note and call 5.

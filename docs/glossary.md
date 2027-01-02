# Glossary: player-facing terminology (locked)

This is the canonical vocabulary for everything the player reads: UI, card text, hover rows, content JSON (`description`, display names) and docs that describe the player's view. **This glossary governs future UI, card and content text.** When an internal code name differs (`money`, `tokens`, `interact`), the code may keep it, but player-facing text uses the term here.

The in-game Top HUD and End gong follow it (migrated 2026-12-26). The Shop, interlude, end screens, card text and status tooltips were migrated to it on 2026-12-27. Remaining doc drift is listed under [Known drift](#known-doc--code-drift-to-reconcile-later).

Per-entity naming and rename proposals live in [archetypes-and-themes.md](archetypes-and-themes.md); text bugs against this glossary are listed in [content-catalog.md](content-catalog.md#actual-datatext-bugs-to-fix).

## Currencies

The two currencies **never convert into each other**. Guests' coins go nowhere when spent; the player never receives them.

| Term | Whose | What it is | Visual | Code name | Never say |
|---|---|---|---|---|---|
| **Coins** | Guests | The per-night budget each spirit guest carries and spends at stalls. Resets every night. *Lore: spirit coins turn back into leaves at dawn.* | Bronze square-hole coin (already on the Hanafuda cards) | `money` | "tokens", "¢", bare "money" |
| **Jade** | Player | Run-wide currency earned after nights and spent in the shop | Carved green jade tablet / teardrop: non-round, opposite colour and shape from Coins | `tokens` | "tokens" |

| Term | Meaning | Examples |
|---|---|---|
| **Fee** | What a stall charges a guest, in Coins. A fee of 0 is shown as **Free** | "2 food for 3 coins", "1 joy for 1 coin", "2 food for Free", "−1 Fee", "Fee becomes 0" |
| **Price** | What the shop charges the player, in Jade | "Reroll · 2 Jade" |

Rules:
- Never use bare "cost" in player-facing text (it reads as a card's play cost, and Tofu has none).
- Always pair a currency number with its icon, or with the word when no icon is available.
- Singular and plural: "1 coin" / "3 coins". "Jade" is a mass noun: "1 Jade", "5 Jade".

## Guest outcomes

| Term | Meaning |
|---|---|
| **Ascend** | Fulfilled: a happy departure |
| **Banish** | Forcibly removed mid-street. The destroy/knockout mechanic that triggers synergies (Sumo Ring loser, poisoned pufferfish, Beast removal). Tone: a playful spirit *poof*. Distinct from Ascend |
| **Drifted back** / **Left wanting** | Unfulfilled at the exit; loses Reputation |

## Locked terms (keep as-is)

Stall, Relic, Spell, Imp, Stock, Restock, Tier (T1–T3), Merge, Food, Joy, Reputation, Turn, End Turn, Midnight, Guest (UI; "spirit" in flavour text), Beast, Summon, Reroll, Remove a Card.

## Imps

| Term | Meaning | Code |
|---|---|---|
| **Imp** | A card type: played onto one of your stalls with the turn's play and no other cost. It stays on that stall until the Night ends, and the card comes back next Night. It takes no slot and isn't a stall, relic or Spell. A Merge keeps it; it leaves with its stall. A stall holds one Imp (a stall's data can allow more); a new Imp replaces the old one. Replaces the old working name "Staff" / "Hire Staff" | `ImpDefinition`, `ImpSystem`, `data/imps/` |
| **Its stall** | On an Imp's card, the stall the Imp is on ("this" is the Imp itself) | — |
| **Reach** | How far from its entry tile a stall lets guests in ("Guests 1 tile away can enter this stall too.", Fragrant): tiles along the guest path, in the same lane only. Not an area: "within N tiles" wording and area bonuses (Conch) don't apply. A stall's reaches add up. A guest tries the stall in front of it first, then reaching stalls ahead of it before those behind, nearest first, and walks to the stall it enters. The order is learned, never printed | `EntryReach`, `entry_reach` |
| **Wait** / **waits** | What a guest does at a stall with an entry wait (the Usher's) when the stall is **full or out of Stock**: it stays in front of the stall for up to N turns, tries again each turn and enters once the stall can take it. Only for lack of room: a guest that can't pay or is refused (Wet, Closed…) doesn't wait. While waiting it doesn't pass the stall; if its last try fails, it passes then and walks on. Verb in card text ("the guest waits there"); lowercase | `EntryWait`, `entry_wait` |
| **Waiting** | The guest status a wait puts on: the guest is **held** (doesn't move) for 1 turn per stack. Shown as a badge, a hover row ("Doesn't move. Lasts 1 turn per stack.") and the "Waiting N" popup (the Crowd's wait popup: turns left). A status name, so capitalized. "Held" / "hold" is the engine word for "doesn't move", never card text | `waiting`, `hold`, `GuestHold` |

Usage: "Play the Usher on your Tea." "The Usher's Tea holds guests until it Restocks." "That guest is Waiting 1: it gets one more try." Since 2027-01-02 (the Usher, the Hustler's starter Imp; the first Imp, the Barker, was the reach, 2027-01-01).

## Enhancements

| Term | Meaning | Code |
|---|---|---|
| **Enhancement** | A lasting upgrade bought in the Hub and applied to one stall card (1 per application). It comes with the card every Night; a Merge keeps the enhancements of both cards. Shown as lantern charms on the card and lanterns on the stall's eave. Names are one adjective that reads as a shop sign before the stall's name ("Wholesale Dumplings", "Cozy Footbath") | `EnhancementDefinition`, `data/enhancements/` |
| **seat** | A place for one guest in a Service Stall (its capacity). Lowercase, an everyday noun like "tile": Grand's `+1 seat.` | `capacity` |
| **play** / **your play** | The turn's card play: 1 each turn (bonus plays add more). Playing a card uses it, a Merge included; Pop-up's "You can place this without using your play." is the one exception, and only for a placement. Lowercase, an everyday noun | `DeckSystem.max_plays_per_turn`, `GameSession.get_play_cost` |
| **place** | Put a stall (or relic) card on an empty slot, building a new stall. A Merge is not a placement, so "place" rules (Pop-up, Flagship's "Placed 1 Tier higher.") don't apply to it | `CardInstance.PLAY_PLACE` |
| **Warm** | A guest buff from Cozy: "Whenever this has a need fulfilled, add 1 to the amount. Spends 1 stack each time." The buff twin of Numb and Spooked | `warm` |

Since 2027-01-02 (the new enhancement set; play and place since its Epics, the same day). "Bargain" now names the enhancement only; the old Tamer backlog pact of that name is gone.

## Spots (the Hustler's feng shui)

| Term | Meaning | Code |
|---|---|---|
| **Spot** | A placement slot marked for one Night. The stall on it gains the spot's status. The player noun ("slot" stays internal) | `SlotStatusSystem.mark_slot` |
| **Bright Star** | The good spot, and the status its stall has: +1 Fulfillment | `bright_star` |
| **Dark Star** | The bad spot, and its status: −1 Fulfillment (never below 0) | `dark_star` |

Usage: "the stall on the Bright Star", "Both spots move every Night." The spots move every Night, never turn to turn (the Hustler's text, `HERO_HUSTLER_DESC`). Since 2027-01-01.

## Tightenings (old → new)

| Old | New | Note |
|---|---|---|
| "Day N" / "Levels Completed" | **Night N** / **Nights hosted** | Each level is a night |
| HUD "Queue: N" | **Arriving N** | |
| Raw phase names ("Service Resolution") | Hidden | Internal state, not player text |
| "Product Stall" | **Stocked Stall** | Keep **Service Stall** |
| "Bulk." | **Crowd.** | |
| "Value" / "Serving" (the stall stat: how much of a need one serve fulfills) | **Fulfillment** | e.g. "+1 Fulfillment", "exactly 1 Fulfillment". The noun Fulfillment only ever means this stat; the act is always the verb ("fulfill 1 Joy", "has Food fulfilled"). Code: tier key `fulfillment`, `StallInstance.get_fulfillment()` (renamed from `value` / Serving 2027-01-01) |
| Beast need "Interact" | **Encounters** | Matches the `Encounter:` trigger |
| Trigger labels "Spawn:" / "Arrive:", "Restock:", "Midnight:", "Need fulfilled:" and the rest | A sentence: **When this arrives, …**, **At Midnight, …**, **After this has a need fulfilled, …** | Only **Serve:** and **Encounter:** stay labels ([skill-descriptions.md](skill-descriptions.md), 2027-01-01) |
| "beast queue" | **the Parade** | |
| "Charmed" | **Bewitched** | It is a debuff |
| "Tingling" (status) | **Numb** | id `numb` |
| "Well Rested" (status) | **Refreshed** | id `refreshed` |
| fulfil / fulfilment | **Fulfill** / **Fulfillment** | US spelling. The noun is the stall stat only (see above) |

## Rules wording

| Rule | Short wording | Meaning |
|---|---|---|
| Self-trigger | A skill **can't set itself off** | A skill never fires again from something it caused itself, however indirectly (Snacking's Food can't, via another card's Joy, trigger the same Snacking). Each separate hit, guest or fulfillment still triggers it, and the same card on another guest or stall fires as usual. Engine rule since 2026-12-31 (`TriggerSystem`) |
| Clone | A clone is a **copy** | A clone (Monkey King) has the original's remaining needs, Coins and every status, with the same stacks and remaining duration, bad ones (Numb, Spooked) included. It doesn't count as gaining them. It still can't act on the turn it appears. It has **visited** nothing: every stall takes it once. Since 2026-12-31 (`BoardSystem.clone_guest`) |
| One visit | Each guest enters each stall **once per Night** | A guest that has entered a stall (served or not) is **Visited** there, and that stall won't take it again this Night: it passes it instead. Being turned away (no need, no Stock, no seat, the Fee, Wet) isn't a visit. A Merged stall is the same stall, still visited; a Sushi course or a Hotpot's another round is one visit. Shown as the **Visited** row on a guest's hover; a core rule, never printed on cards. Since 2027-01-01 (`GuestInstance.entered_stalls`) |

## Optional ideas (not chosen, not locked)

These are open ideas only. Do not use them until they are decided.

- Spell → Talisman
- Enhancement → Lantern

## Known doc / code drift to reconcile later

- **Shop rarity prices:** code 3/4/6/8 (`src/definitions/base_definition.gd:3-8`) vs design doc build status 3/5/8/12 (`docs/design-doc.md:556`) vs relics guide 30/50/80/120 (`docs/guide-creating-relics.md:9,292`).
- **Turn phases:** code has 9 (`src/systems/turn_system.gd:7-18`, adds beast movement and beast interaction) vs 7 in `docs/game-loop.md:9-17` and `docs/design-doc.md:473`.
- **Spells:** go to discard and return next level (`src/systems/deck_system.gd:96-98`, `src/game/run_progression.gd:118-121`) vs "permanently removed" in `docs/guide-creating-spells.md:9`.
- **`steal_money`:** the beasts guide describes a `fraction` (`docs/guide-creating-mythical-beasts.md:72,243`); the code uses a flat `amount` (`src/skill_effects/steal_money_effect.gd:10-14`).
- **Hungry Traveler (`hungry_traveler`):** balance doc says "2 food, 2-3 money" (`docs/game-balance.md:57`); data has 3 food / 3 money (`data/guests/hungry_traveler.json`).
- **Shadow Theatre vs Shadow Puppets:** the art direction reference stall is "Shadow Theatre" (`docs/art-direction.md:59,255,292`); the game shows "Shadow Puppets" (`data/stalls/tamer/epic/shadow_puppets.json`).
- **"fun" for Joy:** the design doc still says "fun" in places (`docs/design-doc.md:555,599`).
- **Title (fixed 2026-12-31):** the Title screen's archway plaque reads **Tofu** (`UI_TITLE_NAME`), like the docs; "Patrons of the Night" remains only as the heading of `CLAUDE.md`.
- **Migrated (2026-12-26):** the in-game HUD's "Tokens: N", "Reputation: N", "Turn: N", "Queue: N" and raw phase label are gone. The floating Top HUD shows Reputation and Jade charms, a **Night N** stamp (it turns moonlit with a full moon at **Midnight**), the **Arriving** badge and, only when it differs from Arriving, a crescent countdown of guests until Midnight. Turn and Midnight status live in the stamp's tooltip. The End gong face reads **End** (short for End Turn) and its "N Play(s) Left" slip is gone (see `docs/art-direction.md`, "Floating Top HUD" and "End gong").
- **Migrated (2026-12-31):** the Night N stamp and its crescent countdown are replaced by the **time-of-day dial** (dusk → **Midnight** → dawn) with **Night N** over **N to Midnight** / **Midnight**; the Hub shows the same dial at **Dawn** with **Next: Night N**. The Hub's Next Night gong face is blank ("Next Night" on hover), and **Remove Card** lives in the deck view.
- **UI and card text (fixed 2026-12-27):** the Shop, interlude, victory and game-over screens, card labels and Hanafuda rows now use the glossary (Night, Jade, Coins, Stocked Stall, Crowd, Encounters). Skill and card text uses Drifted back, Fee/Free and the Parade. Status descriptions are in `locales/en.csv`.
- **Card wording (revised 2027-01-01, Pern Jie):** the stall stat Serving is now **Fulfillment** (player-facing and internal). Card text follows [skill-descriptions.md](skill-descriptions.md): only `Serve:` and `Encounter:` stay labels; every other trigger is a When / After / At / If sentence, "this" for the card itself, deltas as "+N Stat", areas as "within N tiles" (no `Aura (N):` prefix).
- **Display names (fixed 2026-12-27):** names come from `locales/en.csv` (a Godot CSV translation registered in `project.godot`), keyed by each definition's `display_name_key`; an entity with no row falls back to its prettified id (`BaseDefinition.get_display_name`). Bewitched (`bewitched`), Trance (`trance`) and High Hopes (`high_hopes`) now show their glossary names. When renaming an entity, update its id, filename, localization keys, references, and docs all at once so internal ids match display names.

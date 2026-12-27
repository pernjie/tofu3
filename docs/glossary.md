# Glossary: player-facing terminology (locked)

This is the canonical vocabulary for everything the player reads: UI, card text, hover rows, content JSON (`description`, display names) and docs that describe the player's view. **This glossary governs future UI, card and content text.** When an internal code name differs (`money`, `tokens`, `interact`), the code may keep it, but player-facing text uses the term here.

The in-game Top HUD and End gong follow it (migrated 2026-12-26). Other existing UI and data text predates this glossary and is migrated when the new Shop and screens are built (see [Known drift](#known-doc--code-drift-to-reconcile-later)).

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
| **Banish** | Forcibly removed mid-street. The destroy/knockout mechanic that triggers synergies (Dojo duel loser, poisoned pufferfish, Beast removal). Tone: a playful spirit *poof*. Distinct from Ascend |
| **Drifted back** / **Left wanting** | Unfulfilled at the exit; loses Reputation |

## Locked terms (keep as-is)

Stall, Relic, Spell, Stock, Restock, Tier (T1–T3), Merge, Food, Joy, Reputation, Turn, End Turn, Midnight, Guest (UI; "spirit" in flavour text), Beast, Summon, Reroll, Remove a Card.

## Tightenings (old → new)

| Old | New | Note |
|---|---|---|
| "Day N" / "Levels Completed" | **Night N** / **Nights hosted** | Each level is a night |
| HUD "Queue: N" | **Arriving N** | |
| Raw phase names ("Service Resolution") | Hidden | Internal state, not player text |
| "Product Stall" | **Stocked Stall** | Keep **Service Stall** |
| "Bulk." | **Crowd.** | |
| "Value" (stall serving amount) | **Serving** | e.g. "+1 Serving" |
| Beast need "Interact" | **Encounters** | Matches the `Encounter:` trigger |
| Trigger "Spawn:" | **Arrive:** | |
| "beast queue" | **the Parade** | |
| "Charmed" | **Bewitched** | It is a debuff |
| fulfil / fulfilment | **Fulfill** / **fulfillment** | US spelling |

## Optional ideas (not chosen, not locked)

These are open ideas only. Do not use them until they are decided.

- Spell → Talisman
- Enhancement → Lantern

## Known doc / code drift to reconcile later

- **Shop rarity prices:** code 3/4/6/8 (`src/definitions/base_definition.gd:3-8`) vs design doc build status 3/5/8/12 (`docs/design-doc.md:751`) vs relics guide 30/50/80/120 (`docs/guide-creating-relics.md:9,292`).
- **Turn phases:** code has 9 (`src/systems/turn_system.gd:7-18`, adds beast movement and beast interaction) vs 7 in `docs/game-loop.md:9-17` and `docs/design-doc.md:743`.
- **Spells:** go to discard and return next level (`src/systems/deck_system.gd:96-98`, `src/game/run_progression.gd:118-121`) vs "permanently removed" in `docs/guide-creating-spells.md:9`.
- **`steal_money`:** the beasts guide describes a `fraction` (`docs/guide-creating-mythical-beasts.md:72,243`); the code uses a flat `amount` (`src/skill_effects/steal_money_effect.gd:10-14`).
- **Hungry Traveler (`hungry_ghost`):** balance doc says "2 food, 2-3 money" (`docs/game-balance.md:57`); data has 3 food / 3 money (`data/guests/hungry_ghost.json`).
- **Shadow Theatre vs Shadow Puppets:** the art direction reference stall is "Shadow Theatre" (`docs/art-direction.md:59,255,292`); the game shows "Shadow Puppets" (`data/stalls/angry_bull/epic/shadow_puppets.json`).
- **"fun" for Joy:** the design doc still says "fun" in places (`docs/design-doc.md:823,882,921,930`).
- **Title:** "Patrons of the Night" on the start screen (`src/ui/screens/start/start_screen.tscn:38`) vs "Tofu" in the docs (`docs/design-doc.md:1`).
- **Skill text says "money":** `encounter_give_money` reads "Give 1 money to target." (`data/skills/encounter_give_money.json`, `docs/skill-descriptions.md:99`). Qilin overrides it with its own description ("Give 3 coins"), because skill text isn't filled from parameters.
- **Migrated (2026-12-26):** the in-game HUD's "Tokens: N", "Reputation: N", "Turn: N", "Queue: N" and raw phase label are gone. The floating Top HUD shows Reputation and Jade charms, a **Night N** stamp (it turns moonlit with a full moon at **Midnight**), the **Arriving** badge and, only when it differs from Arriving, a crescent countdown of guests until Midnight. Turn and Midnight status live in the stamp's tooltip. The End gong face reads **End** (short for End Turn) and its "N Play(s) Left" slip is gone (see `docs/art-direction.md`, "Floating Top HUD" and "End gong").
- **Existing UI predates this glossary**, to be migrated when the Shop and screens are rebuilt:
  - "Day N", "N tokens", "Remove a Card (N tokens)" in the interlude (`src/ui/screens/interlude/interlude_screen.gd:93,97,166`)
  - "Levels Completed", "Guests Descended" on the end screens (`src/ui/screens/game_over/game_over_screen.gd:16`, `src/ui/screens/victory/victory_screen.gd:16`)
  - "N tokens" on shop slots and the reroll/remove buttons (`src/ui/components/shop_slot.gd:50`, `src/ui/components/shop_panel.gd:65,132`)
  - "3¢" and "2 food for 1¢" on cards, "Interact" need label (`src/ui/components/card_display.gd:153,175,289`)
  - "Product Stall", "Bulk" (`src/ui/hanafuda/hanafuda_card_adapter.gd:22,24,120`)
  - "beast queue" (`data/skills/pickle_stand_summon_kappa.json`); "Spawn:" triggers in several skills (e.g. `data/skills/cat_lady_summon.json`)
- **Display names (fixed 2026-12-27):** names come from `locales/en.csv` (a Godot CSV translation registered in `project.godot`), keyed by each definition's `display_name_key`; an entity with no row falls back to its prettified id (`BaseDefinition.get_display_name`). Bewitched (`charmed`), Trance (`spirit_attuned`) and High Hopes (`gilded_burden`) now show their glossary names. Rename an entity by editing its CSV row, never its id.

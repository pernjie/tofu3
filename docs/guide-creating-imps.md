# Guide: Creating Imps

## Overview

An **Imp** is a card played onto one of your stalls. It uses that turn's play and costs nothing else. It stays on that stall until the Night ends, and the card comes back next Night. It takes no slot and is neither a stall nor a relic (nor a Spell: nothing that reacts to Spells sees it). A Merge or upgrade keeps it; it leaves with its stall. An Imp changes **how** a stall meets guests, not its numbers. The Barker (Hustler starter) is the first: "Guests 1 tile away can enter its stall too."

The type is generic: any hero can have Imps, and a mod adds one with data only (plus one `SkillEffect` class if its rule is new). No core system names an Imp.

**Data flow:** `data/imps/<id>.json` → `ImpDefinition` (`src/definitions/imp_definition.gd`) → played through `GameSession` → `ImpSystem.attach` (`src/systems/imp_system.gd`, a child of `GameSession`) puts the Imp's **status** on the stall → the status's **granted skills** carry the rule (registered with `TriggerSystem` and owned by the stall, like any status-granted skill).

## The pieces of an Imp

Three files, all existing shapes except the card itself:

```jsonc
// data/imps/barker.json — the card
{ "id": "barker", "display_name_key": "IMP_BARKER_NAME", "rarity": "common",
  "card_type": "imp", "hero_id": "hustler", "shopable": false,
  "status": "barker",          // the stall status that carries its rule
  "target_filter": {} }        // which of your stalls it may go on; {} = any

// data/status_effects/barker.json — the rule's carrier
{ "id": "barker", "display_name_key": "IMP_BARKER_NAME",
  "effect_type": "buff", "stack_type": "passive", "max_stacks": "unlimited",
  "cleansable": false, "applicable_to": ["stall"],
  "granted_skills": [{ "skill_id": "barker_reach", "parameters": { "reach": 1 } }] }

// data/skills/barker_reach.json — the rule
{ "id": "barker_reach", "owner_types": ["stall"], "trigger_type": "passive",
  "description": "Guests {reach} {reach|tile|tiles} away can enter its stall too.",
  "parameters": { "reach": { "type": "int", "default": 1, "min": 1, "max": 3 } },
  "effects": [{ "type": "entry_reach", "reach": "{reach}" }] }
```

| Card field | Meaning |
|---|---|
| `status` | The Imp's status (required). Its rules are checked by `tools/validate_data.py`: stall-only, `"cleansable": false`, not hidden, `"stack_type": "passive"`, `"max_stacks": "unlimited"` (one stack per Imp on the stall), used by this Imp alone, and named by nothing else in the data (no effect, aura or hero mechanic may apply it; conditions may check for it) |
| `target_filter` | `StallTargetFilter` keys (`src/targeting/stall_target_filter.gd`, shared with stall-target Spells): `need_type`, `operation_model`, `has_tag`, `can_upgrade`. Empty = any stall |
| `shopable` | Must be `false` for now: the shop has no Imp offerings, so Imps come from starter decks (the schema enforces it) |
| `description` / `description_key` | Optional. Without one the card shows its status's text, which (without its own) is its granted skills' text. So one string serves the card and the stall's hover row ("Barker · Guests 1 tile away can enter its stall too.") |

Text: an Imp is its own entity, so its card text says **its stall** ("…enter its stall too."), never "this stall".

## Rules every Imp follows (ImpSystem)

- **Only ImpSystem puts an Imp on or takes one off.** `attach(card, stall)` applies the status as an ordinary application (`status_applied`, its popup) but not as an affliction: `on_pre_status` immunities (the Blacksmith's) don't turn an Imp away. `remove(stall, card, cause)` takes one stack off (the status goes with the last), sends the card to DISCARD and emits `EventBus.imp_removed(card, stall, cause)`.
- **How many per stall is data.** A stall holds `max_imps` Imps (stall JSON, default 1; `StallInstance.get_max_imps()`, a stat, so a status could change it). Playing one more on a full stall **replaces the oldest**, which leaves through `remove` with `ImpSystem.CAUSE_REPLACED` (`"replaced"`). `max_imps: 0` makes the stall no target.
- **Lifetime.** While on its stall the card is `PLAYED` (so no "return a card from your discard" effect can replay it). A removed card goes to DISCARD; there is no reshuffle in a Night, so it is back next Night either way. The Night ending clears the Imps silently (`ImpSystem.clear()` in `GameSession.teardown`): it never fires `imp_removed`.
- **Merge / upgrade** keep it: the stall instance and its statuses stay, and `StallInstance.upgrade` keeps status-granted skills.
- **Leaves with its stall.** No stall can be removed during a Night today. A future removal path must first take its Imps off through `ImpSystem.remove` with its own cause (say `"stall_removed"`).
- **Card play** goes through `GameSession` (PLAYER_ACTION only, the per-turn play limit, `is_valid_target` → `ImpSystem.can_attach`), so `get_legal_actions()` lists Imp plays and bots and the sim see them with no Imp-specific code.

## Writing an Imp's rule

- **Prefer existing triggers, conditions and effects** in the status's granted skills. The skill's owner is the stall.
- **A new kind of rule is one generic `SkillEffect` class**, registered in `SkillEffectFactory`, never a check on an Imp's id. The Barker's `entry_reach` (`EntryReachEffect`) is a marker effect on a `passive` skill, read by `EntryReach` (`src/skills/entry_reach.gd`); follow that pattern for "while this stall has it" rules.
- **Keep effects synchronous** (no `await` / `call_deferred`), like every skill effect.
- **Reach is not an area.** "N tiles away" on an entry rule means `EntryReach`: same lane only, counted along the guest path from the stall's entry tile, and no area range bonus (Conch) widens it. "Within N tiles" (areas and auras, `AreaOfEffect`) is a different rule.

### The Barker's rule in the engine

STALL_ENTRY (`TurnSystem._execute_stall_entry`) asks `EntryReach.get_enterable_stalls(guest)`: the stall behind the guest's tile first, then the stalls whose reach covers its tile, ahead before behind (in `GuestInstance.facing`, the way it last walked; Lost flips it), nearest first. A guest with reaching stalls, or at a stall such a guest may also try, resolves one at a time in arrival order (`_resolve_entry_in_turn`), so Stock and seats are live. It enters the first stall that lets it in (one entry per turn; the one-visit rule holds). A reached guest walks to the stall's entry tile first (`GuestInstance.step_to`, then `BoardView.queue_guest_move`) and leaves the stall from there; it keeps its facing, passes nothing on the way and emits no Moved. Only the stall behind its own tile can be passed. The order is a rule to be learned: nothing prints it and there is no hover preview.

## Visuals

- The `BoardView` is told about every change: `show_imps(stall, imps)` (oldest first; `[]` = none left). The 2D `BoardVisual` draws nothing (the stall's status row shows the Imp).
- On the 3D street (`src/street3d/street_imp.gd`) each Imp is a small glowing orb with two eyes, floating just past the right end of its stall's marker bar (`Anchor_Markers`), off the stall's face; a second one takes the left corner. Its look comes from `STYLES` keyed by the Imp's id, with `DEFAULT_STYLE` for any Imp without one. Art only. Keep Imps off lavender (the guests' colour).
- Card face: `kind: "imp"`, label **Imp**, the jade frame (`FRAMES["imp"]` in `src/ui/hanafuda/hanafuda_style.gd`) and the hover type row.

## Sacrifice and other removals (designed for, not built)

The planned sacrifice Spell needs nothing new in `ImpSystem`:
- an effect (say `remove_imp`, `target: "stall"`) that calls `ImpSystem.remove(stall, card, "sacrificed")` and puts the removed card on its effect context for a payoff effect after it. Where the card goes (DISCARD, or out of the run through `RunState.remove_card`) is that Spell's design call;
- a global trigger (say `on_imp_removed` [imp card, stall, cause]) fired from `EventBus.imp_removed`, so relics and stalls can react without knowing any Imp's id, with a condition on `cause` when one matters;
- a `has_imp` key in `StallTargetFilter` if a card should target only stalls with (or without) an Imp.
None of these exist yet, on purpose: they are added with the first card that uses them.

## Mods

`ContentRegistry` loads `user://mods/<mod>/data/imps/*.json` (and the mod's statuses and skills) like every other content type; a mod file with an existing id replaces that definition. A new rule type is a mod script only if it is a `SkillEffect` the game already knows; a brand-new effect class is a core edit, as for any skill.

## Bots

`tools/sim/bot_policy.gd` scores an Imp play generically (`_imp_score`): after the turn's best stall play, on the stall that serves the most (Fulfillment, a good spot included), and barely above ending the turn when it would replace an Imp.

## Testing

- `test/integration/test_imps.gd` is the **generic contract** for every Imp in `data/imps/`: the data rules, the card face, targets (your stalls only, none before a stall stands), the play (uses the play, no other cost, PLAYED, no slot, not a Spell), Merges, replacement and `max_imps`, the silent Night end with the card back next Night, immunities, and the view calls. A new Imp gets all of it for free.
- Add a test file for the Imp's own rule. `test/integration/test_barker_reach.gd` covers the reach shape (same lane, 1 tile, not Conch), the entry order and Lost, live Stock and seats in turn order, one visit, the walk (no pass, no Moved, the view's walk then entry), arrivals and Encounters, the Hungry Traveler's pass rule, the Child's skip, the Pilgrim, Bright / Dark Star, Sushi, Crowds and Merges.

## Checklist

1. Status JSON (stall-only, not cleansable, passive, unlimited stacks) with its granted skills.
2. Skill JSON with existing triggers, conditions and effects (or one new generic `SkillEffect`).
3. Imp card JSON (`data/imps/`) and its locale key (`IMP_<ID>_NAME`).
4. Optionally a `STYLES` entry in `street_imp.gd` (the default covers it).
5. Its own test; the contract test covers the rest.
6. Update `docs/content-catalog.md` and, if it adds a term, `docs/glossary.md`.

# Guide: Creating Enhancements

## Overview

An **enhancement** is a lasting upgrade to one stall card, bought in the Hub. It comes back with the card every Night: the stall built from the card gets the enhancement's stat changes and skills. A card gets 1 per application; a Merge keeps the enhancements of both cards, so a Merged stall holds every card's set.

The current set is the **2027-01-02 set** (approved 2027-01-02): twelve neutral enhancements, **all built**: pass 1 the five Commons, pass 2 the three Rares, pass 3 the two Epics, pass 4 the Rares Fragrant and Family (approved the same day). The full table (text, fit rules, puzzles, status) is in [content-catalog.md](content-catalog.md#enhancements-12). This guide holds the rules every enhancement follows and how to add one.

**Data flow:** `data/enhancements/<id>.json` → `EnhancementDefinition` (`src/definitions/enhancement_definition.gd`) → applied to a `CardInstance` in the shop (`CardInstance.apply_enhancement`) → when the card is played, `GameSession` reads the card's play rules (its `card_modifiers`, see [Card rules](#card-rules-card_modifiers)), then `BoardSystem.place_stall` builds the `StallInstance` with the card's enhancements at the card's placement Tier, or `BoardSystem._merge_stall` adds them to the stall it Merges into → `StallInstance.add_enhancements` injects each `stat_modifiers` entry into the stall's `ModifierStack` (source = the enhancement) and creates a `SkillInstance` per `added_skills` id (owned by the stall, registered with `TriggerSystem`).

No core code names an enhancement: which stalls it fits, what it changes and what it does are all data.

## The set (2027-01-02)

| Rarity | Enhancement | Card text | Fits | Status |
|---|---|---|---|---|
| Common | Bargain | `-1 Fee.` | Stalls with a Fee at every tier | Built |
| Common | Express | `Serves 1 turn faster.` | Service Stalls (Crowds too) | Built |
| Common | Grand | `+1 seat.` | Service Stalls, not Crowds | Built |
| Common | Wholesale | `+1 Stock.` | Stocked Stalls | Built |
| Common | Cozy | `Serve: Apply 1 Warm.` | Any stall | Built |
| Rare | Premium | `+2 Fulfillment. +1 Fee.` | Any stall | Built |
| Rare | Lively | `-1 Fulfillment. Serve: Fulfill 1 of the same need for another guest within 1 tile.` | Stalls with 2+ Fulfillment at every tier | Built |
| Rare | Fusion | `Serve: Fulfill 1 of the guest's other needs at random.` | Any stall | Built |
| Rare | Fragrant | `Guests 1 tile away can enter this stall too.` | Food stalls | Built |
| Rare | Family | `Serve: If the guest isn't alone here, fulfill 1 more.` | Joy stalls | Built |
| Epic | Pop-up | `You can place this without using your play.` | Any stall | Built |
| Epic | Flagship | `Placed 1 Tier higher.` | Stalls with more than one Tier | Built |

Rules the short texts leave to the engine:
- **Bargain:** the Fee never goes below 0 (Free). A Fee-1 stall becomes Free, and the Noble never enters Free stalls.
- **Express:** a serve never takes fewer than 1 turn (`StallInstance.MIN_SERVICE_DURATION`), however many copies; a guest that slows service (the Elder, ×2) multiplies the floored duration. On a Crowd it shortens the serve once the Crowd is full.
- **Grand:** left out of Crowds because of the Crowd rule (see [Grand and Crowds](#grand-and-crowds)).
- **Wholesale:** the max Stock is +1 on every path (see [Stock order](#stock-order-wholesale)).
- **Cozy / Warm:** Warm is a buff charge (max 10): "Whenever this has a need fulfilled, add 1 to the amount. Spends 1 stack each time." It is applied after the serve, so it lands on the guest's next fulfillment. Not spent on a 0 amount or a need already met; added after Refreshed's doubling; Numb and Warm cancel, both spent ([status-effect-system.md](status-effect-system.md#trigger-consumed-charges-stack_type-trigger)).
- **Premium:** its +2 Fulfillment is `add_final`, so it lands after every "becomes" and doubling: on Shadow Puppets it is the average + 2 (an `add` would be overwritten by the average, leaving only the +1 Fee), on Mooncakes after Midnight it is 1 × 2 + 2. Its +1 Fee is a plain `add`, so Mooncakes' "becomes Free" still wins. A Free stall gets a Fee (the Noble enters it). Every hit of a multi-hit course gets the +2 (Sushi: 3 pieces of 3).
- **Lively:** its −1 Fulfillment is `add_final` too (same place as Premium's). Its Serve: (`lively_fulfill_nearby`) fulfills 1 of **the need this serve fulfilled** (the served need on the Serve: trigger, so an Any stall shares the need it picked for this visit) for **one** other guest within `{range}` tile (the shared area rule, measured from the stall's slot; Conch widens it and the card text shows it). The pick: only guests who still have that need, never the served guest or a Beast, nor a guest leaving the sweep; then the **nearest** (grid distance), then **route order** (the earliest tile on the route), then **arrival order**. At range 1 every cell in reach is 1 tile away, so route order decides: the guest furthest back on the route (still walking towards the stall) goes first, and a guest on the next lane counts after the stall's own lane. A seat-mate (inside the same stall) counts. Nobody eligible: nothing happens. It is a real fulfillment of that guest: Refreshed, Warm, Numb and Spooked apply and its Need fulfilled fires (the Monkey King clones), but it is never a serve, so no Serve: fires from it (two Lively stalls never chain). Fits only stalls with **2+ Fulfillment at every tier** (`min_stats` `fulfillment` 2), so one copy never takes a stall to 0; copies stacked by Merges can (Stone Stacking T2 with two is 0, floored there, each copy still fulfilling 1 for another guest).
- **Fusion:** its Serve: (`fusion_fulfill_other_need`) fulfills 1 of one of the served guest's **other** unmet needs (not the need this serve fulfilled), picked with `GameRng.EFFECTS` among them in the guest's need order; nothing (and no draw) when it has none. A real fulfillment: Warm adds 1, Numb and Spooked lower it, the Monkey King clones. Skipped for a guest the stall's own Serve: Banished (Pufferfish). With today's Food / Joy guests the pick is never really random (one other need at most); the text says "at random" for guests with more.
- **Fragrant:** the shared **reach** (`entry_reach`, the skill the Barker Imp's status grants too; [game-loop.md](game-loop.md), "Reach"): guests standing 1 tile along the path from the stall's entry tile, **same lane only**, can enter it; each tries the stall in front of it first, then reaching stalls ahead before behind, nearest first, and walks to the stall it enters. **Not an area:** Conch doesn't widen it and its text stays "1 tile" (the `reach` parameter is not an area range). **Reaches add up** (`EntryReach.get_reach` sums every `entry_reach` on the stall): two Fragrant cards Merged reach 2 tiles, a Fragrant stall with a Barker on it reaches 2. Kept through Merges. Fits **Food stalls** (`need_types` `food`: the printed need, so not Paper Offerings, an Any stall, nor Silk Market, a Joy stall that serves Food after Midnight), Stocked and Service alike.
- **Family:** its Serve: (`family_fulfill_more`, `on_pre_serve`) adds 1 to **this serve's** Fulfillment when at least one other guest is inside the stall as it serves (`other_guests_in_stall`). "Inside" is every guest seated when the serve resolves: a seat-mate still being served, one finishing the same turn (Service guests leave only after every serve of the phase, so both get it) and the rest of a **Crowd**, which is served together, so a Crowd of 2+ always gets it. It doesn't scale with the head count (+1 with one other guest or three). **Per serve:** a once-per-serve bonus (`once_per_serve`, the serve's first hit only), so a multi-hit course gets 1, not 1 per piece; each Hotpot-style round is a new serve that checks again; copies stack (+1 each). Bewitched's "fulfill nothing" zeroes it too; Warm, Refreshed and Spooked treat it as part of the amount. Fits **Joy stalls** (`need_types` `joy`). On a stall with 1 seat it does nothing unless the stall gets more (a Merge to a Tier with 2+ seats, a Grand on another of its cards).
- **Pop-up:** placing this card on an empty slot uses none of the turn's plays; Merging it onto its stall uses one, like any Merge (the text says "place", and a Merge is not a placement). So: a Pop-up can be placed after the turn's play is spent, a card can still be played with the play after a Pop-up, several Pop-ups go down in one turn, bonus plays are unchanged, and once the play is spent a Pop-up's Merge is not a legal target. A free placement is still a card played (`card_played`, on_play skills). On the stall it does nothing: a later Merge onto a Pop-up stall uses the play as usual.
- **Flagship:** placing this card on an empty slot builds the stall straight at Tier 2: that Tier's skills (with its parameters: Sushi's 4 pieces, Moon Terrace's Moonlit 2), stats and starting Stock (the enhanced max: Pickles T2 with a Wholesale is 4). It is a placement, not a Merge: `stall_placed` only (on_place, the Midnight catch-up, auras, slot statuses), no `stall_upgraded`, no on_upgrade skill. Nothing past the top Tier (two copies on a 3-Tier stall: Tier 3; more: still Tier 3). **Merges are unchanged:** a Merge is always 1 Tier, whichever card it is, so a Flagship card Merged onto a Tier 1 stall takes it to Tier 2 (not 3), and its enhancement carries over and stacks on the stall like any other, doing nothing more (it never re-triggers). A Flagship stall reaches the top Tier with one Merge. Roof Raising is unchanged. Fits stalls with at least 2 Tiers (`min_tiers` 2): every stall today.

## Design rules (decided 2027-01-02)

1. **Pure upside.** An enhancement only helps the stall it is on. The written exceptions are the Rares Premium (+1 Fee) and Lively (−1 Fulfillment), which are trade-offs by design. A printed Fulfillment change is `add_final`, so it always applies (see Premium above). A downside that comes from the street, not the card (a Free stall shuts out the Noble), is a learnable trap and is allowed.
2. **The adjective test.** The name is one word that sounds like a real shop sign before a stall's name: "Bargain Oden", "Express Footbath", "Grand Teahouse", "Wholesale Pickles", "Cozy Sumo Ring". Don't assume Stocked means Food or Service means Joy: the name must fit every stall it can go on (Paper Offerings serves any need, Hotpot is a Food Service stall).
3. **Balanced across stall types and needs.** Every effect, and every downside, must work on every stall type and need it fits. An effect that only makes sense for one type is an **explicit restriction** in data (`applicable_to.operation_models`, `need_types`), never a silent no-op: Express and Grand are Service only, Wholesale Stocked only, and Grand also leaves out Crowds; Fragrant is Food only, Family Joy only. A stat it needs is a `min_stats` floor (Bargain needs a Fee). Across the set, Stocked and Service each have a type-specific Common (Wholesale; Express and Grand) and the rest fit both; Food and Joy each have a need-specific Rare (Fragrant; Family).
4. **Rarity roles.** Commons are simple boosts anyone can use. Rares are trade-offs or new serving behaviour. Epics bend a core rule (the play limit, the starting Tier): they are card rules (`card_modifiers`), read when the card is played.
5. **One per application; Merges stack.** Applying an enhancement gives a card 1. Merging two cards into a stall keeps both cards' enhancements (copies stack: two Bargains are −2 Fee). See [Limits](#limits).
6. **A relic can raise the limit.** The card limit is a constant plus a stat hook, so a future relic can let a card hold more without engine changes.
7. **Bao absorbs.** The Hustler's [backlog](content-backlog.md#confirmed-for-later) rulebreaker Bao Shop will absorb enhancements (eat them to scale). Nothing is built for it; when it is, it reads `StallInstance.enhancements`.

## Limits

- **Per card: 1** (`CardInstance.DEFAULT_ENHANCEMENT_LIMIT`). This was the limit before the 2027-01-02 set and stays: the shop sells one enhancement at a time, and a card with one is left out of the picker (`ShopSystem.get_eligible_cards`) and refused by `CardInstance.apply_enhancement`. `CardInstance.get_enhancement_limit()` is the only gate: the constant plus the card's `"enhancement_limit"` stat (its `ModifierStack`). A relic that lets cards hold more adds a `StatModifier` for that stat; nothing else changes.
- **Per stall: no cap.** A stall holds one set per card merged into it, so today at most 3 (one per Tier, three cards). A future uncapped-Tier stall (Pagoda) would hold more; the hover and card UI already cope (see [UI](#ui)).
- A Merge never checks fit: the played card is the same stall, so its enhancements already fit.

## Fitting a stall (`applicable_to`)

```json
"applicable_to": {
  "operation_models": ["service"],
  "min_stats": { "cost_to_guest": 1 }
}
```

- `operation_models`: `product` (Stocked), `service`, `bulk_service` (Crowd). Empty or missing = every stall. The shop tile prints it in glossary terms: "(Stocked Stalls only)", "(Service Stalls only)" (Crowds included, a Crowd is a Service Stall), "(Service Stalls only, not Crowds)" (`shop_enhancement_tile.gd`, `applies_text`).
- `need_types`: the stall's **printed** need type, `food`, `joy` or `any` (an Any stall, Paper Offerings). Empty or missing = every need. A need a stall shifts to at runtime (Silk Market's Midnight shift) doesn't count: the enhancement stays on the card for every Night. The shop tile leads with it: "(Food stalls only)", "(Joy Service Stalls only)".
- `min_stats`: the stall's **printed** stat must be at least this at **every** tier (the enhancement carries through Merges). Keys: `fulfillment`, `cost_to_guest`, `capacity`, `service_duration`, `restock_amount`, `restock_duration`. It checks one copy: copies stacked by Merges can still push a stat past the floor (two Livelies on a Fulfillment-2 stall).
- `min_tiers`: the stall must have at least this many Tiers (Flagship: 2, so there is a Tier to place it at; a mod's 1-Tier stall is left out).
- `EnhancementDefinition.can_apply_to(stall_def)` is the one rule for the shop picker, the 5% pre-enhanced shop stalls and `CardInstance.apply_enhancement`.

### Grand and Crowds

A Crowd (Sumo Ring, `bulk_service`) starts its serve only when every seat is full (`TurnSystem._handle_bulk_service_entry`: `current_occupants.size() == get_capacity()`), and its waiting guests time out and leave after `BULK_WAIT_DURATION` turns. A seat more means one more guest to wait for, so on a Crowd `+1 seat` slows it and loses guests. Grand is therefore `"operation_models": ["service"]`. Express keeps Crowds: a shorter serve only helps.

## Stats and floors

Every stall stat getter reads the stat through the stall's `ModifierStack` and floors it (`StallInstance`): Fulfillment, Fee, capacity, Stock and Restock time at 0; the service duration at `MIN_SERVICE_DURATION` (1 turn) once modifiers apply (a printed 0, on a Stocked tier, stays 0). Modifiers apply ADD → MULTIPLY → SET → ADD_FINAL, so a SET (Mooncakes "becomes Free" at Midnight) overrides an enhancement's ADD.

### Stock order (Wholesale)

The max Stock is `get_restock_amount()`, enhancements included. So that every path fills to it:
- **Placing:** `StallInstance.new(def, enhancements)` applies the card's enhancements before it fills the starting Stock.
- **Merging:** `BoardSystem._merge_stall` adds the played card's enhancements, then upgrades: the upgrade's refill and every `stall_upgraded` listener see the merged stall.
- **Restocks** (auto, Delivery, Gourd's second Restock, Akashita) and **Roof Raising** read the same getter.

A stall that gains an enhancement any other way (none today) keeps its current Stock until its next Restock.

## Card rules (`card_modifiers`)

`stat_modifiers` change the stall; `card_modifiers` change **the card**: the rules of playing it. Same entry shape (`stat`, `operation`, `value`), read through `CardInstance.get_card_stat(stat, base)`: the card's own `ModifierStack` (where a relic would add a `StatModifier`, like `enhancement_limit`) plus its enhancements' `card_modifiers`, in the usual order (ADD → MULTIPLY → SET → ADD_FINAL), recomputed from `card.enhancements` every time (that list stays the one record). They act when the card is played; on the stall afterwards (a Merge stacks the enhancement) they do nothing.

| Stat | Base | Read by | Used by |
|---|---|---|---|
| `place_play_cost` | 1 | `CardInstance.get_play_cost("place")`: plays of the turn placing the card on an empty slot uses (a relic's placement too), never below 0 | Pop-up: `set` 0 |
| `merge_play_cost` | 1 | `get_play_cost("merge")`: a stall card Merged onto its stall | none yet |
| `place_tier` | 1 | `CardInstance.get_placement_tier()`: the Tier its stall is built at, clamped to the stall's Tiers | Flagship: `add` 1 |

**The play hook.** Every play has a kind (`GameSession.get_play_kind`: `place`, `merge`, `cast` for a spell, `attach` for an Imp; `CardInstance.get_play_kinds` lists a card's) and a cost (`GameSession.get_play_cost(card, target)` = the card's `"<kind>_play_cost"` stat). `DeckSystem` counts `plays_used_this_turn` against `max_plays_per_turn` (bonus plays raise it) and `play_card(card, cost)` adds the cost. It is the one rule every play path reads, so none can disagree:
- `GameSession.can_play_card(card)`: the card's cheapest kind of play fits the plays left (`CardInstance.get_cheapest_play_cost`).
- `GameSession.is_valid_target(card, target)`: the board allows it **and** that play's cost fits the plays left. `get_targets`, `has_any_target` and `get_legal_actions` go through it, so once the play is spent a Pop-up's empty slots stay targets and its Merges drop out.
- `GameSession.play_card` reads the cost before the play changes the board (a placed stall would make the same target a Merge) and passes it to `DeckSystem.play_card`.
- **UI:** the hand keeps a card lit while it has an affordable target (a Pop-up stays lit after the play is spent) and placement mode highlights only those targets; the End gong glows "done" only once `GameSession.has_playable_card()` is false (the legal-action rule), so a Pop-up that can still be placed keeps it calm after the play is spent; its pips read `DeckSystem.get_plays_left()`, which a free placement doesn't lower (see [art-direction.md](art-direction.md), "End gong"). The hand relights once a played card has resolved (`GameSession.card_resolved`).
- **Bots:** `get_legal_actions` lists free placements once the play is spent; the greedy bot adds `FREE_PLAY_BONUS` to a play that uses none, so it places the Pop-up first and keeps its play (`tools/sim/bot_policy.gd`).

A future "costs no play" rule for a kind of play (a relic: "Merges don't use your play") is a `StatModifier` on that stat; a rule that reads the board (the first spell each turn) would join `GameSession.get_play_cost`.

**Placement Tier.** `BoardSystem.place_stall` builds the stall with `StallInstance.new(def, card.enhancements, card.get_placement_tier())`: it starts at that Tier (skills from that Tier's data with their parameters, enhancements applied, then the Stock filled to the enhanced max), never through `upgrade()`, and only `stall_placed` is emitted. `_merge_stall` never reads it: a Merge is 1 Tier. The card shows the Tier it builds (`CardInstance.get_placement_tier_data`: `HanafudaCardAdapter` stats and text, `CardDisplay`, the tier preview opened from the hand or the shop).

## Writing an enhancement

```json
{
  "id": "wholesale",
  "display_name_key": "ENHANCEMENT_WHOLESALE_NAME",
  "description": "+1 Stock.",
  "rarity": "common",
  "shopable": true,
  "hero_id": "",
  "applicable_to": { "operation_models": ["product"] },
  "stat_modifiers": [
    { "stat": "restock_amount", "operation": "add", "value": 1 }
  ],
  "added_skills": []
}
```

- **Id and name:** the id is the snake_case of the display name; add `ENHANCEMENT_<ID>_NAME` to `locales/en.csv`.
- **Text:** `description` is the card text and replaces its skills' text ([skill-descriptions.md](skill-descriptions.md), rule 7 of the conventions). Follow the wording rules: deltas as `+1 Stock.` / `-1 Fee.` (never "more" or "extra"), only the labels `Serve:` and `Encounter:`, "this" for the stall, no hidden rules. Which stalls it fits is printed by the shop tile, so the text doesn't repeat it. A `{param}` token is filled from its added skills' parameters (`EnhancementDefinition.get_description` through `SkillDefinition.fill_parameters`), area ranges at their live reach: an enhancement with an area skill writes `within {range} {range|tile|tiles}` (Lively), so Conch shows. `validate_data.py` rejects a token no added skill has; `test_conch.gd` checks the area ones.
- **Stats:** `stat_modifiers` entries (`stat`, `operation`: add / multiply / set / add_final, `value`) on the stall stats above. **Card rules:** `card_modifiers` entries, same shape, on the card stats in [Card rules](#card-rules-card_modifiers) (the schema lists them).
- **Skills:** `added_skills` are skill ids (`data/skills/`), owned by the stall. A stall-side skill with a `Serve:` text is an `on_serve` skill (Cozy: `cozy_apply_warm`). A Merge keeps them (`StallInstance.upgrade` keeps skills its enhancements granted). **Firing order is data, not card order:** the skills of one trigger fire by `trigger_order` (skill JSON, 0 by default), then registration order (TriggerSystem header). Registration order alone depends on which card was placed or Merged first (enhancement skills register after the stall's Tier skills, in card order; a skill only a higher Tier has registers at that Merge), so any two skills whose order matters say it in data. The rule today: a stall's `Serve:` skill that applies a status to the served guest is late (`"trigger_order": 1`, `SkillDefinition.LATE_TRIGGER_ORDER`): Cozy's Warm, Teahouse's Refreshed, Roasted Chestnuts' Snacking, Spicy Skewers' Numb, Ghost Stories' Spooked, Paper Boats' Wet, Spirit Medium's Trance. So the status lands after everything else the serve does (Fusion's fulfillment never spends a Cozy Warm from the same serve, nor is it doubled by the Teahouse's Refreshed). `test_rare_enhancements.gd` pins the rule on the data.
- **The served need:** a `Serve:` trigger knows which need the serve fulfilled (`EventBus.guest_served(guest, stall, need_type)`, the context's `need_type`), so a skill can name it with `"need_type": "context"` (Lively) or leave it out with `"exclude_need_type": "context"` (Fusion, with `"need_type": "random"`).
- **New statuses** it applies follow [status-effect-system.md](status-effect-system.md) (Warm: a buff charge with a granted skill that spends it) and get `STATUS_<ID>_NAME` / `_DESC` rows.
- **Rarity** sets the shop Price (3 / 4 / 6 / 8 Jade) and the roll weight; **`hero_id`** `""` for neutral, or a hero's id for a hero pool.
- Update the [content catalog](content-catalog.md#enhancements-12) row (Fits, Shines / Trap, Status) and its changelog.

## UI

- **Card:** one lantern-tag charm per enhancement (`HanafudaCardAdapter`, drawn by `hanafuda_card.gd`, at most 5). No enhancement has its own emblem yet, so charms alternate the two designed emblems (Fresh, Exotic) in hook order, like the 3D eave lanterns. The stat row shows the enhanced numbers (`CardInstance.get_enhanced_stat_preview`) at the Tier the card is placed at (Flagship: Tier 2's numbers and text).
- **Hover rows:** `HanafudaCardAdapter.enhancement_rows` gives one row per enhancement, copies folded ("Wholesale ×2"), then a row for each status their text names (Cozy → Warm). The card hover, the shop hover and the street's stall hover (`Street3DView._info_rows`, every enhancement a Merge stacked) use it.
- **3D street:** the stall shows 0–2 eave lanterns (`src/street3d/street_stall.gd`, clamped to 2). A Merged T3 can hold 3; the hover lists them all. The festival-string design for more than 2 is proposed in [art-direction.md](art-direction.md) and not built.

## Bots and sims

The greedy bot (`tools/sim/bot_policy.gd`) buys cards first and an enhancement only with Jade left over, applied to the first card it fits; `random_legal` buys them at random. Enhancement balance therefore shows only weakly in the greedy soak numbers. In play, the greedy bot takes a play that uses none of the turn's plays (a Pop-up placed new) before any that uses one (`FREE_PLAY_BONUS`); it never reasons about Flagship (a Flagship card scores like any stall).

## Testing

`test/integration/test_enhancements.gd` (the set, fit rules, the card limit hook, placement and Merge stacking, the Stock order on every path, Express's floor, Grand's seat, Warm), `test/integration/test_rare_enhancements.gd` (Premium's stats and `add_final`, Lively's pick and reach, Fusion's seeded pick, the Serve: order, full Nights on Stocked and Service stalls), `test/integration/test_epic_enhancements.gd` (Pop-up's play cost on every play path, the greedy bot's free play, Flagship's placement Tier: skills, stats, Stock, events, Merges, the top Tier, the card's shown Tier; full Nights), `test/integration/test_fragrant_family.gd` (Fragrant's shared reach: no Imp needed, not Conch, copies and a Barker add up, Merges, the hover row; Family's company rule: alone, a seat-mate, no scaling, each serve read afresh, once per serve, copies, two guests finishing together, Crowds, the `other_guests_in_stall` condition, a full Night), `test/integration/test_trigger_order.gd` (`trigger_order`), `test/integration/test_shop_enhancements.gd` (shop offers, the picker's eligibility, the tile's applies line), `test/integration/test_hanafuda_card_adapter.gd` (charms and folded hover rows). Shared helpers: `test/helpers/enhancement_test_base.gd`.

## Checklist

- [ ] Passes the adjective test and fits every stall type and need it can go on
- [ ] Pure upside (or a Rare trade-off by design); its rarity matches the rarity roles
- [ ] `applicable_to` says every restriction (`operation_models`, `need_types`); `min_stats` / `min_tiers` floors so it always does something
- [ ] A rule about playing the card is a `card_modifiers` stat read through `CardInstance.get_card_stat`, never a check of the enhancement's id
- [ ] Card text follows skill-descriptions.md; locale name row added
- [ ] Stacking (Merges, two copies) checked, with no loop; skills whose firing order matters set `trigger_order`
- [ ] Tests for its effect, its fit rules and a Merge
- [ ] content-catalog.md row and changelog updated (and its row removed from content-backlog.md if it came from there); `bash tools/verify.sh` passes

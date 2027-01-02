# Guide: Creating Enhancements

## Overview

An **enhancement** is a lasting upgrade to one stall card, bought in the Hub. It comes back with the card every Night: the stall built from the card gets the enhancement's stat changes and skills. A card gets 1 per application; a Merge keeps the enhancements of both cards, so a Merged stall holds every card's set.

The current set is the **2027-01-02 set** (approved 2027-01-02): ten neutral enhancements. Pass 1 built the five Commons; the Rares and Epics are designed, not built. The full table (text, fit rules, puzzles, status) is in [content-catalog.md](content-catalog.md#enhancements-5-built-10-designed). This guide holds the rules every enhancement follows and how to add one.

**Data flow:** `data/enhancements/<id>.json` → `EnhancementDefinition` (`src/definitions/enhancement_definition.gd`) → applied to a `CardInstance` in the shop (`CardInstance.apply_enhancement`) → when the card is played, `BoardSystem.place_stall` builds the `StallInstance` with the card's enhancements, or `BoardSystem._merge_stall` adds them to the stall it Merges into → `StallInstance.add_enhancements` injects each `stat_modifiers` entry into the stall's `ModifierStack` (source = the enhancement) and creates a `SkillInstance` per `added_skills` id (owned by the stall, registered with `TriggerSystem`).

No core code names an enhancement: which stalls it fits, what it changes and what it does are all data.

## The set (2027-01-02)

| Rarity | Enhancement | Card text | Fits | Status |
|---|---|---|---|---|
| Common | Bargain | `-1 Fee.` | Stalls with a Fee at every tier | Built |
| Common | Express | `Serves 1 turn faster.` | Service Stalls (Crowds too) | Built |
| Common | Grand | `+1 seat.` | Service Stalls, not Crowds | Built |
| Common | Wholesale | `+1 Stock.` | Stocked Stalls | Built |
| Common | Cozy | `Serve: Apply 1 Warm.` | Any stall | Built |
| Rare | Premium | `+2 Fulfillment, +1 Fee.` (draft) | Any stall (draft) | Not built |
| Rare | Lively | `-1 Fulfillment. Serve: Fulfill 1 of that need for another guest within 1 tile.` (draft) | Any stall with Fulfillment to spare (draft) | Not built |
| Rare | Fusion | `Serve: If the guest has another need, fulfill 1 of it.` (draft) | Any stall (draft) | Not built |
| Epic | Pop-up | `You can place this without using your play.` (draft) | Any stall (draft) | Not built |
| Epic | Flagship | `Placed 1 Tier higher.` (draft) | Stalls with more than one Tier (draft) | Not built |

Rules the short texts leave to the engine:
- **Bargain:** the Fee never goes below 0 (Free). A Fee-1 stall becomes Free, and the Noble never enters Free stalls.
- **Express:** a serve never takes fewer than 1 turn (`StallInstance.MIN_SERVICE_DURATION`), however many copies; a guest that slows service (the Elder, ×2) multiplies the floored duration. On a Crowd it shortens the serve once the Crowd is full.
- **Grand:** left out of Crowds because of the Crowd rule (see [Grand and Crowds](#grand-and-crowds)).
- **Wholesale:** the max Stock is +1 on every path (see [Stock order](#stock-order-wholesale)).
- **Cozy / Warm:** Warm is a buff charge (max 10): "Whenever this has a need fulfilled, add 1 to the amount. Spends 1 stack each time." It is applied after the serve, so it lands on the guest's next fulfillment. Not spent on a 0 amount or a need already met; added after Refreshed's doubling; Numb and Warm cancel, both spent ([status-effect-system.md](status-effect-system.md#trigger-consumed-charges-stack_type-trigger)).
- **Premium (draft):** +2 Fulfillment, +1 Fee. Lively (draft): −1 Fulfillment; Serve: one other guest within 1 tile gets 1 of the served need. Fusion (draft): 1 of the guest's other unmet needs, picked at random if more than one; nothing if none. Pop-up (draft): placing this card as a new stall doesn't use the turn's play; a Merge still does. Flagship (draft): this card is placed 1 Tier higher; nothing at the top Tier; a Merge is unchanged.

## Design rules (decided 2027-01-02)

1. **Pure upside.** An enhancement only helps the stall it is on. The written exceptions are the Rares Premium (+1 Fee) and Lively (−1 Fulfillment), which are trade-offs by design. A downside that comes from the street, not the card (a Free stall shuts out the Noble), is a learnable trap and is allowed.
2. **The adjective test.** The name is one word that sounds like a real shop sign before a stall's name: "Bargain Oden", "Express Footbath", "Grand Teahouse", "Wholesale Pickles", "Cozy Sumo Ring". Don't assume Stocked means Food or Service means Joy: the name must fit every stall it can go on (Paper Offerings serves any need, Hotpot is a Food Service stall).
3. **Balanced across stall types and needs.** Every effect, and every downside, must work on every stall type and need it fits. An effect that only makes sense for one type is an **explicit restriction** in data (`applicable_to.operation_models`), never a silent no-op: Express and Grand are Service only, Wholesale Stocked only, and Grand also leaves out Crowds. A stat it needs is a `min_stats` floor (Bargain needs a Fee). Across the set, Stocked and Service each have a type-specific Common (Wholesale; Express and Grand) and the rest fit both.
4. **Rarity roles.** Commons are simple boosts anyone can use. Rares are trade-offs or new serving behaviour. Epics bend a core rule (the play limit, the starting Tier).
5. **One per application; Merges stack.** Applying an enhancement gives a card 1. Merging two cards into a stall keeps both cards' enhancements (copies stack: two Bargains are −2 Fee). See [Limits](#limits).
6. **A relic can raise the limit.** The card limit is a constant plus a stat hook, so a future relic can let a card hold more without engine changes.
7. **Bao absorbs.** The Hustler's backlog rulebreaker Bao Shop will absorb enhancements (eat them to scale). Nothing is built for it; when it is, it reads `StallInstance.enhancements`.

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
- `min_stats`: the stall's **printed** stat must be at least this at **every** tier (the enhancement carries through Merges). Keys: `fulfillment`, `cost_to_guest`, `capacity`, `service_duration`, `restock_amount`, `restock_duration`.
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
- **Text:** `description` is the card text and replaces its skills' text ([skill-descriptions.md](skill-descriptions.md), rule 7 of the conventions). Follow the wording rules: deltas as `+1 Stock.` / `-1 Fee.` (never "more" or "extra"), only the labels `Serve:` and `Encounter:`, "this" for the stall, no hidden rules. Which stalls it fits is printed by the shop tile, so the text doesn't repeat it.
- **Stats:** `stat_modifiers` entries (`stat`, `operation`: add / multiply / set / add_final, `value`) on the stall stats above.
- **Skills:** `added_skills` are skill ids (`data/skills/`), owned by the stall. A stall-side skill with a `Serve:` text is an `on_serve` skill (Cozy: `cozy_apply_warm`). Enhancement skills register after the stall's own Tier skills, so they fire after its own skills on the same trigger (a skill only a higher Tier has registers at that Merge, after them). A Merge keeps them (`StallInstance.upgrade` keeps skills its enhancements granted).
- **New statuses** it applies follow [status-effect-system.md](status-effect-system.md) (Warm: a buff charge with a granted skill that spends it) and get `STATUS_<ID>_NAME` / `_DESC` rows.
- **Rarity** sets the shop Price (3 / 4 / 6 / 8 Jade) and the roll weight; **`hero_id`** `""` for neutral, or a hero's id for a hero pool.
- Update the [content catalog](content-catalog.md#enhancements-5-built-10-designed) row (Fits, Shines / Trap, Status) and its changelog.

## UI

- **Card:** one lantern-tag charm per enhancement (`HanafudaCardAdapter`, drawn by `hanafuda_card.gd`, at most 5). No enhancement has its own emblem yet, so charms alternate the two designed emblems (Fresh, Exotic) in hook order, like the 3D eave lanterns. The stat row shows the enhanced numbers (`CardInstance.get_enhanced_stat_preview`).
- **Hover rows:** `HanafudaCardAdapter.enhancement_rows` gives one row per enhancement, copies folded ("Wholesale ×2"), then a row for each status their text names (Cozy → Warm). The card hover, the shop hover and the street's stall hover (`Street3DView._info_rows`, every enhancement a Merge stacked) use it.
- **3D street:** the stall shows 0–2 eave lanterns (`src/street3d/street_stall.gd`, clamped to 2). A Merged T3 can hold 3; the hover lists them all. The festival-string design for more than 2 is proposed in [art-direction.md](art-direction.md) and not built.

## Bots and sims

The greedy bot (`tools/sim/bot_policy.gd`) buys cards first and an enhancement only with Jade left over, applied to the first card it fits; `random_legal` buys them at random. Enhancement balance therefore shows only weakly in the greedy soak numbers.

## Testing

`test/integration/test_enhancements.gd` (the set, fit rules, the card limit hook, placement and Merge stacking, the Stock order on every path, Express's floor, Grand's seat, Warm), `test/integration/test_shop_enhancements.gd` (shop offers, the picker's eligibility, the tile's applies line), `test/integration/test_hanafuda_card_adapter.gd` (charms and folded hover rows). Shared helpers: `test/helpers/enhancement_test_base.gd`.

## Checklist

- [ ] Passes the adjective test and fits every stall type and need it can go on
- [ ] Pure upside (or a Rare trade-off by design); its rarity matches the rarity roles
- [ ] `applicable_to` says every restriction; `min_stats` floors so it always does something
- [ ] Card text follows skill-descriptions.md; locale name row added
- [ ] Stacking (Merges, two copies) checked, with no loop
- [ ] Tests for its effect, its fit rules and a Merge
- [ ] content-catalog.md row and changelog updated; `bash tools/verify.sh` passes

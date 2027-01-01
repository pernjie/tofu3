# Skill Description Guide

Skill descriptions are functional, not flavorful. Players should be able to read a card and understand exactly what it does.

## Format

```
[Trigger]: [Effect]. [Condition if any].
```

For passive modifier skills (typically granted by status effects), skip the trigger label:

```
[Effect].
```

## Trigger Labels

| Code | Label |
|------|-------|
| `on_serve` | `Serve:` (on a stall); `Served:` on the guest being served (Playful Child) |
| `on_restock` | `Restock:` |
| `on_midnight` | `Midnight:` |
| `on_spawn` | `Arrive:` |
| `on_ascend` | `Ascend:` |
| `on_descended` | `Drifted back:` |
| `on_encounter` | `Encounter:` |
| `on_enter_stall` | `Enter:` |
| `on_pass_stall` | `Passes a [kind of] stall:` (Hungry Traveler: `Passes a Restocking Food stall:`) |
| `on_turn_start` | `Each turn:` |
| `on_place` / `on_play` | `Play:` |
| `on_level_start` | `Night start:` |
| `on_upgrade` | `Upgrade:` |
| `on_banish` | `Banish:` |
| `on_need_fulfilled` | `Need fulfilled:` |
| `on_bulk_serve` | `After Crowd serve:` |
| `on_cast` | `Cast:` |
| `aura` | `Aura ({range}):` |
| `on_turn_end` + `every_n_turns` | `Every {period} turns:` |
| `passive` | *(no prefix: a plain always-on line, e.g. `Areas and auras reach {range_bonus} {range_bonus\|tile\|tiles} further.`)* |

Pre-event triggers (`on_pre_serve`, `on_pre_move`, `on_pre_fulfill`, `on_pre_enter_stall`, `on_pre_status`, `on_pre_banish`, `on_pre_encounter`, `on_pre_fee_check`) are passive modifiers — they describe what the effect does without a trigger prefix, since they're typically granted by a status effect and are always active while that status is present. A stall's own `on_pre_serve` skill that changes the Fulfillment of its serves, or decides what happens after them, reads as `Serve:` (Zen Garden, Mochi, Portraits, Hotpot). One that sets what a serve *is*, its number of hits, reads as a plain line with no prefix, like a stat (Sushi: "Serves 3 pieces of 1 Fulfillment each."; Pern Jie 2026-12-29).

## Conventions

1. **Write a `{param}` placeholder for any value a skill entry can override**: `Apply {stacks} Numb`. Card text fills it from the entry's `parameters` (a stall tier, guest or relic), falling back to the skill's default (`SkillDefinition.format_description`), so Spicy Skewers reads "Apply 4 Numb" and Zen Garden reads +1 / +2 / +3 by tier. Hard-coded numbers drift from data; `tools/validate_data.py` rejects placeholders that name no parameter
   - **Plural tokens:** when the number beside a counted noun changes in shipped data (by tier, or a range a skill entry or range bonus can raise), write `{param|singular|plural}` after it so the noun agrees ([glossary](glossary.md): "1 coin" / "3 coins"): `+{coins} {coins|Coin|Coins}` reads "+1 Coin" at T1 and "+2 Coins" at T2 (Festival Drum); `per {coins_per_bonus} remaining {coins_per_bonus|Coin|Coins}` reads "per 3 remaining Coins" at T1 and "per 1 remaining Coin" at T3 (Portraits). The singular is used only for exactly 1. A value fixed at 1 keeps the plain word: `{coins} extra Coin` (Oden), `+{coins} Coin` (Beckoning Cat). `validate_data.py` checks the token's parameter like any placeholder
2. **Capitalize** status effect and need type names: `Numb`, `Food`, `Joy`
3. **Target is implicit** when obvious (stall serve skill → guest), stated when not: `to nearby stalls`, `Any guest.`
4. **Conditions as suffix**: `Serve: +1 fulfillment. If guest has a debuff.` Who is left out reads the same way: `Beasts only.` (Parade Offering), `Not summons.` (Beckoning Cat)
5. **No flavor** — just mechanics
6. **"Once per X"** for state-limited skills: `Once per Night.`, `Once per turn.` When the limit is "the first event each X", it can lead the line instead: `First Restock each turn: Draw 1 card.` (Vine Basket)
7. **Global skills** (fire on any matching event) clarify scope: `Any guest.`, `Any stall.` When the event happens to someone else, the trigger can name them instead: `Guest Ascends:` (Red Envelope). A passive-sounding sentence can carry the trigger word when it reads better than a label: `Guests Arrive with +{coins} Coin. Not summons.` (Beckoning Cat, `on_spawn`)
8. **Internal bookkeeping skills** (state resets, trackers) — leave description blank. They will be excluded from auto-generated card descriptions.
9. **Areas read "within {range} {range|tile|tiles}"** (`Other guests within 1 tile`, `guests within 1 tile`). "Within N tiles" always means the shared area rule: every board cell within grid radius N (Chebyshev distance) of the source's own cell (a stall's or relic's slot, a guest's tile), across lanes ([CLAUDE.md](../CLAUDE.md), Board System; `AreaOfEffect`). Don't promise "in this lane" or "the walkway in front": on a multi-lane street the area also reaches the lane behind. Auras state their reach in the prefix (`Aura ({range}):`), then may say `nearby stalls`. Every other area names its reach (`guests within {range} ...`), never a bare "nearby", so the live reach shows. **The reach is a `{range}` placeholder, never a literal**: card text adds the live street-wide range bonus (Conch) to every area range parameter (an aura's `range`, each `{param}` an `adjacent_guests` effect reads as its `range`; `SkillDefinition.get_area_range_parameters`), so with Conch placed `within {range} tiles` reads "within 2 tiles" and `Aura ({range})` reads "Aura (2)". A literal `"range": 1` in an effect cannot show that, so give the skill a `range` parameter (`test_conch.gd` checks every area skill). Say "adjacent" or "neighbouring" only for same-lane left/right stalls, which is adjacency, not an area
10. **Periodic skills lead with `Every {period} turns:`** (the `every_n_turns` condition on `on_turn_end`, Fireworks). The count is the Night's own turns (turns N, 2N...), restarting each Night, so the label needs no "each Night" suffix. The countdown is shown on the hover row ("next in 2 turns"), not in card text
11. **Say when an Encounter is spent if it isn't obvious.** An Encounter normally counts only when an effect succeeds; a skill that always spends one (Hanzaki) ends with `Always spends 1 Encounter.`

## Reference: All Skill Descriptions

### Stall Skills

| Skill ID | Description |
|----------|-------------|
| `spicy_skewers_apply_numb` | `Serve: Apply {stacks} Numb.` |
| `teahouse_grant_refreshed` | `Serve: Apply Refreshed.` |
| `spirit_medium_apply_trance` | `Serve: Apply Trance.` |
| `ghost_stories_apply_spooked` | `Serve: Apply 4 Spooked.` |
| `paper_boats_apply_wet` | `Serve: Apply {stacks} Wet.` |
| `footbath_cleanse` | `Serve: Remove all debuffs.` |
| `zen_garden_debuff_bonus` | `Serve: +{bonus} fulfillment. If guest has a debuff.` |
| `pufferfish_banish_on_deplete` | `Serve: Banish guest. If stock is empty.` |
| `mochi_bonus_fulfillment` | `Serve: +1 Fulfillment per after-Midnight restock this run.` |
| `candied_fruit_food_finisher` | `Serve: Fulfill remaining Food. If Food is 50%+ fulfilled.` |
| `oden_coins_instead_of_stock` | `Serve: Guest pays {coins} extra Coin instead of Stock, if able.` |
| `festival_drum_area_coins` | `Serve: Other guests within {range} {range\|tile\|tiles} gain +{coins} {coins\|Coin\|Coins}.` |
| `portraits_coin_scaling` | `Serve: +{bonus} Fulfillment per {coins_per_bonus} remaining {coins_per_bonus\|Coin\|Coins}.` |
| `hotpot_another_round` | `Serve: If the guest still needs Food, can pay the Fee, and this round fed them, they start another round.` |
| `sushi_course` | `Serves {pieces} {pieces\|piece\|pieces} of 1 Fulfillment each.` |
| `midnight_feast` | `Midnight: Double Fulfillment. Becomes Free.` |
| `teahouse_close_on_midnight` | `Midnight: Become Closed.` |
| `silk_market_midnight_shift` | `Midnight: Switch need type to Food.` |
| `average_adjacent_fulfillment` | `Each turn: Set Fulfillment to the average of adjacent stalls.` |
| `parade_deck_fulfillment` | `Each turn: +{per_beast} Fulfillment per beast in the Parade or on the street.` |
| `unagi_escalating_restock` | `Restock: +1 stock per previous restock.` |
| `pickles_summon_kappa` | `Restock: Add a Kappa to the Parade.` |
| `red_bean_spawn_bewitched` | `Restock: The next Arriving guest arrives with 3 Bewitched.` |
| `banish_weakest_after_bulk` | `After Crowd serve: Banish the guest with the lowest remaining need.` |
| `blacksmith_status_immunity` | `Ignores all statuses, good and bad.` |
| `closed_block_service` | `Block service.` |
| `closed_block_entry` | `Block entry.` |
| `smelly_aura` | `Aura ({range}): Apply Smelly to nearby stalls.` |
| `moon_terrace_aura` | `Midnight: Aura ({range}): nearby stalls gain Moonlit (+1/+2/+3 Fulfillment by tier).` |
| `paper_offerings_banish_restock` | `Banish: Restock this stall. Any guest.` |

### Guest Skills

| Skill ID | Description |
|----------|-------------|
| `slow_service` | `Arrive: Double service duration.` |
| `cat_lady_summon` | `Arrive: Summon a Cat.` |
| `lantern_summon` | `Arrive: Summon 2 copies of 1 random Arriving guest type (not a boss or Lantern Bearer), each with 1 Need and 1 Coin. Arriving is unchanged.` |
| `akashita_restock_all` | `Arrive: Restock every Stocked Stall that isn't full.` |
| `pass_restocking_food_need` | `Passes a Restocking Food stall: +{amount} Food need.` |
| `served_new_stall_bonus` | `First guest at a new stall: fulfills {bonus} more.` |
| `served_skip_next_tile` | `Served: Skip the next tile.` |
| `disruptive_entrance` | `Enter: Reset service durations at this stall.` |
| `cat_ascend_aoe_joy` | `Ascend: Fulfill 1 Joy for guests within {range} {range\|tile\|tiles}.` |
| `dancer_ascend_bewitch` | `Ascend: Apply 8 Bewitched to guests within {range} {range\|tile\|tiles}.` |
| `encounter_fulfill_need` | `Encounter: Fulfill 1 of target's need. If target has that need.` |
| `encounter_apply_status` | `Encounter: Apply status to target.` |
| `encounter_consume_debuff` | `Encounter: Remove 1 debuff from target, fulfill 1 random need, then apply 1 Lost. If target has a debuff.` |
| `encounter_banish` | `Encounter: Banish target if it has equal or fewer needs than Encounters left. If not Banished, apply 1 Wet. Always spends 1 Encounter.` |
| `encounter_give_money` | `Encounter: Give 1 Coin to target.` |
| `steal_money` | `Encounter: Steal 1 Coin from target. If target has Coins.` |
| `apply_status_on_interact` | `Encounter: Apply status to target.` |
| `monkey_king_clone` | `Need fulfilled: Clone self. If needs remain.` |
| `perfectionist` | `Need fulfilled: Ascend immediately. If fulfilled exactly 2.` |
| `transform_need_on_fulfill` | `Need fulfilled: Transform one need type into another.` |
| `spider_transform` | `Midnight: Transform Joy needs into Food.` |
| `tengu_shift` | `Need fulfilled: Transform one need type into another. If needs remain.` |
| `high_hopes_extra_penalty` | `Drifted back: -1 Reputation per stack of High Hopes.` |
| `noble_refuses_free` | `Never enters Free stalls.` |
| `taster_fulfillment_one_only` | `Enters only stalls with Fulfillment {fulfillment}.` |
| `samurai_banish_immunity` | `Block banish.` |
| `samurai_status_immunity` | `Ignores all statuses, good and bad.` |
| `lost_reverse_movement` | `25% chance to reverse movement. Spends 1 Lost per movement checked.` |
| `bewitched_block_fulfillment` | `25% chance to block fulfillment. Spends 1 Bewitched per serve checked.` |
| `wet_block_entry` | `Block entry, then spend 1 Wet (kept if something else also blocked it).` |
| `trance_block_entry` | `Block entry.` |
| `trance_double_encounter` | `Double encounter benefits.` |
| `numb_reduce_food` | `Food fulfillment -1, then spend 1 Numb.` |
| `spooked_reduce_joy` | `Joy fulfillment -1, then spend 1 Spooked.` |
| `hopscotch_hop` | _(internal: granted by the hidden Hopscotch status, no description)_ |
| `refreshed_double_fulfillment` | `Double fulfillment.` |
| `restock_on_deplete` | `Serve: Restock stall. If stock is empty.` |

Notes:
- `pass_restocking_food_need`: every pass counts while the guest still needs Food (no once-limit).
- `served_new_stall_bonus`: the stall's first serve since it was built, any guest's; an upgrade (Merge, Roof Raising) doesn't make it new again. `once_per_serve`, so +{bonus} once per visit (a Sushi course's first piece). "fulfills {bonus} more", not "+{bonus} Fulfillment", which reads like an extra portion; the bonus is fixed at 1 in shipped data, so no plural token is needed.
- `served_skip_next_tile`: applies 1 Hopscotch per completed serve. Hopscotch is a hidden status (`"hidden": true`): it has no name, description or badge, and its granted skill `hopscotch_hop` has no card text, so the Child's card line is the only text.

### Relic Skills

| Skill ID | Description |
|----------|-------------|
| `gourd_double_restock` | `Restock: Double restock. Once per Night. Any stall.` |
| `vine_basket_draw` | `First Restock each turn: Draw 1 card. Any stall.` |
| `weavers_shuttle_bonus_action` | `Turn 1: +1 card play.` |
| `vine_basket_reset` | _(internal bookkeeping — no description)_ |
| `parade_scroll_discover` | `Play: Choose a beast from a selection of 3.` |
| `parade_scroll_summon` | `Night start: Add the chosen beast to the Parade.` |
| `midnight_bell_early_midnight` | `Night start: Midnight triggers at 50% through the night.` |
| `parade_offering_boost_interact` | `Arrive: +2 Encounters. Beasts only.` |
| `red_envelope_spread_coins` | `Guest Ascends: Spread their remaining Coins to other guests, {coins_per_step} at a time (poorest first).` |
| `beckoning_cat_arrive_coins` | `Guests Arrive with +{coins} Coin. Not summons.` |
| `fireworks_burst` | `Every {period} turns: guests within {range} {range\|tile\|tiles} gain {joy} Joy.` |
| `conch_area_range` | `Areas and auras reach {range_bonus} {range_bonus\|tile\|tiles} further.` |
| `money_toad_top_up` | `Guests within {range} {range\|tile\|tiles} who are {shortfall} Coin short of a Fee get {coins} Coin.` |

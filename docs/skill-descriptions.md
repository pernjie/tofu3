# Skill Description Guide

Skill descriptions are functional, not flavorful. Players should be able to read a card and understand exactly what it does. The style is short, plain sentences, like a Marvel Snap card: two keyword labels, everything else a sentence (Pern Jie, 2027-01-01).

## Wording rules

### R1. Two labels only: `Serve:` and `Encounter:`

- **`Serve:`** is what a stall card does when it serves a guest (its `on_serve` skills, and the `on_pre_serve` skills that change the Fulfillment of its serves or decide what happens after them: Zen Garden, Dango, Portraits, Oden, Hotpot). It is the most common trigger on the cards.
- **`Encounter:`** is what a Beast does to the guest it Encounters (`on_encounter`). It matches the **Encounters** need.
- A label is used only when the card's own entity does the trigger: a stall serving, a Beast encountering. A guest being served is a sentence (`After this is served, …`: Peddler, Playful Child).
- No other label. `Arrive:`, `Restock:`, `Midnight:`, `Ascend:`, `Each turn:`, `Night start:`, `Aura (N):`, `Need fulfilled:`, `Passes …:`, `Enter:`, `Banish:`, `Play:`, `Drifted back:` and `Turn 1:` are retired.

### R2. Every other trigger is a sentence

- **When** [event], [effect]: the moment something happens. `When this arrives, …`, `When this Restocks, …`, `When any guest is Banished, …`, `When this passes a Restocking Food stall, …`
- **After** [event], [effect]: the effect reads off the finished event. `After this is served, …`, `After this serves its Crowd, …`, `After this has Joy fulfilled, …`
- **At** [time], [effect]: clock moments. `At Midnight, …`, `At the start of each turn, …`, `At the start of each Night, …`, `Every 3 turns, …`
- **If** [state], [effect]: a state condition, alone or after a When / After clause. `Serve: If the guest has a debuff, +1 Fulfillment.`, `When X, if Y, Z.`
  - Conditions **lead**. Never a suffix (`If stock is empty.`, `, if able.`).
- Always-on effects are plain statements with no trigger word: `Other stalls within 1 tile are Smelly.`, `Only enters stalls with exactly 1 Fulfillment.`, `Never enters Free stalls.` A skill that fires once on arrival but acts as a lasting property reads as one too (Elder: `Service stalls take twice as long to serve this.`; Beckoning Cat, Parade Offering: `… arrive with …`).
- A skill that sets what a serve *is* (its number of hits) reads as a plain line, like a stat: `Serves 3 pieces of 1 Fulfillment each.` (Sushi).

### R3. Self-reference

- **this** is the card's own entity: this stall, this guest, this relic.
- **the guest** / **the stall** is the other party of the trigger.
- **it** / **its** refers back after the first mention. A line may open with **its** when the card itself is the only thing it can mean (`At the start of each turn, its Fulfillment becomes …`, Shadow Puppets). Never write "this's".
- Guests are **it**, never "they" ("they" reads as plural next to "guests").
- On an **Imp**, "this" would be the Imp, so its stall is **its stall** (`When a guest can't enter its stall because it's full or out of Stock, …`, the Usher). The same line is the stall's hover row under the Imp's name. An Imp whose status grants a shared stall skill written as the stall (`entry_wait`: "… can't enter this stall …") gives its status its own text (`STATUS_USHER_DESC`), with the skill's `{param}` tokens (`{turns}`), filled from the status's granted-skill entry.
- Retired: `self`, `target` (except a spell's **the target tile** / **the target stall**), `this stall` on a guest card, and the scope suffixes `Any guest.` / `Any stall.` Scope goes into the sentence: `When any guest …`, `The first time a stall Restocks …`.

### R4. Stat deltas

- Sign, number, then the stat noun: `+1 Fulfillment`, `-1 Fee`, `+1 Stock`, `+1 Coin`, `+2 Encounters`, `+1 Food need`. Never "more" or "extra".
- A bare delta applies to **this**. On any other card, name who gets it: `Give other guests within 1 tile +1 Coin`, `New stalls serve this with +1 Fulfillment`.
- Multiplying: `doubles its Fulfillment`, `double the amount`. Setting: `becomes Free`, `becomes the average of …`.

### R5. Capitalization

- Capitalize mechanic terms in every form: Stock, Restock / Restocks / Restocking, Tier, Merge, Food, Joy, **Fulfillment** (the stat), Reputation, Midnight, Night, Coin(s), Fee, Free, Jade, Encounter(s), Ascend(s), Banish(ed), Drifts back, Beast, Summon(s), the Parade, Crowd, Stocked Stall, Service Stall, Arriving (the queue), and status names (`Numb`, `Bewitched`).
- Everyday nouns and verbs stay lowercase: guest, stall, turn, tile, serve, enter, pass, arrive, fulfill.

### R6. Limits and "first time"

- **Lead with the limit** when it is "the first X each Y": `The first time a stall Restocks each turn, draw 1 card.` (Magic Brush), `The first time a stall Restocks each Night, it Restocks twice.` (Gourd).
- Other limits are a trailing sentence: `Always spends 1 Encounter.` (Hanzaki).
- Exclusions fold into the subject (`Beasts arrive with …`) or a parenthetical (`(not Summons)`, `(not a boss or Lantern Bearer)`).

### R7. Areas

- Every area reads `within {range} {range|tile|tiles}`: `Other stalls within 1 tile are Smelly.`, `fulfill 1 Joy for guests within 1 tile`. Auras are areas too: no `Aura (N):` prefix, an aura is an always-on area sentence (`From Midnight on, other stalls within 1 tile are Moonlit.`).
- "Within N tiles" always means the shared area rule: every board cell within grid radius N (Chebyshev distance) of the source's own cell (a stall's or relic's slot, a guest's tile), across lanes ([CLAUDE.md](../CLAUDE.md), Board System; `AreaOfEffect`). Don't promise "in this lane" or "the walkway in front": on a multi-lane street the area also reaches the lane behind. Never a bare "nearby".
- **The reach is a `{range}` placeholder, never a literal.** Card text adds the live street-wide range bonus (Conch: `All areas reach +1 tile.`) to every area range parameter (an aura's `range`, each `{param}` an `adjacent_guests` effect reads as its `range`; `SkillDefinition.get_area_range_parameters`), so with Conch placed `within {range} tiles` reads "within 2 tiles". A literal `"range": 1` in an effect cannot show that, so give the skill a `range` parameter (`test_conch.gd` checks every area skill).
- **A reach is not an area.** "N tiles away" (the shared `entry_reach` skill: Fragrant) counts tiles along the guest path in the same lane and never takes the area bonus, so it reads `{reach} {reach|tile|tiles} away`, never "within" (the `reach` parameter is not an area range parameter).
- Say "next to" (or "adjacent") only for same-lane left/right stalls, which is adjacency, not an area (Shadow Puppets: `the stalls next to it`).

### R8. Fulfillment is only the stat

- The **noun** Fulfillment means the stall stat: how much of a need one serve fulfills ([glossary](glossary.md)). `+1 Fulfillment`, `exactly 1 Fulfillment`, `doubles its Fulfillment`.
- The act is always the **verb**: `fulfill 1 Joy`, `fulfills nothing`, `has Food fulfilled`, `fulfill 1 less`. Never "+1 fulfillment", "Fulfillment x2" or "block fulfillment" for the act.

## Conventions

1. **Write a `{param}` placeholder for any value a skill entry can override**: `Apply {stacks} Numb`. Card text fills it from the entry's `parameters` (a stall tier, guest or relic), falling back to the skill's default (`SkillDefinition.format_description`), so Spicy Skewers reads "Apply 4 Numb" and Zen Garden reads +1 / +2 / +3 by tier. Hard-coded numbers drift from data; `tools/validate_data.py` rejects placeholders that name no parameter
   - **Plural tokens:** when the number beside a counted noun changes in shipped data (by tier, or a range a skill entry or range bonus can raise), write `{param|singular|plural}` after it so the noun agrees ([glossary](glossary.md): "1 coin" / "3 coins"): `+{coins} {coins|Coin|Coins}` reads "+1 Coin" at T1 and "+2 Coins" at T2 (Festival Drum); `for every {coins_per_bonus} {coins_per_bonus|Coin|Coins}` reads "for every 3 Coins" at T1 and "for every 1 Coin" at T3 (Portraits). The singular is used only for exactly 1. A value fixed at 1 keeps the plain word: `+{coins} Coin` (Oden, Beckoning Cat). `validate_data.py` checks the token's parameter like any placeholder
2. **No flavor**: just mechanics
3. **Internal bookkeeping skills** (state resets, trackers): leave the description blank. They are left out of card text (`magic_brush_reset`, `hopscotch_hop`)
4. **Periodic skills lead with `Every {period} turns,`** (the `every_n_turns` condition on `on_turn_end`, Fireworks). The count is the Night's own turns (turns N, 2N...), restarting each Night, so it needs no "each Night". The countdown is shown on the hover row ("next in 2 turns"), not in card text
5. **Say when an Encounter is spent if it isn't obvious.** An Encounter counts only when one of the Beast's `Encounter:` effects succeeds; a skill that always spends one (Hanzaki) ends with `Always spends 1 Encounter.` A Beast's after-Encounter skill (`on_interact`, Nine-Tailed Fox's Bewitched) runs only after an Encounter that counted, so it reads as part of the same line (`If the guest needs Joy, fulfill 2 Joy, then apply 8 Bewitched.`)
6. **Status texts** (`STATUS_*_DESC` in `locales/en.csv`) are hover rows, written from the status holder's side: `Whenever this has Food fulfilled, fulfill 1 less. Spends 1 stack each time.` The skills a status grants mirror its text (no card shows them). Numbers the status row already explains stay off the card that applies it (Moon Terrace: `… are Moonlit.`; the Moonlit row gives +1 / +2 / +3 by tier)
7. **An entity's own `description` replaces its skills' text** (`BaseDefinition.get_description`; locale rows `GUEST_TENGU_DESC`, `GUEST_MONKEY_KING_DESC`). Use it when the generic skills can't name the real numbers or statuses (Beasts' generic Encounter skills, Dango's two skills, spells, enhancements), and keep it in the same style. The skills' own text must stay truthful for the reference table below

## Reference: All Skill Descriptions

Card text at tier 1 fills the placeholders from the stall tier's, guest's or relic's entry.

### Stall Skills

| Skill ID | Description |
|----------|-------------|
| `average_adjacent_fulfillment` | `At the start of each turn, its Fulfillment becomes the average of the stalls next to it.` |
| `banish_weakest_after_bulk` | `After this serves its Crowd, Banish the guest with the least Joy left.` |
| `blacksmith_status_immunity` | `Ignores all statuses, good and bad.` |
| `candied_fruit_food_finisher` | `Serve: If the guest's Food is at least half fulfilled, fulfill the rest.` |
| `closed_block_entry` | `Guests can't enter this.` |
| `closed_block_service` | `Serves no one.` |
| `cozy_apply_warm` | `Serve: Apply {stacks} Warm.` (granted by the Cozy enhancement) |
| `entry_reach` | `Guests {reach} {reach\|tile\|tiles} away can enter this stall too.` (added by the Fragrant enhancement) |
| `entry_wait` | `When a guest can't enter this stall because it's full or out of Stock, the guest waits there for up to {turns} {turns\|turn\|turns}. It enters if this stall can take it. While waiting, the guest doesn't pass this stall.` (granted by the Usher Imp's status, whose own text says "its stall") |
| `family_fulfill_more` | `Serve: If the guest isn't alone here, fulfill {bonus} more.` (added by the Family enhancement) |
| `festival_drum_area_coins` | `Serve: Give other guests within {range} {range\|tile\|tiles} +{coins} {coins\|Coin\|Coins}.` |
| `footbath_cleanse` | `Serve: Remove all debuffs.` |
| `fusion_fulfill_other_need` | `Serve: Fulfill 1 of the guest's other needs at random.` (granted by the Fusion enhancement) |
| `ghost_stories_apply_spooked` | `Serve: Apply {stacks} Spooked.` |
| `hotpot_another_round` | `Serve: If this fed the guest, it still needs Food and it can pay the Fee, serve it another round.` |
| `lively_fulfill_nearby` | `Serve: Fulfill 1 of the same need for another guest within {range} {range\|tile\|tiles}.` (granted by the Lively enhancement) |
| `midnight_feast` | `At Midnight, this becomes Free and doubles its Fulfillment.` |
| `dango_bonus_fulfillment` | `Serve: +1 Fulfillment for each Dango Restock after Midnight this run.` |
| `dango_permanent_growth` | `When this Restocks after Midnight, every Dango gets +1 Fulfillment for the rest of the run.` |
| `moon_terrace_aura` | `From Midnight on, other stalls within {range} {range\|tile\|tiles} are Moonlit.` |
| `oden_coins_instead_of_stock` | `Serve: If the guest can, it pays +{coins} Coin instead of using Stock.` |
| `paper_boats_apply_wet` | `Serve: Apply {stacks} Wet.` |
| `paper_offerings_banish_restock` | `When any guest is Banished, Restock this.` |
| `parade_deck_fulfillment` | `+{per_beast} Fulfillment for each Beast in the Parade or on the street, counted at the start of each turn.` |
| `pickles_summon_kappa` | `When this Restocks, add a Kappa to the Parade.` |
| `portraits_coin_scaling` | `Serve: +{bonus} Fulfillment for every {coins_per_bonus} {coins_per_bonus\|Coin\|Coins} the guest has left after the Fee.` |
| `pufferfish_banish_on_deplete` | `Serve: If this is out of Stock, Banish the guest.` |
| `red_bean_spawn_bewitched` | `When this Restocks, the next Arriving guest arrives now, with {stacks} Bewitched.` |
| `roasted_chestnuts_apply_snacking` | `Serve: Apply {stacks} Snacking.` |
| `silk_market_midnight_shift` | `At Midnight, this serves Food instead of Joy.` |
| `smelly_aura` | `Other stalls within {range} {range\|tile\|tiles} are Smelly.` |
| `spicy_skewers_apply_numb` | `Serve: Apply {stacks} Numb.` |
| `spirit_medium_apply_trance` | `Serve: Apply Trance.` |
| `sushi_course` | `Serves {pieces} {pieces\|piece\|pieces} of 1 Fulfillment each.` |
| `teahouse_close_on_midnight` | `At Midnight, this becomes Closed.` |
| `teahouse_grant_refreshed` | `Serve: Apply Refreshed.` |
| `unagi_escalating_restock` | `When this Restocks, +1 Stock for each time it Restocked before.` |
| `zen_garden_debuff_bonus` | `Serve: If the guest has a debuff, +{bonus} Fulfillment.` |

### Guest Skills

| Skill ID | Description |
|----------|-------------|
| `akashita_restock_all` | `When this arrives, Restock every Stocked Stall that isn't full.` |
| `apply_status_on_interact` | `After each Encounter, apply a status to the guest.` |
| `bewitched_block_fulfillment` | `Each serve has a 25% chance to fulfill nothing. Spends 1 stack per serve either way.` |
| `cat_ascend_aoe_joy` | `When this Ascends, fulfill 1 Joy for guests within {range} {range\|tile\|tiles}.` |
| `cat_lady_summon` | `When this arrives, Summon a Cat.` |
| `dancer_ascend_bewitch` | `When this Ascends, apply 8 Bewitched to guests within {range} {range\|tile\|tiles}.` |
| `disruptive_entrance` | `When this enters a stall, every other guest there restarts its service time.` |
| `encounter_apply_status` | `Encounter: Apply a status to the guest.` |
| `encounter_banish` | `Encounter: If the guest has as many needs left as this has Encounters left, or fewer, Banish it. Otherwise, apply 1 Wet. Always spends 1 Encounter.` |
| `encounter_consume_debuff` | `Encounter: If the guest has a debuff, remove 1 debuff, fulfill {amount} of a random need, then apply 1 Lost.` |
| `encounter_fulfill_need` | `Encounter: If the guest has the need, fulfill {amount} of it.` |
| `encounter_give_money` | `Encounter: Give the guest {amount} {amount\|Coin\|Coins}.` |
| `high_hopes_extra_penalty` | `If this Drifts back, -1 Reputation per stack of High Hopes.` |
| `hold` | `Doesn't move.` (granted by the Waiting status an entry wait puts on its guest) |
| `hopscotch_hop` | _(internal: granted by the hidden Hopscotch status, no description)_ |
| `lantern_summon` | `When this arrives, Summon {count} copies of a random guest from Arriving (not a boss or Lantern Bearer), each with 1 need and 1 Coin. Arriving is unchanged.` |
| `lost_reverse_movement` | `25% chance to walk backwards on each move. Spends 1 stack per move, backwards or not.` |
| `monkey_king_clone` | `After this has a need fulfilled, if it still has needs, it clones itself (needs, Coins and statuses).` |
| `noble_refuses_free` | `Never enters Free stalls.` |
| `numb_reduce_food` | `Whenever this has Food fulfilled, fulfill 1 less. Spends 1 stack each time.` |
| `pass_restocking_food_need` | `When this passes a Restocking Food stall, +{amount} Food need.` |
| `perfectionist` | `After this has exactly {required_amount} of a need fulfilled at once, it Ascends.` |
| `refreshed_double_fulfillment` | `Whenever this has a need fulfilled, double the amount.` |
| `restock_on_deplete` | `After this is served, if the stall is out of Stock, Restock it.` |
| `samurai_banish_immunity` | `Can't be Banished.` |
| `samurai_status_immunity` | `Ignores all statuses, good and bad.` |
| `served_new_stall_bonus` | `New stalls serve this with +{bonus} Fulfillment.` |
| `served_skip_next_tile` | `After this is served, it skips the next tile.` |
| `slow_service` | `Service stalls take twice as long to serve this.` |
| `snacking_food_on_joy` | `Whenever this has Joy fulfilled, also fulfill 1 Food per stack.` |
| `spider_transform` | `At Midnight, its remaining Joy becomes Food.` |
| `spooked_reduce_joy` | `Whenever this has Joy fulfilled, fulfill 1 less. Spends 1 stack each time.` |
| `steal_money` | `Encounter: If the guest has Coins, steal {amount} Coin.` |
| `taster_fulfillment_one_only` | `Only enters stalls with exactly {fulfillment} Fulfillment.` |
| `tengu_shift` | `After this has a need fulfilled, its remaining amount of that need becomes another need.` |
| `trance_block_entry` | `Can't enter stalls.` |
| `trance_double_encounter` | `Encounter boons on this are doubled.` |
| `transform_need_on_fulfill` | `After this has a need fulfilled, its remaining amount of one need becomes another need.` |
| `warm_add_fulfillment` | `Whenever this has a need fulfilled, add 1 to the amount. Spends 1 stack each time.` |
| `wet_block_entry` | `Skips the next stall it would enter. Spends 1 stack per stall skipped.` |

### Relic Skills

| Skill ID | Description |
|----------|-------------|
| `beckoning_cat_arrive_coins` | `Guests arrive with +{coins} Coin (not Summons).` |
| `conch_area_range` | `All areas reach +{range_bonus} {range_bonus\|tile\|tiles}.` |
| `fireworks_burst` | `Every {period} turns, fulfill {joy} Joy for guests within {range} {range\|tile\|tiles}.` |
| `gourd_double_restock` | `The first time a stall Restocks each Night, it Restocks twice.` |
| `midnight_bell_early_midnight` | `Midnight strikes once half of the Night's guests have arrived.` |
| `money_toad_top_up` | `If a guest within {range} {range\|tile\|tiles} is {shortfall} Coin short of a Fee, give it {coins} Coin.` |
| `parade_offering_boost_interact` | `Beasts arrive with +{amount} Encounters.` |
| `parade_scroll_discover` | `When you place this, choose 1 of {count} Beasts.` |
| `parade_scroll_summon` | `At the start of each Night, add the chosen Beast to the Parade.` |
| `red_envelope_spread_coins` | `When a guest Ascends, hand out its leftover Coins to other guests, {coins_per_step} at a time, poorest first.` |
| `magic_brush_draw` | `The first time a stall Restocks each turn, draw 1 card.` |
| `magic_brush_reset` | _(internal bookkeeping, no description)_ |
| `weavers_shuttle_bonus_action` | `On turn 1 of each Night, you can play +1 card.` |

### Entity texts that replace their skills' text

| Entity | Text |
|--------|------|
| Akashita | `When this arrives, Restock every Stocked Stall that isn't full. / Encounter: Apply 1 Wet.` |
| Nine-Tailed Fox | `Encounter: If the guest needs Joy, fulfill 2 Joy, then apply 8 Bewitched.` |
| Qilin | `Encounter: Give the guest 3 Coins and 1 High Hopes.` |
| Tanuki | `Encounter: Apply 5 Lost. If the guest needs Food, also fulfill 2 Food.` |
| Tengu (locale) | `After this has Joy fulfilled, its remaining Joy becomes Food. / After this has Food fulfilled, its remaining Food becomes Joy.` |
| Monkey King (locale) | `After this has a need fulfilled, if it still has needs, it clones itself (needs, Coins and statuses).` |
| Dango | `When this Restocks after Midnight, every Dango gets +1 Fulfillment for the rest of the run.` |
| Beast Call (spell) | `Choose 1 of 3 Beasts. Summon it on the target tile.` |
| Blessing (spell) | `Fulfill 1 of a random need for a guest on the target tile.` |
| Delivery (spell) | `Restock the target Stocked Stall.` |
| Roof Raising (spell) | `Upgrade the target stall.` |
| Bargain (enhancement) | `-1 Fee.` |
| Express (enhancement) | `Serves 1 turn faster.` |
| Grand (enhancement) | `+1 seat.` |
| Wholesale (enhancement) | `+1 Stock.` |
| Cozy (enhancement) | `Serve: Apply 1 Warm.` |
| Premium (enhancement) | `+2 Fulfillment. +1 Fee.` |
| Lively (enhancement) | `-1 Fulfillment. Serve: Fulfill 1 of the same need for another guest within {range} {range\|tile\|tiles}.` (filled from `lively_fulfill_nearby`: "within 1 tile", "within 2 tiles" with Conch) |
| Fusion (enhancement) | `Serve: Fulfill 1 of the guest's other needs at random.` |
| Fragrant (enhancement) | `Guests {reach} {reach\|tile\|tiles} away can enter this stall too.` (filled from `entry_reach`: "1 tile"; a reach, so Conch never changes it) |
| Family (enhancement) | `Serve: If the guest isn't alone here, fulfill {bonus} more.` (filled from `family_fulfill_more`: "fulfill 1 more") |
| Usher (Imp, status locale) | `When a guest can't enter its stall because it's full or out of Stock, the guest waits there for up to {turns} {turns\|turn\|turns}. It enters if the stall can take it. While waiting, the guest doesn't pass its stall.` (filled from `entry_wait`: "2 turns") |
| Waiting (status locale) | `Doesn't move. Lasts 1 turn per stack.` (the hold an entry wait puts on its guest) |
| Pop-up (enhancement) | `You can place this without using your play.` ("place" is an empty slot, so a Merge still uses the play: [glossary](glossary.md)) |
| Flagship (enhancement) | `Placed 1 Tier higher.` (a sentence fragment, like `Serves 1 turn faster.`; a Merge is still 1 Tier, and nothing past the top Tier) |

Notes (what the short text leaves to the rules, the hover rows and the code):
- `pass_restocking_food_need`: every pass counts (no once-limit), fed or not: a Traveler whose Food need is met gets +{amount} Food need again. Tiles walked over at speed 2+ are not passed.
- `served_new_stall_bonus`: a "new" stall is one that has served no one since it was built, any guest's unblocked serve uses it up, and an upgrade (Merge, Roof Raising) doesn't make it new again; the stall hover shows it as **New** ("No one served yet."). `once_per_serve`, so +{bonus} once per visit (a Sushi course's first piece). The stall serves the bonus; the Pilgrim only receives it.
- `served_skip_next_tile`: applies 1 Hopscotch per completed serve. Hopscotch is a hidden status (`"hidden": true`): it has no name, description or badge, and its granted skill `hopscotch_hop` has no card text, so the Child's card line is the only text.
- `disruptive_entrance`: the Drunkard's own timer isn't reset; it just entered and starts its full service time as usual.
- `slow_service`: at a Crowd stall the guests' multipliers are averaged over the Crowd.
- `banish_weakest_after_bulk`: compares the need the stall serves (Sumo Ring: Joy). Ties go to the last guest to arrive.
- `average_adjacent_fulfillment`: the average is rounded down; with no stall next to it (or an average of 0) it keeps its own Fulfillment (0).
- `parade_deck_fulfillment`: recounted each turn, not added up: the bonus is replaced at the start of every turn.
- `unagi_escalating_restock`: the count lives on the stall, so it starts at 0 every Night (stalls don't stay on the street between Nights) and carries through an upgrade.
- `red_bean_spawn_bewitched`: pulls the next Arriving guest onto the street at once; with no one left to arrive it does nothing.
- `gourd_double_restock`: the second Restock is a real Restock, so the stall's own `When this Restocks` skills fire again.
- `midnight_bell_early_midnight`: without it, Midnight strikes once every guest has arrived; with it, once half of the Night's guests (core guests, not Summons or Beasts) have.
- `money_toad_top_up`: only a guest exactly {shortfall} Coin short gets the Coin; the area is measured from the relic.
- `warm_add_fulfillment` (Warm): the buff twin of Numb's text. "add 1 to the amount" mirrors Refreshed's "double the amount" because R4 bans "more" and "extra". Spent only when there is something to add to (an amount above 0 on a need not yet met), and added after Refreshed's doubling.
- `lively_fulfill_nearby` (Lively): "the same need" is the need this serve fulfilled (an Any stall's pick for the visit). "another guest" is one guest who still has that need: the nearest (grid distance from the stall's slot), then the earliest on the route, then the first to arrive; never the served guest or a Beast; a seat-mate counts. At range 1 every guest in reach is 1 tile away, so the route order decides. Nobody with the need in reach: nothing. It is a fulfillment, not a serve, so no Serve: fires from it.
- `fusion_fulfill_other_need` (Fusion): "other needs" are the served guest's unmet needs except the one this serve fulfilled; "at random" is a `GameRng.EFFECTS` pick among them (today's guests have at most one). None: nothing. A guest this stall's own Serve: Banished (Pufferfish) gets nothing.
- `entry_reach` (Fragrant): "N tiles away" is along the guest path from the stall's entry tile, same lane only; a reach, not an area (no Conch). A stall's reaches add up (two Fragrants Merged: 2 tiles).
- `entry_wait` (the Usher): "its stall" is the stall behind the guest's own tile: a guest a reach lets try it from another tile doesn't wait. "because it's full or out of Stock" is the whole condition: a guest that can't pay the Fee or is refused (Wet, Closed, a Noble at a Free stall…) passes as usual, and one that already visited the stall or doesn't need what it serves has no reason to wait. "It enters if the stall can take it": it tries again each waiting turn, before other guests (earliest wait first). "doesn't pass its stall" while waiting, so its final failed try is its one pass. Core rules it leaves out: a waiting turn counts even when an Encounter stops its try; a wait that ran out can't restart until the guest walks; the wait ends without a pass if its stall loses the wait (another Imp) or the guest stops needing it. Several Ushers on one stall add up. See [game-loop.md](game-loop.md), "Waiting at a full stall".
- `hold` (granted by the Waiting status): `Doesn't move.` The status row adds the duration. The order a guest tries its stalls (its own first, then ahead before behind, nearest first) is learned, never printed.
- `family_fulfill_more` (Family): "here" is inside this stall; "isn't alone" is at least one other guest inside as the serve resolves (a seat-mate, one finishing the same turn, the rest of a Crowd). "fulfill 1 more" is the act (R8, like Numb's "fulfill 1 less"), once per serve: a course's first hit only, each Hotpot-style round checks again. It doesn't count heads: +1 with one other guest or three. Unlike `+1 Fulfillment` (Zen Garden, every hit of a course), it is not a stat delta.
- Serve: order: a stall's Serve: that applies a status to the served guest (Cozy, Teahouse, Spicy Skewers, Ghost Stories, Paper Boats, Roasted Chestnuts, Spirit Medium) resolves after its other Serve: lines (`"trigger_order": 1`), so the status pays off after this serve. No text says so: "Serve: Apply …" already reads as being for later.
- Enhancement texts: an enhancement's `{param}` tokens are filled from its added skills' parameters, area ranges live (R7), so Lively writes `within {range} {range|tile|tiles}`. Premium's `+2 Fulfillment. +1 Fee.` is two stat deltas (R4), one sentence each. Express's `Serves 1 turn faster.` reads like Sushi's stat line (R2); its 1-turn floor is a core rule (`StallInstance.MIN_SERVICE_DURATION`), not printed, like every stat's floor at 0. Grand's "seat" is lowercase (an everyday noun, R5). Which stalls an enhancement fits is printed on its shop tile, not in its text.

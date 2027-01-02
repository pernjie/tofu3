# Shop System

The shop appears in the Between-Night Hub (the interlude screen, set at Dawn) between levels. Players spend Jade to buy cards, reroll offerings, or remove cards from their deck.

## Architecture

```
InterludeScreen (Control, the Dawn Hub)
├── creates ShopSystem (RefCounted, ephemeral)
├── MerchantCloth (src/ui/hub/merchant_cloth.gd) holds the ShopPanel (VBoxContainer, UI component)
├── DeckStack (bottom-left deck icon with the live count) opens HubDeckView (src/ui/hub/hub_deck_view.gd), which holds Remove Card
├── top bar: Guests button (opens HubGuestView, the act's boss last) and the gear (pause menu)
└── manages popups (HubDeckView, HubGuestView, EnhancementPopup)
```

- **ShopSystem** (`src/systems/shop_system.gd`) - Pure logic, no UI. Created fresh each interlude visit and garbage collected when the screen closes.
- **ShopPanel** (`src/ui/components/shop_panel.gd`) - Builds the offerings programmatically (no `.tscn`): one `ShopSlot` per offering (a Tall Hanafuda card via `HanafudaCardAdapter`, or an Enhancement tile, with a small `JadePriceSeal` on its top-left corner) and the `ShopRerollButton` (a round arrow token with its own jade seal; the Hub pins it to the cloth's top-right corner with `MerchantCloth.pin_to_corner`).
- **InterludeScreen** (`src/ui/screens/interlude/interlude_screen.gd` + `.tscn`) - Owns the ShopSystem, ShopPanel, the deck stack and the overlay popups (deck view with card removal, guest preview, enhancement target).

## Lifecycle

1. `LevelFlowManager` calls `InterludeScreen.setup(level_id, guests, deck, hero_id)` (guests = `RunProgression.get_guest_preview()`)
2. InterludeScreen creates a new `ShopSystem` and calls `setup(hero_id)`
3. ShopSystem builds the card pool from ContentRegistry and generates 3 random offerings
4. InterludeScreen creates a `ShopPanel` and passes the ShopSystem to it
5. Player interacts (buy, reroll, remove card, view deck/guests)
6. Player strikes the Next Night gong, interlude emits `continue_pressed`, LevelFlowManager loads the next level
7. ShopSystem is garbage collected (RefCounted, no persistent state)

All shop state resets each interlude. Reroll cost escalation, removal usage, and slot state do not carry between visits.

## Card Pool

Built by `ShopSystem._build_pool(hero_id)`:
- Queries ContentRegistry for all stalls, spells, and relics
- Includes cards where `card.hero_id == hero_id` (hero-exclusive) or `card.hero_id == ""` (neutral)
- Pool is fixed for the duration of the visit (rerolls draw from the same pool)
- **Unique relics** (2026-12-30): every roll and reroll offers only cards the run can gain (`ShopSystem._gainable` → `GameManager.RunState.can_gain_card`). Relics are unique (`RelicDefinition.is_unique()`), so a relic the run already owns (its card anywhere in `RunState.deck`, a placed relic's card included, or in `relics_on_board`) is never offered; a relic bought earlier in the same visit drops out at the next reroll. An owned relic's odds go to the other relics of its rarity; if none is left the rarity roll falls back (`WeightedRandom.select_by_rarity`), and with every relic owned the extra slot rolls spells and enhancements only. Stalls and spells are never unique, so their pools are unchanged. Any future offer source (rewards, events) filters through `can_gain_card` the same way

**Enhancements** (the 2027-01-02 set, [guide-creating-enhancements.md](guide-creating-enhancements.md)): `_build_pool` also keeps the hero's enhancements (neutral or its own `hero_id`); the `shopable` ones can fill the extra slot. The extra slot picks spell, relic or enhancement with equal odds, then an item by rarity (`WeightedRandom.select_by_rarity`, weights 60 / 30 / 8 / 2, falling back to lower rarities when a rarity is empty: with five Commons, three Rares, two Epics and no Legendary, a Legendary roll falls back to the Epics, so each Common is 12% of enhancement rolls, each Rare 10% and each Epic 5%). An enhancement costs its rarity's Price (`BaseDefinition.RARITY_PRICES`, 3 Jade for a Common, 4 for a Rare, 6 for an Epic) with no random offset. Buying one opens the deck picker with only the cards it fits (`ShopSystem.get_eligible_cards`: `EnhancementDefinition.can_apply_to` and the card's enhancement limit, 1); the Jade is spent only when a card is picked. A stall offer can come pre-enhanced (see [Pre-enhanced stalls](#pre-enhanced-stalls)).

## Offerings

- 3 stall slots (`NUM_STALL_OFFERINGS`), picked by rarity (`WeightedRandom.select_multiple`) from the gainable stall pool; `_ensure_need_coverage` swaps one in so the set serves both Food and Joy (a `need_type: "any"` stall covers either) when the pool allows. A slot stays empty if the pool is too small
- 1 extra slot: spell, relic or enhancement with equal odds (only types with something to offer), then an item by rarity
- Every stall, spell and relic offer gets a random `CardInstance.price_offset` from `PRICE_OFFSETS`; enhancement offers get none
- Each stall offer can come pre-enhanced (below)

### Pre-enhanced stalls

`ShopSystem._try_pre_enhance` runs on each stall offer as it is rolled (setup and every reroll):
- `PRE_ENHANCED_CHANCE` (5%) to come with one enhancement already on the card
- The enhancement is drawn from the hero's shop pool (`_shopable_enhancements`: `shopable`, neutral or the hero's own, the same pool as the extra slot) among those that fit the stall (`EnhancementDefinition.can_apply_to`), picked by rarity (`WeightedRandom.select_by_rarity` with `RARITY_WEIGHTS`, the same fallback to lower rarities), never uniformly. If nothing fits, the stall stays plain
- The enhancement shows on the card before purchase and stays on it when bought (it uses the card's one enhancement slot, so a bought enhancement can't be added on top)
- It costs `PRE_ENHANCED_SURCHARGE` (1) Jade more; see [Pricing](#pricing)

### Rarity Weights

| Rarity    | Weight |
|-----------|--------|
| common    | 60     |
| rare      | 30     |
| epic      | 8      |
| legendary | 2      |

### Pricing

Base prices are `BaseDefinition.RARITY_PRICES` (cards and enhancements alike):

| Rarity    | Base Price |
|-----------|------------|
| common    | 3          |
| rare      | 4          |
| epic      | 6          |
| legendary | 8          |

An offering's Price is `ShopOffering.get_price()`, the one number the Price seal shows and that affordability (`can_afford_offering`, `begin_enhancement_purchase`), purchase (`purchase_card`, `complete_enhancement_purchase`) and the sim bots read:

- **Card** (stall, spell, relic): `max(base + "price" modifiers + price_offset, 1)` (`CardInstance.get_effective_price`), then `+ PRE_ENHANCED_SURCHARGE` if the card comes pre-enhanced (`ShopOffering.is_pre_enhanced`). The surcharge lands after the floor of 1, so a pre-enhanced stall always costs at least 2
- **Enhancement**: its base Price, no offset, no surcharge

`PRICE_OFFSETS: [-2, -1, -1, 0, 0, 0, 0, 0, 0, 0, 0, 1]` is heavily weighted toward 0. Example: a Common stall (3) with a -1 offset costs 2, or 3 pre-enhanced. The shop keeps no saved state (it is rebuilt each visit), so there is no other copy of the Price to keep in step.

## Actions

### Buy Card

- Cost: the offering's Price (`ShopOffering.get_price()`, see [Pricing](#pricing))
- Calls `GameManager.spend_tokens(price)`
- Card added to `GameManager.current_run.deck` with `location = DECK`
- Slot marked as sold via `_sold_indices`; card stays in `_offerings` for display
- UI greys out the card (`modulate = Color(0.4, 0.4, 0.4, 0.5)`), hides buy button, clears price
- Emits `EventBus.card_purchased(card)`

### Reroll

- Cost: `REROLL_BASE_COST * (REROLL_COST_MULTIPLIER ^ reroll_count)` = 1, 2, 4, 8...
- Replaces all slots (including sold ones) with fresh offerings
- Reroll count resets to 0 each interlude visit
- Hidden when all slots are sold

### Remove Card

- Cost: `REMOVE_CARD_COST = 2` tokens
- Once per interlude visit (`_card_removed` flag)
- The deck view (click the Hub's deck stack) has a **Remove Card · 2 Jade** button (disabled without the Jade); it switches the view to "Remove a Card (2 Jade)" with Cancel
- Player clicks a card; it is erased from `GameManager.current_run.deck` and set to `Location.REMOVED`
- The button then reads **Card Removed** and stays disabled for the visit

## UI Layout

ShopPanel (on the Hub's merchant's cloth) builds this structure programmatically:

```
VBoxContainer (ShopPanel)
├── HBoxContainer (Offerings, centered, 24px separation)
│   ├── ShopSlot 0..2 (stall offerings)
│   │   ├── CardHolder (150x240, full face incl. effect text): HanafudaCard (or EnhancementTile) + SoldStamp (on the art field, clear of the name)
│   │   ├── JadePriceSeal (the Price, top-left corner; grey stone when unaffordable)
│   │   └── StatusLabel ("Choosing…" while an Enhancement waits for its target)
│   ├── spacer (double gap)
│   └── ShopSlot 3 (spell / relic / enhancement, when offered)
└── ShopRerollButton (round arrow token + jade seal with the cost, tooltip "Reroll · N Jade"; pinned to the cloth's corner by the Hub)
```

Click a slot to buy, right-click for the full card / tier preview. Hovering lifts and warms the card and the Hub shows its keyword stack (`HanafudaCardAdapter.tooltip_rows`).

## Sold State Pattern

Card slots remain in place when purchased to preserve the layout:
- A tilted vermilion **Sold** hanko stamp lands on the card's art field (the name stays readable), and the card dims to `SOLD_MODULATE`
- The price seal hides
- `mouse_filter = MOUSE_FILTER_IGNORE` prevents interaction
- Sold state tracked in `ShopSystem._sold_indices` (card stays in `_offerings`)

## Token Flow

All token spending goes through `GameManager.spend_tokens(amount)`:
- Returns false if `tokens < amount` (no partial spend)
- Emits `EventBus.tokens_changed(old, new)` on success
- ShopPanel listens to `tokens_changed` to update all button affordability states

## Signals

| Signal | Source | Purpose |
|--------|--------|---------|
| `EventBus.tokens_changed` | GameManager | ShopPanel updates affordability, InterludeScreen updates the Jade charm and the deck view's Remove Card |
| `EventBus.card_purchased` | ShopSystem | Notification that a card was bought |
| `ShopPanel.offering_hover_changed` | ShopPanel | InterludeScreen shows / hides the hovered offering's keyword stack |
| `ShopPanel.enhancement_buy_requested` | ShopPanel | InterludeScreen opens the enhancement target popup |

## Key Files

| File | Role |
|------|------|
| `src/systems/shop_system.gd` | Shop logic (pool, offerings, purchase, reroll, removal) |
| `src/ui/components/shop_panel.gd` | Shop offerings + Reroll (programmatic, no tscn) |
| `src/ui/components/shop_slot.gd` | One offering: Hanafuda card / Enhancement tile, jade price seal, Sold stamp |
| `src/ui/hub/merchant_cloth.gd` | The procedural cloth the offerings lie on |
| `src/ui/hub/hub_deck_view.gd`, `hub_guest_view.gd`, `hub_popup.gd` | The Hub's deck view (with Remove Card) and guests view (boss last), on a shared popup base |
| `src/ui/components/jade_price_seal.gd`, `shop_reroll_button.gd` | Price seal and Reroll token |
| `src/ui/screens/interlude/interlude_screen.gd` | Interlude controller, popup management |
| `src/ui/screens/interlude/interlude_screen.tscn` | Scene layout (popups defined here) |
| `src/autoload/game_manager.gd` | Token state, persistent run deck |
| `src/autoload/level_flow_manager.gd` | Creates interlude, passes deck/hero_id |

## Constants Reference

```gdscript
NUM_STALL_OFFERINGS = 3
RARITY_WEIGHTS = { "common": 60, "rare": 30, "epic": 8, "legendary": 2 }
REROLL_BASE_COST = 1
REROLL_COST_MULTIPLIER = 2
REMOVE_CARD_COST = 2
PRICE_OFFSETS = [-2, -1, -1, 0, 0, 0, 0, 0, 0, 0, 0, 1]
PRE_ENHANCED_CHANCE = 0.05
PRE_ENHANCED_SURCHARGE = 1
```

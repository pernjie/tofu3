# Tofu game design doc

Dec 19, 2026 · @Peryn

This tab holds the design. What is built, what clashes and what is still to do is tracked in Build status.

## Design pillars

Tofu is a tower-defence-style roguelike. You run a spirit street market where stalls (towers) serve guests (enemies) by fulfilling their needs. There are three hero classes: Angry Bull, Fat Cat and Monk Frog. The game is turn-based: timings are in turns, not seconds.

### Guidelines

- More combo-oriented play
- Tension and scaling in the economy
- More restrictive guests
- Positioning effects on the map
- Encourage learning through experimentation, with challenges that need varied strategies
- Every card and beast should have its place (StS)

### Player motivations to design for

Decide which motivation each system serves: power, puzzle solving or creativity.

- Creativity and mastery: players build a solution that is uniquely theirs, and feel mastery when it beats other solutions.
- Power and progression: players feel powerful through big numbers, crits and mowing down guests, and reach that state through a meaningful upgrade and resource loop.
- Elegance and aesthetics: clean, precise, pretty solutions that interact with the map, e.g. lining up ranges with the path’s curves.
- Puzzle solving and complexity: intricate systems that demand real thought to find the best answer.

### Strategic decisions

- Make decisions more strategic and interesting.
- Add scalers so units can scale further, but make scaling costly.
- Potions or contracts as the short-term option.
- Short-term scaling (level up?) versus long-term scaling (better stalls).
- Ramp up quicker, so players lean on potions and combos.
- Fewer special units, but make them bigger.

## Theme and world

Tofu is set in a lantern market on the river between the living and the dead. Spirits from many lands pass through on festival nights, and the player runs the stalls that ease them on their way.

### Premise

- The market has no name. It appears only on festival nights, when the gate between worlds opens.
- Spirits stop to eat, play and rest. A satisfied spirit crosses over (ascends). One who leaves wanting drifts back (descends), and the market loses reputation.
- After midnight the night parade comes through: beasts walking against the flow of guests.
- A run is one festival season, and each level is one night. Every level uses the same market setting.
- The board is the market street. The river appears only in the art and story, never on the board.

The river is the story thread that ties the cultures together, because almost every tradition here has one: the Sanzu river (Japanese Buddhism), the Naihe bridge (Chinese), the Vaitarani (Indian), lantern boats at Obon and floating offerings at Loy Krathong (Thai). Spirits from all of them plausibly meet at the same market.

### World rules

- Never name a period, country or real place in the game. Cultures come through in food, objects, creatures and architecture.
- One handmade look: wood, paper, cloth, lacquer, bronze and lantern light. Anachronisms are fine if they look handmade and lantern-lit; nothing electric or industrial.
- Visual style, camera, palette and character art: see [docs/art-direction.md](art-direction.md).
- Each tradition has its own role in the world (table below), so they complement each other rather than compete.
- Every card gets one line of flavour text that hints at where it comes from, e.g. “A river merchant’s mooncakes, pressed with his family’s crest.”
- The tone is warm and full of wonder, sometimes eerie, never gory. Spirits are guests to be honoured.

Naming: use the real name when a festival-goer would say it and players can pronounce or learn it (takoyaki, sumo, satay, mochi, kappa, qilin). Use plain English when the real word is obscure, and keep the real word in the flavour text (“Candied Fruit”: tanghulu, candied hawthorn on a stick). Never use a generic stand-in that sounds silly or flattens the origin (“fried balls”, “wrestling”). Creatures always keep their own names. Keep titles to 1-2 everyday words and name the food or activity itself, without a structure word (Takoyaki, not Takoyaki Stand); keep a place word only when it is part of the everyday phrase (Teahouse, Sumo Ring, Zen Garden). See the Naming Standard in `docs/archetypes-and-themes.md`.

Shared names: when cultures share a thing, decide in this order and record one name per thing in a glossary.

- A common English name exists: use it and skip the choice (mooncake, red bean, nine-tailed fox, hungry ghost).
- The art decides: the name follows the version you draw. A Japanese-style kirin is a kirin; a Chinese-style qilin is a qilin.
- Otherwise, origin wins: qilin and naga keep their source names, unless the borrowed version became its own creature (the Japanese tengu is quite unlike the Chinese tiangou, so it stays tengu).
- Food goes with its stall: each food stall has one home culture, so it uses that culture’s name (mochi at a Japanese stall, not nian gao). Never make two stalls for the same food under different names.
- Use the other name as flavour: “known across the sea as kirin” makes the overlap part of the world.

Choices so far: qilin (Chinese origin, fits the heavenly court), tengu, baku (the dream-eater is the Japanese idea), naga, nine-tailed fox.

### What each tradition brings

| Tradition | Role in the world | Already in the game |
| --- | --- | --- |
| Japanese folklore | The festival town itself: stalls, yokai, the night parade | Kappa, tanuki, tengu, mochi stand, sumo_ring, ox-hour bell |
| Chinese folklore | River merchants, the underworld bureaucracy, the heavenly court | Mooncake and red bean stalls, Judge Yanluo, Monkey King, qilin, imperial palace levels |
| Buddhism and its Indian roots | The cosmology: the river, karma, crossing over, the realms | Hungry ghosts, nagas, asuras, Monk Frog |
| Southeast Asian traditions | The river and the night market: water festivals, shadow theatre, food stalls | Paper boats, shadow puppets |

### Heroes

Each hero is a living stallholder who wears an animal festival mask. The hero is the player’s avatar and never appears on the board. The mask keeps the animal identity and explains why a living person can trade with spirits: festival masks have long been worn to mingle with them. Heroes differ by their philosophy of hospitality, not by country.

| Hero | Origin | Philosophy | Play style |
| --- | --- | --- | --- |
| Angry Bull | Ox mask, after Ox-Head of Chinese and Buddhist folklore; the market’s warden | Order: keep the market running and the parade in line | Restock, midnight, beasts, banish |
| Fat Cat | Cat mask, after the beckoning cat of Japanese folklore; a merchant | Fortune: a lively market is a lucky one | Tokens, luck, joy, festival games |
| Monk Frog | Frog mask, after the frogs of the Chōjū-giga scrolls; a wandering monk | Compassion: give freely and let go | Free service, reducing needs, karma |

### Levels

- All three acts take place in the same festival market. Later acts can change the mood (busier nights, stranger guests, a bigger parade), but not the place.
- The heavenly court is a bonus level: the imperial palace, reached by an exceptional run.
- Night 1 (the opening level), its starter guest puzzles and its open decisions: see [docs/opening-level.md](opening-level.md).
- Night 1's balance study (why going wide used to win, the options compared and the approved package): see [docs/night1-balance-study.md](night1-balance-study.md).

### Content guidelines

- Folk spirits and creatures (yokai, yaoguai, nagas) can be playful and funny.
- Worshipped deities (the Buddha, Guanyin, Hindu gods, the Jade Emperor, the Nine Emperor Gods) appear only as presences: blessings, relics or courts offscreen. Never as guests to serve, enemies or jokes.
- Ancestor spirits are honoured visitors.
- No corpses, skeletons, bones or gore. Spirits are translucent, lantern-lit or creature-like.
- Fat Cat’s luck is fortune and festival games, not betting.
- Use each creature’s own name (kappa, qilin, naga) in names and tooltips.

### Content to review

- ☐ Sudarshana Chakra and Syamantaka Jewel (treasure list): tied to worshipped Hindu deities. Suggest cutting.
- ☐ Nine Emperor Gods: actively worshipped, especially in Singapore and Malaysia. Keep to a background festival reference at most.
- ☐ Tang Sanzang’s kasaya and staff: fine as relics; don’t make Guanyin a character.
- ☐ Judge Yanluo as a guest: keep him dignified, a visiting official rather than a joke.
- ☐ Beggar guest and “cursed feast” (turn a guest into a beast): check they fit “guests are honoured”.
- ☐ Fat Cat’s gambling events and game stand: reframe as fortune telling and festival games.

### Stall fit review

Rule: a stall is something a guest does there. Product stalls sell something to eat, drink or take away, so they have stock. Service stalls offer an activity the guest stays for (watch, play, rest, make, pray), so they have capacity and duration. Something that only acts on its own, like a statue, bell or charm, is a relic.

Most of the 24 stalls in the code fit the market: festival food and shows with a clear origin. Four read as modern or out of place, a few names are flat, and the mix leans heavily Japanese and Chinese. South and Southeast Asia are nearly absent, and joy stalls are thinner on theme than food stalls.

| Stall | Verdict | Suggestion (same skill) |
| --- | --- | --- |
| Fish spa | Rework | Reads as a modern mall spa. Hot spring foot bath, or incense purification |
| Yoga mats | Rework | Reads as a gym. Meditation garden or temple courtyard |
| Blacksmith | Rework | Not a festival activity. Service options: fortune teller (she saw it coming, so nothing catches her off guard), tea ceremony (perfect calm), or a go or xiangqi master (unshakeable focus). Stone lion guardians become a relic idea instead |
| Warm water | Rework | Weak starter. Barley tea stand |
| Dojo | Rename | Sumo ring: the crowd waits for a bout (bulk service), and the loser leaves (banish weakest) |
| Rest house | Rename | Teahouse that closes at midnight |
| Ancient theatre | Rename | Opera stage or noh stage, named in its flavour text |
| Candy nuts stand | Rename | Candied hawthorn (tanghulu) stall |
| Silk market | Rename | A market inside the market, and it is a service stall. Lantern painting: guests paint silk lanterns |
| Stone stacking | Keep | Or “wishing stones” |
| Mooncake, red bean, smelly tofu, spicy skewer, mochi, unagi, pufferfish | Keep | Clear festival food. Smelly tofu also echoes the game’s name |
| Pickle stand | Keep | Pickled cucumbers that lure a kappa is a great tie-in |
| Paper boats, shadow puppets | Keep | Already carry the Obon, Loy Krathong and wayang threads |
| Moon shrine, spirit hall, beast shrine, whispering altar | Keep | Fit the spirit side. Make the activity explicit in flavour text: lighting incense, leaving offerings, whispering a wish |

Gaps to fill with new stalls:

- Southeast Asian food: satay, kueh, pandan cakes, durian (durian pairs naturally with smelly tofu’s aura).
- South Asian: a chai stall, a marigold garland seller (joy).
- Festival games, for Fat Cat: goldfish scooping, ring toss, lantern riddles, fortune sticks.
- Performances: lion dance, gamelan, a storyteller.

Stalls that banish guests (sumo_ring, pufferfish) should frame it as the spirit fleeing or being sent on its way, never as harm, to keep “guests are honoured”.

## Core systems

### Needs and statuses

Guests have two core needs, food and joy, plus statuses that change how needs are fulfilled.

| Need / group | Status | Effect | In code |
| --- | --- | --- | --- |
| Food (feed) | Hungry | Has a food need | Idea |
| Food | Savoring | +1 from all sources | Idea |
| Food | Numb | -1 from all sources | Idea |
| Joy (entertain) | Bored | Has a joy need | Idea |
| Joy | Excited | +1 from all sources, walks faster | Idea |
| Joy | Spooked | -1 to joy fulfilment | Yes |
| Apathetic | Divine shield | Blocks the next fulfilment | Idea |
| Uptight | Uptight | Can only be fulfilled 1 at a time | Idea |
| Charmed | Charmed | Chance of not being fulfilled | Yes |
| Other | Wet | Skips the next stall it would enter; 1 stack per stall skipped (a charge) | Yes |
| Other | Healthy, queasy, unwinding | Applied by enhancements (effects to define) | Idea |

Statuses in code: bewitched, spooked, wet, lost, high hopes, trance, refreshed, numb, closed, smelly, moonlit. Stun, cursed and poisoned, used elsewhere in this tab, are ideas too.

### Stall enhancements

**History (the v1 table).** The current design is the **2027-01-02 set** (approved 2027-01-02): 10 neutral, pure-upside enhancements (Common: Bargain, Express, Grand, Wholesale, Cozy; Rare: Premium, Lively, Fusion; Epic: Pop-up, Flagship; all built). Spec: [content-catalog.md](content-catalog.md#enhancements-10); rules and authoring: [guide-creating-enhancements.md](guide-creating-enhancements.md). The v1 table below is kept for the record: its trade-off idea was dropped (enhancements are pure upside; Premium and Lively are the written exceptions), and Economical and Healthy, built from it, were retired on 2027-01-02.

In v1, each enhancement traded one stat for another.

| Type | Enhancement | Upside | Downside |
| --- | --- | --- | --- |
| Service | Artisan | Value +1 | Capacity -1 |
| Service | Modest | Cost -1 | Value -1 |
| Service | Roomy | Capacity +1 | Slower service |
| Service | Snappy | Faster service | Guests gain unwinding |
| Service | Trendy | Guests get excited | Price +1 |
| Stocked | Bountiful | Restock +2 | Value -1 |
| Stocked | Economical | Price -1 | Value -1 |
| Stocked | Exotic | Value +1 | Slower restock |
| Stocked | Fresh | Faster restock | Restock amount -1 |
| Stocked | Healthy | Removes 1 debuff on serve | Price +1 |

More enhancement ideas:

- Moon well that grants celestial enhancements
- An enhancement that swaps which need is fulfilled
- If this stall makes the most money, restore reputation at end of level

### Starting deck (Angry Bull)

- Angry Bull (in code): 3 warm water, 3 stone stacking, forge ahead, beast call
- Stall idea, magic house: on upgrade, return the last spell played to hand

### Shop

- Buy 3 stalls
- Buy a relic or spell
- Remove, enhance or combine
- When you buy from the shop, you also get the adjacent item for free
- Merge only on the board: place a card onto a matching stall to raise its tier
- Later: a stock-market rondel mechanic for buying

### Card and rules mechanics

- Cards can be used two ways: play early for a weaker effect
- Make temporary changes permanent
- Your stat changes are permanent
- Add an instant tag
- Add a summon tag for cards that deal no damage
- Add a boost to the deck (like the soul from StS2)
- Missions, e.g. earn 40 tokens, have 10 cards in hand
- Deck is a Hearthstone-style hand: draw 1 card per turn, no reshuffle, 1 card play per turn (a card can make a kind of play use none: the Pop-up enhancement's placement)

### Map and positioning

- Widen the path for act 2?
- Adjacency bonus theme (Harmonies-style adjacency system, possibly for Monk)
- Stall movement
- Imperial theme: feng shui restrictions for each quadrant
- Maps with multiple paths, for parallel resource management and targeting

### RNG mitigation

- Rerolls cost tokens and get pricier each time
- More shop options
- Monk: adjust shop weighting, or ban items from appearing (like Brotato)
- Shrine: pay tokens to get a specific blessing (like Blue Prince)

## Heroes

| Hero | Core motifs | Main gain |
| --- | --- | --- |
| Angry Bull | Restock, buffs, beasts, midnight, statuses, destroy | Reputation |
| Fat Cat | Joy AoE, toys, tokens, service crits, street performers, gambling | Tokens, luck |
| Monk Frog | Reduce to 1, cults, gardens, positive effects, poverty, empty space, pop-up shops | Karma, discounts |
| Imperial (idea) | Feng shui, with restrictions for each quadrant | To define |

### Angry Bull

Motifs: restock and buffs. Gains reputation. Like every hero, Bull gets 1 card play per turn. Spells have synergy with Bull.

Restock

- Auto-restock engine: breeder
- Relics: buff restock amount; first restock is instant
- Small restock, big value
- On-restock effects: tentacles
- Units: grant AoE restock; restock boy (only visits stalls to restock them)
- Enhancement: first item after a restock has double value
- Interaction: eat the entire stock

Beasts

- Create beasts: beast circus, cucumber rolls
- Scale off beasts: beast circus
- Relics: add a beast, whale, beast effects last longer, trap a beast for tokens
- Summon a beast before midnight? (In code, beasts only come from the beast queue after midnight.)

Midnight

- Rest house: applies Refreshed, closes at midnight
- Gain value after midnight: mooncake, new enhancements
- Relics: lower the core-guest queue threshold so midnight comes earlier; scale off midnight relics
- Units that interact: partygoers
- Hard counter: werewolf type

Enhancements

- A unit gives enhancements on visit
- A stall that can hold multiple enhancements
- On midnight, give an enhancement to adjacent stalls
- Relic: restore reputation when gaining an enhancement
- Hard counter: none yet

Statuses

- Big values with downsides: rice cake (+), water puppets (+), theatre (+); red bean (value 1, restock spawns a guest with 3 bewitched)
- Beasts that add negatives: fox (charm), witch
- Extract value while ignoring the downside: open question
- Remove or destroy statuses: balloon, yoga, ox head, baku, stone guardian
- Hard counter: many small units; positive status minus need, negative gain need

Destroy

- Gain value on destroy: altar, butterfly farm
- Units: give 5 tokens when banished; reborn in deck
- Stalls that destroy: sumo_ring, plus one to define
- Relics: sword 1, sword 2, stone guardian, exile gate
- Beast that destroys: ox head
- Hard counter: cannot be destroyed; cannot gain any statuses

Bull beasts

| Beast | Effect |
| --- | --- |
| Mountain witch | Gives money |
| Ox | Destroys a negative status |
| Phoenix | Restocks stalls |
| Tanuki | 2 food + 5 lost |
| Unnamed | Gains charge when passing a relic; converts guests to any need |

Baku and fox: see the shared beasts table. Tengu is a boss guest, not a beast: see Guests.

### Fat Cat

Motifs: joy AoE, toys, gaining tokens, service crits, street performers. Theme is push-your-luck (Ra), with events like Mori Carta.

Core ideas

- A luck stat, with a relic that gives stats based on luck
- Lucky cat: improves percentages
- Pay tokens to trigger minions or activate a stall that turn
- Temporary tokens
- Prices that change randomly
- Gambling events; pay to reroll events
- Hero powers
- Possible tech tree
- Idea: upgrade stalls to tier 4 (would exceed the T3 cap in code)
- Gain reputation: how?

Stall and economy ideas

- On restock, create a stall in an empty space
- On restock: stock down, value up?
- Stall gains power if you rerolled this turn
- Create a mini copy of an existing stall
- Big stage that takes up a quadrant
- Useless-stall theme?
- When a guest is fulfilled, something triggers
- Cat guest: summoned by Cat Lady; on ascend, gives +1 joy to nearby guests
- Every X fulfils, gain tokens
- Worker placement: send leaders
- Start-of-level effects
- Move neighbourhood to get richer guests

Combos

- Money and gambling: relic where everyone shares money; a gambler that always wins
- Toys: game stand (50% chance to win a random toy); upgrade that sells 2 toys; gain 1 token when fulfilled on the road; toy merchant; relic where toys have double effect but guests cannot enter stalls
- Joy only: elixir that changes all food to joy
- AoE: all AoE effects increase in size
- Sake: drunk combo
- Franchise: big mall, stage

### Monk Frog

Motifs: reduce to 1, cults, gardens, positive effects, poverty, empty space, pop-up shops. The goal may differ each round: karma instead of tokens.

Signature ideas

- “One with everything”: add 1 to all numbers
- Ban items from appearing in the shop (like Brotato), or adjust shop weighting
- Extra options at the Neow-style start
- Gain reputation when guests leave with more money than they came with
- Shop discount for every guest who left with money
- Class: for every unit that didn’t spend money, gain 1 shop discount
- Free services plus passive income; community grant for every free service
- A spendable resource, like corpses in Hearthstone

Guest control

- Add followers
- Choose and sort the guest list, e.g. small to big
- Golden path: a fixed path for guests
- Silence a unit’s abilities
- Relic: a unit fulfilled in range is removed from circulation

Stall and map ideas

- Start of level: buff a single tier 2 stall (easy to target)
- Add an extra stall tier (would exceed the T3 cap in code)
- Remove the downsides from enhancements (decided 2027-01-02: enhancements are pure upside, except the Rares Premium and Lively)
- Aura theme?
- Feng shui, something like Forest Shuffle
- Harmonies-style adjacency system
- A shop that is always the average of everything fulfilled
- Buddhist Sanzu river
- Worker placement
- Potion that lets you choose to restart

Combos

- Dark sect: at start of level, select a belief (status) that cultists spread
- Empty spaces: to define
- Fulfil on the road: to define
- Reduce needs, excess or any need: free things

### Imperial (idea)

- Feng shui: restrictions for each quadrant

## Content pools

### Beasts (shared pool)

Beasts are mythical guests from a beast queue that arrive after midnight and have interact needs. They synergise with spicy, long status durations and expensive stalls.

| Beast | Effect |
| --- | --- |
| Akashita | All stalls are restocked; applies wet |
| Baku | Converts a negative status into a fulfilled need, then leaves the guest Lost (1) |
| Fox demon | Fulfils 2 joy and applies charm |
| Hanzaki | Banishes a guest with remaining needs less than or equal to its own; otherwise (or if the guest can't be Banished) it still spends the Encounter and applies 1 Wet |
| Qilin | Encountered guest gets +3 money |
| Tanuki | Fulfils 2 food and applies 5 lost |

More beast ideas: beast explosion; beast march (spawn a random beast every turn, lose reputation); cursed feast (turn a guest into a beast); more big-need beasts; Lindon-style fighting beasts.

### Guests: tier 2

| Guest | Ability | Variant or upgrade |
| --- | --- | --- |
| Cowherder | Consumes 2 each time | Pet dog |
| Geisha | While present, the store is slower | Musician |
| Hopper | On midnight, needs are doubled | Stargazer |
| Beggar | Has no money | — |
| Mushroom | Spawns a smaller spirit at every stall visited | Medium: wandering ghost |
| Ascetic | Needs are halved at every stall visit | — |
| Scholar | Needs fill faster at upgraded stalls | Merchant |
| Summoner | Guests arrive faster | Herald |
| Sumo | Takes up 2 capacity | — |
| Tax collector | Gains 1 money every turn | — |

### Guests: tier 3 and up

| Guest | Ability |
| --- | --- |
| Heavenly maiden | Resets all surrounding needs |
| Judge Yanluo | Shuts down the first stall with 1 Fulfillment or less |
| No-Face | Adds 1 hunger every turn |
| Imperial emissaries (朝使) | Seek increasingly higher-value stalls |
| Ancestor | Needs fulfilled for nearby units go to this unit instead |
| Exorcist | Visited stall is cursed for 2 turns (tune) |
| Plaguebearer | Stall’s stock is poisoned and has 0 Fulfillment until the next restock |
| Samurai | Tier 3. Immune to statuses and banish |
| Spider | Tier 4. At midnight, joy needs become food |
| Tengu | Tier 5 boss guest. On fulfil, swaps joy and food needs |

### Sprites and evolutions

| Sprite | Evolves into | Ability |
| --- | --- | --- |
| Critic | Village elder | Reduces capacity if 1 or less |
| Gourmand (food) | Toriko / chef | Refining taste |
| Inspector | Asura | Inspects a need |
| Oni | — | After visit: removes an enhancement |
| Snake | Naga | Poisons stock |
| Iwana bōzu (joy) | — | Makes surroundings wet |
| Pandaman | Tier 3? | — |
| Leech | — | Steals 1 need from each unit in the queue |
| Keukegen | — | +1 need to the next unit |

More guest ideas:

- Guest that banishes itself to become a smaller Kuro
- Guest that destroys itself if not fulfilled after a while
- More things that spawn in batches, e.g. on fulfil, spawn babies
- Corrupted monk: change to “every X turns, reset 1”
- Claustrophobia: if there are stalls on both sides, gain a need

### Stall upgrades

In code, stalls go up to tier 3 and each tier deepens one stat. The items below are extra upgrade ideas.

- Second helping: guest can eat again
- Idle stall gains tokens
- Tip box: take remaining money if the guest is happy
- Aroma: increases hunger and makes people spend more
- Faster utility cooldown
- Add queueing
- Free sample: +1 food before the actual meal
- Slow guests that visit
- Give discount codes
- Dragon’s blessing: guest gains money

### Utility and decorations

- Money tree decoration
- Make guests excited (value more)
- Needs fulfil double, but needs reset after 3 turns (tune)?
- Portal
- Buff if there is an equal number of food and joy in range
- Neutral decoration: fireworks cost tokens and fill the core-guest queue to the midnight threshold

### Relics and rewards

Relics take a permanent board slot. In code: Gourd, double restock once per level.

**Relics are unique** (Pern Jie 2026-12-30, like Slay the Spire): the player owns at most one of each relic, so no offer (the shop today, rewards and events later) shows a relic already in the deck, hand or on the street. A relic acts only while placed.

Ideas:

- If units gain negative effects, gain 1 joy instead
- Descended guests return to the start, once
- Shadow merchant: duplicate a tower every turn
- Guests get double money
- Expand the map (portal to Shangri-La?)
- Buff surrounding stalls at midnight
- Community grant: every free service gains a bonus
- Unlocks a super upgrade but limits the number of stalls
- Double positive statuses’ value
- Toy emporium: upgrade toy effects, stock the toy merchant every turn
- Turn all guests into food
- The first stall you buy each turn gets a bonus
- Tier 1 stalls you buy arrive at tier 2
- Every time you lose 1 reputation, gain 2 tokens
- Double merchant cut this level, minus one each turn after
- Make wet: wet units fulfil 1
- Fountain: applies wet, and wet becomes +1 joy on expire (add another wet guest)
- Butterfly farm
- Banish spooks nearby guests?

### Hero powers

- Can rearrange the queue
- Split all needs evenly
- Affect all units of a type, wherever they are
- Target a unit with no needs fulfilled
- Sacrifice a stall to buff
- Shuffle all units back into the deck (clashes with the no-reshuffle deck in code)

### Spells

- Every food stall grants joy to current guests
- Grant the on-serve effect to all stalls, then the stall shuts down
- Upgrade a random stall in hand by 1 tier
- Transform another stall into this one (stacking, like Claw)

## Backlog and open ideas

These ideas still need a hero, a category or a decision.

### Stalls and cards

- ☐ Shadow puppets: Fulfillment is the average of adjacent stalls each turn
- ☐ Cards that stay in hand and gain value?
- ☐ A cursed stall you are forced to play
- ☐ More value when capacity is full
- ☐ Different default cards?
- ☐ Early-game destroy stall: banish the last unit on restock?
- ☐ Stall that lets a guest restock the next stall they visit
- ☐ Nezha: swap stall positions
- ☐ Half-fulfilled trigger (idea, 2027-01-02, not designed): something happens once a guest passes half fulfilled, firing once per guest, like a boss phase change. It makes a positioning puzzle out of which stall takes the guest over the line and what is next to it (e.g. a guest that gets rowdy and adds 1 to each need of adjacent guests). Keep one fixed, printed line (half) that the need pips show; fits bosses and elite guests, plus a stall or relic that cares about it. The engine has a fulfilment-ratio condition (Candied Fruit) but no threshold-crossing event yet

### Events

- ☐ Special events, which are fun (see the Zoo game reference)

### Open questions

- What does each status (healthy, queasy, unwinding) do exactly?
- How does Fat Cat gain reputation?
- Which Bull mechanic lets you extract value from statuses while ignoring the downside?
- What do Monk’s empty-space and fulfil-on-road combos look like?

## Game feel and UI

The goal is to make big numbers feel good.

- ☐ Shrink the unit at the front of a stall
- ☐ Progress circle for each interaction
- ☐ Tokens shown at the top
- ☐ Floating text when a need is fulfilled
- ☐ Show buffed values in green and debuffed values in purple

Visual style and UI layout rules: see [docs/art-direction.md](art-direction.md).

## Lore and naming reference

### Name candidates

Kurochi, Kuroshin, Kurokaze, Kurogami.

### Four Guardians (possible bosses or relics)

| Guardian | Theme | Game idea |
| --- | --- | --- |
| Azure Dragon of the East | Tranquil aura | — |
| Vermilion Bird of the South | Fiery charisma | Summons every 5 seconds |
| White Tiger of the West | Protective guardian | — |
| Black Tortoise of the North | Wisdom of the ages | Cannot gain statuses |

### Four Perils

| Peril | Meaning | Description |
| --- | --- | --- |
| Hundun (渾沌) | Chaotic torrent | Yellow winged creature of chaos, six legs and no face |
| Qiongqi (窮奇) | Thoroughly odd | Monstrous creature that eats people |
| Taowu (檮杌) | Block stump | Reckless, stubborn creature |
| Taotie (饕餮) | Greedy glutton | Gluttonous beast |

Source: Four Perils on Wikipedia.

### Other pantheons

- Twelve Heavenly Generals (Juni Shinsho, Japan): fierce warrior protectors of the Buddha, each tied to a quality such as courage or devotion.
- Nine Emperor Gods (Jiu Huang Ye, Taoism): bestow blessings, protection and good fortune; honoured in a nine-day festival.
- Twenty-Eight Deity Constellations (Ershi Ba Xing, China): celestial deities, each tied to a constellation.
- Chinese gods in Age of Mythology
- 8 auspicious symbols of Tibetan Buddhism

### Treasures (relic name ideas)

Journey to the West

| Treasure | Possible effect |
| --- | --- |
| Ruyi Jingu Bang (As-You-Will Gold-Banded Cudgel) | Changes size, multiplies, changes form |
| Tang Sanzang’s kasaya and nine-ring staff | Protection from harm; fends off evil |
| Eight Trigrams Furnace | Crafts potions or powerful artifacts |
| Peaches of Immortality | Temporary invulnerability or strength |
| Jade Emperor’s golden armour and helmet | Divine authority and protection |
| Phoenix Feather Cap | Protection from fire |
| Dragon Horse | Fast travel over land and water |
| Nine-toothed Rake | Summons waves and winds |
| Golden Chain Mail | Invincible against physical attacks |
| Cloud Trampling Boots | Fly or leap great distances |
| Golden Cymbals | Shockwaves that stun |
| Lotus Lantern | Reveals hidden truths and illusions |
| Demon-Reflecting Mirror | Reveals true forms |
| Three-Pointed Double-Edged Sword | Slices through magical barriers |
| Golden Horns | More magic power and spell resistance |
| Silver Moonlight Armour | Reflects attacks; camouflage |
| Fire Point Spear | Ignites on command for extra damage |
| Jade Net Bottle | Traps enemies for a while |
| Purple Gold Bowl | Thrown barrier that traps enemies |
| Seven Star Sword | Cuts spiritual entities; dispels magic |
| Wind-Fire Wheels | Super speed; walk on fire |
| Sand of Slumber | Puts enemies to sleep |
| Thunder Clap Drum | Summons storms; disorients enemies |
| Luminous Pearl | Lights dark areas; reveals the invisible |
| Jade Sutra | Heals allies or calms hostile creatures |
| Celestial Wine Gourd | Boosts morale; heals over time |
| Flame Mountain Fan | Puts out fires or makes a fire barrier |
| Golden-Eyed Beast | Summon that scouts and retrieves items |

Other traditions

| Treasure | Origin | Possible effect |
| --- | --- | --- |
| Mani Mekhala’s crystal ball | Thai and Cambodian | Protection; controls storms and rain |
| Four Treasures of Tuoba (Heshibi jade disk, Iron Crutch, Feather Fan, Alms Bowl) | Chinese | Power, authority, divine favour |
| Syamantaka Jewel | Hindu | Produces gold; cursed if taken unlawfully |
| Sudarshana Chakra (Vishnu’s discus) | Hindu | Spinning disc; the mind overcoming ego |

## Inspirations and TD design notes

### Content counts from other games

| Game | What to take | Content count |
| --- | --- | --- |
| Slay the Spire | Every card has its place | Per hero: 29 common, 34 uncommon, 16 rare (attacks 15/11/5, skills 6/17/5, powers 0/8/6) |
| Balatro | Crazy combos, permanent scalers, controlled money each round, tarot cards | About 150 jokers |
| TFT | Unit tiers | 59 units: 13 / 13 / 12 / 12 / 9 across tiers 1–5 |
| Spirit Island | Cards used until returned to hand | — |
| Brotato | Banning items from the shop | — |
| Blue Prince | Paying for a specific blessing | — |
| Mori Carta | Events | — |
| Harmonies, Forest Shuffle | Adjacency and placement scoring | — |

### Tower defence games to study

Cursed Treasure 2 Ultimate Edition, Dungeon Warfare, Element TD 2, Defender’s Quest: Valley of the Forgotten DX, GemCraft: Chasing Shadows, Kingdom Rush, Bloons TD, Tower Tactics: Liberation, TEOM: The Enemy Of Mine (good pathing), Arknights, Dotage, Islet’s Defense, Relic Guardian.

Videos: Zoo game (special events are fun).

### TD design framework

Core loop: plan defence, identify the next step, observe, purchase.

DPS: damage per hit, attacks per second, hits per attack, damage reduction, uptime.

Targeting

- High risk: bosses, sappers
- Low target availability: stealth, flying, shorter path
- High value: treasure goblins
- Susceptible to a specific tower: armour breaking
- Avoid wasting DPS: AoE for weak swarms, high damage for bosses
- Early, mid and late path towers; slowing towers at choke points; reactive building

Resource management: increase income; cheap small upgrades versus expensive powerful upgrades.

Modifiers

- Multi-target: bounce, aura, damage zone, explode on death
- Crowd control
- Uptime interactions: target-agnostic vs slow/high lethality, accumulating charges, landmines and single-use saviours
- Flyers, damage over time (bypasses armour), elemental resistance
- Resource-producing towers, and towers that drain resources
- Experience points that reward uptime
- Monster abilities: heal, dash, stealth, shield, split

More towers vs better towers

| More towers | Better towers |
| --- | --- |
| Low damage per hit (less wasted damage) | High damage per hit (beats damage reduction) |
| Cover many areas (low-availability monsters) | Few towers in the best placements |
| Combo in many locations | Combos more effective at high level |

Other levers

- Maps with multiple paths: parallel resource management, parallel DPS, simultaneous targeting
- Know your towers: combos, range, uptime
- Real-time control: manual targeting, juggling
- Spells: a quick fix for DPS, targeting or resources
- Player avatar: adds DPS by attacking, but distracts the player

# Build status

Checked against pernjie/tofu3 at commit 9c1acb7 (15 June 2026) · Dec 19, 2026

## Summary

About a third of the design is built. Of 109 tracked rows, 37 are built, 27 partly built, 45 not started and none clash. Angry Bull’s stalls, the shop and the core beasts are furthest along; Fat Cat, Monk Frog, hero powers, vendor upgrades and most guest ideas are unbuilt.

| Area | Built | Partial | Not started | Clash |
| --- | --- | --- | --- | --- |
| Stalls, enhancements and shop | 18 | 5 | 17 | 0 |
| Guests, beasts and statuses | 13 | 8 | 7 | 0 |
| Heroes, relics, spells and systems | 6 | 14 | 21 | 0 |
| Total | 37 | 27 | 45 | 0 |

All clashes are resolved: the game is turn-based and the code wins. Two outdated rules in docs/shop-system.md still need fixing in the repo.

### How to keep this the single source of truth

- Design tab: what the game should be. Change it when a decision is made.
- Build status tab: what the code does today. Update the status dropdowns after each code change.
- Clashes: pick a Decision for each row, then update the Design tab or log a code change.
- Code-only items: move the ones you keep into the Design tab.
- Re-audit: ask me to check against a newer commit and I’ll refresh the statuses.

## How the game works now

The code (Godot 4.7, titled Patrons of the Night) is a turn-based deckbuilder where you place stalls along a path to serve guests. These rules are what the code does today.

| Area | Current rule | Where |
| --- | --- | --- |
| Run | 1 act: levels 1–4, then boss level 5 (Tengu, Monkey King). Act 1 opens 1 terraced lane: entry, 6 walkway tiles, exit, with 6 placement slots (left/right adjacency only) | data/runs/standard_run.json |
| Level | A weighted guest group (5–6 guests) spawns one per turn; the level ends when no core guests remain, or at Dawn | data/levels/ |
| Turn | 9 phases: turn start (cooldowns, restock), service, beast movement, guest movement, beast Encounters, stall entry, guest spawn, player action, turn end. A guest can't act on the turn it arrives (by any path: queue, Parade, pull, summon, copy, clone): it first moves, enters a stall or, as a Beast, moves and starts Encounters the next turn. Passive effects (areas, auras, spells, being Encountered) still apply on its arrival turn | docs/game-loop.md |
| Midnight | Fires once, when the core-guest queue reaches a threshold (default: all spawned). After it, 1 mythical beast spawns per turn | src/systems/turn_system.gd |
| Dawn | The engine ends a Night early: every guest still on the street drifts back (normal Reputation loss), nothing more arrives (core guests still queued drift back too, at the same Reputation loss), then the Night resolves as usual. When nothing is left to arrive and the street repeats an earlier turn's state (fast-forward: it can never change again), or as a backstop 40 turns after Midnight (an error; Nights take 11–15) | docs/game-loop.md |
| Needs | Food and joy; beasts use interact. All fulfilled = ascend (no reward). Reaching the path end = descend, -1 reputation | docs/game-loop.md |
| Skills | A skill can't fire again from something it caused itself (Pern Jie, 2026-12-31): while one skill's effects resolve, nothing they set off, however indirectly, fires that same skill again, so a loop goes round once and stops. Independent causes still fire it: each hit of a multi-hit stall, each guest an area hits, each separate fulfillment. Per skill instance: the same card or status on another guest or stall fires normally. A charge status's spend counts as its skill's own doing; a player's deferred choice (Discover) and the end-of-step Banish/Ascend sweep are new causes | src/systems/trigger_system.gd |
| Currencies | Guest money is per level and pays for service. Player tokens: 5 per level, +1 if no reputation lost. Reputation starts at 10; 0 loses the run | docs/game-balance.md |
| Hand | Opening hand 3, draw 1 per turn, max 10, no reshuffle. 1 card play per turn | src/systems/deck_system.gd |
| Card types | Stall (24), spell (4), relic (7), Imp (1). Relics take a permanent board slot. An Imp (2027-01-01, Pern Jie) is played onto one of your stalls with the turn's play and no other cost, stays there until the Night ends (the card comes back next Night), takes no slot, is kept by a Merge and leaves with its stall; a stall holds one (stall data `max_imps`, default 1) and a new Imp replaces the old one. Its rule is a stall status only ImpSystem applies (docs/guide-creating-imps.md). The Barker (Hustler starter): "Guests 1 tile away can enter its stall too." Rarities: common, rare, epic, legendary | data/ |
| Stalls | Product (stock and restock, 11), service (duration and capacity, 12), bulk service (1). Tiers T1–T3, about +50% per tier on one stat. Place a copy onto a stall to upgrade it. Each guest enters each stall at most once per Night (Pern Jie, 2027-01-01): a successful entry, served or not, is its visit (being turned away isn't); a Merged stall stays visited, clones start fresh, and a Lost guest walking back past a stall it used passes it. The guest's hover lists its Visited stalls. A product stall serves the guests in front of it one at a time, each seeing the Stock the previous one left, so it serves at most its Stock per turn (plus restocks that happen meanwhile). A stall with a reach (the Barker) also lets in guests that many tiles along the path from its entry tile, same lane only (not an area: Conch doesn't widen it). Each guest tries the stall in front of it, then reaching stalls ahead before behind (Lost flips it), nearest first, in turn order with live Stock and seats, and enters the first that takes it: it walks to that stall's tile (passing nothing) and leaves from there. Only the stall in front of it can be passed | docs/game-balance.md |
| Enhancements | Permanent stall-card upgrades, pure upside, 1 per application; a Merge stacks both cards' sets on the stall. The 2027-01-02 set has 10 (5 Commons built: Bargain, Express, Grand, Wholesale, Cozy; Rares and Epics designed). Fit rules are data (`applicable_to`); docs/guide-creating-enhancements.md | data/enhancements/ |
| Shop | Between levels: 3 stall slots + 1 extra (spell, relic or enhancement). Rarity weights 60/30/8/2, prices 3/4/6/8 tokens with a random -2 to +1 offset on cards (at least 1). Reroll 1, 2, 4, 8… Remove a card for 2 tokens, once per visit. 5% of stalls come pre-enhanced: one enhancement from the hero's shop pool that fits, picked by rarity, for +1 Jade (`PRE_ENHANCED_SURCHARGE`, docs/shop-system.md "Pricing") | src/systems/shop_system.gd |
| Heroes | Angry Bull (10 reputation, 8 tokens) and Fat Cat (10, 10). No exclusive cards yet. A hero's own rule is a hero mechanic (`mechanics` in the hero JSON: one script on the generic `HeroMechanic` hook, docs/guide-creating-hero-mechanics.md). The Hustler's feng shui is the first (2027-01-01): each Night the stall on the Bright Star spot gets +1 Fulfillment and the one on the Dark Star −1, and the spots move every Night. The Hustler starts with Barley Tea ×3, Stone Stacking ×3 and the Barker ×1 | data/heroes/ src/hero_mechanics/ |

docs/shop-system.md is out of date: it still describes the old “2 of 3 stalls guaranteed” rule.

## Terminology

The Design tab now uses the code’s terms. This table maps the original notes to them.

| Design doc | Code | Where |
| --- | --- | --- |
| Vendor / stall | Stall | data/stalls/ |
| Monster | Mythical beast (a guest walking in reverse) | data/guests/ |
| Fun | Joy | need type joy |
| — | Interact (a beast’s need) | docs/guide-creating-guests.md |
| Money (player) | Tokens | game_manager.gd |
| Money (guest) | Money, per level only | docs/game-balance.md |
| Health | Reputation | game_manager.gd |
| Seconds, “every 5 seconds” | Turns | turn_system.gd |
| Day, end of day | Level, interlude | level_flow_manager.gd |
| Leaked units | Descended guests | turn_system.gd |
| Fulfilled guest | Ascended guest | docs/game-loop.md |
| Vendor level 2 | Tier (T1–T3) | board_system.gd |
| T2 / T3 guests, sprites | Guest tier and rarity, core guest, boss | data/guests/ |
| Actions | Card plays (max_plays_per_turn = 1) | deck_system.gd |
| Combine / merge | Upgrade by placing onto a stall | board_system.gd |
| Hero power | None yet | data/heroes/ |
| Luck, crit, karma | None yet | — |

## Clashes to resolve

33 places where the design doc and the code disagreed. All are resolved: the game is turn-based and the code wins, so the Design tab now matches the code. Two code docs still need updating.

### Rule clashes

| Topic | Design doc | Code | Where | Decision |
| --- | --- | --- | --- | --- |
| Time model | Real-time timers (every 5 s, curse for 5 s, reset after 10 s) | Discrete turns with 7 phases | docs/game-loop.md | Update design |
| Guest patience | Some ideas use timers or expiry | Guests leave only by walking off the path | docs/game-balance.md | Update design |
| Health and actions | Bull gains +1 action per health lost | Reputation is the only life total; 1 play per turn, no loss trigger | deck_system.gd | Update design |
| Money | One money stat (guests double money, tax collector coin) | Guest money and player tokens are separate on purpose | docs/game-balance.md | Update design |
| Card types | Hero powers, decorations, instant and summon tags, cards usable two ways | Only stall, spell and relic cards; enhancements are shop offers | shop_system.gd | Update design |
| Deck cycling | Cards used until returned to hand; shuffle units back | Hearthstone-style hand, no reshuffle | deck_system.gd | Update design |
| Midnight | A time of day (fireworks start it, make it earlier) | Fires when the core-guest queue hits a threshold | turn_system.gd | Update design |
| Monsters | Discovered or played by the player | Beasts are guests from a queue with interact needs | data/guests/ | Update design |
| Max tier | Level 4 upgrades (Fat Cat) | Max tier is T3 | docs/game-balance.md | Update design |
| Tier identity | Upgrades round out a stall (faster cooldown, queueing) | Each tier deepens one stat | docs/game-balance.md | Update design |
| Relic placement | Global or passive effects | Relics take a permanent board slot | docs/game-balance.md | Update design |
| Statuses | Large +1/-1 set (savoring, numb, excited…) | Small, different, mostly skill-based set | data/status_effects/ | Update design |
| Shop | Merge in shop, free rerolls from monsters | Merge only on the board; rerolls paid and escalating | shop_system.gd | Update design |
| Debuff colour | Debuffs shown in red | Debuff text is purple | src/entities/stall/stall.gd | Update design |

### Content clashes

| Item | Design doc | Code | Where | Decision |
| --- | --- | --- | --- | --- |
| Economical | Price -1, guests queasy | Retired 2027-01-02 (strictly worse than Bargain) | — | Retired |
| Healthy | Price +1, guests gain healthy | Retired 2027-01-02 (cleansing is reserved for the Monk) | — | Retired |
| Red bean | Big value with a downside | Value 1; restock spawns a guest with 3 bewitched | red_bean.json | Update design |
| Rest pods / rest house | Delay until midnight | Applies Refreshed; closes at midnight | teahouse.json | Update design |
| Shadow puppets | Lock Fulfillment when placed | Fulfillment = average of adjacent stalls each turn | shadow_puppets.json | Update design |
| Gourd | Stall that restocks an adjacent stall | Relic: double restock once per level | data/relics/gourd.json | Update design |
| Bull starting deck | Upgrade + discard, discover a monster, magic house | 3 warm water, 3 stone stacking, forge ahead, beast call | tamer.json | Update design |
| Tanuki | Shared: 1 food + stun. Bull: food, takes money | 2 food + 5 lost; no stun, no money steal (the beast guide says steal) | data/guests/tanuki.json | Update design |
| Tengu | Monster (two versions) | Tier 5 boss guest that swaps joy and food | data/guests/tengu.json | Update design |
| Samurai | Tier 2; fulfilled 1 need at a time | Tier 3; immune to statuses and banish | data/guests/samurai.json | Update design |
| Spider | Tier 2; all needs become hunger at midnight | Tier 4; joy becomes food only | spider_lady.json | Update design |
| Cat (guest) | Gives a coin to guests on spawn | Summoned by Cat Lady; ascend gives +1 joy nearby | data/guests/cat.json | Update design |
| Spooked | -1 and walks slower | -1 joy only | spooked.json | Update design |
| Wet | Expires; relics change it | A charge: 1 stack per stall entry it blocks, no turn decay (like every guest debuff since 2026-12-28); no relic touches it | wet.json | Update design |
| Qilin | Units gain money | Encountered guest gets +3 money | data/guests/qilin.json | Update design |
| Hanzaki | Also discards a card on enter | No on-enter skill | data/guests/hanzaki.json | Update design |
| Fox | Shared: 2 fun + charm. Bull: big fun | Matches the shared version | nine_tailed_fox.json | Update design |
| Rarity prices | — | shop-system.md 3/5/8/12; enhancement plan 3/4/6/8; code rare = 4 — update docs/shop-system.md | base_definition.gd | Change code |
| Shop slots | — | shop-system.md says 3 mixed slots; code has 3 stall + 1 extra — update docs/shop-system.md | docs/shop-system.md | Change code |

## Stalls, enhancements and shop

Of 40 items, 19 are built, 5 partly built, 16 not started and none clash. Angry Bull’s restock, midnight and status ideas are furthest along; enhancements and Fat Cat or Monk stalls are mostly unbuilt.

| Item | Status | Code ref | Note |
| --- | --- | --- | --- |
| Enhancement system (apply 1, Merges stack) | Built | src/instances/card_instance.gd, src/autoload/board_system.gd | Data-driven fit rules; a Merge keeps both cards' sets |
| The 2027-01-02 Commons (Bargain, Express, Grand, Wholesale, Cozy) | Built | data/enhancements/ | Pass 1, 2027-01-02 |
| The 2027-01-02 Rares (Premium, Lively, Fusion) | Built | data/enhancements/, src/skill_effects/fulfill_need_effect.gd | Pass 2, 2027-01-02. Serve: statuses fire late (`trigger_order`, src/systems/trigger_system.gd) |
| The 2027-01-02 Epics (Pop-up, Flagship) | Built | data/enhancements/, src/instances/card_instance.gd, src/game/game_session.gd | Pass 3, 2027-01-02. Card rules (`card_modifiers`): a play's cost (`GameSession.get_play_cost`) and the placement Tier (`CardInstance.get_placement_tier`) |
| Artisan, Modest, Roomy, Snappy, Trendy, Bountiful, Exotic, Fresh (v1) | Superseded | — | Replaced by the 2027-01-02 set |
| Economical, Healthy | Retired | — | Retired 2027-01-02 |
| Celestial enhancements, need swap, most-money restores rep | Not started | — | — |
| Vendor with multiple enhancements | Partial | src/instances/card_instance.gd | A Merged stall holds every card's set; the card limit (1) has an `enhancement_limit` stat hook; nothing raises it yet |
| On midnight, enhance adjacent stalls | Not started | — | — |
| Bull start: upgrade 1 + discard 1 | Built | data/spells/roof_raising.json | Starting deck now matches code |
| Bull start: discover a monster | Built | data/spells/beast_call.json | Pick 1 of 3 beasts and summon it |
| Magic house | Not started | — | — |
| Shop: buy 3 vendors | Built | src/systems/shop_system.gd | 3 stall slots, at least 1 food and 1 joy |
| Shop: buy relic or spell | Built | src/systems/shop_system.gd | 1 extra slot: spell, relic or enhancement |
| Shop: remove a card | Built | src/systems/shop_system.gd | 2 tokens, once per visit |
| Shop: enhance | Built | src/systems/shop_system.gd | Buy, then pick a card; 5% of stalls pre-enhanced for +1 Jade |
| Shop: combine or merge cards | Not started | src/autoload/board_system.gd | Merging only on the board |
| Shop: adjacent item free; stock-market rondel | Not started | — | — |
| Breeder (auto restock) | Not started | data/skills/restock_on_deplete.json | Skill exists; no stall uses it |
| Small restock, big Fulfillment | Partial | data/stalls/hustler/rare/unagi.json | Restock 1, Fulfillment 3, grows per restock |
| Tentacles; first item after restock doubled; eat entire stock | Not started | — | — |
| Monster circus, cucumber rolls | Not started | — | Pickle stand summons a Kappa (related?) |
| Rest pods (delay until midnight) | Built | data/stalls/tamer/common/teahouse.json | Design updated to match code |
| Mooncake (Fulfillment after midnight) | Built | data/stalls/tamer/common/mooncakes.json | Midnight: double Fulfillment, cost 0 |
| Rice cake | Partial | data/stalls/tamer/epic/mochi.json | Mochi grows after midnight (same idea?) |
| Water puppets | Partial | data/stalls/tamer/common/paper_boats.json | Paper boats apply wet (closest match) |
| Theatre | Built | data/stalls/tamer/rare/ghost_stories.json | Applies 4 spooked |
| Red bean | Built | data/stalls/tamer/common/red_bean.json | Design updated to match code |
| Yoga | Built | data/stalls/tamer/common/zen_garden.json | +1 fulfilment if guest has a debuff |
| Stone guardian (remove statuses) | Partial | data/stalls/tamer/common/footbath.json data/stalls/tamer/rare/blacksmith.json | Fish spa cleanses; blacksmith immune |
| Balloon | Not started | — | — |
| Altar (value on destroy) | Built | data/stalls/tamer/rare/paper_offerings.json | Restocks whenever a guest is banished |
| Butterfly farm | Not started | — | — |
| Dojo (vendor that destroys) | Built | data/stalls/tamer/rare/sumo_ring.json | Bulk service; banishes the weakest guest |
| Shadow puppets | Built | data/stalls/tamer/epic/shadow_puppets.json | Design updated to match code |
| Gourd (restock adjacent) | Built | data/relics/gourd.json | Design updated to match code |
| Fat Cat stall ideas (10) | Not started | data/heroes/hustler.json | No Cat stalls; all stalls cap at T3 |
| Monk stall ideas (4) | Not started | — | No Monk hero |
| Vendor upgrades (10: second helping, tip box, aroma…) | Not started | — | No vendor-upgrade system |
| Utility and decorations (6) | Not started | — | No decoration card type |
| Other backlog vendor ideas (10) | Not started | — | Cursed stall, claustrophobia, nezha swap, stall movement… |

## Guests, beasts and statuses

Of 28 rows, 13 are built, 8 partly built, 7 not started and none clash. Five of the six shared monsters exist as beasts; the tier 2 and tier 3 guest lists and the sprites are almost all unbuilt, and most design-doc statuses have no code equivalent.

| Item | Status | Code ref | Note |
| --- | --- | --- | --- |
| Akashita | Built | data/guests/akashita.json | Restocks all on spawn; wet on encounter |
| Baku | Built | data/guests/baku.json | Removes 1 debuff, fulfils 1 need, then applies 1 Lost (2026-12-28); covers both versions |
| Fox demon / fox spirit | Built | data/guests/nine_tailed_fox.json | Matches the shared version (2 joy + bewitched), not Bull’s big fun |
| Hanzaki | Built | data/guests/hanzaki.json | Design updated to match code. A failed or blocked Banish spends 1 Encounter and applies 1 Wet (2026-12-28) |
| Qilin | Built | data/guests/qilin.json | +3 money; gilded burden costs reputation on descend |
| Tanuki | Built | data/guests/tanuki.json | Design updated to match code |
| Tengu | Built | data/guests/tengu.json | Design updated to match code |
| Mountain witch, ox head, phoenix, charge-monster | Not started | — | — |
| Monster explosion, monster march, cursed feast, big-need monsters | Not started | — | All beasts need 3 interacts or fewer |
| Geisha / musician (store slower) | Partial | data/guests/elder.json | Elder (`elder`) doubles service time |
| Samurai | Built | data/guests/samurai.json | Design updated to match code |
| Spider | Built | data/guests/spider_lady.json | Design updated to match code |
| Summoner / herald (guests arrive faster) | Partial | data/guests/lantern_bearer.json | Pulls 2 queued guests in on spawn |
| Tier 2: cowherder, hopper, beggar, mushroom, ascetic, scholar, sumo, tax collector | Not started | — | — |
| Tier 3: heavenly maiden, Judge Yanluo, No-Face, emissaries, ancestor, exorcist, plaguebearer | Not started | — | Closed status exists for an exorcist to use |
| Sprites: critic, gourmand, inspector, oni, snake, Iwana bōzu, pandaman, leech, keukegen | Not started | — | — |
| Spawn babies on fulfil | Partial | data/guests/monkey_king.json | Boss clones itself on fulfil |
| Restock boy | Partial | data/guests/peddler.json | Restocks an empty stall on serve |
| Cat: gives coin to guests on spawn | Built | data/guests/cat.json | Design updated to match code |
| Other guest ideas: smaller Kuro, self-destroy, corrupted monk, werewolf, partygoers, followers, cultists | Not started | — | — |
| Charmed | Built | data/status_effects/bewitched.json | 25% chance to block fulfilment |
| Spooked | Built | data/status_effects/spooked.json | Design updated to match code |
| Wet | Built | data/status_effects/wet.json | Design updated to match code |
| Numb | Partial | data/status_effects/numb.json | Numb: -1 food fulfilment |
| Unwinding | Partial | data/status_effects/refreshed.json | Closest: refreshed doubles fulfilment |
| Healthy | Retired | — | The Healthy cleanse enhancement was retired 2027-01-02 |
| Cursed | Partial | data/status_effects/high_hopes.json | Only gilded burden has the curse tag |
| Hungry, savoring, bored, excited, divine shield, uptight, queasy, stun, poisoned | Not started | — | — |

## Heroes, relics, spells and systems

Of 41 items, 6 are built, 14 partly built, 21 not started and none clash. Hero identities (powers, passives, Monk Frog) and the card-mechanic ideas are the largest unbuilt area.

| Item | Status | Code ref | Note |
| --- | --- | --- | --- |
| Angry Bull hero | Partial | data/heroes/tamer.json | Starting deck and 22 exclusive stalls; no hero power or passive |
| Bull: +1 action per health lost | Not started | — | Plays fixed at 1 per turn |
| Fat Cat hero | Partial | data/heroes/hustler.json | Generic starting deck; feng shui built (Bright Star +1 / Dark Star −1 Fulfillment on one slot each per Night, 2027-01-01); no luck or gambling |
| Fat Cat: random prices | Partial | src/systems/shop_system.gd | Random price offsets apply to every hero |
| Monk Frog hero | Not started | — | No hero file |
| Imperial hero (feng shui) | Partial | src/hero_mechanics/feng_shui_mechanic.gd | Feng shui went to the Hustler (a good and a bad spot each Night, 2027-01-01); no quadrants |
| Relic: negative effect gives +1 fun | Not started | — | Idea; not built |
| Relic: leaked units return once | Not started | — | Idea; not built |
| Relic: midnight comes earlier | Built | data/relics/midnight_bell.json | Midnight at 50% |
| Relic: gourd | Partial | data/relics/gourd.json | Double restock once per level |
| Relics: restock buffs | Partial | data/relics/vine_basket.json | Draws 1 card on the first Restock each turn (was +1 play, reworked 2026-12-28); no instant first restock |
| Relics: add a monster | Partial | data/relics/parade_scroll.json data/relics/parade_offering.json | Chosen beast queued each level; beasts +2 interact |
| Relic: lucky cat / luck | Partial | data/relics/money_toad.json data/relics/beckoning_cat.json | Money Toad (Jin Chan): guests within 1 tile who are 1 Coin short of a Fee get 1 Coin; Beckoning Cat: +1 Coin on Arrive; no luck stat |
| Other relic ideas (about 25) | Not started | — | Shadow merchant, fountain, exile gate, swords… |
| Hero powers (6 ideas) | Not started | src/hero_mechanics/hero_mechanic.gd | No hero power (an active ability) yet; hero mechanics (always-on rules) are built, and the Hustler's feng shui uses one |
| Spell: food stalls grant fun | Not started | — | — |
| Spell: on-serve effect to all, then shut down | Not started | — | — |
| Spell: upgrade a random stall in hand | Partial | data/spells/roof_raising.json | Upgrades a targeted board stall instead |
| Spell: transform a stall into another | Not started | — | — |
| Cards usable two ways | Not started | — | — |
| Temporary changes become permanent | Partial | data/skills/mochi_permanent_growth.json | One stall only |
| Permanent stat changes | Partial | src/instances/relic_instance.gd | Limited cases |
| Instant tag | Not started | — | — |
| Summon tag | Partial | src/skill_effects/summon_guest_effect.gd | Effect exists; no card tag |
| Deck boost (StS2 soul) | Not started | — | — |
| Missions | Not started | — | — |
| Card flow: Hearthstone-style hand | Built | src/systems/deck_system.gd | Design updated to match code |
| Map: wider path in act 2 | Partial | data/runs/standard_run.json src/board/board.gd | Per-act `active_lanes` opens 2 or 3 snake lanes; only Act 1 (1 lane) exists |
| Map: adjacency | Built | src/board/board.gd src/skills/area_of_effect.gd | Adjacency (neighbouring stalls) is left/right in the same lane only; no cross-lane or diagonal. Areas and auras ("within N tiles") use the grid radius instead: every cell within Chebyshev distance N of the source's own cell, across lanes (Pern Jie 2026-12-30) |
| Map: stall movement | Not started | — | — |
| Map: multiple paths | Partial | src/board/board.gd | One snake route over up to 3 terraced lanes of 6 slots; Act 1 uses 1 lane |
| RNG: free rerolls from monsters | Not started | src/systems/shop_system.gd | Rerolls are paid and escalate |
| RNG: more shop options | Not started | src/systems/shop_system.gd | Fixed offer count |
| RNG: shop weighting or ban | Partial | src/systems/shop_system.gd | Rarity weights; no ban |
| RNG: shrine that sells blessings | Not started | — | Shrines exist only as stalls |
| UI: shrink unit at stall front | Partial | src/entities/guest/guest.gd | Shrinks only on exit or ascend |
| UI: progress circle per interaction | Not started | — | — |
| UI: money at top | Built | src/game/game.gd | Tokens label in top bar |
| UI: floating fulfilled text | Built | src/animation/floating_text_animation.gd | “+N need” text |
| UI: buffs green, debuffs purple | Built | src/entities/stall/stall.gd | Design updated to match code |
| Content volume vs StS and TFT targets | Not started | data/ | Bull 22 stalls; 2 neutral, 4 spells, 7 relics |

## In code but not in the design doc

These 40 items exist in tofu3 with no matching entry in the Design tab. Add the ones you mean to keep to the Design tab, so it stays the full list.

| Item | Type | What it does | Where |
| --- | --- | --- | --- |
| Smelly Tofu (`smelly_tofu`) | Stall, common, food | Aura: smelly (-1 Fulfillment) on nearby stalls | data/stalls/tamer/common/ |
| Spicy Skewers (`spicy_skewers`) | Stall, common, food | Serve: 2 numb | data/stalls/tamer/common/ |
| Pickles (`pickles`) | Stall, common, food | Restock: adds a Kappa to the beast queue | data/stalls/tamer/common/ |
| Candied Fruit (`candied_fruit`) | Stall, epic, food | Fulfils the rest of food if 50% or more is done | data/stalls/tamer/epic/ |
| Moon Terrace (`moon_terrace`) | Stall, epic, joy | After midnight: moonlit aura on nearby stalls | data/stalls/tamer/epic/ |
| Spirit Medium (`spirit_medium`) | Stall, epic, joy | Serve: Trance | data/stalls/tamer/epic/ |
| Parade Deck (`parade_deck`) | Stall, rare, joy | +1 Fulfillment per beast each turn | data/stalls/tamer/rare/ |
| Silk market | Stall, rare, joy | Midnight: switches to food | data/stalls/tamer/rare/ |
| Pufferfish (`pufferfish`) | Stall, rare, food | Banishes the guest when stock runs out | data/stalls/tamer/rare/ |
| Barley Tea (`barley_tea`), Stone Stacking (`stone_stacking`) | Stall, starter | No skill; not in the shop | data/stalls/neutral/common/ |
| Kappa | Beast | Steals 1 money on encounter | data/guests/kappa.json |
| Hungry Traveler (`hungry_traveler`) | Guest, tier 1 | Food 3, money 3. When this passes a Restocking Food stall, +1 Food need (every pass, fed or not) | data/guests/ |
| Playful Child (`playful_child`) | Guest, tier 1 | Joy 3, money 3. After this is served, it skips the next tile (1 Hopscotch per serve: +1 speed on its next move, uncapped) | data/guests/ |
| Pilgrim (`pilgrim`) | Guest, tier 1 | Food 3, joy 3, money 5. New stalls serve this with +1 Fulfillment (the stall's first serve since it was built; upgrades don't reset it; once per visit) | data/guests/ |
| Cat Lady | Guest, tier 2 | Summons a Cat on spawn | data/guests/ |
| Dancer | Guest, tier 2 | Ascend: 8 bewitched nearby | data/guests/ |
| Drunkard | Guest, tier 3 | Resets stall service timers on enter | data/guests/ |
| Ninja | Guest, tier 3 | Moves 2 tiles | data/guests/ |
| Tea Master (`tea_master`) | Guest, tier 4 | Ascends once exactly 2 needs are met | data/guests/ |
| Monkey King | Boss, tier 5 | Clones itself on fulfil | data/guests/ |
| Lost | Status | 25% chance to walk backwards (Tanuki) | data/status_effects/ |
| High Hopes (`high_hopes`) | Status | -1 reputation per stack on descend (Qilin) | data/status_effects/ |
| Trance (`trance`) | Status | Blocks stall entry; doubles beast benefits | data/status_effects/ |
| Refreshed | Status | Double fulfilment (Teahouse) | data/status_effects/ |
| Numb | Status | -1 food fulfilment | data/status_effects/ |
| Closed | Stall status | Blocks service and entry | data/status_effects/ |
| Smelly | Stall status | -1 Fulfillment | data/status_effects/ |
| Moonlit 1–3 | Stall status | +1 to +3 Fulfillment | data/status_effects/ |
| Weaver's Shuttle (`weavers_shuttle`) | Relic | +1 card play on turn 1 | data/relics/ |
| Money Toad (`money_toad`) | Relic | Guests within 1 tile who are 1 Coin short of a Fee get 1 Coin (the Jin Chan; replaced Lucky Frog 2026-12-31) | data/relics/ |
| Vine basket | Relic | First Restock each turn draws 1 card | data/relics/ |
| Parade Offering (`parade_offering`) | Relic | Beasts spawn with +2 interact need | data/relics/ |
| Parade Scroll (`parade_scroll`) | Relic | Pick 1 of 3 beasts; queued each level | data/relics/ |
| Delivery (`delivery`) | Spell | Restocks a product stall | data/spells/ |
| Blessing (`blessing`) | Spell | Fulfils 1 random need of a guest | data/spells/ |
| Bonus plays | Mechanic | Effects can raise plays per turn (Weaver's Shuttle) | grant_bonus_play effect |
| Fee check hook | Mechanic | Skills can change a guest's Coins right before a stall's Fee is checked (entry, another round; Fees only, never Oden's extra Coin; Money Toad) | on_pre_fee_check trigger |
| Card draw | Mechanic | Effects can draw cards (Vine Basket); hand limit and empty draw pile as the turn-start draw | draw_cards effect |
| Discover | Mechanic | Choose 1 of N | src/ui/overlays/discover_overlay.gd |
| Need-coverage guarantee | Shop | At least 1 food and 1 joy stall offered | shop_system.gd |
| Pre-enhanced offers | Shop | 5% of stalls come with an enhancement (hero's shop pool, by rarity) for +1 Jade | shop_system.gd |
| Stock colours, tier preview | UI | Stock label colour by level; right-click tier preview | src/ui/overlays/ |
| Data browser | Tool | Local web editor for the JSON data | tools/server.py |

## Design plans in the repo

Five of the six plans in docs/plans/ have shipped. The enhancements plan's system shipped; its content is superseded by the 2027-01-02 set (docs/guide-creating-enhancements.md).

| Plan | Date | Status | Summary |
| --- | --- | --- | --- |
| Shop slot separation | 2026-03-13 | Built | 3 stall slots + 1 extra slot. docs/shop-system.md was not updated |
| Enhancements design | 2026-03-13 | Built (system) | System and shop flow done; content superseded by the 2027-01-02 set |
| Data browser devtool | 2026-03-12 | Built | Python server and HTML table editor in tools/ |
| Unit card design | 2026-03-12 | Built | Cards for guests, bosses and beasts |
| Card display standardisation | 2026-03-10 | Built | CardDisplay replaced CardUI |
| Tier preview design | 2026-03-10 | Built | Right-click overlay showing tier details |

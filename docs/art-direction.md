# Art Direction

Tofu's look is **"Nighttime Minami Lane" in 2.5D Toon 3D**: a cozy, fun, accessible, stylized indie look. Minami Lane is the closest reference. The aim is Tofu's own charm, not a copy of it.

This doc is the reference for art, shaders and Godot implementation. World and folklore rules (handmade materials, no electric or industrial objects, no gore) live in `docs/design-doc.md` and still apply.

The spirit guest, the shared toon finish and the stall language are **locked baselines** (2026-12-25). See [Locked baselines](#locked-baselines).

## Style

- Toon-shaded 3D that reads like a charming illustrated 2D game with a little 3D depth.
- **Author for the 2.5D game view first.** Chunky simple forms, oversized hero props, bold emblems and crisp pips. Nothing thin or fussy that turns to noise when zoomed out.

### Edo night-market 2.5D toon finish (locked)

One shader language shared by spirits, stalls and the street:

- **Outline:** coloured, variable-weight sumi-ink brush line. Dark plum / sumi-ink, never pure black.
  - Heavier underneath and on shadow sides, lighter on lit crowns and top ridges, with gentle brush-weight modulation.
  - Spirits: rich dark sumi `#1e1634` on the underside and shadow side, warm-indigo / slate hairline `#524a82` on the lit crown.
  - Stalls: rich dark sumi under eaves and bases, lighter warm-slate hairline on lit top ridges.
- **Cel shading:** stepped, 2–3 bands. No realistic gradients or specular noise.
- **Watercolour pigment pooling:** a soft, slightly darker sumi-e pigment pool along the cel shadow terminator, plus a faint washi paper wash inside the shadow band only. Lit surfaces stay clean. This replaces comic halftone dots: no halftone.
- **Form shadow:** the shadow reads as a soft, rounded form shadow wrapping the volume. No hard vertical crease, kink or flat shadow slab.
- **Warm lantern rim-bleed:** warm amber / peach rim light on the lantern-facing edge, against cool twilight-indigo shadows.
- **Frosted washi glow:** subtle luminous, slightly translucent softness on spirit hems, like a paper lantern.
- Every element of the finish must stay readable at the 2.5D game view, not just in close-up.

## Camera

- Nearly front-on and slightly raised: orthographic or narrow FOV, tilted about **15–25° down**.
- Much closer to 2D than isometric. The grid must stay easy to read.
- The studies check everything at a **~20° 2.5D game view** at street distance (a spirit is about 210 px tall at 1280×800). Close-ups are a secondary check.

## Board layout: terraced market rows

- The market is a hillside festival street of up to **3 terraced rows**, with a stone retaining wall between terraces.
- Rows expand across bosses: a level starts with 1 row, a 2nd row opens after the first boss, and the market grows to at most 3 tiers.
- Each pavement has **one clean row of placement slots** along its back retaining wall.
- All stalls face the camera. No stall ever shows its back.
- Guests walk the pavement and step *under* the stall awnings to enter and browse, so nothing clips through a back wall.
- **Relics use the same placement slots as stalls.** There is no separate relic row.
- **No floating text labels on the board.** Stall state is shown on the stall itself (see [Diegetic progression](#diegetic-progression)); extra info appears on hover.
- Background river: optional and undecided. If one is drawn, it is backdrop only. Per the design doc, the river never appears on the board.

## Colour and lighting

| Role | Colour |
|---|---|
| Ambient and shadows | Velvety twilight indigo and warm plum. Never pitch-black, spooky or horror |
| Stall light | Warm golden-amber and honey-peach pools from each stall and awning |
| Festival accents | Soft vermilion red and muted jade/teal on banners, noren curtains and tiled roofs |
| Spirits | Luminous pastel moonlight colours: soft ice-blue, pale jade, lavender mist |
| Spirit face ink | Matte dark sumi-ink `#221a38` |

- The overall mood is a cozy twilight / dusk night market.
- Lantern light is how progress shows. Each stall casts its own warm pool, so building out the market literally warms and brightens the street.
- Spirits must stand out clearly against both the dark stone paths and the warm wooden stalls.
- Sparkles and motes never overlap a spirit's silhouette (face or crown).

### Midnight shift

When the in-game midnight trigger fires, the lighting changes slightly. It must stay subtle and never hurt readability:

- Ambient shadow cools to a deeper, starlit violet.
- Lantern pools get a little warmer and brighter.
- Faint spirit motes drift across the street.

## Characters

- **No shopkeepers on the board.** Heroes are the player's avatars only and never appear on the board.
- Follow the design-doc content rules: spirits are translucent, lantern-lit or creature-like. No corpses, skeletons or gore.

### Spirit guests: Basic Spirit Guest baseline (locked)

All guests are built from **one shared, cute floating spirit base**: a compact *yūrei* shroud (the refined "Form C").

**Silhouette**

- **Proportions:** compact chibi ratio, about **55% head, 45% flowing cloak**.
- **Crown:** clean, smooth and hat-ready, so modular headgear sits on it.
- **Shoulders:** a soft, organic shoulder-to-cloak curve. No narrow neck pinch, so it never reads as a cloth doll or Castform.
- **Hem:** **5 rounded, softly draped lobes** with shallow scallops between them. They hang down and slightly out, and ripple, sway and trail behind motion like silk or mist.
  - No pointed tips, tentacles, sideways fins, sharp V notches or stiff upturned flaps.
  - It is a *yūrei* shroud, not a stiff Western bedsheet ghost.
- **Arms:** stubby, rounded arms tucked at the upper cloak shoulders, so guests can hold props such as a sword, fan, food skewer or lantern. Seamless: no outline seams or rings at the roots. A plain blob with no features is too boring.
- **Body:** pastel ice-blue to lavender with the shared toon finish. No blush.

**Face**

- Built from **separate 3D child meshes**: thin curved shells that hug the head. Not a flat 2D decal or spritesheet.
- Features sit flush on the head from front, 3/4 and side: no clipping, no floating gaps.
- Minimal, flat, matte sumi-ink `#221a38`. No blush, no glossy eyeballs, no iris rings or crescents, no chunky lip rings, no tongue.
- **Open eyes:** medium, crisp, rounded vertical ovals, placed slightly wider apart and slightly lower on the head. Each has exactly **one tiny white highlight dot**, upper-left.
- Natural irregular blinking, gentle gaze-follow and a subtle face follow-through lag.

| State | Eyes | Mouth |
|---|---|---|
| Idle / floating | Open ovals | Small smile |
| Peeking | Open ovals | Small "o" |
| Happy / served | "^ ^" closed happy crescents | Cheerful open smile, at most a whisper of warm coral inside |

**Gameplay-zoom readability.** The thin strokes were thickened so expressions read at the 2.5D board zoom:

- "^ ^" arcs about 2.5× thicker (at least 3–4 solid pixels at game view).
- Idle smile about 2× thicker.
- Peeking "o" about 35–40% larger.
- Happy mouth about 30–35% larger.
- Open eyes were *not* enlarged. They already read at game zoom.

**Scale:** a spirit is about counter-to-eave height next to a stall (in the stall study, 1.33 units against a 3.49–3.62 unit T1 stall).

### Reuse and modularity

Every guest shares the one base spirit rig. Variety comes from:

- **Modular headgear and accessories:** solid, handmade folklore pieces layered on the base. Examples:
  - Samurai *kabuto* helmet and sword
  - Bamboo hat
  - Scholar hat
  - *Teru teru bōzu* red cord and bell
  - Fox or festival mask worn tilted
  - Floating *hitodama* wisp, for elites and bosses
- **Eye and colour variations** within the spirit palette.
- **Layered floating and shroud animations.**

**Shared animation:** layered, not whole-model rubber stretching. Anticipation and follow-through, head tilt into motion, hem ripple and trail, arms lift when happy. Reused by every guest:

- Float and bob
- Peek
- Turn to enter a stall
- Happy bounce when served
- Ascend (satisfied) and descend (left wanting)

### Midnight parade beasts

- Mythical beasts do **not** use the guest spirit template.
- Bigger, clearly animal silhouettes (ears, horns, tails), so a player can tell a parade beast from a regular guest at a glance.

## Stalls (locked baseline)

### Readability split

Two independent axes, so a player reads a stall's type at a glance:

| Axis | Shown by | Values |
|---|---|---|
| Product vs. Service | Architecture | Product: open serving counter. Service: open walk-in archway or stage |
| Food vs. Joy | Interior light and hero prop | Food: warm amber glow, steam, cooking props. Joy: festival accents, stage or craft props |

**Product stalls** (food, or stocked joy such as trinkets):

- Open front serving counter with visible goods.
- **5 diegetic stock pips** built into the front counter apron (recessed dark-wood housings, warm lit pips for remaining stock).
- Stock also shows in the goods: full counter trays, then half, then cleared.
- **Empty:** the counter clears, the interior dims noticeably and steam stops. "Out of stock" reads from across the street.

**Service stalls** (activities guests stay for):

- Open walk-in curtained archway or stage. No blocking counter.
- **3 diegetic occupancy/duration pips** along the wooden threshold.
- When active, the spirit guest is visibly inside. It stands inside the archway so it never covers the pips.
- **Empty:** no guest, and the stage rests at a softer idle glow.

**Interiors:**

- **Food:** warm amber glow, rising cel-shaded steam, oversized food and cooking props.
- **Joy:** festival accents (crimson-rose, jade, parchment) and stage or craft props.

### Reference stalls

| | Smelly Tofu Stand | Shadow Theatre |
|---|---|---|
| Type | Product / Food | Service / Joy |
| Roof | Sloped indigo-tile *yatai* roof | Upturned curved pavilion roof, crimson-lacquer and jade-teal trim |
| Front | Open counter, noren parted to the side pillars | Parted crimson-rose and cream curtains |
| Hero prop | Oversized charcoal wok with tofu cubes and a fan of bamboo skewers, counter trays, steam | Backlit parchment screen with animated sumi-ink qilin and spirit puppets |
| Pips | 5 in the counter apron | 3 on the stage threshold |
| T2 / T3 | Louvred smoke-cupola tier / pagoda crown | Double-eave pavilion / pagoda crown |

### 2.5D sightline rules

**Nothing may hang across a stall's hero prop in the 2.5D game view.** For all product stalls:

- **No full-width noren or drapes across the centre top opening.** Part noren into narrow side panels tucked against the left and right inner pillars, so the centre stays completely open from the elevated camera. A very shallow top valance trim is fine.
- **Lower the hero prop and pull it forward.** Lower the counter and griddle about 10–15% and nudge the hero prop toward the front opening.
- **Trim the front eave overhang** just enough that the full hero prop reads unobstructed.
- Steam and pips follow the lowered prop and counter.

In the study, the tofu counter dropped 0.13 units (about 12%), the wok moved 0.12 forward, and the front eave overhang went from 1.46 to 1.28.

### Diegetic progression

Tier, stock, occupancy and enhancements are all shown on the stall itself. Zero floating text labels on the board; extra info on hover.

**Tiers T1–T3: compact nested roof tiers**

| Tier | Roof |
|---|---|
| T1 | Single eave |
| T2 | Adds a compact second nested tier, carved fascia and gold ridge trim |
| T3 | Adds a compact third nested pagoda-crown tier, gold finials and richer accents |

- **Height caps:** about **+13% at T2** and **+26% at T3** over T1, so a stall never hides the terraced rows above it.

| Stall | T1 | T2 | T3 |
|---|---|---|---|
| Smelly Tofu Stand | 3.62 | 4.10 | 4.564 |
| Shadow Theatre | 3.49 | 3.97 | 4.38 |

**Enhancements: hanging eave lanterns**

- 0–2 small *chōchin* lanterns hang from the front eave hooks. They never clip the roof or counter. Bare hooks show at 0.
- Each lantern carries one bold, zoom-readable emblem on a dark backing. No text.

| Enhancement | Lantern | Emblem |
|---|---|---|
| Fresh | Cream-jade | Jade-gold leaf |
| Exotic | Amber-gold | Gold four-point star |

## UI

### Look

- Cards: warm, rounded parchment or cream with deep indigo ink and clean icons.
- **No tier, stock or capacity badges on the board.** The old badge pills are superseded by diegetic roof tiers, pips and lanterns. Details appear on hover.
- Overlays (deck view, guest queue, choice overlays) dim the screen with a clean night tint. Popups stay readable and the mood is not jarred.

### Layout requirements

These fix issues seen in the current UI screenshots:

| Requirement | Current issue |
|---|---|
| The hand sits in its own card tray below the lowest terrace and never covers placement slots | Hand cards cover most of the bottom row of stall slots |
| Stall state is diegetic, with no on-board badges or text labels; details on hover | The "T1" tier badge partly covers the "0/1" stock label |
| Overlay controls never overlap the UI underneath | In the shop's deck and guest popups, "Close" overlaps "View Deck" |

## Locked baselines

Locked on **2026-12-25**. The studies are standalone WebGL prototypes kept outside this repo. This doc is the ground truth for the Godot build.

| Baseline | Study | Covers |
|---|---|---|
| Basic Spirit Guest v3 | `tofu-spirit-v3.html` | Spirit silhouette, face, expressions, readability tuning, animation |
| Edo Night-Market 2.5D Toon Finish | Both studies | Outline, cel bands, pigment pooling, rim-bleed, washi glow |
| Product vs. Service Stall baseline | `tofu-stall-study.html` | Readability split, reference stalls, sightline rules, diegetic tiers, pips and lanterns |

## Open questions

- Is there a background river at all, and if so where does it sit in the frame?
- Exact hex values for the environment and stall palette. Only the spirit face ink and outline colours are fixed; the stall study's palette is the working reference.
- **Body proportion variants.** An earlier draft proposed 2–3 bases on one rig (standard; tall / stately for officials and elites; wide / chubby for guests with big needs). The locked baseline defines one compact base, so variants are undecided.
- Expressions beyond idle, peeking and happy (e.g. hungry, sleepy, stern) are not designed yet. They must follow the locked face rules.
- **Pip counts vs. game numbers.** The study uses a fixed 5 stock pips and 3 service pips, but stock (`restock_amount`) and capacity vary by stall and tier. Also undecided: whether service pips show occupancy, remaining duration, or both.
- **Bulk-service stalls** (the third operation model) have no architecture yet. They probably follow the service archway, but that isn't decided.
- **Enhancement lanterns.** The baseline shows up to 2 lanterns, but the code allows 1 enhancement per card. Emblems for enhancements other than Fresh and Exotic are not designed yet.

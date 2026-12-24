# Art Direction

Tofu's look is **"Nighttime Minami Lane" in 2.5D Toon 3D**: a cozy, fun, accessible, stylized indie look. Minami Lane is the closest reference. The aim is Tofu's own charm, not a copy of it.

This doc is the reference for art, shaders and Godot implementation. World and folklore rules (handmade materials, no electric or industrial objects, no gore) live in `docs/design-doc.md` and still apply.

## Style

- Toon-shaded 3D that reads like a charming illustrated 2D game with a little 3D depth.
- **Cel-shading:** clean 2–3 tone bands. No realistic gradients or specular noise.
- **Outlines:** soft and coloured, deep indigo or plum. Never harsh black.

## Camera

- Nearly front-on and slightly raised: orthographic or narrow FOV, tilted about **15–25° down**.
- Much closer to 2D than isometric. The grid must stay easy to read.

## Board layout: terraced market rows

- The market is a hillside festival street of up to **3 terraced rows**, with a stone retaining wall between terraces.
- Rows expand across bosses: a level starts with 1 row, a 2nd row opens after the first boss, and the market grows to at most 3 tiers.
- Each pavement has **one clean row of placement slots** along its back retaining wall.
- All stalls face the camera. No stall ever shows its back.
- Guests walk the pavement and step *under* the stall awnings to enter and browse, so nothing clips through a back wall.
- **Relics use the same placement slots as stalls.** There is no separate relic row.
- Background river: optional and undecided. If one is drawn, it is backdrop only. Per the design doc, the river never appears on the board.

## Colour and lighting

| Role | Colour |
|---|---|
| Ambient and shadows | Velvety twilight indigo and warm plum. Never pitch-black, spooky or horror |
| Stall light | Warm golden-amber and honey-peach pools from each stall and awning |
| Festival accents | Soft vermilion red and muted jade/teal on banners, noren curtains and tiled roofs |
| Spirits | Luminous pastel moonlight colours: soft ice-blue, pale jade, lavender mist |

- Lantern light is how progress shows. Each stall casts its own warm pool, so building out the market literally warms and brightens the street.
- Spirits must stand out clearly against both the dark stone paths and the warm wooden stalls.

### Midnight shift

When the in-game midnight trigger fires, the lighting changes slightly. It must stay subtle and never hurt readability:

- Ambient shadow cools to a deeper, starlit violet.
- Lantern pools get a little warmer and brighter.
- Faint spirit motes drift across the street.

## Characters

- **No shopkeepers on the board.** Heroes are the player's avatars only and never appear on the board.
- Follow the design-doc content rules: spirits are translucent, lantern-lit or creature-like. No corpses, skeletons or gore.

### Spirit guests: modular 3D toon system

All guests are built from **one shared, cute floating spirit base**:

- **Tail:** tapered and wispy, in the *yūrei* style. Not a Western sheet ghost with a scalloped bedsheet hem.
- **Body:** soft pastel gradient with cel shading.
- **Face:** interchangeable, expressive 2D face decals (hungry, delighted, sleepy, stern).
- **Arms:** stubby little arms, so guests can hold props such as a sword, fan, food skewer or lantern. A plain blob with no features is too boring.

**Body proportions:** 2–3 bases, all sharing one rig:

| Base | Used for |
|---|---|
| Standard | Most guests |
| Tall / stately | Officials, elites |
| Wide / chubby | Guests with big needs |

**Shared animation rig:** squash-and-stretch, reused by every base:

- Float and bob
- Turn to enter a stall
- Happy bounce when served
- Ascend (satisfied) and descend (left wanting)

**Accessories:** each unit layers solid, handmade folklore accessories on the base. Examples:

- Samurai *kabuto* helmet and sword
- Scholar hat
- *Teru teru bōzu* red cord and bell
- Festival mask worn tilted
- Floating *hitodama* wisp, for elites and bosses

### Midnight parade beasts

- Bigger, clearly animal silhouettes (ears, horns, tails), so a player can tell a parade beast from a regular guest at a glance.

## UI

### Look

- Cards: warm, rounded parchment or cream with deep indigo ink and clean icons.
- Stall badges for tier, stock and capacity are crisp pills that stay legible over warm lantern light.
- Overlays (deck view, guest queue, choice overlays) dim the screen with a clean night tint. Popups stay readable and the mood is not jarred.

### Layout requirements

These fix issues seen in the current UI screenshots:

| Requirement | Current issue |
|---|---|
| The hand sits in its own card tray below the lowest terrace and never covers placement slots | Hand cards cover most of the bottom row of stall slots |
| Stall badges never overlap each other | The "T1" tier badge partly covers the "0/1" stock label |
| Overlay controls never overlap the UI underneath | In the shop's deck and guest popups, "Close" overlaps "View Deck" |

## Open questions

- Is there a background river at all, and if so where does it sit in the frame?
- Exact hex values for the palette.

# Art Direction

Tofu's look is **"Nighttime Minami Lane" in 2.5D Toon 3D**: a cozy, fun, accessible, stylized indie look. Minami Lane is the closest reference. The aim is Tofu's own charm, not a copy of it.

This doc is the reference for art, shaders and Godot implementation. World and folklore rules (handmade materials, no electric or industrial objects, no gore) live in `docs/design-doc.md` and still apply.

The spirit guest, the shared toon finish, the stall language, the 3-lane terraced street and the cards & hand UI are **locked baselines** (2026-12-25). See [Locked baselines](#locked-baselines).

## Style

- Toon-shaded 3D that reads like a charming illustrated 2D game with a little 3D depth.
- **Author for the 2.5D game view first.** Chunky simple forms, oversized hero props, bold emblems and crisp pips. Nothing thin or fussy that turns to noise when zoomed out.

### Edo night-market 2.5D toon finish (locked)

One shader language shared by spirits, stalls and the street. The street and backdrop drop the outline (see [Foreground / background separation](#foreground--background-separation)):

- **Outline:** coloured, variable-weight sumi-ink brush line, on interactive gameplay elements only. Dark plum / sumi-ink, never pure black.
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
- Much closer to 2D than isometric. The lanes and placement slots must stay easy to read.
- The studies check everything at a **~20° 2.5D game view** at street distance (a spirit is about 210 px tall at 1280×800). Close-ups are a secondary check.
- **Reframe on lane unlock (1 → 2 → 3).** Early levels frame Lane 1 closer and cozier. The camera pulls back smoothly as Lanes 2 and 3 unlock, instead of a fixed 3-lane framing that leaves about two-thirds of the screen empty early on.
- Fitting the frame to any screen size: see [Screen sizes and aspect ratios](#screen-sizes-and-aspect-ratios).

## Board layout: terraced market rows

The market is a hillside festival street of up to **3 terraced rows, called Lanes 1–3**. Lane 1 is the lowest, front row; Lane 3 is the highest, back row.

- Lanes expand across bosses: a level starts with Lane 1, Lane 2 opens after the first boss, and the market grows to at most 3 lanes.
- **Stepped hillside amphitheatre.** Lane 1 sits lowest, just above the bottom HUD / card-hand safe zone. Lane 2 is raised behind it on a carved stone retaining wall. Lane 3 steps up above Lane 2, against the distant backdrop.
- **Terrace steps:** each vertical step is about **1.15–1.25× stall height** (look-dev: rise 4.4 ≈ 1.22× the 3.62 T1 tofu stall) and pushed back in Z (setback 4.65), so the rows sit close and cozy and stalls read larger.
  - The setback is tuned against the rise so that, even with every stall at T3, the tallest T3 finial on a lower lane stays **at least 8–14 px below** the next lane's front curb (and well below its walkway and counter / threshold pips) at the ~20° game view. Zero occlusion, without wasting the screen on bare walls.
  - The upper lane's walkway lip overhangs the wall below by about 0.25 on dark-timber brackets.
  - In the 3-lane look-dev this tightening made stalls about **19% larger** (a Lane 1 T1 stall went from 94 to 112 px tall at 1280×720). That is close to the ceiling for this layout: the locked T3 height, a front walkway, the ~20° pitch and the clearance rule together fix the minimum step. Bigger stalls would need a lower T3 cap, a narrower walkway or a smaller clearance.

### Two-zone terraces

Every lane terrace has two zones, back to front:

- **Back strip:** a slightly raised, darker stone terrace of large quiet slabs, against the retaining wall. The stalls and the empty inlaid slot pads sit here.
- **Front strip:** a clear **cobblestone pedestrian walkway** a small step down, in slightly lighter, warmer, still-muted slate-indigo flagstones, edged by a low stone curb. The seams are subtle and nothing is outlined.
- Spirit guests stroll along the walkway and step up to the stall fronts to browse.

### Slots and street kit

- Each lane's back strip has **one clean line of placement slots** along its retaining wall. **6 slots per lane** is the current default and stays configurable.
- **Snug slot pitch:** slots are 4.3 apart, so stalls read as a cozy, bustling *yatai* row rather than widely separated buildings. A T1 tofu stall's eaves are 3.77 wide and a Shadow Theatre's 4.61, so two adjacent theatres touch at the eave tips.
- **Modular street kit:** build the street from modular `.glb` pieces (`tools/blender/build_street.py` → `assets/models/street_*.glb`), so the slot count can change later without rebuilding one-off boards. The lane metrics live in one place in the kit and are exported with every piece.

| Piece | Contents |
|---|---|
| `street_lane_deck` | One slot-wide two-zone terrace segment; Lane 1 adds its riverside embankment |
| `street_slot_pad` | Inlaid stone placement pad with warm corner marks |
| `street_retaining_wall` | One slot-wide ashlar wall under the upper walkway lip, with timber brackets, stone-lantern niche, arched culvert and moss / ivy variants |
| `street_stairs` | Switchback stone stair flight with a corner stone lantern on either side |
| `street_entry_dock` | River-dock landing and steps under the market archway |
| `street_exit_moongate` | Circular stone moon gate, mist glow and incense brazier |
| `street_buffer_props` | Closed townhouse, bamboo, pine, crates and barrels, river pilings, moored sampan |
| `street_skyline` | Layered pagoda-roof, pine and hillside silhouette cards |

- **Empty slots** are diegetic inlaid stone pads with subtle warm corner marks that brighten on hover or drag. No harsh neon grid.

### Guest route: bottom-up ascending snake

One continuous route climbs the hillside, so guest flow is unmistakable:

- **Entry, bottom left of Lane 1:** a weathered **wooden river-dock landing** with steps rising out of the misty river, under a **curved-eave market archway** (*paifang*-inspired timber posts, blank plaque, bracket sets, upturned two-tier tiled roof, two warm hanging paper lanterns). Spirits visibly arrive off the river.
- **Lane 1 left → right**, then a **switchback stone staircase at the right end** up to Lane 2's walkway; **Lane 2 right → left**, then a staircase **at the left end** up to Lane 3; **Lane 3 left → right**.
- **Stairs:** carved stone flights with light treads over darker risers (so the steps read at game zoom), stone cheek walls, dark-timber handrails and a small corner stone lantern on the outer side. Only stairs between unlocked lanes show: none with 1 lane, the right flight with 2, both with 3.
- **Exit:** a **carved circular stone moon gate** (*yuedongmen*-inspired) with a soft pale-jade-to-warm-gold mist glow inside the opening and a small stone incense brazier beside it. It stands at the far end of the highest active lane: right end of Lane 1 (1 lane), left end of Lane 2 (2 lanes), right end of Lane 3 (3 lanes). Spirits turn off the walkway and fade into the glow.
- The route pieces are wayfinding backdrop: unoutlined and muted. Their only warm accents are the archway lanterns, the stair lanterns, the moon-gate glow and the brazier embers.

### Stalls and guests on the street

- All stalls face the camera. No stall ever shows its back.
- Guests stroll the front walkway along the snake route. They step up to a stall's front beside the counter to peek (clear of the pips), or enter a service stall's archway, so nothing clips through a back wall.
- **Relics use the same placement slots as stalls.** There is no separate relic row.
- **No floating text labels on the board.** Stall state is shown on the stall itself (see [Diegetic progression](#diegetic-progression)); extra info appears on hover.
- **Background river:** a calm atmospheric river edge below Lane 1, as backdrop only (see [Foreground / background separation](#foreground--background-separation)). Per the design doc, the river never appears on the board and is never gameplay.

## Screen sizes and aspect ratios

Agreed target for Godot 4.7+. `project.godot` uses `window/stretch/mode="canvas_items"` with `window/stretch/aspect="expand"` on a 1280×720 base. The Fit Safe Board camera, the capped hand width and outline scaling below come with the 3D street.

- **Stretch mode:** move `window/stretch/mode` from `"viewport"` to `"canvas_items"`, with `window/stretch/aspect="expand"`. 3D renders at native resolution, so sumi-ink outlines stay crisp at 1080p, 1440p and 4K. 16:10 and 21:9 screens get no black letterbox bars; they reveal extra scenic street and sky at the edges, which follows the [backdrop rules](#foreground--background-separation).
- **"Fit Safe Board" camera:** set the camera distance to `max(dist_for_width, dist_for_height)` against the bounds of the active lanes and slots, plus reserved safe margins for the top HUD and the bottom card hand. Recompute on window resize and on lane unlock, so every active stall and lane stays fully visible at any aspect ratio. Shift the vertical framing so the lanes sit in the playable window between the floating Top HUD and the card hand.
  - The bounds run from the T3 finial height down to the curb, and horizontally just past the route pieces (entry archway, stairs, moon gate), with no extra padding.
  - The dock steps and river below Lane 1 may sit behind the card hand: they are backdrop.
- **Anchored HUD:** the top and corner HUD are pinned to viewport anchors. The bottom card hand has a capped max width, so it stays compact on ultrawides.
- **Resolution-independent outlines:** scale the `edo_outline.gdshader` outline thickness with viewport height, so sumi-ink lines look identical at 720p, 1080p, 1440p and 4K.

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

### Lighting: real Godot lights (Forward+)

The project renders with **Forward+** on PC (and later consoles); the Mobile renderer stays possible for phones. No web build.

- **Warm light is real Godot lights.** Every stall interior, hanging chōchin, route light (entry lanterns, stair tōrō, moon-gate glow, brazier) and relic firebox is an `OmniLight3D` made by `src/street3d/street_lights.gd`. The Edo shaders (`edo_toon`, `street_terrain`) turn every light that reaches them into banded toon pools in their `light()` function, so a stall's glow spills onto its neighbours, the walkway, the wall beside it, the spirits and their props automatically.
- **The cool moonlit base stays in the shaders.** Key direction, ambient, shadow tint, pigment pooling and rims are computed in `fragment()` and written as `EMISSION`; real lights add on top through `ALBEDO`.
- **Anything that glows adds a light.** A held lantern, a new stall or a relic just adds a `StreetLights.make(...)` child; nothing else needs wiring.
- **Shadows:** stall bodies cast shadows from their interior light on Forward+ only. Spirits never cast shadows (they're spirits). Lanterns and route lights are unshadowed.
- **Glow:** the environment blooms only HDR surfaces (glow threshold 1.05). Interiors, embers, chōchin paper and lit pips are lifted past it (`EdoMaterials.EMISSIVE_HDR`), so lanterns glow and pale spirits don't.
- **Light budget** (Mobile lights at most 8 omni lights per mesh): 1 interior light per stall + 1 per side's hanging lantern chain (0–2, however many lanterns it holds), 5 route lights, 1 per relic. Keep new lights inside this budget.

### Sky and backdrop: ukiyo-e

- **Bokashi sky** (`night_sky.gdshader`): a band of Prussian blue (*bero-ai*) across the top, graded quickly to a pale washi indigo, over a soft *beni*-rose town glow (deep plum at midnight), with a wandering printer's wipe edge and faint woodblock grain. Few stars.
- **Flat distance planes** (`street_haze.gdshader`): each skyline layer is one flat indigo / Prussian-blue tone, stepped by depth like separate colour blocks, with a wavy *kasumi* mist band across its feet.
- At the 3-lane game view only a strip of sky shows; the haze layers carry most of the print feel there.

### Foreground / background separation

The backdrop and anything non-interactable must never distract from play. Four rules, in priority order:

1. **Outline discipline.** Crisp variable-weight sumi-ink outlines go only on interactive gameplay elements: stalls, relics, enhancement lanterns and spirit guests. Non-interactable terrain and backdrop (retaining walls, cobblestones, route pieces, side props, river, distant skyline) get no outline, or only a very faint, low-contrast indigo seam.
2. **Cool, muted backdrop; warm, vibrant gameplay.** Hold all non-interactable terrain and backdrop inside a narrow, low-saturation cool indigo / plum value band. Bright warm amber, crimson-rose, jade and pale luminous white are reserved for stall interiors, pips, lanterns and spirits. The route's small lantern / glow accents are the only exception.
3. **Atmospheric river below Lane 1.** A calm, dark indigo mirror catching soft, blurred warm reflections of the Lane 1 stalls. No bright foam, fast ripples or anything that competes with the card hand below it.
4. **Atmospheric haze behind Lane 3.** Soft, misty dark-violet silhouettes of layered pagoda roofs, pines and hills, with faint, out-of-focus warm bokeh dots, so Lane 3's T3 roofs silhouette cleanly against it.

### Backdrop charm (muted, unoutlined)

Richness lives in quiet detail that never competes with the outlined stalls, pips, lanterns and spirits:

- **Retaining walls:**
  - Varied masonry relief (a few proud, rough-faced blocks).
  - Creeping night-moss and ivy draping over the stone lip of the walkway above.
  - Dark-timber brackets tucked under that overhang.
  - Dim recessed stone-lantern niches between stalls.
  - Small arched stone culverts at the wall foot behind empty pads.
- **Side buffers:** beyond the entry, stairs and exit, especially visible on 16:10 and 21:9, the periphery is framed by:
  - Dark-timber eaves and lattice shutters of quiet, closed neighbouring townhouses.
  - Silhouette bamboo and cloud-pruned pine clusters.
  - Stacked wooden crates and barrels beside the stair landings and the moon gate.
- **River:** dark wooden pilings and a quiet moored sampan tucked at the far left and right. The centre below the stalls stays clean for their blurred warm reflections above the card hand.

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
- **Layered floating and shroud animations.**

The body colour is **not** a per-guest variation. It stays the base ice-blue to lavender for every guest and is reserved for game state (rarity, status effects). Bosses are the exception: they are legends on a body of their own (see [Legends](#legends-bosses)), and each has a proper body colour of its own (`StreetModels.BOSS_COLORS`: the Tengu crimson, the Monkey King gold), stands 1.3 times a guest's size and may wear up to six props (`GuestProps.MAX_BOSS_PROPS`), so a boss reads as a boss at a glance (Pern Jie 2026-12-28: rarity affects gameplay less, so colour is better spent here). Parade-beast fallbacks still tint the body.

#### Guest props (variant rules)

Distinct enough to tell apart at a glance, still one family:

1. **Shared body by default.** Start from the same shroud, face rules, ink line and body colour. Change one only when it's key to who the guest is (see [Guest model best practices](#guest-model-best-practices)); later guest types may get their own body templates or colours.
2. **One silhouette hook.** Each guest has one big prop that identifies it from its black silhouette alone at the ~20° game view (a spirit is about 210 px tall).
3. **At most two props:** one on the crown, one in a hand (or held or worn on the body). A face prop that replaces the eyes doesn't count.
4. **Colour lives on the props.** Each guest's identity colour plus one warm accent sit on its props, chosen to stand out against the pale body.
5. **Chunky and handmade.** Folklore objects in the stall palette and toon finish, with the stall sumi outline. Props never cover the face and add at most about a quarter to the spirit's height.
6. **Head and hands only.** Nothing hangs off the hem: the cloak billows in the shader, so a hem prop would drift.
7. **No clipping in any pose.** Props sit on or tuck under each other (seams hide under a band), never through the body, the arms or each other, through idle, peek (both sides) and happy.

**How props are built.** Props are separate `.glb` files (`tools/blender/build_props.py` → `assets/models/prop_*.glb`) in the stall channel layout, parented at runtime to the spirit's anchors: `Anchor_Hat` (crown top, baked into `spirit_base.glb`) and `Anchor_Hand_R` / `Anchor_Hand_L` (stubby hand grips that `SpiritRig` adds to the arms). `assets/models/guest_props.json` says which props each guest wears, with an optional offset, rotation and scale per prop (the left hand mirrors the right-hand transform); `src/street3d/guest_props.gd` attaches them. A guest with no entry stays a plain spirit. A prop can carry a light: its `.glb` has an `Anchor_Light` empty, and a `light` block in its entry hangs one shadowless `StreetLights` lantern light (`PropLight`) there, one per guest at most, so it lights the guest, its props and whatever it walks past like any other street light. Hand anchors move with the hand but turn only a little with the arm (`SpiritRig.HAND_FOLLOW`), and an arm holding a prop eases toward a steady carrying pose (`HOLD_POSE`, `HOLD_BLEND`; a prop entry can override both with `"hold"` and `"hold_blend"`. A prop on `Anchor_Body` is held in front by both arms (`"hold_l"` gives the left arm its own pose), and `"shoulder_turn_deg"` brings both shoulders round toward the front so the stubs can meet, as for the Drunkard's gourd): it still floats, peeks and lifts, only less, so a long held prop never swings into the head or cloak. The free arm animates as before. A prop can also move parts of its own: in `build_props.py` a kit returns `{"kit", "light", "parts"}`, and each part becomes its own node in the `.glb`, built round its pivot (name them `Spin_*` or `Sway_*`; never end a node name in `-wheel`, `-col` and the like, which Godot's importer turns into physics nodes). An `"animate"` list in the prop's entry says how each part moves: `"type": "spin"` turns it round its `"axis"` at `"rate"` turns a second (the Playful Child's pinwheel), `"type": "sway"` swings it `"deg"` either way at `"rate"` swings a second (the Ninja's hood tails, the Lantern Bearer's tassel, the Matchmaker's loose thread, the Dancer's hanging blossoms), with an optional start `"phase"` so two parts don't move in step, and `"happy"` and `"moving"` speed multipliers. `SpiritRig` moves them every frame; keep sway small and slow, and check both ends of the swing for clipping. A guest can have **more than one form** (the Spider Lady's day and Midnight looks): its entry in `guest_props.json` is then an object of form name to props (`"day"` is the starting form), and `StreetGuest.form_animation()` changes form with a flourish: she squashes and spins once inside a puff of lavender mist (`src/street3d/form_puff.gd`), the props swap while the puff hides them, and the new form's moving parts unfold out of it with a small overshoot (`SpiritRig.prop_grow`). The form comes from the game: a `"set_form"` skill effect (the Spider Lady's Midnight: skill) sets `GuestInstance.form`, and the street view plays the change, or, for a guest still arriving (a late Spider Lady or a clone), simply builds it in its new form. A prop on the `face` anchor with `"eyes": true` is a set of eye shells built in the base eyes' own frame (`build_props.py` reuses `build_spirit.py`'s face wrap), which replaces the open eyes but keeps their gaze, blink and ink; the happy eyes stay the guest's own. Because props only ride anchors, improving the base mesh, face, animation or shader reaches every guest without touching their props.

| Guest | Crown | Hand | Identity colour |
|---|---|---|---|
| Drunkard (`drunkard`) | Nothing: one idea, carried in the hand | One big *hyōtan* lacquered gourd cradled in front of her at a relaxed tilt, the way you hold a heavy bottle: both paws angle in and hold its big bottom bulb, one at its side and one beneath it, and the neck leans toward her shoulder, clear of her face. To let the stubs reach in front she has one body override: both shoulders sit further round toward the front (`"shoulder_turn_deg"`); the arms keep their base size and shape. The gourd rides `Anchor_Body`, and each arm takes its own cradle pose (`"hold"`, `"hold_l"`, `"hold_blend"`): a smooth two-bulb outline in vermilion lacquer with a crisp white shine on each bulb, one gold cord tied at the waist, a honey-wood stopper in a black lacquer collar. (Story: the hyōtan sake flask of festival revellers. Built for the Apothecary, now the Peddler, who carries no prop.) | Vermilion and gold |
| Dancer | A Gion maiko's *wareshinobu* hair, sculpted as a few clean sections swept up and away from the face (no fringe) in deep blue-black, never true black: a soft hairline with a gentle point at the brow, a lifted front roll, side wings that frame the face down to cheek level, a swell at the nape, and a large bow-shaped split bun with a red *kanoko* band, three bold cream dots and a gold pin. Crisp blue-grey highlight strokes (separate geometry, so the edges stay sharp): a broken ring across the front roll, one along each wing, one across each bun lobe. Three bold silk-flower *hana-kanzashi* on her left with two short strands of two large blossoms beside the face | Open *maiogi* dance fan: pleated gold leaf with vermilion edge and root bands, black lacquer guards, gold rivet | Blue-black hair, plum-blossom pinks, vermilion and gold |
| Tea Master (`tea_master`) | A soft tea master's cap in sumi-black cloth (the cap Sen no Rikyu wears in his portraits): a snug lighter band, a smooth swell, and a broad, gently domed top where the cloth gathers in eight soft radiating folds to a small button. (A first try with pleats round the side looked jagged; a plain flat top looked like a pot lid) | Right paw: a round clay teapot (*dobin*) held by its arched bamboo handle (two nodes, cord wraps at the lugs), its spout pointing forward and a little in, the way you'd carry it (pointing out looked unnatural). Honey-amber glaze darkening to iron brown toward an unglazed clay foot, a pale shoulder ridge, a domed lid with a pale rim and a round knob, and a full spout with a rolled lip. (A tea-ceremony parasol and a matcha bowl were set aside as too obscure for most players; a steam wisp read as a white glove.) The free arm keeps the base animation | Sumi black, honey amber |
| Pilgrim (`pilgrim`) | A deep, peaked straw pilgrim's hat (*sugegasa*, as worn on the road to Ise or round Shikoku's 88 temples): steep at the point and flaring toward a bound rim, in fine bands of light and darker straw, with a small knob at the top. Saturated straw gold, because a paler straw turned pink under the night light. Deeper and paler than the Lantern Bearer's flat black jingasa. (A chin cord was left off: it would cross his face) | Left paw: a tall, square pilgrim's staff (*kongōzue*) planted out to his side and a little ahead, its top leaning in toward his shoulder and just clear of the brim (dead upright looked stiff), reaching from the ground to above his head, with a red cloth cover under its low pointed top and a brass bell on a short cord on the outer side that swings front to back as he walks (`Sway_Bell`). (A string of coins for his 5 Coins and a rice-ball bundle were set aside.) The free arm keeps the base animation | Straw gold, red cloth, brass |
| Cat Lady (`cat_lady`) | A cotton *tenugui* headscarf in persimmon (*kaki-shibu*) orange with a few large white shibori dots, tied over her head as Edo women wore one at work, with a soft folded edge along the brow and its two knotted corners standing up on top like cat ears: wide, thin, soft triangles leaning out, the same shape as her Cat's ears, so the two read as a pair. (Story: the Imado legend of the old woman whose cat asked her to make the first beckoning-cat figures. First tries: small knots near the middle read as horns, and many small dots read as a mushroom cap; indigo sank into the blue night street, so it went warm.) | Nothing: both arms keep the base animation. Her summoned Cat floats beside her (see Spirit critters) | Persimmon orange, white dots |
| Peddler (`peddler`) | Nothing | One idea, the travelling sellers who restocked Edo's stalls: a tall woven back basket (*shoikago*), tapered and leaning a little back, with darker woven bands and a rolled rim, piled high so the goods rise above his head and give him a shape from the front: a parcel wrapped in vermilion cloth (*furoshiki*) with a gold band and its corners tied in a knot on top (an earlier round bundle with a cream knot read as a fruit with a white dot), two daikon radishes with leafy tops (the leaves sway, `Sway_Leaves`), and a rolled straw mat leaning out to the other side. Two dark straps come over his shoulders and down his sides, clear of the face (over the front they framed his face like headphones). Both arms keep the base animation | Woven honey, vermilion, radish white |
| Elder (`elder`) | Bushy white brows, thick, their inner ends raised and their outer ends drooping past the corners of the eyes, so he looks gentle (inner ends lower looked stern) | Left paw: a bent wooden walking stick (warm, fairly light wood with two knots, thick enough to read on the street), held just under its crook, which hooks outward so it reads from the front; it leans out and down past the hem. On the face, three soft cream masses (lit a little from within so they stay white at night): a bushy moustache that starts just above the mouth and droops down past its corners (the mouth still shows below it), and a narrow, wispy sage's beard hanging from just under the mouth to a long soft point, swaying a few degrees from the chin (`Sway_Beard`). The beard starts just inside the body, so its top edge has no step and no ink line. (A wide beard was tried first: on this round face, a wide white shape under the small smile read as a giant grin.) (Story: the old sage of folk tales.) | Cream white, warm wood |
| Hungry Traveler (`hungry_traveler`) | Nothing | Right paw: a plum-black lacquer rice bowl with a vermilion inside, one vermilion band and a gold rim, holding a generous dome of plain white rice (self-lit so it stays white at night), softly lumpy all over so its outline reads as cooked rice, with a sprinkle of small, low-contrast grain marks lying flat on it (no separate grains), resting on the paw, nearly upright so the dome rises clearly above the rim. Left paw: a pair of lacquered chopsticks raised at an eager slant. Story: he has only plain rice and is looking for something to go with it | Black lacquer, vermilion, rice white |
| Lantern Bearer | Black-lacquer *jingasa* (the flat conical hat of Edo officials and night watchmen): gold rim and finial, gold *janome* crest on top | Tall *yumihari-chōchin* (bow lantern) on a bamboo grip: ribbed washi, black-lacquer caps with gold rings, raised vermilion crest, cord and vermilion tassel; carries its own light | Black lacquer, warm washi, vermilion and gold (the stall palette) |
| Ninja | A deep indigo stage-ninja hood (*zukin*; indigo, never true black) in matte cloth (the toon shader's `cloth` material: a soft terminator and no highlight band), with a few soft folds pulled toward the knot and a slightly flattened crown, wrapped over the whole head down to the shoulders, with one eye slit pulled up just under the eyes, so her eyes still carry every expression. A knot at the back with two tails streaming out to one side behind her, as if caught in the wind of her dash. (Story: the all-black ninja comes from kabuki, where black-clad stagehands counted as invisible.) Her arms trail low and back (`"hold"` on the hood entry sets both arms' pose) | Nothing | Deep indigo |
| Matchmaker (`matchmaker`, placeholder guest) | Nothing | A big wooden spool of bold red thread held level in front of her chest, her paws gripping its two honey-wood flanges from behind at the top corners: a few soft bands in the winding, one short loose end, and a small gold needle pushed through the thread. The spool rides `Anchor_Body` with both arms in their own pose and her shoulders a little forward (`"shoulder_turn_deg"`). A staff-sized needle was tried first: a needle is a thin line and vanished on the street. (Story: the red thread of fate that ties matched pairs. Built for the Seamstress, now the Tea Master, who carries no spool.) | Red and honey wood, gold accent |
| Playful Child (`playful_child`) | Nothing | A big paper pinwheel (*kazaguruma*, the festival toy) on a warm bamboo stick with two nodes, raised at a slant in her right paw as if running with it. Four pointed blades of folded paper, each straight along its trailing edge and scooping up toward its folded edge, which rolls over to show the paper's second colour (vermilion and cream, indigo and gold, gold and vermilion, jade and cream: a dark beside every bright, from the stall palette), round a big gold pin with a washer. A little self-lit so the colours stay bright at night; the wheel spins (see moving parts above) | Vermilion, indigo, gold, jade |
| Spider Lady (`spider_lady`, two forms) | Long, sleek blue-black hair parted in the middle, like the ghost women of the old tales (her Jorōgumo legend: "a beauty by day, the spider who feeds at night"): two long locks hang either side of her face down to the sash, the hair sits short and angled over the shoulders so her arms stay clear, and falls long down her back to soft rounded tips. Shallow strands run down from the part, with crisp shine strokes and one gold comb shaped as half a spider web (the day's one hint of what she is). The same hair in both forms | **Day:** a wide crimson obi wrapped all the way round her middle, sitting just under her arms (they rest against the body down to y 0.44 at the sides) with its lower edge flared so the cloak's sway stays inside it, one gold cord round it, and a puffed bow with two long ends tied at the back; her arms lift a little to stay clear of it (`"hold"`). **Midnight** (`"set_form"` in her Midnight: skill): the same obi, the bow become a round spider body behind her with gold bands like a jorōgumo's stripes, and eight jointed spider legs out from under the sash (four a side: a rounded thigh up to a high knee, a long shin down and out, a short foot to a small toe just off the ground, gold beads at the knee and ankle), the front pair reaching forward past her arm, each tapping gently on its own (`Sway_Leg_*`); her arms lift a little forward; her eyes turn sly (`prop_sly_eyes` on the `face` anchor). No fangs, hair or extra eyes. (First tries: a parasol by day was too far from legs to read as the same character; a bow on the chest read as a bra and a web on it as an emblem; short, thick arched legs read as hoops, not legs.) | Blue-black hair, crimson silk, gold |
| Tengu (`tengu`, boss, two forms) | A legend on the boss body (see [Legends](#legends-bosses)), crimson, with the fierce face. **Both forms:** a mountain monk's small black cap (*tokin*, the *yamabushi* cap Tengu wear in Edo prints): six-sided with soft creases and a flat top, standing up on the brow so it shows above the head from the front. (A rounder, lower cap with a pale cord read as a hole in the head) | **Both forms:** right paw: a feather fan (*hauchiwa*, the fan Tengu raise winds with) held up beside the head: nine broad cream feathers with brown tips spread in an arc over a gold boss, on a short lacquered handle. **Red form** (wants Joy; it arrives this way): a long red nose straight out from between the eyes, thick at the root and lifting a little to a rounded tip, and two small dark folded wings on its back, out at the shoulders, that flap (`Sway_Wing_*`). The wings come with its mountain monk's dress, laid on the boss body: a broad white collar whose lapels cross on the chest, left over right, into a dark sash, and the monk's six big white pom-poms (*bonten*) down the front in two rows (lit a little from within so they stay white at night). **Crow form** (wants Food, from `"set_form"` in its `tengu_shift` skills): the *karasu-tengu*, a different creature. Its body turns indigo-black with a cool blue sheen (`BOSS_COLORS` has a colour per form), big round gold eyes with dark rims and pupils (`prop_crow_eyes`, which also brings gold happy eyes, since ink ones vanish on the dark body), a big gold beak built into the face, a crest of feathers sweeping back from the brow in place of the cap, a fan of nape feathers, big wings folded high behind the shoulders so they frame its head from the front, its robe ending in layered feathers under the sash with tail feathers behind, feathered cuffs, and gold talons with dark claws gripping the same fan (`prop_crow_cuff_r` / `_l` ride the arms, `arm_r` / `arm_l`). The monk's collar, sash and pom-poms stay, and read white on the dark body. It changes form each time its need flips, inside a dusky puff with a burst of dark feathers (`StreetModels.FORM_PUFFS`, `FormPuff` style `"feathers"`). (Story: the red Tengu and the crow Tengu are the two kinds in the old tales; the hungry crow fits the Food form. A first try on the guest body read as a guest in a red coat, and a crow form that only swapped the nose for a beak was too subtle.) | Crimson body, sumi black, feather cream |
| Monkey King (`monkey_king`, boss) | A legend on the boss body (see [Legends](#legends-bosses)) in warm golden-brown fur, Son Gokū of *Journey to the West* (known in Edo from picture-book editions), an original design drawn from the novel. A big peach heart-shaped bare face filling most of the front of the head, from above the brows round both eyes to a point at the chin, its edge in soft scallops where the fur begins, lying on the head under the legends' ink face (`prop_mk_face`; the boss body's ink sits a hair off the head for it); big round ears standing out from the sides with peach insides; a tuft of fur on top; a thin gold circlet low on his brow with a gold jewel; and two long pheasant plumes sweeping up, out and back, banded brown and cream, that bob (`Sway_Plume_*`). (First tries: a small face patch under a bright gold head read as a helmet with a visor, and the gold fur read as full body armour; spots of fur over the head read as a pineapple; straight-up thin plumes read as an insect's antennae) | Right paw: his red staff with long gold ends, ringed with bands, held upright and leaning out (`prop_mk_staff`). On the body (`prop_mk_armor`): a red-lacquered breastplate with a gold rim and two round gold mirror plates, a gold collar and belt, a tiger-skin kilt with a pointed hem, and a long tail curling up behind him that sways (`Sway_Tail`). He arrives somersaulting down onto his golden cloud (`entry_animation` style `"cloud"`, `somersault_cloud.gd`); each clone pops out of a puff of golden hairs with one quick flip (`clone_animation`, `FormPuff` style `"hairs"`), as in the story where he blows on plucked hairs | Gold fur, peach face, lacquer red, tiger orange |
| Samurai | Crimson-lacquer *kabuto*: gold rim band, wide flared neck guard with gilded hem, turned-back side flaps, gold *kuwagata* horns and sun disc | Sheathed *katana*: crimson-lacquer scabbard, brass guard, gold fittings, indigo grip | Crimson and gold |

#### Guest model best practices

Lessons from the first guests (Samurai, Lantern Bearer, Dancer). These are habits that make a guest look good, not extra rules: guests vary a lot, so use judgment.

**Start from a story.**
- Root each guest in a historical, folk or mythical source, and ideally one that echoes its role in the game (the Dancer ascends; the lantern herald lights the way). Agree the inspiration and the approach before modelling.
- When the design copies a real object or hairstyle, work from a reference picture. If none is to hand, say so up front rather than guessing its shape.
- One idea per guest: the main prop comes from who the guest is. Supporting details stay quiet or get left out.

**Judge it where the player sees it.**
- Check the guest at game size on the street first, then close up. If it only reads when zoomed in, it doesn't read.
- Look at it from the front, three-quarter and side, and through idle, peek (both sides) and happy.
- Check colours under the real street lighting: warm lantern light and the cool night base shift colours (straw can turn pink, near-black can turn purple).

**Bold and simple, but finished.**
- Minimal isn't plain. Polish comes from clean, deliberate shapes and good proportions, not from more parts.
- Prefer a few large ornaments to many small ones. Beads, dots and tiny flowers vanish at game size; as a rough check, a detail smaller than a guest's eye won't read.
- One clear shape should still say who the guest is in silhouette.

**Things should sit where they belong.**
- Worn props rest on the body: hats sit on the head (on a pad or band if they need one), with no floating gaps, and held props sit in the hand.
- Hair is sculpted as a few rounded masses that frame the face, never one even shell over the head (that reads as a cap). Keep it above the eyes.
- Design each pose fresh: work out how this guest would naturally hold or wear its prop, rather than reusing an earlier guest's pose. Relaxed and slightly angled beats stiff and symmetrical.

**Colour and finish.**
- Use the stall palette and put a dark next to every bright part.
- Avoid pure black. Use a lifted dark (blue-black, plum-black, deep brown) so the toon shading can show the form.
- Make highlights, bands and painted stripes crisp: build them as their own thin shapes or along mesh edges. Colour painted across a surface blurs between vertices and looks like a smudge.

**Keep the family, by default.**
- Start from the shared body, face and body colour, and let props carry most of the identity: that keeps expressions readable and the guests looking like one family. This is a default, not a hard rule. A face or body element can change when it's key to who a guest is, and later guest types may get their own body templates or colours.

**Shared animation:** layered, not whole-model rubber stretching. Anticipation and follow-through, head tilt into motion, hem ripple and trail, arms lift when happy. Reused by every guest:

- Float and bob
- Peek
- Turn to enter a stall
- Happy bounce when served
- Ascend (satisfied) and descend (left wanting)

### Legends (bosses)

Guests are small wandering spirits; the bosses (the Tengu, the Monkey King) are **legends who visit the market**, the beings the spirits tell stories about (Pern Jie 2026-12-28). Edo picture scrolls of the night parade already mix shapeless wisps with fully formed yokai, so the two kinds share the street.

- **Same style, own body.** A legend keeps the guests' head, ink face style, painted shading, ink line and floating hem, so it still floats like everyone else, on a body of its own (`tools/blender/build_boss.py` -> `assets/models/boss_base.glb`, shared by every boss): a neck under the head, shoulders broader than the head, a robe about a third longer that stays solid down to a floating, glowing hem, and wide flared sleeves with real paws and thumbs that grip its props. It is the spirit rig with another form: `build_boss.py` runs `build_spirit.py`'s functions with the boss profile, and exports the rig values that differ (origin, shoulders, arm pivot, hand grip, hem tip) as glTF extras that `SpiritRig` reads, so blink, gaze, expressions, the cloak shader and props all work unchanged. `StreetModels.guest_scene()` picks it for every boss.
- **Fierce face.** The guests' ink eyes with their tops cut on a slant toward the nose (a glare), heavy brushed brows above them, and the guests' mouths a little bigger. Happy eyes and mouths stay the guests'.
- **Own entry.** A boss arrives on the spot where it will stand in an entry of its own (`StreetModels.ENTRIES`, `StreetGuest.entry_animation`, about 2 seconds, so play waits only that long; the skip and speed settings cover it), in place of the guests' rise from the river mist. The Tengu spins down out of a whirlwind of pale wind streaks and dark feathers (`src/street3d/whirlwind.gd`), lands with a little squash, and the wind flares out and blows away; the Monkey King somersaults down onto his golden cloud. A copy of a boss already on the street (the Monkey King's clone) gets a quick pop of its own instead (`clone_animation`). (A swoop in from the sky was set aside: an entry that travels across the street has more to fit around.)
- **Own colour, size and dress.** Each boss has its own body colour (`BOSS_COLORS`), stands 1.3 times a guest's size and may wear up to six props (`MAX_BOSS_PROPS`), on its arms too (`arm_r` / `arm_l` turn fully with the sleeve); its costume is props on the boss body (props that sit on it use `build_boss.on_body()`). A boss whose forms are different creatures can change colour with its form.

### Spirit critters (summoned tokens)

Summons (the Cat Lady's Cat first; a dog and a chicken are planned) are small floating spirit animals, about half a guest's height, built on their own shared body instead of the guest's (`tools/blender/build_critter.py` -> `assets/models/critter_<species>.glb`, driven by `CritterRig`).

- **Body:** a big round head with full cheeks and a small chest, flowing behind into one long ghostly wisp that trails and billows like the guests' hem, with nothing underneath. That trailing shape is what makes the guests read as spirits, so the critters share it. (A first try with a chubby loaf body and three small drips looked like a plush toy, not a spirit.) It floats with a bob and hops a little when happy; it never walks. A wave runs along the wisp from root to tip, rising and falling and growing toward the tip, so the tail swims like a ghost's (`edo_wisp_wave` in the spirit shaders; faster when happy or moving, 0 for guests).
- **Same family as the guests:** the same pastel body gradient (kept for rarity and status colours, so species read by shape, never by a coat colour), sumi ink, hem billow, and the guests' face shells, blink and gaze, scaled up a little for a younger, cuter face.
- **Cat:** the wisp is its tail: it curls up at the tip and sways like a cat's (a separate tail as well looked like two tails). Tall soft triangle ears with pink inner ears that twitch, perk forward when curious and fold back in a happy wiggle; a face designed for street size first in three marks: the guests' eyes as the strongest mark, one bold "w" mouth in the guests' smile line weight, and a small pink nose in the dip of the "w" so nose and mouth read as one shape (drawn whiskers crowded the small face); two front paws, the right one beckoning like a maneki-neko when happy.
- **Other species:** each adds only its own parts in `SPECIES` (ears, paws, face extras, and a separate `Part_Tail` only if its tail isn't the wisp, such as a chicken's tail feathers).
- **How it is built:** the body is a smooth union of ellipsoids and a tapered tube along the wisp's curve (a signed distance field), meshed by marching tetrahedra with the vertices relaxed and pulled onto the exact surface, and normals from the field's gradient, so the ink outline stays as clean as on the guests. Ears and paws are separate nodes (`Part_*`) in the guests' arm material; inner ears and the nose take the flat ink material with their own colour.

### Midnight parade beasts (locked 2026-12-29)

Beasts are neither guests nor spirits: they are the parade's glowing paper animals, like the lit washi floats of a festival parade, come alive. These rules are kept short on purpose, because the seven beasts differ a lot (the Akashita floats with no legs, the Hanzaki is long and low, Kappa come small and in groups, the Fox has nine tails).

1. **Own body:** not the guest template, and made as one piece so nothing looks stuck on.
2. **Paper lantern finish:** lit paper, outlined in the guests' own ink, so the beasts read as one family that belongs with the guests.
3. **True to its legend:** its own shape, face and way of moving, whether that's walking, crawling or floating.
4. **Readable when small:** a clear silhouette and the guests' own eyes (an ink oval with one catchlight, a happy arc when pleased), so the face is alive and cute rather than big and glassy. No mouth unless the legend needs one. Add a prop only if people would recognise it.
5. **Shares the guests' path:** it meets guests where they stand, faces the way it moves, and fits beside them without clipping.
6. **Alive in every frame:** some part always moves, and no joins open anywhere in the loop.

**Colours (agreed 2026-12-29).** Each beast has its own colour, taken from its legend, so no two look alike on the street. None is lavender, which the guests use.

- **Tanuki:** warm orange-brown.
- **Nine-Tailed Fox:** white with vermilion markings (ears and a bib, like Inari's shrine foxes), and gold-tipped tails.
- **Kappa:** leaf green with a pale belly, a dark green shell with a pale rim, a black mop of hair and a saucer of blue water on its head.
- **Qilin:** crimson, with a gold mane and hooves.
- **Baku:** a tapir's two-tone in rose: deep rose head, front and legs, a pale blush saddle over its back and rump, with gold whorls and plum tiger stripes (changed 2026-12-30: the first soft pink read as a pink pig on the street).
- **Hanzaki:** river blue, with dark spots.
- **Akashita:** a storm-charcoal cloud with a pale rim on each billow, a white face, gold horns and a bright red tongue (changed 2026-12-30/31: a pale cloud read as a sheep or a loaf, a dark face needed layered eyes to show, and black horns sank into the dark cloud).

**Worked example: the Tanuki.** A round raccoon dog on four legs, its tail curled up over its back so it fits beside a guest, with a dark eye mask, the guests' eyes and no prop (the folklore leaf was dropped; the shape carries it). It trots side-on along the guests' path on bending knees, with its tail swaying; its head looks the way it walks and turns to glance at the player now and then, blinks, and turns to the player with happy eyes when it gives a boon, and its tail bends along its length so the base never opens. A crowded tile gives it a little more room in the row. On the way, an upright version read as a person in a costume, separate pieces showed seams, a diagonal walk looked like crab-walking, big eyes with two white circles looked alien, and a head tilted to one side looked unnatural.

**Build and run.** `tools/blender/build_beast.py` (one `Beast` subclass per species: shapes, markings, rig pivots), the shaders `assets/shaders/beast_paper.gdshader` and `beast_walk.gdshaderinc` (the ink is the guests' own, `edo_outline.gdshader` in its beast mode), and `src/street3d/beast_rig.gd`, which StreetGuest uses for any beast listed in `StreetModels.BEASTS` (the others keep the guest body in the "beast" look until they have one). The rig and walk shader are built around a four-legged walker; a beast that moves differently gets its own motion rather than bending this one to fit. A beast can have several tails (the Fox's nine ripple one after another) and its own tail swing, and gets room on a crowded tile for its own length. The eyes are flat ink ovals laid on the head (`Eyes`, with their catchlights) and happy arcs (`HappyEyes`), separate meshes that BeastRig swaps when the beast is happy; the walk shader turns the head for glances and squashes the eyes for blinks (UV2 marks the face; see `build_beast.py`). **Nine-Tailed Fox:** nine bushy teardrop brushes (a narrow stem, a full round body, a gold point that curls up, as in the old drawings) fanned over its back in four depth layers, so no two neighbours touch: each shows whole with its own ink line and sways in the fan on its own (`tail_flutter`), while the fan swings sideways as one. (Thin brushes sharing one root read as a spiky clump showing only tips.) **Qilin:** a little crimson dragon-deer on slender legs with gold hooves, a short snout, small branching gold antlers, a gold tuft on its tail, and a low mane of five small gold flame tongues rising from one crest down the middle of its neck. Each tongue burns on its own (part 7 in the walk shader): it stretches up and sinks back, a lick runs up it to its tip, and it streams back as the beast walks, so the mane reads as fire, not a sheet. The crest turns with the head only as much as the neck under it does, so it stays one piece when the head moves. (A curled mane read as a braid; locks in two rows, split between head and body, read as two parts; long thin flames read as spikes; tall tongues melted into one mass flapped like a sheet.) **Baku:** the dream-eater drawn as the tapir its name came to mean, carrying the leftover parts the old texts give it and the curls of its shrine carvings, so it reads as a sacred beast and not a pink elephant: a real tapir's two-tone (deep rose front, pale saddle whose edge slopes forward like a tapir's), a high round rump, small round ears, a droopy trunk with small ivory tusks curling up beside it, plum tiger stripes on its legs, an ox's tail ending in a curly tuft, and a carved gold whorl on each shoulder and haunch (as on Nikko's carvings). Whorls and stripes are laid on as their own crisp shapes (the `Markings` mesh, rigged like the body under them), because painted ones smudged. The trunk is its own part (8): it swings as the Baku ambles and lifts to sniff up the bad dream when it gives its boon. (A short trunk alone looked like a pink pig at street size; long forward tusks looked like an elephant's.) **Hanzaki:** the giant salamander of Yubara's river pool, which the village enshrined as a god. It stands on two short splayed legs to take less room, but leans well forward like a creature, not a person: a long back sloping evenly up to its head, bent arms held up in front with spread fingers (they swing on the front-leg pivots), and a broad spade-shaped salamander head pushed out ahead with puffy jowls, a pale chin, two nostrils and its eyes on little brow bumps on top. It is the one beast with a mouth, a wide grin round the snout that turns up at the jowls and opens at the front to a little pink, because a salamander is mostly its mouth. A wavy skin fold runs down each flank as on the real animal, and soft round spots in a gentler blue dot its back, crown and tail. Its whole body wriggles side to side in a wave as it walks (`wriggle`, with `wriggle_up` running the wave up its leaning body). It wears nothing: anything added should come from the legend itself. (On all fours it read as creepy; a round upright body with a flat head read as a stone and a person walking; dark irregular mottling looked diseased; a sacred rope round the neck read as a collar; the crown stacked on rounded shoulders read as a hump.) A pressed-in lip crease drew stray ink strokes, because the ink hull crosses into view in any hollow, so its body carries no ink where the surface curves inward (`ink_weight`). **Akashita:** the "red tongue" of Toriyama Sekien's picture book, a cloud over a sluice gate from which a mouth and tongue show and nothing more. It floats instead of walking (`hover`: no legs, a slow bob and rock): a dark storm cloud of round billows in mixed sizes, each with a pale rim so the shape shows on the night street, rolling up into a scroll curl at the back as in Edo cloud drawings. Each billow swells and settles on its own (`puffs` and `beast_billow`), so the cloud breathes rather than moving as a block. Out of its front peeks a little ram's head (our addition, so it has a face to read), sunk into the cloud: white, framed by cloud like a sheep's fleece, with the guests' eyes cut flat across the top and slanting toward the nose for a fierce look, gold horns that curl round its cheeks and sweep up and out, and its namesake, a long flat red tongue that comes out of its open mouth and hangs over its lip. The tongue is rigged like the Baku's trunk (part 8): it flaps softly as it floats and pokes out when it is happy. The horns and tongue are solid meshes of their own, finer than the body (the tongue is thin), so each horn comes out of the cloud with a clean edge, the tongue stays round, and the horn coils sit behind the face so it shows side-on. The cloud wears a softer finish and lighter ink than the other beasts (UV2 marks it). It is built 1.2 times the shared size (`SIZE`), because a low dark cloud was easy to miss beside a guest. **Kappa:** the river imp of Edo prints, a minor beast that Pickles brings to the Parade on every restock, so it is built small (a little over half a guest's height) and several walk the street at once. It stands on two stubby bent legs between a little person and a frog: hunched, its big head low and forward, short arms dangling in front, waddling low in short flat steps (`waddle`, `stride_swing`). Its signs are a scruffy black mop round a shallow saucer of blue water resting on its hair, a short yellow beak, and a solid domed shell of pressed-in plates with a thick pale rim. True to its legend it is polite: when it meets a guest it bows deeply from the hips (`bow`, set by BeastRig instead of the happy hop) and big drops fly from its dish (`splash`, part 9). The shell, beak, saucer, water and hair are meshes of their own. (Upright with arms at its sides it read as a person in a costume; crouched on all fours and hopping it read as a frog; a bowl sunk into the crown read as an opened skull; a flat white disc read as a cap; a painted shell read as part of the body; long locks over the eyes read as dreadlocks.) (A pale cloud read as a loaf or a sheep; a head out front read as an insect, then a dog once it had ears and a tail; pupils in white eyes made three layers that no other face has; many small balls read as grapes; a flat ink tongue vanished at street size, and a round one read as a red nose from the side; a mouth laid over the tongue flickered between the two colours; horns blended into the body smeared gold onto the puffs; a ring-shaped back curl read as a tail.) A crowded tile gives each beast room for its longer end on both sides, since it may face either way.

## Stalls (locked baseline)

### Readability split

Two independent axes, so a player reads a stall's type at a glance:

| Axis | Shown by | Values |
|---|---|---|
| Product vs. Service | Architecture | Product: open serving counter. Service: open walk-in archway or stage |
| Food vs. Joy | Interior light and hero prop | Food: warm amber glow, steam, cooking props. Joy: festival accents, stage or craft props |

**Product stalls** (food, or stocked joy such as trinkets):

- Open front serving counter with visible goods.
- **Stock markers** on the front counter apron: the shared slot markers count the real stock (see [Stall variant guidelines](#stall-variant-guidelines-agreed-2026-12-31), rules 7 and 8).
- Stock also shows in the goods: full counter trays, then half, then cleared.
- **Empty:** the counter clears, the interior dims noticeably and steam stops. "Out of stock" reads from across the street. While any stock is left it stays lit, easing only a little as the stock runs down (rule 13 below).

**Service stalls** (activities guests stay for):

- Open walk-in curtained archway or stage. No blocking counter.
- **Guest markers** on the threshold: the same shared slot markers count the guests inside against the capacity.
- When active, the spirit guest is visibly inside. It stands inside the archway so it never covers the pips.
- **Empty or part full:** fully lit, open for guests (rule 13 below). The puppet show plays while guests are inside.
- **Full:** the stage dims, as a product stall does when out of stock: no guest can come in until a place frees up.

**Interiors:**

- **Food:** warm amber glow, rising cel-shaded steam, oversized food and cooking props.
- **Joy:** festival accents (crimson-rose, jade, parchment) and stage or craft props.

### Reference stalls

| | Smelly Tofu | Shadow Theatre |
|---|---|---|
| Type | Product / Food | Service / Joy |
| Roof | Sloped indigo-tile *yatai* roof (in the game since 2026-12-31: the shared roof for the stall's need) | Upturned curved pavilion roof, crimson-lacquer and jade-teal trim (likewise) |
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

Superseded in the game on 2026-12-31 by the shared roofs by need (rules 3, 6 and 11 under [Stall variant guidelines](#stall-variant-guidelines-agreed-2026-12-31)): T3 is a full third layer as wide as the second, and every stall's front eave is at 2.66, so the heights below are the study's.

- **Height caps:** about **+13% at T2** and **+26% at T3** over T1, so a stall never hides the terraced rows above it.

| Stall | T1 | T2 | T3 |
|---|---|---|---|
| Smelly Tofu | 3.62 | 4.10 | 4.564 |
| Shadow Theatre | 3.49 | 3.97 | 4.38 |

**Enhancements: hanging eave lanterns** (agreed with the project owner, 2027-01-02)

- Small *chōchin* lanterns hang from the two front eave hooks, one lantern per enhancement on the stall (a Merge stacks each card's set, so a stall can hold 3 or more). Bare hooks show at 0.
  - **1–2:** one full-size lantern on each side hook, the first on the left, the second on the right.
  - **3–6:** they keep filling left and right in turn, each new one hanging directly below the last on its side, joined by a short cord (the upper lantern's tassel): a small chain of *chōchin*, at most 3 a side. All the stall's lanterns shrink a little with its longest chain (80% for chains of 2, 60% for chains of 3), so the chains end above the counter and clear of the guests in front. Each chain's top lantern hangs its cap where a full-size one does, so a smaller lantern never rises into the eave.
  - **7 and more:** both chains stay at 3, and each chain's bottom lantern carries a **gold tally bead** in place of its tassel's small bead: the slot markers' gold bead (rule 8) on a small disc of the marker bar's dark wood, so it stands out on amber paper. It means "more than shown", never an exact lower number. The stall hover lists every enhancement (copies folded: "Wholesale ×2").
- **They never clip.** One layout serves every stall from the shared hooks down, with no per-stall numbers. A chain only holds as many lanterns as fit clear of whatever stands under its hook, read from the stall body's own meshes (goods and moving parts in their rest pose), so a body that keeps something under a hook hangs fewer there: the Unagi's fan stands under its right hook, so it hangs one lantern there and the rest on the left, and shows the bead past 4. The roofs stay above the hooks (rule 3), the Imp floats above the roof, and every lantern stays inside its own half of the 4.3 slot (rule 11). A longer chain sways by less, so its bottom swings no further than a lone lantern's. Guests standing in front of a stall or peeking at its counter stay clear of the chains by their spirit's own outline; bosses are bigger, and a boss at the end of a front row can reach even a lone full-size lantern (as before the chains), as can long held props.
- **Light:** each side's chain casts one lantern light and one halo, in the middle of its paper, in its top lantern's colour, however many lanterns it holds, so the light budget is unchanged.
- Each lantern carries one bold, zoom-readable emblem on a dark backing. No text. Lantern *n* keeps its emblem wherever it hangs (`StreetStall.LANTERN_SCENES`), in the order the stall gained its enhancements.
- Code: `src/street3d/lantern_chain.gd` (the layout, pure numbers), `StreetStall` (builds it and reads the room under each hook), `StallMarkers.gold_bead` (the tally bead).

| Enhancement | Lantern | Emblem |
|---|---|---|
| Fresh | Cream-jade | Jade-gold leaf |
| Exotic | Amber-gold | Gold four-point star |

Only these two lanterns exist. The shipped enhancements (Bargain, Express, Grand, Wholesale, Cozy) have no lantern or emblem of their own yet, so lanterns alternate Fresh and Exotic by the order the stall gained its enhancements (the 1st, 3rd and 5th are Fresh, the 2nd, 4th and 6th Exotic), as the card charms do (`HanafudaCardAdapter.CHARM_EMBLEMS`). The colour therefore says nothing about which enhancement it is; the hover does. **Recommended next:** give each enhancement its own paper colour and emblem (a lantern `.glb` each from `tools/blender/build_lanterns.py`), and say which one in the enhancement's data (an `emblem` field, read by both the card charms and the 3D lanterns), so art is added without code that checks an enhancement's id. The emblems must still read at 60% size, so a bold silhouette, not a fine drawing.

### Stall variant guidelines (agreed 2026-12-31)

Most stalls still share two bodies (`StreetModels.STALL_KINDS`: every product stall is the Smelly Tofu, every service stall the Shadow Theatre); a stall with a model of its own is listed in `StreetModels.STALL_MODELS` (the Unagi, 2026-12-31; Ghost Stories, the Sumo Ring, Barley Tea, Stone Stacking, Hotpot, Teahouse and Footbath, 2027-01-01; Oden, 2027-01-02). These rules are for giving each stall its own look. Agreed with Pern Jie on 2026-12-31:

1. **Distinct at a glance.** Each stall looks different from the others at street size (a front-lane T1 stall is about 112 px tall at 1280x720).
2. **The main item is prominent.** What the stall sells or offers is the biggest, clearest thing on it, never hidden behind noren or under the eave (see the sightline rules above). One bold item, not a still life.
3. **The roof shows the tier and the need, and nothing else.** One, two or three roof layers, each as wide as the one before (T3 is a full third layer, not a small crown), plus gold trim, read the same way on every stall. The roof carries no vents, signs or flags. Each upper layer stands on an upper storey nearly as wide as itself, set down into the roof below, so the layers look stacked, never floating. The roof is its own model, chosen in the game by the stall's current need, whatever body the stall borrows (`StreetModels.STALL_ROOFS`, `StreetStall.set_need`; built by `tools/blender/build_stall_roofs.py` from `stall_roofs.py`): Hotpot borrows the service body but wears the Food roof, and Silk Market's roof changes when its need does. Nothing on a stall body may poke up through any roof: lantern hooks and front valances sit under the front eave (`stall_roofs.HOOK_Y`).
4. **An upgrade changes only the roof.** The main item stays the same at every tier, so the stall is always recognisable.
5. **Own outline, few shared parts.** Each stall gets its own outline and body. Only the roofs, the slot markers and the lantern hooks are shared, so tier, stock and enhancements read the same way everywhere and a fix to them reaches every stall.
6. **Each need has its own roof colour, the same on every stall of that need.** Food is a bright vermilion red on a gable roof, Joy a teal on a hip roof, and wild (a stall that serves any need, Paper Offerings) a pale pearl white on a gable roof. Gold is for tiers only, never a need's colour. Food and Joy are about equally bright in the game's evening light (Pern Jie, 2026-12-31: the red had looked too dark next to the blue); wild is lighter. The evening light shifts colours toward blue-violet, so the model's colours are authored warmer and judged in the running game, not in Blender. A new need gets its own colour, clearly different from those in use in hue and brightness, and never amber (it melts into the lantern glow) or the night sky's indigo-violet; adding one is a palette and a line in `stall_roofs.ROOFS`, a built roof model and a line in `StreetModels.STALL_ROOFS`. Rarity stays on card borders and guest bodies. Colour-blind players: Joy also differs by roof shape and wild by brightness; Food and Joy are no longer told apart by brightness, so a second cue below the eaves is still open, never on the roof (rule 3; proposed: smoke and a short noren for Food, a nobori banner for Joy).
7. **Slot markers count, and restocking shows on the stall.** The shared slot markers (`src/street3d/stall_markers.gd`) count the real stock or guests, one light each, against the stall's usual amount (restock amount or capacity): white for each one there, dark for each empty place. While a stall waits empty to restock, its places fill up again in dim amber, so it doesn't just look empty.
8. **Indicators scale past their usual limits.** Past 5, a gold bead stands for 5, as on an Edo abacus (*soroban*), in one row, gold first, 7 places wide, centred on the counter or threshold: every count up to 23 shows exactly (19 is three gold beads and four lights). From 24 the whole row is 7 gold beads, meaning "more than 23", never a lower number that looks exact. Enhancement lanterns must also keep working past their limit; they don't have to show an unlimited number, but they must handle it nicely: chains of up to 3 a side, then the same gold bead on each chain's bottom lantern for "more" (see [Enhancements: hanging eave lanterns](#stalls-locked-baseline)).
9. **The Pagoda just stacks.** One full roof layer per upgrade, with no height cap, every layer as wide as the last, so it never gets gradually skinnier: a tower that looks over the top is the joke. This is a deliberate exception to the terraced street's zero-occlusion rule.
10. **Every stall is the same height.** The front eave sits at the Smelly Tofu's height on every stall; only tier roofs rise above it. No stall gets its outline from being taller or lower (Ghost Stories can't rely on a tall room): each outline comes from its shape, front and main item.
11. **Every stall is the same width.** One counter width (half-width 1.6) and one roof width (half-width 1.9, depth 1.32 to -1.5) on the 4.3 slot, leaving a gap between neighbours for the side lanterns, which hang at the same place on every stall (`stall_roofs.STALL_*`). A stall is fitted by moving its parts, never by squashing it. This also keeps any roof fitting any body.
12. **Props only, nothing that could be mistaken for a guest.** A stall holds things, never a figure that looks alive (no faces, eyes or bodies standing in the stall), so an empty stall never looks occupied (Pern Jie, 2026-12-31). A figure may appear only as a flat picture, in a style unlike the guests': Ghost Stories' little ghost is an old picture-book print on the page of a giant book (bold ink outline, flat colour, a ruled frame, no shading or glow).
13. **One lighting rule: lit while a guest can use it, dim when not.** Every stall is lit while a guest could use it, and dims when it can't: a product stall out of stock (its markers then refill in dim amber), a service stall full, a crowd stall (Sumo Ring) mid-show. An empty or part-full service stall is fully lit, so an open stall never looks closed (Pern Jie, 2027-01-01). Dark means clearly dark at street size, at one shared level for every stall (`StreetStall.CLOSED_LEVEL`, the shaders' `closed`): the interior light turns down and the glowing panels, coals, puppet screen and book pages darken all over, to about half a lit stall's brightness. The slot markers and any guests inside keep their own light, so a full stall reads as dark with its guests standing out. It holds for borrowed bodies and stalls with their own model alike (`Street3DView._stall_usable`, `StreetStall.usable`). Whether one particular guest can use it (its need, the Fee) doesn't change the light.
14. **A service stall marks where its guests stand, and never places them one by one.** Its model has a `GuestArea` empty (half width `hw`, `hd` and `bow` in its custom properties, which export as glTF extras) behind the main item, and one shared rule (`src/street3d/guest_area.gd`) fits any number of guests into it, always in one line across it, never in rows. Inside a stall every guest is a little smaller than on the street, and smaller the more are in, on one curve for every stall: 0.70 + 0.20 × e^(-(n - 1) / 3), so 90% alone, 84% for 2, 80% for 3, 77% for 4, 74% for 6, levelling off at 70% so a crowd stays readable. They stand just touching at that size while the line has room, then closer, overlapping. Where they overlap, each guest steps a little further forward the further it is from the middle (at most `hd`), so the ones nearer the ends stand in front: each is covered on one side at most, the middle one shows between its neighbours, and no two overlapping guests stand at the same depth, so they never cut into each other. `bow` brings the line's ends forward, round a pot for instance. Everyone inside eases to their new place and size together when someone joins or leaves, and grows back to full size on the way out. Every service stall marks its area: the Shadow Theatre (and every stall that borrows it) and Ghost Stories at the front of the floor, so the screen and the book show above heads; the Sumo Ring across the top of its mound; Stone Stacking on the mat between its two stacks; the Hotpot behind its pot; the Teahouse along its bench; the Footbath in its tub, whose front rim hides the bottom of the guests so they soak, not float. A model that marks none gets a plain straight line at its `Anchor_Guest`. So a rule-breaking crowd still fits, with no per-stall code (Pern Jie 2027-01-01).

**Proposed, to test on the first stalls:**

- Every fifth Pagoda layer is gold, matching the gold pip, so a tall tower can still be counted.
- Each stall is drawn from a real Edo source (a soba stand, an eel grill, a kamishibai stage), saying what's our invention, as for the guests and beasts.

**Later:** a way to see what's behind a tall Pagoda (perhaps it fades on hover or while a card is dragged), what happens when it grows past the top of the screen, and keeping a very tall stack cheap to draw.

## UI

### Look

- Cards: see [Tall Hanafuda cards & hand UI](#tall-hanafuda-cards--hand-ui-locked).
- **Wording:** all UI and card text follows [the glossary](glossary.md) (Coins for guests, Jade for the player, Fee vs Price, locked terms).
- **No tier, stock or capacity badges on the board.** The old badge pills are superseded by diegetic roof tiers, pips and lanterns. Details appear on hover.
- Overlays (deck view, guest queue, choice overlays) dim the screen with a clean night tint. Popups stay readable and the mood is not jarred.

### Tall Hanafuda cards & hand UI (locked)

Locked on 2026-12-25. Every card and the hand follow this baseline.

**Proportions and art**

- Tall *hanafuda* rectangle, **5:8**.
- 2D woodblock / ink illustrations. A Stall or Relic card shows the same hero prop and palette as its 3D model on the street.
- **Drag to the street:** dragging a Stall or Relic card onto the street turns it into a 3D ghost preview on the hovered slot. Matching stalls on the board show a Merge glow.
  - The Godot look-dev already highlights every valid empty pad in perspective and pulses a `Merge → Tier N` cartouche over matching stalls below T3, with a shrunken 2D ghost card floating beside the cursor. The 3D ghost model is still to do.

**Fixed 3-zone grid**

Every card uses one strict vertical grid. Elements sit at identical Y positions on every card and nothing shifts between cards. No play-cost circles and no tabs sticking out of the top.

| Zone | Height | Contents |
|---|---|---|
| Illustration | Top ~55% | Full-bleed art inside the inner frame. Only the top-right hanging lantern-tag charms (enhancements) overlay it, matching the hanging lanterns on 3D stalls |
| Seam | Middle | A chamfered lacquer type cartouche centred on the art edge that reads plain `Stall`, `Relic` or `Spell` (every stall, Product or Service, reads `Stall`), a single-line serif title banner that never wraps (it shrinks to fit), and a double-hairline woodblock rule below the title |
| Info plate | Bottom ~35% | Fixed info plate. The whole card uses at most 2 text styles: title and plain body (bold body weight is allowed for numerals and keywords) |

On the 150 × 240 design grid: art field to y 128, with the fixed 44 × 12.5 type cartouche centred on that seam (one width for all three labels). Title centred at y 146.6, leaving at least 5 units of clear paper between the cartouche and the title's ascenders. Rule at y 156.5, plate from y 159, stat row at y 171. Stalls put their effect text at y 203; Relics and Spells centre theirs at y 194.

**Frames:** 3 unified frames. Every card has the same thick dark sumi-lacquer outer wrap (`#171014`, 7.5 units) and a coloured hairline inner frame (1.75 units).

| Frame | Inner rule | Plate | Title / body ink |
|---|---|---|---|
| Stall (shared by Product and Service) | Deep cinnabar lacquer `#A62C22` | Warm lantern-lit ivory `#F5E8CE` | Sumi `#1C1416` |
| Relic | Burnished antique bronze-gold `#CFA354` | Deep midnight-indigo lacquer `#1E1836` | Champagne-gold `#F0D28C` title, warm cream body |
| Spell | Smoky wisteria-plum `#6F4E7C` | Aged mulberry parchment `#EBE0D0` | Sumi `#1C1416` |

**Stall stat row:** 4 fixed slots, always in this order.

| Slot | Shows |
|---|---|
| 1 | Need and Fulfillment |
| 2 | Guest price, on a bronze coin |
| 3 | Stock (Product) or capacity (Service). Its icon (crate or guests) is the only place the card face tells Product from Service |
| 4 | Restock turns (Product) or service turns (Service) |

- Each slot is a crisp custom-drawn vector icon plus bold tabular numerals: Food bowl or Joy star, square-hole bronze coin, stock crate or capacity guests, hourglass.
- `*` marks a dynamic value (e.g. Shadow Puppets, Parade Deck).
- `—` marks a stall with no auto-restock (Paper Offerings).
- Bulk-service stalls (Sumo Ring) carry **Bulk.** as a bold keyword.

**Keywords:** **Instant.** is a bold keyword at the start of the description (Slay the Spire style). No corner badge.

**Hover and inspect**

- Hover lifts and scales the card and stacks uniform, minimal dark-lacquer boxes beside it. Each box has 1 bold gold header and 1 plain line: keywords, enhancements, and a Merge → Tier N preview.
- For stalls, the top box names the stall type: **Product Stall** ("Sells from stock; restocks on a timer.") or **Service Stall** ("Holds guests for several turns.").
- Flavour text and full T1–T3 scaling tables live only in right-click inspect and the deck view.

**Hand framing**

- The hand is a gently fanned arc tucked into the bottom HUD safe zone, over the dark-indigo river. No opaque dark bottom bar.
- Left: a tied-slip Deck stack. Right: the hanging bronze [End gong](#end-gong-locked).
- At 720p the resting cards are 113 px wide. They fan gently (1.2° tilt per card, 96 px spacing) across the open river between the Deck and the Gong. Each card's bottom sumi-lacquer wrap stays on screen, and the card tops stay clear of Lane 1's stalls and spirits. The hovered card grows to ~180 px and keeps a 16 px bottom margin.

#### Craft polish (locked)

These keep the cards unmistakably handmade Edo / pan-Asian hanafuda, never generic flat web UI:

1. **Hanafuda border and crisper corners.** Corners have a 4.5-unit radius, never bubbly 10 px rounding. A thick dark sumi-lacquer outer wrap with a faint top-lit sheen sits around a hairline inner frame in the frame colour. The inner frame also rules the bottom edge of the illustration field.
2. **Handmade surfaces.** The `assets/shaders/hanafuda_card.gdshader` canvas-item shader draws the frame from SDFs, so it stays crisp at any size and rotation. It adds:
   - procedural washi mulberry-paper grain (cloudy pulp plus long kozo fibres) on the art paper and plates
   - gentle lantern-lit edge warmth on Stall and Spell plates
   - a whisper-faint (~6.5%) embossed asanoha (hemp-leaf) lattice on the Relic indigo plate
   - a whisper-faint (~8%) cinnabar hanko seal tucked behind the Spell plate text. The seal is abstract strokes, not a real glyph.
   
   The blank art field is a recessed handmade sheet: warm honey paper for Stalls, cool dusk indigo for Relics, wisteria grey for Spells. It carries a centred `2D ART` placeholder label.
3. **Thematic typography.** Two self-contained OFL variable fonts live in `assets/fonts/`: Fraunces for titles and Source Sans 3 for body text and numerals. Both variable fonts default to an extreme instance (Fraunces: wght 900, opsz 9, WONK 1; Source Sans 3: wght 200), so every face is a `FontVariation` with explicit `variation_opentype` axes:

   | Use | Font | Axes |
   |---|---|---|
   | Title | Fraunces | wght 680, opsz 24, SOFT 60, WONK 0 |
   | Body | Source Sans 3 | wght 500 |
   | Bold keyword | Source Sans 3 | wght 700 |
   | Numerals | Source Sans 3 | wght 760 (tabular by default) |
4. **Lacquer flourishes:**
   - a chamfered (notched octagon) lacquer type cartouche with a hairline inner border, never a rounded pill
   - the double-hairline woodblock rule with tiny diamond terminals
   - 3–4 unit inner L-brackets in the bottom plate corners
   - top-right hanging lantern-tag charms with a tiny top ring and knot: Fresh is a jade tag with a gold leaf, Exotic an amber chochin with a gold four-point star
5. **Matching hover and HUD language.** The keyword stack uses uniform dark-lacquer boxes, each with a bold champagne-gold header and 1 plain warm-cream line. Boxes have a crisp sumi edge, an antique-bronze hairline and small chamfered corners. They are sized so every line fits, never clip, and sit beside the hovered card. The deck slip, Merge cartouche, mode toggle and the [Top HUD](#floating-top-hud-locked) charms, stamp and tooltips reuse the same chamfered cartouche.

#### Godot look-dev: `src/art_test/card_hand_sandbox.tscn`

Standalone, not part of the game flow. It embeds the locked street (`street_lanes_sandbox.tscn`) unmodified, with its debug HUD hidden. At runtime it switches the root window to `canvas_items` + `expand`, like the street sandbox, so text and vector art are rasterised at native resolution.

- **Hand Over Street:** the live 8-card fanned hand over the 3-lane street, with the tied-slip Deck (`14`) on the bottom-left river and the bronze `End` gong (calm aged bronze: a play is left) on the bottom-right. Hovering lifts and scales a card, parts its neighbours and shows its keyword stack. Dragging a Stall shows valid pads and Merge targets.
- **Card Anatomy Close-Up:** 5 representative cards at 1:1 on a dark sumi studio backdrop, with zone guides, an annotated legend and an enlarged hover preview with its keyword stack below. The 5 cards are Product with charms, Service with `*`, Relic, Spell, and Spell with **Instant.**
- Switch views with F6 or the top-right toggle.
- CLI flags (after `--`):
  - `--mode=hand|anatomy`
  - `--hover=N`: pre-hover card N
  - `--drag=N`: pre-drag card N onto its Merge target
  - `--shot=PATH.png`: freeze the street clock, settle, capture 1280×720 and quit
- To render screenshots: `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method forward_plus --resolution 1280x720 res://src/art_test/card_hand_sandbox.tscn -- --mode=hand --hover=0 --shot=/tmp/hand.png`
- Scripts shared with the live game (`src/ui/hanafuda/`):
  - `hanafuda_card.gd`: card grid and ink layer
  - `hanafuda_style.gd`: palette, fonts and cartouche helpers
  - `hanafuda_icons.gd`: vector icons and charms
  - `hanafuda_hand.gd`: fan, hover, parting and drag (cards keyed by id)
  - `hanafuda_tooltip_stack.gd`
  - `hanafuda_deck_stack.gd`
  - `hanafuda_gong.gd`
  - `hanafuda_top_hud.gd`, `hanafuda_hud_charm.gd`: the live game's floating Top HUD (with `TimeOfDayDial` and `SystemMenuButton` from `src/ui/components/`)
- Sandbox-only scripts (`src/art_test/`):
  - `hanafuda_drag_overlay.gd`
  - `hanafuda_anatomy.gd`
  - `hanafuda_mode_toggle.gd`
  - `hanafuda_cards.gd`: look-dev card specs, not game data
  - `street_market.gd`: the sandbox street's look-dev stall layout

### End gong (locked)

Locked on 2026-12-26; its lit state reads "nothing left to play" since 2027-01-02 ([open call 19](archetypes-and-themes.md#open-design-calls-living-checklist), was "every play spent"). The bottom-right hanging bronze gong ends the turn. Its disc carries one crisp Fraunces word, **End**, centred; there is no plays-left slip. The turn state reads Hearthstone-style, with zero text:

| State | When | Look |
|---|---|---|
| Playable | Player's action, a card in hand can still be played (the turn's legal actions, each at its own play cost: a play left, or a play that uses none, like a Pop-up's placement once the play is spent) | Calm, muted aged bronze that recedes while the player thinks. More than 1 play left (bonus plays from relics / effects): tiny glowing brass pips on the top beam, one per play. A normal 1-play turn, and a free play after the play is spent, show none |
| Done | Player's action, nothing left to play (every play spent with no free play in hand, or plays left with no card that can use them) | Warm lantern-gold / vermilion rim glow and halo with a gentle breathing pulse: "strike the gong!" |
| Market resolving | Any other phase | Dim and desaturated; the disc sways gently on its ropes (disabled look). Replaces the old phase label |

- States ease into each other; the gong only redraws every frame while it pulses, sways, strikes or blends.
- Hover warms a lantern halo; a click swings the disc and sends ripple rings out (not while resolving).
- The gong is clickable in every state; the game decides whether the turn may end (rules unchanged). Space also ends the turn.
- Fed by `CardHandDisplay.set_turn_state(plays_left, playable, can_act)` from `game.gd`: `DeckSystem.get_plays_left()` (the pips; a play that uses none doesn't lower it), `GameSession.has_playable_card()` (the legal-action rule, not waiting for a card still resolving, so the gong doesn't flash "done" mid-play) and `GameSession.is_player_turn()`. It is refreshed with the hand, including once a played card has resolved.

### Floating Top HUD (locked)

Locked on 2026-12-26. No full-width backing strip: separate lacquer pieces float over the street, so the ukiyo-e bokashi sky breathes across the top. Every piece is custom-drawn in the Hanafuda craft language (chamfered dark-lacquer tags, sumi edges, antique-bronze hairlines, Fraunces numerals) and anchored to the top of the viewport.

- **Top-left: charms.** Icon plus a crisp Fraunces number, no text labels. A small left reserve (72 px at 720p) is kept for a future Hero portrait medallion.
  - **Reputation:** a glowing vermilion shrine lantern (chochin) with lacquer caps and a cream crest. It flickers and the tag pulses vermilion when Reputation drops.
  - **Jade:** a carved deep-green jade teardrop with a bevel, cord hole and highlight: non-round and cool, unmistakable next to the round bronze guest Coins.
- **Top-centre: one compact row**, every piece centred on the charms' midline, so the sky above and around it stays open: `[time-of-day dial · Night 1 / 5 to Midnight] [spirit 6]`.
  - The **time-of-day dial** (`TimeOfDayDial`, `src/ui/components/time_of_day_dial.gd`): a small bronze-rimmed lacquer dial whose upper half is the night sky, dusk (vermilion, a sinking sun) at the left, Midnight (a full moon) at the top, dawn (a rising sun) at the right, with ticks and a cinnabar seal carrying the night number. A gold pointer sweeps from dusk to dawn and leaves a gold trace behind it; beside the dial, **Night N** over a small caption (**N to Midnight**, then **Midnight**).
  - The pointer is driven by `NightProgress.night_fraction()`: core arrivals carry it from dusk to Midnight (straight up exactly when the Midnight rule fires), then the core guests still left carry it on to dawn. It eases between positions; on `EventBus.midnight_reached` the dial pulses once, in step with the street's midnight shift. A new night snaps it back to dusk.
  - The caption's count is `TurnSystem.get_night_progress().guests_until_midnight()`: the core guests still queued minus the midnight threshold, `floor(initial core guests × midnight_threshold_fraction)`, from the same counts as the midnight rule. The arrival that brings it to 0 is the one that fires Midnight, so it never reads 0. The Midnight Bell's earlier threshold is set at level start, so its count starts at the early number (3 of 6).
  - The **Arriving** badge: a miniature spirit plus the guests still queued (`BoardSystem.guest_queue`). Clicking it toggles the guest queue overlay (also Tab).
  - No permanent Turn counter: hovering the dial shows **Night N · Turn N**, the exact guests until Midnight (or **Midnight active**) and what Midnight does.
  - The dial replaced the Night N stamp (moonlit at Midnight) and its crescent countdown charm, which had replaced a standalone Midnight badge and, before it, the Dusk → Midnight → Dawn Moon Arc. The same dial marks the Hub's Dawn and sweeps across the Dawn and Hub → Night transitions.
- **Top-right:** the boss notice (`HanafudaBossBadge`: a mini kōsatsu with a little roof, the boss's sumi-ink portrait, "Night N Boss" and its name; shown only on Nights before the boss's Night; hover for needs and ability, click for its card), then the **gear** (`SystemMenuButton`): neutral, non-diegetic slate system UI that opens the pause menu (Esc does too). The Hub has the same gear in the same corner.
- **Hover:** every piece shows the Hanafuda keyword-stack tooltip below it. Only the charms, the dial, the badges and the gear take the mouse; everything else lets clicks through.
- **Safe band:** the pieces fit a 56 px band (720 px reference, `SAFE_HEIGHT`), which the Fit Safe Board camera keeps clear of stalls and spirits. The sky behind it stays visible.

### Layout requirements

These fix issues seen in the current UI screenshots:

| Requirement | Current issue |
|---|---|
| The hand sits in the bottom HUD safe zone below the lowest terrace (Lane 1) and never covers placement slots | Hand cards cover most of the bottom row of stall slots |
| Stall state is diegetic, with no on-board badges or text labels; details on hover | The "T1" tier badge partly covers the "0/1" stock label |
| Overlay controls never overlap the UI underneath | In the shop's deck and guest popups, "Close" overlaps "View Deck" |

Safe margins, HUD anchoring and card-hand width across screen sizes: see [Screen sizes and aspect ratios](#screen-sizes-and-aspect-ratios).

## Locked baselines

Locked on **2026-12-25**. The `.html` studies are standalone WebGL prototypes kept outside this repo. This doc is the ground truth for the Godot build.

| Baseline | Study | Covers |
|---|---|---|
| Basic Spirit Guest v3 | `tofu-spirit-v3.html` | Spirit silhouette, face, expressions, readability tuning, animation |
| Edo Night-Market 2.5D Toon Finish | `tofu-spirit-v3.html`, `tofu-stall-study.html` | Outline, cel bands, pigment pooling, rim-bleed, washi glow |
| Product vs. Service Stall baseline | `tofu-stall-study.html` | Readability split, reference stalls, sightline rules, diegetic tiers, pips and lanterns |
| 3-Lane Terraced Street | `src/art_test/street_lanes_sandbox.tscn` | [Terraced layout](#board-layout-terraced-market-rows), [camera reframe](#camera), [foreground / background separation](#foreground--background-separation) |
| Tall Hanafuda Cards & Hand UI | `src/art_test/card_hand_sandbox.tscn` | [Card proportions, 3-zone grid, frames, stall stat row, keywords, hover and inspect, hand framing, craft polish](#tall-hanafuda-cards--hand-ui-locked) |
| Floating Top HUD & End gong (2026-12-26) | `scenes/game.tscn` (live game) | [Top HUD](#floating-top-hud-locked), [End gong](#end-gong-locked) |

## In-game build

The locked baselines run in the live game scene (`scenes/game.tscn`). The street kit and the
Hanafuda UI are shared modules, so the sandboxes and the game draw from the same code.

- **Street (`Street3DView`, `src/ui/street_3d_view.gd` + `.tscn`).** The live `BoardView`. It renders in the root viewport (no SubViewport), so it stays crisp under `canvas_items` + `expand` and picks with plain camera rays. It builds the street from `src/street3d/`:
  - `street_layout.gd`: the terraced geometry
  - `street_kit.gd`: the modular terraces, river, dock archway, stairs and moon gate
  - `street_stall.gd`: diegetic tiers, stock / occupancy and enhancement lanterns
  - `spirit_rig.gd`, `street_guest.gd`: the Basic Spirit Guest
  - `street_fx.gd`, `edo_materials.gd`, `street_camera.gd`
  - `street_lights.gd`: the real lantern / interior / route lights (see [Lighting](#lighting-real-godot-lights-forward))
- **Board mapping.** Act 1 opens 1 lane (6 slots). The other terraces are built but recede into the locked-lane mist. The Fit Safe Board camera frames only the open lanes, between the floating Top HUD's 56 px safe band and the 190 px hand zone (720 px reference). 2 and 3 lanes reframe from the same code.
- **Guests.** Spirits rise from the river at the dock archway and walk the walkway. They peek at Product counters, step under Service archways, and leave through the moon gate (or rise / sink in place). Feedback is short rising ink text: needs met, blocked, status changes. Hovering a spirit, stall or relic shows a keyword-style info box.
- **Midnight.** Lighting eases Dusk → Midnight on `EventBus.midnight_reached` and resets to Dusk every level.
- **Placement highlights.** Highlights are 3D quads on the slot pads (`assets/shaders/slot_highlight.gdshader`):
  - warm glow: valid empty slot
  - amber rings plus a `Merge → Tier N` cartouche: merge target
  - red: invalid hover
  - cyan: selected aura range

  Valid targets come from `GameSession.get_targets`.
- **Slot marks** (a hero's spots, `BoardView.show_slot_marks`). Each mark is a ground decal on the terrace under the pad plus a few GPU particles over it (`src/street3d/street_slot_marks.gd`; `src/street3d/slot_mark.gdshader`, `slot_mark_particles.gdshader`, `slot_mark_sprite.gdshader`), shown from the start of the Night. A stall covers its pad, and the gameplay camera sees the ground in front of a pad only as a thin band, so the decal spills past the pad, furthest in front (over the step onto the walkway), and most particles start on that band and the gaps beside the pad: the mark shows round the base of a built stall as well as on an empty pad. Everything is unshaded, additive or ground-darkening, writes no depth and uses no real light, so the stall's own lighting (lit while a guest can use it) is never touched. Only low-frequency shapes: the pad is seen at a grazing angle, so fine detail aliases. The look is keyed on the status id (`STYLES`; a status without an entry takes its effect type's):
  - Bright Star (good): the pad lit warm gold from underneath, brightest at its edge, the light breathing slowly and spilling onto the street round it; a few gold motes rise slowly from the pad's edge, swaying and softly twinkling. Part of the glow covers the moonlit ground, so it reads gold rather than a pink wash over the violet street
  - Dark Star (bad): a shadowy, deep teal-black pool creeping a little past the pad with a faint cold mist in it, thin cracks in the pad glowing faintly; small pale blue-green ghost fires (onibi) hover low over the pool, drifting lazily and flickering slowly. They stay over the pool and lean green: additive teal over the violet street turns a pale blue toward lavender, the guests' colour
- **Fallbacks (`src/street3d/street_models.gd`).** One lookup covers content without its own model:
  - stalls with a model of their own use it (`STALL_MODELS`, by stall id: the Unagi); the rest map by `operation_model` (`product` → Product Stall, `service` / `bulk_service` → Service Stall)
  - bosses are legends on the boss body (`boss_base.glb`), larger and in their own body colour (`BOSS_COLORS`); beasts are tinted, larger Basic Spirits
  - guest props come from `assets/models/guest_props.json` (see [Guest props](#guest-props-variant-rules)); guests without an entry are the plain spirit
  - relics share a procedural stone tōrō
- **Hand (`CardHandDisplay`, `src/ui/card_hand_display.gd`).** The Tall Hanafuda hand, Deck and gong, fed by live `CardInstance`s through `HanafudaCardAdapter`. The adapter maps real definition data: the stat row (`*` for dynamic 0 Fulfillment, `—` for no auto-restock), bold `Bulk.` / `Instant.`, enhancement charms, and the hover stack rows.
  - Cards play by drag-to-place or by click-card-then-click-target.
  - Right-click opens the tier / card preview.
  - Unplayable cards dim and lose their lantern rim.
  - The [End gong](#end-gong-locked) shows the turn state; the Deck shows the live draw pile.
- **Top HUD (`src/ui/hanafuda/hanafuda_top_hud.gd`, `HUD/TopHud` in `game.tscn`).** The [floating Top HUD](#floating-top-hud-locked), fed by `game.gd` from `GameManager`, `BoardSystem.guest_queue`, `TurnSystem.get_night_progress()` and `RunProgression.get_night_number()`.
- **Menu screens (`src/ui/screens/`, 2D, procedural).** Every screen sits on `ScreenRouter.create_backdrop(mood)` (the painted street until a 3D provider is registered) and builds its buttons, labels and panels with `OverlayTheme`:
  - **Title:** the dusk street under the curved-eave entrance archway (title on its plaque, two hanging lanterns); Start / Settings / Quit stacked in the archway's opening, below the lanterns.
  - **Hero Select:** dusk, no archway; lacquer hero cards (amber border when selected) over an indigo details panel.
  - **Between-Night Hub (interlude):** dawn, the street behind softened by a dark halo under the cloth; floating top-bar pieces (the time-of-day dial at dawn with **Dawn** / **Next: Night N**, Jade charm, Guests, gear); the Hero Station alcove upper-left (`HeroStationSlot`, hidden when the hero has no registered station); the woven indigo merchant's cloth bottom-centre with the offerings face-up as Tall Hanafuda cards (full face, effect text included), each with a small carved jade seal for its Jade price on the top-left corner, and a round Reroll token with its own jade seal pinned to the cloth's top-right corner; the deck stack bottom-left (live count; click for the deck view, which renders the deck as Tall Hanafuda cards and holds Remove Card); and the Next Night gong bottom-right (the End gong with a blank face, lit and breathing, "Next Night" on hover). The Guests popup is the **Guest Lineup** (`src/ui/guest_lineup/`): the Night's bag as real street spirits standing in a row on a misty river dock at night (one SubViewport and camera, a procedural set: plank dock, lantern poles with chōchin, mist bands, a far shore with pagoda roofs and lantern bokeh), each idling, one per guest type with a ×N badge, and under each a projected 2D strip (need pips, Coins, a vermilion Boss seal). Hover lifts a guest and shows its name; clicking one eases the camera in (~0.36 s, cubic ease-out) to frame it left of centre while the guest info panel slides in on the right, the guest turns to the camera and hops, and the rest falls under depth of field (`CameraAttributesPractical`; a dimming veil on `gl_compatibility`). Left / Right or A / D slide along the row; Esc or empty space zooms out, Esc again closes. On its Night the act's boss stands last, 1.22 times its street size, in a crimson glow (a light, a halo and a pool on the planks). Before that Night the Hub posts a **kōsatsu** (`KosatsuBoard`, `src/ui/boss_notice/`) upper-right: an Edo notice board with a small gabled roof and a tilted washi sheet carrying "Notice", the boss's sumi-ink portrait, its name and its data-driven warning (`boss_notice_key`, else "{name} arrives on Night {night}"); clicking it opens the same guest info panel as a modal (no 3D).
  - **Run End:** one screen; a win is a golden sunrise with subtle fireworks, a loss or abandoned run the dim ink-wash backdrop. The summary sits on a `WashiPanel` (`src/ui/overlays/washi_panel.gd`): fibred washi paper in a lacquer frame (vermilion with gold trim for a win, sumi-indigo with pewter trim otherwise) with sumi-ink text ("Dawn Breaks" / "Night Falls" / "Run Abandoned"). Summary only, no score.
- **Not yet designed (placeholders).** These keep their current look:
  - the Hero portrait medallion (the Top HUD keeps its space)
  - card 2D art windows
  - custom relic meshes, and per-stall meshes for every stall but the Unagi
  - guest props for every guest but the Samurai
  - enhancement emblems other than Fresh / Exotic: none of the 2027-01-02 set (Bargain, Express, Grand, Wholesale, Cozy) has its own yet, so card charms alternate Fresh and Exotic in the order gained, as the 3D eave lanterns do (`HanafudaCardAdapter.CHARM_EMBLEMS`, `StreetStall.LANTERN_SCENES`); a card draws at most 5 charms

## Open questions

- **Stall size vs. terrace rules.** The revised terraces give about +19% stall size in the 3-lane view (target was 30–40%). Going further means relaxing the T3 height cap, the walkway width or the 8–14 px finial clearance.
- **Route in real levels.** The snake route assumes one continuous path across all lanes. How it maps to the board's guest paths (`Path` / `Board`) is not designed yet.
- Exact hex values for the environment and stall palette. Only the spirit face ink and outline colours are fixed; the stall study's palette is the working reference.
- **Body proportion variants.** An earlier draft proposed 2–3 bases on one rig (standard; tall / stately for officials and elites; wide / chubby for guests with big needs). The locked baseline defines one compact base, so variants are undecided.
- Expressions beyond idle, peeking and happy (e.g. hungry, sleepy, stern) are not designed yet. They must follow the locked face rules.
- **Bulk-service stalls** (the third operation model) have no architecture yet. They probably follow the service archway, but that isn't decided.
- **Enhancement lanterns.** The five shipped enhancements have no lantern colour or emblem of their own yet (see [Enhancements: hanging eave lanterns](#stalls-locked-baseline)), and the Unagi's fan under its right hook limits it to 4 lanterns; moving the fan inward in a later model pass would give it the full 6.

## Changelog

- 2027-01-02: [End gong](#end-gong-locked): the lit state now means nothing is left to play, not just every play spent ([open call 19](archetypes-and-themes.md#open-design-calls-living-checklist), option B). A play that uses none (a Pop-up's placement) keeps it calm once the play is spent, and plays left with no card that can use them light it. States renamed Playable / Done; the feed line names `plays_used_this_turn`'s reader `DeckSystem.get_plays_left()` (was `cards_played_this_turn`).
- 2027-01-02: enhancement lanterns scale past 2 (agreed with the project owner): one per side hook for 1–2, chains of up to 3 a side below the hooks for 3–6 (smaller as they grow), and a gold tally bead on each chain's bottom lantern from 7; a chain holds only what fits clear of the stall body under its hook, and casts one light. Replaces the proposed eave cord of up to 5 with a tally knot.

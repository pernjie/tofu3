"""Oden (Product / Food) -> assets/models/stall_oden.glb

An Edo oden cart (yatai), the same size as every other stall and carrying no roof (the game puts
the Food roof on it). The main item sits in the middle of the counter: a big square copper pot
divided into compartments, simmering over a charcoal box, packed with big skewered oden (fat daikon
rounds, konnyaku triangles, boiled eggs, fish-cake tubes) in amber broth, with one soft curl of
steam (the game's "wisp" steam). It holds one Stock: full, the pot is packed (Griddle_Full) and a plate of skewers
waits on the counter (Counter_Full); spent, only a few pieces are left (Griddle_Half,
Counter_Half). Beside the pot a small jar of mustard with its spatula, and a wooden coin box,
because Oden stays open for guests who can pay an extra Coin (the stall's ability). Oden was sold
from night carts in late Edo, simmered and skewered, with mustard. Same node names as the Smelly
Tofu, so StreetStall drives it as a product stall.

Run: blender --background --factory-startup --python tools/blender/build_stall_oden.py [-- --out=PATH]
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import (  # noqa: E402
    MAT,
    Kit,
    col,
    empty,
    export_glb,
    kit_object,
    lerp,
    out_path,
    reset_scene,
)
from edo_stall_kit import PAL, pip_bar  # noqa: E402
from stall_roofs import STALL_COUNTER_HW, STALL_HOOK_X  # noqa: E402

# the Unagi's open frame: the posts stand back, and the long counter runs out in front of them
LIFT = 0.38
POST_X, POST_ZF, POST_ZB, BEAM_Y = 1.45, 0.25, -0.86, 2.18 + LIFT
COUNTER_TOP, COUNTER_FACE, COUNTER_BACK, COUNTER_HW = 0.8, 1.3, 0.5, STALL_COUNTER_HW
HOOKS = [(-STALL_HOOK_X, 2.26 + LIFT, 1.12), (STALL_HOOK_X, 2.26 + LIFT, 1.12)]
PIP_C = (0.0, 0.5, COUNTER_FACE)
TOP = COUNTER_TOP + 0.07
# the square pot on its charcoal box, centred on the counter: centre x/z, half width, half depth,
# the box's top (the pot's foot) and the pot's depth
POT = {"x": -0.08, "z": 0.84, "hw": 0.92, "hd": 0.44, "foot": TOP + 0.36, "h": 0.22}
BROTH_Y = POT["foot"] + POT["h"] - 0.03
# compartments: 3 across, 2 deep
CELLS = [(POT["x"] + (i - 1) * 0.6, POT["z"] + (j - 0.5) * 0.42) for j in range(2) for i in range(3)]
# the pieces are drawn big, so they read at street size over the pot's rim
S = 2.9

# a dark, well-used copper pot and deep amber broth, so the pale pieces stand out against them
COPPER = col("#6e3418")
COPPER_HI = col("#b8642c", 0.06)
BROTH = col("#a8601c", 0.2)
# each piece its own clear shape and colour: a fat pale-gold daikon drum, a soy-brown egg, a
# near-black konnyaku triangle, an orange fish-cake tube with dark toasted bands
DAIKON = col("#f8dc80", 0.2)
DAIKON_EDGE = col("#c89040")
KONNYAKU = col("#3a3034")
EGG = col("#b87a3a", 0.04)
CHIKUWA = col("#f08a38", 0.08)
CHIKUWA_DARK = col("#7a3818")
HANPEN = col("#f6e2a0", 0.14)
STICK = col("#d8b070")
MUSTARD = col("#f0c020", 0.12)
COIN = col("#f8c838", 0.34)
COIN_BOX = col("#d8963e")
COIN_BOX_DARK = col("#8a5424")
# one soft curl of steam from the middle of the pot (the game's "wisp" steam)
STEAM = [(POT["x"] + 0.1, BROTH_Y + 0.5, POT["z"] - 0.1)]


def frame(k):
    k.box((0, 0.07, -0.25), (1.62, 0.07, 0.72), PAL["cedarDark"], r=0.03)
    for x in (-POST_X, POST_X):
        for z in (POST_ZF, POST_ZB):
            k.box((x, BEAM_Y / 2 + 0.06, z), (0.1, BEAM_Y / 2 - 0.06, 0.1), PAL["cedarDark"], r=0.03)
            k.box((x, 0.18, z), (0.15, 0.05, 0.15), PAL["stone"], r=0.03)
        # a bracket from the front post out under the deep front eave
        k.tube([(x, 1.78 + LIFT, POST_ZF + 0.06), (x, 2.08 + LIFT, 0.72), (x, 2.2 + LIFT, 1.08)], PAL["cedar"], rx=0.05, ry=0.06,
               segs=8)
    for z in (POST_ZF, POST_ZB):
        k.box((0, BEAM_Y, z), (1.72, 0.1, 0.1), PAL["cedar"], r=0.03)
    k.box((0, 2.2 + LIFT, 1.04), (1.82, 0.06, 0.07), PAL["cedarDark"], r=0.025)
    for x in (-POST_X, POST_X):
        k.box((x, BEAM_Y, -0.3), (0.09, 0.09, 0.62), PAL["cedar"], r=0.03)
    for s in (-1, 1):
        hx, hy, hz = HOOKS[0 if s < 0 else 1]
        k.box((hx, hy, hz), (0.03, 0.05, 0.03), PAL["cedarDark"], r=0.012, ow=0.5)


def counter(k):
    """Long low counter standing out in front of the posts; its apron carries the shared pips."""
    zc, hd = (COUNTER_FACE + COUNTER_BACK) / 2, (COUNTER_FACE - COUNTER_BACK) / 2
    k.box((0, COUNTER_TOP / 2 + 0.07, zc), (COUNTER_HW - 0.04, COUNTER_TOP / 2 - 0.07, hd), PAL["cedarMid"], r=0.02)
    for x in (-COUNTER_HW + 0.06, -0.95, 0.95, COUNTER_HW - 0.06):
        k.box((x, COUNTER_TOP / 2 + 0.05, COUNTER_FACE), (0.045, COUNTER_TOP / 2 - 0.08, 0.02), PAL["cedarDark"],
              r=0.012)
    k.box((0, 0.2, COUNTER_FACE + 0.005), (COUNTER_HW - 0.04, 0.06, 0.03), PAL["cedarDark"], r=0.015)
    k.box((0, COUNTER_TOP + 0.03, zc + 0.02), (COUNTER_HW + 0.08, 0.04, hd + 0.05), PAL["hinoki"], r=0.025)


def interior(k):
    """The lamplit back wall, left plain so the pot and its skewers stand out against it."""
    amber_lo, amber_hi = (1.0, 0.6, 0.24), (1.0, 0.86, 0.52)

    def amber(p):
        t = min(max((p[1] - 0.2) / (2.0 + LIFT), 0.0), 1.0)
        return (lerp(amber_lo[0], amber_hi[0], t), lerp(amber_lo[1], amber_hi[1], t),
                lerp(amber_lo[2], amber_hi[2], t), 0.6)

    k.box((0, 1.13 + LIFT / 2, -0.82), (1.38, 1.0 + LIFT / 2, 0.035), col("#ffb04a", 0.9), mat=MAT["interior"], r=0.015,
          ow=0.3, color_fn=amber)
    for s in (-1, 1):
        k.box((s * 1.42, 1.13 + LIFT / 2, -0.3), (0.025, 1.0 + LIFT / 2, 0.55), PAL["cedar"], r=0.012)
    # a short indigo valance under the front beam: the centre stays open
    k.box((0, 2.12 + LIFT - 0.04, 0.32), (1.45, 0.05, 0.01), PAL["indigoCloth"], r=0.006, ow=0.6)


def charcoal_box(k):
    """A low wooden box under the pot, with glowing charcoal showing at its draught opening."""
    x, z, foot = POT["x"], POT["z"], POT["foot"]
    k.box((x, (TOP + foot) / 2, z), (POT["hw"] - 0.04, (foot - TOP) / 2, POT["hd"] - 0.04), PAL["cedarDark"], r=0.02)
    k.box((x, TOP + 0.09, z + POT["hd"] - 0.03), (0.3, 0.04, 0.02), col("#ff6a2a", 0.9), mat=MAT["hot"], r=0.015,
          ow=0.3)
    k.box((x, TOP + 0.09, z + POT["hd"] - 0.02), (0.34, 0.06, 0.008), PAL["ink"], r=0.015, ow=0.0)


def pot(k):
    """The square copper pot: a flared rim, the grid of dividers and the amber broth."""
    x, z, hw, hd, foot, h = POT["x"], POT["z"], POT["hw"], POT["hd"], POT["foot"], POT["h"]
    k.box((x, foot + h / 2, z), (hw, h / 2, hd), COPPER, r=0.025)
    for dz in (-1, 1):
        k.box((x, foot + h + 0.01, z + dz * (hd + 0.01)), (hw + 0.03, 0.014, 0.03), COPPER_HI, r=0.01)
    for dx in (-1, 1):
        k.box((x + dx * (hw + 0.01), foot + h + 0.01, z), (0.03, 0.014, hd + 0.03), COPPER_HI, r=0.01)
    k.box((x, BROTH_Y, z), (hw - 0.03, 0.01, hd - 0.03), BROTH, r=0.004, ow=0.2)
    for dx in (-0.3, 0.3):
        k.box((x + dx, BROTH_Y + 0.015, z), (0.012, 0.03, hd - 0.03), COPPER_HI, r=0.004, ow=0.3)
    k.box((x, BROTH_Y + 0.015, z), (hw - 0.03, 0.03, 0.012), COPPER_HI, r=0.004, ow=0.3)


def stick(k, base, tilt, length=0.5):
    """A bamboo skewer rising from a piece, leaning toward the street."""
    x, y, z = base
    k.tube([(x, y - 0.04, z), (x + tilt[0] * length, y + length * 0.9, z + tilt[1] * length)], STICK, rx=0.018,
           ry=0.018, segs=5, ow=0.0)


def piece(k, kind, c, turn=0.0, skewer=True):
    """One piece of oden sitting in the broth: daikon round, konnyaku triangle, egg, fish-cake tube
    or a square of white fish cake, most on a skewer."""
    x, y, z = c
    if kind == "daikon":
        k.lathe([(0, -0.03 * S), (0.07 * S, -0.045 * S), (0.074 * S, 0.0), (0.07 * S, 0.045 * S), (0, 0.045 * S)], (x, y, z), DAIKON, segs=18,
                ow=0.6)
        k.lathe([(0.066 * S, 0.043 * S), (0.072 * S, 0.043 * S), (0.072 * S, 0.047 * S), (0.066 * S, 0.047 * S)], (x, y, z), DAIKON_EDGE, segs=18,
                ow=0.0)
    elif kind == "konnyaku":
        k.tube([(x - 0.06 * S, y + 0.02, z - 0.04 * S), (x + 0.06 * S, y + 0.02, z - 0.04 * S), (x, y + 0.02, z + 0.07 * S)],
               KONNYAKU, rx=0.035 * S, ry=0.035 * S, segs=3, closed=True, ow=0.6)
    elif kind == "egg":
        k.sphere((x, y + 0.03, z), 0.06 * S, EGG, sy=1.25, ow=0.6)
    elif kind == "chikuwa":
        d = (0.09 * S * math.cos(turn), 0.09 * S * math.sin(turn))
        k.tube([(x - d[0], y + 0.02, z - d[1]), (x + d[0], y + 0.02, z + d[1])], CHIKUWA, rx=0.04 * S, ry=0.04 * S, segs=12,
               ow=0.6)
        for sd in (-1, 1):
            k.tube([(x + sd * d[0] * 0.55, y + 0.02, z + sd * d[1] * 0.55),
                    (x + sd * d[0] * 0.7, y + 0.02, z + sd * d[1] * 0.7)], CHIKUWA_DARK, rx=0.042 * S, ry=0.042 * S,
                   segs=12, ow=0.0)
    else:
        k.box((x, y + 0.02, z), (0.07 * S, 0.025 * S, 0.07 * S), HANPEN, r=0.015, ry=turn, ow=0.6)
    if skewer and kind in ("konnyaku", "chikuwa"):
        stick(k, (x, y + 0.03, z), (0.12 * math.sin(turn * 3.1), 0.35), length=0.32)


FULL = ("konnyaku", "chikuwa", "egg", "egg", "daikon", "daikon")


def pot_contents(level):
    """The pot with one big piece in each compartment when full (fewer, bigger pieces read at street
    size), or a couple left when spent."""
    k = Kit()
    y = BROTH_Y + 0.01
    for i, (cx, cz) in enumerate(CELLS):
        if level == "full":
            # the back row sits higher, so it shows over the front row
            piece(k, FULL[i], (cx, y + (0.2 if i < 3 else 0.1), cz), turn=1.3 * i + 0.4)
        elif i in (1, 3):
            piece(k, FULL[i], (cx, y, cz), turn=1.3 * i)
    return k


def plate(level):
    """A plate at the front right of the counter: three skewers ready to hand over, or one."""
    k = Kit()
    x, z = 0.78, 1.18
    k.lathe([(0, 0), (0.2, 0), (0.24, 0.03), (0.22, 0.035), (0.18, 0.012), (0, 0.012)], (x, TOP, z), col("#f0e6d0"),
            segs=24)
    k.lathe([(0.2, 0.03), (0.235, 0.03), (0.235, 0.036), (0.2, 0.036)], (x, TOP, z), col("#3a5a9a"), segs=24, ow=0.0)
    n = 3 if level == "full" else 1
    for i in range(n):
        dz = (i - (n - 1) / 2) * 0.1
        y = TOP + 0.05
        for j, kind in enumerate(("daikon", "konnyaku", "chikuwa")):
            c = (x - 0.1 + 0.1 * j, y, z + dz)
            if kind == "daikon":
                k.lathe([(0, -0.02), (0.045, -0.02), (0.045, 0.02), (0, 0.02)], c, DAIKON, segs=14, ow=0.5)
            elif kind == "konnyaku":
                k.box(c, (0.04, 0.018, 0.035), KONNYAKU, r=0.008, ow=0.5)
            else:
                k.tube([(c[0] - 0.04, c[1], c[2]), (c[0] + 0.04, c[1], c[2])], CHIKUWA, rx=0.024, ry=0.024, segs=10,
                       ow=0.5)
        k.tube([(x - 0.2, y, z + dz), (x + 0.2, y, z + dz)], STICK, rx=0.006, ry=0.006, segs=5, ow=0.3)
    return k


def mustard_and_coins(k):
    """A small jar of mustard with a wooden spatula at the left, and at the right a big honey-wood
    coin box with a slot, banded in brass, with a stack of bright coins in front of it, for the
    extra Coin that keeps the pot open."""
    x, z = -1.2, 1.12
    k.lathe([(0, 0), (0.07, 0), (0.08, 0.06), (0.06, 0.12), (0.07, 0.13), (0, 0.13)], (x, TOP, z), col("#efe4cc"),
            segs=18, ow=0.6)
    k.lathe([(0, 0), (0.06, 0), (0.06, 0.004), (0, 0.004)], (x, TOP + 0.125, z), MUSTARD, segs=16, ow=0.0)
    k.tube([(x + 0.02, TOP + 0.1, z), (x + 0.1, TOP + 0.24, z - 0.02)], STICK, rx=0.012, ry=0.006, segs=5)
    bx, bz = 1.2, 0.82
    k.box((bx, TOP + 0.15, bz), (0.24, 0.15, 0.18), COIN_BOX, r=0.02)
    k.box((bx, TOP + 0.305, bz), (0.25, 0.012, 0.19), COIN_BOX_DARK, r=0.008)
    k.box((bx, TOP + 0.318, bz + 0.02), (0.12, 0.004, 0.016), PAL["ink"], r=0.002, ow=0.0)
    for y in (TOP + 0.06, TOP + 0.24):
        k.box((bx, y, bz + 0.182), (0.245, 0.018, 0.006), COIN, r=0.004, ow=0.3)
    # a stack and a couple of loose coins on the counter in front, each with its square hole
    for i in range(4):
        k.lathe([(0.025, 0), (0.07, 0), (0.07, 0.016), (0.025, 0.016)], (bx - 0.02, TOP + 0.017 * i, bz + 0.3),
                COIN, segs=20, ow=0.5)
    for dx, dz in ((0.16, 0.34), (-0.18, 0.3)):
        k.lathe([(0.025, 0), (0.07, 0), (0.07, 0.016), (0.025, 0.016)], (bx + dx, TOP, bz + dz), COIN, segs=20, ow=0.5)


def base():
    k = Kit()
    frame(k)
    counter(k)
    interior(k)
    charcoal_box(k)
    pot(k)
    mustard_and_coins(k)
    return k


def pip_housing(n):
    k = Kit()
    lenses = pip_bar(k, PIP_C, n, 0.235, r_lens=0.064, bar=(0.15 + 0.12 * n, 0.1, 0.022), bar_color=col("#2a1915"))
    return k, lenses


def main():
    reset_scene()
    root = empty("StallOden")
    kit_object("Base", base(), root)
    housing, lenses = pip_housing(5)
    kit_object("PipHousing", housing, root)
    # the game hides the model's pip bar and draws the shared slot markers here (stall_markers.gd)
    empty("Anchor_Markers", (PIP_C[0], PIP_C[1], PIP_C[2] + 0.022), root)
    pips = empty("Pips", parent=root)
    for i, lens in enumerate(lenses):
        kit_object("Pip_%d" % (i + 1), lens, pips)
    stock = empty("Stock", parent=root)
    kit_object("Griddle_Full", pot_contents("full"), stock)
    kit_object("Griddle_Half", pot_contents("half"), stock)
    kit_object("Counter_Full", plate("full"), stock)
    kit_object("Counter_Half", plate("half"), stock)
    empty("LanternHook_L", HOOKS[0], root)
    empty("LanternHook_R", HOOKS[1], root)
    empty("Anchor_LightMain", (0, 2.0 + LIFT, -0.35), root)
    empty("Anchor_LightHot", (POT["x"], TOP + 0.12, POT["z"] + 0.4), root)
    for i, p in enumerate(STEAM):
        empty("Anchor_Steam_%d" % (i + 1), p, root)
    export_glb(out_path("assets/models/stall_oden.glb"))


main()

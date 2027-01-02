"""Mochi Toss (Product / Food) -> assets/models/stall_mochi_toss.glb

A mochi-pounding stall, the same size as every other stall and carrying no roof (the game puts the
Food roof on it). Each time it restocks it pounds a fresh batch and throws it to everyone nearby
(the stall's ability: free Food to guests close by), as at Japanese festivals where fresh mochi is
scattered over the crowd (mochimaki). The main item stands in the middle of the counter: a big
wooden mortar (usu) bound with bands, a low mound of dough in its bowl, and a long wooden mallet
(kine) resting on the rim with its handle raised high, so the stall's outline reads as pounding
mochi from the street. Its stock is a lacquer tray of flat round mochi in red-and-white pairs with
a few green (Griddle_*) and, at the front right, a wide shallow basket heaped with small mochi
ready to throw, in the middle where guests at the counter's ends don't cover it (Counter_*). Behind, a red-and-white striped festival curtain (kohaku maku), lit
warm, dims with the stall. Props only: the mochi are small flat discs, half of them pink or green,
always in rows and heaps, so none can read as a little guest. Same node names as the Smelly Tofu,
so StreetStall drives it as a product stall.

Run: blender --background --factory-startup --python tools/blender/build_stall_mochi_toss.py [-- --out=PATH]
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
    m_translate,
    out_path,
    reset_scene,
    superellipsoid,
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
# the mortar in the middle of the counter: centre x/z, outer radius and height
USU = {"x": -0.22, "z": 0.8, "r": 0.56, "h": 0.6}
# the mochi-blossom branch (mochibana) in a tall jar at the left: the jar's place
BRANCH = {"x": -1.18, "z": 0.7}
USU_TOP = TOP + USU["h"]

WOOD = col("#b87a3c")
WOOD_DARK = col("#7a4a22")
WOOD_LIGHT = col("#e0a858", 0.04)
BAND = col("#3a2a22")
DOUGH = col("#faeab8", 0.2)
MOCHI_W = col("#faecc0", 0.18)
MOCHI_R = col("#f4909c", 0.16)
MOCHI_G = col("#8cb84c", 0.08)
KOHAKU_R = col("#c8303a", 0.3)
KOHAKU_W = col("#f6d8a0", 0.55)
BAMBOO = col("#c8a050")
BARK = col("#4a2e1e")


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


def curtain(k):
    """The back wall: warm lamplit paper like the other stalls', with a short red-and-cream striped
    festival curtain (kohaku maku) hung along its top, and an indigo valance under the front
    beam."""
    amber_lo, amber_hi = (1.0, 0.6, 0.24), (1.0, 0.86, 0.52)

    def amber(p):
        t = min(max((p[1] - 0.2) / (2.0 + LIFT), 0.0), 1.0)
        return (amber_lo[0] + (amber_hi[0] - amber_lo[0]) * t, amber_lo[1] + (amber_hi[1] - amber_lo[1]) * t,
                amber_lo[2] + (amber_hi[2] - amber_lo[2]) * t, 0.6)

    k.box((0, 1.13 + LIFT / 2, -0.82), (1.38, 1.0 + LIFT / 2, 0.035), col("#ffb04a", 0.9), mat=MAT["interior"],
          r=0.015, ow=0.3, color_fn=amber)
    # hung low enough that the street camera sees it under the eave
    top = 1.5 + LIFT
    for i in range(14):
        x = -1.3 + 0.2 * i
        c = KOHAKU_R if i % 2 else KOHAKU_W
        k.box((x, top - 0.22, -0.76), (0.1, 0.22, 0.02), c, mat=MAT["interior"], r=0.008, ow=0.2)
    k.tube([(-1.4, top, -0.74), (1.4, top, -0.74)], PAL["cedar"], rx=0.025, ry=0.025, segs=8)
    for s in (-1, 1):
        k.box((s * 1.42, 1.13 + LIFT / 2, -0.3), (0.025, 1.0 + LIFT / 2, 0.55), PAL["cedar"], r=0.012)
    k.box((0, 2.12 + LIFT - 0.04, 0.32), (1.45, 0.05, 0.01), PAL["indigoCloth"], r=0.006, ow=0.6)


def mortar(k):
    """The big wooden mortar: a thick, slightly waisted drum of wood with two dark bands, a bowl
    hollowed in its top, and a low mound of dough in it."""
    x, z, r, h = USU["x"], USU["z"], USU["r"], USU["h"]
    k.lathe([(0, 0), (r * 0.96, 0), (r, 0.06), (r * 0.9, h * 0.5), (r, h * 0.94), (r * 0.96, h), (r * 0.72, h),
             (r * 0.55, h * 0.78), (0, h * 0.72)], (x, TOP, z), WOOD, segs=36)
    for y in (h * 0.16, h * 0.84):
        k.lathe([(r * 0.93 + (0.03 if y > h / 2 else 0.0), 0), (r * 1.01, 0), (r * 1.01, 0.04),
                 (r * 0.93 + (0.03 if y > h / 2 else 0.0), 0.04)], (x, TOP + y - 0.02, z), BAND, segs=36, ow=0.4)
    k.lathe([(r * 0.7, 0), (r * 0.98, 0), (r * 0.98, 0.012), (r * 0.7, 0.012)], (x, TOP + h - 0.006, z), WOOD_LIGHT,
            segs=36, ow=0.0)
    # the dough: a soft mound that fills the bowl and rises over the rim, pulled up in a stretchy
    # collar round the mallet's head where it has just struck
    k.add(superellipsoid(r * 0.66, 0.11, r * 0.66, 0.7, 0.9, 24, 10), m_translate((x, TOP + h - 0.02, z)), DOUGH,
          ow=0.5)
    k.lathe([(0, 0), (0.24, 0), (0.17, 0.05), (0.15, 0.12), (0.155, 0.15), (0, 0.15)], (x + 0.02, TOP + h + 0.06, z + 0.04),
            DOUGH, segs=24, ow=0.4)


def mallet(k):
    """The wooden mallet (kine), as a real one is made: a fat barrel-shaped head with the long
    handle set into its middle at a right angle, like a T. The head stands upright, its flat end
    down in the dough where it has just struck, and the handle runs out to the right, rising a
    little, as if it is about to be lifted for the next blow."""
    x, z = USU["x"] + 0.02, USU["z"] + 0.04
    tilt = 0.18
    # the head's axis: nearly upright, leaning a little to the left (away from the handle)
    ax = (-math.sin(tilt), math.cos(tilt), 0.0)
    hl, hr = 0.44, 0.15
    foot = (x, USU_TOP + 0.08, z)
    top = (foot[0] + ax[0] * hl, foot[1] + ax[1] * hl, foot[2])
    k.tube([foot, top], WOOD, rx=hr, ry=hr, segs=22)
    for t in (0.12, 0.88):
        c = (foot[0] + ax[0] * hl * t, foot[1] + ax[1] * hl * t, foot[2])
        k.tube([(c[0] - ax[0] * 0.025, c[1] - ax[1] * 0.025, c[2]), (c[0] + ax[0] * 0.025, c[1] + ax[1] * 0.025, c[2])],
               BAND, rx=hr + 0.008, ry=hr + 0.008, segs=22, ow=0.3)
    k.add(superellipsoid(hr * 0.98, 0.012, hr * 0.98, 1.0, 1.0, 22, 4), m_translate(top), WOOD_LIGHT, ow=0.2)
    # the handle leaves the head's middle at a right angle, out to the right and a little back
    mid = (foot[0] + ax[0] * hl * 0.5, foot[1] + ax[1] * hl * 0.5, foot[2])
    hd = (math.cos(tilt), math.sin(tilt), 0.0)
    ln = 1.15
    end = (mid[0] + hd[0] * ln, mid[1] + hd[1] * ln, mid[2] - 0.18)
    k.tube([mid, end], WOOD_LIGHT, rx=0.042, ry=0.042, segs=10)
    k.sphere(end, 0.046, WOOD_DARK, ow=0.4)


def mochi(k, c, r, color):
    """One flat round mochi: a soft disc, never a dome."""
    k.add(superellipsoid(r, r * 0.4, r, 0.6, 0.9, 18, 8), m_translate(c), color, ow=0.5)


def basket(level):
    """A wide, shallow bamboo basket at the right of the mortar, tipped toward the street and heaped
    high with big mochi ready to throw: a full heap, or a few left."""
    kk = Kit()
    x, z = 0.74, 1.0
    tip = 0.32
    m = ((1.0, 0.0, 0.0, x), (0.0, math.cos(tip), -math.sin(tip), TOP + 0.08), (0.0, math.sin(tip), math.cos(tip), z),
         (0.0, 0.0, 0.0, 1.0))
    kk.lathe([(0, 0), (0.3, 0), (0.4, 0.11), (0.38, 0.12), (0.28, 0.02), (0, 0.02)], None, BAMBOO, matrix=m, segs=30)
    kk.box((x, TOP + 0.04, z - 0.18), (0.06, 0.04, 0.05), WOOD_DARK, r=0.01)
    heap = ((0.0, 0.0, 0.08), (0.16, 0.04, 0.06), (-0.16, 0.05, 0.06), (0.06, -0.15, 0.06), (-0.08, 0.16, 0.05),
            (0.02, 0.02, 0.2), (0.14, -0.08, 0.16), (-0.12, -0.06, 0.16), (0.0, 0.04, 0.3))
    n = len(heap) if level == "full" else 3
    for i, (dx, dz, dy) in enumerate(heap[:n]):
        colour = (MOCHI_W, MOCHI_R, MOCHI_W, MOCHI_G, MOCHI_R)[i % 5]
        lx, ly, lz = dx, 0.06 + dy, dz
        p = (x + lx, TOP + 0.08 + ly * math.cos(tip) - lz * math.sin(tip), z + ly * math.sin(tip) + lz * math.cos(tip))
        mochi(kk, p, 0.095, colour)
    return kk


def plate(level):
    """A small plate of red-and-white mochi pairs at the far right of the counter: full, or one."""
    kk = Kit()
    x, z = 1.2, 0.82
    kk.lathe([(0, 0), (0.16, 0), (0.19, 0.03), (0.17, 0.035), (0.14, 0.012), (0, 0.012)], (x, TOP, z),
             col("#f0e6d0"), segs=22)
    spots = ((-0.06, 0.0, MOCHI_W), (0.06, 0.0, MOCHI_R), (0.0, 0.0, MOCHI_W))
    n = 2 if level == "full" else 1
    for dx, dy, c in spots[:n]:
        mochi(kk, (x + dx, TOP + 0.05, z), 0.07, c)
    if level == "full":
        mochi(kk, (x, TOP + 0.1, z - 0.02), 0.06, MOCHI_G)
    return kk


def mochibana(k):
    """A mochi-blossom branch (mochibana), as put up at New Year: a few dark, arching willow twigs in a
    tall jar, dotted with small pink and white mochi like blossom."""
    x, z = BRANCH["x"], BRANCH["z"]
    k.lathe([(0, 0), (0.09, 0), (0.13, 0.12), (0.12, 0.26), (0.07, 0.34), (0.08, 0.38), (0, 0.38)], (x, TOP, z),
            PAL["indigoCloth"], segs=20)
    base = (x, TOP + 0.36, z)
    twigs = (((0.05, 0.6, 0.02), (0.2, 1.1, 0.0), (0.42, 1.36, -0.04)),
             ((-0.02, 0.6, 0.0), (0.02, 1.2, -0.02), (0.12, 1.5, -0.06)),
             ((0.08, 0.4, 0.04), (0.34, 0.74, 0.06), (0.56, 0.82, 0.04)),
             ((-0.04, 0.44, -0.02), (-0.06, 0.9, -0.06), (0.02, 1.16, -0.1)))
    for i, tw in enumerate(twigs):
        pts = [base] + [(base[0] + a, base[1] + b, base[2] + c) for a, b, c in tw]
        k.tube(pts, BARK, rx=0.022, ry=0.022, segs=6, ow=0.5)
        # mochi dotted along the outer part of each twig
        for j in range(1, len(pts)):
            a, b = pts[j - 1], pts[j]
            for t in (0.2, 0.5, 0.8) if j > 1 else (0.7,):
                p = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t + 0.03)
                k.sphere(p, 0.042, MOCHI_R if (i + j + int(t * 5)) % 2 else MOCHI_W, sy=0.8, ow=0.4)


def base():
    k = Kit()
    frame(k)
    counter(k)
    curtain(k)
    mortar(k)
    mallet(k)
    mochibana(k)
    return k


def pip_housing(n):
    k = Kit()
    lenses = pip_bar(k, PIP_C, n, 0.235, r_lens=0.064, bar=(0.15 + 0.12 * n, 0.1, 0.022), bar_color=col("#2a1915"))
    return k, lenses


def main():
    reset_scene()
    root = empty("StallMochiToss")
    kit_object("Base", base(), root)
    housing, lenses = pip_housing(5)
    kit_object("PipHousing", housing, root)
    # the game hides the model's pip bar and draws the shared slot markers here (stall_markers.gd)
    empty("Anchor_Markers", (PIP_C[0], PIP_C[1], PIP_C[2] + 0.022), root)
    pips = empty("Pips", parent=root)
    for i, lens in enumerate(lenses):
        kit_object("Pip_%d" % (i + 1), lens, pips)
    stock = empty("Stock", parent=root)
    kit_object("Griddle_Full", basket("full"), stock)
    kit_object("Griddle_Half", basket("half"), stock)
    kit_object("Counter_Full", plate("full"), stock)
    kit_object("Counter_Half", plate("half"), stock)
    empty("LanternHook_L", HOOKS[0], root)
    empty("LanternHook_R", HOOKS[1], root)
    empty("Anchor_LightMain", (0, 2.0 + LIFT, -0.35), root)
    empty("Anchor_LightHot", (USU["x"], TOP + 0.3, USU["z"] + 0.6), root)
    # one soft curl of steam off the fresh dough (the game's "wisp" steam)
    empty("Anchor_Steam_1", (USU["x"] - 0.24, USU_TOP + 0.3, USU["z"] + 0.1), root)
    export_glb(out_path("assets/models/stall_mochi_toss.glb"))


main()

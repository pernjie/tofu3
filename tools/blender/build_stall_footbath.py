"""Footbath (Service / Joy) -> assets/models/stall_footbath.glb

A clean, fresh footbath (ashiyu) where guests soak and are washed of every bad effect (the
stall's ability: serving removes all debuffs). Across the floor runs one wide, low cedar tub bound
with copper hoops, full of clear pale aqua water; the guests stand in it side by side, and its
front rim hides the bottom of their bodies, so they soak and don't float. At the right, a bamboo
spout (kakei) on a bamboo post pours a still ribbon of water into the tub. Along the back, pale
hinoki planks below a warm lamplit paper window, a rail of cream towels with an indigo stripe
(tenugui) at the left, and a stack of small wooden buckets (oke) on a stool behind the tub. Props
only: no animation and no steam. The water is a light aqua, clear of the teal roof and of the
guests' lavender. Public footbaths fed by running hot-spring water are a common sight in Japan's
spa towns (ashiyu); this stall is our game's take. Same node names as the Shadow Theatre, so
StreetStall drives it as a service stall; it carries no roof (the game puts the roof for its need
on it).

Run: blender --background --factory-startup --python tools/blender/build_stall_footbath.py [-- --out=PATH]
"""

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
    out_path,
    reset_scene,
)
from edo_stall_kit import PAL, pip_bar  # noqa: E402
from stall_roofs import HOOK_Y, STALL_HOOK_X  # noqa: E402

D = {"postX": 1.4, "postZF": 0.86, "postZB": -0.98, "floorY": 0.34, "lintelY": 2.5}
HOOKS = [(-STALL_HOOK_X, HOOK_Y, 1.22), (STALL_HOOK_X, HOOK_Y, 1.22)]
PIP_C = (0.0, 0.27, 1.06)
# the tub: centre depth, half width, half depth, rim height above the floor, wall thickness
TUB = {"z": 0.2, "hw": 1.18, "hd": 0.44, "h": 0.42, "wall": 0.06}
# where guests stand: in the tub, on the game's shared line (any number, side by side), well
# behind the front wall and sunk below the floor, so the wall hides their hems (a guest's cloak
# billows out about 0.35 in front of it) and their bodies meet the water
AREA = {"centre": (0.0, D["floorY"] - 0.14, 0.02), "hw": 0.86, "hd": 0.1, "bow": 0.0}

# colours authored warm and saturated: plain pale wood and white turn pink and lavender (the
# guests' colour) in the night light
WATER = col("#5cc8c4", 0.18)
WATER_LIGHT = col("#c8f2ea", 0.3)
TOWEL = col("#f2eab0", 0.16)
WOOD = col("#d8a050")
WOOD_LIGHT = col("#ecc070")
WOOD_LINE = col("#a86e30")
BAMBOO = col("#9cb040")
BAMBOO_DARK = col("#6a7a28")
COPPER = col("#c8702e")


def tub(k):
    """One wide, low cedar tub across the floor, in staves bound by two copper hoops, full of
    clear water with a few pale ripple rings."""
    fy = D["floorY"]
    z, hw, hd, h, t = TUB["z"], TUB["hw"], TUB["hd"], TUB["h"], TUB["wall"]
    top = fy + h
    # walls: front, back and ends
    for dz in (-1, 1):
        k.box((0, fy + h / 2, z + dz * (hd - t / 2)), (hw, h / 2, t / 2), WOOD, r=0.02)
        k.box((0, top + 0.012, z + dz * (hd - t / 2)), (hw + 0.01, 0.014, t / 2 + 0.01), WOOD_LIGHT,
              r=0.01)
    for dx in (-1, 1):
        k.box((dx * (hw - t / 2), fy + h / 2, z), (t / 2, h / 2, hd), WOOD, r=0.02)
        k.box((dx * (hw - t / 2), top + 0.012, z), (t / 2 + 0.01, 0.014, hd + 0.01), WOOD_LIGHT, r=0.01)
    # stave joints on the front face, and two copper hoops round it
    for i in range(-9, 10):
        k.box((i * 0.124, fy + h / 2, z + hd + 0.002), (0.004, h / 2 - 0.02, 0.004), WOOD_LINE, r=0.001, ow=0.0)
    for y in (fy + 0.09, fy + h - 0.09):
        k.box((0, y, z + hd + 0.006), (hw + 0.006, 0.018, 0.008), COPPER, r=0.004, ow=0.5)
        for dx in (-1, 1):
            k.box((dx * (hw + 0.006), y, z), (0.008, 0.018, hd + 0.006), COPPER, r=0.004, ow=0.5)
    # the water, a little below the rim
    k.box((0, top - 0.05, z), (hw - t, 0.012, hd - t), WATER, r=0.004, ow=0.2)
    for x, r in ((-0.7, 0.12), (0.1, 0.16), (0.82, 0.1)):
        for rr in (r, r * 0.6):
            k.lathe([(rr, 0), (rr + 0.012, 0), (rr + 0.012, 0.002), (rr, 0.002)], (x, top - 0.036, z + 0.08),
                    WATER_LIGHT, segs=28, ow=0.0)


def spout(k):
    """At the right, a bamboo post with a bamboo pipe pouring a still ribbon of water into the
    tub."""
    fy = D["floorY"]
    z = TUB["z"]
    top = fy + TUB["h"]
    px, pz = 1.1, z - 0.24
    k.tube([(px, fy, pz), (px, 1.66, pz)], BAMBOO, rx=0.06, ry=0.06, segs=12)
    for y in (0.7, 1.1, 1.5):
        k.tube([(px, y, pz), (px, y + 0.025, pz)], BAMBOO_DARK, rx=0.066, ry=0.066, segs=12)
    k.sphere((px, 1.66, pz), 0.06, BAMBOO_DARK, sy=0.4)
    # the pipe leans in over the water, cut at a slant at its end
    a, b = (px, 1.44, pz), (0.74, 1.12, z - 0.02)
    k.tube([a, b], BAMBOO, rx=0.042, ry=0.042, segs=10)
    k.tube([(b[0] + 0.02, b[1] + 0.01, b[2]), (b[0] - 0.02, b[1] - 0.01, b[2])], BAMBOO_DARK, rx=0.045,
           ry=0.045, segs=10)
    # the pouring water: a still ribbon falling into the tub, with a splash ring where it lands
    k.tube([(0.72, 1.09, z - 0.02), (0.69, 0.9, z - 0.01), (0.68, top - 0.04, z)], WATER_LIGHT, rx=0.03,
           ry=0.018, segs=8, ow=0.3)
    k.lathe([(0.04, 0), (0.07, 0), (0.07, 0.008), (0.04, 0.008)], (0.68, top - 0.045, z), WATER_LIGHT, segs=20,
            ow=0.0)


def towels(k, zb):
    """A towel rail on the back wall at the left, with three cream towels (tenugui), each with an
    indigo stripe near its foot."""
    y = 1.34
    k.tube([(-1.22, y, zb + 0.1), (-0.42, y, zb + 0.1)], PAL["cedar"], rx=0.02, ry=0.02, segs=8)
    for x in (-1.22, -0.42):
        k.box((x, y, zb + 0.05), (0.02, 0.03, 0.05), PAL["cedarDark"], r=0.006)
    for i, x in enumerate((-1.06, -0.82, -0.58)):
        ln = 0.42 - 0.05 * (i % 2)
        k.box((x, y - ln / 2, zb + 0.12), (0.1, ln / 2, 0.012), TOWEL, r=0.008, ow=0.5)
        k.box((x, y - ln + 0.07, zb + 0.134), (0.1, 0.018, 0.004), PAL["indigoCloth"], r=0.002, ow=0.0)


def buckets(k, zb):
    """Small wooden buckets (oke) stacked on a low stool behind the tub, so they show over its back
    rim."""
    fy = D["floorY"]
    x, z = 0.42, zb + 0.24
    sy = fy + 0.3
    k.box((x + 0.12, sy - 0.02, z), (0.3, 0.02, 0.14), WOOD_LINE, r=0.008)
    for sx in (-0.24, 0.24):
        k.box((x + 0.12 + sx, (fy + sy - 0.04) / 2, z), (0.025, (sy - 0.04 - fy) / 2, 0.1), WOOD_LINE, r=0.006)
    for i in range(3):
        k.lathe([(0, 0), (0.14, 0), (0.15, 0.12), (0.12, 0.12), (0.12, 0.11), (0, 0.11)], (x, sy + 0.118 * i, z),
                WOOD, segs=24)
        k.lathe([(0.145, 0.03), (0.152, 0.03), (0.152, 0.05), (0.145, 0.05)], (x, sy + 0.118 * i, z),
                COPPER, segs=24, ow=0.4)
    k.lathe([(0, 0), (0.14, 0), (0.15, 0.12), (0.12, 0.12), (0.12, 0.02), (0, 0.02)], (x + 0.3, sy, z),
            WOOD, segs=24)


def base():
    k = Kit()
    post_x, zf, zb, fy = D["postX"], D["postZF"], D["postZB"], D["floorY"]
    k.box((0, fy / 2, -0.06), (1.62, fy / 2, 1.06), PAL["cedarDark"], r=0.04)
    k.box((0, 0.27, 1.0), (1.5, 0.1, 0.06), PAL["cedarMid"], r=0.025)
    k.box((0, 0.085, 1.24), (0.98, 0.085, 0.2), PAL["cedar"], r=0.03)
    housing = Kit()
    lenses = pip_bar(housing, PIP_C, 3, 0.27, r_lens=0.066, bar=(0.42, 0.075, 0.02), bar_color=col("#2a1915"),
                     ring=PAL["brass"])
    for s in (-1, 1):
        for z in (zf, zb):
            k.box((s * post_x, 1.42, z), (0.09, 1.1, 0.09), PAL["cedarDark"], r=0.03)
        k.box((s * post_x, D["lintelY"], -0.06), (0.08, 0.08, 0.96), PAL["cedar"], r=0.03)
    k.box((0, D["lintelY"], zf), (1.5, 0.09, 0.1), PAL["cedar"], r=0.03)
    k.box((0, D["lintelY"], zb), (1.5, 0.09, 0.1), PAL["cedar"], r=0.03)
    # a short indigo valance under the front beam, like a bathhouse's noren
    k.box((0, D["lintelY"] - 0.14, zf + 0.06), (1.42, 0.07, 0.012), PAL["indigoCloth"], r=0.01, ow=0.6)
    # the back wall: pale hinoki planks below, a warm lamplit paper window above
    k.box((0, fy + 0.5, zb - 0.02), (1.32, 0.5, 0.03), col("#c08040"), r=0.01)
    for i in range(-6, 7):
        k.box((i * 0.2, fy + 0.5, zb + 0.012), (0.004, 0.49, 0.004), WOOD_LINE, r=0.001, ow=0.0)
    k.box((0, 1.88, zb - 0.02), (1.32, 0.56, 0.03), col("#f4c48a", 0.64), r=0.01, mat=MAT["interior"], ow=0.3)
    for i in range(-3, 4):
        k.box((i * 0.38, 1.88, zb + 0.016), (0.012, 0.55, 0.01), PAL["cedar"], r=0.003, ow=0.0)
    for y in (1.6, 2.1):
        k.box((0, y, zb + 0.018), (1.32, 0.012, 0.01), PAL["cedar"], r=0.003, ow=0.0)
    k.box((0, 1.33, zb + 0.02), (1.34, 0.025, 0.02), PAL["cedar"], r=0.005, ow=0.0)
    # a slatted duckboard floor round the tub
    for i in range(-12, 13):
        k.box((i * 0.105, fy + 0.012, -0.05), (0.04, 0.012, 0.85), WOOD_LINE, r=0.004, ow=0.3)
    tub(k)
    spout(k)
    towels(k, zb)
    buckets(k, zb)
    return k, housing, lenses


def main():
    reset_scene()
    root = empty("StallFootbath")
    base_kit, housing, lenses = base()
    kit_object("Base", base_kit, root)
    kit_object("PipHousing", housing, root)
    empty("Anchor_Markers", (PIP_C[0], PIP_C[1], PIP_C[2] + 0.02), root)
    pips = empty("Pips", parent=root)
    for i, lens in enumerate(lenses):
        kit_object("Pip_%d" % (i + 1), lens, pips)
    empty("LanternHook_L", HOOKS[0], root)
    empty("LanternHook_R", HOOKS[1], root)
    empty("Anchor_LightMain", (0.0, 1.5, 0.2), root)
    empty("Anchor_LightAccent", (0.0, 1.1, 0.8), root)
    # the guests stand in the tub: the game's shared layout fits any number into this line
    empty("Anchor_Guest", AREA["centre"], root)
    area = empty("GuestArea", AREA["centre"], root)
    for key in ("hw", "hd", "bow"):
        area[key] = AREA[key]
    export_glb(out_path("assets/models/stall_footbath.glb"))


main()

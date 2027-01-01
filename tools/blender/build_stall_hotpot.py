"""Hotpot (Service / Food) -> assets/models/stall_hotpot.glb

A warm hotpot room where guests settle in and keep eating (the stall's ability: a fed guest who is
still hungry and can pay stays for another round). The main item sits low at the front, below the
guests' faces: a hearth of pale ash and glowing coals in a low cedar box (as an irori is a square
of ash in a frame), and on an iron trivet over it one wide, deep, open, shared clay pot (donabe)
with two small side handles, full to the brim with a few big pieces of simmering food (bright green leeks, dark shiitake, tofu, fish cake) and a
ladle standing in it. Behind it, a red felt mat where the guests sit, in the stall's GuestArea (the
game's shared layout fits any number of guests into it); at the right a generous tray of raw
leeks, mushrooms and tofu waiting to go in; at the left bowls and a sake flask; on a shelf along
the back, sake jars and stacked bowls. Props only. In Edo, hotpot moved from the hearth to the dining room on a
charcoal brazier in the later period, when restaurants began serving it. The paper screen behind
takes the stall's interior glow, so it dims with the stall. Same node names as the Shadow
Theatre, so StreetStall drives it as a service stall; it carries no roof (the game puts the Food
roof on it).

Run: blender --background --factory-startup --python tools/blender/build_stall_hotpot.py [-- --out=PATH]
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
    m_chain,
    m_rot_x,
    m_rot_y,
    m_translate,
    out_path,
    reset_scene,
)
from edo_stall_kit import PAL, pip_bar  # noqa: E402
from stall_roofs import HOOK_Y, STALL_HOOK_X  # noqa: E402

D = {"postX": 1.4, "postZF": 0.86, "postZB": -0.98, "floorY": 0.34, "lintelY": 2.5}
HOOKS = [(-STALL_HOOK_X, HOOK_Y, 1.22), (STALL_HOOK_X, HOOK_Y, 1.22)]
PIP_C = (0.0, 0.27, 1.06)
# the hearth and its pot, low at the front of the floor, in front of the guests: centre, the
# hearth's half-width, half-depth and top (raised, so the pot sits above the guests' hems and below
# their faces), and the pot's radius and depth
HEARTH = {"x": 0.0, "z": 0.62, "hw": 0.66, "hd": 0.2, "top": 0.44}
# the pot is a little oval: wide to the street, shallower front to back, so it fits the stall's
# floor and the guests can sit close behind it
POT = {"rx": 0.6, "rz": 0.4, "h": 0.42}
# where the guests sit (GuestArea: the game's shared layout fits any number of guests into it, in
# one line): a line behind the pot, its ends coming forward round the pot's sides (bow), and up to
# hd further forward for guests near the ends when a crowd overlaps
AREA = {"centre": (0.0, 0.38, 0.0), "hw": 1.0, "hd": 0.2, "bow": 0.3}
BROTH = col("#c98a3e")
LEEK = col("#eef2dc")
LEEK_GREEN = col("#5cc03c", 0.12)
SHIITAKE = col("#3e2416")
CLAY = col("#8a4e32")
CLAY_RIM = col("#d2ac80")
TOFU = col("#f4eee0")
NARUTO = col("#f6e8ea")
PINK = col("#e0607a")


def hearth(k):
    """The hearth, raised in a cedar box at the front (so the pot sits above the guests' hems, with
    their faces clear above it): a bed of pale ash and glowing coals inside a frame, and an iron
    trivet standing in it."""
    x, z, hw, hd, top = HEARTH["x"], HEARTH["z"], HEARTH["hw"], HEARTH["hd"], HEARTH["top"]
    fy = D["floorY"]
    k.box((x, (fy + top) / 2, z), (hw + 0.06, (top - fy) / 2, hd + 0.06), PAL["cedar"], r=0.02)
    k.box((x, top + 0.02, z), (hw + 0.1, 0.025, hd + 0.1), PAL["cedarDark"], r=0.012)
    k.box((x, top + 0.03, z), (hw, 0.02, hd), col("#b8aa98"), r=0.006, ow=0.3)
    for i in range(18):
        cx = x - hw + 0.12 + (i % 9) * (2 * hw - 0.24) / 8
        cz = z - 0.08 + 0.16 * (i // 9) + 0.03 * ((i * 7) % 3 - 1)
        e = 0.95 if i % 3 else 0.7
        k.box((cx, top + 0.055, cz), (0.05, 0.03, 0.045), col("#ff6a2a", e), mat=MAT["hot"], r=0.015, ry=0.7 * i,
              ow=0.0)
    # a three-legged iron trivet (gotoku)
    for a in (0.5, 2.6, 4.7):
        k.tube([(x + 0.42 * math.cos(a), top + 0.04, z + 0.42 * math.sin(a) * 0.45),
                (x + 0.46 * math.cos(a), top + 0.13, z + 0.46 * math.sin(a) * 0.45)], PAL["iron"], rx=0.02, ry=0.02,
               segs=6)


def pot(k):
    """One deep, rounded, shared clay pot (donabe) with two small side handles, open and full to
    the brim: amber broth with a few big pieces, bright green leeks, dark shiitake, tofu and fish
    cake, and a wooden ladle standing up in it."""
    x, z = HEARTH["x"], HEARTH["z"]
    y0 = HEARTH["top"] + 0.13
    r, h = POT["rx"], POT["h"]
    sz = POT["rz"] / POT["rx"]

    def oval(y):
        return ((1.0, 0.0, 0.0, x), (0.0, 1.0, 0.0, y), (0.0, 0.0, sz, z), (0.0, 0.0, 0.0, 1.0))

    k.lathe([(0, 0), (r * 0.55, 0), (r * 0.88, h * 0.18), (r, h * 0.5), (r * 0.95, h * 0.82), (r * 0.9, h * 0.92),
             (r * 0.93, h), (r * 0.86, h), (r * 0.8, h * 0.9), (0, h * 0.85)], None, CLAY, matrix=oval(y0), segs=48)
    k.lathe([(r * 0.86, 0), (r * 0.94, 0), (r * 0.94, 0.025), (r * 0.86, 0.025)], None, CLAY_RIM,
            matrix=oval(y0 + h - 0.02), segs=48, ow=0.4)
    # two small side handles, like ears
    for sd in (-1, 1):
        k.tube([(x + sd * r * 0.93, y0 + h * 0.62, z - 0.05), (x + sd * (r + 0.08), y0 + h * 0.68, z),
                (x + sd * r * 0.93, y0 + h * 0.62, z + 0.05)], CLAY, rx=0.024, ry=0.024, segs=8)
    top = y0 + h - 0.03
    k.lathe([(0, 0), (r * 0.84, 0), (r * 0.84, 0.005), (0, 0.005)], None, BROTH, matrix=oval(top), segs=48,
            ow=0.0)

    def on_top(dx, dz):
        return (x + dx * 1.2, top + 0.02, z + dz * 0.75)

    # leeks: fat lengths, white at one end and bright green at the other
    for dx, dz, a in ((-0.2, 0.08, 0.5), (0.05, 0.2, -0.3), (0.22, -0.02, 1.2)):
        p = on_top(dx, dz)
        d = (0.1 * math.cos(a), 0.0, 0.1 * math.sin(a) * 0.8)
        k.tube([(p[0] - d[0], p[1], p[2] - d[2]), p], LEEK, rx=0.042, ry=0.036, segs=10, ow=0.5)
        k.tube([p, (p[0] + d[0], p[1] + 0.005, p[2] + d[2])], LEEK_GREEN, rx=0.04, ry=0.034, segs=10, ow=0.5)
    # big dark shiitake caps with a pale cross cut
    for dx, dz in ((-0.05, -0.12), (0.18, 0.22), (-0.24, -0.1)):
        p = on_top(dx, dz)
        k.sphere((p[0], p[1] + 0.01, p[2]), 0.085, SHIITAKE, sy=0.45, ow=0.6)
        for a in (0.4, 0.4 + math.pi / 2):
            k.box((p[0], p[1] + 0.046, p[2]), (0.06, 0.004, 0.008), col("#e0c090"), r=0.002, ry=a, ow=0.0)
    # tofu blocks
    for dx, dz, t in ((0.1, -0.2, 0.2), (-0.14, 0.24, 1.0)):
        k.box(on_top(dx, dz), (0.075, 0.055, 0.075), TOFU, r=0.014, ry=t, ow=0.6)
    # a fish cake slice (naruto), white with a pink swirl
    p = on_top(0.27, 0.16)
    k.lathe([(0, 0), (0.07, 0), (0.07, 0.03), (0, 0.03)], p, NARUTO, segs=16, ow=0.5)
    k.tube([(p[0] + 0.05 * math.cos(a) * (1 - a / 9), p[1] + 0.032, p[2] + 0.05 * math.sin(a) * (1 - a / 9))
            for a in [i * 0.6 for i in range(14)]], PINK, rx=0.007, ry=0.004, segs=4, ow=0.0)
    # a wooden ladle standing in the broth, leaning out to the right, clear of the guests' faces
    k.sphere((x + 0.24, top, z - 0.02), 0.06, PAL["hinoki"], sy=0.5)
    k.tube([(x + 0.24, top + 0.02, z - 0.02), (x + 0.42, top + 0.3, z + 0.02), (x + 0.5, top + 0.48, z + 0.04)],
           PAL["hinoki"], rx=0.016, ry=0.016, segs=6)


def tray(k):
    """A generous tray of raw leeks, mushrooms and tofu on a low stand at the right, ready to go in."""
    fy = D["floorY"]
    x, z = 1.06, 0.62
    top = fy + 0.3
    k.box((x, top - 0.13, z), (0.24, 0.13, 0.28), PAL["cedar"], r=0.02)
    k.box((x, top + 0.015, z), (0.28, 0.015, 0.32), PAL["lacquer"], r=0.01)
    for i in range(4):
        zz = z - 0.17 + 0.09 * i
        k.tube([(x - 0.26, top + 0.05, zz), (x + 0.0, top + 0.05, zz)], LEEK, rx=0.035, ry=0.035, segs=10, ow=0.5)
        k.tube([(x + 0.04, top + 0.05, zz), (x + 0.2, top + 0.06, zz + 0.02)], LEEK_GREEN, rx=0.032, ry=0.028, segs=10,
               ow=0.5)
    for i, (dx, dz) in enumerate(((0.14, 0.14), (0.2, 0.0), (0.06, 0.24), (0.2, 0.26))):
        k.sphere((x + dx, top + 0.06, z + dz), 0.07, SHIITAKE, sy=0.5, ow=0.5)
    k.box((x - 0.16, top + 0.07, z + 0.2), (0.11, 0.055, 0.08), TOFU, r=0.012, ow=0.5)


def bowls(k):
    """A stack of lacquered bowls and a pair of chopsticks at the left, with a sake flask."""
    fy = D["floorY"]
    x, z = -1.08, 0.62
    k.box((x, fy + 0.12, z), (0.22, 0.12, 0.2), PAL["cedar"], r=0.02)
    top = fy + 0.25
    for i in range(4):
        k.lathe([(0, 0), (0.07, 0), (0.12, 0.06), (0.125, 0.07), (0.1, 0.065), (0, 0.02)],
                (x - 0.06, top + 0.05 * i, z), PAL["lacquer"] if i % 2 else col("#2a1a1e"), segs=20, ow=0.5)
    for dz in (0.0, 0.03):
        k.tube([(x + 0.05, top + 0.01, z + 0.1 + dz), (x + 0.22, top + 0.01, z + 0.04 + dz)], PAL["hinoki"], rx=0.008,
               ry=0.008, segs=4)
    k.lathe([(0, 0), (0.05, 0), (0.07, 0.08), (0.06, 0.16), (0.025, 0.2), (0.03, 0.24), (0, 0.24)], (x + 0.14, top, z - 0.08),
            col("#e8dcc4"), segs=18)


def mat(k):
    """A red felt mat (hi-mosen, as spread for guests at Edo teahouses) across the floor behind the
    pot, under the guests' area."""
    fy = D["floorY"]
    k.box((0.0, fy + 0.012, AREA["centre"][2] + 0.05), (AREA["hw"] + 0.2, 0.012, AREA["hd"] + 0.3), col("#b8343a"),
          r=0.01, ow=0.4)


def shelf(k, zb):
    """A shelf along the back screen with sake jars and stacked bowls, so the empty stall isn't
    bare."""
    sy = 1.24
    k.box((0, sy, zb + 0.14), (1.2, 0.025, 0.12), PAL["hinoki"], r=0.01)
    for sx in (-1.05, 1.05):
        k.box((sx, sy - 0.08, zb + 0.08), (0.02, 0.06, 0.02), PAL["cedar"], r=0.006)
    for x, c in ((-0.9, col("#e8dcc4")), (-0.62, col("#5a3a2a")), (0.62, col("#e8dcc4")), (0.9, col("#2f3f7a"))):
        k.lathe([(0, 0), (0.07, 0), (0.1, 0.1), (0.09, 0.2), (0.04, 0.27), (0.045, 0.31), (0, 0.31)],
                (x, sy + 0.025, zb + 0.14), c, segs=18)
    for x in (-0.28, 0.28):
        for i in range(3):
            k.lathe([(0, 0), (0.06, 0), (0.1, 0.05), (0.105, 0.06), (0.08, 0.055), (0, 0.015)],
                    (x, sy + 0.025 + 0.045 * i, zb + 0.14), PAL["lacquer"] if i % 2 else col("#2a1a1e"), segs=18)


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
    # a short red valance under the front beam
    k.box((0, D["lintelY"] - 0.14, zf + 0.06), (1.42, 0.07, 0.012), PAL["crimsonDeep"], r=0.01, ow=0.6)
    # a warm lamplit paper screen across the back, in a wide lattice, with a shelf of sake jars
    k.box((0, 1.42, zb - 0.02), (1.32, 1.06, 0.03), col("#f4c080", 0.66), r=0.01, mat=MAT["interior"], ow=0.3)
    for i in (-2, -1, 0, 1, 2):
        k.box((i * 0.52, 1.42, zb + 0.016), (0.012, 1.05, 0.01), PAL["cedar"], r=0.003, ow=0.0)
    for y in (0.9, 1.8):
        k.box((0, y, zb + 0.018), (1.32, 0.012, 0.01), PAL["cedar"], r=0.003, ow=0.0)
    mat(k)
    shelf(k, zb)
    hearth(k)
    pot(k)
    tray(k)
    bowls(k)
    return k, housing, lenses


def main():
    reset_scene()
    root = empty("StallHotpot")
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
    # the guests sit behind the pot: the game's shared layout fits any number into this area
    empty("Anchor_Guest", AREA["centre"], root)
    area = empty("GuestArea", AREA["centre"], root)
    for key in ("hw", "hd", "bow"):
        area[key] = AREA[key]
    export_glb(out_path("assets/models/stall_hotpot.glb"))


main()

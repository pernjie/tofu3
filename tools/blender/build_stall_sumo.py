"""Sumo Ring (Crowd / Joy) -> assets/models/stall_sumo.glb

A little sumo ring for two (the stall waits for a pair of guests, then one is pushed out). Its
main item is the ring itself: a low stepped clay mound nearly the stall's width with a fat oval of
golden straw bales on top. Two tall tournament banners (nobori) on bamboo poles stand either side
of the back wall, the four corner posts are wrapped in the cloth colours of the four directions,
as on Edo rings, and a salt tub and a water bucket with its ladle sit on the mound's corner.
Props only: the guests are the wrestlers. The reed screen and the banners' cloth take the stall's
interior glow, so they dim with it. Same node names as the Shadow Theatre, so StreetStall drives it as a service stall; it carries
no roof (the game puts the roof for its need on it).

Run: blender --background --factory-startup --python tools/blender/build_stall_sumo.py [-- --out=PATH]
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
    out_path,
    reset_scene,
    wrap_emblem,
)
from edo_stall_kit import PAL, pip_bar  # noqa: E402
from stall_roofs import HOOK_Y, STALL_HOOK_X  # noqa: E402

D = {"postX": 1.4, "postZF": 0.86, "postZB": -0.98, "floorY": 0.34, "lintelY": 2.5}
HOOKS = [(-STALL_HOOK_X, HOOK_Y, 1.22), (STALL_HOOK_X, HOOK_Y, 1.22)]
PIP_C = (0.0, 0.27, 1.06)
# the ring is the main item: a low stepped clay mound nearly the width of the stall, with a fat
# straw-bale ring on top, oval so it fits between the posts; its centre depth, half-widths across
# and front-to-back, and the mound's top, where the guests stand (kept low so a guest's head, hat
# and all, stays under the front eave from the street camera)
RING = {"cz": -0.04, "rx": 1.0, "rz": 0.74, "top": 0.46}
# tall tournament banners (nobori) on bamboo poles against the back wall, either side of the
# guests: each banner's centre x, half-width, bottom and top (low enough that the eave doesn't
# hide the top), its cloth and the colour of its marks. Real ones carry a wrestler's name; these
# carry simple bold shapes, so nothing reads as writing
BANNERS = ((-1.0, 0.23, 0.48, 1.8, col("#f0c44a"), col("#2f3278")),
           (1.0, 0.23, 0.48, 1.8, col("#5f93dc"), col("#f0bf55", 0.12)))

CLAY = col("#a9764a")
CLAY_TOP = col("#bb8a5c")
STRAW = col("#f0bf55", 0.12)  # saturated, as on the Pilgrim's hat, so it stays golden, not pink, at night
STRAW_DARK = col("#c4872e", 0.08)
# the four directions: east green, south red, west white, north black
DIRS = (col("#2f8a5a"), col("#c83a2e"), col("#ece4d2"), col("#221a22"))


def ring(k):
    """The low clay ring mound, stepped, with its fat oval of straw bales, salt tub and water
    bucket."""
    fy, cz, rx, rz, top = D["floorY"], RING["cz"], RING["rx"], RING["rz"], RING["top"]
    # the clay mound in two steps, nearly the stall's width, with straw-bale treads on the front
    mid = fy + (top - fy) * 0.45
    k.box((0, (fy + mid) / 2, cz + 0.02), (1.3, (mid - fy) / 2, 0.95), CLAY, r=0.03, taper=(0.98, 0.98))
    k.box((0, (mid + top) / 2, cz), (1.22, (top - mid) / 2, 0.88), CLAY, r=0.03, taper=(0.97, 0.97))
    k.box((0, top + 0.004, cz), (1.17, 0.006, 0.84), CLAY_TOP, r=0.004, ow=0.3)
    k.tube([(-0.5, mid + 0.03, cz + 0.98), (0.5, mid + 0.03, cz + 0.98)], STRAW, rx=0.05, ry=0.04, segs=10, ow=0.6)
    # the straw bales: a fat oval in short bound lengths
    n = 24
    for i in range(n):
        a0, a1 = 2 * math.pi * i / n + 0.015, 2 * math.pi * (i + 1) / n - 0.015
        pts = [(rx * math.cos(a0 + (a1 - a0) * t / 4), top + 0.07, cz + rz * math.sin(a0 + (a1 - a0) * t / 4))
               for t in range(5)]
        k.tube(pts, STRAW, rx=0.085, ry=0.075, segs=12, ow=0.6)
        for f in (0.3, 0.7):
            a = a0 + (a1 - a0) * f
            k.box((rx * math.cos(a), top + 0.072, cz + rz * math.sin(a)), (0.012, 0.08, 0.08), STRAW_DARK, r=0.004,
                  ry=-math.atan2(rz * math.cos(a), -rx * math.sin(a)), ow=0.0)
    # the two starting lines (shikiri-sen)
    for s in (-1, 1):
        k.box((s * 0.12, top + 0.012, cz - 0.02), (0.014, 0.003, 0.12), col("#f4efe4"), r=0.002, ow=0.0)
    # a salt tub and a water bucket with its ladle on the mound's front left corner, outside the ring
    sx, sz = -1.0, cz + 0.62
    k.lathe([(0, 0), (0.09, 0), (0.1, 0.14), (0.088, 0.14), (0, 0.14)], (sx, top, sz), PAL["hinoki"], segs=18)
    k.lathe([(0, 0), (0.084, 0), (0.07, 0.03), (0, 0.045)], (sx, top + 0.13, sz), col("#ffffff"), segs=16)
    k.lathe([(0, 0), (0.08, 0), (0.09, 0.12), (0.076, 0.12), (0, 0.12)], (sx + 0.2, top, sz + 0.12), PAL["cedarMid"],
            segs=18)
    k.lathe([(0, 0), (0.07, 0), (0, 0.001)], (sx + 0.2, top + 0.105, sz + 0.12), col("#5a8ac0"), segs=16)
    k.tube([(sx + 0.2, top + 0.12, sz + 0.12), (sx + 0.26, top + 0.26, sz + 0.06)], PAL["bamboo"], rx=0.01, ry=0.01,
           segs=6)


def banners(k, zb):
    """Tall tournament banners (nobori) on bamboo poles against the back wall: a bright cloth with
    a darker band at the top, loops along the pole side, and simple bold shapes in place of a
    wrestler's name, so nothing reads as writing."""
    for x, hw, y0, y1, cloth, ink in BANNERS:
        z = zb + 0.12
        side = -1 if x < 0 else 1
        px = x + side * (hw + 0.03)
        k.tube([(px, 0.34, z), (px, y1 + 0.25, z)], PAL["bamboo"], rx=0.022, ry=0.022, segs=8)
        k.tube([(px, y1 + 0.02, z), (x - side * hw, y1 + 0.02, z)], PAL["bamboo"], rx=0.014, ry=0.014, segs=6)
        # the cloth takes the stall's interior glow, so the banners go dark with the stall when it's full
        k.box((x, (y0 + y1) / 2, z), (hw, (y1 - y0) / 2, 0.012), cloth, r=0.006, mat=MAT["interior"], ow=0.6)
        k.box((x, y1 - 0.07, z + 0.014), (hw, 0.07, 0.004), ink, r=0.002, ow=0.0)
        for i in range(6):
            yy = y1 - 0.02 - i * (y1 - y0 - 0.04) / 5.5
            k.box((px - side * 0.005, yy, z + 0.002), (0.02, 0.025, 0.02), cloth, r=0.006, ow=0.3)
        # simple bold shapes in place of a name: a ring crest near the top, then a chunky lozenge
        # and a band near the foot
        k.box((x, y0 + 0.07, z + 0.014), (hw, 0.05, 0.004), ink, r=0.002, ow=0.0)
        cy = y1 - 0.38
        k.add(wrap_emblem(lambda u, v, x=x, cy=cy: 0.09 < math.hypot(u - x, v - cy) < 0.16, lambda u, v, hh, z=z: (u, v,
              z + 0.016 + hh), (x, cy), 0.2, 64, 3, 0.004, 0.0), None, ink, ow=0.0)
        ly = (y0 + 0.2 + cy - 0.2) / 2
        k.add(wrap_emblem(lambda u, v, x=x, ly=ly: abs(u - x) / 0.15 + abs(v - ly) / 0.3 < 1.0, lambda u, v, hh, z=z: (u, v,
              z + 0.016 + hh), (x, ly), 0.32, 64, 3, 0.004, 0.0), None, ink, ow=0.0)


def base():
    k = Kit()
    post_x, zf, zb, fy = D["postX"], D["postZF"], D["postZB"], D["floorY"]
    k.box((0, fy / 2, -0.06), (1.62, fy / 2, 1.06), PAL["cedarDark"], r=0.04)
    k.box((0, 0.27, 1.0), (1.5, 0.1, 0.06), PAL["cedarMid"], r=0.025)
    k.box((0, 0.085, 1.24), (0.98, 0.085, 0.2), PAL["cedar"], r=0.03)
    housing = Kit()
    lenses = pip_bar(housing, PIP_C, 3, 0.27, r_lens=0.066, bar=(0.42, 0.075, 0.02), bar_color=col("#2a1915"),
                     ring=PAL["brass"])
    # four corner posts, each with a band of its direction's cloth near the top
    posts = ((-1, zf, DIRS[0]), (1, zf, DIRS[1]), (1, zb, DIRS[2]), (-1, zb, DIRS[3]))
    for s, z, cloth in posts:
        k.box((s * post_x, 1.42, z), (0.09, 1.1, 0.09), PAL["cedarDark"], r=0.03)
        k.box((s * post_x, 2.18, z), (0.1, 0.16, 0.1), cloth, r=0.03, ow=0.6)
    for s in (-1, 1):
        k.box((s * post_x, D["lintelY"], -0.06), (0.08, 0.08, 0.96), PAL["cedar"], r=0.03)
    k.box((0, D["lintelY"], zf), (1.5, 0.09, 0.1), PAL["cedar"], r=0.03)
    k.box((0, D["lintelY"], zb), (1.5, 0.09, 0.1), PAL["cedar"], r=0.03)
    # a short purple drape (mizuhiki-maku) under the front beam, as hung round a sumo ring's
    # roof, with white crests (mostly under the eave from the street camera)
    k.box((0, D["lintelY"] - 0.14, zf + 0.06), (1.42, 0.07, 0.012), col("#5a3a86"), r=0.01, ow=0.6)
    for i in range(-2, 3):
        k.add(wrap_emblem(lambda u, v, i=i: math.hypot(u - i * 0.55, v) < 0.04, lambda u, v, hh: (u, v + D["lintelY"] -
              0.14, zf + 0.072 + hh), (i * 0.55, 0.0), 0.06, 24, 3, 0.004, 0.0), None, col("#ece4d2"), ow=0.0)
    # a warm lamplit reed screen (yoshizu) across the back, behind the banners
    k.box((0, 1.42, zb - 0.02), (1.32, 1.06, 0.03), col("#efc489", 0.62), r=0.01, mat=MAT["interior"], ow=0.3)
    for i in range(-21, 22):
        k.box((i * 0.062, 1.42, zb + 0.016), (0.006, 1.05, 0.008), col("#b08450"), r=0.002, ow=0.0)
    for y in (0.62, 2.22):
        k.box((0, y, zb + 0.03), (1.32, 0.02, 0.015), PAL["cedarDark"], r=0.005, ow=0.0)
    ring(k)
    banners(k, zb)
    return k, housing, lenses


def main():
    reset_scene()
    root = empty("StallSumo")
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
    empty("Anchor_Guest", (0.0, RING["top"], 0.42), root)
    # where guests stand (GuestArea: the game's shared layout fits any number into one line here):
    # across the ring's top, inside its straw edge, so a pair stands on the mound facing each other
    area = empty("GuestArea", (0.0, RING["top"], 0.2), root)
    area["hw"], area["hd"], area["bow"] = 0.7, 0.14, 0.0
    export_glb(out_path("assets/models/stall_sumo.glb"))


main()

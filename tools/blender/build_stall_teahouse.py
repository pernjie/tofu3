"""Teahouse (Service / Joy) -> assets/models/stall_teahouse.glb

An indoor rest stop where guests settle in and recover (the stall's ability: a guest served here
leaves Refreshed). Across the back of the floor runs a long low bench (shogi) draped in red felt
(hi-mosen), as at the roadside and shrine teahouses (chaya) of Edo prints, with plump cushions
(zabuton) along it; the guests sit along it. Behind it stands a four-panel folding screen
(byobu) in a shallow zigzag, facing the street so it shows over the guests' heads: gold leaf with
one big old plum tree, its bough arching across the top in red and white blossom, after Ogata
Korin's Red and White Plum Blossoms (c. 1710s), so the stall reads as a calm room to rest in. On the floor at the front right, low and small, a lacquer tray with a side-handled teapot
(kyusu) and two cups: the only tea, and no food (it is a Joy stall, not a Food stall, and looks
nothing like Barley Tea's big kettle on its brazier). The screen behind the bench is warm lamplit
paper; it and the byobu's painting dim with the stall. Props only. Same node names as the Shadow
Theatre, so StreetStall drives it as a service stall; it carries no roof (the game puts the roof
for its need on it).

Run: blender --background --factory-startup --python tools/blender/build_stall_teahouse.py [-- --out=PATH]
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
    m_from_basis,
    out_path,
    m_translate,
    reset_scene,
    superellipsoid,
    surface,
)
from edo_stall_kit import PAL, pip_bar  # noqa: E402
from stall_roofs import HOOK_Y, STALL_HOOK_X  # noqa: E402

D = {"postX": 1.4, "postZF": 0.86, "postZB": -0.98, "floorY": 0.34, "lintelY": 2.5}
HOOKS = [(-STALL_HOOK_X, HOOK_Y, 1.22), (STALL_HOOK_X, HOOK_Y, 1.22)]
PIP_C = (0.0, 0.27, 1.06)
# the long low bench across the back-left of the floor: its span, depth centre, half depth and
# seat height above the floor
BENCH = {"x0": -1.16, "x1": 1.16, "z": 0.1, "hd": 0.22, "h": 0.26}
# the folding screen's hinge line on the floor, left to right: four panels in a shallow zigzag
# standing behind the bench, facing the street, its top just under the eave's edge as the street
# camera sees it, so the painting's top (the plum bough) shows over the guests' heads
SCREEN_PTS = tuple((-1.2 + 0.6 * i, -0.62 - 0.1 * (i % 2)) for i in range(5))
SCREEN_Y = (0.4, 1.8)
# where guests sit: the game's shared layout fits any number of guests into one line along the
# bench, four at full size
AREA = {"centre": (0.0, D["floorY"] + 0.12, 0.34), "hw": 0.95, "hd": 0.12, "bow": 0.0}

# the plum painting, in screen units (u along the unfolded panels, v up from the screen's foot):
# the trunk and bough as segments (start, end, thickness at each end), then the blossoms
# (the street camera sees the screen up to about v 1.15 under the eave, and four guests' heads
# reach about v 1.0, so the bough runs at v 0.8..1.0 and its blossoms crowd that band, where they
# show above and between the heads)
_PTS = ((0.26, 0.0), (0.4, 0.3), (0.26, 0.56), (0.46, 0.86), (0.9, 0.96), (1.36, 0.88), (1.8, 0.98),
        (2.3, 0.9))
_RAD = (0.09, 0.075, 0.066, 0.055, 0.044, 0.034, 0.026, 0.018)
BOUGH_SEGS = tuple((_PTS[i], _PTS[i + 1], _RAD[i], _RAD[i + 1]) for i in range(len(_PTS) - 1)) + (
    ((0.9, 0.96), (1.0, 1.1), 0.024, 0.012), ((1.36, 0.88), (1.46, 1.06), 0.02, 0.01),
    ((1.8, 0.98), (1.92, 1.1), 0.016, 0.008), ((0.46, 0.86), (0.3, 1.04), 0.022, 0.01),
    ((1.36, 0.88), (1.5, 0.72), 0.018, 0.008), ((0.26, 0.56), (0.1, 0.78), 0.024, 0.01))
BLOSSOMS = tuple(((u, v), r, white) for u, v, r, white in (
    (0.1, 0.82, 0.075, True), (0.3, 1.04, 0.075, False), (0.58, 0.96, 0.08, True), (0.74, 1.06, 0.08, False),
    (0.96, 1.1, 0.07, True), (1.1, 0.98, 0.08, False), (1.26, 1.06, 0.075, True), (1.46, 1.08, 0.08, False),
    (1.6, 0.96, 0.075, True), (1.9, 1.1, 0.075, False), (2.02, 0.98, 0.075, True), (2.24, 1.0, 0.075, False),
    (2.36, 0.86, 0.065, True), (1.52, 0.72, 0.06, False), (0.66, 0.84, 0.06, False), (0.12, 0.7, 0.06, False)))
GOLD = col("#d8a444", 0.3)
GOLD_DEEP = col("#b8862e", 0.24)
TRUNK = col("#3a2418", 0.05)
BLOSSOM = col("#e04848", 0.32)
BLOSSOM_W = col("#f4ece0", 0.36)
BLOSSOM_HEART = col("#f2c84a", 0.34)
LACQUER_BLACK = col("#1e1614")
FELT = col("#c4363a")
FELT_DARK = col("#9a2a30")


def bench(k):
    """A long low bench (shogi): plain cedar on square legs, draped in red felt that hangs a
    little over the front, with a flat cushion (zabuton) at each end."""
    x0, x1, z, hd, h = BENCH["x0"], BENCH["x1"], BENCH["z"], BENCH["hd"], BENCH["h"]
    fy = D["floorY"]
    xc, hw = (x0 + x1) / 2, (x1 - x0) / 2
    top = fy + h
    k.box((xc, top - 0.03, z), (hw, 0.03, hd), PAL["cedar"], r=0.012)
    for sx in (x0 + 0.08, xc, x1 - 0.08):
        for sz in (-1, 1):
            k.box((sx, fy + (h - 0.06) / 2, z + sz * (hd - 0.05)), (0.03, (h - 0.06) / 2, 0.03), PAL["cedarDark"],
                  r=0.008)
    # the red felt, over the top and hanging down the front
    k.box((xc, top + 0.008, z + 0.01), (hw - 0.04, 0.01, hd + 0.01), FELT, r=0.006, ow=0.5)
    k.box((xc, top - 0.06, z + hd + 0.02), (hw - 0.04, 0.07, 0.008), FELT_DARK, r=0.004, ow=0.5)
    # plump flat cushions (zabuton) along the bench, in a few colours, each with a centre tuft
    for i, x in enumerate((-0.86, -0.29, 0.29, 0.86)):
        c = (PAL["indigoCloth"], col("#c89a3a"), col("#5a7a4a"), col("#b0523a"))[i]
        k.add(superellipsoid(0.17, 0.055, 0.16, 0.35, 0.35, 20, 10), m_translate((x, top + 0.066, z - 0.01)), c,
              ow=0.6)
        k.sphere((x, top + 0.12, z - 0.01), 0.018, col("#e8d8b0"), sy=0.6, ow=0.4)


def _seg_dist(p, a, b):
    """Distance from p to segment ab, and how far along it (0..1) the nearest point is."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy)))
    return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy), t


def painting_colour(u, v, w, hgt):
    """The screen's painting at u (0..w along the unfolded panels) and v (0..hgt up): gold leaf and
    one big old plum tree, after Korin: a gnarled trunk rising at the left and one long bough
    arching right across the top, with a few twigs, and big red and white blossoms along the bough,
    high up, where they show over the heads of a full bench."""
    p = (u, v)
    for (a, b, r0, r1) in BOUGH_SEGS:
        d, t = _seg_dist(p, a, b)
        if d < r0 + (r1 - r0) * t:
            return TRUNK
    for (c, r, white) in BLOSSOMS:
        if math.hypot(u - c[0], v - c[1]) < r:
            if math.hypot(u - c[0], v - c[1]) < r * 0.28:
                return BLOSSOM_HEART
            return BLOSSOM_W if white else BLOSSOM
    # a faint band of deeper gold low down, as the ground
    return GOLD_DEEP if v < 0.18 * hgt else GOLD


def byobu(k):
    """A four-panel folding screen standing in a shallow zigzag: each panel a thin board painted on its
    front, in a black lacquer frame."""
    y0, y1 = SCREEN_Y
    hgt = y1 - y0
    lens = [math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(SCREEN_PTS, SCREEN_PTS[1:])]
    w = sum(lens)
    u0 = 0.0
    for (a, b), ln in zip(zip(SCREEN_PTS, SCREEN_PTS[1:]), lens):
        d = ((b[0] - a[0]) / ln, 0.0, (b[1] - a[1]) / ln)
        n = (-d[2], 0.0, d[0])
        if n[2] < 0:
            n = (-n[0], 0.0, -n[2])
        # the painted face, finely divided so the painting's vertex colours hold their shapes
        m = m_from_basis(d, (0.0, 1.0, 0.0), n, (a[0], y0, a[1]))

        def sheet(s, t, ln=ln):
            return (s * ln, t * hgt, 0.0)

        def paint(p, a=a, d=d, u0=u0):
            u = u0 + (p[0] - a[0]) * d[0] + (p[2] - a[1]) * d[2]
            return painting_colour(u, p[1] - y0, w, hgt)

        k.add(surface(sheet, 40, 130, hint=(0.0, 0.0, 1.0), thick=0.02), m, GOLD, color_fn=paint,
              mat=MAT["interior"], ow=0.3)
        # the black lacquer frame round the panel
        cx, cz = (a[0] + b[0]) / 2 + n[0] * 0.012, (a[1] + b[1]) / 2 + n[2] * 0.012
        ry = math.atan2(d[0], d[2]) - math.pi / 2
        for yy in (y0, y1):
            k.box((cx, yy, cz), (ln / 2 + 0.012, 0.024, 0.016), LACQUER_BLACK, r=0.006, ry=ry)
        for e in (a, b):
            k.box((e[0] + n[0] * 0.012, (y0 + y1) / 2, e[1] + n[2] * 0.012), (0.011, hgt / 2 + 0.02, 0.014),
                  LACQUER_BLACK, r=0.004)
        u0 += ln


def tea_set(k):
    """Low and small on the floor at the front right: a round lacquer tray with a side-handled
    teapot (kyusu) and two cups."""
    fy = D["floorY"]
    x, z = 1.0, 0.6
    k.lathe([(0, 0), (0.2, 0), (0.21, 0.03), (0.19, 0.03), (0.19, 0.015), (0, 0.015)], (x, fy, z), PAL["lacquer"],
            segs=28)
    px, pz, py = x - 0.06, z - 0.02, fy + 0.015
    k.lathe([(0, 0), (0.06, 0), (0.08, 0.04), (0.075, 0.08), (0.04, 0.1), (0.045, 0.11), (0, 0.11)], (px, py, pz),
            col("#4a5a3a"), segs=20, ow=0.6)
    k.sphere((px, py + 0.125, pz), 0.018, col("#4a5a3a"), ow=0.5)
    k.tube([(px + 0.06, py + 0.04, pz + 0.02), (px + 0.12, py + 0.08, pz + 0.05)], col("#4a5a3a"), rx=0.012,
           ry=0.012, segs=6)
    k.tube([(px - 0.06, py + 0.05, pz - 0.03), (px - 0.14, py + 0.06, pz - 0.09)], col("#4a5a3a"), rx=0.016,
           ry=0.016, segs=6)
    for cx, cz in ((x + 0.08, z + 0.06), (x + 0.11, z - 0.06)):
        k.lathe([(0, 0), (0.025, 0), (0.04, 0.05), (0.036, 0.05), (0.022, 0.006), (0, 0.006)], (cx, py, cz),
                col("#efe4cf"), segs=16, ow=0.5)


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
    # a short tea-green valance under the front beam
    k.box((0, D["lintelY"] - 0.14, zf + 0.06), (1.42, 0.07, 0.012), col("#3e5e3a"), r=0.01, ow=0.6)
    # a warm lamplit paper screen across the back, in a lattice
    k.box((0, 1.42, zb - 0.02), (1.32, 1.06, 0.03), col("#f4c48a", 0.64), r=0.01, mat=MAT["interior"], ow=0.3)
    for i in range(-2, 3):
        k.box((i * 0.52, 1.42, zb + 0.016), (0.012, 1.05, 0.01), PAL["cedar"], r=0.003, ow=0.0)
    for y in (0.9, 1.5, 2.1):
        k.box((0, y, zb + 0.018), (1.32, 0.012, 0.01), PAL["cedar"], r=0.003, ow=0.0)
    # tatami underfoot, pale green-gold with dark borders
    k.box((0, fy + 0.008, 0.0), (1.3, 0.008, 0.86), col("#c8b872"), r=0.004, ow=0.3)
    for x in (-0.65, 0.65):
        k.box((x, fy + 0.018, 0.0), (0.012, 0.003, 0.86), col("#2a3a2a"), r=0.001, ow=0.0)
    bench(k)
    byobu(k)
    tea_set(k)
    return k, housing, lenses


def main():
    reset_scene()
    root = empty("StallTeahouse")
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
    # the guests sit along the bench: the game's shared layout fits any number into this line
    empty("Anchor_Guest", AREA["centre"], root)
    area = empty("GuestArea", AREA["centre"], root)
    for key in ("hw", "hd", "bow"):
        area[key] = AREA[key]
    export_glb(out_path("assets/models/stall_teahouse.glb"))


main()

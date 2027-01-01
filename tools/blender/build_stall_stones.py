"""Stone Stacking (Service / Joy) -> assets/models/stall_stones.glb

A quiet stone-balancing booth for one: the guest stands on a plain straw mat in the middle, with a
few loose flat stones laid along its front as if a stack is under way. On a low wooden stand at
the right rises a tall cairn of chunky river stones, dark beneath and light on top, a little moss on two, each smaller
than the one below and leaning further as it climbs, as if it might just hold; a half-height
stack stands on the floor at the left, and a basket of spare pebbles at the front corner. The
paper screen behind is painted with a big pale moon over low ink-wash hills. Props only: the stones are
flat, dark and uneven, never round and pale, so the piles can't read as figures (raked gravel
read as a striped futon, and belongs to the Zen Garden). Stacking stones as offerings was common
at Japanese shrines and roadsides; a stone-stacking game stall is our invention. The screen and
its painting dim with the stall. Same node names as the Shadow Theatre, so
StreetStall drives it as a service stall; it carries no roof (the game puts the roof for its need
on it).

Run: blender --background --factory-startup --python tools/blender/build_stall_stones.py [-- --out=PATH]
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
    m_rot_z,
    m_translate,
    out_path,
    reset_scene,
    superellipsoid,
    wrap_emblem,
)
from edo_stall_kit import PAL, pip_bar  # noqa: E402
from stall_roofs import HOOK_Y, STALL_HOOK_X  # noqa: E402

D = {"postX": 1.4, "postZF": 0.86, "postZB": -0.98, "floorY": 0.34, "lintelY": 2.5}
HOOKS = [(-STALL_HOOK_X, HOOK_Y, 1.22), (STALL_HOOK_X, HOOK_Y, 1.22)]
PIP_C = (0.0, 0.27, 1.06)
# the cairn stands at one side (a lone guest stands in the middle): its stand's centre and top,
# then each stone's half-width, half-height, sideways offset and tilt, from the bottom up
CAIRN = {"x": 0.86, "z": -0.1, "stand": 0.66}
# (half-width, half-height, sideways offset, tilt) from the bottom up: seven chunky, uneven stones,
# the stack leaning a little further right as it climbs
STONES = [(0.36, 0.1, -0.05, 0.05), (0.32, 0.095, -0.02, -0.07), (0.28, 0.1, 0.015, 0.09), (0.25, 0.09, 0.045, -0.05),
          (0.22, 0.092, 0.075, 0.1), (0.18, 0.085, 0.1, -0.08), (0.14, 0.08, 0.12, 0.07)]
# the half-height stack on the floor at the left, leaning the other way
SMALL = {"x": -0.96, "z": -0.18}
SMALL_STONES = [(0.27, 0.085, 0.0, -0.06), (0.23, 0.08, -0.025, 0.08), (0.19, 0.078, -0.05, -0.05), (0.15, 0.072,
                -0.07, 0.09)]
# each stone shades from a dark charcoal underside to a light, warm top, so stacked stones part
# with a clear light edge; both warm, because the night light turns plain grey lavender, the
# guests' own colour
STONE_DARK = ((0.045, 0.042, 0.04), (0.055, 0.05, 0.046), (0.04, 0.038, 0.036), (0.06, 0.055, 0.05))
STONE_TOP = ((0.34, 0.31, 0.25), (0.39, 0.35, 0.28), (0.31, 0.29, 0.24), (0.42, 0.38, 0.3))
SLATE = tuple(col("#%02x%02x%02x" % tuple(int(255 * c) for c in d)) for d in STONE_DARK) * 3
MOSS = col("#7fb040", 0.12)
GRAVEL = col("#d9d2c2")
GRAVEL_LINE = col("#b9b0a0")


def stone(k, c, hw, hh, tilt, color, turn=0.0, depth=0.8, moss=False, shade=0):
    """A chunky river stone: a squashed slab with rounded edges (boxier than an egg, so it reads as
    hard stone and not a cushion), tipped a little, dark underneath and light on top; a patch of
    moss on the front rim of some."""
    g = superellipsoid(hw, hh, hw * depth, 0.5, 0.7, 24, 12)
    m = m_chain(m_translate(c), m_rot_y(turn), m_rot_z(tilt), m_rot_x(0.5 * tilt))
    lo, hi = STONE_DARK[shade % 4], STONE_TOP[shade % 4]

    def shading(p, cy=c[1], hh=hh, lo=lo, hi=hi):
        t = min(max((p[1] - cy) / hh * 0.8 + 0.35, 0.0), 1.0) ** 1.6
        return (lo[0] + (hi[0] - lo[0]) * t, lo[1] + (hi[1] - lo[1]) * t, lo[2] + (hi[2] - lo[2]) * t, 0.0)

    k.add(g, m, color, ow=0.7, color_fn=shading)
    if moss:
        # on the stone's front rim, where the street can see it (a stone above covers its top)
        k.add(superellipsoid(hw * 0.42, hh * 0.55, hw * 0.14, 0.8, 0.8, 14, 6),
              m_chain(m, m_translate((-hw * 0.25, hh * 0.15, hw * depth * 0.92))), MOSS, ow=0.3)


def cairn(k):
    x, z, top = CAIRN["x"], CAIRN["z"], CAIRN["stand"]
    fy = D["floorY"]
    # a low wooden stand on four stubby legs
    k.box((x, top - 0.04, z), (0.36, 0.04, 0.3), PAL["hinoki"], r=0.015)
    for sx in (-1, 1):
        for sz in (-1, 1):
            k.box((x + sx * 0.3, (fy + top - 0.08) / 2, z + sz * 0.24), (0.035, (top - 0.08 - fy) / 2, 0.035),
                  PAL["cedar"], r=0.01)
    y = top
    for i, (hw, hh, dx, tilt) in enumerate(STONES):
        y += hh * 0.9
        stone(k, (x + dx, y, z), hw, hh, tilt, SLATE[i], turn=0.7 * i, depth=0.7 + 0.08 * (i % 3), moss=i in (1, 4),
              shade=i)
        y += hh * 0.9


def small_stack(k):
    """A half-height stack on the floor at the left: it fills that side, and still shows when a
    guest's held lantern covers the tall one."""
    x, z = SMALL["x"], SMALL["z"]
    y = D["floorY"]
    for i, (hw, hh, dx, tilt) in enumerate(SMALL_STONES):
        y += hh * 0.9
        stone(k, (x + dx, y, z), hw, hh, tilt, SLATE[(i + 3) % len(SLATE)], turn=1.1 * i, moss=i == 1, shade=i + 1)
        y += hh * 0.9


def mat(k):
    """A plain straw mat (goza) on the floor where the guest stands, with loose stones along its
    front."""
    fy = D["floorY"]
    k.box((-0.1, fy + 0.012, 0.28), (0.8, 0.012, 0.46), col("#d8b86a"), r=0.006, ow=0.4)
    for i in range(-7, 8):
        k.box((-0.1 + i * 0.105, fy + 0.026, 0.28), (0.004, 0.002, 0.45), col("#b0904a"), r=0.001, ow=0.0)
    k.box((-0.1, fy + 0.026, 0.28 + 0.455), (0.8, 0.004, 0.012), PAL["indigoCloth"], r=0.002, ow=0.0)
    k.box((-0.1, fy + 0.026, 0.28 - 0.455), (0.8, 0.004, 0.012), PAL["indigoCloth"], r=0.002, ow=0.0)
    # a few loose flat stones laid along the front of the mat, as if a stack is under way
    for i, (dx, dz, hw, turn) in enumerate(((-0.5, 0.0, 0.14, 0.3), (-0.3, 0.08, 0.1, 1.4), (0.3, 0.04, 0.12, 2.2))):
        stone(k, (-0.1 + dx, fy + 0.05, 0.62 + dz), hw, 0.032, 0.04 * (i - 1), SLATE[i + 2], turn=turn, shade=i)
    # two of them already started as a little pile of two
    stone(k, (0.2, fy + 0.11, 0.66), 0.08, 0.03, 0.08, SLATE[5], turn=0.6, shade=3)


def basket(k):
    """A shallow woven basket of spare pebbles at the front corner."""
    fy = D["floorY"]
    x, z = -1.02, 0.56
    k.lathe([(0, 0), (0.18, 0), (0.24, 0.1), (0.22, 0.1), (0.16, 0.02), (0, 0.02)], (x, fy, z), PAL["bamboo"], segs=24)
    for i in range(9):
        a = i * 2.4
        rr = 0.03 + 0.14 * ((i * 37) % 10) / 10.0
        stone(k, (x + rr * math.cos(a), fy + 0.08 + 0.02 * (i % 2), z + rr * math.sin(a)), 0.05, 0.028,
              0.1 * ((i % 3) - 1), SLATE[i % len(SLATE)], turn=a, shade=i)


def painting(k, z):
    """An ink-wash night scene on the paper screen: one big pale moon over two layers of low misty
    hills. Soft tones that
    take the screen's glow (so they dim with it) and sit behind the dark stacks."""
    # high at the left, between the guest and the small stack: the eave hides the top of the
    # screen, and a guest standing in the middle would hide a moon behind them
    moon_c, moon_r = (-0.5, 1.36), 0.3
    k.add(wrap_emblem(lambda u, v: math.hypot(u - moon_c[0], v - moon_c[1]) < moon_r,
                      lambda u, v, h2: (u, v, z + h2), moon_c, moon_r + 0.02, 96, 4, 0.002, 0.0), None,
          col("#e2e4da", 0.42), mat=MAT["interior"], ow=0.0)
    # (a cool cream, glowing no more than the paper: a warmer, brighter moon read as a setting sun
    # and its glow spilled onto the roof)
    # soft blue-grey washes, low so the moon stays clear above them
    layers = (  # (colour, base height, hill height, ripple, phase)
        (col("#b4b6bc", 0.5), 0.98, 0.34, 2.3, 0.4),
        (col("#9ca0ac", 0.46), 0.74, 0.28, 3.4, 2.1),
    )
    for i, (c, y0, hh, f, ph) in enumerate(layers):

        def hill(u, v, y0=y0, hh=hh, f=f, ph=ph):
            ridge = y0 + hh * (0.55 + 0.45 * math.sin(u * f + ph)) * (0.7 + 0.3 * math.sin(u * 1.3 * f + 2 * ph))
            return v < ridge and v > 0.42 and abs(u) < 1.3

        k.add(wrap_emblem(hill, lambda u, v, h2, i=i: (u, v, z + 0.004 + 0.002 * i + h2), (0.0, 0.9), 1.4, 200, 4,
                          0.002, 0.0), None, c, mat=MAT["interior"], ow=0.0)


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
    # a short indigo valance under the front beam
    k.box((0, D["lintelY"] - 0.14, zf + 0.06), (1.42, 0.07, 0.012), PAL["indigoCloth"], r=0.01, ow=0.6)
    # a warm lamplit paper screen across the back, painted with a quiet ink-wash river valley
    k.box((0, 1.42, zb - 0.02), (1.32, 1.06, 0.03), col("#f0c48e", 0.62), r=0.01, mat=MAT["interior"], ow=0.3)
    painting(k, zb + 0.012)
    for y in (0.37, 2.47):
        k.box((0, y, zb + 0.02), (1.34, 0.025, 0.02), PAL["cedar"], r=0.005, ow=0.0)
    mat(k)
    cairn(k)
    small_stack(k)
    basket(k)
    return k, housing, lenses


def main():
    reset_scene()
    root = empty("StallStones")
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
    # the guest stands on the straw mat in the middle
    empty("Anchor_Guest", (0.0, D["floorY"] + 0.02, 0.42), root)
    # where guests stand (GuestArea: the game's shared layout fits any number into one line here):
    # on the straw mat between the two stacks and in front of them, so the cairn and the small stack stay in view
    area = empty("GuestArea", (0.0, D["floorY"] + 0.02, 0.6), root)
    area["hw"], area["hd"], area["bow"] = 0.55, 0.14, 0.0
    export_glb(out_path("assets/models/stall_stones.glb"))


main()

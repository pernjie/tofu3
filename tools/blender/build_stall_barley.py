"""Barley Tea (Product / Food) -> assets/models/stall_barley.glb

An Edo summer-night barley-tea stall (mugiyu), the same size as every other stall; like them it
carries no roof (the game puts the Food roof on it, build_stall_roofs.py). Hot roasted barley tea
was sold from night stalls in Edo summers, with their lanterns up in every neighbourhood and
benches for the cool evening. The main item is a big round iron kettle with a long spout, a tall
bail handle and a lidded top, steaming over a clay brazier in the middle of the counter, standing
out against the lamplit back wall, with one soft curling wisp of steam from the spout (the game's
steam in its "wisp" style, StreetModels.STALL_MODELS). Beside it a tall bunch of golden barley
stands in an indigo jar, saying barley tea; in front, a basket of roasted barley (its heap is the
stock, Griddle_*), on the right a tray of teacups (Counter_*) and a square paper stand lantern
marked with an ear of barley (square and standing, unlike the round hanging enhancement
lanterns). Same node
names as the Smelly Tofu, so StreetStall drives it as a product stall.

Run: blender --background --factory-startup --python tools/blender/build_stall_barley.py [-- --out=PATH]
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
    wrap_emblem,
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
# the kettle on its brazier, centred on the counter: centre x/z, the brazier's top, the kettle's
# body radius and height, and its spout and handle
KETTLE = {"x": -0.02, "z": 0.86, "brazier": TOP + 0.2, "r": 0.5, "h": 0.66}

IRON = col("#2b2630")
IRON_HI = col("#5a5260")
# golden, saturated like the Pilgrim's straw hat, so it stays gold and not orange or pink at night
BARLEY = col("#f2c458", 0.1)
BARLEY_DARK = col("#c48a34")
STRAW = col("#f0bf55", 0.12)
STRAW_DARK = col("#c4872e", 0.08)
# a tall bunch of barley stalks standing in a jar beside the kettle: the jar's place and the
# stalks' height
BUNCH = {"x": -1.08, "z": 0.66, "top": 2.02}
TEA = col("#8a4a1e")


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
    """The lamplit back wall, left plain so the kettle's outline stands out against it (dried barley
    sheaves hung on it read as bunting at street size)."""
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


def brazier(k):
    """A round clay brazier (shichirin) with glowing coals showing at its draught window."""
    x, z, top = KETTLE["x"], KETTLE["z"], KETTLE["brazier"]
    k.lathe([(0, 0), (0.3, 0), (0.33, 0.04), (0.32, top - TOP - 0.03), (0.34, top - TOP), (0, top - TOP)], (x, TOP, z),
            PAL["clay"], segs=32)
    k.lathe([(0, 0), (0.35, 0), (0.35, 0.02), (0, 0.02)], (x, top - 0.02, z), PAL["clayDark"], segs=32, ow=0.4)
    # the draught window at the front, glowing
    k.box((x, TOP + 0.1, z + 0.31), (0.1, 0.05, 0.03), col("#ff6a2a", 0.9), mat=MAT["hot"], r=0.02, ow=0.3)
    k.box((x, TOP + 0.1, z + 0.325), (0.12, 0.07, 0.01), PAL["clayDark"], r=0.02, ow=0.0)


def kettle(k):
    """The big round iron kettle: a wide squat body, a shoulder ring, a flat lid with a brass knob,
    a long spout rising out to the right and a tall arched handle on two lugs."""
    x, z, y0, r, h = KETTLE["x"], KETTLE["z"], KETTLE["brazier"], KETTLE["r"], KETTLE["h"]
    prof = [(0, 0), (r * 0.55, 0), (r * 0.9, h * 0.12), (r, h * 0.4), (r * 0.92, h * 0.7), (r * 0.62, h * 0.9),
            (r * 0.5, h * 0.93), (0, h * 0.93)]
    k.lathe(prof, (x, y0, z), IRON, segs=40)
    # a raised band round the shoulder catches the light
    k.lathe([(0, 0), (r * 0.99, 0), (r * 1.02, 0.025), (r * 0.99, 0.05), (0, 0.05)], (x, y0 + h * 0.5, z), IRON_HI,
            segs=40, ow=0.3)
    # the lid and its knob
    k.lathe([(0, 0), (r * 0.56, 0), (r * 0.55, 0.03), (r * 0.4, 0.07), (0, 0.08)], (x, y0 + h * 0.93, z), IRON_HI,
            segs=32)
    k.lathe([(0, 0), (0.05, 0), (0.06, 0.04), (0.035, 0.08), (0, 0.09)], (x, y0 + h * 0.93 + 0.07, z),
            PAL["brass"], segs=16)
    # the spout: out of the body's lower right, curving up and out, tapering to its tip
    sp = [(x + r * 0.85, y0 + h * 0.3, z + 0.06), (x + r + 0.14, y0 + h * 0.42, z + 0.1),
          (x + r + 0.28, y0 + h * 0.64, z + 0.12), (x + r + 0.36, y0 + h * 0.9, z + 0.13)]
    k.tube(sp, IRON, rx=0.075, ry=0.075, segs=14, radius_fn=lambda t: 1.0 - 0.45 * t)
    k.lathe([(0, 0), (0.042, 0), (0.046, 0.02), (0, 0.02)], sp[-1], IRON_HI, segs=14)
    # the handle: two lugs on the shoulder and a tall bail arching over the lid
    hy = y0 + h * 0.86
    for s in (-1, 1):
        k.box((x + s * r * 0.62, hy + 0.02, z), (0.03, 0.05, 0.035), IRON_HI, r=0.012)
    arch = [(x + r * 0.62 * math.cos(a), hy + 0.05 + 0.38 * math.sin(a), z)
            for a in [math.pi * i / 16 for i in range(17)]]
    k.tube(arch, IRON, rx=0.03, ry=0.03, segs=10)
    # a bamboo grip wrapped round the top of the handle
    grip = [(x + r * 0.62 * math.cos(a), hy + 0.05 + 0.38 * math.sin(a), z) for a in
            [math.pi * (0.32 + 0.36 * i / 8) for i in range(9)]]
    k.tube(grip, col("#d89a3a"), rx=0.042, ry=0.042, segs=10, ow=0.6)


STEAM = [(KETTLE["x"] + KETTLE["r"] + 0.36, KETTLE["brazier"] + KETTLE["h"] * 0.9 + 0.08, KETTLE["z"] + 0.13)]


def stand_lantern(k, x, z):
    """A square paper stand lantern (kaku-andon) on short legs, marked with an ear of barley."""
    y0 = TOP
    h, w = 0.46, 0.16
    for sx in (-1, 1):
        for sz in (-1, 1):
            k.box((x + sx * w, y0 + 0.04 + h / 2, z + sz * w), (0.018, h / 2 + 0.04, 0.018), PAL["cedarDark"], r=0.006)
    k.box((x, y0 + 0.07 + h / 2, z), (w - 0.01, h / 2 - 0.02, w - 0.01), col("#ffe2a8", 0.85), mat=MAT["interior"],
          r=0.01, ow=0.4)
    k.box((x, y0 + 0.09 + h, z), (w + 0.02, 0.02, w + 0.02), PAL["cedarDark"], r=0.008)
    # an ear of barley on the front face: a stem with grains either side and a few long awns
    fz = z + w - 0.002

    def ear(u, v):
        if abs(u - x) < 0.007 and v < y0 + 0.07 + h * 0.62:
            return True
        for i in range(5):
            gy = y0 + 0.07 + h * (0.36 + 0.09 * i)
            for s in (-1, 1):
                if ((u - x - s * 0.026) / 0.022) ** 2 + ((v - gy - s * 0.008) / 0.034) ** 2 < 1.0:
                    return True
        return False

    k.add(wrap_emblem(ear, lambda u, v, hh: (u, v, fz + hh), (x, y0 + 0.07 + h / 2), h / 2, 64, 3, 0.004, 0.0), None,
          col("#7a3a1a"), ow=0.0)


def barley_bunch(k):
    """A tall bunch of ripe barley standing in an indigo jar: straight golden stalks fanning out a
    little, each topped with a plump ear and long whiskery awns, tied with a red cord."""
    x, z, top = BUNCH["x"], BUNCH["z"], BUNCH["top"]
    jh = 0.34
    k.lathe([(0, 0), (0.1, 0), (0.15, 0.08), (0.16, 0.2), (0.11, 0.3), (0.09, jh - 0.02), (0.11, jh), (0, jh)],
            (x, TOP, z), PAL["indigoCloth"], segs=24)
    k.lathe([(0, 0), (0.08, 0), (0, 0.001)], (x, TOP + jh - 0.01, z), col("#2a1a10"), segs=16, ow=0.0)
    n = 7
    for i in range(n):
        a = (i - (n - 1) / 2) / ((n - 1) / 2)
        back = 0.05 * ((i * 5) % 3 - 1)
        ear_top = top - 0.12 * a * a - 0.03 * ((i * 7) % 2)
        base_p = (x + 0.02 * a, TOP + jh - 0.02, z + back * 0.3)
        lean = (x + 0.3 * a, ear_top - 0.3, z + back)
        k.tube([base_p, ((base_p[0] + lean[0]) / 2, (base_p[1] + lean[1]) / 2, (base_p[2] + lean[2]) / 2), lean], STRAW,
               rx=0.012, ry=0.012, segs=6, ow=0.4)
        # the ear: a fat braided head of grain, nodding a little outward, and a few long awns
        tip = (lean[0] + 0.1 * a, ear_top, lean[2])
        k.tube([lean, ((lean[0] + tip[0]) / 2 + 0.01 * a, (lean[1] + tip[1]) / 2, lean[2]), tip], BARLEY, rx=0.05,
               ry=0.04, segs=12, ow=0.6, radius_fn=lambda t: 0.4 + 0.75 * math.sin(math.pi * min(1.0, 0.15 + t)))
        for j in range(5):
            gy = lean[1] + 0.05 + 0.045 * j
            gx = lean[0] + (tip[0] - lean[0]) * (gy - lean[1]) / max(tip[1] - lean[1], 1e-3)
            for sd in (-1, 1):
                k.box((gx + sd * 0.028, gy, lean[2] + 0.02), (0.014, 0.02, 0.01), BARLEY_DARK, r=0.006, rz=-0.5 * sd,
                      ow=0.0)
        for j in range(3):
            sd = (j - 1)
            k.tube([tip, (tip[0] + 0.06 * sd + 0.08 * a, tip[1] + 0.16, tip[2])], STRAW_DARK, rx=0.005, ry=0.005, segs=4,
                   ow=0.0)
    k.tube([(x + 0.05, TOP + jh + 0.16, z + 0.02), (x - 0.05, TOP + jh + 0.16, z + 0.02)], PAL["crimson"], rx=0.02,
           ry=0.016, segs=8, ow=0.3)


def base():
    k = Kit()
    frame(k)
    counter(k)
    interior(k)
    brazier(k)
    kettle(k)
    stand_lantern(k, 1.42, 0.66)
    barley_bunch(k)
    # an empty shallow basket for the barley heap, and the cup tray
    k.lathe([(0, 0), (0.22, 0), (0.27, 0.08), (0.25, 0.08), (0.2, 0.02), (0, 0.02)], (-0.8, TOP, 1.02), PAL["bamboo"],
            segs=28)
    k.box((0.96, TOP + 0.02, 0.94), (0.38, 0.02, 0.22), PAL["lacquer"], r=0.012)
    return k


def barley_heap(level):
    """Roasted barley heaped in the basket: a full mound, or a low one."""
    k = Kit()
    h = 0.2 if level == "full" else 0.09
    k.lathe([(0, 0), (0.24, 0), (0.2, h * 0.4), (0.1, h * 0.85), (0, h)], (-0.8, TOP + 0.03, 1.02), BARLEY, segs=28)
    for i in range(18 if level == "full" else 8):
        a = i * 2.4
        rr = 0.06 + 0.15 * ((i * 37) % 10) / 10.0
        y = TOP + 0.03 + h * (1.0 - rr / 0.24) * 0.9
        k.box((-0.8 + rr * math.cos(a), y, 1.02 + rr * math.sin(a)), (0.016, 0.01, 0.01), BARLEY_DARK, r=0.005,
              ry=a, ow=0.0)
    return k


def cups(level):
    """Teacups on the lacquered tray: rows of them upside down, fewer when stock is low."""
    k = Kit()
    spots = [(0.72, 0.84), (0.96, 0.84), (1.2, 0.84), (0.84, 1.04), (1.08, 1.04)]
    n = 5 if level == "full" else 2
    for cx, cz in spots[:n]:
        k.lathe([(0, 0), (0.06, 0), (0.09, 0.05), (0.1, 0.12), (0.088, 0.12), (0.078, 0.06), (0, 0.03)],
                (cx, TOP + 0.04, cz), col("#f2ead8"), segs=20)
        k.lathe([(0, 0), (0.1, 0), (0.1, 0.02), (0, 0.02)], (cx, TOP + 0.1, cz), col("#3a5a9a"), segs=20, ow=0.0)
        k.lathe([(0, 0), (0.08, 0), (0, 0.001)], (cx, TOP + 0.145, cz), TEA, segs=18, ow=0.0)
    return k


def pip_housing(n, gold=False):
    k = Kit()
    lenses = pip_bar(k, PIP_C, n, 0.235, r_lens=0.064, bar=(0.15 + 0.12 * n, 0.1, 0.022), bar_color=col("#2a1915"))
    return k, lenses


def main():
    reset_scene()
    root = empty("StallBarley")
    kit_object("Base", base(), root)
    housing, lenses = pip_housing(5)
    kit_object("PipHousing", housing, root)
    # the game hides the model's pip bar and draws the shared slot markers here (stall_markers.gd)
    empty("Anchor_Markers", (PIP_C[0], PIP_C[1], PIP_C[2] + 0.022), root)
    pips = empty("Pips", parent=root)
    for i, lens in enumerate(lenses):
        kit_object("Pip_%d" % (i + 1), lens, pips)
    stock = empty("Stock", parent=root)
    kit_object("Griddle_Full", barley_heap("full"), stock)
    kit_object("Griddle_Half", barley_heap("half"), stock)
    kit_object("Counter_Full", cups("full"), stock)
    kit_object("Counter_Half", cups("half"), stock)
    empty("LanternHook_L", HOOKS[0], root)
    empty("LanternHook_R", HOOKS[1], root)
    empty("Anchor_LightMain", (0, 2.0 + LIFT, -0.35), root)
    empty("Anchor_LightHot", (KETTLE["x"], TOP + 0.12, KETTLE["z"] + 0.3), root)
    for i, p in enumerate(STEAM):
        empty("Anchor_Steam_%d" % (i + 1), p, root)
    export_glb(out_path("assets/models/stall_barley.glb"))


main()

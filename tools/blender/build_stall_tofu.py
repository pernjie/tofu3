"""Smelly Tofu (Product / Food) -> assets/models/stall_tofu.glb

Port of tofu-stall-study/src/05_stall_tofu.js (post-sightline layout):
counter + griddle lowered 0.13, wok pulled 0.12 forward, front eave trimmed
1.46 -> 1.28, noren parted into side panels against the inner pillars. Since 2026-12-31 it is the
same width as every other stall (stall_roofs.STALL_*) and carries no roof: the game puts the
roof for each stall's need on it (build_stall_roofs.py, StreetStall.set_need).

Run: blender --background --factory-startup --python tools/blender/build_stall_tofu.py [-- --out=PATH]

Node layout (Godot toggles these by name):
  StallTofu
    Base                      deck, posts, counter, interior, noren, griddle station, wok
    PipHousing                the pip bar and its brass cups (hidden in the game)
    Pips/Pip_1..Pip_5         stock pip lenses (UV.x = pip index; look-dev only, hidden in the game)
    Anchor_Markers            front face of the pip bar: the game's shared slot markers sit here
    Stock/Griddle_Full|Griddle_Half|Counter_Full|Counter_Half
    LanternHook_L/R           eave hook points (lantern origin)
    Anchor_LightMain, Anchor_LightHot, Anchor_Steam_1..3
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import (  # noqa: E402
    MAT,
    Kit,
    band_extrude,
    col,
    empty,
    export_glb,
    kit_object,
    lerp,
    m_translate,
    out_path,
    reset_scene,
    surface,
)
from edo_stall_kit import (  # noqa: E402
    PAL,
    pip_bar,
    skewer,
    tofu_cube,
)
from stall_roofs import HOOK_Y, STALL_COUNTER_HW, STALL_HOOK_X  # noqa: E402

D = {
    "postX": 1.5, "postZF": 0.78, "postZB": -0.98,
    "beamY": 2.6, "counterTop": 0.935, "counterFace": 1.045,
    "wokY": 1.07, "wokZ": 0.30,
}
DY = -0.13
HOOKS = [(-STALL_HOOK_X, HOOK_Y, 1.18), (STALL_HOOK_X, HOOK_Y, 1.18)]
PIP_C = (0.0, 0.6 + DY / 2 - 0.005, D["counterFace"])


def base():
    k = Kit()
    post_x, zf, zb, beam_y = D["postX"], D["postZF"], D["postZB"], D["beamY"]
    k.box((0, 0.07, -0.08), (1.72, 0.07, 1.12), PAL["cedarDark"], r=0.03)
    for x in (-post_x, post_x):
        for z in (zf, zb):
            k.box((x, 1.37, z), (0.1, 1.25, 0.1), PAL["cedarDark"], r=0.03, taper=(0.86, 0.86) if z > 0 else None)
            k.box((x, 0.18, z), (0.15, 0.05, 0.15), PAL["stone"], r=0.03)
    k.box((0, beam_y, zf), (1.78, 0.11, 0.1), PAL["cedar"], r=0.03)
    k.box((0, beam_y, zb), (1.78, 0.11, 0.1), PAL["cedar"], r=0.03)
    for x in (-post_x, post_x):
        k.box((x, beam_y, -0.1), (0.09, 0.1, 0.96), PAL["cedar"], r=0.03)
    for x in (-post_x, -0.5, 0.5, post_x):
        k.box((x, beam_y + 0.16, zf), (0.085, 0.07, 0.085), PAL["cedarMid"], r=0.025)
    for s in (-1, 1):
        k.box((s * STALL_HOOK_X, HOOK_Y, 1.18), (0.03, 0.05, 0.03), PAL["cedarDark"], r=0.012, ow=0.5)
        k.tube([(s * STALL_HOOK_X, HOOK_Y + 0.04, 0.86), (s * STALL_HOOK_X, HOOK_Y + 0.04, 1.18)], PAL["cedarDark"], rx=0.025, ry=0.025,
               segs=6, ow=0.5)

    # open front serving counter (lowered 0.13 for the 2.5D sightline)
    cf = D["counterFace"]
    # every stall's counter is the same width (stall_roofs.STALL_COUNTER_HW); the middle panel is
    # wide enough for the shared slot markers' longest row
    chw = STALL_COUNTER_HW
    k.box((0, 0.57 + DY / 2, 0.83), (chw, 0.43 + DY / 2, 0.22), PAL["cedarMid"], r=0.02)
    for x in (-chw + 0.035, -0.95, 0.95, chw - 0.035):
        k.box((x, 0.57 + DY / 2, cf), (0.045, 0.4 + DY / 2, 0.02), PAL["cedarDark"], r=0.012)
    k.box((0, 0.93 + DY, cf), (chw, 0.04, 0.025), PAL["cedarDark"], r=0.015)
    k.box((0, 0.2, cf + 0.005), (chw, 0.06, 0.03), PAL["cedarDark"], r=0.015)
    k.box((0, 1.02 + DY, 0.85), (chw + 0.08, 0.045, 0.3), PAL["hinoki"], r=0.025)
    # the model's own pip bar, for look-dev; in the game StreetStall hides it and draws the shared
    # markers (src/street3d/stall_markers.gd) at Anchor_Markers, its front face
    housing = Kit()
    lenses = pip_bar(housing, PIP_C, 5, 0.235, r_lens=0.064, bar=(0.6, 0.1, 0.022), bar_color=col("#2a1915"))

    # golden-amber diorama box
    amber_lo, amber_hi = (1.0, 0.6, 0.24), (1.0, 0.86, 0.52)

    def amber(p):
        t = min(max((p[1] - 0.2) / 2.3, 0.0), 1.0)
        return (lerp(amber_lo[0], amber_hi[0], t), lerp(amber_lo[1], amber_hi[1], t), lerp(amber_lo[2], amber_hi[2], t), 0.9)

    k.box((0, 1.33, -0.93), (1.41, 1.19, 0.035), col("#ffb04a", 0.9), mat=MAT["interior"], r=0.015, ow=0.3,
          color_fn=amber)
    for x in (-0.7, 0.7):
        k.box((x, 1.36, -0.88), (0.034, 1.16, 0.025), PAL["cedarDark"], r=0.012, ow=0.6)
    for y in (1.48, 2.1):
        k.box((0, y, -0.88), (1.39, 0.032, 0.025), PAL["cedarDark"], r=0.012, ow=0.6)
    for s in (-1, 1):
        k.box((s * 1.485, 1.33, -0.1), (0.025, 1.19, 0.86), PAL["cedar"], r=0.012)
        k.box((s * 1.445, 1.55, -0.12), (0.012, 0.92, 0.8), col("#ffa848", 0.62), mat=MAT["interior"], r=0.006, ow=0.2)
    for s in (-1, 1):
        k.box((s * 1.02, 1.72, -0.79), (0.3, 0.03, 0.12), PAL["hinoki"], r=0.015)

    def jar(p, c, h=0.2, r=0.09):
        k.lathe([(0, 0), (r * 0.7, 0), (r, h * 0.35), (r * 0.95, h * 0.7), (r * 0.6, h * 0.88), (r * 0.62, h), (0, h)],
                p, c, segs=20)

    jar((-1.08, 1.75, -0.79), col("#3b4f8c"), 0.24, 0.1)
    jar((-0.82, 1.75, -0.79), col("#a85a3e"), 0.18, 0.085)
    jar((1.06, 1.75, -0.79), col("#7a3d2d"), 0.22, 0.095)
    for i in range(3):
        k.lathe([(0, 0), (0.06, 0), (0.11, 0.05), (0.1, 0.055), (0, 0.03)], (0.8, 1.75 + i * 0.05, -0.79),
                col("#efe2c8"), segs=18, ow=0.6)

    # indigo noren parted to the inner pillars + a shallow valance (centre stays open)
    nz, ntop = 0.9, 2.545
    k.add(surface(lambda u, v: ((u - 0.5) * 2.9, ntop - v * 0.085, nz + 0.006 * math.sin(u * math.pi * 14) * v),
                  56, 2, hint=(0, 0, 1), thick=0.015), None, PAL["indigoCloth"], ow=0.6)
    for s in (-1, 1):
        for j in range(2):
            x0 = s * (1.14 + j * 0.155)
            x1 = s * (1.14 + j * 0.155 + 0.14)

            def panel(u, v, x0=x0, x1=x1, j=j, s=s):
                return (lerp(x0, x1, u), ntop - v * 0.6, nz + 0.018 * math.sin(u * math.pi * 3 + j * 1.7 + s) * v)

            k.add(surface(panel, 6, 8, hint=(0, 0, 1), thick=0.015), None, PAL["indigoCloth"], ow=0.6)
        k.box((s * 1.2875, 2.26, nz + 0.028), (0.075, 0.075, 0.012), PAL["cream"], r=0.018, ow=0.0)

    # a scalloped valance with gold studs under the front beam (part of the stall, not a tier:
    # an upgrade changes only the roof)
    def scal(x):
        return 2.45 - 0.06 * (abs(math.cos((x * math.pi) / 0.54)) ** 0.6)

    k.add(band_extrude(lambda x: 2.64, scal, -1.78, 1.78, 128, 0.05), m_translate((0, 0, 0.91)), col("#6a3a2a"), ow=0.8)
    for i in range(-3, 4):
        k.sphere((i * 0.54, 2.55, 0.945), 0.03, PAL["gold"], mat=MAT["gold"], ow=0.0)

    # charcoal clay griddle station + ember ring + oversized wok
    wz = D["wokZ"]
    k.box((0, 0.62 + DY / 2, wz - 0.06), (0.68, 0.5 + DY / 2, 0.36), PAL["clay"], r=0.07)
    k.box((0, 1.12 + DY, wz - 0.04), (0.74, 0.045, 0.4), PAL["clayDark"], r=0.03)
    for i in range(14):
        a = (i / 14) * math.pi * 2
        k.box((math.cos(a) * 0.46, 1.18 + DY, wz + math.sin(a) * 0.3), (0.07, 0.04, 0.06), col("#ff6a2a", 0.85),
              mat=MAT["hot"], ry=a, r=0.025, ow=0.0)
    wy = D["wokY"]
    k.lathe([(0, wy - 0.02), (0.32, wy), (0.52, wy + 0.08), (0.63, wy + 0.19), (0.68, wy + 0.245), (0.655, wy + 0.262),
             (0.59, wy + 0.2), (0.49, wy + 0.1), (0.3, wy + 0.04), (0, wy + 0.03)], (0, 0, wz), PAL["iron"], segs=40)
    k.lathe([(0, wy + 0.255), (0.69, wy + 0.255), (0.7, wy + 0.27), (0, wy + 0.27)], (0, 0, wz), PAL["ironRim"],
            segs=40, ow=0.0)
    k.lathe([(0, wy + 0.08), (0.5, wy + 0.08), (0.51, wy + 0.1), (0, wy + 0.1)], (0, 0, wz), col("#f0a038", 0.55),
            segs=36, mat=MAT["hot"], ow=0.0)
    return k, housing, lenses


def griddle(level):
    k = Kit()
    y, z = D["wokY"] + 0.17, D["wokZ"]
    if level == "full":
        cubes = [(-0.2, 0.06), (0.0, 0.1), (0.2, 0.05), (-0.1, -0.12), (0.12, -0.1), (-0.32, -0.04), (0.33, -0.06)]
    else:
        cubes = [(-0.16, 0.05), (0.06, 0.08), (0.2, -0.08), (-0.06, -0.12)]
    for i, (x, dz) in enumerate(cubes):
        tofu_cube(k, (x, y + (0.02 if i % 3 == 1 else 0.0), z + dz), 0.075, i * 0.7, 0.08 * (i % 2))
    if level == "full":
        tofu_cube(k, (-0.06, y + 0.13, z), 0.075, 0.4)
        tofu_cube(k, (0.12, y + 0.12, z + 0.02), 0.075, 1.1)
    fans = [-0.95, -0.34, 0.34, 0.95] if level == "full" else [-0.5, 0.5]
    for f in fans:
        b = (math.sin(f) * 0.12, y - 0.05, z - 0.18)
        skewer(k, b, (math.sin(f) * 0.78, 0.86, 0.32), 0.92, 3, 0.068)
    return k


def counter_stock(level):
    k = Kit()
    y0 = D["counterTop"]

    def tray(x, z, w=0.3, d=0.18):
        k.box((x, y0 + 0.03, z), (w, 0.03, d), PAL["lacquer"], r=0.02)
        k.box((x, y0 + 0.062, z), (w - 0.03, 0.006, d - 0.03), col("#3a1418"), r=0.004, ow=0.0)

    def cup(x, z, n):
        k.lathe([(0, 0), (0.085, 0), (0.095, 0.24), (0.08, 0.25), (0, 0.25)], (x, y0, z), PAL["bambooDark"], segs=18)
        for i in range(n):
            a = (i - (n - 1) / 2) * 0.32
            skewer(k, (x + math.sin(a) * 0.02, y0 + 0.08, z), (math.sin(a) * 0.5, 1, 0.12), 0.72, 2, 0.06)

    yc = y0 + 0.07 + 0.065
    if level == "full":
        tray(-0.98, 0.88)
        for i in range(3):
            for j in range(2):
                tofu_cube(k, (-1.16 + i * 0.18, yc, 0.8 + j * 0.16), 0.065, 0.1 * (i + j))
        tofu_cube(k, (-1.07, yc + 0.13, 0.88), 0.065, 0.3)
        tofu_cube(k, (-0.89, yc + 0.13, 0.88), 0.065, 0.9)
        tofu_cube(k, (-0.98, yc + 0.26, 0.88), 0.065, 0.5)
        tray(0.92, 0.92, 0.24, 0.15)
        skewer(k, (0.74, yc - 0.03, 0.95), (1, 0.12, -0.25), 0.42, 2, 0.058)
        skewer(k, (0.74, yc - 0.03, 0.86), (1, 0.12, 0.2), 0.42, 2, 0.058)
        cup(1.24, 0.84, 5)
    else:
        tray(-0.98, 0.88)
        tofu_cube(k, (-1.12, yc, 0.86), 0.065, 0.2)
        tofu_cube(k, (-0.95, yc, 0.9), 0.065, 0.7)
        tofu_cube(k, (-1.03, yc + 0.13, 0.88), 0.065, 0.4)
        cup(1.24, 0.84, 2)
    return k


def main():
    reset_scene()
    root = empty("StallTofu")
    base_kit, housing, lenses = base()
    kit_object("Base", base_kit, root)
    kit_object("PipHousing", housing, root)
    empty("Anchor_Markers", (PIP_C[0], PIP_C[1], PIP_C[2] + 0.022), root)
    pips = empty("Pips", parent=root)
    for i, lens in enumerate(lenses):
        kit_object("Pip_%d" % (i + 1), lens, pips)
    stock = empty("Stock", parent=root)
    kit_object("Griddle_Full", griddle("full"), stock)
    kit_object("Griddle_Half", griddle("half"), stock)
    kit_object("Counter_Full", counter_stock("full"), stock)
    kit_object("Counter_Half", counter_stock("half"), stock)
    empty("LanternHook_L", HOOKS[0], root)
    empty("LanternHook_R", HOOKS[1], root)
    empty("Anchor_LightMain", (0, 1.75, -0.25), root)
    empty("Anchor_LightHot", (0, D["wokY"] + 0.25, D["wokZ"] + 0.1), root)
    steam = [(-0.24, D["wokY"] + 0.25, D["wokZ"] + 0.05), (0.06, D["wokY"] + 0.3, D["wokZ"] - 0.02),
             (0.3, D["wokY"] + 0.25, D["wokZ"] + 0.08)]
    for i, p in enumerate(steam):
        empty("Anchor_Steam_%d" % (i + 1), p, root)
    export_glb(out_path("assets/models/stall_tofu.glb"))


main()

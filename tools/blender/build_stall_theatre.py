"""Shadow Theatre (Service / Joy) -> assets/models/stall_theatre.glb

Port of tofu-stall-study/src/06_stall_theatre.js: raised stage with an open
walk-in archway (no counter), parted crimson-rose curtains with gold
tie-backs and tassels, upturned jade-teal pavilion roof with crimson fascia.

Run: blender --background --factory-startup --python tools/blender/build_stall_theatre.py [-- --out=PATH]

Node layout:
  StallTheatre
    Base                      stage, step, posts, lintel, arch valance, curtains, screen frame, booth
    Screen                    backlit parchment quad, UV 0..1 (shadow_screen.gdshader)
    Pips/Pip_1..Pip_3         occupancy pips on the threshold (UV.x = pip index)
    Roof/Roof_T1..Roof_T3     nested roof tiers (T1 carries the eave hooks)
    LanternHook_L/R           eave hook points
    Anchor_LightMain, Anchor_LightAccent, Anchor_Guest
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import (  # noqa: E402
    MAT,
    Kit,
    band_extrude,
    build_object,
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
from edo_stall_kit import PAL, gold_curl, hip_roof, jewel_finial, pip_bar, tassel  # noqa: E402

D = {"postX": 1.38, "postZF": 0.86, "postZB": -0.98, "stageY": 0.34, "lintelY": 2.66, "screenZ": -0.34}
SCREEN = {"x0": -1.16, "x1": 1.16, "y0": 0.56, "y1": 2.16}
ROOF = {"cx": 0.0, "cz": -0.06, "ax": 1.98, "az": 1.42, "rl": 0.72, "yE": 2.76, "yR": 3.36}
HOOKS = [(-1.66, 2.78, 1.22), (1.66, 2.78, 1.22)]


def arch_y(x):
    return 2.0 + 0.4 * (max(0.0, math.cos((x * math.pi) / (2 * 1.3))) ** 0.75)


def base():
    k = Kit()
    post_x, zf, zb, stage_y = D["postX"], D["postZF"], D["postZB"], D["stageY"]
    k.box((0, stage_y / 2, -0.06), (1.62, stage_y / 2, 1.06), PAL["cedarDark"], r=0.04)
    k.box((0, stage_y + 0.006, -0.06), (1.56, 0.012, 1.0), PAL["hinoki"], r=0.008, ow=0.3)
    for i in range(-3, 4):
        k.box((i * 0.42, stage_y + 0.02, -0.06), (0.012, 0.006, 0.98), col("#a87c4c"), r=0.004, ow=0.0)
    k.box((0, 0.27, 1.0), (1.5, 0.1, 0.06), PAL["cedarMid"], r=0.025)
    k.box((0, 0.375, 1.02), (1.5, 0.014, 0.05), PAL["gold"], r=0.008, mat=MAT["gold"], ow=0.4)
    lenses = pip_bar(k, (0, 0.27, 1.06), 3, 0.27, r_lens=0.066, bar=(0.42, 0.075, 0.02), bar_color=col("#2a1915"),
                     ring=PAL["gold"])
    k.box((0, 0.085, 1.24), (0.98, 0.085, 0.2), PAL["cedar"], r=0.03)
    for s in (-1, 1):
        k.box((s * post_x, 1.47, zf), (0.1, 1.13, 0.1), PAL["crimson"], r=0.03)
        for y in (0.46, 2.4):
            k.box((s * post_x, y, zf), (0.115, 0.03, 0.115), PAL["gold"], r=0.015, mat=MAT["gold"])
        k.box((s * post_x, 1.47, zb), (0.1, 1.13, 0.1), PAL["cedarDark"], r=0.03)
    k.box((0, D["lintelY"], zf), (1.74, 0.1, 0.11), PAL["crimson"], r=0.03)
    k.box((0, D["lintelY"], zf + 0.115), (1.66, 0.045, 0.012), PAL["jade"], r=0.012, ow=0.4)
    k.box((0, D["lintelY"], zb), (1.74, 0.1, 0.1), PAL["cedar"], r=0.03)
    for s in (-1, 1):
        k.box((s * post_x, D["lintelY"], -0.06), (0.09, 0.09, 0.96), PAL["cedar"], r=0.03)
    k.add(band_extrude(lambda x: 2.57, arch_y, -1.29, 1.29, 64, 0.08), m_translate((0, 0, 0.9)), PAL["crimson"], ow=0.8)
    arc = [(lerp(-1.27, 1.27, i / 40), arch_y(lerp(-1.27, 1.27, i / 40)) - 0.005, 0.95) for i in range(41)]
    k.tube(arc, PAL["gold"], rx=0.026, ry=0.026, segs=8, mat=MAT["gold"], ow=0.4)

    def scal(x):
        return arch_y(x) - 0.12 - 0.04 * abs(math.sin((x * math.pi) / 0.32))

    k.add(band_extrude(lambda x: arch_y(x) + 0.02, scal, -1.24, 1.24, 128, 0.02), m_translate((0, 0, 0.84)),
          PAL["cream"], ow=0.5)
    for s in (-1, 1):
        tassel(k, (s * 1.13, arch_y(s * 1.13) - 0.02, 0.97), 0.34, PAL["crimson"], PAL["gold"])

    # parted crimson-rose curtains with warm-cream lining, gold tie-backs
    for s in (-1, 1):
        y_t, y_tie, y_b = 2.5, 1.3, stage_y + 0.02

        def inner(y, y_t=y_t, y_tie=y_tie, y_b=y_b):
            if y >= y_tie:
                t = (y_t - y) / (y_t - y_tie)
                return lerp(0.64, 1.1, max(t, 0.0) ** 0.8)
            t = (y_tie - y) / (y_tie - y_b)
            return lerp(1.1, 0.94, max(t, 0.0) ** 0.7)

        def fn(u, v, s=s, inner=inner, y_t=y_t, y_tie=y_tie, y_b=y_b):
            y = lerp(y_t, y_b, v)
            xi, xo = inner(y), 1.33
            x = lerp(xo, xi, u)
            gather = 1 - min(1.0, abs(y - y_tie) / 0.9)
            amp = 0.035 + 0.02 * (1 - gather)
            z = 0.72 + amp * math.sin(u * math.pi * 6) + 0.05 * u * (1 - gather * 0.5)
            return (s * x, y, z)

        def curtain_col(p, inner=inner):
            xi = inner(p[1])
            t = (1.33 - abs(p[0])) / max(1.33 - xi, 1e-3)
            if t > 0.84:
                return PAL["cream"]
            return (PAL["rose"][0] * (0.92 + 0.08 * t), PAL["rose"][1], PAL["rose"][2], 0.0)

        k.add(surface(fn, 36, 28, hint=(0, 0, 1), thick=0.02), None, PAL["rose"], ow=0.7, color_fn=curtain_col)
        loop = []
        for i in range(18):
            a = (i / 18) * math.pi * 2
            loop.append((s * (1.22 + math.cos(a) * 0.13), y_tie + math.sin(a) * 0.025, 0.76 + math.sin(a) * 0.07))
        k.tube(loop, PAL["gold"], rx=0.025, ry=0.025, segs=8, closed=True, mat=MAT["gold"], ow=0.5)
        tassel(k, (s * 1.1, y_tie - 0.02, 0.84), 0.22, PAL["crimson"], PAL["gold"])

    sz = D["screenZ"] + 0.02
    k.box((0, SCREEN["y1"] + 0.04, sz), (1.24, 0.055, 0.05), PAL["cedarDark"], r=0.02)
    k.box((0, SCREEN["y0"] - 0.04, sz), (1.24, 0.06, 0.05), PAL["cedarDark"], r=0.02)
    for s in (-1, 1):
        k.box((s * 1.2, (SCREEN["y0"] + SCREEN["y1"]) / 2, sz), (0.055, 0.86, 0.05), PAL["cedarDark"], r=0.02)
    k.box((0, (SCREEN["y0"] + stage_y) / 2 - 0.02, sz), (1.24, (SCREEN["y0"] - stage_y) / 2, 0.04), PAL["crimsonDeep"],
          r=0.015)
    k.box((0, 1.45, -1.0), (1.4, 1.1, 0.04), PAL["plum"], r=0.015)
    for s in (-1, 1):
        k.box((s * 1.36, 1.45, -0.07), (0.035, 1.11, 0.92), PAL["crimsonDeep"], r=0.015)
        k.box((s * 1.315, 1.45, 0.1), (0.012, 0.9, 0.6), col("#9a2a3a"), r=0.006, ow=0.3)
    k.box((0, 2.5, -0.5), (1.38, 0.03, 0.55), PAL["plumDark"], r=0.01)
    return k, lenses


def tier1():
    k = Kit()
    hip_roof(k, **ROOF, sagExp=1.45, upturn=0.24, flare=0.1, pitch=0.26, tile=PAL["teal"], ridge=PAL["tealRidge"],
             soffit=PAL["lacquer"], fascia=PAL["crimson"], stripe=PAL["jade"])
    for s in (-1, 1):
        k.box((s * 1.66, 2.78, 1.22), (0.03, 0.05, 0.03), PAL["cedarDark"], r=0.012, ow=0.5)
        k.tube([(s * 1.66, 2.82, 0.92), (s * 1.66, 2.82, 1.22)], PAL["crimson"], rx=0.025, ry=0.025, segs=6, ow=0.5)
    return k


def tier2():
    k = Kit()
    cz = ROOF["cz"]
    k.box((0, 3.27, cz), (0.82, 0.27, 0.6), PAL["crimson"], r=0.03)
    k.box((0, 3.42, cz), (0.835, 0.04, 0.615), PAL["jade"], r=0.015, ow=0.5)
    k.box((0, 3.12, cz), (0.835, 0.025, 0.615), PAL["gold"], r=0.01, mat=MAT["gold"], ow=0.4)
    hip_roof(k, cx=0, cz=cz, ax=1.06, az=0.8, rl=0.3, yE=3.52, yR=3.84, sagExp=1.4, upturn=0.15, flare=0.08, pitch=0.22,
             discR=0.055, rollR=0.055, tile=PAL["teal"], ridge=PAL["tealRidge"], soffit=PAL["lacquer"],
             fascia=PAL["crimson"], stripe=PAL["jade"])

    def scal(x):
        return 2.52 - 0.07 * (abs(math.cos((x * math.pi) / 0.58)) ** 0.6)

    k.add(band_extrude(lambda x: 2.79, scal, -1.74, 1.74, 128, 0.05), m_translate((0, 0, 1.0)), PAL["crimson"], ow=0.8)
    k.box((0, 2.76, 1.03), (1.72, 0.02, 0.012), PAL["gold"], r=0.008, mat=MAT["gold"], ow=0.0)
    for i in range(-3, 4):
        k.sphere((i * 0.58, 2.64, 1.035), 0.034, PAL["gold"], mat=MAT["gold"], ow=0.0)
    k.tube([(-0.8, ROOF["yR"] + 0.135, cz), (0.8, ROOF["yR"] + 0.135, cz)], PAL["gold"], rx=0.03, ry=0.024, segs=8,
           mat=MAT["gold"], ow=0.5)
    return k


def tier3():
    k = Kit()
    cz = ROOF["cz"]
    k.box((0, 3.95, cz), (0.24, 0.1, 0.2), PAL["crimson"], r=0.03)
    k.box((0, 4.0, cz), (0.25, 0.025, 0.21), PAL["gold"], r=0.01, mat=MAT["gold"], ow=0.4)
    hip_roof(k, cx=0, cz=cz, ax=0.44, az=0.38, rl=0, yE=4.02, yR=4.18, sagExp=1.3, upturn=0.1, flare=0.1, pitch=0.2,
             discR=0.048, rollR=0.045, tile=PAL["teal"], ridge=PAL["tealRidge"], soffit=PAL["lacquer"],
             fascia=PAL["crimson"], stripe=None, tipCol=PAL["gold"], discCol=PAL["gold"], discMat=MAT["gold"])
    jewel_finial(k, (0, 4.21, cz), 0.72)
    for s in (-1, 1):
        gold_curl(k, (s * 0.82, ROOF["yR"] + 0.12, cz), (s, 0, 0), 0.13)
        gold_curl(k, (s * 0.36, 3.92, cz), (s, 0, 0), 0.09)
    for s in (-1, 1):
        k.box((s * 1.76, D["lintelY"], D["postZF"]), (0.05, 0.11, 0.12), PAL["gold"], r=0.02, mat=MAT["gold"])
        k.box((s * D["postX"], 1.42, D["postZF"]), (0.115, 0.03, 0.115), PAL["gold"], r=0.015, mat=MAT["gold"])
    return k


def screen_object(parent):
    """One clean quad, UV (0,0) bottom-left .. (1,1) top-right, facing +Z."""
    x0, x1, y0, y1, z = SCREEN["x0"], SCREEN["x1"], SCREEN["y0"], SCREEN["y1"], D["screenZ"]
    data = {
        "pos": [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)],
        "nrm": [(0.0, 0.0, 1.0)] * 4,
        "idx": [0, 1, 2, 0, 2, 3],
        "uv": [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)],
        "uv2": [(0.0, 0.0)] * 4,
        "color": [(1.0, 0.85, 0.55, 1.0)] * 4,
    }
    return build_object("Screen", data, parent=parent, material="edo_screen")


def main():
    reset_scene()
    root = empty("StallTheatre")
    base_kit, lenses = base()
    kit_object("Base", base_kit, root)
    screen_object(root)
    pips = empty("Pips", parent=root)
    for i, lens in enumerate(lenses):
        kit_object("Pip_%d" % (i + 1), lens, pips)
    roof = empty("Roof", parent=root)
    kit_object("Roof_T1", tier1(), roof)
    kit_object("Roof_T2", tier2(), roof)
    kit_object("Roof_T3", tier3(), roof)
    empty("LanternHook_L", HOOKS[0], root)
    empty("LanternHook_R", HOOKS[1], root)
    empty("Anchor_LightMain", (0, 1.35, 0.1), root)
    empty("Anchor_LightAccent", (0, 2.2, 0.75), root)
    empty("Anchor_Guest", (-0.64, D["stageY"], 0.4), root)
    export_glb(out_path("assets/models/stall_theatre.glb"))


main()

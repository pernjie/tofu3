"""Modular terraced-street kit -> assets/models/street_*.glb

Six low-poly backdrop pieces for the 3-lane terraced market (docs/art-direction.md,
"Board layout: terraced market rows"). All of them follow the foreground / background
separation rules: cool muted stone, no sumi-ink outline weight (UV2.y = 0), warm
accents only on the entry-gate lantern and the slot pads' corner inlays.

  street_slot_pad.glb        inlaid stone placement pad + warm corner marks (hover in shader)
  street_retaining_wall.glb  ashlar terrace wall (one SLOT_W segment) with cap ledge; child
                             Niche = carved stone-lantern niche at its centre (tile the wall
                             offset by half a slot so niches sit between stalls; show them
                             on alternate segments so the wall never reads as a window grid)
  street_gate_entry.glb      wooden torii lantern archway (opening along +X, warm chochin)
  street_gate_exit.glb       low exit gate with a pale spirit-blue lantern and a nobori
                             banner pointing on (+X)
  street_lane_deck.glb       cobble lane deck + curb (one SLOT_W segment); child
                             Embankment = Lane 1's riverside cap ledge + battered stone face
  street_skyline.glb         layered misty rooftop / hillside silhouette cards (Layer_0..3),
                             origin on the low parapet behind the last lane

Lane metrics (edo_street_kit.METRICS) are exported as glTF extras on every root node;
src/art_test/street_layout.gd reads them back, so Python stays the single source.

Run: blender --background --factory-startup --python tools/blender/build_street.py [-- --out-dir=DIR]
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import Kit, build_object, empty, export_glb, out_path, reset_scene  # noqa: E402
from edo_street_kit import (  # noqa: E402
    BACK,
    FRONT,
    METRICS,
    PAD,
    RISE,
    RIVER_Y,
    SLOT_W,
    SMAT,
    SPAL,
    arc_pts,
    extrude_x,
    flat_band,
    kit_arrays,
    street_data,
)

HALF = SLOT_W / 2.0


def out_dir():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for a in argv:
        if a.startswith("--out-dir="):
            return os.path.abspath(a[len("--out-dir="):])
    return os.path.dirname(out_path("assets/models/x.glb"))


def street_root(name):
    root = empty(name)
    for key, value in METRICS.items():
        root[key] = value
    return root


def mesh(name, arrays, parent):
    return build_object(name, street_data(arrays), parent=parent, material="edo_street", flip_uv=False)


# --------------------------------------------------------------------------
# Slot pad
# --------------------------------------------------------------------------


def slot_pad():
    k = Kit()
    hx, hz, cz = PAD["hx"], PAD["hz"], PAD["cz"]
    fw = 0.1
    k.box((0, 0.012, cz), (hx - fw, 0.016, hz - fw), SPAL["pad"], r=0.012, mat=SMAT["pad"])
    for s in (-1, 1):
        k.box((0, 0.008, cz + s * (hz - fw / 2)), (hx, 0.012, fw / 2), SPAL["padFrame"], r=0.01, mat=SMAT["dressed"])
        k.box((s * (hx - fw / 2), 0.008, cz), (fw / 2, 0.012, hz - fw), SPAL["padFrame"], r=0.01,
              mat=SMAT["dressed"])
    arm, w, inset = 0.34, 0.045, 0.2
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, z0 = sx * (hx - inset), cz + sz * (hz - inset)
            k.box((x0 - sx * arm / 2 + sx * w / 2, 0.03, z0), (arm / 2, 0.008, w / 2), SPAL["mark"], r=0.006,
                  mat=SMAT["mark"])
            k.box((x0, 0.03, z0 - sz * arm / 2 + sz * w / 2), (w / 2, 0.008, arm / 2), SPAL["mark"], r=0.006,
                  mat=SMAT["mark"])
    # faint engraved lotus diamond at the centre (dim inlay, brightens with the marks on hover)
    k.box((0, 0.03, cz), (0.1, 0.006, 0.1), SPAL["markDim"], r=0.004, ry=math.pi / 4, mat=SMAT["mark"])
    return kit_arrays(k)


# --------------------------------------------------------------------------
# Retaining wall (lane-local: face at z = BACK, from the deck up to the next lane)
# --------------------------------------------------------------------------


def wall_profile():
    d, dd = SPAL["dressed"], SPAL["dressedDark"]
    plinth = {"pts": [(BACK + 0.12, -0.06), (BACK + 0.12, 0.3)] + arc_pts(BACK + 0.06, 0.3, 0.06, 0.0, math.pi / 2, 3)
              + [(BACK, 0.42)], "hint": (0.3, 1.0), "color": dd, "code": SMAT["dressed"]}
    face = {"pts": [(BACK, 0.42), (BACK, RISE - 0.34)], "hint": (0.0, 1.0), "color": SPAL["ashlar"],
            "code": SMAT["ashlar"]}
    cap = {"pts": [(BACK, RISE - 0.36), (BACK + 0.16, RISE - 0.34)], "hint": (-1.0, 0.2), "color": dd,
           "code": SMAT["dressed"]}
    nose = {"pts": [(BACK + 0.16, RISE - 0.34)] + arc_pts(BACK + 0.08, RISE - 0.085, 0.08, 0.0, math.pi / 2, 4)
            + [(BACK - 0.45, RISE - 0.005)], "hint": (0.6, 0.6), "color": d, "code": SMAT["dressed"]}
    return [plinth, face, cap, nose]


def niche_kit():
    """Carved stone-lantern niche (tabernacle frame + dark recess + small toro)."""
    k = Kit()
    yc, zf = RISE - 1.32, BACK
    d, dd = SPAL["dressed"], SPAL["dressedDark"]
    k.box((0, yc, zf + 0.012), (0.3, 0.42, 0.014), SPAL["recess"], r=0.008, mat=SMAT["recess"])
    for s in (-1, 1):
        k.box((s * 0.37, yc - 0.02, zf + 0.06), (0.07, 0.46, 0.06), d, r=0.02, mat=SMAT["dressed"])
        k.box((s * 0.2, yc + 0.62, zf + 0.075), (0.28, 0.045, 0.085), dd, r=0.02, rz=-s * 0.42,
              mat=SMAT["dressed"])
    k.box((0, yc - 0.5, zf + 0.08), (0.48, 0.05, 0.09), d, r=0.02, mat=SMAT["dressed"])
    k.box((0, yc + 0.47, zf + 0.06), (0.45, 0.045, 0.07), d, r=0.02, mat=SMAT["dressed"])
    # toro (stone lantern) inside the recess
    t, zt = SPAL["toro"], zf + 0.12
    k.box((0, yc - 0.41, zt), (0.14, 0.04, 0.08), t, r=0.015, mat=SMAT["dressed"])
    k.box((0, yc - 0.26, zt), (0.045, 0.11, 0.045), t, r=0.012, mat=SMAT["dressed"])
    k.box((0, yc - 0.11, zt), (0.1, 0.035, 0.07), t, r=0.012, mat=SMAT["dressed"])
    k.box((0, yc + 0.0, zt), (0.085, 0.075, 0.065), t, r=0.012, mat=SMAT["dressed"])
    k.box((0, yc + 0.0, zt + 0.066), (0.045, 0.045, 0.004), SPAL["toroGlow"], r=0.003, mat=SMAT["paper"])
    k.box((0, yc + 0.12, zt), (0.17, 0.045, 0.11), t, r=0.02, taper=(0.45, 0.45), mat=SMAT["dressed"])
    k.sphere((0, yc + 0.19, zt), 0.035, t, mat=SMAT["dressed"])
    return kit_arrays(k)


# --------------------------------------------------------------------------
# Lane deck + Lane 1 embankment
# --------------------------------------------------------------------------


def deck_profile():
    top = {"pts": [(BACK - 0.5, 0.0), (FRONT - 0.27, 0.0)], "hint": (1.0, 0.0), "color": SPAL["cobble"],
           "code": SMAT["cobble"]}
    curb_pts = [(FRONT - 0.27, 0.0), (FRONT - 0.25, 0.075), (FRONT - 0.04, 0.075)]
    curb_pts += arc_pts(FRONT - 0.04, 0.035, 0.04, math.pi / 2, 0.0, 3)[1:] + [(FRONT, -0.02)]
    curb = {"pts": curb_pts, "hint": (0.7, 0.7), "color": SPAL["dressed"], "code": SMAT["dressed"]}
    return [top, curb]


def embankment_profile():
    d, dd = SPAL["dressed"], SPAL["dressedDark"]
    cap = {"pts": [(FRONT - 0.05, -0.005)] + arc_pts(FRONT + 0.1, -0.085, 0.08, math.pi / 2, 0.0, 4)
           + [(FRONT + 0.18, -0.3)], "hint": (0.6, 0.6), "color": d, "code": SMAT["dressed"]}
    under = {"pts": [(FRONT + 0.18, -0.3), (FRONT + 0.05, -0.34)], "hint": (-1.0, 0.1), "color": dd,
             "code": SMAT["dressed"]}
    face = {"pts": [(FRONT + 0.05, -0.34), (FRONT + 0.2, RIVER_Y * 0.55), (FRONT + 0.42, RIVER_Y - 0.6)],
            "hint": (0.2, 1.0), "color": SPAL["embank"], "code": SMAT["embank"]}
    return [cap, under, face]


# --------------------------------------------------------------------------
# Gates (local: origin on the walkway centre line, opening along +X, posts at z = +-0.78)
# --------------------------------------------------------------------------


def chochin(k, top, radius, height, paper, tassel_col):
    x, y, z = top
    cord = 0.16
    k.tube([(x, y, z), (x, y - cord, z)], SPAL["capInk"], rx=0.014, ry=0.014, segs=6, mat=SMAT["solid"])
    yt, yb = y - cord - 0.04, y - cord - 0.04 - height
    prof = [(0.0, yb)]
    for i in range(25):
        t = i / 24
        rib = 1 - 0.04 * (abs(math.sin(math.pi * t * 6)) ** 0.7)
        prof.append((radius * (0.66 + 0.34 * math.sin(math.pi * t)) * rib, yb + height * t))
    prof.append((0.0, yt))
    k.lathe(prof, (x, 0.0, z), paper, segs=20, mat=SMAT["paper"])
    for yy, s in ((yt, 1), (yb, -1)):
        k.lathe([(0, 0), (radius * 0.72, 0), (radius * 0.72, s * 0.045), (0, s * 0.045)], (x, yy, z), SPAL["capInk"],
                segs=16, mat=SMAT["solid"])
    k.tube([(x, yb - 0.04, z), (x, yb - 0.16, z)], tassel_col, rx=0.03, ry=0.03, segs=8, mat=SMAT["solid"])


def gate_entry():
    k = Kit()
    wood, dark = SPAL["woodPlum"], SPAL["woodDark"]
    for z in (-0.78, 0.78):
        k.box((0, 1.42, z), (0.09, 1.36, 0.09), wood, r=0.03, taper=(0.86, 0.86), mat=SMAT["solid"])
        k.box((0, 0.11, z), (0.16, 0.11, 0.16), SPAL["dressed"], r=0.03, mat=SMAT["dressed"])
    k.box((0, 2.24, 0), (0.06, 0.08, 1.04), wood, r=0.025, mat=SMAT["solid"])
    k.box((0, 2.62, 0), (0.075, 0.07, 1.1), dark, r=0.025, mat=SMAT["solid"])
    beam = [(0.0, 2.78 + 0.16 * (abs(z) / 1.36) ** 3.5, z) for z in [-1.36 + 2.72 * i / 16 for i in range(17)]]
    k.tube(beam, SPAL["tile"], rx=0.13, ry=0.085, e=0.55, segs=12, mat=SMAT["solid"])
    k.box((0, 2.43, 0), (0.05, 0.13, 0.05), dark, r=0.015, mat=SMAT["solid"])
    k.box((0, 2.43, 0), (0.07, 0.11, 0.17), dark, r=0.02, mat=SMAT["solid"])
    k.box((0, 2.43, 0), (0.075, 0.08, 0.13), SPAL["dressed"], r=0.015, mat=SMAT["dressed"])
    chochin(k, (0.0, 2.72, 1.14), 0.19, 0.44, SPAL["lanternWarm"], SPAL["woodPlum"])
    return kit_arrays(k)


def gate_exit():
    k = Kit()
    dark, tile = SPAL["woodDark"], SPAL["tile"]
    for z in (-0.78, 0.78):
        k.box((0, 1.12, z), (0.075, 1.1, 0.075), dark, r=0.025, mat=SMAT["solid"])
        k.box((0, 0.09, z), (0.13, 0.09, 0.13), SPAL["dressed"], r=0.025, mat=SMAT["dressed"])
    k.box((0, 2.2, 0), (0.07, 0.07, 1.0), dark, r=0.02, mat=SMAT["solid"])
    k.box((0, 1.82, 0), (0.05, 0.05, 0.86), dark, r=0.02, mat=SMAT["solid"])
    for s in (-1, 1):
        k.box((s * 0.12, 2.36, 0), (0.15, 0.022, 1.14), tile, r=0.012, rz=-s * 0.5, mat=SMAT["solid"])
    k.tube([(0, 2.44, -1.14), (0, 2.44, 1.14)], tile, rx=0.04, ry=0.04, segs=8, mat=SMAT["solid"])
    chochin(k, (0.0, 2.25, 1.02), 0.15, 0.34, SPAL["lanternExit"], SPAL["banner"])
    # nobori banner on the back post, cloth streaming on toward +X (the way out)
    k.box((0.02, 2.05, -0.86), (0.012, 0.012, 0.012), dark, r=0.005, mat=SMAT["solid"])
    k.tube([(0.0, 2.05, -0.88), (0.62, 2.05, -0.88)], dark, rx=0.018, ry=0.018, segs=6, mat=SMAT["solid"])
    k.box((0.32, 1.56, -0.88), (0.27, 0.48, 0.012), SPAL["banner"], r=0.008, mat=SMAT["solid"])
    k.box((0.32, 1.66, -0.87), (0.1, 0.1, 0.006), SPAL["bannerMark"], r=0.004, ry=0.0, rz=math.pi / 4,
          mat=SMAT["solid"])
    return kit_arrays(k)


# --------------------------------------------------------------------------
# Skyline silhouette cards (local: origin at the top of the wall behind the last lane)
# --------------------------------------------------------------------------


def roof_gable(x, cx, hw, eave, ridge):
    d = abs(x - cx)
    if d > hw:
        return -1e9
    t = d / hw
    return eave + (ridge - eave) * (1 - t) ** 1.35


def roof_hip(x, cx, hw, eave, ridge, lift=0.35):
    d = abs(x - cx)
    if d > hw:
        return -1e9
    t = d / hw
    return eave + (ridge - eave) * min(1.0, (1 - t) * 1.7) ** 1.25 + lift * max(0.0, t - 0.85) / 0.15


def pagoda(x, cx, base, tiers, w0, h):
    d = abs(x - cx)
    best = -1e9
    for i in range(tiers):
        hw = w0 * (1 - 0.11 * i)
        y0 = base + i * h
        if d <= hw:
            best = max(best, roof_hip(x, cx, hw, y0 + h * 0.35, y0 + h * 0.75, 0.3))
        if d <= hw * 0.55:
            best = max(best, y0 + h)
    if d < 0.12:
        best = max(best, base + tiers * h + 2.4)
    return best


def tree(x, cx, r, y):
    d = abs(x - cx)
    if d > r:
        return -1e9
    return y + math.sqrt(r * r - d * d) * 0.75


def skyline_layers():
    """(name, z, depth t 0..1, top(x)) per layer, in metres above the parapet behind the last lane.

    At the ~20 deg game camera only a few degrees of view remain above Lane 3, so the layers
    stack by DEPTH (a farther card at the same height sits higher on screen) rather than by
    tall world heights; tops stay low and every layer peeks over the one in front of it.
    """
    def far(x):
        return 2.6 + 2.3 * math.sin(x * 0.047 + 0.5) + 1.3 * math.sin(x * 0.13 + 1.3) + 0.5 * math.sin(x * 0.31)

    def temple(x):
        y = 1.3 + 0.5 * math.sin(x * 0.07 + 2.0) + 0.25 * math.sin(x * 0.23)
        y = max(y, pagoda(x, -15.0, 1.0, 5, 1.45, 0.92))
        y = max(y, pagoda(x, 27.0, 1.0, 3, 1.3, 0.95))
        y = max(y, roof_hip(x, 7.0, 3.6, 2.3, 3.6))
        y = max(y, roof_hip(x, -33.0, 2.8, 2.0, 3.0))
        y = max(y, roof_hip(x, 44.0, 3.0, 1.9, 3.0))
        return y

    def town(x):
        y = 0.45 + 0.2 * math.sin(x * 0.17 + 0.4)
        for i in range(-16, 17):
            cx = i * 3.2 + 1.0 * math.sin(i * 1.7)
            hw = 1.2 + 0.4 * abs(math.sin(i * 2.3))
            eave = 0.95 + 0.5 * abs(math.sin(i * 1.1))
            fn = roof_gable if i % 3 else roof_hip
            y = max(y, fn(x, cx, hw, eave, eave + 0.8 + 0.3 * abs(math.sin(i * 0.7))))
        if abs(x - 5.5) < 0.4:  # fire watchtower (hinomi yagura)
            y = max(y, 3.5)
        y = max(y, roof_hip(x, 5.5, 0.75, 3.5, 4.1))
        return y

    def garden(x):
        y = 0.2 + 0.15 * math.sin(x * 0.3)
        for i in range(-22, 23):
            cx = i * 2.6 + 0.9 * math.sin(i * 2.9)
            y = max(y, tree(x, cx, 0.8 + 0.45 * abs(math.sin(i * 1.3)), 0.45 + 0.6 * abs(math.sin(i * 0.9))))
        for i in (-5, -1, 3, 7):
            cx = i * 4.6 + 1.6
            y = max(y, roof_gable(x, cx, 1.3, 0.9, 1.7))
        return y

    return [("Layer_0", -4.0, 0.0, garden), ("Layer_1", -12.0, 0.33, town), ("Layer_2", -24.0, 0.66, temple),
            ("Layer_3", -48.0, 1.0, far)]


# --------------------------------------------------------------------------


def build_asset(root_name, file_name, parts):
    reset_scene()
    root = street_root(root_name)
    for child_name, arrays in parts:
        mesh(child_name, arrays, root)
    export_glb(os.path.join(out_dir(), file_name))


def main():
    build_asset("StreetSlotPad", "street_slot_pad.glb", [("Pad", slot_pad())])
    build_asset("StreetRetainingWall", "street_retaining_wall.glb", [
        ("Wall", extrude_x(wall_profile(), -HALF, HALF)),
        ("Niche", niche_kit()),
    ])
    build_asset("StreetGateEntry", "street_gate_entry.glb", [("Gate", gate_entry())])
    build_asset("StreetGateExit", "street_gate_exit.glb", [("Gate", gate_exit())])
    build_asset("StreetLaneDeck", "street_lane_deck.glb", [
        ("Deck", extrude_x(deck_profile(), -HALF, HALF)),
        ("Embankment", extrude_x(embankment_profile(), -HALF, HALF)),
    ])
    layers = []
    for name, z, depth, top in skyline_layers():
        span = 75.0 - z * 1.2
        n = int(span * 2 / 0.16)
        c = (depth, 0.0, 0.0, 0.0)
        layers.append((name, flat_band(top, lambda x: -16.0, -span, span, n, z, 0.3, c, 9)))
    build_asset("StreetSkyline", "street_skyline.glb", layers)
    print("[edo] street kit slot_w=%.2f rise=%.2f setback=%.2f river_y=%.2f" % (SLOT_W, RISE, FRONT - BACK, RIVER_Y))


main()

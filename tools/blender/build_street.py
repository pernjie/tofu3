"""Modular terraced-street kit -> assets/models/street_*.glb

Low-poly backdrop pieces for the 3-lane terraced market (docs/art-direction.md, "Board
layout: terraced market rows"). All of them follow the foreground / background separation
rules: cool muted stone and timber, no sumi-ink outline weight (UV2.y = 0), warm accents only
on route lanterns, the moon-gate glow, the brazier embers and the slot pads' corner inlays.

  street_slot_pad.glb        inlaid stone placement pad + warm corner marks (hover in shader)
  street_lane_deck.glb       two-zone terrace (one SLOT_W segment): raised dark stone terrace
                             strip for the stalls, a step down to a lighter cobble pedestrian
                             walkway and a low curb; child Embankment = Lane 1's riverside face
  street_retaining_wall.glb  ashlar terrace wall (one SLOT_W segment) under the upper walkway
                             lip (stone fascia on dark-timber Brackets); children Niche (stone
                             lantern niche), Culvert (arched drain at the slot centre) and Moss
                             (night-moss / ivy draping over the lip)
  street_stairs.glb          switchback stone stair flight (lower walkway -> next lane's
                             walkway) with cheek walls, dark-timber handrails and a corner stone
                             lantern on either side (Lantern_L / Lantern_R; Light_L / Light_R)
  street_entry_dock.glb      wooden river-dock landing + steps rising to Lane 1's walkway under
                             a curved-eave paifang-style market archway with two warm chochin
                             (Light_0 / Light_1)
  street_exit_moongate.glb   carved circular stone moon gate with a warm-gold / pale-jade mist
                             Glow and a stone incense brazier (Brazier_L / Brazier_R;
                             Light_Glow, Light_Brazier_L / _R)
  street_buffer_props.glb    quiet side-buffer pieces: Townhouse, Bamboo, Pine, Crates,
                             Pilings, Sampan (each origin on its own base)
  street_skyline.glb         layered misty pagoda-roof / pine / hillside silhouette cards
                             (Layer_0..3), origin on the low parapet behind the last lane

Lane metrics (edo_street_kit.METRICS) are exported as glTF extras on every root node;
src/street3d/street_layout.gd reads them back, so Python stays the single source.

Run: blender --background --factory-startup --python tools/blender/build_street.py [-- --out-dir=DIR]
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import (  # noqa: E402
    Geom,
    Kit,
    build_object,
    empty,
    export_glb,
    m_trs,
    orient_all,
    out_path,
    reset_scene,
    superellipsoid,
)
from edo_street_kit import (  # noqa: E402
    BACK,
    CURB_Z,
    FRONT,
    GATE_Z,
    METRICS,
    OVERHANG,
    PAD,
    RISE,
    RIVER_Y,
    SETBACK,
    SLOT_W,
    SMAT,
    SPAL,
    STAIR_FOOT_Z,
    STAIR_W,
    WALK_BACK,
    WALK_Y,
    arc_pts,
    ellipsoid,
    extrude_x,
    flat_band,
    hashf,
    height_sheet,
    kit_arrays,
    prism_x,
    street_data,
)

HALF = SLOT_W / 2.0
LIP_Z = BACK + OVERHANG       # upper walkway curb line, in the lower lane's space
LIP_T = 0.34                  # depth of the stone lip (soffit sits at RISE - LIP_T)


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
    # flip_uv pre-flips V (glTF stores 1 - v), so the shader reads UV exactly as authored
    return build_object(name, street_data(arrays), parent=parent, material="edo_street", flip_uv=True)


# --------------------------------------------------------------------------
# Shared small props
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
    return (x, (yt + yb) / 2, z)


def toro(k, x, y, z, s=1.0, glow=None):
    """Kasuga-style stone lantern (dressed stone, warm paper windows). Returns the light centre."""
    t = SPAL["toro"]
    d = SMAT["dressed"]
    k.box((x, y + 0.06 * s, z), (0.2 * s, 0.06 * s, 0.2 * s), SPAL["dressedDark"], r=0.02 * s, mat=d)
    k.lathe([(0.0, 0.0), (0.075 * s, 0.0), (0.06 * s, 0.4 * s), (0.0, 0.4 * s)], (x, y + 0.11 * s, z), t, segs=10,
            mat=d)
    k.box((x, y + 0.55 * s, z), (0.15 * s, 0.04 * s, 0.15 * s), t, r=0.015 * s, mat=d)
    k.box((x, y + 0.7 * s, z), (0.11 * s, 0.11 * s, 0.11 * s), t, r=0.015 * s, mat=d)
    lamp = glow or SPAL["toroGlow"]
    for ry in (0.0, math.pi / 2):
        k.box((x, y + 0.7 * s, z), (0.06 * s, 0.065 * s, 0.116 * s), lamp, r=0.005, ry=ry, mat=SMAT["paper"])
    k.box((x, y + 0.86 * s, z), (0.2 * s, 0.05 * s, 0.2 * s), t, r=0.03 * s, taper=(0.45, 0.45), mat=d)
    k.sphere((x, y + 0.95 * s, z), 0.04 * s, t, mat=d)
    return (x, y + 0.7 * s, z)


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
# Lane deck: terrace strip | nosing step | cobble walkway | curb  (+ Lane 1 embankment)
# --------------------------------------------------------------------------


def deck_profile():
    terrace = {"pts": [(BACK - 0.5, 0.0), (WALK_BACK - 0.05, 0.0)], "hint": (1.0, 0.0), "color": SPAL["terrace"],
               "code": SMAT["terrace"]}
    nosing_pts = arc_pts(WALK_BACK - 0.05, -0.05, 0.05, math.pi / 2, 0.0, 3) + [(WALK_BACK, WALK_Y)]
    nosing = {"pts": nosing_pts, "hint": (0.7, 0.7), "color": SPAL["dressed"], "code": SMAT["dressed"]}
    walk = {"pts": [(WALK_BACK, WALK_Y), (CURB_Z, WALK_Y)], "hint": (1.0, 0.0), "color": SPAL["cobble"],
            "code": SMAT["cobble"]}
    curb_back = {"pts": [(CURB_Z, WALK_Y), (CURB_Z + 0.012, -0.012)], "hint": (0.2, -1.0), "color": SPAL["curb"],
                 "code": SMAT["curb"]}
    curb_pts = [(CURB_Z + 0.012, -0.012)] + arc_pts(CURB_Z + 0.03, -0.03, 0.03, math.pi * 0.75, math.pi / 2, 2)[1:]
    curb_pts += [(FRONT - 0.035, 0.0)] + arc_pts(FRONT - 0.035, -0.035, 0.035, math.pi / 2, 0.0, 3)[1:]
    curb_pts += [(FRONT, -0.13)]
    curb = {"pts": curb_pts, "hint": (0.7, 0.7), "color": SPAL["curb"], "code": SMAT["curb"]}
    return [terrace, nosing, walk, curb_back, curb]


def embankment_profile():
    d, dd = SPAL["dressed"], SPAL["dressedDark"]
    cap = {"pts": [(FRONT - 0.02, -0.12), (FRONT + 0.1, -0.13)] + arc_pts(FRONT + 0.1, -0.2, 0.07, math.pi / 2,
                                                                            0.0, 3)
           + [(FRONT + 0.17, -0.34)], "hint": (0.6, 0.6), "color": d, "code": SMAT["dressed"]}
    under = {"pts": [(FRONT + 0.17, -0.34), (FRONT + 0.05, -0.38)], "hint": (-1.0, 0.1), "color": dd,
             "code": SMAT["dressed"]}
    face = {"pts": [(FRONT + 0.05, -0.38), (FRONT + 0.2, RIVER_Y * 0.55), (FRONT + 0.42, RIVER_Y - 0.6)],
            "hint": (0.2, 1.0), "color": SPAL["embank"], "code": SMAT["embank"]}
    return [cap, under, face]


# --------------------------------------------------------------------------
# Retaining wall (lane-local: face at z = BACK, from the deck up to the next lane's lip)
# --------------------------------------------------------------------------


def wall_profile():
    d, dd = SPAL["dressed"], SPAL["dressedDark"]
    plinth = {"pts": [(BACK + 0.12, -0.06), (BACK + 0.12, 0.3)] + arc_pts(BACK + 0.06, 0.3, 0.06, 0.0, math.pi / 2, 3)
              + [(BACK, 0.42)], "hint": (0.3, 1.0), "color": dd, "code": SMAT["dressed"]}
    face = {"pts": [(BACK, 0.42), (BACK, RISE - LIP_T)], "hint": (0.0, 1.0), "color": SPAL["ashlar"],
            "code": SMAT["ashlar"]}
    soffit = {"pts": [(BACK, RISE - LIP_T), (LIP_Z, RISE - LIP_T)], "hint": (-1.0, 0.0), "color": dd,
              "code": SMAT["dressed"]}
    fascia = {"pts": [(LIP_Z, RISE - LIP_T)] + arc_pts(LIP_Z - 0.02, RISE - LIP_T + 0.02, 0.02, -math.pi / 2, 0.0, 2)[1:]
              + [(LIP_Z, RISE - 0.12)], "hint": (0.0, 1.0), "color": d, "code": SMAT["dressed"]}
    cap = {"pts": [(LIP_Z, RISE - 0.12), (LIP_Z - 0.02, RISE - 0.1), (BACK - 0.5, RISE - 0.1)], "hint": (1.0, 0.0),
           "color": d, "code": SMAT["dressed"]}
    return [plinth, face, soffit, fascia, cap]


def brackets_kit():
    """Dark-timber knee brackets under the upper walkway lip (4 per segment, tile-aligned)."""
    k = Kit()
    w = SPAL["woodDark"]
    y_s = RISE - LIP_T
    for i in range(4):
        x = -HALF + SLOT_W * (i + 0.5) / 4
        k.box((x, y_s - 0.34, BACK + 0.05), (0.055, 0.36, 0.05), w, r=0.012, mat=SMAT["timber"])
        k.box((x, y_s - 0.04, BACK + OVERHANG * 0.5), (0.06, 0.04, OVERHANG * 0.5 + 0.03), w, r=0.012,
              mat=SMAT["timber"])
        a = (x, y_s - 0.6, BACK + 0.07)
        b = (x, y_s - 0.07, LIP_Z - 0.05)
        k.tube([a, b], w, rx=0.04, ry=0.035, segs=6, e=0.6, mat=SMAT["timber"])
        k.box((x, y_s - 0.72, BACK + 0.04), (0.07, 0.03, 0.04), w, r=0.01, mat=SMAT["timber"])
    return kit_arrays(k)


def niche_kit():
    """Carved stone-lantern niche (tabernacle frame + dark recess + small toro)."""
    k = Kit()
    yc, zf = RISE - 1.3, BACK
    d, dd = SPAL["dressed"], SPAL["dressedDark"]
    k.box((0, yc, zf + 0.012), (0.3, 0.42, 0.014), SPAL["recess"], r=0.008, mat=SMAT["recess"])
    for s in (-1, 1):
        k.box((s * 0.37, yc - 0.02, zf + 0.06), (0.07, 0.46, 0.06), d, r=0.02, mat=SMAT["dressed"])
        k.box((s * 0.2, yc + 0.62, zf + 0.075), (0.28, 0.045, 0.085), dd, r=0.02, rz=-s * 0.42,
              mat=SMAT["dressed"])
    k.box((0, yc - 0.5, zf + 0.08), (0.48, 0.05, 0.09), d, r=0.02, mat=SMAT["dressed"])
    k.box((0, yc + 0.47, zf + 0.06), (0.45, 0.045, 0.07), d, r=0.02, mat=SMAT["dressed"])
    t, zt = SPAL["toro"], zf + 0.12
    k.box((0, yc - 0.41, zt), (0.14, 0.04, 0.08), t, r=0.015, mat=SMAT["dressed"])
    k.box((0, yc - 0.26, zt), (0.045, 0.11, 0.045), t, r=0.012, mat=SMAT["dressed"])
    k.box((0, yc - 0.11, zt), (0.1, 0.035, 0.07), t, r=0.012, mat=SMAT["dressed"])
    k.box((0, yc + 0.0, zt), (0.085, 0.075, 0.065), t, r=0.012, mat=SMAT["dressed"])
    k.box((0, yc + 0.0, zt + 0.066), (0.045, 0.045, 0.004), SPAL["toroGlow"], r=0.003, mat=SMAT["paper"])
    k.box((0, yc + 0.12, zt), (0.17, 0.045, 0.11), t, r=0.02, taper=(0.45, 0.45), mat=SMAT["dressed"])
    k.sphere((0, yc + 0.19, zt), 0.035, t, mat=SMAT["dressed"])
    return kit_arrays(k)


def culvert_kit():
    """Small arched stone drain culvert at the wall foot, centred on local x = -HALF (a slot centre)."""
    k = Kit()
    cx, zf = -HALF, BACK
    d, dd = SPAL["dressed"], SPAL["dressedDark"]
    r_in, r_out, spring = 0.36, 0.52, 0.34
    k.box((cx, spring * 0.5 + 0.01, zf + 0.01), (r_in, spring * 0.5 + 0.01, 0.012), SPAL["recess"], r=0.006,
          mat=SMAT["recess"])
    k.add(_disc_half(r_in, 12), m_trs((cx, spring, zf + 0.012)), SPAL["recess"], mat=SMAT["recess"])
    n = 7
    for i in range(n):
        a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
        am = (a0 + a1) / 2
        rm = (r_in + r_out) / 2
        k.box((cx + rm * math.cos(am), spring + rm * math.sin(am), zf + 0.05),
              ((r_out - r_in) / 2 - 0.008, rm * (a1 - a0) / 2 - 0.012, 0.05), d if i % 2 else SPAL["curb"], r=0.012,
              rz=am - math.pi / 2, mat=SMAT["dressed"])
    for s in (-1, 1):
        k.box((cx + s * (r_in + 0.07), spring * 0.5, zf + 0.05), (0.07, spring * 0.5, 0.05), d, r=0.012,
              mat=SMAT["dressed"])
    k.box((cx, 0.02, zf + 0.12), (r_in + 0.08, 0.025, 0.13), dd, r=0.012, mat=SMAT["dressed"])
    # a quiet trickle stain of moss below the lip
    k.box((cx, 0.012, zf + 0.29), (0.22, 0.008, 0.06), SPAL["mossDark"], r=0.006, mat=SMAT["moss"])
    return kit_arrays(k)


def _disc_half(r, n):
    pos, nrm, idx = [(0.0, 0.0, 0.0)], [(0.0, 0.0, 1.0)], []
    for i in range(n + 1):
        a = math.pi * i / n
        pos.append((r * math.cos(a), r * math.sin(a), 0.0))
        nrm.append((0.0, 0.0, 1.0))
    for i in range(n):
        idx += [0, i + 1, i + 2]
    return Geom(pos, nrm, idx)


def moss_kit(seed):
    """Night-moss / ivy draping over the upper walkway lip: a low cushion on the lip edge with a
    few ragged trailing strands of leaf clumps (muted teal-indigo, close in value to the wall)."""
    k = Kit()
    count = 1 + int(hashf(seed * 7.1) * 2.0)
    z = LIP_Z + 0.03
    top = RISE - 0.1
    for c in range(count):
        h = [hashf(seed * 31.7 + c * 13.1 + i * 3.3) for i in range(40)]
        cx = -HALF + SLOT_W * (c + 0.15 + 0.7 * h[0]) / count
        width = 0.45 + 0.7 * h[1]
        for b in range(3 + int(h[20] * 3)):
            bx = cx + (hashf(seed + c * 3.0 + b * 1.7) - 0.5) * width
            br = 0.09 + 0.08 * hashf(seed * 2.0 + b + c)
            k.add(ellipsoid(br * 1.5, br, 0.05, 8, 5), m_trs((bx, top - 0.06 - 0.12 * hashf(b * 9.1 + seed), z + 0.01)),
                  SPAL["moss"] if b % 2 else SPAL["mossDark"], mat=SMAT["moss"])
        strands = 3 + int(h[2] * 4)
        for s in range(strands):
            u = (s + 0.5) / strands
            sx = cx + (u - 0.5) * width * 0.9 + (h[3 + s] - 0.5) * 0.08
            # longest in the middle of the clump, ragged toward the edges
            sl = (0.2 + 0.85 * math.sin(math.pi * u) ** 1.5) * (0.55 + 0.6 * h[10 + s])
            n = max(3, int(sl / 0.12))
            pts = [(sx + 0.035 * math.sin(i * 1.3 + s * 2.1), top - sl * i / n, z + 0.012 * i) for i in range(n + 1)]
            k.tube(pts, SPAL["mossDark"], rx=0.016, ry=0.016, segs=4, mat=SMAT["moss"])
            for i in range(1, n + 1):
                p = pts[i]
                r = 0.06 * (1.0 - 0.45 * i / n)
                k.add(ellipsoid(r * 1.2, r * 0.8, r * 0.5, 6, 4),
                      m_trs((p[0] + 0.03 * (-1) ** (i + s), p[1], p[2] + 0.012), ry=0.6 * (-1) ** i),
                      SPAL["moss"] if (i + s) % 3 else SPAL["mossDark"], mat=SMAT["moss"])
    return kit_arrays(k)


# --------------------------------------------------------------------------
# Switchback stair flight (lower lane space, stair centre at x = 0)
# --------------------------------------------------------------------------

STAIR_TOP_Z = FRONT - SETBACK          # the upper lane's curb line
STAIR_H = RISE - WALK_Y
STAIR_N = 16


def stair_surface(z):
    t = min(max((STAIR_FOOT_Z - z) / (STAIR_FOOT_Z - STAIR_TOP_Z), 0.0), 1.0)
    return WALK_Y + STAIR_H * t


def stairs():
    k = Kit()
    hw = STAIR_W / 2
    run = (STAIR_FOOT_Z - STAIR_TOP_Z) / STAIR_N
    riser = STAIR_H / STAIR_N
    for i in range(STAIR_N):
        y_top = WALK_Y + riser * (i + 1)
        z_front = STAIR_FOOT_Z - run * i
        z_back = z_front - run - (0.35 if i == STAIR_N - 1 else 0.02)
        # dark riser body + a lighter, slightly proud tread slab, so every step reads at the
        # 2.5D zoom (riser and tread would otherwise land in the same cel band)
        body_top = y_top - 0.05
        k.box((0.0, (body_top + WALK_Y - 0.05) / 2, (z_front + z_back) / 2 - 0.02),
              (hw - 0.01, (body_top - WALK_Y + 0.05) / 2, (z_front - z_back) / 2), SPAL["stairRiser"], r=0.015,
              mat=SMAT["dressed"])
        k.box((0.0, y_top - 0.03, (z_front + z_back) / 2 + 0.01), (hw, 0.03, (z_front - z_back) / 2 + 0.02),
              SPAL["curb"] if i % 2 == 0 else SPAL["stairTread"], r=0.018, mat=SMAT["curb"])
    cheek_t, cheek_h = 0.26, 0.42
    for s in (-1, 1):
        x0 = s * hw
        x1 = s * (hw + cheek_t)
        poly = [(STAIR_FOOT_Z + 0.06, WALK_Y - 0.05), (STAIR_FOOT_Z + 0.06, WALK_Y + cheek_h),
                (STAIR_TOP_Z, RISE + cheek_h * 0.75), (STAIR_TOP_Z, WALK_Y - 0.05)]
        k.add(prism_x(poly, min(x0, x1), max(x0, x1)), None, SPAL["ashlar"], mat=SMAT["ashlar"])
        # coping slab along the cheek top
        za, ya = STAIR_FOOT_Z + 0.06, WALK_Y + cheek_h
        zb, yb = STAIR_TOP_Z, RISE + cheek_h * 0.75
        k.tube([(s * (hw + cheek_t / 2), ya + 0.03, za + 0.04), (s * (hw + cheek_t / 2), yb + 0.03, zb)],
               SPAL["dressedDark"], rx=cheek_t * 0.62, ry=0.045, segs=8, e=0.35, mat=SMAT["dressed"])
        # dark-timber handrail on short posts
        posts = 5
        for p in range(posts):
            t = p / (posts - 1)
            z = za + (zb - za) * t
            y = ya + (yb - ya) * t
            k.box((s * (hw + cheek_t / 2), y + 0.3, z), (0.04, 0.28, 0.04), SPAL["woodDark"], r=0.01,
                  mat=SMAT["timber"])
        k.tube([(s * (hw + cheek_t / 2), ya + 0.56, za), (s * (hw + cheek_t / 2), yb + 0.56, zb)], SPAL["woodDark"],
               rx=0.035, ry=0.03, segs=6, mat=SMAT["timber"])
        # newel blocks at both ends
        k.box((s * (hw + cheek_t / 2), ya + 0.12, za + 0.02), (cheek_t * 0.62, 0.14, 0.12), SPAL["dressed"], r=0.02,
              mat=SMAT["dressed"])
        k.box((s * (hw + cheek_t / 2), yb + 0.1, zb + 0.08), (cheek_t * 0.62, 0.12, 0.1), SPAL["dressed"], r=0.02,
              mat=SMAT["dressed"])
    lanterns = {}
    for name, s in (("L", -1), ("R", 1)):
        lk = Kit()
        light = toro(lk, s * (hw + cheek_t / 2), 0.0, FRONT - 0.16, s=1.0)
        lanterns[name] = (kit_arrays(lk), light)
    return kit_arrays(k), lanterns


# --------------------------------------------------------------------------
# Entry: wooden river-dock landing + paifang-style curved-eave market archway
# (Lane 1 space, archway centred at x = 0, posts on the curb line)
# --------------------------------------------------------------------------


def curved_roof(k, cx, cy, cz, hx, hz, rise, lift, thick, color, fascia=None):
    """Upturned curved-eave roof sheet (ridge along x) with tile channels (shader), a ridge cap
    with curled ends and optional fascia boards along both eaves for a readable silhouette."""
    def fn(x, z):
        a = min(abs(z - cz) / hz, 1.0)
        b = min(abs(x - cx) / hx, 1.0)
        return cy + rise * (1.0 - a) ** 1.35 + lift * (b ** 3.2) * (0.35 + 0.65 * a) + lift * 0.25 * a ** 3

    k.add(height_sheet(fn, cx - hx, cx + hx, cz - hz, cz + hz, 26, 12, thick), None, color, mat=SMAT["tile"])
    ridge = [(cx + hx * 0.92 * (i / 10 * 2 - 1), 0.0, cz) for i in range(11)]
    ridge = [(p[0], fn(p[0], cz) + 0.045, cz) for p in ridge]
    k.tube(ridge, SPAL["ridge"], rx=0.05, ry=0.065, segs=8, mat=SMAT["solid"])
    for s in (-1, 1):
        x = cx + s * hx * 0.92
        y = fn(x, cz) + 0.06
        k.tube([(x, y, cz), (x + s * 0.07, y + 0.11, cz), (x + s * 0.02, y + 0.2, cz)], SPAL["ridge"], rx=0.038,
               ry=0.038, segs=6, mat=SMAT["solid"])
    if fascia is not None:
        for sz in (-1, 1):
            z = cz + sz * (hz - 0.015)
            edge = [(cx + hx * (i / 16 * 2 - 1) * 0.995, 0.0, z) for i in range(17)]
            edge = [(p[0], fn(p[0], z) - thick * 0.7, z) for p in edge]
            k.tube(edge, fascia, rx=0.03, ry=0.045, segs=6, mat=SMAT["timber"])
    return fn


def entry_dock():
    k = Kit()
    wood, dark = SPAL["woodPlum"], SPAL["woodDark"]
    pz = FRONT - 0.14
    px = 0.9
    post_h = 2.98
    # --- archway (paifang-style: two lacquered posts, tie beams, blank plaque, bracket sets,
    # a broad upturned main roof and a small crowning roof tier)
    for s in (-1, 1):
        k.lathe([(0.0, 0.0), (0.16, 0.0), (0.16, 0.1), (0.13, 0.17), (0.0, 0.17)], (s * px, 0.0, pz),
                SPAL["dressed"], segs=12, mat=SMAT["dressed"])
        k.lathe([(0.0, 0.0), (0.095, 0.0), (0.082, post_h), (0.0, post_h)], (s * px, 0.15, pz), wood, segs=12,
                mat=SMAT["timber"])
        for dz in (-1, 1):
            k.tube([(s * px, 1.05, pz + dz * 0.05), (s * px, 0.06, pz + dz * 0.46)], dark, rx=0.038, ry=0.038,
                   segs=6, mat=SMAT["timber"])
        # carved corner brackets (queti) under the tie beam
        k.tube([(s * px, 2.0, pz + 0.0), (s * (px - 0.22), 2.24, pz), (s * (px - 0.45), 2.3, pz)], dark, rx=0.04,
               ry=0.05, segs=6, mat=SMAT["timber"])
    k.box((0, 2.32, pz), (px + 0.22, 0.07, 0.08), dark, r=0.02, mat=SMAT["timber"])
    k.box((0, 2.86, pz), (px + 0.36, 0.085, 0.095), wood, r=0.025, mat=SMAT["timber"])
    # blank name plaque (no text) in a dark frame
    k.box((0, 2.59, pz + 0.025), (0.44, 0.15, 0.03), SPAL["plaque"], r=0.015, mat=SMAT["solid"])
    k.box((0, 2.59, pz + 0.008), (0.5, 0.19, 0.025), dark, r=0.015, mat=SMAT["timber"])
    for s in (-1, 1):
        k.box((s * 0.66, 2.59, pz), (0.04, 0.2, 0.055), dark, r=0.01, mat=SMAT["timber"])
    for x in (-0.84, -0.42, 0.0, 0.42, 0.84):
        k.box((x, 3.0, pz), (0.08, 0.06, 0.12), dark, r=0.015, mat=SMAT["timber"])
        k.box((x, 3.09, pz), (0.13, 0.03, 0.17), wood, r=0.012, mat=SMAT["timber"])
    curved_roof(k, 0.0, 3.13, pz, 1.2, 0.6, 0.55, 0.46, 0.075, SPAL["archTile"], fascia=wood)
    # crowning tier: short struts, a frieze board and a small upturned roof
    for s in (-1, 1):
        k.box((s * 0.34, 3.66, pz), (0.05, 0.16, 0.05), dark, r=0.012, mat=SMAT["timber"])
    k.box((0, 3.8, pz), (0.5, 0.05, 0.07), wood, r=0.015, mat=SMAT["timber"])
    curved_roof(k, 0.0, 3.86, pz, 0.68, 0.38, 0.36, 0.26, 0.06, SPAL["archTile"], fascia=wood)
    lights = []
    for s in (-1, 1):
        k.tube([(s * 0.56, 2.26, pz), (s * 0.56, 2.18, pz + 0.12)], dark, rx=0.012, segs=5, mat=SMAT["solid"])
        lights.append(chochin(k, (s * 0.56, 2.18, pz + 0.14), 0.2, 0.44, SPAL["lanternWarm"], SPAL["woodPlum"]))
    # --- dock: top landing over the embankment cap, five weathered steps, pier on pilings
    ww, wg = SPAL["woodWeather"], SPAL["woodGrey"]
    hw = 0.74
    k.box((0, -0.03, FRONT + 0.14), (hw + 0.06, 0.035, 0.22), ww, r=0.012, mat=SMAT["timber"])
    steps = 5
    tread = 0.3
    for i in range(steps):
        y = -0.03 - 0.25 * (i + 1)
        z = FRONT + 0.36 + tread * (i + 0.5)
        k.box((0, y, z), (hw, 0.03, tread * 0.5 - 0.012), ww if i % 2 else wg, r=0.01, mat=SMAT["timber"])
    z0, y0 = FRONT + 0.3, 0.0
    z1, y1 = FRONT + 0.36 + tread * steps + 0.05, -0.03 - 0.25 * steps - 0.12
    for s in (-1, 1):
        k.tube([(s * (hw + 0.04), y0 - 0.06, z0), (s * (hw + 0.04), y1, z1)], SPAL["woodDark"], rx=0.045, ry=0.09,
               segs=6, e=0.5, mat=SMAT["timber"])
    pier_y = -0.03 - 0.25 * steps
    pier_z0, pier_z1 = z1 - 0.05, z1 + 1.05
    for i in range(7):
        x = -1.05 + 2.1 * (i + 0.5) / 7
        k.box((x, pier_y, (pier_z0 + pier_z1) / 2), (2.1 / 14 - 0.012, 0.035, (pier_z1 - pier_z0) / 2),
              ww if i % 2 else wg, r=0.01, mat=SMAT["timber"])
    for x in (-1.0, 1.0):
        for z in (pier_z0 + 0.08, pier_z1 - 0.08):
            k.tube([(x, -2.6, z), (x, pier_y + 0.32, z)], SPAL["woodDark"], rx=0.075, ry=0.075, segs=8,
                   mat=SMAT["water_wood"])
            k.sphere((x, pier_y + 0.32, z), 0.075, SPAL["woodDark"], sy=0.6, mat=SMAT["water_wood"])
    k.box((0, pier_y - 0.08, pier_z0 + 0.08), (1.05, 0.05, 0.05), SPAL["woodDark"], r=0.01, mat=SMAT["timber"])
    k.box((0, pier_y - 0.08, pier_z1 - 0.08), (1.05, 0.05, 0.05), SPAL["woodDark"], r=0.01, mat=SMAT["timber"])
    # mooring rope coil on the front-right post
    coil = [(1.0 + 0.11 * math.cos(a), pier_y + 0.2 + 0.012 * a, pier_z1 - 0.08 + 0.11 * math.sin(a))
            for a in [i * 0.45 for i in range(30)]]
    k.tube(coil, SPAL["rope"], rx=0.02, segs=5, mat=SMAT["solid"])
    # two leaning pilings in the water beside the dock (quiet river framing, far left)
    for x, z, lean, h in ((-1.85, pier_z1 - 0.3, -0.06, 0.55), (-2.35, pier_z0 + 0.4, 0.05, 0.25)):
        k.tube([(x, -2.6, z), (x + lean, pier_y + h, z)], SPAL["woodDark"], rx=0.08, ry=0.08, segs=8,
               mat=SMAT["water_wood"])
        k.sphere((x + lean, pier_y + h, z), 0.08, SPAL["woodDark"], sy=0.6, mat=SMAT["water_wood"])
    return kit_arrays(k), lights


# --------------------------------------------------------------------------
# Exit: carved circular stone moon gate (local origin on the gate's base centre)
# --------------------------------------------------------------------------

GATE_HW = 1.02
GATE_H = 2.72
GATE_R = 0.8
GATE_C = 1.12
GATE_T = 0.16


def moon_panel():
    """Stone wall panel with a circular opening: front / back faces, inner rim, outer edges."""
    pos, nrm, idx = [], [], []
    corners = [math.atan2(GATE_H - GATE_C, GATE_HW), math.atan2(GATE_H - GATE_C, -GATE_HW),
               math.atan2(-GATE_C, -GATE_HW), math.atan2(-GATE_C, GATE_HW)]
    angles = sorted(set([2 * math.pi * i / 64 for i in range(64)] + [a % (2 * math.pi) for a in corners]))

    def outer(a):
        c, s = math.cos(a), math.sin(a)
        t = 1e9
        if abs(c) > 1e-6:
            t = min(t, GATE_HW / abs(c))
        if s > 1e-6:
            t = min(t, (GATE_H - GATE_C) / s)
        elif s < -1e-6:
            t = min(t, GATE_C / -s)
        return (t * c, GATE_C + t * s)

    n = len(angles)
    for zf, nz in ((GATE_T, 1.0), (-GATE_T, -1.0)):
        b = len(pos)
        for a in angles:
            pos.append((GATE_R * math.cos(a), GATE_C + GATE_R * math.sin(a), zf))
            ox, oy = outer(a)
            pos.append((ox, oy, zf))
            nrm += [(0.0, 0.0, nz)] * 2
        for i in range(n):
            j = (i + 1) % n
            a0, a1, c0, c1 = b + 2 * i, b + 2 * i + 1, b + 2 * j, b + 2 * j + 1
            idx += [a0, a1, c0, c0, a1, c1]
    b = len(pos)
    for a in angles:
        c, s = math.cos(a), math.sin(a)
        for zf in (GATE_T, -GATE_T):
            pos.append((GATE_R * c, GATE_C + GATE_R * s, zf))
            nrm.append((-c, -s, 0.0))
    for i in range(n):
        j = (i + 1) % n
        a0, a1, c0, c1 = b + 2 * i, b + 2 * i + 1, b + 2 * j, b + 2 * j + 1
        idx += [a0, a1, c0, c0, a1, c1]
    for (xa, ya), (xb, yb), out in (((-GATE_HW, GATE_H), (GATE_HW, GATE_H), (0.0, 1.0, 0.0)),
                                    ((GATE_HW, 0.0), (GATE_HW, GATE_H), (1.0, 0.0, 0.0)),
                                    ((-GATE_HW, 0.0), (-GATE_HW, GATE_H), (-1.0, 0.0, 0.0))):
        b = len(pos)
        pos += [(xa, ya, GATE_T), (xb, yb, GATE_T), (xa, ya, -GATE_T), (xb, yb, -GATE_T)]
        nrm += [out] * 4
        idx += [b, b + 1, b + 2, b + 2, b + 1, b + 3]
    orient_all(pos, idx, nrm)
    return Geom(pos, nrm, idx)


def moon_gate():
    k = Kit()
    d, dd = SPAL["dressed"], SPAL["dressedDark"]
    k.add(moon_panel(), None, SPAL["plaster"], mat=SMAT["dressed"])
    ring = [(GATE_R * 1.04 * math.cos(a), GATE_C + GATE_R * 1.04 * math.sin(a), 0.0)
            for a in [2 * math.pi * i / 48 for i in range(48)]]
    for zf in (GATE_T + 0.01, -GATE_T - 0.01):
        k.tube([(p[0], p[1], zf) for p in ring], d, rx=0.075, ry=0.04, segs=8, closed=True, mat=SMAT["dressed"])
    # a second, finer carved ring and four small corner rosettes (quiet, same stone family)
    ring2 = [(GATE_R * 1.2 * math.cos(a), GATE_C + GATE_R * 1.2 * math.sin(a), GATE_T + 0.008)
             for a in [2 * math.pi * i / 48 for i in range(48)]]
    k.tube(ring2, dd, rx=0.022, ry=0.012, segs=5, closed=True, mat=SMAT["dressed"])
    for sx in (-1, 1):
        for y in (GATE_H - 0.3, 0.38):
            k.add(ellipsoid(0.075, 0.075, 0.02, 10, 5), m_trs((sx * (GATE_HW - 0.27), y, GATE_T + 0.01)), d,
                  mat=SMAT["dressed"])
    # plinth + side pilasters + tiled coping
    k.box((0, 0.08, 0), (GATE_HW + 0.08, 0.09, GATE_T + 0.07), dd, r=0.02, mat=SMAT["dressed"])
    for sx in (-1, 1):
        k.box((sx * (GATE_HW - 0.05), GATE_H / 2, 0), (0.09, GATE_H / 2, GATE_T + 0.03), d, r=0.02,
              mat=SMAT["dressed"])
    k.box((0, GATE_H + 0.04, 0), (GATE_HW + 0.08, 0.05, GATE_T + 0.08), dd, r=0.015, mat=SMAT["dressed"])
    curved_roof(k, 0.0, GATE_H + 0.12, 0.0, GATE_HW + 0.24, GATE_T + 0.3, 0.24, 0.14, 0.05, SPAL["archTile"],
                fascia=SPAL["woodDark"])
    glow = moon_disc()
    braziers = {}
    for name, s in (("L", -1), ("R", 1)):
        bk = Kit()
        light = brazier(bk, s * 0.74, 0.0, 0.95)
        braziers[name] = (kit_arrays(bk), light)
    return kit_arrays(k), glow, braziers, (0.0, GATE_C, 0.25)


def moon_disc():
    """Glow membrane inside the opening; UV = disc coordinates (-1..1) for the shader."""
    pos, nrm, idx, uvs = [(0.0, GATE_C, 0.0)], [(0.0, 0.0, 1.0)], [], [(0.0, 0.0)]
    rings, segs = 4, 48
    r = GATE_R - 0.005
    for i in range(1, rings + 1):
        rr = i / rings
        for j in range(segs):
            a = 2 * math.pi * j / segs
            pos.append((r * rr * math.cos(a), GATE_C + r * rr * math.sin(a), 0.0))
            nrm.append((0.0, 0.0, 1.0))
            uvs.append((rr * math.cos(a), rr * math.sin(a)))
    for j in range(segs):
        idx += [0, 1 + j, 1 + (j + 1) % segs]
    for i in range(1, rings):
        b0, b1 = 1 + (i - 1) * segs, 1 + i * segs
        for j in range(segs):
            j1 = (j + 1) % segs
            idx += [b0 + j, b1 + j, b0 + j1, b0 + j1, b1 + j, b1 + j1]
    n = len(pos)
    return {"pos": pos, "nrm": nrm, "idx": idx, "color": [SPAL["moonGlow"]] * n,
            "code": [float(SMAT["moonglow"])] * n, "uv": uvs}


def brazier(k, x, y, z):
    """Small stone-and-bronze incense brazier (ding) with a warm ember bed. Returns the ember centre."""
    k.box((x, y + 0.08, z), (0.24, 0.08, 0.24), SPAL["dressedDark"], r=0.02, mat=SMAT["dressed"])
    for i in range(3):
        a = i * 2 * math.pi / 3 + 0.4
        k.tube([(x + 0.13 * math.cos(a), y + 0.16, z + 0.13 * math.sin(a)),
                (x + 0.15 * math.cos(a), y + 0.34, z + 0.15 * math.sin(a))], SPAL["bronze"], rx=0.03, segs=6,
               mat=SMAT["solid"])
    k.lathe([(0.0, 0.0), (0.12, 0.0), (0.21, 0.06), (0.23, 0.2), (0.25, 0.24), (0.21, 0.24), (0.0, 0.2)],
            (x, y + 0.3, z), SPAL["bronze"], segs=16, mat=SMAT["solid"])
    for s in (-1, 1):
        k.tube([(x + s * 0.2, y + 0.54, z), (x + s * 0.24, y + 0.66, z), (x + s * 0.16, y + 0.68, z)],
               SPAL["bronze"], rx=0.02, segs=5, mat=SMAT["solid"])
    k.add(ellipsoid(0.17, 0.035, 0.17, 12, 5), m_trs((x, y + 0.52, z)), SPAL["ember"], mat=SMAT["paper"])
    for i in range(3):
        a = i * 2.1
        k.tube([(x + 0.05 * math.cos(a), y + 0.52, z + 0.05 * math.sin(a)),
                (x + 0.06 * math.cos(a), y + 0.68 + 0.04 * i, z + 0.06 * math.sin(a))], SPAL["woodDark"], rx=0.007,
               segs=4, mat=SMAT["solid"])
    return (x, y + 0.58, z)


# --------------------------------------------------------------------------
# Side buffer props (each origin on its own base; +z faces the street)
# --------------------------------------------------------------------------


def townhouse():
    """Quiet closed neighbouring machiya: lattice shutters, dark-timber pent eave, tiled roof."""
    k = Kit()
    hw, z0, z1 = 1.75, -0.7, 0.45
    dk, sh = SPAL["woodDark"], SPAL["shutter"]
    k.box((0, 1.15, (z0 + z1) / 2), (hw, 1.15, (z1 - z0) / 2), SPAL["plaster"], r=0.02, mat=SMAT["dressed"])
    k.box((0, 0.1, (z0 + z1) / 2 + 0.03), (hw + 0.05, 0.1, (z1 - z0) / 2 + 0.03), SPAL["dressedDark"], r=0.02,
          mat=SMAT["dressed"])
    bays = 3
    for b in range(bays + 1):
        x = -hw + 2 * hw * b / bays
        k.box((x, 1.15, z1 + 0.03), (0.07, 1.15, 0.05), dk, r=0.012, mat=SMAT["timber"])
    for b in range(bays):
        x0 = -hw + 2 * hw * b / bays
        cx = x0 + hw / bays
        bw = hw / bays - 0.08
        if b == 1:
            # closed sliding door + a dim paper transom
            k.box((cx, 0.95, z1 + 0.015), (bw, 0.75, 0.02), sh, r=0.01, mat=SMAT["timber"])
            k.box((cx, 1.9, z1 + 0.015), (bw, 0.14, 0.02), SPAL["paperDim"], r=0.008, mat=SMAT["paper"])
            k.box((cx, 1.9, z1 + 0.03), (bw, 0.02, 0.02), dk, r=0.005, mat=SMAT["timber"])
        else:
            k.box((cx, 1.15, z1 + 0.01), (bw, 0.95, 0.015), sh, r=0.008, mat=SMAT["timber"])
            for i in range(9):
                k.box((cx - bw + 2 * bw * (i + 0.5) / 9, 1.15, z1 + 0.035), (0.018, 0.95, 0.02), dk, r=0.005,
                      mat=SMAT["timber"])
    k.box((0, 2.2, z1 + 0.06), (hw + 0.05, 0.06, 0.07), dk, r=0.015, mat=SMAT["timber"])
    # pent eave (hisashi) on dark-timber brackets
    for b in range(bays + 1):
        x = -hw + 2 * hw * b / bays
        k.box((x, 2.3, z1 + 0.25), (0.045, 0.04, 0.27), dk, r=0.01, mat=SMAT["timber"])

    def pent(x, z):
        return 2.28 + 0.3 * (1.0 - (z - z1 + 0.05) / 0.66)

    k.add(height_sheet(pent, -hw - 0.15, hw + 0.15, z1 - 0.05, z1 + 0.61, 6, 4, 0.06), None, SPAL["tile"],
          mat=SMAT["tile"])
    # low upper storey with slatted mushiko windows
    k.box((0, 2.95, (z0 + 0.15) / 2), (hw, 0.5, (0.15 - z0) / 2), SPAL["plaster"], r=0.02, mat=SMAT["dressed"])
    for s in (-1, 1):
        cx = s * hw * 0.48
        k.box((cx, 2.95, 0.16), (0.5, 0.2, 0.015), SPAL["recess"], r=0.006, mat=SMAT["recess"])
        for i in range(8):
            k.box((cx - 0.5 + (i + 0.5) / 8, 2.95, 0.18), (0.022, 0.2, 0.02), dk, r=0.005, mat=SMAT["timber"])

    def roof(x, z):
        return 3.42 + 0.62 * max(0.0, 1.0 - abs(z + 0.25) / 0.85) ** 1.15 + 0.05 * (abs(x) / (hw + 0.25)) ** 4

    k.add(height_sheet(roof, -hw - 0.25, hw + 0.25, -1.1, 0.6, 10, 10, 0.07), None, SPAL["tile"], mat=SMAT["tile"])
    k.tube([(-hw - 0.2, roof(0, -0.25) + 0.04, -0.25), (hw + 0.2, roof(0, -0.25) + 0.04, -0.25)], SPAL["tile"],
           rx=0.06, ry=0.07, segs=8, mat=SMAT["solid"])
    return kit_arrays(k)


def bamboo():
    k = Kit()
    culms = [(-0.55, 0.05, 5.4), (-0.3, -0.25, 6.2), (-0.05, 0.1, 5.0), (0.2, -0.15, 6.6), (0.42, 0.12, 4.6),
             (0.65, -0.05, 5.8), (0.1, -0.4, 5.3)]
    for i, (x, z, h) in enumerate(culms):
        lean = (hashf(i * 3.1) - 0.5) * 0.5
        pts = [(x + lean * (t / 6) ** 1.6, h * t / 6, z + 0.1 * (t / 6) ** 2) for t in range(7)]
        k.tube(pts, SPAL["bamboo"], rx=0.05, segs=6, mat=SMAT["foliage"])
        for n in range(1, 6):
            p = pts[n]
            k.lathe([(0.0, -0.015), (0.06, -0.015), (0.06, 0.015), (0.0, 0.015)], p, SPAL["foliageDark"], segs=6,
                    mat=SMAT["foliage"])
        # airy sprays of narrow leaves along the upper culm (not stacked pads)
        for j in range(16):
            u = 0.5 + 0.5 * hashf(i * 17.0 + j * 2.3)
            p = (x + lean * u ** 1.6, h * u, z + 0.1 * u * u)
            a = hashf(i * 5.1 + j * 7.7) * 6.283
            k.add(ellipsoid(0.34, 0.05, 0.1, 8, 4),
                  m_trs((p[0] + 0.28 * math.cos(a), p[1] - 0.06, p[2] + 0.28 * math.sin(a)), ry=a,
                        rz=-0.35 * math.cos(a)), SPAL["foliage"] if j % 3 else SPAL["foliageDark"], mat=SMAT["foliage"])
    return kit_arrays(k)


def pine():
    k = Kit()
    trunk = [(0.0, 0.0, 0.0), (0.15, 0.9, 0.0), (0.0, 1.8, 0.05), (-0.35, 2.6, 0.08), (-0.2, 3.4, 0.05),
             (0.2, 4.0, 0.0)]
    k.tube(trunk, SPAL["woodDark"], rx=0.16, segs=8, radius_fn=lambda t: 1.0 - 0.55 * t, mat=SMAT["timber"])
    k.tube([(0.0, 1.8, 0.05), (0.8, 2.25, 0.1), (1.35, 2.35, 0.1)], SPAL["woodDark"], rx=0.07, segs=6,
           mat=SMAT["timber"])
    k.tube([(-0.35, 2.6, 0.08), (-1.1, 3.0, 0.05), (-1.5, 3.05, 0.0)], SPAL["woodDark"], rx=0.06, segs=6,
           mat=SMAT["timber"])
    pads = [((1.35, 2.45, 0.1), (0.85, 0.22, 0.55)), ((-1.5, 3.15, 0.0), (0.8, 0.21, 0.5)),
            ((0.25, 4.1, 0.0), (1.05, 0.3, 0.65)), ((-0.15, 3.45, 0.05), (0.75, 0.2, 0.5)),
            ((0.7, 3.7, -0.1), (0.6, 0.18, 0.45))]
    for (p, r) in pads:
        k.add(superellipsoid(r[0], r[1], r[2], 0.6, 0.8, 14, 8), m_trs(p), SPAL["foliage"], mat=SMAT["foliage"])
        k.add(superellipsoid(r[0] * 0.75, r[1] * 0.8, r[2] * 0.7, 0.6, 0.8, 12, 6),
              m_trs((p[0] + 0.1, p[1] + r[1] * 0.6, p[2])), SPAL["foliage"], mat=SMAT["foliage"])
    return kit_arrays(k)


def crates():
    k = Kit()
    ww, wd = SPAL["woodWeather"], SPAL["woodDark"]
    for (x, y, z, h, ry) in ((0.0, 0.0, 0.0, 0.32, 0.05), (0.7, 0.0, 0.08, 0.28, -0.1), (0.3, 0.64, 0.02, 0.26, 0.2)):
        k.box((x, y + h, z), (h * 1.1, h, h), ww, r=0.02, ry=ry, mat=SMAT["timber"])
        for s in (-1, 1):
            k.box((x, y + h + s * h * 0.55, z), (h * 1.12, 0.03, h * 1.02), wd, r=0.008, ry=ry, mat=SMAT["timber"])
    for (x, z) in ((-0.75, 0.05), (-0.75, -0.62)):
        prof = [(0.0, 0.0), (0.24, 0.0)] + [(0.24 + 0.05 * math.sin(math.pi * t / 6), 0.7 * t / 6) for t in range(7)]
        prof += [(0.0, 0.7)]
        k.lathe(prof, (x, 0.0, z), ww, segs=14, mat=SMAT["timber"])
        for yy in (0.12, 0.58):
            k.lathe([(0.0, -0.02), (0.275, -0.02), (0.275, 0.02), (0.0, 0.02)], (x, yy, z), wd, segs=14,
                    mat=SMAT["timber"])
    k.tube([(-0.3, 0.12, 0.55), (0.6, 0.12, 0.6)], SPAL["rope"], rx=0.12, segs=10, mat=SMAT["solid"])
    return kit_arrays(k)


def pilings():
    k = Kit()
    for i, (x, z, h) in enumerate(((0.0, 0.0, 0.8), (0.5, 0.25, 0.5), (-0.45, 0.35, 0.35), (0.95, -0.1, 0.65))):
        lean = (hashf(i * 5.3) - 0.5) * 0.18
        k.tube([(x, -1.4, z), (x + lean, h, z)], SPAL["woodDark"], rx=0.085, segs=8, mat=SMAT["water_wood"])
        k.sphere((x + lean, h, z), 0.085, SPAL["woodDark"], sy=0.6, mat=SMAT["water_wood"])
    k.box((0.25, 0.25, 0.1), (0.7, 0.04, 0.04), SPAL["woodDark"], r=0.01, ry=-0.2, mat=SMAT["timber"])
    return kit_arrays(k)


def sampan():
    """Moored wooden sampan silhouette (hull, plank floor, low matting canopy). Origin at the waterline."""
    k = Kit()
    L, W = 3.2, 0.62
    nx, nv = 22, 9
    pos, nrm, idx = [], [], []
    for i in range(nx + 1):
        u = i / nx
        s = 2 * u - 1
        w = W * max(0.0, 1 - abs(s) ** 2.4) ** 0.55
        gun = 0.28 + 0.3 * abs(s) ** 3.5
        dep = 0.32 * (1 - abs(s) ** 3)
        for j in range(nv + 1):
            phi = -math.pi / 2 + math.pi * j / nv
            pos.append((s * L / 2, gun - dep * math.cos(phi) - 0.15, w * math.sin(phi)))
            nrm.append(v_norm_safe((0.0, -math.cos(phi) * 0.8, math.sin(phi))))
    cols = nv + 1
    for i in range(nx):
        for j in range(nv):
            a = i * cols + j
            idx += [a, a + cols, a + 1, a + 1, a + cols, a + cols + 1]
    orient_all(pos, idx, nrm)
    k.add(Geom(pos, nrm, idx), None, SPAL["woodGrey"], mat=SMAT["water_wood"])
    k.box((0, 0.06, 0), (L * 0.42, 0.02, W * 0.85), SPAL["woodDark"], r=0.01, mat=SMAT["timber"])
    for s in (-1, 1):
        k.tube([(-L * 0.47, 0.14 + 0.3 * 0.9, s * 0.02), (0.0, 0.13, s * W * 0.98), (L * 0.47, 0.14 + 0.3 * 0.9,
                                                                                     s * 0.02)],
               SPAL["woodDark"], rx=0.03, segs=5, mat=SMAT["timber"])

    def canopy(x, z):
        return 0.5 + 0.42 * math.sqrt(max(0.0, 1 - (z / (W * 0.95)) ** 2))

    k.add(height_sheet(canopy, -0.55, 0.45, -W * 0.95, W * 0.95, 4, 10, 0.03), None, SPAL["bamboo"],
          mat=SMAT["foliage"])
    k.tube([(L * 0.3, 0.1, 0.1), (L * 0.55, 1.6, -0.15)], SPAL["woodDark"], rx=0.025, segs=5, mat=SMAT["timber"])
    k.tube([(-L * 0.48, 0.45, 0.0), (-L * 0.62, 0.3, 0.05), (-L * 0.75, 0.45, 0.1)], SPAL["rope"], rx=0.015, segs=4,
           mat=SMAT["solid"])
    return kit_arrays(k)


def v_norm_safe(v):
    ln = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]) or 1.0
    return (v[0] / ln, v[1] / ln, v[2] / ln)


# --------------------------------------------------------------------------
# Skyline silhouette cards (local: origin at the top of the parapet behind the last lane)
# --------------------------------------------------------------------------


def soft_roof(x, cx, hw, eave, ridge, lift=0.3):
    """Curved hip roof with softly upturned eave tips."""
    d = abs(x - cx)
    if d > hw:
        return -1e9
    t = d / hw
    body = eave + (ridge - eave) * (1.0 - t ** 1.6) ** 1.4
    return body + lift * smooth01((t - 0.72) / 0.28) ** 2


def smooth01(t):
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


def pagoda(x, cx, base, tiers, w0, h):
    d = abs(x - cx)
    best = -1e9
    for i in range(tiers):
        hw = w0 * (1 - 0.1 * i)
        y0 = base + i * h
        best = max(best, soft_roof(x, cx, hw, y0 + h * 0.3, y0 + h * 0.62, 0.32 * h))
        if d <= hw * 0.5:
            best = max(best, y0 + h * 0.98)
    if d < 0.09:
        best = max(best, base + tiers * h + 1.6 * h)
    elif d < 0.22:
        best = max(best, base + tiers * h + 0.35 * h)
    return best


def pine_sil(x, cx, h, w):
    """Layered umbrella-pine silhouette: stacked soft pads on a thin trunk."""
    d = x - cx
    best = -1e9
    if abs(d) < 0.12 * w:
        best = h * 0.55
    for k, (ox, oy, rw, rh) in enumerate(((0.0, 1.0, 0.75, 0.16), (-0.42, 0.78, 0.55, 0.13), (0.48, 0.7, 0.5, 0.12),
                                          (-0.1, 0.55, 0.42, 0.11))):
        q = (d - ox * w) / (rw * w)
        if abs(q) < 1.0:
            best = max(best, h * oy + h * rh * math.sqrt(1 - q * q) ** 0.8)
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
        y = 2.6 + 2.1 * math.sin(x * 0.047 + 0.5) + 1.2 * math.sin(x * 0.13 + 1.3) + 0.4 * math.sin(x * 0.31)
        for i in range(-12, 13):
            y = max(y, pine_sil(x, i * 9.5 + 3.0 * math.sin(i * 1.3), 4.2 + 1.2 * hashf_s(i), 2.6))
        return y

    def temple(x):
        y = 1.3 + 0.45 * math.sin(x * 0.07 + 2.0) + 0.2 * math.sin(x * 0.23)
        y = max(y, pagoda(x, -15.0, 0.9, 5, 1.55, 0.95))
        y = max(y, pagoda(x, 29.0, 0.9, 3, 1.4, 0.95))
        y = max(y, soft_roof(x, 6.0, 4.0, 2.2, 3.6, 0.5))
        y = max(y, soft_roof(x, 6.0, 2.6, 3.4, 4.3, 0.35))
        y = max(y, soft_roof(x, -34.0, 3.0, 2.0, 3.1, 0.4))
        y = max(y, soft_roof(x, 45.0, 3.2, 1.9, 3.0, 0.4))
        for cx in (-25.0, -6.0, 17.0, 37.0):
            y = max(y, pine_sil(x, cx, 3.6, 2.4))
        return y

    def town(x):
        y = 0.45 + 0.2 * math.sin(x * 0.17 + 0.4)
        for i in range(-16, 17):
            cx = i * 3.2 + 1.0 * math.sin(i * 1.7)
            hw = 1.25 + 0.4 * abs(math.sin(i * 2.3))
            eave = 0.95 + 0.45 * abs(math.sin(i * 1.1))
            y = max(y, soft_roof(x, cx, hw, eave, eave + 0.7 + 0.3 * abs(math.sin(i * 0.7)), 0.12 + 0.1 * (i % 2)))
        y = max(y, pagoda(x, -4.5, 0.6, 3, 0.95, 0.8))
        if abs(x - 12.5) < 0.35:  # fire watchtower (hinomi yagura)
            y = max(y, 3.3)
        y = max(y, soft_roof(x, 12.5, 0.75, 3.3, 3.85, 0.15))
        return y

    def garden(x):
        y = 0.2 + 0.15 * math.sin(x * 0.3)
        for i in range(-22, 23):
            cx = i * 2.6 + 0.9 * math.sin(i * 2.9)
            y = max(y, tree(x, cx, 0.7 + 0.4 * abs(math.sin(i * 1.3)), 0.4 + 0.5 * abs(math.sin(i * 0.9))))
        for i in range(-7, 8):
            y = max(y, pine_sil(x, i * 7.3 + 2.0 * math.sin(i * 2.1), 2.2 + 0.7 * hashf_s(i + 4.0), 1.7))
        for i in (-5, -1, 3, 7):
            y = max(y, soft_roof(x, i * 4.6 + 1.6, 1.3, 0.85, 1.6, 0.15))
        return y

    return [("Layer_0", -4.0, 0.0, garden), ("Layer_1", -12.0, 0.33, town), ("Layer_2", -24.0, 0.66, temple),
            ("Layer_3", -48.0, 1.0, far)]


def hashf_s(n):
    return hashf(n * 1.37 + 0.5)


# --------------------------------------------------------------------------


def build_asset(root_name, file_name, parts, anchors=None):
    reset_scene()
    root = street_root(root_name)
    for child_name, arrays in parts:
        if arrays is not None:
            mesh(child_name, arrays, root)
    for name, p in (anchors or {}).items():
        empty(name, p, parent=root)
    export_glb(os.path.join(out_dir(), file_name))


def main():
    build_asset("StreetSlotPad", "street_slot_pad.glb", [("Pad", slot_pad())])
    build_asset("StreetRetainingWall", "street_retaining_wall.glb", [
        ("Wall", extrude_x(wall_profile(), -HALF, HALF)),
        ("Brackets", brackets_kit()),
        ("Niche", niche_kit()),
        ("Culvert", culvert_kit()),
        ("Moss_0", moss_kit(1.0)),
        ("Moss_1", moss_kit(2.0)),
        ("Moss_2", moss_kit(3.0)),
    ])
    build_asset("StreetLaneDeck", "street_lane_deck.glb", [
        ("Deck", extrude_x(deck_profile(), -HALF, HALF, nx=2)),
        ("Embankment", extrude_x(embankment_profile(), -HALF, HALF)),
    ])
    flight, lanterns = stairs()
    build_asset("StreetStairs", "street_stairs.glb", [
        ("Stairs", flight), ("Lantern_L", lanterns["L"][0]), ("Lantern_R", lanterns["R"][0]),
    ], {"Light_L": lanterns["L"][1], "Light_R": lanterns["R"][1]})
    dock, lights = entry_dock()
    build_asset("StreetEntryDock", "street_entry_dock.glb", [("Dock", dock)],
                {"Light_0": lights[0], "Light_1": lights[1]})
    gate, glow, braziers, glow_at = moon_gate()
    build_asset("StreetExitMoonGate", "street_exit_moongate.glb", [
        ("Gate", gate), ("Glow", glow), ("Brazier_L", braziers["L"][0]), ("Brazier_R", braziers["R"][0]),
    ], {"Light_Glow": glow_at, "Light_Brazier_L": braziers["L"][1], "Light_Brazier_R": braziers["R"][1]})
    build_asset("StreetBufferProps", "street_buffer_props.glb", [
        ("Townhouse", townhouse()), ("Bamboo", bamboo()), ("Pine", pine()), ("Crates", crates()),
        ("Pilings", pilings()), ("Sampan", sampan()),
    ])
    layers = []
    for name, z, depth, top in skyline_layers():
        span = 75.0 - z * 1.2
        n = int(span * 2 / 0.12)
        c = (depth, 0.0, 0.0, 0.0)
        layers.append((name, flat_band(top, lambda x: -16.0, -span, span, n, z, 0.3, c, 9)))
    build_asset("StreetSkyline", "street_skyline.glb", layers)
    print("[edo] street kit slot_w=%.2f rise=%.2f setback=%.2f overhang=%.2f river_y=%.2f stair=%d x %.3f/%.3f" % (
        SLOT_W, RISE, SETBACK, OVERHANG, RIVER_Y, STAIR_N, STAIR_H / STAIR_N,
        (STAIR_FOOT_Z - STAIR_TOP_Z) / STAIR_N))


main()

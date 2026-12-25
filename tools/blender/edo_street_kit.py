"""Shared terraced-street kit: lane metrics, backdrop palette, extruded profiles.

Lane-local space (same convention as the stalls): +Y up, customer side toward +Z,
origin on the lane deck at the centre line of the placement slots (a stall's
origin). Every terrace segment is exactly SLOT_W wide in X and tiles seamlessly,
so any slots_per_lane builds from the same .glb files.

Street channels (read by assets/shaders/street_terrain.gdshader, never outlined):
  COLOR_0  rgb = base colour (display space), a = emissive 0..1
  UV2      x = street material code (SMAT), y = 0 (no sumi ink: rule 1 of the
           foreground / background separation)
  UV       metres: x = lane-local x, y = lane-local z (or y for vertical faces)
"""

import math

from edo_geo import Geom, col, orient_all, v_norm

# --------------------------------------------------------------------------
# Lane metrics (single source of truth; exported as glTF extras on every
# street root node and read back by src/art_test/street_layout.gd)
# --------------------------------------------------------------------------

SLOT_W = 4.5          # placement slot pitch (a T3 theatre roof spans ~4.36)
BACK = -1.75          # retaining-wall face behind the slot row
FRONT = 2.85          # front curb edge of the walkway
WALK_Z = 1.95         # spirit walkway centre line
RISE = 5.7            # terrace step: ~1.6x a T1 stall (3.49-3.62), clears T3 at ~20 deg
SETBACK = FRONT - BACK  # 4.6: the next lane's curb sits on this lane's wall cap
RIVER_Y = -1.55       # river surface below Lane 1's deck
PAD = {"hx": 1.78, "hz": 1.22, "cz": -0.06}

METRICS = {
    "slot_w": SLOT_W, "back": BACK, "front": FRONT, "walk_z": WALK_Z, "rise": RISE,
    "setback": SETBACK, "river_y": RIVER_Y, "pad_hx": PAD["hx"], "pad_hz": PAD["hz"], "pad_cz": PAD["cz"],
}

# street material codes (UV2.x) -> street_terrain.gdshader
SMAT = {"solid": 0, "cobble": 1, "ashlar": 2, "dressed": 3, "pad": 4, "mark": 5, "paper": 6, "recess": 7,
        "embank": 8}

# Backdrop palette: a narrow, low-saturation cool indigo / plum value band (rule 2).
# Warm accents are limited to the gate lantern and the slot pads' corner inlays.
SPAL = {
    "cobble": col("#3b3756"), "ashlar": col("#36324d"), "dressed": col("#454060"), "dressedDark": col("#2e2a42"),
    "embank": col("#2f2b45"), "pad": col("#4a4566"), "padFrame": col("#332f4a"),
    "mark": col("#d6a565", 0.55), "markDim": col("#a57e55", 0.3),
    "recess": col("#262036"), "toro": col("#544d6c"), "toroGlow": col("#eaa866", 0.5),
    "woodPlum": col("#5c3743"), "woodDark": col("#33232d"), "tile": col("#2b2539"), "iron": col("#2a2430"),
    "lanternWarm": col("#ffb45e", 0.88), "lanternExit": col("#b9d3ff", 0.78), "capInk": col("#221722"),
    "banner": col("#3c4a78"), "bannerMark": col("#cfd8f2", 0.25),
}


# --------------------------------------------------------------------------
# Geometry helpers
# --------------------------------------------------------------------------


def extrude_x(strips, x0, x1, nx=1):
    """Sweep (z, y) profile strips across [x0, x1]; returns flattened channel arrays.

    strips: list of dicts {pts: [(z, y), ...], hint: (ny, nz), color, code}. Each strip
    is one smooth polyline (normals averaged along it); separate strips meet at hard
    edges. hint is the rough outward normal used to orient the strip. No end caps, so
    neighbouring segments butt together without seams.
    """
    pos, nrm, idx, cols, codes, uvs = [], [], [], [], [], []
    for s in strips:
        pts = s["pts"]
        n = len(pts)
        prof_n = []
        for i in range(n):
            a, b = pts[max(i - 1, 0)], pts[min(i + 1, n - 1)]
            tz, ty = b[0] - a[0], b[1] - a[1]
            ln = math.hypot(tz, ty) or 1.0
            ny, nz = tz / ln, -ty / ln
            if ny * s["hint"][0] + nz * s["hint"][1] < 0.0:
                ny, nz = -ny, -nz
            prof_n.append((ny, nz))
        vertical = abs(s["hint"][1]) > abs(s["hint"][0])
        base = len(pos)
        for j in range(nx + 1):
            x = x0 + (x1 - x0) * j / nx
            for i in range(n):
                z, y = pts[i]
                pos.append((x, y, z))
                nrm.append(v_norm((0.0, prof_n[i][0], prof_n[i][1])))
                cols.append(s["color"])
                codes.append(float(s["code"]))
                uvs.append((x, y if vertical else z))
        for j in range(nx):
            for i in range(n - 1):
                a = base + j * n + i
                b, c, d = a + 1, a + n, a + n + 1
                idx += [a, c, b, b, c, d]
    orient_all(pos, idx, nrm)
    return {"pos": pos, "nrm": nrm, "idx": idx, "color": cols, "code": codes, "uv": uvs}


def merge_arrays(*parts):
    out = {"pos": [], "nrm": [], "idx": [], "color": [], "code": [], "uv": []}
    for p in parts:
        off = len(out["pos"])
        for key in ("pos", "nrm", "color", "code", "uv"):
            out[key] += p[key]
        out["idx"] += [i + off for i in p["idx"]]
    return out


def kit_arrays(kit, code_of_mat=None):
    """Edo Kit -> street channel arrays (stall MAT codes remapped to SMAT, UV = metres)."""
    b = kit.build()
    remap = code_of_mat or {}
    codes = [float(remap.get(int(m), int(m))) for m in b["mat"]]
    uvs = [(p[0], p[1]) for p in b["pos"]]
    return {"pos": b["pos"], "nrm": b["nrm"], "idx": b["idx"], "color": b["color"], "code": codes, "uv": uvs}


def street_data(arrays):
    """Channel arrays -> edo_geo.build_object data (UV2 = (code, ink 0))."""
    return {
        "pos": arrays["pos"], "nrm": arrays["nrm"], "idx": arrays["idx"], "color": arrays["color"],
        "uv": arrays["uv"], "uv2": [(c, 0.0) for c in arrays["code"]],
    }


def arc_pts(cz, cy, r, a0, a1, n=4):
    """Quarter-round fillet points (angles in radians, 0 = +z, pi/2 = +y)."""
    return [(cz + r * math.cos(a0 + (a1 - a0) * i / n), cy + r * math.sin(a0 + (a1 - a0) * i / n))
            for i in range(n + 1)]


def flat_band(top, bottom, x0, x1, n, z, thick, color, code):
    """Silhouette card: region between top(x) and bottom(x), front face at z, thin depth."""
    pos, nrm, idx = [], [], []
    xs = [x0 + (x1 - x0) * i / n for i in range(n + 1)]
    for x in xs:
        pos += [(x, top(x), z), (x, bottom(x), z)]
        nrm += [(0.0, 0.0, 1.0), (0.0, 0.0, 1.0)]
    for i in range(n):
        a = i * 2
        idx += [a, a + 1, a + 2, a + 2, a + 1, a + 3]
    # rim strip along the top so the card has a little thickness at grazing angles
    b = len(pos)
    for x in xs:
        pos += [(x, top(x), z), (x, top(x), z - thick)]
        nrm += [(0.0, 1.0, 0.0), (0.0, 1.0, 0.0)]
    for i in range(n):
        a = b + i * 2
        idx += [a, a + 1, a + 2, a + 2, a + 1, a + 3]
    orient_all(pos, idx, nrm)
    g = Geom(pos, nrm, idx)
    return {"pos": g.pos, "nrm": g.nrm, "idx": g.idx, "color": [color] * len(pos), "code": [float(code)] * len(pos),
            "uv": [(p[0], p[1]) for p in pos]}

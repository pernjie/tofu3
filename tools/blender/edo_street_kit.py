"""Shared terraced-street kit: lane metrics, backdrop palette, extruded profiles.

Lane-local space (same convention as the stalls): +Y up, customer side toward +Z,
origin on the lane deck at the centre line of the placement slots (a stall's
origin). Every terrace segment is exactly SLOT_W wide in X and tiles seamlessly,
so any slots_per_lane builds from the same .glb files.

Street channels (read by assets/shaders/street_terrain.gdshader, never outlined):
  COLOR_0  rgb = base colour (display space), a = emissive 0..1
  UV2      x = street material code (SMAT), y = 0 (no sumi ink: rule 1 of the
           foreground / background separation; route pieces, props and the skyline
           stay unoutlined too)
  UV       metres: x = lane-local x, y = lane-local z (or y for vertical faces)
"""

import math

from edo_geo import Geom, col, orient_all, v_norm

# --------------------------------------------------------------------------
# Lane metrics (single source of truth; exported as glTF extras on every
# street root node and read back by src/street3d/street_layout.gd)
# --------------------------------------------------------------------------

SLOT_W = 4.3          # placement slot pitch: a snug yatai row (T1 tofu eaves 3.77, theatre eaves 4.61)
# Two-zone terrace, back to front: retaining wall | raised dark stone terrace strip (stalls,
# slot pads) | step down | lighter cobble walkway (spirits) | low stone curb.
BACK = -2.3           # retaining-wall face behind the terrace strip (stall backs reach -1.73)
WALK_BACK = 1.4       # front nosing of the terrace strip = back edge of the walkway
WALK_Y = -0.07        # walkway surface below the terrace strip
WALK_Z = 2.0          # spirit walkway centre line
CURB_Z = 2.44         # back edge of the curb stones
FRONT = 2.6           # front edge of the curb (curb top is level with the terrace strip, y = 0)
RISE = 4.4            # terrace step: ~1.22x a T1 stall (3.49-3.62)
SETBACK = 4.65        # tuned with RISE so a T3 finial stays >= 8-14 px below the next curb at ~20 deg
OVERHANG = FRONT - SETBACK - BACK  # 0.25: the upper walkway lip overhangs the wall on timber brackets
RIVER_Y = -1.55       # river surface below Lane 1's deck
PAD = {"hx": 1.74, "hz": 1.22, "cz": -0.06}
# Route pieces at the lane ends (lane-local, measured from the board's outer slot edge).
STAIR_W = 1.5         # stair flight width between the cheek walls (outer width ~1.9)
STAIR_FOOT_Z = 2.3    # first riser on the lower walkway
ROUTE_GAP = 1.3       # route piece centre beyond the board edge (slots * SLOT_W / 2)
GATE_Z = 0.55         # moon-gate wall plane (spirits turn off the walkway into it)

METRICS = {
    "slot_w": SLOT_W, "back": BACK, "front": FRONT, "walk_z": WALK_Z, "walk_back": WALK_BACK, "walk_y": WALK_Y,
    "curb_z": CURB_Z, "rise": RISE, "setback": SETBACK, "overhang": OVERHANG, "river_y": RIVER_Y,
    "pad_hx": PAD["hx"], "pad_hz": PAD["hz"], "pad_cz": PAD["cz"], "stair_w": STAIR_W, "stair_foot_z": STAIR_FOOT_Z,
    "route_gap": ROUTE_GAP, "gate_z": GATE_Z,
}

# street material codes (UV2.x) -> street_terrain.gdshader
SMAT = {"solid": 0, "cobble": 1, "ashlar": 2, "dressed": 3, "pad": 4, "mark": 5, "paper": 6, "recess": 7,
        "embank": 8, "terrace": 10, "moss": 11, "timber": 12, "moonglow": 13, "curb": 14, "foliage": 15,
        "water_wood": 16, "tile": 17}

# Backdrop palette: a narrow, low-saturation cool indigo / plum value band (rule 2).
# Warm accents are limited to route lanterns, the moon-gate glow, the brazier embers and the
# slot pads' corner inlays.
SPAL = {
    "cobble": col("#46415f"), "terrace": col("#2f2b44"), "ashlar": col("#36324d"), "dressed": col("#454060"),
    "dressedDark": col("#2e2a42"), "curb": col("#4d4866"),
    "embank": col("#2f2b45"), "pad": col("#3f3a59"), "padFrame": col("#2c2840"),
    "mark": col("#d6a565", 0.55), "markDim": col("#a57e55", 0.3),
    "recess": col("#1f1a2e"), "toro": col("#544d6c"), "toroGlow": col("#eaa866", 0.5),
    "woodPlum": col("#5c3743"), "woodDark": col("#33232d"), "woodWeather": col("#4a3d4c"),
    "woodGrey": col("#3d3646"), "tile": col("#2b2539"), "iron": col("#2a2430"),
    "lanternWarm": col("#ffb45e", 0.88), "capInk": col("#221722"),
    "moss": col("#34404e"), "mossDark": col("#2a3140"),
    "stairRiser": col("#2f2b44"), "stairTread": col("#514c6b"), "foliage": col("#262b3d"), "foliageDark": col("#1d2132"),
    "bamboo": col("#2d3a45"), "plaster": col("#433e5a"), "shutter": col("#2f2836"), "paperDim": col("#9d7f6e", 0.22),
    "moonGlow": col("#f3d9a0", 1.0), "bronze": col("#3a3437"), "ember": col("#ff9a4a", 0.9),
    "rope": col("#5a4b4f"), "plaque": col("#2c2b48"), "archTile": col("#3d4266"), "ridge": col("#4b4a6c"),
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


def prism_x(poly, x0, x1):
    """Closed prism: a convex (z, y) polygon swept across [x0, x1], flat-shaded (hard edges)."""
    pos, nrm, idx = [], [], []
    n = len(poly)
    for x, s in ((x0, -1.0), (x1, 1.0)):
        b = len(pos)
        for z, y in poly:
            pos.append((x, y, z))
            nrm.append((s, 0.0, 0.0))
        for i in range(1, n - 1):
            idx += [b, b + i, b + i + 1]
    cz = sum(p[0] for p in poly) / n
    cy = sum(p[1] for p in poly) / n
    for i in range(n):
        (za, ya), (zb, yb) = poly[i], poly[(i + 1) % n]
        tz, ty = zb - za, yb - ya
        ln = math.hypot(tz, ty) or 1.0
        nz, ny = ty / ln, -tz / ln
        if nz * ((za + zb) / 2 - cz) + ny * ((ya + yb) / 2 - cy) < 0.0:
            nz, ny = -nz, -ny
        b = len(pos)
        pos += [(x0, ya, za), (x1, ya, za), (x0, yb, zb), (x1, yb, zb)]
        nrm += [(0.0, ny, nz)] * 4
        idx += [b, b + 1, b + 2, b + 2, b + 1, b + 3]
    orient_all(pos, idx, nrm)
    return Geom(pos, nrm, idx)


def height_sheet(fn, x0, x1, z0, z1, nx, nz, thick):
    """Closed thin shell whose top follows y = fn(x, z) (roofs, landings); smooth normals."""
    def top_n(x, z):
        e = 1e-3
        dx = (fn(x + e, z) - fn(x - e, z)) / (2 * e)
        dz = (fn(x, z + e) - fn(x, z - e)) / (2 * e)
        return v_norm((-dx, 1.0, -dz))

    pos, nrm, idx = [], [], []
    xs = [x0 + (x1 - x0) * i / nx for i in range(nx + 1)]
    zs = [z0 + (z1 - z0) * j / nz for j in range(nz + 1)]
    cols = nz + 1
    for sign in (1.0, -1.0):
        b = len(pos)
        for x in xs:
            for z in zs:
                n = top_n(x, z)
                pos.append((x, fn(x, z) - (0.0 if sign > 0 else thick), z))
                nrm.append(n if sign > 0 else (-n[0], -n[1], -n[2]))
        for i in range(nx):
            for j in range(nz):
                a = b + i * cols + j
                idx += [a, a + cols, a + 1, a + 1, a + cols, a + cols + 1]
    # perimeter band
    ring = [(x, z0) for x in xs] + [(x1, z) for z in zs[1:]] + [(x, z1) for x in reversed(xs[:-1])] + \
        [(x0, z) for z in reversed(zs[1:-1])]
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    for k in range(len(ring)):
        (xa, za), (xb, zb) = ring[k], ring[(k + 1) % len(ring)]
        out = v_norm(((xa + xb) / 2 - cx, 0.0, (za + zb) / 2 - cz))
        if abs(xa - xb) < 1e-9:
            out = (1.0 if xa > cx else -1.0, 0.0, 0.0)
        elif abs(za - zb) < 1e-9:
            out = (0.0, 0.0, 1.0 if za > cz else -1.0)
        b = len(pos)
        ya, yb = fn(xa, za), fn(xb, zb)
        pos += [(xa, ya, za), (xb, yb, zb), (xa, ya - thick, za), (xb, yb - thick, zb)]
        nrm += [out] * 4
        idx += [b, b + 2, b + 1, b + 1, b + 2, b + 3]
    orient_all(pos, idx, nrm)
    return Geom(pos, nrm, idx)


def ellipsoid(rx, ry, rz, seg_u=14, seg_v=9):
    """Smooth ellipsoid blob (foliage pads, leaf masses)."""
    pos, nrm, idx = [], [], []
    for i in range(seg_v + 1):
        v = math.pi * i / seg_v
        for j in range(seg_u + 1):
            u = 2 * math.pi * j / seg_u
            d = (math.sin(v) * math.cos(u), math.cos(v), math.sin(v) * math.sin(u))
            pos.append((rx * d[0], ry * d[1], rz * d[2]))
            nrm.append(v_norm((d[0] / rx, d[1] / ry, d[2] / rz)))
    cols = seg_u + 1
    for i in range(seg_v):
        for j in range(seg_u):
            a = i * cols + j
            idx += [a, a + cols, a + 1, a + 1, a + cols, a + cols + 1]
    orient_all(pos, idx, nrm)
    return Geom(pos, nrm, idx)


def hashf(n):
    s = math.sin(n * 127.1 + 311.7) * 43758.5453123
    return s - math.floor(s)

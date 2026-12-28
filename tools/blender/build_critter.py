"""Spirit critters (summoned tokens) -> assets/models/critter_<species>.glb

A small floating spirit animal, built for the summons (the Cat Lady's Cat first; a dog and a
chicken later). It is its own body, not the guest's: a chubby loaf lying along the street with a
big round head, full cheeks and a small chest, its body trailing behind into one long ghostly wisp
(the guests' hem, in critter form) that curls up at the tip as the tail, floating with no legs. One shared body; each species only adds
its own parts (ears, tail, paws, face extras) in SPECIES below.

The body is a smooth union of ellipsoids and a tapered tube along the wisp's curve (a signed
distance field), meshed by marching tetrahedra with its vertices pulled onto the exact surface and
normals from the field's gradient, so the inverted-hull ink stays as
clean as on the guests. It uses the guests' channel layout and shaders (edo_toon spirit mode +
edo_outline), so it takes the same pastel body gradient, ink, and the cloak billow on its wisp:
  UV   x = gradient t (crown 0 -> wisp tip 1), y = spine arc s (body units)
  UV2  x = wisp deform weight (0 on head and chest), y = ink weight
Parts (ears, tail, paws) take the guests' arm material; inner ears and the nose take the flat ink
material with their own colour, like the face.

Body units: head centre at the origin, +Y up, face toward +Z; glb = body units * RIG_SCALE with
the origin at the lowest point (exported as glTF extras rig_scale / rig_origin_y, like the guest).

Node layout (critter_cat.glb):
  CritterBase
    Body
    Part_Ear_R, Part_Ear_L     origin at the ear root (rotate to perk / droop)
      EarInner_R, EarInner_L   coral inner ear
    Part_Tail                  a separate tail, for species whose tail isn't the wisp (sways)
    Part_Paw_R, Part_Paw_L     origin at the paw root (the right paw beckons when happy)
    Face                       head centre; same feature names as the guest's (SpiritRig._apply_face)
      Eye_R, Eye_L (+ *_Highlight), HappyEye_R, HappyEye_L
      Mouth_Smile (cat w-mouth), Mouth_O, Mouth_Happy (+ Mouth_Happy_Coral)
      Nose                     sits in the dip of the "w"; moves with the mouth
    Anchor_Hat                 crown top
    Anchor_HemTip_1..3         points along the wisp, for the motes

Run: blender --background --factory-startup --python tools/blender/build_critter.py [-- --out=PATH]
"""

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import build_spirit as bs  # noqa: E402
from edo_geo import (  # noqa: E402
    accumulate_normals,
    boundary_from_inside,
    build_object,
    clamp,
    empty,
    export_glb,
    fix_winding,
    hex_rgb,
    lerp,
    loft,
    orient_all,
    m_from_basis,
    m_translate,
    out_path,
    reset_scene,
    smooth,
    v_add,
    v_cross,
    v_dot,
    v_len,
    v_norm,
    v_scale,
    v_sub,
)

RIG_SCALE = 0.66
INK = tuple(hex_rgb("#221a38")) + (0.9,)
WHITE = (1.0, 1.0, 1.0, 1.0)
CORAL = tuple(hex_rgb("#e9928a")) + (0.8,)
PINK = tuple(hex_rgb("#f2a3a8")) + (0.75,)

# ---------------------------------------------------------------------------
# Body: smooth union of ellipsoids (centre, radii) and the wisp
# ---------------------------------------------------------------------------
HEAD = ((0.0, 0.0, 0.0), (0.41, 0.345, 0.36))
CHEEKS = ((0.0, -0.1, 0.05), (0.45, 0.22, 0.3))
CHEST = ((0.0, -0.24, -0.06), (0.31, 0.22, 0.3))
# the wisp: a Bezier spine (body units) with its radius at each control point; it leaves the back
# of the chest, trails down and back, then curls up and a little to the side as the cat's tail
WISP = [((0.0, -0.2, -0.18), 0.24), ((0.0, -0.44, -0.5), 0.15), ((0.0, -0.42, -0.88), 0.085),
        ((-0.05, -0.14, -1.1), 0.06), ((-0.12, 0.13, -1.0), 0.042), ((-0.14, 0.2, -0.86), 0.026)]
K_BODY, K_WISP = 0.17, 0.2
GRID_H = 0.016  # marching-tetrahedra cell size (body units)


def _bezier(pts, t):
    n = len(pts) - 1
    out = np.zeros(3)
    for i, q in enumerate(pts):
        out = out + math.comb(n, i) * (t ** i) * ((1 - t) ** (n - i)) * np.asarray(q)
    return out


WISP_N = 72
WISP_T = np.linspace(0.0, 1.0, WISP_N + 1)
WISP_P = np.array([_bezier([q for q, _ in WISP], t) for t in WISP_T])
WISP_R = np.array([_bezier([(r, 0.0, 0.0) for _, r in WISP], t)[0] for t in WISP_T])
Y_TOP = 0.345


def _ellipsoid_np(p, c, r):
    q = (p - np.asarray(c)) / np.asarray(r)
    k0 = np.linalg.norm(q, axis=1)
    k1 = np.linalg.norm(q / np.asarray(r), axis=1)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)


def _smin_np(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def _wisp_np(p):
    """Distance to the tapered wisp, with the spine parameter of the nearest point."""
    best = np.full(len(p), 1e9)
    best_t = np.zeros(len(p))
    for i in range(WISP_N):
        a, b = WISP_P[i], WISP_P[i + 1]
        ab = b - a
        h = np.clip(((p - a) @ ab) / (ab @ ab), 0.0, 1.0)
        d = np.linalg.norm(p - (a + h[:, None] * ab), axis=1) - (WISP_R[i] + (WISP_R[i + 1] - WISP_R[i]) * h)
        m = d < best
        best = np.where(m, d, best)
        best_t = np.where(m, WISP_T[i] + (WISP_T[i + 1] - WISP_T[i]) * h, best_t)
    return best, best_t


def sdf_np(p):
    d = _smin_np(_ellipsoid_np(p, *HEAD), _ellipsoid_np(p, *CHEEKS), K_BODY * 0.7)
    d = _smin_np(d, _ellipsoid_np(p, *CHEST), K_BODY)
    w, _ = _wisp_np(p)
    return _smin_np(d, w, K_WISP)


def body_sdf(p):
    return float(sdf_np(np.array([p], dtype=float))[0])


def grad_np(p, e=1e-4):
    g = np.zeros_like(p)
    for k in range(3):
        d = np.zeros(3)
        d[k] = e
        g[:, k] = (sdf_np(p + d) - sdf_np(p - d)) / (2 * e)
    return g


def sdf_normal(fn, p, e=1e-4):
    g = grad_np(np.array([p], dtype=float), e)[0]
    return tuple(g / max(np.linalg.norm(g), 1e-12))


def ray_hit(fn, origin, d, r_max=1.4, steps=40):
    lo, hi = 0.0, r_max
    for _ in range(steps):
        m = (lo + hi) * 0.5
        if fn(v_add(origin, v_scale(d, m))) < 0.0:
            lo = m
        else:
            hi = m
    return v_add(origin, v_scale(d, (lo + hi) * 0.5))


# Kuhn split of a cube into six tetrahedra round its 0-6 diagonal
_CUBE = [(0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0), (0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]
_TETS = [(0, 1, 2, 6), (0, 2, 3, 6), (0, 3, 7, 6), (0, 7, 4, 6), (0, 4, 5, 6), (0, 5, 1, 6)]


def march(lo, hi, h):
    """Marching tetrahedra over the field: a closed, welded mesh of the body surface, its vertices
    pulled onto the exact surface, with normals from the field's gradient."""
    nx, ny, nz = (int(math.ceil((hi[k] - lo[k]) / h)) + 1 for k in range(3))
    xs = [lo[0] + h * np.arange(nx), lo[1] + h * np.arange(ny), lo[2] + h * np.arange(nz)]
    gx, gy, gz = np.meshgrid(*xs, indexing="ij")
    pts = np.stack([gx.ravel(), gy.ravel(), gz.ravel()], axis=1)
    val = sdf_np(pts).reshape(nx, ny, nz)
    corner = np.stack([val[i:nx - 1 + i, j:ny - 1 + j, k:nz - 1 + k] for (i, j, k) in _CUBE], axis=-1)
    cells = np.argwhere((corner.min(axis=-1) < 0) & (corner.max(axis=-1) > 0))

    def nid(i, j, k):
        return (i * ny + j) * nz + k

    verts, keys, tris = [], {}, []

    def edge(a, b):
        key = (a, b) if a < b else (b, a)
        if key not in keys:
            pa, pb = pts[a], pts[b]
            va, vb = val.flat[a], val.flat[b]
            keys[key] = len(verts)
            verts.append(pa + (pb - pa) * (va / (va - vb)))
        return keys[key]

    for (i, j, k) in cells:
        ids = [nid(i + o[0], j + o[1], k + o[2]) for o in _CUBE]
        for tet in _TETS:
            v = [ids[c] for c in tet]
            inside = [val.flat[x] < 0 for x in v]
            n_in = sum(inside)
            if n_in in (0, 4):
                continue
            if n_in in (1, 3):
                lone = inside.index(n_in == 1)
                others = [v[x] for x in range(4) if x != lone]
                tris.append([edge(v[lone], o) for o in others])
            else:
                a, b = [v[x] for x in range(4) if inside[x]]
                c, d = [v[x] for x in range(4) if not inside[x]]
                e_ac, e_ad, e_bd, e_bc = edge(a, c), edge(a, d), edge(b, d), edge(b, c)
                tris += [[e_ac, e_ad, e_bd], [e_ac, e_bd, e_bc]]
    p = np.array(verts)
    tris = np.array([t for t in tris if len(set(t)) == 3])
    p = project(p)
    # tangential relaxation: marching tetrahedra leave many slivers, so slide each vertex toward the
    # middle of its neighbours along the surface (then back onto it) for even, well-shaped triangles
    edges = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    edges = np.concatenate([edges, edges[:, ::-1]])
    deg = np.bincount(edges[:, 0], minlength=len(p)).astype(float)
    for _ in range(10):
        acc = np.zeros_like(p)
        np.add.at(acc, edges[:, 0], p[edges[:, 1]])
        mid = acc / np.maximum(deg, 1.0)[:, None]
        g = grad_np(p)
        n = g / np.linalg.norm(g, axis=1)[:, None]
        d = mid - p
        p = project(p + 0.6 * (d - (d * n).sum(axis=1)[:, None] * n))
    g = grad_np(p)
    nrm = g / np.linalg.norm(g, axis=1)[:, None]
    return p, nrm, tris.tolist()


def project(p, steps=3):
    """Newton steps onto the zero surface."""
    for _ in range(steps):
        g = grad_np(p)
        p = p - (sdf_np(p) / np.maximum((g * g).sum(axis=1), 1e-12))[:, None] * g
    return p


def build_body():
    p, nrm, tris = march((-0.62, -0.78, -1.32), (0.62, 0.5, 0.52), GRID_H)
    _, wt = _wisp_np(p)
    dw, _ = _wisp_np(p)
    db = _smin_np(_ellipsoid_np(p, *HEAD), _ellipsoid_np(p, *CHEEKS), K_BODY * 0.7)
    db = _smin_np(db, _ellipsoid_np(p, *CHEST), K_BODY)
    on_wisp = np.clip((db - dw) / 0.12 + 0.5, 0.0, 1.0)  # 0 on the head and chest, 1 on the wisp
    g_head = np.clip((Y_TOP - p[:, 1]) / 0.95, 0.0, 0.72)
    g = np.maximum(g_head, on_wisp * (0.6 + 0.4 * wt))  # gradient runs head -> wisp tip
    w = on_wisp * np.clip((wt - 0.12) / 0.5, 0.0, 1.0)  # billow grows along the wisp
    pos = [tuple(x) for x in p]
    idx = [i for t in tris for i in t]
    nl = [tuple(x) for x in nrm]
    orient_all(pos, idx, nl)  # marching tetrahedra wind each triangle either way
    return {"pos": pos, "nrm": nl, "idx": idx,
            "uv": [(float(a), 0.68 + 1.2 * float(a)) for a in g],
            "uv2": [(float(a), 1.0 - 0.2 * float(a)) for a in w],
            "color": [(0.0, 0.0, 0.0, 1.0)] * len(pos)}


def head_point(yaw, pitch):
    """Point and normal on the body surface seen from the head centre."""
    d = (math.cos(pitch) * math.sin(yaw), math.sin(pitch), math.cos(pitch) * math.cos(yaw))
    p = ray_hit(body_sdf, (0.0, 0.0, 0.0), d, r_max=0.8)
    return p, sdf_normal(body_sdf, p)


# ---------------------------------------------------------------------------
# Parts in the arm material: (gradient t, ink weight) channels
# ---------------------------------------------------------------------------


def part_data(geom, g_of, ink_of, origin):
    pos = [v_sub(p, origin) for p in geom.pos]
    uv = [(g_of(p), 0.0) for p in geom.pos]
    uv2 = [(0.0, ink_of(p)) for p in geom.pos]
    return {"pos": [v_scale(p, RIG_SCALE) for p in pos], "nrm": geom.nrm, "idx": geom.idx, "uv": uv,
            "uv2": uv2, "color": [(0.0, 0.0, 0.0, 1.0)] * len(pos)}


def _frame_from(t_axis, up_hint):
    t = v_norm(t_axis)
    x = v_norm(v_cross(up_hint, t))
    z = v_cross(t, x)
    return x, z, t


def ear_geom(side, cfg):
    """A soft rounded triangle: a lofted wedge, wide and thin at the root, rounding to a tip that
    leans out. Returns (geom, root point, axes) so the inner ear can follow its front face."""
    root, n = head_point(side * cfg["yaw"], cfg["pitch"])
    axis = v_norm((side * cfg["lean"], 1.0, cfg["back"]))  # mostly up, leaning out a little
    fwd = v_norm(v_sub((0.0, 0.0, 1.0), v_scale(axis, axis[2])))
    xa = v_norm(v_cross(axis, fwd))  # across the ear
    base = v_sub(root, v_scale(axis, cfg["sink"]))
    h, w, dpt = cfg["h"] + cfg["sink"], cfg["w"], cfg["d"]

    def frame_at(t):
        p = v_add(base, v_scale(axis, t * h))
        p = v_add(p, v_scale(xa, side * cfg["curl"] * t * t * h))
        return {"p": p, "X": xa, "Z": fwd, "T": axis}

    def radius_at(t):
        taper = (1.0 - t) ** 0.85
        tip = math.sqrt(max(0.0, 1.0 - ((t - 0.86) / 0.14) ** 2)) if t > 0.86 else 1.0
        rx = w * (0.16 + 0.84 * taper) * tip
        return (max(rx, 0.0), max(dpt * (0.45 + 0.55 * taper) * tip, 0.0))

    rings = [0.5 - 0.5 * math.cos(math.pi * (i / 36)) for i in range(37)]
    g = loft(rings, 40, frame_at, radius_at, smooth_normals=True)
    return g, base, (xa, axis, fwd, frame_at, radius_at, h)


def inner_ear(side, ear):
    """Coral shell on the ear's front face, inset from its rim."""
    xa, axis, fwd, frame_at, radius_at, h = ear

    def fn(u, v):
        t = lerp(0.26, 0.8, v)
        f, r = frame_at(t), radius_at(t)
        across = (u * 2 - 1) * 0.62 * (1.0 - 0.75 * v)
        p = v_add(f["p"], v_scale(f["X"], across * r[0]))
        bulge = math.sqrt(max(0.0, 1.0 - across * across))
        return v_add(p, v_scale(fwd, r[1] * bulge + 0.004))

    from edo_geo import surface
    return surface(fn, 14, 20, hint=fwd, thick=0.003)


def tail_geom(cfg):
    pts = cfg["path"]

    def bez(t):
        n = len(pts) - 1
        p = (0.0, 0.0, 0.0)
        for i, q in enumerate(pts):
            b = math.comb(n, i) * (t ** i) * ((1 - t) ** (n - i))
            p = v_add(p, v_scale(q, b))
        return p

    def frame_fixed(t):
        e = 1e-3
        tg = v_norm(v_sub(bez(min(1.0, t + e)), bez(max(0.0, t - e))))
        z = v_norm(v_cross(tg, (1.0, 0.0, 0.0)))
        return {"p": bez(t), "X": v_cross(z, tg), "Z": z, "T": tg}

    def radius_at(t):
        r = lerp(cfg["r0"], cfg["r1"], t ** 0.8)
        if t > 0.9:
            r *= math.sqrt(max(0.0, 1.0 - ((t - 0.9) / 0.1) ** 2))
        if t < 0.03:
            r *= math.sqrt(max(0.0, 1.0 - ((0.03 - t) / 0.03) ** 2)) if t > 0 else 0.0
        return (r, r)

    rings = [0.5 - 0.5 * math.cos(math.pi * (i / 60)) for i in range(61)]
    return loft(rings, 28, frame_fixed, radius_at, smooth_normals=True), bez(0.0)


def paw_geom(side, cfg):
    c = (side * cfg["x"], cfg["y"], cfg["z"])
    r = cfg["r"]

    def frame_at(t):
        return {"p": (c[0], c[1], c[2] - r[2] + 2 * r[2] * t), "X": (1.0, 0.0, 0.0), "Z": (0.0, 1.0, 0.0),
                "T": (0.0, 0.0, 1.0)}

    def radius_at(t):
        s = math.sqrt(max(0.0, 1.0 - (2 * t - 1) ** 2))
        return (r[0] * s, r[1] * s * (0.9 + 0.1 * t))

    rings = [0.5 - 0.5 * math.cos(math.pi * (i / 24)) for i in range(25)]
    g = loft(rings, 28, frame_at, radius_at, smooth_normals=True)
    pivot = (c[0], c[1] + r[1] * 0.3, c[2] - r[2] * 0.75)
    return g, pivot


# ---------------------------------------------------------------------------
# Face shells (the guest's templates, wrapped onto the critter's head)
# ---------------------------------------------------------------------------
FACE_R = (0.41, 0.345)  # head radii that turn template units into yaw / pitch


def wrap(tpl, f):
    cr, sr = math.cos(f.get("rot", 0.0)), math.sin(f.get("rot", 0.0))
    ox, oy = f.get("ox", 0.0), f.get("oy", f.get("anchorV", 0.0))
    sx, sy = f.get("sx", 1.0), f.get("sy", 1.0)

    def mapped(u, v):
        u = (u - ox) * sx + ox
        v = (v - oy) * sy + oy
        uu, vv = u * cr - v * sr, u * sr + v * cr
        return head_point(f["yaw"] + uu / FACE_R[0], f["pitch"] + vv / FACE_R[1])

    pos = []
    for (u, v, h) in tpl["uvh"]:
        p, n = mapped(u, v)
        pos.append(v_add(p, v_scale(n, h)))
    nrm = accumulate_normals(pos, tpl["idx"])
    origin, n0 = mapped(ox, oy)
    e = 0.004
    tu = v_sub(mapped(ox + e, oy)[0], mapped(ox - e, oy)[0])
    tu = v_norm(v_sub(tu, v_scale(n0, v_dot(tu, n0))))
    tv = v_cross(n0, tu)
    return pos, nrm, (origin, tu, tv, n0)


def to_local(frame, pos, nrm, rel_origin=(0.0, 0.0, 0.0)):
    o, x, y, z = frame
    lp = [(v_dot(v_sub(p, o), x) * RIG_SCALE, v_dot(v_sub(p, o), y) * RIG_SCALE, v_dot(v_sub(p, o), z) * RIG_SCALE)
          for p in pos]
    ln = [(v_dot(n, x), v_dot(n, y), v_dot(n, z)) for n in nrm]
    return lp, ln


def frame_matrix(frame, rel=None):
    o, x, y, z = frame
    if rel is None:
        return m_from_basis(x, y, z, v_scale(o, RIG_SCALE))
    po, px, py, pz = rel
    lo = v_scale(v_sub(o, po), RIG_SCALE)
    loc = lambda a: (v_dot(a, px), v_dot(a, py), v_dot(a, pz))  # noqa: E731
    return m_from_basis(loc(x), loc(y), loc(z), loc(lo))


def face_feature(name, parent, tpl, f, color, rel=None):
    pos, nrm, frame = wrap(tpl, f)
    lp, ln = to_local(frame, pos, nrm)
    data = {"pos": lp, "nrm": ln, "idx": tpl["idx"], "color": [color] * len(lp), "uv2": [(0.0, 0.0)] * len(lp)}
    ob = build_object(name, data, parent=parent, matrix=frame_matrix(frame, rel), material="edo_spirit_ink")
    return ob, frame


def scaled_tpl(tpl, s):
    return {"uvh": [(u * s, v * s, h) for (u, v, h) in tpl["uvh"]], "idx": tpl["idx"]}


# The cat's face is designed for street size first, in three marks: the eyes (the guests', the
# strongest mark), one bold "w" mouth in the guests' smile line weight, and a small pink nose set in
# the dip of the "w" so nose and mouth read as one shape. (Drawn whiskers crowded the small face; the
# ears and the curled wisp already say cat.) Template units: v up, the "w" centred on v = 0.
W_MOUTH = {"hw": 0.068, "depth": 0.026, "top": 0.004, "line": 0.0145}
NOSE = {"tip": 0.0145, "h": 0.03, "hw": 0.028}


def cat_face_templates():
    t = bs.build_templates()
    out = {k: scaled_tpl(t[k], 0.86) for k in ("eye", "catch", "happyEye", "mouthO", "mouthD", "tongue")}
    m = W_MOUTH
    out["smile"] = bs.ribbon_template(
        lambda s: ((s - 0.5) * 2 * m["hw"], m["top"] - m["depth"] * math.sin(math.pi * abs((s - 0.5) * 2))),
        samples=72, across=8, width=m["line"], taper=0.3, skirt=0.01)
    n = NOSE
    v0, v1 = n["tip"], n["tip"] + n["h"]

    def nose_inside(u, v):  # a soft inverted triangle whose tip sits just above the cusp of the "w"
        if v < v0 or v > v1:
            return False
        k = (v - v0) / n["h"]
        half = n["hw"] * (0.18 + 0.82 * math.sqrt(k)) * (1.0 - 0.25 * k * k)
        return abs(u) <= half
    c = (0.0, v0 + n["h"] * 0.6)
    nb = boundary_from_inside(nose_inside, c, 0.06, 56)
    out["nose"] = bs.dome_template(nb, center=c, rings=6, segs=56, height=0.004, rim_lift=0.0018, skirt=0.01,
                                   prof=3)
    return out


SPECIES = {
    "cat": {
        "ear": {"yaw": 0.5, "pitch": 0.7, "lean": 0.34, "back": 0.02, "sink": 0.07, "h": 0.25, "w": 0.15,
                "d": 0.08, "curl": 0.05},
        "tail": None,  # the body's wisp is the cat's tail
        "paw": {"x": 0.155, "y": -0.37, "z": 0.21, "r": (0.095, 0.075, 0.115)},
        "face": {"eyeYaw": 0.37, "eyePitch": -0.01, "mouthPitch": -0.3},
    },
}


def main(species="cat"):
    reset_scene()
    cfg = SPECIES[species]
    body = build_body()
    min_y = min(p[1] for p in body["pos"])
    shift = (0.0, -min_y, 0.0)

    def glb(p):
        return v_scale(v_add(p, shift), RIG_SCALE)

    root = empty("CritterBase")
    root["rig_scale"] = RIG_SCALE
    root["rig_origin_y"] = min_y
    body["pos"] = [glb(p) for p in body["pos"]]
    build_object("Body", body, parent=root, material="edo_spirit_body")

    # ears
    for name, side in (("R", 1.0), ("L", -1.0)):
        g, base, ear = ear_geom(side, cfg["ear"])
        h = ear[5]
        data = part_data(g, lambda p: clamp(0.1 - 0.12 * (p[1] - 0.2), 0.0, 0.2),
                         lambda p, b=base, a=ear[1], hh=h: smooth(0.3, 0.5, v_dot(v_sub(p, b), a) / hh), base)
        ob = build_object("Part_Ear_" + name, data, parent=root, matrix=m_translate(glb(base)),
                          material="edo_spirit_body")
        ig = inner_ear(side, ear)
        build_object("EarInner_" + name, {"pos": [v_scale(v_sub(p, base), RIG_SCALE) for p in ig.pos],
                                          "nrm": ig.nrm, "idx": ig.idx, "color": [PINK] * len(ig.pos),
                                          "uv2": [(0.0, 0.0)] * len(ig.pos)},
                     parent=ob, material="edo_spirit_ink")

    # a separate tail (species whose tail isn't the wisp)
    if cfg["tail"]:
        tg, troot = tail_geom(cfg["tail"])
        data = part_data(tg, lambda p: clamp(0.45 - 0.35 * (p[1] + 0.2), 0.05, 0.6),
                         lambda p, r=troot: smooth(0.1, 0.22, v_len(v_sub(p, r))), troot)
        build_object("Part_Tail", data, parent=root, matrix=m_translate(glb(troot)), material="edo_spirit_body")

    # paws
    for name, side in (("R", 1.0), ("L", -1.0)):
        g, pivot = paw_geom(side, cfg["paw"])
        data = part_data(g, lambda p: 0.62, lambda p, pv=pivot: smooth(0.03, 0.09, v_len(v_sub(p, pv))), pivot)
        build_object("Part_Paw_" + name, data, parent=root, matrix=m_translate(glb(pivot)),
                     material="edo_spirit_body")

    # face
    fc = cfg["face"]
    tpl = cat_face_templates()
    face = empty("Face", glb((0.0, 0.0, 0.0)), root)
    eye_ry = bs.EYE["ry"] * 0.86
    for name, side in (("R", 1.0), ("L", -1.0)):
        f = {"yaw": side * fc["eyeYaw"], "pitch": fc["eyePitch"], "anchorV": -0.32 * eye_ry}
        eye, frame = face_feature("Eye_" + name, face, tpl["eye"], f, INK)
        face_feature("Eye_%s_Highlight" % name, eye, tpl["catch"], f, WHITE, rel=frame)
        hf = {"yaw": side * fc["eyeYaw"], "pitch": fc["eyePitch"] + 0.02, "rot": -side * 0.1}
        face_feature("HappyEye_" + name, face, tpl["happyEye"], hf, INK)
    face_feature("Nose", face, tpl["nose"], {"yaw": 0.0, "pitch": fc["mouthPitch"]}, CORAL)
    mp = fc["mouthPitch"]
    face_feature("Mouth_Smile", face, tpl["smile"], {"yaw": 0.0, "pitch": mp}, INK)
    # the "o" and the open happy mouth hang from just under the nose, as wide as the "w"
    o_ry = 0.0565 * 0.86 * 0.78
    face_feature("Mouth_O", face, tpl["mouthO"],
                 {"yaw": 0.0, "pitch": mp + (NOSE["tip"] - 0.006 - o_ry) / FACE_R[1], "sx": 0.78, "sy": 0.78}, INK)
    top = bs.MD["top"] * 0.86
    md = {"yaw": 0.0, "pitch": mp + (NOSE["tip"] - 0.006 - top) / FACE_R[1], "sx": 1.45, "sy": 1.3, "anchorV": top}
    mouth, frame = face_feature("Mouth_Happy", face, tpl["mouthD"], md, INK)
    face_feature("Mouth_Happy_Coral", mouth, tpl["tongue"], md, CORAL, rel=frame)

    empty("Anchor_Hat", glb(head_point(0.0, math.pi / 2)[0]), root)
    for i, t in enumerate((0.45, 0.7, 0.97)):  # along the wisp, for the motes
        k = int(round(t * WISP_N))
        empty("Anchor_HemTip_%d" % (i + 1), glb(tuple(WISP_P[k] + np.array([0.0, -WISP_R[k], 0.0]))), root)
    print("[edo] critter %s rig_origin_y=%.5f height=%.4f" % (species, min_y, (Y_TOP - min_y) * RIG_SCALE))
    export_glb(out_path("assets/models/critter_%s.glb" % species))


if __name__ == "__main__":
    main()

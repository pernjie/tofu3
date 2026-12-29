"""Midnight parade beasts -> assets/models/beast_<species>.glb

A beast is a glowing paper-lantern animal (docs/art-direction.md, "Midnight parade beasts"),
not a guest or a spirit, so it has its own body, built here, and its own shaders
(assets/shaders/beast_paper.gdshader, beast_walk.gdshaderinc), outlined in the guests' ink
(edo_outline.gdshader in its beast mode).

The whole animal is ONE smooth surface: a signed distance field of ellipsoids, round-cone legs and
tail tubes along curves, joined with smooth-min fillets, meshed by marching tetrahedra (as
build_critter.py does) with its vertices pulled onto the exact surface. Head, legs and tail grow out
of the body, so no join can look stuck on from any angle. Features that need crisp edges (eyes,
catchlights, nose) are small shells seated on the surface.

Channels (read by the beast shaders):
  COLOR.rgb  the paper paint (markings are painted, not modelled)
  COLOR.a    1 = draws the ink outline, 0.5 = no outline (eyes, catchlights)
  UV.x       which part moves the vertex, * 8: 1 front right, 2 front left, 3 back right,
             4 back left leg, 5 tail, 6 head (0 the body)
  UV.y       how much it moves with that part (0..1, blended across the join so the fillet bends
             smoothly; along a tail it grows from the root, so the tail bends and its base stays
             in the body)
  UV2.x      which tail of a fan (0..1 across it), so the tails ripple one after another instead of
             swinging as one; 0 for a beast with a single tail

Model units: Y up, +Z forward (the beast faces +Z), feet on y = 0; glb = model units * SCALE.
The head is turned toward +X (the camera side as it walks side-on); StreetGuest mirrors the beast
when it walks the other way. The rig pivots go out as glTF extras on BeastBase:
  leg_fr, leg_fl, leg_br, leg_bl, tail_root, neck  (glb units, Godot axes)
and how its tail moves: tail_sway (side to side) and tail_lift (up and down), in radians.

Run: blender --background --factory-startup --python tools/blender/build_beast.py [-- --only=tanuki]
"""

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import out_path  # noqa: E402

# glb = model units * SCALE (a beast stands about a guest's height, a little longer than one)
SCALE = 0.95
A = np.array


def hexc(h):
    h = h.lstrip("#")
    return np.array([(int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)])


# ---------------------------------------------------------------------------------- distance field

def ell(p, c, r):
    q = (p - c) / r
    k0 = np.linalg.norm(q, axis=1)
    k1 = np.linalg.norm(q / r, axis=1)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)


def cone(p, a, b, ra, rb):
    """Round cone from a (radius ra) to b (radius rb): distance, and the 0..1 spot along it."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    ab = b - a
    h = np.clip(((p - a) @ ab) / (ab @ ab), 0.0, 1.0)
    return np.linalg.norm(p - (a + h[:, None] * ab), axis=1) - (ra + (rb - ra) * h), h


def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def bez(pts, t):
    n = len(pts) - 1
    return sum(math.comb(n, i) * t ** i * (1 - t) ** (n - i) * np.asarray(q, float) for i, q in enumerate(pts))


def _ry(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


class Beast:
    """One species: its shapes (model units), markings and rig. Subclass per species."""

    name = ""
    # head turn toward the camera side, about a vertical axis through HEAD_PIVOT
    HEAD_TURN = 0.45
    HEAD_PIVOT = np.array([0.0, 0.8, 0.3])
    TAIL_N = 40
    # how far the tail swings side to side and lifts with the stride (radians)
    TAIL_SWAY = 0.34
    TAIL_LIFT = 0.1

    def __init__(self):
        self.hr_m = _ry(self.HEAD_TURN)
        tt = np.linspace(0, 1, self.TAIL_N + 1)
        self.tail_t = tt
        self.tails = [(np.array([bez(c, t) for t in tt]), self.tail_radius(tt, k))
                      for k, c in enumerate(self.tail_curves())]

    def tail_curves(self):
        """Control points of each tail (one list per tail; most beasts have one)."""
        return [self.TAIL_C]

    # a head-space point placed on the turned head
    def hr(self, q):
        return (self.hr_m @ (np.asarray(q, float) - self.HEAD_PIVOT)) + self.HEAD_PIVOT

    def tail(self, p):
        """Distance to the nearest tail, the 0..1 spot along it, and which tail it is."""
        best = np.full(len(p), 1e9)
        bt = np.zeros(len(p))
        bk = np.zeros(len(p), dtype=int)
        for k, (tp, tr) in enumerate(self.tails):
            for i in range(self.TAIL_N):
                d, h = cone(p, tp[i], tp[i + 1], tr[i], tr[i + 1])
                m = d < best
                best = np.where(m, d, best)
                bt = np.where(m, self.tail_t[i] + (self.tail_t[i + 1] - self.tail_t[i]) * h, bt)
                bk = np.where(m, k, bk)
        return best, bt, bk

    def head_sdf(self, p):
        return self.head_local((p - self.HEAD_PIVOT) @ self.hr_m + self.HEAD_PIVOT)

    def limbs(self, p):
        """Distance to each animated part, in rig order (legs fr, fl, br, bl, then the tail)."""
        out = [smin(cone(p, *leg)[0], ell(p, *foot), 0.04) for leg, foot in zip(self.LEG, self.FOOT)]
        out.append(self.tail(p)[0])
        return out

    def sdf(self, p):
        d = self.core(p)
        for k, part in zip(self.LIMB_BLEND, self.limbs(p)):
            d = smin(d, part, k)
        return d


class Tanuki(Beast):
    """The shape-shifting raccoon dog: round body on stubby legs, big tail curled up over its back,
    dark eye mask, pale snout and cheeks."""

    name = "tanuki"
    BODY = (A([0, 0.5, -0.02]), A([0.33, 0.3, 0.4]))
    CHEST = (A([0, 0.56, 0.2]), A([0.27, 0.27, 0.24]))
    HEAD = (A([0, 0.85, 0.42]), A([0.32, 0.29, 0.29]))
    SNOUT = (A([0, 0.77, 0.66]), A([0.1, 0.082, 0.12]))
    CHEEK = [(A([0.22 * s, 0.75, 0.49]), A([0.13, 0.1, 0.11])) for s in (1, -1)]
    EAR = [(A([0.18 * s, 1.08, 0.37]), A([0.1, 0.1, 0.055])) for s in (1, -1)]
    # (hip, ankle, hip radius, ankle radius), in rig order: front right, front left, back right, back left
    LEG = [((0.17, 0.4, 0.24), (0.17, 0.09, 0.26), 0.11, 0.1), ((-0.17, 0.4, 0.24), (-0.17, 0.09, 0.26), 0.11, 0.1),
           ((0.18, 0.4, -0.24), (0.18, 0.09, -0.24), 0.13, 0.11), ((-0.18, 0.4, -0.24), (-0.18, 0.09, -0.24), 0.13, 0.11)]
    FOOT = [(A([0.17, 0.05, 0.3]), A([0.1, 0.055, 0.12])), (A([-0.17, 0.05, 0.3]), A([0.1, 0.055, 0.12])),
            (A([0.18, 0.05, -0.19]), A([0.105, 0.055, 0.12])), (A([-0.18, 0.05, -0.19]), A([0.105, 0.055, 0.12]))]
    LIMB_BLEND = (0.07, 0.07, 0.08, 0.08, 0.06)
    # the tail curls up over the back (a long tail trailing behind would make the beast too long)
    TAIL_C = [(0, 0.6, -0.38), (0, 0.98, -0.6), (0, 1.24, -0.3), (0, 1.06, -0.06)]
    PIVOTS = {"leg_fr": (0.17, 0.42, 0.24), "leg_fl": (-0.17, 0.42, 0.24), "leg_br": (0.18, 0.42, -0.24),
              "leg_bl": (-0.18, 0.42, -0.24), "tail_root": (0.0, 0.6, -0.36), "neck": (0.0, 0.72, 0.26)}
    BOUNDS = ((-0.48, -0.02, -0.85), (0.48, 1.42, 0.9))
    EYE = {"yaw": 0.5, "pitch": -0.02, "size": (0.072, 0.084, 0.014)}
    NOSE_AT = SNOUT[0]
    NOSE_SIZE = (0.05, 0.035, 0.028)

    BROWN, CREAM, DARK, LEGC = hexc("#c27b3e"), hexc("#fbecd0"), hexc("#3b2618"), hexc("#5a3a24")
    MASK, BLUSH = hexc("#7a4a2a"), hexc("#f4a1a0")

    def tail_radius(self, t, _k=0):
        return 0.11 + 0.11 * np.sin(np.pi * np.clip(t * 1.05, 0, 1)) ** 0.7 - 0.03 * t

    def head_local(self, p):
        d = ell(p, *self.HEAD)
        d = smin(d, ell(p, *self.SNOUT), 0.05)
        for c in self.CHEEK:
            d = smin(d, ell(p, *c), 0.05)
        for e in self.EAR:
            d = smin(d, ell(p, *e), 0.04)
        return d

    def trunk(self, p):
        return smin(ell(p, *self.BODY), ell(p, *self.CHEST), 0.12)

    def core(self, p):
        return smin(self.trunk(p), self.head_sdf(p), 0.08)

    def paint(self, P, eyes):
        col = np.tile(self.BROWN, (len(P), 1))

        def mix(c, k):
            k = np.clip(k, 0, 1)[:, None]
            col[:] = col * (1 - k) + c * k

        x, y, z = P[:, 0], P[:, 1], P[:, 2]
        hr = self.hr
        mix(self.CREAM, (0.42 - y) * 12 * (np.abs(x) < 0.2) * (z > -0.3) * (z < 0.35))      # pale underside
        mix(self.CREAM, (0.2 - np.hypot(x * 1.1, (y - 0.5) * 0.9)) * 25 * (z > 0.3))        # chest bib
        mix(self.CREAM, (0.16 - np.linalg.norm(P - hr(self.SNOUT[0] + [0, -0.015, 0.0]), axis=1)) * 30)
        for c in self.CHEEK:
            mix(self.CREAM, (0.12 - np.linalg.norm(P - hr(c[0] + [0, -0.02, 0.03]), axis=1)) * 30)
        mix(self.LEGC, (0.3 - y) * 25)                                                     # dark legs
        for e in self.EAR:
            mix(self.DARK, (np.linalg.norm(P - hr(e[0]), axis=1) < 0.14) * (y - 1.06) * 40)
        head_x = hr(self.HEAD[0])[0]
        for (q, _n) in eyes:                                                               # soft mask, blush
            r = P - q
            d = np.sqrt((r[:, 0] * 0.75) ** 2 + ((r[:, 1] + 0.02) * 1.15) ** 2 + (r[:, 2] * 0.75) ** 2)
            mix(self.MASK, (0.135 - d) * 45)
            side = 1 if q[0] > head_x else -1
            bq = P - (q + self.hr_m @ np.array([0.03 * side, -0.085, 0.02]))
            mix(self.BLUSH, (0.05 - np.linalg.norm(bq * [1, 1.5, 1], axis=1)) * 45)
        dist, tt, _ = self.tail(P)
        mix(self.DARK, (tt - 0.8) * 25 * (dist < 0.03))                                    # tail tip
        return col


class NineTailedFox(Beast):
    """The kitsune, white like Inari's shrine foxes: a small white fox with a round head, big ears
    with vermilion insides, a short snout and round cheeks, a vermilion bib, and nine bushy tails
    fanned out behind it. Each tail is a full fox brush (narrow at the root, swelling thick,
    tapering to a gold foxfire tip that curls up). The tails spread in depth as well as up and
    back, so each one shows its own ink line; the fan rises over the back instead of trailing, and
    the tails ripple one after another (UV2)."""

    name = "nine_tailed_fox"
    HEAD_PIVOT = np.array([0.0, 0.84, 0.32])
    TAIL_SWAY = 0.1
    TAIL_LIFT = 0.13
    BODY = (A([0, 0.5, -0.05]), A([0.25, 0.24, 0.32]))
    CHEST = (A([0, 0.57, 0.15]), A([0.22, 0.24, 0.2]))
    HEAD = (A([0, 0.9, 0.38]), A([0.3, 0.27, 0.27]))
    # a short, cute snout (a round cone, base in the head)
    SNOUT_CONE = ((0, 0.83, 0.48), (0, 0.79, 0.66), 0.13, 0.05)
    SNOUT = (A([0, 0.79, 0.64]), A([0.05, 0.05, 0.05]))
    # soft round cheeks
    CHEEK = [(A([0.18 * s, 0.79, 0.46]), A([0.13, 0.1, 0.11])) for s in (1, -1)]
    # big triangular ears: a broad base to a fine tip, leaning out
    EAR = [((0.15 * s, 1.05, 0.33), (0.27 * s, 1.33, 0.3), 0.11, 0.022) for s in (1, -1)]
    LEG = [((0.13, 0.42, 0.18), (0.13, 0.08, 0.21), 0.09, 0.068), ((-0.13, 0.42, 0.18), (-0.13, 0.08, 0.21), 0.09, 0.068),
           ((0.14, 0.42, -0.25), (0.14, 0.08, -0.25), 0.105, 0.07), ((-0.14, 0.42, -0.25), (-0.14, 0.08, -0.25), 0.105, 0.07)]
    FOOT = [(A([0.13, 0.048, 0.25]), A([0.075, 0.048, 0.09])), (A([-0.13, 0.048, 0.25]), A([0.075, 0.048, 0.09])),
            (A([0.14, 0.048, -0.21]), A([0.078, 0.048, 0.09])), (A([-0.14, 0.048, -0.21]), A([0.078, 0.048, 0.09]))]
    LIMB_BLEND = (0.07, 0.07, 0.08, 0.08, 0.09)
    TAIL_ROOT = A([0.0, 0.58, -0.3])
    TAIL_COUNT = 9
    # the fan, in radians from straight up toward the back: from up over the back to sloping back
    TAIL_FAN = (-0.6, 1.35)
    TAIL_LEN = 0.86
    # how far the fan spreads toward and away from the camera at the tips (each tail at its own
    # depth, so its ink line shows against the tails behind it)
    TAIL_DEPTH = 0.3
    PIVOTS = {"leg_fr": (0.13, 0.44, 0.18), "leg_fl": (-0.13, 0.44, 0.18), "leg_br": (0.14, 0.44, -0.25),
              "leg_bl": (-0.14, 0.44, -0.25), "tail_root": (0.0, 0.58, -0.3), "neck": (0.0, 0.74, 0.22)}
    BOUNDS = ((-0.6, -0.02, -1.1), (0.6, 1.62, 0.85))
    EYE = {"yaw": 0.44, "pitch": -0.06, "size": (0.086, 0.092, 0.015), "tilt": 0.1}
    NOSE_AT = A([0, 0.79, 0.62])
    NOSE_SIZE = (0.045, 0.032, 0.028)

    WHITE, CREAM, RED, GOLD = hexc("#fbf3e6"), hexc("#f3e2c6"), hexc("#e0442a"), hexc("#ffc552")
    PINK, PAW = hexc("#f4a1a0"), hexc("#eadccb")

    def tail_curves(self):
        out = []
        r = self.TAIL_ROOT
        n = self.TAIL_COUNT
        for k in range(n):
            f = k / (n - 1)
            a = self.TAIL_FAN[0] + (self.TAIL_FAN[1] - self.TAIL_FAN[0]) * f
            d = A([0, math.cos(a), -math.sin(a)])
            # the tip curls back toward straight up, so each tail sweeps out and lifts like a flame
            ac = a * 0.7 - 0.15
            dc = A([0, math.cos(ac), -math.sin(ac)])
            # depth: alternate tails stand nearer and farther (the outer ones most), so each tail's
            # outline shows against the tails behind it
            x = (1 if k % 2 else -1) * self.TAIL_DEPTH * (0.45 + 0.55 * abs(2 * f - 1))
            # the middle tails are the longest, like a spread fan
            L = self.TAIL_LEN * (0.78 + 0.22 * math.sin(math.pi * f))
            # all nine leave the rump together, rising up and back, then spread apart
            p1 = r + A([0, 0.22, -0.2]) * L / self.TAIL_LEN + A([x * 0.2, 0, 0])
            p2 = r + d * L * 0.78 + A([x * 0.85, 0, 0])
            p3 = r + d * L * 0.86 + dc * L * 0.2 + A([x, 0, 0])
            out.append([r, p1, p2, p3])
        return out

    def tail_radius(self, t, _k=0):
        # a fox brush: narrow where it leaves the body, swelling thick, then tapering to a point
        t = np.clip(t, 0, 1)
        return (0.03 + 0.11 * np.sin(np.pi * t ** 0.7) ** 0.55) * (1.0 - 0.55 * t ** 6)

    def head_local(self, p):
        d = ell(p, *self.HEAD)
        d = smin(d, cone(p, *self.SNOUT_CONE)[0], 0.07)
        for c in self.CHEEK:
            d = smin(d, ell(p, *c), 0.05)
        for e in self.EAR:
            d = smin(d, cone(p, *e)[0], 0.05)
        return d

    def trunk(self, p):
        return smin(ell(p, *self.BODY), ell(p, *self.CHEST), 0.12)

    def core(self, p):
        return smin(self.trunk(p), self.head_sdf(p), 0.1)

    def paint(self, P, eyes):
        col = np.tile(self.WHITE, (len(P), 1))

        def mix(c, k):
            k = np.clip(k, 0, 1)[:, None]
            col[:] = col * (1 - k) + c * k

        x, y, z = P[:, 0], P[:, 1], P[:, 2]
        hr = self.hr
        mix(self.CREAM, (0.4 - y) * 12 * (np.abs(x) < 0.17) * (z > -0.3) * (z < 0.3))       # warm belly
        mix(self.PAW, (0.15 - y) * 18)                                                     # soft paws
        # a vermilion bib, like the ones tied on Inari's shrine foxes
        # (a collar under the chin with a point hanging down the chest, crisp edged)
        bib = (np.clip((0.7 - y) * 40, 0, 1) * np.clip((y - (0.34 + 0.85 * np.abs(x))) * 40, 0, 1)
               * np.clip((z - 0.02 - (0.7 - y) * 0.45) * 25, 0, 1) * np.clip((0.46 - z) * 25, 0, 1))
        mix(self.RED, bib)
        for (base, tip, _rb, _rt) in self.EAR:                                             # vermilion inner ears
            b0, t = hr(base), hr(tip)
            ax = t - b0
            h = np.clip(((P - b0) @ ax) / (ax @ ax), 0, 1)
            near = np.linalg.norm(P - (b0 + h[:, None] * ax), axis=1)
            front = (P - b0) @ (self.hr_m @ A([0, 0, 1])) > 0.0
            mix(self.RED, (0.085 - near) * 40 * front * (h > 0.12))
        head_x = hr(self.HEAD[0])[0]
        for (q0, _n) in eyes:                                                              # blush
            side = 1 if q0[0] > head_x else -1
            bq = P - (q0 + self.hr_m @ A([0.03 * side, -0.095, 0.03]))
            mix(self.PINK, (0.05 - np.linalg.norm(bq * [1, 1.5, 1], axis=1)) * 45)
        dist, tt, tk = self.tail(P)
        on_tail = dist < 0.03
        mix(self.CREAM, on_tail * (tk % 2) * 0.5)                                          # alternate tails a shade warmer
        mix(self.GOLD, (tt - 0.7) * 5 * on_tail)                                           # gold foxfire tips
        return col


SPECIES = {"tanuki": Tanuki, "nine_tailed_fox": NineTailedFox}


# ---------------------------------------------------------------------------------- meshing

_CUBE = [(0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0), (0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]
_TETS = [(0, 1, 2, 6), (0, 2, 3, 6), (0, 3, 7, 6), (0, 7, 4, 6), (0, 4, 5, 6), (0, 5, 1, 6)]
GRID_H = 0.018


def grad(fn, p, e=1e-4):
    g = np.zeros_like(p)
    for k in range(3):
        o = np.zeros(3)
        o[k] = e
        g[:, k] = (fn(p + o) - fn(p - o)) / (2 * e)
    return g


def project(fn, p, steps=3):
    """Newton steps onto the zero surface."""
    for _ in range(steps):
        g = grad(fn, p)
        p = p - (fn(p) / np.maximum((g * g).sum(1), 1e-12))[:, None] * g
    return p


def march(fn, lo, hi, h):
    """Marching tetrahedra over the field: a closed, welded mesh on the exact surface, relaxed for
    even triangles, with normals from the gradient and every triangle wound outward."""
    nx, ny, nz = (int(math.ceil((hi[k] - lo[k]) / h)) + 1 for k in range(3))
    xs = [lo[k] + h * np.arange(n) for k, n in enumerate((nx, ny, nz))]
    pts = np.stack([a.ravel() for a in np.meshgrid(*xs, indexing="ij")], 1)
    val = fn(pts).reshape(nx, ny, nz)
    corner = np.stack([val[i:nx - 1 + i, j:ny - 1 + j, k:nz - 1 + k] for (i, j, k) in _CUBE], -1)
    cells = np.argwhere((corner.min(-1) < 0) & (corner.max(-1) > 0))
    verts, keys, tris = [], {}, []

    def edge(a, b):
        key = (a, b) if a < b else (b, a)
        if key not in keys:
            va, vb = val.flat[a], val.flat[b]
            keys[key] = len(verts)
            verts.append(pts[a] + (pts[b] - pts[a]) * (va / (va - vb)))
        return keys[key]

    for (i, j, k) in cells:
        ids = [(i + o[0]) * ny * nz + (j + o[1]) * nz + (k + o[2]) for o in _CUBE]
        for tet in _TETS:
            v = [ids[c] for c in tet]
            ins = [val.flat[x] < 0 for x in v]
            n = sum(ins)
            if n in (0, 4):
                continue
            if n in (1, 3):
                lone = ins.index(n == 1)
                tris.append([edge(v[lone], v[x]) for x in range(4) if x != lone])
            else:
                a, b = [v[x] for x in range(4) if ins[x]]
                c, d = [v[x] for x in range(4) if not ins[x]]
                tris += [[edge(a, c), edge(a, d), edge(b, d)], [edge(a, c), edge(b, d), edge(b, c)]]
    p = project(fn, np.array(verts))
    tris = np.array([t for t in tris if len(set(t)) == 3])
    e = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    e = np.concatenate([e, e[:, ::-1]])
    deg = np.bincount(e[:, 0], minlength=len(p)).astype(float)
    for _ in range(8):
        acc = np.zeros_like(p)
        np.add.at(acc, e[:, 0], p[e[:, 1]])
        d = acc / np.maximum(deg, 1)[:, None] - p
        g = grad(fn, p)
        n = g / np.linalg.norm(g, axis=1)[:, None]
        p = project(fn, p + 0.6 * (d - (d * n).sum(1)[:, None] * n))
    g = grad(fn, p)
    nrm = g / np.linalg.norm(g, axis=1)[:, None]
    tv = p[tris]
    fnrm = np.cross(tv[:, 1] - tv[:, 0], tv[:, 2] - tv[:, 0])
    flip = (fnrm * nrm[tris].mean(1)).sum(1) < 0
    tris[flip] = tris[flip][:, ::-1]
    return p, nrm, tris


def surf(fn, origin, d):
    """The surface point along a ray from outside toward the body, and its normal."""
    d = np.asarray(d, float) / np.linalg.norm(d)
    o = np.asarray(origin, float)
    lo, hi = 0.0, 1.5
    for _ in range(50):
        m = (lo + hi) / 2
        if fn(np.array([o + d * m]))[0] > 0:
            lo = m
        else:
            hi = m
    q = o + d * (lo + hi) / 2
    g = grad(fn, np.array([q]))[0]
    return q, g / np.linalg.norm(g)


def rig_channels(beast, P):
    """UV and UV2 per vertex: part id / 8 and its weight, and which tail of a fan (see the module
    docstring)."""
    dc = beast.core(P)
    ld = np.stack(beast.limbs(P), 1)
    which = ld.argmin(1)
    w = np.clip((dc - ld.min(1)) / 0.1 + 0.5, 0, 1)
    wh = np.clip((beast.trunk(P) - beast.head_sdf(P)) / 0.16 + 0.5, 0, 1)
    head = (w < 0.5) & (wh > 0.0)
    ids = np.where(head, 6, which + 1)
    ws = np.where(head, wh, w)
    # the tail bends along its length: its root stays in the body and the swing grows toward the
    # tip, so no gap opens at the base
    _, tt, tk = beast.tail(P)
    ws = np.where(ids == 5, ws * np.clip((tt - 0.05) / 0.45, 0, 1) ** 1.5, ws)
    n = len(beast.tails)
    wave = np.where(ids == 5, tk / max(n - 1, 1), 0.0)
    return np.stack([ids / 8.0, ws], 1), np.stack([wave, np.zeros(len(P))], 1)


# ---------------------------------------------------------------------------------- blender

def to_b(v):
    return (v[0], -v[2], v[1])


def make_mesh(name, pos, tris, cols, alpha, uv, nrm=None, parent=None, uv2=None):
    import bpy

    me = bpy.data.meshes.new(name)
    me.from_pydata([to_b(v * SCALE) for v in pos], [], [tuple(t) for t in tris])
    me.update()
    for poly in me.polygons:
        poly.use_smooth = True
    ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    ca.data.foreach_set("color", np.hstack([cols, np.full((len(pos), 1), alpha)]).astype(np.float32).ravel())
    me.color_attributes.active_color = ca
    lay = me.uv_layers.new(name="UVMap")
    li = np.empty(len(me.loops), dtype=np.int64)
    me.loops.foreach_get("vertex_index", li)
    uvb = np.asarray(uv, float).copy()
    uvb[:, 1] = 1.0 - uvb[:, 1]  # glTF stores 1 - v
    lay.data.foreach_set("uv", uvb[li].astype(np.float32).ravel())
    # always a second layer (zero on shells), so every part of the joined mesh carries UV2
    uv2b = np.zeros((len(pos), 2)) if uv2 is None else np.asarray(uv2, float).copy()
    uv2b[:, 1] = 1.0 - uv2b[:, 1]
    lay2 = me.uv_layers.new(name="UV2")
    lay2.data.foreach_set("uv", uv2b[li].astype(np.float32).ravel())
    if nrm is not None:
        me.normals_split_custom_set_from_vertices([to_b(n) for n in nrm])
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = parent
    return ob


def shell(name, c, n, s, col, parent, alpha=0.5, tilt=0.0):
    """A small ellipsoid shell seated on the surface (eyes, catchlights, nose); rides with the head.
    tilt turns it about its normal (an almond eye slanting up toward the ear)."""
    n = np.asarray(n, float) / np.linalg.norm(n)
    u = np.cross((0, 1, 0), n)
    u /= np.linalg.norm(u)
    v = np.cross(n, u)
    u, v = math.cos(tilt) * u + math.sin(tilt) * v, -math.sin(tilt) * u + math.cos(tilt) * v
    verts, seg, ring = [], 24, 12
    for i in range(ring + 1):
        th = math.pi * i / ring
        for j in range(seg):
            ph = 2 * math.pi * j / seg
            verts.append(np.asarray(c) + math.sin(th) * math.cos(ph) * s[0] * u
                         + math.sin(th) * math.sin(ph) * s[1] * v + math.cos(th) * s[2] * n)
    tri = []
    for i in range(ring):
        for j in range(seg):
            a, b = i * seg + j, i * seg + (j + 1) % seg
            tri += [(a, a + seg, b + seg), (a, b + seg, b)]
    vv = np.array(verts)
    tv = vv[np.array(tri)]
    fnrm = np.cross(tv[:, 1] - tv[:, 0], tv[:, 2] - tv[:, 0])
    cen = tv.mean(1) - np.asarray(c)
    tri = [t if (fnrm[k] @ cen[k]) > 0 else t[::-1] for k, t in enumerate(tri)]
    return make_mesh(name, vv, tri, np.tile(col, (len(vv), 1)), alpha,
                     np.tile([6 / 8.0, 1.0], (len(vv), 1)), parent=parent)


def build(species):
    import bpy

    beast = SPECIES[species]()
    fn = beast.sdf
    P, N, T = march(fn, *beast.BOUNDS, GRID_H)
    eyes = []
    for sgn in (1, -1):
        yaw, pitch = beast.EYE["yaw"] * sgn, beast.EYE["pitch"]
        dv = beast.hr_m @ np.array([math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)])
        eyes.append(surf(fn, beast.hr(beast.HEAD[0]) + dv, -dv))

    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = bpy.data.objects.new("BeastBase", None)
    bpy.context.scene.collection.objects.link(root)
    for key, p in beast.PIVOTS.items():
        root[key] = [float(x) * SCALE for x in p]
    root["species"] = species
    root["tail_sway"] = float(beast.TAIL_SWAY)
    root["tail_lift"] = float(beast.TAIL_LIFT)
    uv, uv2 = rig_channels(beast, P)
    body = make_mesh("Body", P, T, beast.paint(P, eyes), 1.0, uv, N, root, uv2)

    ink = hexc("#221a38")
    parts = [body]
    for side, (q, n) in zip((1, -1), eyes):  # big glossy ink eyes with two catchlights, like the guests'
        u = np.cross((0, 1, 0), n)
        u /= np.linalg.norm(u)
        v = np.cross(n, u)
        tilt = beast.EYE.get("tilt", 0.0) * side
        parts.append(shell("Eye", q + n * 0.004, n, beast.EYE["size"], ink, root, tilt=tilt))
        parts.append(shell("Glint", q + n * 0.016 + v * 0.03 + u * 0.02, n, (0.023, 0.026, 0.005), np.ones(3), root))
        parts.append(shell("Glint2", q + n * 0.016 - v * 0.032 - u * 0.015, n, (0.011, 0.011, 0.004), np.ones(3), root))
    nq, nn = surf(fn, beast.hr(beast.NOSE_AT + np.array([0, 0.03, 0.5])), beast.hr_m @ np.array([0, -0.03, -1.0]))
    parts.append(shell("Nose", nq + nn * 0.01, nn, beast.NOSE_SIZE, ink, root))

    # one mesh: the face shells join the body (they ride with the head through UV)
    for o in bpy.context.scene.objects:
        o.select_set(o in parts)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    body.name = "Body"

    path = out_path("assets/models/beast_%s.glb" % species)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_normals=True,
                              export_texcoords=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_materials="NONE", export_extras=True, export_cameras=False,
                              export_lights=False, export_animations=False)
    print("[beast] %s: %d verts, %s (%d bytes)" % (species, len(P), path, os.path.getsize(path)))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = [a.split("=", 1)[1] for a in argv if a.startswith("--only=")]
    global GRID_H
    for a in argv:
        if a.startswith("--grid="):  # a coarser mesh for quick drafts
            GRID_H = float(a.split("=", 1)[1])
    for species in only or SPECIES:
        build(species)


if __name__ == "__main__":
    main()

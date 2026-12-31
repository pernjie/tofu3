"""Midnight parade beasts -> assets/models/beast_<species>.glb

A beast is a glowing paper-lantern animal (docs/art-direction.md, "Midnight parade beasts"),
not a guest or a spirit, so it has its own body, built here, and its own shaders
(assets/shaders/beast_paper.gdshader, beast_walk.gdshaderinc), outlined in the guests' ink
(edo_outline.gdshader in its beast mode).

The whole animal is ONE smooth surface: a signed distance field of ellipsoids, round-cone legs and
tail tubes along curves, joined with smooth-min fillets, meshed by marching tetrahedra (as
build_critter.py does) with its vertices pulled onto the exact surface. Head, legs and tail grow out
of the body, so no join can look stuck on from any angle. Features that need crisp edges (eyes,
catchlights, nose) are laid on the surface. The eyes are the guests': tall ink ovals with one
catchlight (the Eyes mesh), and happy arcs (HappyEyes) that BeastRig shows instead when the beast is
pleased; they blink in the shader.

Channels (read by the beast shaders):
  COLOR.rgb  the paper paint (markings are painted, not modelled)
  COLOR.a    1 = draws the ink outline, 0.5 = no outline (eyes, catchlights)
  UV.x       which part moves the vertex, * 8: 1 front right, 2 front left, 3 back right,
             4 back left leg, 5 tail, 6 head, 7 a mane, 8 a trunk (0 the body)
  UV.y       how much it moves with that part (0..1, blended across the join so the fillet bends
             smoothly; along a tail it grows from the root, so the tail bends and its base stays
             in the body)
  UV2.x      on a tail: which tail of a fan (0..1 across it), so the tails ripple one after another
             instead of swinging as one (0 for a beast with a single tail). On the face: 1 = open
             eye or its catchlight, 2 = happy eye arc, 3 = nose (all drawn in flat ink, unlit)
  UV2.y      on an eye: its height above the eye's centre (glb units), so it can close to a line.
             On a mane or a trunk, see the species (Qilin, Baku).

Model units: Y up, +Z forward (the beast faces +Z), feet on y = 0; glb = model units * SCALE.
The head looks straight ahead; the shader turns it toward +X (the camera side as it walks side-on)
when it glances at the camera, and StreetGuest mirrors the beast when it walks the other way. The
rig pivots go out as glTF extras on BeastBase:
  leg_fr, leg_fl, leg_br, leg_bl, tail_root, neck, and trunk_root on a beast with a trunk
  (glb units, Godot axes)
and how its tail moves: tail_sway (side to side), tail_lift (up and down) and tail_flutter (each
tail of a fan in the fan on its own), in radians.

Run: blender --background --factory-startup --python tools/blender/build_beast.py [-- --only=tanuki]
"""

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import out_path  # noqa: E402

# glb = model units * SCALE (a beast stands about a guest's height, a little longer than one); a
# species can be built bigger or smaller than that with its SIZE, and build() sets SCALE to match
BASE_SCALE = 0.95
SCALE = BASE_SCALE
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


def cone(p, a, b, ra, rb, flat=1.0):
    """Round cone from a (radius ra) to b (radius rb): distance, and the 0..1 spot along it. flat > 1
    squashes it across x (a flat brush seen side-on)."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    ab = b - a
    h = np.clip(((p - a) @ ab) / (ab @ ab), 0.0, 1.0)
    o = p - (a + h[:, None] * ab)
    if flat != 1.0:
        o = o * np.array([flat, 1.0, 1.0])
    return np.linalg.norm(o, axis=1) - (ra + (rb - ra) * h), h


def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def bez(pts, t):
    n = len(pts) - 1
    return sum(math.comb(n, i) * t ** i * (1 - t) ** (n - i) * np.asarray(q, float) for i, q in enumerate(pts))


class Beast:
    """One species: its shapes (model units), markings and rig. Subclass per species."""

    name = ""
    TAIL_N = 40
    # how much thinner a tail is across (x) than in its own plane (1: round)
    TAIL_FLAT = 1.0
    # how far the tail swings side to side and lifts with the stride (radians)
    TAIL_SWAY = 0.34
    TAIL_LIFT = 0.1

    def __init__(self):
        tt = np.linspace(0, 1, self.TAIL_N + 1)
        self.tail_t = tt
        self.tails = [(np.array([bez(c, t) for t in tt]), self.tail_radius(tt, k))
                      for k, c in enumerate(self.tail_curves())]

    def tail_curves(self):
        """Control points of each tail (one list per tail; most beasts have one)."""
        return [self.TAIL_C]

    def tail(self, p):
        """Distance to the nearest tail, the 0..1 spot along it, and which tail it is."""
        best = np.full(len(p), 1e9)
        bt = np.zeros(len(p))
        bk = np.zeros(len(p), dtype=int)
        for k, (tp, tr) in enumerate(self.tails):
            for i in range(self.TAIL_N):
                d, h = cone(p, tp[i], tp[i + 1], tr[i], tr[i + 1], self.TAIL_FLAT)
                m = d < best
                best = np.where(m, d, best)
                bt = np.where(m, self.tail_t[i] + (self.tail_t[i + 1] - self.tail_t[i]) * h, bt)
                bk = np.where(m, k, bk)
        return best, bt, bk

    def head_sdf(self, p):
        return self.head_local(p)

    SIZE = 1.0                            # built this much bigger than the shared SCALE

    # leave the ink out of the hollows (for a beast with deep creases or puffs), and how tight a curve
    # still counts as one (a Laplacian below -HOLLOW_LAP gets no ink)
    INK_HOLLOWS = False
    HOLLOW_LAP = 7.0
    HOLLOW_SPAN = 0.012                   # how wide a hollow is measured (glb model units)

    def ink_weight(self, P):
        """The ink line's weight on the body (vertex alpha). The ink is a hull pushed out along the
        normals, and in a hollow (the Hanzaki's lip and folds, the Akashita's puffs) the two sides'
        hulls cross into view as stray dark strokes, so a beast with INK_HOLLOWS carries none where
        the field curves inward (a negative Laplacian)."""
        if not self.INK_HOLLOWS:
            return 1.0
        e = self.HOLLOW_SPAN
        f0 = self.sdf(P)
        lap = sum(self.sdf(P + A(d) * e) + self.sdf(P - A(d) * e) - 2 * f0
                  for d in ((1, 0, 0), (0, 1, 0), (0, 0, 1))) / (e * e)
        return np.clip((lap + self.HOLLOW_LAP) / 5.0, 0.0, 1.0)

    def eye_points(self, fn):
        """Where each eye sits on the surface (and its normal): EYE's yaw and pitch from the head's centre."""
        out = []
        for sgn in (1, -1):
            yaw, pitch = self.EYE["yaw"] * sgn, self.EYE["pitch"]
            dv = np.array([math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)])
            out.append(surf(fn, A(self.HEAD[0]) + dv, -dv))
        return out

    def trunk_rig(self, p):
        """The body as the head's weight sees it (a species can leave out parts with their own)."""
        return self.trunk(p)

    def rig_extra(self, P, ids, ws, uv2):
        """Extra parts a species rigs itself (see Qilin)."""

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
    EYE = {"yaw": 0.38, "pitch": -0.02, "size": (0.054, 0.074)}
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
        mix(self.CREAM, (0.42 - y) * 12 * (np.abs(x) < 0.2) * (z > -0.3) * (z < 0.35))      # pale underside
        mix(self.CREAM, (0.2 - np.hypot(x * 1.1, (y - 0.5) * 0.9)) * 25 * (z > 0.3))        # chest bib
        mix(self.CREAM, (0.16 - np.linalg.norm(P - A(self.SNOUT[0] + [0, -0.015, 0.0]), axis=1)) * 30)
        for c in self.CHEEK:
            mix(self.CREAM, (0.12 - np.linalg.norm(P - A(c[0] + [0, -0.02, 0.03]), axis=1)) * 30)
        mix(self.LEGC, (0.3 - y) * 25)                                                     # dark legs
        for e in self.EAR:
            mix(self.DARK, (np.linalg.norm(P - A(e[0]), axis=1) < 0.14) * (y - 1.06) * 40)
        head_x = A(self.HEAD[0])[0]
        for (q, _n) in eyes:                                                               # soft mask, blush
            r = P - q
            d = np.sqrt((r[:, 0] * 0.75) ** 2 + ((r[:, 1] + 0.02) * 1.15) ** 2 + (r[:, 2] * 0.75) ** 2)
            mix(self.MASK, (0.135 - d) * 45)
            side = 1 if q[0] > head_x else -1
            bq = P - (q + np.array([0.03 * side, -0.085, 0.02]))
            mix(self.BLUSH, (0.05 - np.linalg.norm(bq * [1, 1.5, 1], axis=1)) * 45)
        dist, tt, _ = self.tail(P)
        mix(self.DARK, (tt - 0.8) * 25 * (dist < 0.03))                                    # tail tip
        return col


class NineTailedFox(Beast):
    """The kitsune, white like Inari's shrine foxes: a small white fox with a round head, big ears
    with vermilion insides, a short snout and round cheeks, a vermilion bib, and nine bushy tails
    fanned out behind it. Each tail is a teardrop-shaped fox brush, as in the old drawings: a narrow
    stem, a full round body, and a gold foxfire point that curls up. The nine stand in three layers,
    near, middle and far, so no two neighbours touch: each shows whole with its own ink line, and
    each sways in the fan on its own (UV2 says which tail it is) without ever meeting another."""

    name = "nine_tailed_fox"
    TAIL_SWAY = 0.08
    TAIL_LIFT = 0.05
    # each tail's own sway within the fan (radians)
    TAIL_FLUTTER = 0.06
    TAIL_FLAT = 2.2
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
    # the fan, in radians from straight up toward the back: from over the back to straight back
    TAIL_FAN = (-0.55, 1.55)
    TAIL_LEN = 0.9
    # the three layers' depth (x): neighbours always stand in different layers
    TAIL_LAYERS = (-0.3, -0.1, 0.1, 0.3)
    PIVOTS = {"leg_fr": (0.13, 0.44, 0.18), "leg_fl": (-0.13, 0.44, 0.18), "leg_br": (0.14, 0.44, -0.25),
              "leg_bl": (-0.14, 0.44, -0.25), "tail_root": (0.0, 0.58, -0.3), "neck": (0.0, 0.74, 0.22)}
    BOUNDS = ((-0.6, -0.02, -1.25), (0.6, 1.75, 0.85))
    EYE = {"yaw": 0.36, "pitch": -0.02, "size": (0.052, 0.07)}
    NOSE_AT = A([0, 0.79, 0.62])
    NOSE_SIZE = (0.045, 0.032, 0.028)

    WHITE, CREAM, RED, GOLD = hexc("#fbf3e6"), hexc("#f3e2c6"), hexc("#e0442a"), hexc("#ffc552")
    PINK, PAW = hexc("#f4a1a0"), hexc("#eadccb")

    def tail_layer(self, k):
        return k % 4

    def tail_curves(self):
        out = []
        r = self.TAIL_ROOT
        n = self.TAIL_COUNT
        for k in range(n):
            f = k / (n - 1)
            a = self.TAIL_FAN[0] + (self.TAIL_FAN[1] - self.TAIL_FAN[0]) * f
            d = A([0, math.cos(a), -math.sin(a)])
            # the point curls back toward straight up, like a flame
            ac = a * 0.6 - 0.25
            dc = A([0, math.cos(ac), -math.sin(ac)])
            x = A([self.TAIL_LAYERS[self.tail_layer(k)], 0, 0])
            # the middle tails are the longest, like a spread fan
            L = self.TAIL_LEN * (0.8 + 0.2 * math.sin(math.pi * f))
            out.append([r, r + d * L * 0.3 + x * 0.75, r + d * L * 0.75 + x, r + d * L * 0.85 + dc * L * 0.2 + x])
        return out

    def tail_radius(self, t, _k=0):
        # a teardrop brush: a narrow stem, full and round past the middle, then tapering to a point
        t = np.clip(t, 0, 1)
        return 0.018 + 0.165 * np.sin(np.pi * t ** 1.5) ** 0.85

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
        mix(self.CREAM, (0.4 - y) * 12 * (np.abs(x) < 0.17) * (z > -0.3) * (z < 0.3))       # warm belly
        mix(self.PAW, (0.15 - y) * 18)                                                     # soft paws
        # a vermilion bib, like the ones tied on Inari's shrine foxes
        # (a collar under the chin with a point hanging down the chest, crisp edged)
        bib = (np.clip((0.7 - y) * 40, 0, 1) * np.clip((y - (0.34 + 0.85 * np.abs(x))) * 40, 0, 1)
               * np.clip((z - 0.02 - (0.7 - y) * 0.45) * 25, 0, 1) * np.clip((0.46 - z) * 25, 0, 1))
        mix(self.RED, bib)
        for (base, tip, _rb, _rt) in self.EAR:                                             # vermilion inner ears
            b0, t = A(base), A(tip)
            ax = t - b0
            h = np.clip(((P - b0) @ ax) / (ax @ ax), 0, 1)
            near = np.linalg.norm(P - (b0 + h[:, None] * ax), axis=1)
            front = (P - b0) @ (A([0, 0, 1])) > 0.0
            mix(self.RED, (0.085 - near) * 40 * front * (h > 0.12))
        head_x = A(self.HEAD[0])[0]
        for (q0, _n) in eyes:                                                              # blush
            side = 1 if q0[0] > head_x else -1
            bq = P - (q0 + A([0.03 * side, -0.095, 0.03]))
            mix(self.PINK, (0.05 - np.linalg.norm(bq * [1, 1.5, 1], axis=1)) * 45)
        dist, tt, tk = self.tail(P)
        on_tail = dist < 0.03
        layer = np.array([self.tail_layer(k) for k in range(self.TAIL_COUNT)])[tk]
        mix(self.CREAM, on_tail * (3 - layer) * 0.2)                                       # farther tails a shade warmer
        mix(self.GOLD, (tt - 0.7) * 5 * on_tail)                                           # gold foxfire tips
        return col


class Qilin(Beast):
    """The qilin (kirin in Japan): a gentle crimson dragon-deer of good fortune, on slender legs
    with gold hooves, with a short dragon snout, small branching gold antlers, flame-like gold mane
    locks swept back from its neck and a gold curly tuft at the end of its tail."""

    name = "qilin"
    TAIL_SWAY = 0.22
    TAIL_LIFT = 0.12
    BODY = (A([0, 0.56, -0.04]), A([0.22, 0.22, 0.33]))
    CHEST = (A([0, 0.62, 0.16]), A([0.2, 0.23, 0.2]))
    NECK = ((0, 0.66, 0.2), (0, 0.9, 0.3), 0.14, 0.11)
    HEAD = (A([0, 1.0, 0.36]), A([0.25, 0.23, 0.24]))
    # a short, broad dragon snout with a rounded nose
    SNOUT_CONE = ((0, 0.96, 0.46), (0, 0.91, 0.62), 0.12, 0.078)
    SNOUT = (A([0, 0.91, 0.62]), A([0.085, 0.07, 0.06]))
    CHEEK = [(A([0.16 * s, 0.93, 0.44]), A([0.1, 0.085, 0.09])) for s in (1, -1)]
    # small leaf ears out to the side and a little back (pointing straight at the camera, an ear
    # showed as a dark spot), and branching antlers (main beam and one tine each side)
    EAR = [((0.17 * s, 1.09, 0.29), (0.28 * s, 1.17, 0.2), 0.05, 0.018) for s in (1, -1)]
    ANTLER = [((0.09 * s, 1.17, 0.31), (0.16 * s, 1.42, 0.22), 0.04, 0.024) for s in (1, -1)] \
        + [((0.125 * s, 1.3, 0.27), (0.22 * s, 1.37, 0.35), 0.027, 0.02) for s in (1, -1)]
    # the mane: one crest of gold flame tongues down the middle of the neck, from behind the
    # antlers to the withers (the guide line is laid onto the neck when built)
    CREST_GUIDE = [(0, 1.3, 0.24), (0, 1.12, 0.06), (0, 1.0, -0.02), (0, 0.9, -0.1)]
    FLAMES = 5
    # fills the hollow where the crest bridges from the back of the head to the neck
    MANE_FILL = (A([0, 0.92, 0.07]), A([0.055, 0.11, 0.1]))
    LEG = [((0.12, 0.46, 0.2), (0.12, 0.11, 0.22), 0.075, 0.048), ((-0.12, 0.46, 0.2), (-0.12, 0.11, 0.22), 0.075, 0.048),
           ((0.13, 0.46, -0.25), (0.13, 0.11, -0.25), 0.095, 0.05), ((-0.13, 0.46, -0.25), (-0.13, 0.11, -0.25), 0.095, 0.05)]
    # neat rounded hooves
    FOOT = [(A([0.12, 0.055, 0.23]), A([0.058, 0.055, 0.065])), (A([-0.12, 0.055, 0.23]), A([0.058, 0.055, 0.065])),
            (A([0.13, 0.055, -0.24]), A([0.06, 0.055, 0.065])), (A([-0.13, 0.055, -0.24]), A([0.06, 0.055, 0.065]))]
    LIMB_BLEND = (0.06, 0.06, 0.07, 0.07, 0.05)
    # a slim tail sweeping up behind, ending in a curly tuft
    TAIL_C = [(0, 0.62, -0.33), (0, 0.78, -0.56), (0, 0.98, -0.56), (0, 1.06, -0.42)]
    PIVOTS = {"leg_fr": (0.12, 0.48, 0.2), "leg_fl": (-0.12, 0.48, 0.2), "leg_br": (0.13, 0.48, -0.25),
              "leg_bl": (-0.13, 0.48, -0.25), "tail_root": (0.0, 0.62, -0.32), "neck": (0.0, 0.8, 0.22)}
    BOUNDS = ((-0.45, -0.02, -0.8), (0.45, 1.55, 0.85))
    EYE = {"yaw": 0.4, "pitch": 0.0, "size": (0.044, 0.06)}
    NOSE_AT = A([0, 0.92, 0.62])
    NOSE_SIZE = (0.03, 0.02, 0.02)

    CRIMSON, DEEP, GOLD, CREAM = hexc("#cc2a3a"), hexc("#a81e30"), hexc("#ffc24a"), hexc("#ffe2b0")
    PINK = hexc("#ff9a9a")

    FLAME_N = 16

    def __init__(self):
        super().__init__()
        # the crest's base line, laid just under the neck's surface
        g = np.array([bez(self.CREST_GUIDE, t) for t in np.linspace(0, 1, 25)])
        on = project(self.base, g, 8)
        nrm = grad(self.base, on)
        nrm /= np.linalg.norm(nrm, axis=1)[:, None]
        self.crest = on - nrm * 0.035
        self.crest_r = 0.05 + 0.015 * np.sin(np.pi * np.linspace(0, 1, 25))

        # the flame tongues: short and separate, rising from the crest with a lean back and a tip
        # that licks up. Neighbours stand a little to either side of the middle, so each can move on
        # its own without meeting the next (the walk shader stretches and licks each one).
        self.flames = []
        tt = np.linspace(0, 1, self.FLAME_N + 1)
        for k in range(self.FLAMES):
            f = (k + 0.5) / self.FLAMES
            i = f * 24
            r = self.crest[int(i)] + (self.crest[min(int(i) + 1, 24)] - self.crest[int(i)]) * (i - int(i))
            r = r + A([0.03 * (1 if k % 2 else -1), 0, 0])
            n = nrm[int(round(i))]
            # small behind the head, fullest down the neck
            L = 0.15 + 0.06 * math.sin(math.pi * min(f * 1.25, 1.0))
            back, up = A([0, 0, -1]), A([0, 1, 0])
            pts = [r, r + n * L * 0.45 + up * L * 0.15, r + n * L * 0.6 + up * L * 0.45 + back * L * 0.3,
                   r + n * L * 0.5 + up * L * 0.8 + back * L * 0.35]
            c = np.array([bez(pts, t) for t in tt])
            # a flame tongue: full low down, narrowing to a soft point (never thinner than the mesh
            # can hold, so the tips stay whole)
            rad = 0.018 + 0.055 * (1 - tt) ** 0.9 * (0.55 + 0.45 * np.sin(np.pi * np.clip(tt * 1.8, 0, 1)))
            self.flames.append((c, rad))

    def base(self, p):
        """The body and head without the mane."""
        d = smin(ell(p, *self.BODY), ell(p, *self.CHEST), 0.12)
        d = smin(d, cone(p, *self.NECK)[0], 0.1)
        return smin(d, self.head_local(p), 0.08)

    def flame(self, p):
        """Distance to the nearest flame tongue, the 0..1 spot along it, and which tongue it is."""
        best = np.full(len(p), 1e9)
        bt = np.zeros(len(p))
        bk = np.zeros(len(p), dtype=int)
        for k, (c, rad) in enumerate(self.flames):
            for i in range(self.FLAME_N):
                d, h = cone(p, c[i], c[i + 1], rad[i], rad[i + 1], 1.25)
                m = d < best
                best = np.where(m, d, best)
                bt = np.where(m, (i + h) / self.FLAME_N, bt)
                bk = np.where(m, k, bk)
        return best, bt, bk

    def crest_at(self, p):
        """Distance to the crest's base ridge, and the 0..1 spot along it."""
        best = np.full(len(p), 1e9)
        bs = np.zeros(len(p))
        for i in range(24):
            d, h = cone(p, self.crest[i], self.crest[i + 1], self.crest_r[i], self.crest_r[i + 1], 1.3)
            m = d < best
            best = np.where(m, d, best)
            bs = np.where(m, (i + h) / 24, bs)
        return best, bs

    def mane(self, p):
        # the flames melt into each other and into the crest, round a body that fills the hollow
        # under their curls, so no pit or window opens between them
        d = smin(self.crest_at(p)[0], ell(p, *self.MANE_FILL), 0.05)
        for c, rad in self.flames:
            f = np.full(len(p), 1e9)
            for i in range(self.FLAME_N):
                f = np.minimum(f, cone(p, c[i], c[i + 1], rad[i], rad[i + 1], 1.25)[0])
            d = smin(d, f, 0.03)
        return d

    def trunk_rig(self, p):
        # the neck as the head's weight sees it: without the mane, so the mane follows the neck
        d = smin(ell(p, *self.BODY), ell(p, *self.CHEST), 0.12)
        return smin(d, cone(p, *self.NECK)[0], 0.1)

    def rig_extra(self, P, ids, ws, uv2):
        """The mane is its own part (7): UV2.y is the spot along a flame tongue (0 at the crest, 1 at
        its tip), UV2.x which tongue it is (0..1, so each moves at its own pace), and UV.y how far it
        turns with the head: as much as the neck under it does, so the crest stays one piece."""
        dm = self.mane(P)
        others = np.minimum(np.minimum(self.trunk_rig(P), self.head_local(P)), np.min(np.stack(self.limbs(P)), 0))
        on = dm < others
        _, s = self.crest_at(P)
        df, t, k = self.flame(P)
        i = np.clip(s * 24, 0, 24)
        lo = np.floor(i).astype(int)
        hi = np.minimum(lo + 1, 24)
        B = self.crest[lo] + (self.crest[hi] - self.crest[lo]) * (i - lo)[:, None]
        hb = np.clip((self.trunk_rig(B) - self.head_local(B)) / 0.16 + 0.5, 0, 1)
        fw = np.clip((t - 0.1) / 0.9, 0, 1) * (df < self.crest_at(P)[0])
        ids[on] = 7
        ws[on] = hb[on]
        uv2[on, 0] = (k / max(self.FLAMES - 1, 1))[on]
        uv2[on, 1] = fw[on]

    def tail_radius(self, t, _k=0):
        # slim, swelling into a round curly tuft at the end
        return 0.035 + 0.06 * np.clip((t - 0.62) / 0.28, 0, 1) ** 0.8 * np.clip((1.0 - t) / 0.1, 0, 1) ** 0.4 \
            - 0.008 * t

    def head_local(self, p):
        d = ell(p, *self.HEAD)
        d = smin(d, cone(p, *self.SNOUT_CONE)[0], 0.06)
        d = smin(d, ell(p, *self.SNOUT), 0.04)
        for c in self.CHEEK:
            d = smin(d, ell(p, *c), 0.05)
        for e in self.EAR:
            d = smin(d, cone(p, *e)[0], 0.035)
        for a in self.ANTLER:
            d = smin(d, cone(p, *a)[0], 0.03)
        return d

    def trunk(self, p):
        return smin(self.trunk_rig(p), self.mane(p), 0.06)

    def core(self, p):
        return smin(self.trunk(p), self.head_sdf(p), 0.08)

    def paint(self, P, eyes):
        col = np.tile(self.CRIMSON, (len(P), 1))

        def mix(c, k):
            k = np.clip(k, 0, 1)[:, None]
            col[:] = col * (1 - k) + c * k

        x, y, z = P[:, 0], P[:, 1], P[:, 2]

        def near_cone(c, r):
            b, t = A(A(c[0])), A(A(c[1]))
            ax = t - b
            h = np.clip(((P - b) @ ax) / (ax @ ax), 0, 1)
            return np.linalg.norm(P - (b + h[:, None] * ax), axis=1) - (c[2] + (c[3] - c[2]) * h) - r

        mix(self.CREAM, (0.42 - y) * 12 * (y > 0.33) * (np.abs(x) < 0.16) * (z > -0.3) * (z < 0.3))  # pale belly
        mix(self.CREAM, (0.15 - np.linalg.norm(P - A(self.SNOUT[0] + A([0, -0.01, -0.02])), axis=1)) * 25)
        mix(self.DEEP, (0.3 - y) * 10)                                                     # darker legs
        mix(self.GOLD, (0.115 - y) * 60)                                                   # gold hooves
        mix(self.GOLD, (0.025 - self.mane(P)) * 60)                                        # gold mane
        # a row of gold scales down the spine, from the mane to the tail
        for k in range(5):
            c = A([0, 0.79 - 0.004 * k, -0.05 - 0.07 * k])
            q = P - c
            mix(self.GOLD, (0.035 - np.sqrt(q[:, 0] ** 2 * 1.4 + (q[:, 1] * 0.6) ** 2 + q[:, 2] ** 2)) * 70)
        for a in self.ANTLER:                                                              # gold antlers
            mix(self.GOLD, -near_cone(a, 0.012) * 60)
        for e in self.EAR:                                                                 # gold inner ears
            mix(self.GOLD, -near_cone(e, -0.012) * 40)
        head_x = A(self.HEAD[0])[0]
        for (q0, _n) in eyes:                                                              # blush
            side = 1 if q0[0] > head_x else -1
            bq = P - (q0 + A([0.03 * side, -0.09, 0.03]))
            mix(self.PINK, (0.045 - np.linalg.norm(bq * [1, 1.5, 1], axis=1)) * 45)
        dist, tt, _ = self.tail(P)
        mix(self.GOLD, (tt - 0.6) * 12 * (dist < 0.03))                                    # gold tail tuft
        return col


class Baku(Beast):
    """The baku, the dream-eater of Japanese folklore (Edo families kept its picture under the pillow
    and asked it to eat their bad dreams). Drawn as the tapir its name came to mean, with the
    leftover parts the old texts give it and the curls of its shrine carvings: a chubby tapir in a
    real tapir's two-tone (deep rose head, front and legs, a pale blush saddle over its back and
    rump), a high round rump, small round ears, a droopy trunk with small ivory tusks curling up
    beside it (the elephant), tiger stripes down its legs (the tiger's paws), an ox's tail ending in
    a curly tuft, and a carved gold whorl on each shoulder and haunch, as on Nikko's carvings.
    Its trunk is its own part (8): it swings as the baku ambles and lifts to sniff up the bad dream
    when it gives its boon (UV2.y grows from its root to its tip)."""

    name = "baku"
    TAIL_SWAY = 0.3
    TAIL_LIFT = 0.1
    BODY = (A([0, 0.52, -0.03]), A([0.34, 0.31, 0.42]))
    CHEST = (A([0, 0.56, 0.2]), A([0.28, 0.28, 0.25]))
    # a tapir's high round rump
    RUMP = (A([0, 0.62, -0.2]), A([0.33, 0.33, 0.3]))
    HEAD = (A([0, 0.83, 0.42]), A([0.28, 0.26, 0.27]))
    CHEEK = [(A([0.17 * s, 0.75, 0.52]), A([0.12, 0.1, 0.11])) for s in (1, -1)]
    # the snout narrows into a droopy trunk that curls down at its tip
    SNOUT = ((0, 0.79, 0.56), (0, 0.78, 0.7), 0.13, 0.085)
    TRUNK_C = [(0, 0.78, 0.66), (0, 0.8, 0.84), (0, 0.69, 0.93), (0, 0.57, 0.9)]
    # small ivory tusks from the corners of the mouth, curling out and up beside the trunk
    TUSK_C = [[(0.08 * s, 0.69, 0.63), (0.15 * s, 0.65, 0.71), (0.2 * s, 0.7, 0.77), (0.2 * s, 0.8, 0.76)]
              for s in (1, -1)]
    EAR = [(A([0.17 * s, 1.05, 0.36]), A([0.085, 0.09, 0.05])) for s in (1, -1)]
    LEG = [((0.17, 0.4, 0.24), (0.17, 0.09, 0.26), 0.11, 0.1), ((-0.17, 0.4, 0.24), (-0.17, 0.09, 0.26), 0.11, 0.1),
           ((0.19, 0.4, -0.25), (0.19, 0.09, -0.25), 0.13, 0.11), ((-0.19, 0.4, -0.25), (-0.19, 0.09, -0.25), 0.13, 0.11)]
    FOOT = [(A([0.17, 0.05, 0.3]), A([0.1, 0.055, 0.12])), (A([-0.17, 0.05, 0.3]), A([0.1, 0.055, 0.12])),
            (A([0.19, 0.05, -0.2]), A([0.105, 0.055, 0.12])), (A([-0.19, 0.05, -0.2]), A([0.105, 0.055, 0.12]))]
    LIMB_BLEND = (0.07, 0.07, 0.08, 0.08, 0.05)
    # an ox's tail hanging from the rump, ending in a curly tuft
    TAIL_C = [(0, 0.66, -0.45), (0, 0.62, -0.6), (0, 0.48, -0.66), (0, 0.36, -0.63)]
    TUFT = [(A([0, 0.33, -0.62]), A([0.07, 0.075, 0.07])), (A([0.0, 0.28, -0.57]), A([0.052, 0.058, 0.052])),
            (A([0.0, 0.29, -0.68]), A([0.05, 0.055, 0.05])), (A([0.0, 0.25, -0.63]), A([0.045, 0.05, 0.045]))]
    PIVOTS = {"leg_fr": (0.17, 0.42, 0.24), "leg_fl": (-0.17, 0.42, 0.24), "leg_br": (0.19, 0.42, -0.25),
              "leg_bl": (-0.19, 0.42, -0.25), "tail_root": (0.0, 0.64, -0.44), "neck": (0.0, 0.72, 0.26),
              "trunk_root": (0.0, 0.78, 0.64)}
    BOUNDS = ((-0.48, -0.02, -0.8), (0.48, 1.22, 1.1))
    EYE = {"yaw": 0.42, "pitch": 0.0, "size": (0.052, 0.07)}
    NOSE_AT = A([0, 0.62, 0.95])
    NOSE_SIZE = (0.034, 0.024, 0.02)
    TRUNK_N = 16
    # the carved whorls: (centre ray origin, side) on each shoulder and haunch
    WHORLS = [((0.6 * s, 0.6, 0.18), s) for s in (1, -1)] + [((0.6 * s, 0.63, -0.27), s) for s in (1, -1)]

    FRONT, PALE, CREAM, STRIPE = hexc("#c4506f"), hexc("#ffdbe2"), hexc("#ffe8e8"), hexc("#6e2440")
    IVORY, GOLD, BLUSH = hexc("#fff3dc"), hexc("#ffc23e"), hexc("#ff8aa3")

    def __init__(self):
        super().__init__()
        tt = np.linspace(0, 1, self.TRUNK_N + 1)
        self.trunk_pts = np.array([bez(self.TRUNK_C, t) for t in tt])
        self.trunk_rad = 0.078 - 0.02 * tt + 0.008 * np.clip((tt - 0.8) / 0.2, 0, 1)
        self.tusks = [(np.array([bez(c, t) for t in np.linspace(0, 1, 9)]), 0.03 - 0.019 * np.linspace(0, 1, 9))
                      for c in self.TUSK_C]

    def tail_radius(self, t, _k=0):
        return 0.045 - 0.012 * t

    def trunk_sdf(self, p):
        """Distance to the trunk, and the 0..1 spot along it."""
        best = np.full(len(p), 1e9)
        bt = np.zeros(len(p))
        for i in range(self.TRUNK_N):
            d, h = cone(p, self.trunk_pts[i], self.trunk_pts[i + 1], self.trunk_rad[i], self.trunk_rad[i + 1])
            m = d < best
            best = np.where(m, d, best)
            bt = np.where(m, (i + h) / self.TRUNK_N, bt)
        return best, bt

    def tusk(self, p):
        d = np.full(len(p), 1e9)
        for pts, rad in self.tusks:
            for i in range(len(pts) - 1):
                d = np.minimum(d, cone(p, pts[i], pts[i + 1], rad[i], rad[i + 1])[0])
        return d

    def tuft(self, p):
        d = np.full(len(p), 1e9)
        for c in self.TUFT:
            d = smin(d, ell(p, *c), 0.04)
        return d

    def face(self, p):
        """The head without its trunk (its tusks included: they ride with the head)."""
        d = ell(p, *self.HEAD)
        d = smin(d, cone(p, *self.SNOUT)[0], 0.06)
        for c in self.CHEEK:
            d = smin(d, ell(p, *c), 0.05)
        for e in self.EAR:
            d = smin(d, ell(p, *e), 0.04)
        return smin(d, self.tusk(p), 0.02)

    def head_local(self, p):
        return smin(self.face(p), self.trunk_sdf(p)[0], 0.04)

    def limbs(self, p):
        out = super().limbs(p)
        out[-1] = smin(out[-1], self.tuft(p), 0.04)
        return out

    def trunk(self, p):
        return smin(smin(ell(p, *self.BODY), ell(p, *self.CHEST), 0.12), ell(p, *self.RUMP), 0.12)

    def core(self, p):
        return smin(self.trunk(p), self.head_sdf(p), 0.08)

    def rig_extra(self, P, ids, ws, uv2):
        dt, t = self.trunk_sdf(P)
        on = (ids == 6) & (dt < self.face(P))
        ids[on] = 8
        ws[on] = 1.0
        uv2[on, 0] = 0.0
        uv2[on, 1] = np.clip(t[on], 0, 1)

    def decals(self, fn):
        """The carved gold whorls on the shoulders and haunches (see spiral()), and the tiger
        stripes on the legs."""
        out = self.stripes(fn)
        for origin, side in self.WHORLS:
            q, n = surf(fn, A(origin), A([-side, 0, 0]))
            out.append(spiral("Whorl", fn, q, n, side, 0.085, 0.017, self.GOLD))
        return out

    def stripes(self, fn):
        """Tiger stripes across the outer face of each leg: three tapering ink-plum wedges, each
        wrapping part way round the leg and slanting a little, like a tiger's."""
        out = []
        for (hip, ankle, rh, ra) in self.LEG:
            hip, ankle = A(hip), A(ankle)
            outward = A([math.copysign(1.0, hip[0]), 0, 0])
            for k, h in enumerate((0.3, 0.52, 0.74)):
                axis_pt = ankle + (hip - ankle) * h
                rad = ra + (rh - ra) * h
                pts = []
                for a in np.linspace(-1.2, 1.2, 25):
                    d = outward * math.cos(a) + A([0, 0, 1]) * math.sin(a)
                    pts.append(axis_pt + d * (rad + 0.05) + A([0, 0.025 * a, 0]))
                pts = np.array(pts)
                pts = project(fn, pts, 6)
                tt = np.linspace(0, 1, len(pts))
                width = (0.02 - 0.003 * k) * np.sin(np.pi * tt) ** 0.7 + 0.002
                out.append(ribbon("Stripe", fn, pts, width, self.STRIPE))
        return out

    def paint(self, P, eyes):
        col = np.tile(self.FRONT, (len(P), 1))

        def mix(c, k):
            k = np.clip(k, 0, 1)[:, None]
            col[:] = col * (1 - k) + c * k

        x, y, z = P[:, 0], P[:, 1], P[:, 2]
        # a tapir's pale saddle over the back and rump, crisp edged like a real tapir's
        zf = 0.02 + 0.3 * np.clip(0.8 - y, 0, 0.4)
        sad = np.clip((zf - z) * 14, 0, 1) * np.clip((y - 0.36) * 14, 0, 1) * np.clip((z + 0.68) * 14, 0, 1)
        mix(self.PALE, sad)
        dt, t = self.trunk_sdf(P)
        mix(self.CREAM, (t - 0.6) * 6 * (dt < 0.03))                                       # pale trunk tip
        mix(self.IVORY, (0.012 - self.tusk(P)) * 80)                                       # ivory tusks
        for e in self.EAR:                                                                 # pale inner ears
            front = (P - A(e[0])) @ A([0, 0, 1])
            mix(self.CREAM, (0.075 - np.linalg.norm(P - A(e[0]), axis=1)) * 40 * (front > 0.02))
        dist, tt, _ = self.tail(P)
        mix(self.FRONT, (0.03 - np.minimum(self.tuft(P), np.where(tt > 0.3, dist, 9))) * 40)  # rose tail
        head_x = A(self.HEAD[0])[0]
        for (q0, _n) in eyes:                                                              # blush
            side = 1 if q0[0] > head_x else -1
            bq = P - (q0 + A([0.03 * side, -0.09, 0.03]))
            mix(self.BLUSH, (0.045 - np.linalg.norm(bq * [1, 1.5, 1], axis=1)) * 45)
        return col


class Hanzaki(Beast):
    """The hanzaki, the giant salamander of Yubara's river pool (Okayama), enshrined as a god.
    Drawn up on two short, splayed legs but leaning well forward like a creature, not a person: a
    long back sloping evenly up to its head, bent arms held up in front with spread fingers, and a broad spade-shaped salamander
    head pushed out ahead, its eyes on little brow bumps on top, a wide grin round the snout that turns
    up at the jowls and opens at the front, and two nostrils. A wavy skin fold runs down each flank, as
    on the real animal, and soft round spots dot its back, crown and tail. The whole body wriggles side
    to side as it waddles."""

    name = "hanzaki"
    INK_HOLLOWS = True
    TAIL_SWAY = 0.26
    TAIL_LIFT = 0.05
    WRIGGLE = 0.035
    WRIGGLE_UP = 0.35
    TAIL_FLAT = 1.7
    H = A([0, 0.76, 0.3])                                       # the head's centre
    HEAD = (H, A([0.31, 0.14, 0.24]))
    PELVIS = (A([0, 0.3, -0.1]), A([0.26, 0.24, 0.24]))
    BELLY = (A([0, 0.42, 0.04]), A([0.28, 0.27, 0.25]))
    SHOULDERS = (A([0, 0.58, 0.1]), A([0.24, 0.17, 0.19]))
    # the back: one long even slope from the hips up to the back of the head, so the crown and the
    # shoulders don't stack into a hump
    BACK = ((0, 0.36, -0.17), (0, 0.6, 0.1), 0.2, 0.17)
    # arms: shoulder, elbow, hand (hanging forward); legs: hip, knee, foot (splayed)
    ARM = [((0.21, 0.6, 0.15), (0.32, 0.46, 0.2), (0.23, 0.4, 0.37)),
           ((-0.21, 0.6, 0.15), (-0.32, 0.46, 0.2), (-0.23, 0.4, 0.37))]
    LEGJ = [((0.16, 0.3, -0.1), (0.31, 0.23, -0.02), (0.27, 0.06, 0.03)),
            ((-0.16, 0.3, -0.1), (-0.31, 0.23, -0.02), (-0.27, 0.06, 0.03))]
    LIMB_BLEND = (0.05, 0.05, 0.07, 0.07, 0.09)
    TAIL_C = [(0, 0.3, -0.25), (0, 0.15, -0.37), (0, 0.07, -0.46), (0, 0.065, -0.56)]
    PIVOTS = {"leg_fr": (0.21, 0.6, 0.15), "leg_fl": (-0.21, 0.6, 0.15), "leg_br": (0.16, 0.3, -0.1),
              "leg_bl": (-0.16, 0.3, -0.1), "tail_root": (0.0, 0.3, -0.25), "neck": (0.0, 0.68, 0.16)}
    BOUNDS = ((-0.5, -0.02, -0.8), (0.5, 1.05, 0.66))
    EYE = {"yaw": 0.0, "pitch": 0.0, "size": (0.052, 0.07)}
    BROW = [A([0.135 * s, 0.845, 0.35]) for s in (1, -1)]
    NOSE_AT = A([0, 0.66, 0.64])
    NOSE_SIZE = None

    BLUE, SPOT, BELLYC, PINK = hexc("#5ea2d8"), hexc("#3570a8"), hexc("#dff0fa"), hexc("#ff9fb0")
    INK, MOUTH = hexc("#221a38"), hexc("#7a2f4c")

    def __init__(self):
        super().__init__()
        # the lip line: where a level cut round the snout meets the skin, rising toward the jowls into a grin
        o = self.H + A([0, -0.03, -0.04])
        amax = 1.75
        self.lip_a = np.linspace(-amax, amax, 71)
        pts = []
        for a in self.lip_a:
            d = A([math.sin(a), 0.0, math.cos(a)])
            lo, hi = 0.0, 0.6
            for _ in range(40):
                mid = (lo + hi) / 2
                q = o + d * mid + A([0, 0.045 * (a / amax) ** 2, 0])
                if self.head_local(q[None])[0] < 0:
                    lo = mid
                else:
                    hi = mid
            pts.append(o + d * lo + A([0, 0.045 * (a / amax) ** 2, 0]))
        self.lip = np.array(pts)

    def tail_radius(self, t, _k=0):
        return 0.1 * (1 - np.clip(t, 0, 1)) ** 0.65 + 0.028

    def head_local(self, p):
        """The head: a broad flat crown, a rounded spade snout, puffy jowls, a chin, brow bumps that
        carry the eyes and two nostril bumps."""
        h = self.H
        d = ell(p, h + A([0, 0.02, -0.04]), A([0.29, 0.125, 0.2]))             # broad flat crown
        d = smin(d, ell(p, h + A([0, 0.0, 0.12]), A([0.215, 0.1, 0.15])), 0.08)  # rounded spade snout
        for s in (1, -1):
            d = smin(d, ell(p, h + A([0.2 * s, -0.045, -0.07]), A([0.12, 0.1, 0.12])), 0.06)  # jowls
        d = smin(d, ell(p, h + A([0, -0.07, 0.03]), A([0.24, 0.07, 0.2])), 0.05)  # lower jaw and chin
        for b in self.BROW:                                                         # brow bumps
            d = smin(d, ell(p, b, A([0.085, 0.07, 0.08])), 0.09)
        for s in (1, -1):                                                           # nostril bumps
            d = smin(d, ell(p, h + A([0.06 * s, 0.045, 0.245]), A([0.032, 0.022, 0.026])), 0.025)
        return d

    def fold(self, p):
        """The wavy skin fold down each flank."""
        out = np.full(len(p), 1e9)
        for s in (1, -1):
            pts = np.array([bez([(0.23 * s, 0.6, 0.15), (0.32 * s, 0.5, 0.06), (0.31 * s, 0.36, -0.06),
                                 (0.24 * s, 0.28, -0.18)], t) for t in np.linspace(0, 1, 24)])
            for i in range(len(pts) - 1):
                t0, t1 = i / 23, (i + 1) / 23
                r0 = 0.022 + 0.008 * math.sin(t0 * math.pi * 7)
                r1 = 0.022 + 0.008 * math.sin(t1 * math.pi * 7)
                out = np.minimum(out, cone(p, pts[i], pts[i + 1], r0 * math.sin(math.pi * min(max(t0, 0.08), 0.92)) * 1.6,
                                           r1 * math.sin(math.pi * min(max(t1, 0.08), 0.92)) * 1.6)[0])
        return out

    def limb(self, p, joints, r, hand):
        a, b, c = (A(j) for j in joints)
        d = smin(cone(p, a, b, r[0], r[1])[0], cone(p, b, c, r[1], r[2])[0], 0.04)
        side = math.copysign(1.0, a[0])
        n = 4 if hand else 5
        spread = 1.3 if hand else 1.5
        for k in range(n):
            ang = (k / (n - 1) - 0.5) * spread
            fwd = A([math.sin(ang) * 0.9 + side * 0.25, 0.0, math.cos(ang)])
            fwd /= np.linalg.norm(fwd)
            tip = c + fwd * (0.075 if hand else 0.085) + A([0, -0.035 if hand else -0.012, 0])
            d = smin(d, cone(p, c + A([0, -0.01, 0]), tip, r[2] * 0.62, r[2] * 0.42)[0], 0.03)
        return d

    def limbs(self, p):
        out = [self.limb(p, j, (0.06, 0.05, 0.045), True) for j in self.ARM]
        out += [self.limb(p, j, (0.095, 0.075, 0.06), False) for j in self.LEGJ]
        out.append(self.tail(p)[0])
        return out

    def trunk(self, p):
        d = smin(ell(p, *self.PELVIS), ell(p, *self.BELLY), 0.12)
        d = smin(d, ell(p, *self.SHOULDERS), 0.12)
        d = smin(d, cone(p, *self.BACK)[0], 0.12)
        return smin(d, self.fold(p), 0.05)

    def core(self, p):
        return smin(self.trunk(p), self.head_sdf(p), 0.14)

    def eye_points(self, fn):
        out = []
        for b in self.BROW:
            s = math.copysign(1.0, b[0])
            dv = A([0.32 * s, 0.42, 0.85])
            dv /= np.linalg.norm(dv)
            out.append(surf(fn, b + dv * 0.4, -dv))
        return out

    def decals(self, fn):
        out = []
        rng = np.random.default_rng(7)
        face = lambda n: (np.tile([6 / 8.0, 1.0], (n, 1)), np.tile([3.0, 0.0], (n, 1)))  # flat ink
        # the grin: an ink line along the lip, thicker at the front, opening there to a pink mouth
        keep = np.abs(self.lip_a) < 1.45
        lp = project(fn, self.lip[keep], 6)
        tt = np.linspace(-1, 1, len(lp))
        name, vv, tri, cols = ribbon("Mouth", fn, lp, 0.0065 + 0.0035 * np.cos(tt * math.pi / 2), self.INK)
        out.append((name, vv, tri, cols, 0.5, face(len(vv))))
        front = self.lip[len(self.lip) // 2]
        out += open_mouth(fn, front + A([0, -0.012, 0.3]), A([0, 0, -1.0]), 0.07, 0.04, self.MOUTH, self.PINK)
        for s in (1, -1):                                                           # nostrils
            q, n = surf(fn, self.H + A([0.06 * s, 0.4, 0.5]), A([0, -0.6, -0.55]))
            name, vv, tri, cols = blob("Nostril", fn, q, n, 0.011, rng, self.INK)
            out.append((name, vv, tri, cols, 0.5, face(len(vv))))
        # soft round spots over the back, the crown and the tail, in a gentler blue, kept off the face,
        # the belly, the limbs and the undersides; laid on a coarse sample of the surface so they space
        # evenly
        soft = self.BLUE * 0.45 + self.SPOT * 0.55
        eyes = [q for q, _ in self.eye_points(fn)]
        P, N, _ = march(fn, *self.BOUNDS, 0.03)
        placed = []
        for i in rng.permutation(len(P)):
            q, n = P[i], N[i]
            on_head = np.linalg.norm((q - self.H) / A([0.34, 0.18, 0.28])) < 1.0
            if not ((n @ A([0, 0.45, -0.9])) > 0.0 or on_head) or n[1] < -0.2 or q[1] < 0.12:
                continue
            if on_head and n[2] > 0.25 and q[1] < self.BROW[0][1]:                  # the face
                continue
            if min(np.linalg.norm(q - e) for e in eyes) < 0.1 or self.core(q[None])[0] > 0.02:
                continue
            r = rng.uniform(0.03, 0.045)
            if any(np.linalg.norm(q - c) < r + rc + 0.08 for c, rc in placed):
                continue
            placed.append((q, r))
            out.append(blob("Spot", fn, q, n, r, rng, soft, 0.0))
        return out

    def paint(self, P, eyes):
        col = np.tile(self.BLUE, (len(P), 1))

        def mix(c, k):
            k = np.clip(k, 0, 1)[:, None]
            col[:] = col * (1 - k) + c * k

        y = P[:, 1]
        # a soft pale belly and throat on its front, up to the flank folds
        q = (P - A([0, 0.44, 0.22])) / A([0.24, 0.34, 0.2])
        arms = self.limbs(P)
        mix(self.BELLYC, (1.0 - np.linalg.norm(q[:, :2], axis=1)) * 6 * (P[:, 2] > 0.1) * (arms[0] > 0.01) * (arms[1] > 0.01))
        qq = (P - (self.H + A([0, -0.075, 0.03]))) / A([0.2, 0.05, 0.17])
        mix(self.BELLYC, (1.0 - np.linalg.norm(qq, axis=1)) * 4)                     # pale chin
        mix(self.BELLYC, (0.045 - y) * 30)                                            # pale soles
        for s in (1, -1):                                                           # pink jowls
            j = self.H + A([0.22 * s, -0.03, 0.02])
            mix(self.PINK, (0.055 - np.linalg.norm((P - j) * [1.2, 1.3, 1], axis=1)) * 40)
        return col


def spiral_tube(p, c, plane, r0, r1, a0, turns, t0, t1, drift=(0, 0, 0), n=48):
    """Distance to a tube that rolls up into a spiral: centre c, in the plane of the two vectors
    plane = (up, out), its radius shrinking from r0 to r1 over the turns, its thickness from t0 to
    t1, and drifting by drift as it rolls, so a coil can stand off a surface (an Edo scroll cloud's
    curl, a ram's horn)."""
    up, out = (A(v) / np.linalg.norm(A(v)) for v in plane)
    d = np.full(len(p), 1e9)
    prev = None
    for i in range(n + 1):
        f = i / n
        ang = a0 + f * turns * 2 * math.pi
        q = A(c) + (up * math.sin(ang) + out * math.cos(ang)) * (r0 + (r1 - r0) * f) + A(drift) * f
        if prev is not None:
            d = np.minimum(d, cone(p, prev[0], q, prev[1], t0 + (t1 - t0) * f)[0])
        prev = (q, t0 + (t1 - t0) * f)
    return d


class Akashita(Beast):
    """The akashita ("red tongue") from Toriyama Sekien's 1776 picture book: a cloud over a rice
    field's sluice gate, drawn in the curling Edo cloud style, out of which come a mouth with a red
    tongue and a hairy paw; the rest stays hidden. Drawn as an Edo swirl cloud that floats instead
    of walking: a dark storm cloud of round billows, each with a pale rim and each swelling slowly on
    its own (PUFFS, beast_billow), whose back rolls up into a fat scroll billow; and a little ram's
    head peeking out of its front (our addition): a white face framed by cloud, the guests' eyes cut
    fierce (EYE_LID), solid gold horns that come out from between the puffs, curl round its cheeks and
    sweep up and out, and its long red tongue hanging from an open mouth, flapping as it floats."""

    name = "akashita"
    SIZE = 1.2                            # a low, dark cloud: a little bigger, so it isn't lost by a guest
    HOVER = 1.0
    INK_HOLLOWS = True
    HOLLOW_LAP = 2.0                      # the dips between billows, measured wide, so none is left as a speck
    HOLLOW_SPAN = 0.035
    TAIL_SWAY = 0.0
    TAIL_LIFT = 0.0
    HC = A([0, 0.62, 0.24])                                      # the head's centre, sunk into the cloud's front
    HEAD = (HC, A([0.14, 0.125, 0.125]))
    MUZZLE = (A([0, 0.555, 0.34]), A([0.085, 0.062, 0.07]))
    # the cloud's billows (model units): centre and radius
    # fewer billows than a bunch has grapes, big and small, off-centre, so it reads as a cloud
    PUFFS = [((0, 0.64, -0.08), 0.22), ((0.18, 0.58, 0.04), 0.14), ((-0.17, 0.6, 0.0), 0.15),
             ((0.02, 0.68, -0.3), 0.17), ((0.2, 0.66, -0.2), 0.13), ((-0.19, 0.62, -0.22), 0.14),
             ((-0.03, 0.9, -0.1), 0.15), ((0.14, 0.84, 0.03), 0.11), ((-0.15, 0.82, -0.02), 0.12),
             ((0.11, 0.86, -0.27), 0.1), ((0, 0.47, -0.12), 0.14), ((0.24, 0.48, -0.08), 0.08),
             ((-0.23, 0.46, -0.1), 0.09), ((0.07, 0.99, -0.04), 0.06)]
    # the scroll curl rolling up off its back, which shows side on as it drifts down the street
    CURLS = [((0, 0.6, -0.42), ((0, 1, 0), (0, 0, 1)), 0.16, 0.03, math.pi / 2, 1.05, 0.11, 0.05)]
    # the horns, as a ram's grow: from the top of its head, sweeping back, then curling down and
    # forward round where its ears would be, standing off the head as they roll
    # rising out of the cloud on top of its head, sweeping up and back, round and down, and ending
    # in a sharp point aimed forward beside its face
    HORNS = [((0.165 * s, 0.665, 0.19), ((0, 1, 0), (0.2 * s, 0, 1)), 0.125, 0.07, math.pi / 2 + 0.15, 0.82,
              0.075, 0.016, (0.17 * s, 0.16, 0.0)) for s in (1, -1)]
    # cloud puffs framing the head, so it peeks out of the cloud instead of sitting bald on it
    # a big brow puff jutting out over its eyes, and cloud wrapping the sides of its face
    HEAD_PUFFS = [((0, 0.79, 0.29), 0.085), ((0.09, 0.775, 0.27), 0.07), ((-0.09, 0.775, 0.27), 0.07),
                  ((0.155, 0.66, 0.25), 0.065), ((-0.155, 0.66, 0.25), 0.065),
                  ((0.145, 0.55, 0.26), 0.06), ((-0.145, 0.55, 0.26), 0.06)]
    TAIL_C = [(0, 0.6, -0.1), (0, 0.6, -0.12), (0, 0.6, -0.14), (0, 0.6, -0.16)]
    LIMB_BLEND = (0.01, 0.01, 0.01, 0.01, 0.01)
    PIVOTS = {"leg_fr": (0.15, 0.4, 0.2), "leg_fl": (-0.15, 0.4, 0.2), "leg_br": (0.15, 0.4, -0.2),
              "leg_bl": (-0.15, 0.4, -0.2), "tail_root": (0.0, 0.6, -0.1), "neck": (0.0, 0.62, 0.1),
              "trunk_root": (0.0, 0.536, 0.396)}                       # where its tongue flaps from
    BOUNDS = ((-0.5, 0.24, -0.72), (0.5, 1.08, 0.52))
    EYE = {"yaw": 0.0, "pitch": 0.0, "size": (0.036, 0.048)}
    # the guests' eyes with their tops cut a little flat and slanting down toward the nose: fierce
    EYE_LID = (0.62, 0.28)
    NOSE_AT = A([0, 0.565, 0.47])
    NOSE_SIZE = None
    # its namesake: a wide open mouth (a flat D laid on the face's skin) with a long, flat red tongue
    # coming out of the mouth's lower half, over the lip and hanging down in front of the chin: its
    # root, lip and tip, with their thickness, and how many times wider than thick it is
    MOUTH_AT = A([0, 0.548, 0.9])
    TONGUE = ((0, 0.536, 0.396), (0, 0.512, 0.406), (0, 0.47, 0.4))
    TONGUE_R = (0.012, 0.013, 0.014)
    TONGUE_WIDE = 2.0
    TONGUE_GRID, HORN_GRID = 0.005, 0.012                          # their meshes, finer than the body's

    CLOUD_LOW, CLOUD, CLOUD_TOP = hexc("#23262f"), hexc("#323644"), hexc("#474d60")
    # a blue-white, so that under its warm inner lamp it comes out white, not cream
    FACE, HORN = hexc("#d4e0ff"), hexc("#ecc87f")                  # gold horns, like the Qilin's and Baku's
    TONGUEC, MOUTH = hexc("#e2425a"), hexc("#6e2442")

    def tail_radius(self, t, _k=0):
        return 0.01 + 0 * np.asarray(t)                          # no tail: a hidden stub for the rig

    def horns(self, p):
        d = np.full(len(p), 1e9)
        for h in self.HORNS:
            # each coil is tipped and drifts outward as it rolls, so it stands off the cheek
            d = np.minimum(d, spiral_tube(p, *h))
        return d

    def face(self, p):
        return smin(ell(p, *self.HEAD), ell(p, *self.MUZZLE), 0.05)

    def head_puffs(self, p):
        d = np.full(len(p), 1e9)
        for c, r in self.HEAD_PUFFS:
            d = smin(d, np.linalg.norm(p - A(c), axis=1) - r, 0.015)
        return d

    def tongue_sdf(self, p):
        """Distance to the tongue, and how far along it (0 at its root in the mouth, 1 at its tip)."""
        q = np.array(p, float)
        q[:, 0] /= self.TONGUE_WIDE                                # flat: wide across, thin front to back
        (a, b, c), (ra, rb, rc) = self.TONGUE, self.TONGUE_R
        d0, h0 = cone(q, a, b, ra, rb)
        d1, h1 = cone(q, b, c, rb, rc)
        d = smin(d0, d1, 0.006)
        return d, np.where(d0 < d1, 0.35 * h0, 0.35 + 0.65 * h1)

    def tongue(self, p):
        return self.tongue_sdf(p)[0]

    def head_skin(self, p):
        """The head without its tongue and horns: what the mouth is laid on, so the tongue comes out
        through it."""
        # (the horns are a mesh of their own, coming out from between the puffs: see decals)
        return smin(self.face(p), self.head_puffs(p), 0.03)

    def head_local(self, p):
        return self.head_skin(p)                       # the tongue and horns are meshes of their own

    def curls(self, p):
        d = np.full(len(p), 1e9)
        for c in self.CURLS:
            d = np.minimum(d, spiral_tube(p, *c))
        return d

    def trunk(self, p):
        d = np.full(len(p), 1e9)
        for c, r in self.PUFFS:
            d = smin(d, np.linalg.norm(p - A(c), axis=1) - r, 0.03)               # distinct billows
        return smin(d, self.curls(p), 0.03)

    def core(self, p):
        return smin(self.trunk(p), self.head_sdf(p), 0.04)

    def limbs(self, p):
        far = np.full(len(p), 1e9)
        return [far] * 5

    def cloudy(self, P):
        cloud = np.minimum(self.trunk(P), self.head_puffs(P))
        return np.clip((self.face(P) - cloud) * 150 + 0.5, 0, 1)

    def rig_extra(self, P, ids, ws, uv2):
        # the cloud gets the soft finish and the pale rim (beast_cloud)
        uv2[:, 1] = np.where(uv2[:, 0] > 0.5, uv2[:, 1], self.cloudy(P))

    def extras(self):
        return {"puffs": [float(x) * SCALE for c, r in self.PUFFS for x in (*c, r)]}

    def eye_points(self, fn):
        return [surf(fn, A([0.058 * s, 0.63, 0.9]), A([0.0, 0.0, -1.0])) for s in (1, -1)]

    def decals(self, fn):
        # the open mouth only, laid on the face (laid over the tongue, it fought the tongue's paint)
        mouth = open_mouth(fn, self.MOUTH_AT, A([0, 0, -1.0]), 0.04, 0.028, self.MOUTH, self.TONGUEC)[:1]
        # the horns, a solid gold piece of their own with its own ink line, rooted inside the puffs
        # on top of its head, so each comes out of the cloud with a clean edge (blended into the
        # body, the puffs round their roots smeared gold and the cloud's soft edge frayed them).
        # Rigged like the cloud they come out of, so their roots stay put in it as the head turns,
        # but solid: no billow and no soft cloud finish
        hv, _, ht = march(self.horns, (-0.46, 0.45, 0.0), (0.46, 1.0, 0.5), self.HORN_GRID)
        huv, huv2 = rig_channels(self, hv)
        huv2[:] = 0.0
        # the tongue, a finer mesh of its own so its thin edges stay round, coming out through the
        # mouth; it flaps like a trunk (part 8), more toward its tip, its root still in the mouth
        tv, _, tt = march(self.tongue, (-0.07, 0.43, 0.35), (0.07, 0.56, 0.44), self.TONGUE_GRID)
        tuv = np.tile([8 / 8.0, 1.0], (len(tv), 1))
        tuv2 = np.stack([np.zeros(len(tv)), self.tongue_sdf(tv)[1]], 1)
        return mouth + [("Horns", hv, ht, np.tile(self.HORN, (len(hv), 1)), 1.0, (huv, huv2)),
                        ("Tongue", tv, tt, np.tile(self.TONGUEC, (len(tv), 1)), 1.0, (tuv, tuv2))]

    def paint(self, P, eyes):
        y = P[:, 1]
        n = grad(self.sdf, P)
        n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
        k = np.clip((y - 0.4) / 0.5, 0, 1)[:, None]
        col = self.CLOUD_LOW * (1 - k) + self.CLOUD * k
        col = col + (self.CLOUD_TOP - col) * (np.clip(n[:, 1], 0, 1) ** 2 * np.clip((y - 0.55) / 0.3, 0, 1))[:, None]

        def mix(c, w):
            w = np.clip(w, 0, 1)[:, None]
            col[:] = col * (1 - w) + c * w

        dc = np.minimum(self.trunk(P), self.head_puffs(P))
        mix(self.FACE, (dc - self.face(P)) * 150 + 0.5)
        return col


class Kappa(Beast):
    """The kappa, the river imp of Edo prints and village tales: child-sized, green, with a turtle's
    shell on its back, a beak, webbed hands and a dish of water on the top of its head, ringed by
    a fringe of hair. It is so polite that it bows back to anyone who bows, spilling the water and
    going weak. A minor beast (Pickles brings one to the Parade on every restock), so it is built
    small (SIZE). Drawn between a little person and a frog: it stands on two stubby bent legs,
    hunched over with its big head low and forward and short arms dangling in front, and waddles
    low and bouncy (WADDLE), with flat steps (STRIDE_SWING). It bows from the hips as it meets a
    guest, until its head dips and the dish tips, a few big drops flying out. The dish is a shallow
    saucer of water resting on its hair (sunk into the head, it read as an opened skull). The shell
    is a solid piece of its own, a dome of modelled plates with a thick pale rim that sits proud of
    its back; the beak, saucer, water and hair are meshes of their own too, so each reads as its
    own part with a clean edge."""

    name = "kappa"
    SIZE = 0.9                            # hunched, it stands a little over half a guest's height
    WADDLE = 0.1
    STRIDE_SWING = 0.5                    # short flat steps, so its feet don't tip onto their toes
    TAIL_SWAY = 0.0
    TAIL_LIFT = 0.0
    H = A([0, 0.63, 0.19])                                       # the head's centre, low and forward
    HEAD = (H, A([0.23, 0.2, 0.2]))
    # hunched: the hips back and low, the chest leaning forward over them
    BODY = (A([0, 0.28, -0.05]), A([0.21, 0.19, 0.19]))
    CHEST = (A([0, 0.43, 0.05]), A([0.2, 0.17, 0.18]))
    BELLY = (A([0, 0.32, 0.07]), A([0.17, 0.17, 0.14]))
    # short arms dangling in front, clear of the ground; stubby legs bent at the knee, flat feet
    ARM = [((0.17 * s, 0.46, 0.11), (0.22 * s, 0.36, 0.17), (0.19 * s, 0.27, 0.22)) for s in (1, -1)]
    LEGJ = [((0.11 * s, 0.2, -0.03), (0.14 * s, 0.12, 0.06), (0.13 * s, 0.04, 0.03)) for s in (1, -1)]
    LIMB_BLEND = (0.04, 0.04, 0.06, 0.06, 0.01)
    TAIL_C = [(0, 0.3, -0.1), (0, 0.3, -0.12), (0, 0.3, -0.14), (0, 0.3, -0.16)]
    # the shell: its dome (centre, radii), cut flat where it sits on the back
    SHELL = (A([0, 0.39, -0.1]), A([0.24, 0.24, 0.18]))
    SHELL_CUT = 0.0                                              # how far forward of the centre the cut is
    # the saucer resting on its hair: its centre and radius
    BOWL_C, BOWL_R = A([0, 0.866, 0.19]), 0.12
    BEAK = ((0, 0.58, 0.35), (0, 0.55, 0.42), 0.05, 0.016)
    PIVOTS = {"leg_fr": (0.17, 0.46, 0.11), "leg_fl": (-0.17, 0.46, 0.11), "leg_br": (0.11, 0.2, -0.03),
              "leg_bl": (-0.11, 0.2, -0.03), "tail_root": (0.0, 0.3, -0.1), "neck": (0.0, 0.5, 0.13),
              "bow_root": (0.0, 0.2, 0.0), "splash_root": (0.0, 0.88, 0.19)}
    BOUNDS = ((-0.45, -0.02, -0.4), (0.45, 0.98, 0.45))
    EYE = {"yaw": 0.0, "pitch": 0.0, "size": (0.047, 0.064)}
    NOSE_AT = A([0, 0.5, 0.35])
    NOSE_SIZE = None

    GREEN, BELLYC = hexc("#7cc35a"), hexc("#e4f0a6")
    SHELLC, RIM = hexc("#2a4a2c"), hexc("#bccb7d")
    BEAKC, HAIR = hexc("#f6c445"), hexc("#1d2320")
    BOWLC, WATER = hexc("#e9eef0"), hexc("#5cb8ff")

    def tail_radius(self, t, _k=0):
        return 0.01 + 0 * np.asarray(t)                          # no tail: a hidden stub for the rig

    def head_local(self, p):
        d = ell(p, *self.HEAD)
        for s in (1, -1):                                       # round cheeks
            d = smin(d, ell(p, self.H + A([0.12 * s, -0.07, 0.07]), A([0.1, 0.09, 0.1])), 0.05)
        return d

    def trunk(self, p):
        return smin(smin(ell(p, *self.BODY), ell(p, *self.CHEST), 0.1), ell(p, *self.BELLY), 0.08)

    def core(self, p):
        return smin(self.trunk(p), self.head_sdf(p), 0.1)

    def limb(self, p, joints, r, hand):
        a, b, c = (A(j) for j in joints)
        d = smin(cone(p, a, b, r[0], r[1])[0], cone(p, b, c, r[1], r[2])[0], 0.03)
        side = math.copysign(1.0, a[0])
        if hand:                                                # a round webbed hand
            return smin(d, ell(p, c + A([0.0, -0.025, 0.015]), A([0.045, 0.04, 0.035])), 0.02)
        # a flat webbed foot, pointing forward and a little out
        return smin(d, ell(p, c + A([0.012 * side, -0.014, 0.045]), A([0.06, 0.026, 0.085])), 0.03)

    def limbs(self, p):
        out = [self.limb(p, j, (0.055, 0.05, 0.045), True) for j in self.ARM]
        out += [self.limb(p, j, (0.08, 0.072, 0.06), False) for j in self.LEGJ]
        out.append(np.full(len(p), 1e9))
        return out

    SHELL_TILT = 0.35                     # the shell leans forward with its hunched back (radians)

    def shell_plates(self):
        """Where each plate sits: one at the top of the dome and a ring of six round it (as
        directions in the dome's own unit space)."""
        dirs = [A([0.0, 0.25, -1.0])]
        for k in range(6):
            a = k / 6 * 2 * math.pi
            dirs.append(A([math.sin(a) * 0.85, math.cos(a) * 0.85 + 0.1, -0.5]))
        return [d / np.linalg.norm(d) for d in dirs]

    def shell_local(self, p):
        """Points in the shell's own upright frame (it leans forward with the back)."""
        c, _ = self.SHELL
        q = p - c
        ca, sa = math.cos(self.SHELL_TILT), math.sin(self.SHELL_TILT)
        return c + np.stack([q[:, 0], ca * q[:, 1] + sa * q[:, 2], -sa * q[:, 1] + ca * q[:, 2]], 1)

    def plate_seams(self, p):
        """0 inside a plate, rising to 1 on the seam between two plates."""
        c, r = self.SHELL
        dists = np.stack([np.linalg.norm(p - (c + dvec * r), axis=1) for dvec in self.shell_plates()], 1)
        ds = np.sort(dists, 1)
        return np.clip(1.0 - (ds[:, 1] - ds[:, 0]) / 0.03, 0, 1)

    def shell(self, p):
        """The shell: a solid dome cut flat where it sits on the back, its plates parted by grooves
        pressed into it, with a thick round rim along the cut edge standing proud of the body."""
        c, r = self.SHELL
        q = self.shell_local(p)
        dome = ell(q, c, r) + 0.012 * self.plate_seams(q)
        cut = q[:, 2] - (c[2] + self.SHELL_CUT)
        d = np.maximum(dome, cut)
        rim_band = np.abs(ell(q, c + A([0, 0, self.SHELL_CUT * 0.5]), r * 1.02))
        rim = np.hypot(rim_band, np.maximum(np.abs(cut + 0.025) - 0.012, 0)) - 0.03
        return smin(d, rim, 0.01)

    def bowl(self, p):
        """The saucer: a shallow round dish with a curved underside and a thin rim, hollowed on top."""
        c, r = self.BOWL_C, self.BOWL_R
        dish = ell(p, c, A([r, 0.026, r]))
        hollow = ell(p, c + A([0, 0.028, 0]), A([r * 0.86, 0.028, r * 0.86]))
        return np.maximum(dish, -hollow)

    def water(self, p):
        """The water, filled to the saucer's brim."""
        c, r = self.BOWL_C, self.BOWL_R
        return ell(p, c + A([0, 0.012, 0]), A([r * 0.87, 0.014, r * 0.87]))

    def hair(self, p):
        """A shaggy black mop round the bowl: a thin cap over the crown, and locks of mixed lengths
        lying down over it, short over the eyes and longer at the sides and back."""
        c, r = self.HEAD
        q = p - c
        a = np.arctan2(q[:, 0], q[:, 2])
        front = np.clip(np.cos(a), 0, 1)
        edge = c[1] + 0.14 + 0.02 * front                          # the cap's lower edge, under the locks
        cap = np.maximum(ell(p, c, r + 0.012), -(p[:, 1] - edge))
        cap = np.maximum(cap, -ell(p, c, r - 0.01))
        rng = np.random.default_rng(3)
        locks = np.full(len(p), 1e9)
        n = 30
        for k in range(n):
            ang = (k + rng.uniform(-0.4, 0.4)) / n * 2 * math.pi
            f = max(math.cos(ang), 0.0)
            # short scruffy tufts, kept above the eyes at the front
            e0, e1 = 0.95, 0.5 + 0.28 * f - rng.uniform(0.0, 0.18)
            kick = rng.uniform(-0.25, 0.25)                         # each tuft tips its own way
            def at(e, tw=0.0):
                aa = ang + tw
                return c + A([math.sin(aa) * math.cos(e), math.sin(e), math.cos(aa) * math.cos(e)]) * (r + 0.016)
            pts = [at(e0), at((e0 + e1) / 2, kick * 0.5), at(e1, kick) + A([0, 0, 0]) * 0]
            pts[2] = pts[2] + (pts[2] - c) / np.linalg.norm(pts[2] - c) * 0.02    # tips flick out
            locks = smin(locks, smin(cone(p, pts[0], pts[1], 0.024, 0.02)[0],
                                     cone(p, pts[1], pts[2], 0.02, 0.005)[0], 0.008), 0.006)
        return smin(cap, locks, 0.01)

    def beak(self, p):
        q = np.array(p, float)
        b0 = self.BEAK[0]
        q[:, 0] = q[:, 0] / 1.15                                # a short turtle's beak, hooked down
        return cone(q, *self.BEAK)[0]

    def eye_points(self, fn):
        return [surf(fn, A([0.088 * s, 0.665, 0.9]), A([0.0, 0.0, -1.0])) for s in (1, -1)]

    def part(self, name, sdf, lo, hi, grid, col):
        v, _, t = march(sdf, lo, hi, grid)
        uv, uv2 = rig_channels(self, v)
        uv2[:] = 0.0
        cols = col(v) if callable(col) else np.tile(col, (len(v), 1))
        return (name, v, t, cols, 1.0, (uv, uv2))

    def decals(self, fn):
        out = [self.part("Shell", self.shell, (-0.32, 0.08, -0.36), (0.32, 0.76, 0.0), 0.011, self.shell_paint),
               self.part("Beak", self.beak, (-0.12, 0.5, 0.28), (0.12, 0.64, 0.49), 0.007, self.BEAKC),
               self.part("Saucer", self.bowl, (-0.15, 0.83, 0.03), (0.15, 0.9, 0.35), 0.006, self.BOWLC),
               self.part("Water", self.water, (-0.12, 0.86, 0.06), (0.12, 0.9, 0.32), 0.006, self.WATER),
               self.part("Hair", self.hair, (-0.3, 0.65, -0.13), (0.3, 0.88, 0.47), 0.008, self.HAIR)]
        # the splash: a few big drops resting as one bead in the bowl, each with its own direction
        V, T, U, U2, base = [], [], [], [], 0
        for k in range(4):
            v, _, t = march(lambda p: np.linalg.norm(p - self.BOWL_C, axis=1) - 0.034,
                            (-0.05, 0.82, 0.14), (0.05, 0.93, 0.24), 0.009)
            V.append(v); T.append(np.asarray(t) + base); base += len(v)
            U.append(np.tile([9 / 8.0, 1.0], (len(v), 1)))
            U2.append(np.tile([0.0, (k + 0.1) / 4.0], (len(v), 1)))
        V = np.vstack(V)
        # no ink line: an outlined bead read as a little eyeball
        out.append(("Splash", V, np.vstack(T), np.tile(self.WATER, (len(V), 1)), 0.5, (np.vstack(U), np.vstack(U2))))
        return out

    def shell_paint(self, v):
        """Dark plates, darker in the grooves between them, and a lighter olive rim."""
        c, r = self.SHELL
        q = self.shell_local(v)
        col = self.SHELLC * (1 - self.plate_seams(q)[:, None] * 0.6)
        cut = q[:, 2] - (c[2] + self.SHELL_CUT)
        rim = np.clip((cut + 0.032) * 60, 0, 1)                    # the rim's lip only
        return col * (1 - rim[:, None]) + self.RIM * rim[:, None]

    def paint(self, P, eyes):
        col = np.tile(self.GREEN, (len(P), 1))

        def mix(c, k):
            k = np.clip(k, 0, 1)[:, None]
            col[:] = col * (1 - k) + c * k

        arms = self.limbs(P)
        q = (P - A([0, 0.33, 0.17])) / A([0.14, 0.17, 0.12])
        mix(self.BELLYC, (1.0 - np.linalg.norm(q[:, :2], axis=1)) * 6 * (P[:, 2] > 0.1) * (arms[0] > 0.01) * (arms[1] > 0.01))
        return col

SPECIES = {"tanuki": Tanuki, "nine_tailed_fox": NineTailedFox, "qilin": Qilin, "baku": Baku, "hanzaki": Hanzaki,
           "akashita": Akashita, "kappa": Kappa}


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
    # a corner exactly on the surface belongs to neither side and leaves a pinhole: nudge it out
    val = np.where(val == 0.0, 1e-7, val)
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
    # step in to the first crossing, so a ray through gaps (a cloud's billows) stops at the near side
    ts = np.arange(0.0, 1.5, 0.004)
    inside = np.nonzero(fn(o + d * ts[:, None]) <= 0)[0]
    lo, hi = (ts[inside[0]] - 0.004, ts[inside[0]]) if len(inside) and inside[0] > 0 else (0.0, 1.5)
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
    wh = np.clip((beast.trunk_rig(P) - beast.head_sdf(P)) / 0.16 + 0.5, 0, 1)
    head = (w < 0.5) & (wh > 0.0)
    ids = np.where(head, 6, which + 1)
    ws = np.where(head, wh, w)
    # the tail bends along its length: its root stays in the body and the swing grows toward the
    # tip, so no gap opens at the base
    _, tt, tk = beast.tail(P)
    ws = np.where(ids == 5, ws * np.clip((tt - 0.05) / 0.45, 0, 1) ** 1.5, ws)
    n = len(beast.tails)
    wave = np.where(ids == 5, tk / max(n - 1, 1), 0.0)
    uv2 = np.stack([wave, np.zeros(len(P))], 1)
    ids = ids.astype(float)
    beast.rig_extra(P, ids, ws, uv2)
    return np.stack([ids / 8.0, ws], 1), uv2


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
    ink = np.broadcast_to(np.asarray(alpha, float).reshape(-1, 1), (len(pos), 1))
    ca.data.foreach_set("color", np.hstack([cols, ink]).astype(np.float32).ravel())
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


def shell(name, c, n, s, col, parent, alpha=0.5, tilt=0.0, role=0):
    """A small ellipsoid shell seated on the surface (the nose); rides with the head. tilt turns it
    about its normal; role fills UV2.x (see the module docstring)."""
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
                     np.tile([6 / 8.0, 1.0], (len(vv), 1)), parent=parent, uv2=face_uv2(vv, role, None))


def face_uv2(verts, role, eye):
    uv2 = np.zeros((len(verts), 2))
    uv2[:, 0] = role
    if eye is not None:
        uv2[:, 1] = ((verts - eye[0]) @ eye[1]) * SCALE  # glb units
    return uv2


def _frame(n):
    n = np.asarray(n, float) / np.linalg.norm(n)
    u = np.cross((0, 1, 0), n)
    u /= np.linalg.norm(u)
    return n, u, np.cross(n, u)


def _seat(fn, pts, lift):
    """Points laid onto the surface, then lifted off it along its normal (a decal that follows the
    head's curve, so its rim never dips under the paper or stands off it)."""
    on = project(fn, np.asarray(pts, float))
    g = grad(fn, on)
    return on + g / np.linalg.norm(g, axis=1)[:, None] * np.asarray(lift, float).reshape(-1, 1), g


def decal(name, fn, c, n, rx, ry, col, lift, role, eye, offset=(0.0, 0.0), lid=None):
    """A flat oval laid on the surface (an eye or a catchlight), slightly domed like the guests'.
    lid = (height, slant, inward): an eye's top cut flat at that fraction of its height, sloping
    down toward the nose by slant (inward is the direction of the nose along the surface)."""
    n, u, v = _frame(n)
    if lid is not None:
        h0, slant, inward = lid
        sgn = 1.0 if (A(inward) @ u) > 0 else -1.0
    rings, segs = 6, 40
    pts, dome = [np.asarray(c) + u * offset[0] + v * offset[1]], [1.0]
    for i in range(1, rings + 1):
        rr = i / rings
        for j in range(segs):
            a = 2 * math.pi * j / segs
            cu, cv = math.cos(a) * rx * rr, math.sin(a) * ry * rr
            if lid is not None:
                cv = min(cv, ry * (h0 - slant * sgn * cu / rx))
            pts.append(pts[0] + u * cu + v * cv)
            dome.append(1 - rr * rr)
    verts, _ = _seat(fn, pts, lift + 0.003 * np.asarray(dome))
    tri = [(0, 1 + (j + 1) % segs, 1 + j) for j in range(segs)]
    for i in range(rings - 1):
        for j in range(segs):
            a, b = 1 + i * segs + j, 1 + i * segs + (j + 1) % segs
            tri += [(a, b, b + segs), (a, b + segs, a + segs)]
    tv = verts[np.array(tri)]
    fnrm = np.cross(tv[:, 1] - tv[:, 0], tv[:, 2] - tv[:, 0])
    tri = [t if (fnrm[k] @ n) > 0 else t[::-1] for k, t in enumerate(tri)]
    return make_mesh(name, verts, tri, np.tile(col, (len(verts), 1)), 0.5,
                     np.tile([6 / 8.0, 1.0], (len(verts), 1)), uv2=face_uv2(verts, role, eye))


def arc(name, fn, c, n, w, h, r, col, eye):
    """A happy eye: a thick ink arc (^) laid on the surface, about the eye's size, tapering at its
    ends like a brush mark."""
    n, u, v = _frame(n)
    segs, ring = 24, 10
    xs = [(i / segs - 0.5) * 2 for i in range(segs + 1)]
    spine, g = _seat(fn, [np.asarray(c) + u * x * w + v * (h * (1 - x * x) - h * 0.35) for x in xs], r * 0.6)
    verts = []
    for i, x in enumerate(xs):
        nn = g[i] / np.linalg.norm(g[i])
        rr = r * (0.55 + 0.45 * math.sqrt(max(0.0, 1 - x * x)))
        t = spine[min(i + 1, segs)] - spine[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        b = np.cross(t, nn)
        for j in range(ring):
            a = 2 * math.pi * j / ring
            verts.append(spine[i] + (math.cos(a) * b + math.sin(a) * nn * 0.45) * rr)
    tri = []
    for i in range(segs):
        for j in range(ring):
            a0, a1 = i * ring + j, i * ring + (j + 1) % ring
            tri += [(a0, a0 + ring, a1 + ring), (a0, a1 + ring, a1)]
    vv = np.array(verts)
    tv = vv[np.array(tri)]
    fnrm = np.cross(tv[:, 1] - tv[:, 0], tv[:, 2] - tv[:, 0])
    out = tv.mean(1) - np.array([spine[t[0] // ring] for t in tri])
    tri = [t if (fnrm[k] @ out[k]) > 0 else t[::-1] for k, t in enumerate(tri)]
    return make_mesh(name, vv, tri, np.tile(col, (len(vv), 1)), 0.5,
                     np.tile([6 / 8.0, 1.0], (len(vv), 1)), uv2=face_uv2(vv, 2, eye))


def ribbon(name, fn, pts, width, col):
    """A flat tapering band laid on the surface along pts (a stripe), its width per point.
    Returns (name, verts, tris, cols)."""
    spine, g = _seat(fn, pts, 0.004)
    ns = len(spine)
    verts = []
    for i in range(ns):
        nn = g[i] / np.linalg.norm(g[i])
        t = spine[min(i + 1, ns - 1)] - spine[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        b = np.cross(t, nn)
        for o in (-1.0, -0.5, 0.0, 0.5, 1.0):
            verts.append(spine[i] + b * o * width[i] + nn * 0.003 * (1 - o * o))
    verts, _ = _seat(fn, verts, 0.003)
    tri = []
    for i in range(ns - 1):
        for j in range(4):
            a0, a1 = i * 5 + j, i * 5 + j + 1
            tri += [(a0, a1, a1 + 5), (a0, a1 + 5, a0 + 5)]
    vv = np.array(verts)
    g2 = grad(fn, vv)
    tv = vv[np.array(tri)]
    fnrm = np.cross(tv[:, 1] - tv[:, 0], tv[:, 2] - tv[:, 0])
    gn = g2[np.array(tri)].mean(1)
    tri = [t if (fnrm[q] @ gn[q]) > 0 else t[::-1] for q, t in enumerate(tri)]
    return name, vv, tri, np.tile(col, (len(vv), 1))


def blob(name, fn, c, n, r, rng, col, wobble=1.0):
    """A soft-edged irregular spot laid flat on the surface (a salamander's mottling).
    Returns (name, verts, tris, cols)."""
    n, u, v = _frame(n)
    segs, rings = 24, 4
    p1, p2 = rng.uniform(0, 2 * math.pi, 2)
    sx = 1.0 + (rng.uniform(0.75, 1.25) - 1.0) * wobble
    pts = [np.asarray(c)]
    for i in range(1, rings + 1):
        rr = i / rings
        for j in range(segs):
            a = 2 * math.pi * j / segs
            w = r * rr * (1 + wobble * (0.16 * math.sin(3 * a + p1) + 0.09 * math.sin(5 * a + p2)))
            pts.append(np.asarray(c) + u * math.cos(a) * w * sx + v * math.sin(a) * w / sx)
    verts, _ = _seat(fn, pts, 0.0035)
    tri = [(0, 1 + (j + 1) % segs, 1 + j) for j in range(segs)]
    for i in range(rings - 1):
        for j in range(segs):
            a0, a1 = 1 + i * segs + j, 1 + i * segs + (j + 1) % segs
            tri += [(a0, a1, a1 + segs), (a0, a1 + segs, a0 + segs)]
    tv = verts[np.array(tri)]
    fnrm = np.cross(tv[:, 1] - tv[:, 0], tv[:, 2] - tv[:, 0])
    tri = [t if (fnrm[q] @ n) > 0 else t[::-1] for q, t in enumerate(tri)]
    return name, verts, tri, np.tile(col, (len(verts), 1))


def open_mouth(fn, origin, d, w, h, col, tongue):
    """A cheerful open mouth laid on the face: a wide D (flat top, round bottom) in deep plum with a
    pink tongue, both flat ink. Returns two decal tuples."""
    q, n = surf(fn, origin, d)
    n, u, v = _frame(n)
    if u[0] < 0:
        u = -u
    out = []
    for k, (sw, sh, dy, c, lift) in enumerate(((w, h, 0.0, col, 0.003), (w * 0.55, h * 0.42, -h * 0.5, tongue, 0.005))):
        outline = []
        for a in np.linspace(0, math.pi, 25):
            outline.append((-math.cos(a) * sw, -math.sin(a) * sh * (1.0 if k == 0 else 0.9)))
        if k == 0:
            for x in np.linspace(1, -1, 13)[1:-1]:
                outline.append((x * sw, 0.008 * (1 - x * x)))
        cen = np.asarray(q) + v * (dy - sh * 0.35)
        pts = [cen] + [np.asarray(q) + u * ox + v * (oy + dy) for ox, oy in outline]
        verts, _ = _seat(fn, pts, lift)
        nb = len(outline)
        tri = [(0, 1 + i, 1 + (i + 1) % nb) for i in range(nb)]
        tv = verts[np.array(tri)]
        fnrm = np.cross(tv[:, 1] - tv[:, 0], tv[:, 2] - tv[:, 0])
        tri = [t if (fnrm[j] @ n) > 0 else t[::-1] for j, t in enumerate(tri)]
        uv = np.tile([6 / 8.0, 1.0], (len(verts), 1))
        uv2 = np.tile([3.0, 0.0], (len(verts), 1))
        out.append(("Mouth", verts, tri, np.tile(c, (len(verts), 1)), 0.5, (uv, uv2)))
    return out


def spiral(name, fn, c, n, side, size, width, col):
    """A carved whorl laid on the surface: a tapering gold curl of about one and a half turns that
    opens out into a short flick toward the back, like the curls on shrine carvings. side (+1 or
    -1) mirrors it so it turns the same way on both flanks. Returns (name, verts, tris, cols)."""
    n, u, v = _frame(n)
    fwd = u if u[2] > 0 else -u
    turns = 1.6
    m = 70
    s = np.linspace(0, 1, m)
    th = s * turns * 2 * math.pi
    r = size * (0.12 + 0.88 * s)
    # the curl winds outward from its eye, then its end sweeps back as a flick
    pts = [c + (fwd * math.cos(a) * rr + v * math.sin(a) * rr) for a, rr in zip(th, r)]
    end, prev = pts[-1], pts[-2]
    d = (end - prev) / np.linalg.norm(end - prev)
    for k in range(1, 12):
        pts.append(end + d * size * 0.06 * k - fwd * size * 0.012 * k * k * 0.3)
    pts = np.array(pts)
    ns = len(pts)
    tt = np.linspace(0, 1, ns)
    # thin at its eye, fullest through the outer turn, tapering to a point at the flick
    rad = width * (0.35 + 0.65 * np.sin(np.pi * np.clip(tt * 1.05, 0, 1)) ** 0.6) * np.clip((1 - tt) * 6, 0.2, 1)
    spine, g = _seat(fn, pts, rad * 0.35)
    ring = 8
    verts = []
    for i in range(ns):
        nn = g[i] / np.linalg.norm(g[i])
        t = spine[min(i + 1, ns - 1)] - spine[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        b = np.cross(t, nn)
        for j in range(ring):
            a = 2 * math.pi * j / ring
            verts.append(spine[i] + (math.cos(a) * b + math.sin(a) * nn * 0.4) * rad[i])
    tri = []
    for i in range(ns - 1):
        for j in range(ring):
            a0, a1 = i * ring + j, i * ring + (j + 1) % ring
            tri += [(a0, a0 + ring, a1 + ring), (a0, a1 + ring, a1)]
    vv = np.array(verts)
    tv = vv[np.array(tri)]
    fnrm = np.cross(tv[:, 1] - tv[:, 0], tv[:, 2] - tv[:, 0])
    out = tv.mean(1) - np.array([spine[t[0] // ring] for t in tri])
    tri = [t if (fnrm[q] @ out[q]) > 0 else t[::-1] for q, t in enumerate(tri)]
    del side
    return name, vv, tri, np.tile(col, (len(vv), 1))


def join(objs, name):
    import bpy

    for o in bpy.context.scene.objects:
        o.select_set(o in objs)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    objs[0].name = name
    return objs[0]


def build(species):
    import bpy

    global SCALE
    beast = SPECIES[species]()
    SCALE = BASE_SCALE * beast.SIZE
    fn = beast.sdf
    P, N, T = march(fn, *beast.BOUNDS, GRID_H)
    eyes = beast.eye_points(fn)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = bpy.data.objects.new("BeastBase", None)
    bpy.context.scene.collection.objects.link(root)
    for key, p in beast.PIVOTS.items():
        root[key] = [float(x) * SCALE for x in p]
    root["species"] = species
    root["tail_sway"] = float(beast.TAIL_SWAY)
    root["tail_lift"] = float(beast.TAIL_LIFT)
    root["tail_flutter"] = float(getattr(beast, "TAIL_FLUTTER", 0.0))
    root["wriggle"] = float(getattr(beast, "WRIGGLE", 0.0))
    root["wriggle_up"] = float(getattr(beast, "WRIGGLE_UP", 0.0))
    root["hover"] = float(getattr(beast, "HOVER", 0.0))
    root["waddle"] = float(getattr(beast, "WADDLE", 0.0))
    root["hop"] = float(getattr(beast, "HOP", 0.0))
    root["stride_swing"] = float(getattr(beast, "STRIDE_SWING", 1.0))
    for key, value in (beast.extras() if hasattr(beast, "extras") else {}).items():
        root[key] = value
    uv, uv2 = rig_channels(beast, P)
    body = make_mesh("Body", P, T, beast.paint(P, eyes), beast.ink_weight(P), uv, N, root, uv2)

    ink = hexc("#221a38")
    if beast.NOSE_SIZE:
        nq, nn = surf(fn, A(beast.NOSE_AT + np.array([0, 0.03, 0.5])), np.array([0, -0.03, -1.0]))
        nose = shell("Nose", nq + nn * 0.01, nn, beast.NOSE_SIZE, ink, root, role=3)
        # the nose joins the body (it rides with the head through UV)
        body = join([body, nose], "Body")

    # the guests' eyes: tall ink ovals with one catchlight toward the front and up, and happy arcs
    # in their own mesh, which BeastRig shows in their place when the beast is pleased
    ex, ey = beast.EYE["size"]
    lid = getattr(beast, "EYE_LID", None)                        # a flatter, slanted top: a fiercer look
    eyes_parts, happy_parts = [], []
    for q, n in eyes:
        n, u, v = _frame(n)
        eye = (q, v)
        fwd = u if u[2] > 0 else -u
        inward = A([-math.copysign(1.0, q[0]), 0.0, 0.0])
        eyes_parts.append(decal("Eye", fn, q, n, ex, ey, ink, 0.002, 1, eye,
                                lid=None if lid is None else (*lid, inward)))
        eyes_parts.append(decal("Glint", fn, q, n, ex * 0.26, ey * 0.22, np.ones(3), 0.0045, 1, eye,
                                offset=(fwd @ u * ex * 0.34, ey * (0.42 if lid is None else 0.2))))
        happy_parts.append(arc("HappyEye", fn, q, n, ex * 1.05, ey * 0.62, ex * 0.26, ink, eye))
    # a species' own markings laid on the surface (the Baku's whorls), rigged like the body under them
    marks = []
    for mark in (beast.decals(fn) if hasattr(beast, "decals") else []):
        mname, mv, mt, mc = mark[:4]
        alpha = mark[4] if len(mark) > 4 else 0.5
        muv, muv2 = mark[5] if len(mark) > 5 else rig_channels(beast, mv)
        marks.append(make_mesh(mname, mv, mt, mc, alpha, muv, None, root, muv2))
    if marks:
        join(marks, "Markings").parent = root
    eyes_obj = join(eyes_parts, "Eyes")
    happy_obj = join(happy_parts, "HappyEyes")
    for o in (eyes_obj, happy_obj):
        o.parent = root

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

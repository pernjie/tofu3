"""Basic Spirit Guest v3 -> assets/models/spirit_base.glb

Port of the locked v3 rig (tofu-spirit-v3/src/03_spirit_rig.js): the refined
"Form C" yurei shroud as ONE continuous parametric surface P(s, theta) whose
normals come from central differences of the analytic function (perfectly
averaged, so the inverted-hull ink never cracks or spikes), stubby hinged
arms, and flat matte sumi-ink face shells wrapped flush onto the head.

Scale: baked at the stall-study guest scale (SPIRIT_SCALE = 0.66, ~1.33 units
tall next to a 3.5-3.6 unit T1 stall). Origin = lowest hem point (feet), +Y
up, face toward +Z. The Godot shaders rebuild body-local units with
RIG_SCALE / RIG_ORIGIN_Y (also exported as glTF extras on SpiritBase).

Per-vertex channels (body + arms):
  UV   x = gradient t (crown 0 -> hem 1), y = spine arc length s (body units)
  UV2  x = cloak deform weight (0 on head/shoulders/arms), y = sumi ink weight (0 at the arm roots)
  COLOR_0 r = silk fold amount between hem lobes
Face shells: COLOR_0 = ink colour (#221a38) / white highlight / warm coral, a = emissive.

Run: blender --background --factory-startup --python tools/blender/build_spirit.py [-- --out=PATH]

Node layout:
  SpiritBase
    Body
    Arm_R (+X), Arm_L (-X)          origin at the shoulder hinge, rest = straight out
    Face (head centre)              rotate for gaze / face lag
      Eye_R, Eye_L (+ *_Highlight)  idle / peeking open ovals (origin = blink pivot)
      HappyEye_R, HappyEye_L        thickened ^ ^
      Mouth_Smile, Mouth_O, Mouth_Happy (+ Mouth_Happy_Coral)
    Anchor_Hat                      crown top, for modular headgear
    Anchor_HemTip_1..5              rest hem lobe tips (theta = i * 2pi / 5, s = 1.82) for motes
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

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
    m_from_basis,
    m_point,
    m_rot_y,
    m_translate,
    out_path,
    reset_scene,
    smooth,
    stubby_arm,
    v_cross,
    v_dot,
    v_norm,
    v_scale,
    v_sub,
)

RIG_SCALE = 0.66
NR, NS = 150, 112  # body rings / segments (study: 200 x 140; analytic normals keep it silky)

# ---------------------------------------------------------------------------
# Form definition (verbatim from the locked v3 rig)
# ---------------------------------------------------------------------------
A, B, C = 0.69, 0.68, 0.655
QN, QR, LIP, RHO, LIP_C = 0.5, 1.12, 0.2, 0.12, 0.42
L = B + QR + LIP
KEYS = [(0.0, 0.69, 0.0), (0.4, 0.632, -0.3), (0.68, 0.598, 0.02), (QR, 0.755, 0.55)]
HEM = {"n": 5, "phase": 0.0, "pleat": 0.035, "drop": 0.15, "flare": 0.05, "swirl": 0.05, "backLift": 0.06,
       "lobeVar": 0.16}
SHOULDER = {"q": 0.5, "xMul": 0.9, "z": 0.06}
FACE = {"eyeYaw": 0.385, "eyePitch": -0.105, "mouthPitch": -0.285}
ARM = {"length": 0.44, "radius": 0.122, "pivot": 0.1, "flatten": 0.88, "droop": 0.035}


def hermite(q):
    if q <= KEYS[0][0]:
        return KEYS[0][1]
    for i in range(len(KEYS) - 1):
        q0, r0, m0 = KEYS[i]
        q1, r1, m1 = KEYS[i + 1]
        if q <= q1 or i == len(KEYS) - 2:
            h = q1 - q0
            t = (q - q0) / h
            t2, t3 = t * t, t * t * t
            return ((2 * t3 - 3 * t2 + 1) * r0 + (t3 - 2 * t2 + t) * h * m0 + (-2 * t3 + 3 * t2) * r1
                    + (t3 - t2) * h * m1)
    return KEYS[-1][1]


def lip_shape(q):
    big_r = hermite(QR)
    ri = big_r - RHO
    v = clamp((q - QR) / LIP, 0.0, 1.0)
    if v < LIP_C:
        ph = (v / LIP_C) * math.pi * 0.5
        return ri + RHO * math.cos(ph), RHO * math.sin(ph)
    w = (v - LIP_C) / (1 - LIP_C)
    r = ri * (1 - w)
    t = 1 - (r / ri) * (r / ri)
    return r, RHO - 0.05 * t * t


def core(q):
    return hermite(q) if q <= QR else lip_shape(q)[0]


def z_ratio(q):
    return lerp(C / A, 0.97, smooth(0.0, 0.62, q))


def pleat_w(q):
    return smooth(QN + 0.15, QR, q)


def drop_w(q):
    return smooth(QR - 0.6, QR + 0.02, q)


def flare_w(q):
    return smooth(QR - 0.55, QR, q)


def fold_w(q):
    return smooth(QR - 0.4, QR - 0.02, q)


def deform_w(q):
    return smooth(QN + 0.04, QR + LIP, q)


def profile(s):
    if s <= B:
        y = (B - s) / B
        g = math.sqrt(max(0.0, 1 - y * y))
        return A * g, C * g
    q = s - B
    r = core(q)
    return r, r * z_ratio(q)


def lobe_arc(th):
    c = 0.5 + 0.5 * math.cos((th - HEM["phase"]) * HEM["n"])
    return c * (2 - c)


def surf(s, th0):
    th = th0
    r = profile(s)
    q = s - B
    m, dy = 1.0, 0.0
    arc = lobe_arc(th0)
    y = B - s
    uf = 1.0
    if q > QR:
        ls = lip_shape(q)
        ri = hermite(QR) - RHO
        y = -QR - ls[1]
        t = clamp(ls[0] / ri, 0.0, 1.0)
        uf = t * t * (3 - 2 * t)
    m += HEM["pleat"] * pleat_w(q) * (arc - 0.55) * (0.35 + 0.65 * (0.5 + 0.5 * math.cos(th0)))
    m += HEM["flare"] * flare_w(q) * (0.8 + 0.2 * arc)
    dy -= HEM["drop"] * drop_w(q) * (arc - 0.45) * uf * (1 + HEM["lobeVar"] * math.cos(th))
    th += HEM["swirl"] * drop_w(q) * drop_w(q) * uf
    dy += HEM["backLift"] * drop_w(q) * ((0.5 - 0.5 * math.cos(th)) ** 1.6) * (0.4 + 0.6 * uf)
    return (math.sin(th) * r[0] * m, y + dy, math.cos(th) * r[1] * m)


def build_body():
    rings = [L * (0.5 - 0.5 * math.cos(math.pi * (i / NR))) * 0.55 + L * (i / NR) * 0.45 for i in range(NR + 1)]
    hs, ht = 1.6e-3, 1.5e-3
    a, b, c = surf(B, 0), surf(B + hs, 0), surf(B, ht)
    sign = -1.0 if v_cross(v_sub(b, a), v_sub(c, a))[2] < 0 else 1.0
    pos, nrm, uv, uv2, cols = [], [], [], [], []
    for i in range(NR + 1):
        s = rings[i]
        q = s - B
        for j in range(NS + 1):
            t = (j / NS) * math.pi * 2
            pos.append(surf(s, t))
            if i == 0:
                n = (0.0, 1.0, 0.0)
            elif i == NR:
                n = (0.0, -1.0, 0.0)
            else:
                sc = clamp(s, hs * 1.01, L - hs * 1.01)
                ds = v_sub(surf(sc + hs, t), surf(sc - hs, t))
                dt = v_sub(surf(sc, t + ht), surf(sc, t - ht))
                n = v_scale(v_norm(v_cross(ds, dt)), sign)
            nrm.append(n)
            fold = ((1 - lobe_arc(t)) ** 2.0) * fold_w(q) * (1 - smooth(QR, QR + LIP * 0.5, q))
            ow = lerp(1.0, 0.78, smooth(QR - 0.1, QR + LIP, q))
            uv.append((s / L, s))
            uv2.append((deform_w(q), ow))
            cols.append((fold, 0.0, 0.0, 1.0))
    cols_n = NS + 1
    idx = []
    for i in range(NR):
        for j in range(NS):
            a0 = i * cols_n + j
            b0, c0 = a0 + 1, a0 + cols_n
            d0 = c0 + 1
            idx += [a0, c0, b0, b0, c0, d0]
    fix_winding(pos, idx, nrm)
    return {"pos": pos, "nrm": nrm, "idx": idx, "uv": uv, "uv2": uv2, "color": cols}


def build_arm(mirror):
    g = stubby_arm(rings=30, segs=32, **ARM)
    uv, uv2 = [], []
    for t in g.ring_t:
        root = smooth(0.34, 0.68, t)
        uv.append((0.5 + 0.08 * t, 0.0))
        uv2.append((0.0, root * root * lerp(0.95, 0.66, smooth(0.34, 1.0, t))))
    pos, nrm = g.pos, g.nrm
    if mirror:  # left arm = right arm turned 180 deg about Y (as the study's rig)
        ry = m_rot_y(math.pi)
        pos = [m_point(ry, p) for p in pos]
        nrm = [m_point(ry, n) for n in nrm]
    return {"pos": [v_scale(p, RIG_SCALE) for p in pos], "nrm": nrm, "idx": g.idx, "uv": uv, "uv2": uv2,
            "color": [(0.0, 0.0, 0.0, 1.0)] * len(pos)}


# ---------------------------------------------------------------------------
# Head-surface projector (exact analytic head, cached yaw/pitch grid)
# ---------------------------------------------------------------------------


class HeadSurface:
    Y0, Y1, P0, P1, STEP = -0.8, 0.8, -0.62, 0.32, 0.01

    def __init__(self):
        self.ny = round((self.Y1 - self.Y0) / self.STEP) + 1
        self.np = round((self.P1 - self.P0) / self.STEP) + 1
        self.pts = [self._project(self._dir(self.Y0 + i * self.STEP, self.P0 + j * self.STEP))
                    for j in range(self.np) for i in range(self.ny)]
        self.nrm = []
        for j in range(self.np):
            for i in range(self.ny):
                n = v_norm(v_cross(v_sub(self._at(i + 1, j), self._at(i - 1, j)),
                                   v_sub(self._at(i, j + 1), self._at(i, j - 1))))
                if v_dot(n, self._at(i, j)) < 0:
                    n = v_scale(n, -1)
                self.nrm.append(n)

    @staticmethod
    def _dir(yaw, pitch):
        return (math.cos(pitch) * math.sin(yaw), math.sin(pitch), math.cos(pitch) * math.cos(yaw))

    @staticmethod
    def _inside(p):
        if p[1] > B:
            return False
        s = B - p[1]
        if s > B + QN + 0.2:
            return True
        rx, rz = profile(s)
        if rx < 1e-6:
            return False
        a, c = p[0] / rx, p[2] / rz
        return a * a + c * c <= 1

    def _project(self, d):
        lo, hi = 0.0, 1.2
        for _ in range(32):
            m = (lo + hi) * 0.5
            if self._inside((d[0] * m, d[1] * m, d[2] * m)):
                lo = m
            else:
                hi = m
        r = (lo + hi) * 0.5
        return (d[0] * r, d[1] * r, d[2] * r)

    def _at(self, i, j):
        i = clamp(i, 0, self.ny - 1)
        j = clamp(j, 0, self.np - 1)
        return self.pts[j * self.ny + i]

    def sample(self, yaw, pitch):
        fi = clamp((yaw - self.Y0) / self.STEP, 0, self.ny - 1.001)
        fj = clamp((pitch - self.P0) / self.STEP, 0, self.np - 1.001)
        i, j = int(fi), int(fj)
        wi, wj = fi - i, fj - j
        k00 = j * self.ny + i
        ks = (k00, k00 + 1, k00 + self.ny, k00 + self.ny + 1)
        ws = ((1 - wi) * (1 - wj), wi * (1 - wj), (1 - wi) * wj, wi * wj)
        p = tuple(sum(self.pts[k][c] * w for k, w in zip(ks, ws)) for c in range(3))
        n = v_norm(tuple(sum(self.nrm[k][c] * w for k, w in zip(ks, ws)) for c in range(3)))
        return p, n


# ---------------------------------------------------------------------------
# Flat-ink face templates (u right, v up, h out)
# ---------------------------------------------------------------------------
EYE = {"rx": 0.084, "ry": 0.116, "h": 0.0032, "lift": 0.0016}
EYE_TOP = EYE["h"] + EYE["lift"]
CATCH = (-0.031, 0.047)
MD = {"hw": 0.05, "depth": 0.05, "top": 0.006}
MD_TOP = 0.0028 + 0.0016


def ellipse(rx, ry, cx=0.0, cy=0.0):
    return lambda phi: (cx + math.cos(phi) * rx, cy + math.sin(phi) * ry)


def dome_template(boundary, center=(0.0, 0.0), rings=8, segs=40, height=0.01, rim_lift=0.003, skirt=0.012, prof=2):
    uvh = [(center[0], center[1], height + rim_lift)]
    out = [(0.0, 0.0, 1.0)]
    bnd = [boundary((j / segs) * math.pi * 2) for j in range(segs)]
    for k in range(1, rings + 1):
        rho = math.sin((k / rings) * math.pi * 0.5)
        h = height * math.sqrt(max(0.0, 1 - rho ** prof)) + rim_lift
        for b in bnd:
            uvh.append((center[0] + (b[0] - center[0]) * rho, center[1] + (b[1] - center[1]) * rho, h))
            out.append(((b[0] - center[0]) * rho, (b[1] - center[1]) * rho, 1.0))
    for b in bnd:
        uvh.append((b[0], b[1], -skirt))
        out.append((b[0] - center[0], b[1] - center[1], 0.0))

    def ring(k, j):
        return 1 + (k - 1) * segs + (j % segs)

    idx = []
    for j in range(segs):
        idx += [0, ring(1, j), ring(1, j + 1)]
    for k in range(1, rings):
        for j in range(segs):
            a, b2, c, d = ring(k, j), ring(k + 1, j), ring(k + 1, j + 1), ring(k, j + 1)
            idx += [a, b2, c, a, c, d]
    sk = 1 + rings * segs
    for j in range(segs):
        r0, r1 = ring(rings, j), ring(rings, j + 1)
        s0, s1 = sk + j, sk + ((j + 1) % segs)
        idx += [r0, s0, r1, r1, s0, s1]
    fix_winding(uvh, idx, out)
    return {"uvh": uvh, "idx": idx}


def ribbon_template(curve, samples=40, across=6, width=0.008, taper=0.55, lift=0.0022, bulge=0.0012, skirt=0.008):
    uvh, out, idx = [], [], []
    cols = across + 3
    for i in range(samples + 1):
        t = 0.002 + 0.996 * (0.5 - 0.5 * math.cos(math.pi * (i / samples)))
        c = curve(t)
        e = 1e-3
        c0, c1 = curve(max(0.0, t - e)), curve(min(1.0, t + e))
        tx, ty = c1[0] - c0[0], c1[1] - c0[1]
        tl = math.hypot(tx, ty) or 1.0
        tx, ty = tx / tl, ty / tl
        px, py = -ty, tx
        w = width * (max(math.sin(math.pi * t), 0.0) ** taper)
        uvh.append((c[0] - px * w, c[1] - py * w, -skirt))
        out.append((-px, -py, 0.0))
        for j in range(across + 1):
            x = -1 + (2 * j) / across
            uvh.append((c[0] + px * x * w, c[1] + py * x * w, lift + bulge * (1 - x * x)))
            out.append((0.0, 0.0, 1.0))
        uvh.append((c[0] + px * w, c[1] + py * w, -skirt))
        out.append((px, py, 0.0))
    for i in range(samples):
        for j in range(cols - 1):
            a = i * cols + j
            b2, c2 = a + 1, a + cols
            d = c2 + 1
            idx += [a, c2, b2, b2, c2, d]
    fix_winding(uvh, idx, out)
    return {"uvh": uvh, "idx": idx}


def seat(tpl, dh):
    tpl["uvh"] = [(u, v, h + dh if h > -1e-6 else h) for (u, v, h) in tpl["uvh"]]
    return tpl


def mouth_d_inside(u, v):
    top = MD["top"] + 1.6 * u * u
    e = (u / MD["hw"]) ** 2 + ((v - MD["top"]) / MD["depth"]) ** 2
    return e <= 1 and v <= top


def tongue_inside(u, v):
    return ((u / 0.026) ** 2 + ((v + 0.034) / 0.013) ** 2 <= 1
            and (u / MD["hw"]) ** 2 + ((v - MD["top"]) / MD["depth"]) ** 2 <= 0.62)


def build_templates():
    t = {}
    t["eye"] = dome_template(ellipse(EYE["rx"], EYE["ry"]), rings=10, segs=56, height=EYE["h"], rim_lift=EYE["lift"],
                             skirt=0.014, prof=6)
    t["catch"] = seat(dome_template(ellipse(0.0185, 0.021, CATCH[0], CATCH[1]), center=CATCH, rings=5, segs=28,
                                    height=0.0008, rim_lift=0.0009, skirt=0.003, prof=6), EYE_TOP)
    t["happyEye"] = ribbon_template(lambda s: ((s - 0.5) * 2 * 0.082, 0.05 * (1 - ((s - 0.5) * 2) ** 2) - 0.024),
                                    samples=48, across=8, width=0.033, taper=0.62, skirt=0.012)
    t["smile"] = ribbon_template(lambda s: ((s - 0.5) * 2 * 0.045, -0.019 * (1 - ((s - 0.5) * 2) ** 2) + 0.0075),
                                 samples=40, width=0.0145, taper=0.55, skirt=0.01)
    t["mouthO"] = dome_template(ellipse(0.047, 0.0565), rings=7, segs=44, height=0.0026, rim_lift=0.0016, skirt=0.012,
                                prof=6)
    d_b = boundary_from_inside(mouth_d_inside, (0.0, -0.016), 0.09, 72)
    t["mouthD"] = dome_template(d_b, center=(0.0, -0.016), rings=7, segs=72, height=0.0028, rim_lift=0.0016,
                                skirt=0.012, prof=6)
    t_b = boundary_from_inside(tongue_inside, (0.0, -0.033), 0.05, 40)
    t["tongue"] = seat(dome_template(t_b, center=(0.0, -0.033), rings=4, segs=40, height=0.0006, rim_lift=0.0008,
                                     skirt=0.003, prof=4), MD_TOP)
    return t


def wrap(head, tpl, f):
    """Wrap a template onto the head (study SpiritRig.wrap); returns body-space positions + normals,
    plus the body-space frame (origin, x=u tangent, y=v tangent, z=normal) at the scale pivot."""
    cr, sr = math.cos(f.get("rot", 0.0)), math.sin(f.get("rot", 0.0))
    ox, oy = f.get("ox", 0.0), f.get("oy", f.get("anchorV", 0.0))
    sx, sy = f.get("sx", 1.0), f.get("sy", 1.0)

    def mapped(u, v):
        u = (u - ox) * sx + ox
        v = (v - oy) * sy + oy
        uu, vv = u * cr - v * sr, u * sr + v * cr
        return head.sample(f["yaw"] + uu / A, f["pitch"] + vv / B)

    pos = []
    for (u, v, h) in tpl["uvh"]:
        p, n = mapped(u, v)
        pos.append((p[0] + n[0] * h, p[1] + n[1] * h, p[2] + n[2] * h))
    nrm = accumulate_normals(pos, tpl["idx"])
    origin, n0 = mapped(ox, oy)
    e = 0.004
    tu = v_sub(mapped(ox + e, oy)[0], mapped(ox - e, oy)[0])
    tu = v_norm(v_sub(tu, v_scale(n0, v_dot(tu, n0))))
    tv = v_cross(n0, tu)
    return pos, nrm, (origin, tu, tv, n0)


def to_local(frame, pos, nrm):
    """Body-space points -> scaled feature-local coordinates (frame axes, origin at the pivot)."""
    o, x, y, z = frame
    lp = [(v_dot(v_sub(p, o), x) * RIG_SCALE, v_dot(v_sub(p, o), y) * RIG_SCALE, v_dot(v_sub(p, o), z) * RIG_SCALE)
          for p in pos]
    ln = [(v_dot(n, x), v_dot(n, y), v_dot(n, z)) for n in nrm]
    return lp, ln


def frame_matrix(frame, rel_origin=(0.0, 0.0, 0.0), rel_axes=None):
    """Feature node matrix relative to its parent (parent origin `rel_origin` in body space)."""
    o, x, y, z = frame
    p = v_scale(v_sub(o, rel_origin), RIG_SCALE)
    if rel_axes is None:
        return m_from_basis(x, y, z, p)
    po, px, py, pz = rel_axes
    lo = v_scale(v_sub(o, po), RIG_SCALE)
    lo = (v_dot(lo, px), v_dot(lo, py), v_dot(lo, pz))

    def loc(a):
        return (v_dot(a, px), v_dot(a, py), v_dot(a, pz))

    return m_from_basis(loc(x), loc(y), loc(z), lo)


def face_feature(name, parent, head, tpl, f, color, rel=None):
    pos, nrm, frame = wrap(head, tpl, f)
    lp, ln = to_local(frame, pos, nrm)
    data = {"pos": lp, "nrm": ln, "idx": tpl["idx"], "color": [color] * len(lp), "uv2": [(0.0, 0.0)] * len(lp)}
    matrix = frame_matrix(frame, rel_axes=rel) if rel else frame_matrix(frame)
    ob = build_object(name, data, parent=parent, matrix=matrix, material="edo_spirit_ink")
    return ob, frame


def main():
    reset_scene()
    body = build_body()
    min_y = min(p[1] for p in body["pos"])

    def glb(p):
        return (p[0] * RIG_SCALE, (p[1] - min_y) * RIG_SCALE, p[2] * RIG_SCALE)

    root = empty("SpiritBase")
    root["rig_scale"] = RIG_SCALE
    root["rig_origin_y"] = min_y
    body["pos"] = [glb(p) for p in body["pos"]]
    build_object("Body", body, parent=root, material="edo_spirit_body")

    sh_x = profile(B + SHOULDER["q"])[0] * SHOULDER["xMul"]
    for name, side in (("Arm_R", 1.0), ("Arm_L", -1.0)):
        p = glb((sh_x * side, -SHOULDER["q"], SHOULDER["z"]))
        build_object(name, build_arm(side < 0), parent=root, matrix=m_translate(p), material="edo_spirit_body")

    head = HeadSurface()
    tpl = build_templates()
    face = empty("Face", glb((0.0, 0.0, 0.0)), root)
    ink = tuple(hex_rgb("#221a38")) + (0.9,)
    white = (1.0, 1.0, 1.0, 1.0)
    coral = tuple(hex_rgb("#e9928a")) + (0.8,)
    anchor = -0.32 * EYE["ry"]
    for name, side in (("R", 1.0), ("L", -1.0)):
        f = {"yaw": side * FACE["eyeYaw"], "pitch": FACE["eyePitch"], "anchorV": anchor}
        eye, frame = face_feature("Eye_" + name, face, head, tpl["eye"], f, ink)
        face_feature("Eye_%s_Highlight" % name, eye, head, tpl["catch"], f, white, rel=frame)
        hf = {"yaw": side * FACE["eyeYaw"], "pitch": FACE["eyePitch"] + 0.02, "rot": -side * 0.1}
        face_feature("HappyEye_" + name, face, head, tpl["happyEye"], hf, ink)
    mp = FACE["mouthPitch"]
    face_feature("Mouth_Smile", face, head, tpl["smile"], {"yaw": 0.0, "pitch": mp}, ink)
    face_feature("Mouth_O", face, head, tpl["mouthO"], {"yaw": 0.0, "pitch": mp - 0.012}, ink)
    md = {"yaw": 0.0, "pitch": mp + 0.012, "sx": 1.45, "sy": 1.45, "anchorV": MD["top"]}
    mouth, frame = face_feature("Mouth_Happy", face, head, tpl["mouthD"], md, ink)
    face_feature("Mouth_Happy_Coral", mouth, head, tpl["tongue"], md, coral, rel=frame)
    empty("Anchor_Hat", glb((0.0, B, 0.0)), root)
    # rest-pose hem lobe tips that shed motes (study: SpiritRig.emitterPoints, s = B + qr + 0.02)
    for i in range(HEM["n"]):
        th = HEM["phase"] + (i / HEM["n"]) * math.pi * 2
        empty("Anchor_HemTip_%d" % (i + 1), glb(surf(B + QR + 0.02, th)), root)
    print("[edo] spirit rig_scale=%.3f rig_origin_y=%.5f height=%.4f shoulder_x=%.4f"
          % (RIG_SCALE, min_y, (B - min_y) * RIG_SCALE, sh_x))
    export_glb(out_path("assets/models/spirit_base.glb"))


if __name__ == "__main__":
    main()

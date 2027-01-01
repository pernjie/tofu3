"""Imps (stall helpers) -> assets/models/imp_base.glb + assets/models/imp_prop_<id>.glb

Every Imp is the same small round creature floating over its stall's roof (src/street3d/street_imp.gd):
a soft round body that narrows underneath into a little curled drip (it floats, no legs), two tiny
horn nubs (a dokkaebi nod), stubby arms and a sly, impish face. Imps differ only by body colour and
the prop in their right hand, both data ("visual" in data/imps/*.json); the props are built here too,
one glb each (IMP_PROPS).

The body, horns and arms use the guests' spirit channel layout and shaders (edo_toon spirit mode with
the arm finish: no cloak billow), so the Imp takes the guests' soft terminator, self-lit glow, cool rim
and plum ink, in a gradient of its own body colour:
  UV   x = gradient t (crown 0 -> drip tip 1; the horns sit at the deep end), y = 0
  UV2  x = 0 (no deform), y = ink weight (0 where horns and arms sink into the body)
Face shells: flat ink (COLOR_0 = ink #221a38 / white / cream / coral, a = emissive), wrapped flush on the
body like the guests' (build_spirit.py templates). Each expression is a set of shells that
StreetImp shows, hides, slides (gaze) and scales (blink, narrowing), as SpiritRig does.
Props: the stall channel layout (COLOR_0 rgb + emissive, UV2 = (material code, ink weight)), as the
guests' hand props (build_props.py), in the stalls' toon finish and sumi ink.

Body units: body centre at the origin, +Y up, face toward +Z; glb = body units * RIG_SCALE (the
guests' scale, so the ink weight matches theirs), origin = the body centre (it floats; there is no
floor contact). Exported as glTF extras on ImpBase: rig_scale, radius (glb half-width), bottom (glb
height of the drip tip below the origin).

Node layout (imp_base.glb):
  ImpBase
    Body                              body + drip
    Horns                             both horn nubs
    Arm_R (+X), Arm_L (-X)            origin at the shoulder hinge, rest = straight out
      Anchor_Hand_R (under Arm_R)     the grip in the right hand, for the prop
    Face (body centre)                rotate for gaze
      Eye_R, Eye_L (+ *_Highlight)    sly open eyes, upper lid cut flat and slanted (origin = blink pivot)
      WideEye_R, WideEye_L (+ *_Highlight)   round, wide open (calling out)
      SmugEye_R, SmugEye_L            ^ arcs (a wink or a smug squint)
      DroopEye_R, DroopEye_L          half-lidded, outer corners down (bored)
      Brow_R, Brow_L                  short thick strokes (origin = their middle; rotate to tilt)
      Mouth_Smirk (+ Mouth_Smirk_Fang)   lopsided smirk with one fang (its ink rim is part of the smirk)
      Mouth_Grin (+ Mouth_Grin_Teeth)    wide crescent grin
      Mouth_Shout (+ Mouth_Shout_Tongue, Mouth_Shout_Fang)   open, calling out
      Mouth_Pout                      a small sulky frown, off to one side

Node layout (imp_prop_<id>.glb): Prop_<Id> (origin = the grip, built pointing up +Y)
  Spin                                turned about its Y when the Imp twirls the prop (calling)
    <parts>                           meshes
    Swing_N                           pivots that hang loose (+X points away from the stick): flung
                                      out as Spin turns fast (the pellet drum's beads)

Run: blender --background --factory-startup --python tools/blender/build_imp.py [-- --out-dir=DIR]
     [-- --only=base|pellet_drum]
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import build_spirit as bs  # noqa: E402
from edo_geo import (  # noqa: E402
    MAT,
    Kit,
    accumulate_normals,
    boundary_from_inside,
    build_object,
    clamp,
    col,
    empty,
    export_glb,
    hex_rgb,
    kit_object,
    lerp,
    loft,
    m_chain,
    m_from_basis,
    m_point,
    m_rot_x,
    m_rot_y,
    m_translate,
    out_path,
    reset_scene,
    smooth,
    stubby_arm,
    superellipsoid,
    v_add,
    v_cross,
    v_dot,
    v_norm,
    v_scale,
    v_sub,
)
from edo_stall_kit import PAL  # noqa: E402

RIG_SCALE = 0.66
INK = tuple(hex_rgb("#221a38")) + (0.9,)
WHITE = (1.0, 1.0, 1.0, 1.0)
CREAM = tuple(hex_rgb("#fff4de")) + (0.85,)
CORAL = tuple(hex_rgb("#e9928a")) + (0.8,)

# ---------------------------------------------------------------------------
# Body: an ellipsoid that narrows underneath into a soft drip curling back (body units)
# ---------------------------------------------------------------------------
BODY = {
    # nearly a sphere above the drip, so face shells slid round the centre for the gaze (and brows
    # raised or lowered) stay on the surface
    "rx": 0.62, "ry": 0.6, "rz": 0.62,
    "drip": 0.17,  # how far the drip hangs below the ellipsoid
    "drip_from": 0.55,  # where along the body (crown 0 .. tip 1) it starts to narrow
    "narrow": 0.42,  # how much it narrows toward the tip
    "curl": 0.2,  # the tip curls back (-Z) ...
    "flick": 0.05,  # ... and a touch to the side (+X)
}
NR, NS = 96, 72


def _drip_w(t):
    return smooth(BODY["drip_from"], 1.0, t)


def body_frame(t):
    w = _drip_w(t)
    y = BODY["ry"] * math.cos(math.pi * t) - BODY["drip"] * w * w
    return {"p": (BODY["flick"] * w ** 3, y, -BODY["curl"] * w ** 3), "X": (1.0, 0.0, 0.0), "Z": (0.0, 0.0, 1.0),
            "T": (0.0, -1.0, 0.0)}


def body_radius(t):
    k = math.sin(math.pi * t) * (1.0 - BODY["narrow"] * _drip_w(t))
    return (BODY["rx"] * k, BODY["rz"] * k)


def body_y(t):
    return body_frame(t)["p"][1]


def _t_at(y):
    """The body parameter at height y (y falls monotonically from crown to tip)."""
    lo, hi = 0.0, 1.0
    for _ in range(40):
        m = (lo + hi) * 0.5
        if body_y(m) > y:
            lo = m
        else:
            hi = m
    return (lo + hi) * 0.5


def body_field(p):
    """< 0 inside the body, > 0 outside (not a distance; only its sign and gradient are used)."""
    top, bottom = body_y(0.0), body_y(1.0)
    if p[1] >= top or p[1] <= bottom:
        return 1.0
    t = _t_at(p[1])
    f, r = body_frame(t), body_radius(t)
    if min(r) < 1e-6:
        return 1.0
    a, c = (p[0] - f["p"][0]) / r[0], (p[2] - f["p"][2]) / r[1]
    return a * a + c * c - 1.0


def body_point(yaw, pitch, origin=(0.0, 0.0, 0.0)):
    """Point and outward normal on the body surface along a ray from `origin`."""
    d = (math.cos(pitch) * math.sin(yaw), math.sin(pitch), math.cos(pitch) * math.cos(yaw))
    lo, hi = 0.0, 1.4
    for _ in range(40):
        m = (lo + hi) * 0.5
        if body_field(v_add(origin, v_scale(d, m))) < 0.0:
            lo = m
        else:
            hi = m
    p = v_add(origin, v_scale(d, (lo + hi) * 0.5))
    e = 1e-4
    g = tuple((body_field(v_add(p, tuple(e if k == j else 0.0 for k in range(3))))
               - body_field(v_sub(p, tuple(e if k == j else 0.0 for k in range(3))))) for j in range(3))
    return p, v_norm(g)


def build_body():
    rings = [0.5 - 0.5 * math.cos(math.pi * i / NR) for i in range(NR + 1)]
    g = loft(rings, NS, body_frame, body_radius, smooth_normals=True)
    pos = [v_scale(p, RIG_SCALE) for p in g.pos]
    return {"pos": pos, "nrm": g.nrm, "idx": g.idx, "uv": [(t, 0.0) for t in g.ring_t],
            "uv2": [(0.0, 1.0)] * len(pos), "color": [(0.0, 0.0, 0.0, 1.0)] * len(pos)}


# ---------------------------------------------------------------------------
# Horn nubs and arms (the same spirit channels; horns in the deep end of the gradient)
# ---------------------------------------------------------------------------
HORN = {"yaw": 0.46, "pitch": 1.06, "lean": 0.5, "back": -0.05, "sink": 0.06, "h": 0.14, "r": 0.066, "curl": 0.04}
SHOULDER = {"pitch": -0.2, "yaw_in": 0.18, "z": 0.05}  # on the body's side, a little below the equator
ARM = {"length": 0.4, "radius": 0.118, "pivot": 0.08, "flatten": 0.9, "droop": 0.025}


def horn_geom(side):
    root, n = body_point(side * HORN["yaw"], HORN["pitch"])
    axis = v_norm((side * HORN["lean"], 1.0, HORN["back"]))
    xa = v_norm(v_cross(axis, (0.0, 0.0, 1.0)))
    za = v_cross(xa, axis)
    base = v_sub(root, v_scale(axis, HORN["sink"]))
    h = HORN["h"] + HORN["sink"]

    def frame_at(t):
        p = v_add(base, v_scale(axis, t * h))
        p = v_add(p, v_scale(xa, -side * HORN["curl"] * t * t * h))  # tips turn back in a little
        return {"p": p, "X": xa, "Z": za, "T": axis}

    def radius_at(t):
        r = HORN["r"] * (1.0 - 0.72 * t ** 0.9)
        if t > 0.82:
            r *= math.sqrt(max(0.0, 1.0 - ((t - 0.82) / 0.18) ** 2))
        return (r, r)

    rings = [0.5 - 0.5 * math.cos(math.pi * i / 28) for i in range(29)]
    g = loft(rings, 24, frame_at, radius_at, smooth_normals=True)
    return g, g.ring_t


def build_horns():
    pos, nrm, idx, uv, uv2 = [], [], [], [], []
    for side in (1.0, -1.0):
        g, ts = horn_geom(side)
        vo = len(pos)
        pos += [v_scale(p, RIG_SCALE) for p in g.pos]
        nrm += g.nrm
        idx += [i + vo for i in g.idx]
        uv += [(lerp(0.78, 1.0, t), 0.0) for t in ts]
        uv2 += [(0.0, smooth(0.18, 0.36, t)) for t in ts]  # no ink where the root sinks in
    return {"pos": pos, "nrm": nrm, "idx": idx, "uv": uv, "uv2": uv2, "color": [(0.0, 0.0, 0.0, 1.0)] * len(pos)}


def shoulder_point(side):
    p, _ = body_point(side * (math.pi * 0.5 - SHOULDER["yaw_in"]), SHOULDER["pitch"])
    return (p[0] * 0.93, p[1], SHOULDER["z"])


def build_arm(mirror):
    g = stubby_arm(rings=24, segs=24, **ARM)
    uv, uv2 = [], []
    for t in g.ring_t:
        root = smooth(0.34, 0.68, t)
        uv.append((0.45 + 0.1 * t, 0.0))
        uv2.append((0.0, root * root))
    pos, nrm = g.pos, g.nrm
    if mirror:  # left arm = right arm turned 180 deg about Y (as the guests')
        ry = m_rot_y(math.pi)
        pos = [m_point(ry, p) for p in pos]
        nrm = [m_point(ry, n) for n in nrm]
    return {"pos": [v_scale(p, RIG_SCALE) for p in pos], "nrm": nrm, "idx": g.idx, "uv": uv, "uv2": uv2,
            "color": [(0.0, 0.0, 0.0, 1.0)] * len(pos)}


# the grip: in the middle of the stubby hand, one tip radius in from its end (Arm_R space, body units)
HAND_GRIP = (ARM["length"] - ARM["pivot"] - ARM["radius"] * 0.9, -ARM["droop"], 0.0)

# ---------------------------------------------------------------------------
# Face shells (u right, v up, h out; body units on the surface)
# ---------------------------------------------------------------------------
FACE_R = (BODY["rx"], BODY["ry"])  # radii that turn template units into yaw / pitch
FACE = {"eyeYaw": 0.31, "eyePitch": 0.1, "browLift": 0.172, "mouthPitch": -0.24}
EYE = {"rx": 0.106, "ry": 0.118, "lid": 0.038, "slant": 0.5}  # lid: height of the cut at the eye's middle
WIDE = {"rx": 0.1, "ry": 0.13}
DROOP = {"rx": 0.104, "ry": 0.108, "lid": 0.004, "slant": -0.1}
SMIRK = {"x0": -0.11, "x1": 0.13, "base": -0.024, "bow": 2.2, "tilt": 0.22, "line": 0.026}
GRIN = {"hw": 0.13, "top": 0.018, "bow": 2.0, "depth": 0.07}
SHOUT = {"rx": 0.118, "ry": 0.104, "top": 0.03}
FANG = {"x": 0.048, "hw": 0.024, "len": 0.054, "rim": 0.011}


def _lid_eye(shape, side):
    """An eye oval with its upper lid cut straight across at a slant (+ slant = inner corner low).
    side: +1 the right eye (+u points away from the nose), -1 the left."""
    def inside(u, v):
        x = u * side  # + away from the nose
        return (u / shape["rx"]) ** 2 + (v / shape["ry"]) ** 2 <= 1.0 and v <= shape["lid"] + shape["slant"] * x
    return inside


def _dome(inside, center, max_r, h=0.0032, lift=0.0016, skirt=0.012, segs=64, rings=8, prof=6):
    return bs.dome_template(boundary_from_inside(inside, center, max_r, segs), center=center, rings=rings, segs=segs,
                            height=h, rim_lift=lift, skirt=skirt, prof=prof)


def _smirk_v(x):
    s = SMIRK
    return s["base"] + s["bow"] * x * x + s["tilt"] * x


def build_templates():
    t = {}
    for name, side in (("R", 1.0), ("L", -1.0)):
        e, d = EYE, DROOP
        t["eye_" + name] = _dome(_lid_eye(e, side), (0.0, -0.03), 0.14)
        # the catchlight sits high on the outer side, under the lid
        cu, cv = side * 0.03, 0.0
        t["catch_" + name] = bs.seat(bs.dome_template(bs.ellipse(0.02, 0.022, cu, cv), center=(cu, cv), rings=5,
                                                      segs=28, height=0.0008, rim_lift=0.0009, skirt=0.003, prof=6),
                                     e_top())
        t["wide_catch_" + name] = bs.seat(bs.dome_template(bs.ellipse(0.022, 0.025, cu, 0.03), center=(cu, 0.03),
                                                           rings=5, segs=28, height=0.0008, rim_lift=0.0009,
                                                           skirt=0.003, prof=6), e_top())
        t["droop_" + name] = _dome(_lid_eye(d, side), (0.0, -0.04), 0.13)
        # a brow: a short thick stroke, its inner end lower (the rig tilts it further)
        t["brow_" + name] = bs.ribbon_template(
            lambda s, sd=side: (sd * (s - 0.5) * 2 * 0.08, -0.012 * ((s - 0.5) * 2) ** 2 + 0.006),
            samples=28, across=6, width=0.029, taper=0.32, skirt=0.01)
    t["wide"] = bs.dome_template(bs.ellipse(WIDE["rx"], WIDE["ry"]), rings=10, segs=56, height=0.0032, rim_lift=0.0016,
                                 skirt=0.014, prof=6)
    t["smug"] = bs.ribbon_template(lambda s: ((s - 0.5) * 2 * 0.088, 0.05 * (1 - ((s - 0.5) * 2) ** 2) - 0.022),
                                   samples=40, across=8, width=0.034, taper=0.6, skirt=0.012)
    s = SMIRK
    # one fang hanging from the lip on the raised side: cream, rimmed in the lip's ink so it reads on
    # the pale body (the rim is part of the smirk's shell, the fang sits on it)
    fx, ft = FANG["x"], _smirk_v(FANG["x"])
    lip = bs.ribbon_template(lambda k: (lerp(s["x0"], s["x1"], k), _smirk_v(lerp(s["x0"], s["x1"], k))),
                             samples=48, across=6, width=s["line"], taper=0.42, skirt=0.01)
    t["smirk"] = _merged(lip, _dome(_fang(fx, ft, FANG["rim"]), (fx, ft - 0.02), 0.08, h=0.0014, lift=0.0008,
                                    segs=40, rings=4, prof=3))
    t["fang"] = bs.seat(_dome(_fang(fx, ft - 0.004, 0.0), (fx, ft - 0.02), 0.07, h=0.0006, lift=0.0008, skirt=0.003,
                              segs=40, rings=4, prof=3), 0.0022 + 0.0012)
    g = GRIN

    def grin_top(u):
        return g["top"] + g["bow"] * u * u

    def grin_inside(u, v):
        if abs(u) > g["hw"]:
            return False
        return grin_top(u) - g["depth"] * (1.0 - (u / g["hw"]) ** 2) ** 0.8 <= v <= grin_top(u)
    t["grin"] = _dome(grin_inside, (0.0, g["top"] - g["depth"] * 0.4), 0.2, h=0.0028, segs=96)

    def teeth_inside(u, v):
        return abs(u) <= g["hw"] * 0.78 and grin_top(u) - 0.028 <= v <= grin_top(u) - 0.008
    t["teeth"] = bs.seat(_dome(teeth_inside, (0.0, g["top"] - 0.018), 0.16, h=0.0006, lift=0.0008, skirt=0.003,
                               segs=96, rings=3, prof=4), 0.0028 + 0.0016)
    sh = SHOUT

    cy = -0.025  # the open mouth's middle

    def shout_top(u):
        return sh["top"] + 1.2 * u * u

    def shout_inside(u, v):
        return (u / sh["rx"]) ** 2 + ((v - cy) / sh["ry"]) ** 2 <= 1.0 and v <= shout_top(u)
    t["shout"] = _dome(shout_inside, (0.0, cy), 0.16, h=0.0028, segs=72)
    tc = cy - sh["ry"] * 0.6

    def tongue_inside(u, v):  # the tongue fills the bottom of the mouth, inset from its rim
        in_mouth = shout_inside(u * 1.12, cy + (v - cy) * 1.08)
        return in_mouth and (u / (sh["rx"] * 0.5)) ** 2 + ((v - tc) / (sh["ry"] * 0.28)) ** 2 <= 1.0
    t["tongue"] = bs.seat(_dome(tongue_inside, (0.0, tc), 0.09, h=0.0006, lift=0.0008, skirt=0.003, segs=40,
                                rings=4, prof=4), 0.0028 + 0.0016)
    sx = sh["rx"] * 0.34
    t["shout_fang"] = bs.seat(_dome(_fang(sx, shout_top(sx) - 0.002, 0.0), (sx, shout_top(sx) - 0.02), 0.07, h=0.0006,
                                    lift=0.0008, skirt=0.003, segs=40, rings=4, prof=3), 0.0028 + 0.0016)
    t["pout"] = bs.ribbon_template(lambda k: ((k - 0.5) * 2 * 0.07, 0.022 * (1 - ((k - 0.5) * 2) ** 2)
                                              - 0.01 * (k - 0.5)), samples=32, across=6, width=0.024, taper=0.5,
                                   skirt=0.01)
    return t


def _fang(x0, top, rim):
    """A fang hanging from `top` at u = x0 (rim: grown by this much all round, for its ink rim)."""
    def inside(u, v):
        k = clamp((top - v) / FANG["len"], 0.0, 1.0)
        return top - FANG["len"] - rim <= v <= top + rim and abs(u - x0) <= FANG["hw"] * (1.0 - k) ** 0.9 + rim
    return inside


def _merged(a, b):
    """Two templates as one shell (one colour, one node)."""
    n = len(a["uvh"])
    return {"uvh": a["uvh"] + b["uvh"], "idx": a["idx"] + [i + n for i in b["idx"]]}


def e_top():
    return 0.0032 + 0.0016


def wrap(tpl, f):
    """Wrap a template onto the body (as build_spirit.wrap): body-space positions + normals, plus the
    body-space frame (origin, x = u tangent, y = v tangent, z = normal) at the pivot."""
    cr, sr = math.cos(f.get("rot", 0.0)), math.sin(f.get("rot", 0.0))
    ox, oy = f.get("ox", 0.0), f.get("oy", 0.0)

    def mapped(u, v):
        uu, vv = u * cr - v * sr, u * sr + v * cr
        return body_point(f["yaw"] + uu / FACE_R[0], f["pitch"] + vv / FACE_R[1])

    pos = []
    for (u, v, h) in tpl["uvh"]:
        p, n = mapped(u, v)
        pos.append(v_add(p, v_scale(n, h)))
    nrm = accumulate_normals(pos, tpl["idx"])
    origin, n0 = mapped(ox, oy)
    e = 0.004
    tu = v_sub(mapped(ox + e, oy)[0], mapped(ox - e, oy)[0])
    tu = v_norm(v_sub(tu, v_scale(n0, v_dot(tu, n0))))
    return pos, nrm, (origin, tu, v_cross(n0, tu), n0)


def frame_matrix(frame, rel=None):
    o, x, y, z = frame
    if rel is None:
        return m_from_basis(x, y, z, v_scale(o, RIG_SCALE))
    po, px, py, pz = rel

    def loc(a):
        return (v_dot(a, px), v_dot(a, py), v_dot(a, pz))

    return m_from_basis(loc(x), loc(y), loc(z), loc(v_scale(v_sub(o, po), RIG_SCALE)))


def face_feature(name, parent, tpl, f, color, rel=None):
    pos, nrm, frame = wrap(tpl, f)
    o, x, y, z = frame
    lp = [tuple(v_dot(v_sub(p, o), a) * RIG_SCALE for a in (x, y, z)) for p in pos]
    ln = [(v_dot(n, x), v_dot(n, y), v_dot(n, z)) for n in nrm]
    data = {"pos": lp, "nrm": ln, "idx": tpl["idx"], "color": [color] * len(lp), "uv2": [(0.0, 0.0)] * len(lp)}
    ob = build_object(name, data, parent=parent, matrix=frame_matrix(frame, rel), material="edo_spirit_ink")
    return ob, frame


def build_face(root):
    tpl = build_templates()
    face = empty("Face", (0.0, 0.0, 0.0), root)
    ey, ep = FACE["eyeYaw"], FACE["eyePitch"]
    for name, side in (("R", 1.0), ("L", -1.0)):
        f = {"yaw": side * ey, "pitch": ep, "oy": -0.35 * EYE["ry"]}
        eye, frame = face_feature("Eye_" + name, face, tpl["eye_" + name], f, INK)
        face_feature("Eye_%s_Highlight" % name, eye, tpl["catch_" + name], f, WHITE, rel=frame)
        wide, frame = face_feature("WideEye_" + name, face, tpl["wide"], f, INK)
        face_feature("WideEye_%s_Highlight" % name, wide, tpl["wide_catch_" + name], f, WHITE, rel=frame)
        face_feature("SmugEye_" + name, face, tpl["smug"], {"yaw": side * ey, "pitch": ep, "rot": -side * 0.14}, INK)
        face_feature("DroopEye_" + name, face, tpl["droop_" + name], {"yaw": side * ey, "pitch": ep - 0.03}, INK)
        bp = ep + FACE["browLift"] / FACE_R[1] * 1.0
        face_feature("Brow_" + name, face, tpl["brow_" + name],
                     {"yaw": side * (ey + 0.02), "pitch": bp, "rot": side * 0.32}, INK)
    mp = FACE["mouthPitch"]
    smirk, frame = face_feature("Mouth_Smirk", face, tpl["smirk"], {"yaw": 0.02, "pitch": mp}, INK)
    face_feature("Mouth_Smirk_Fang", smirk, tpl["fang"], {"yaw": 0.02, "pitch": mp}, CREAM, rel=frame)
    grin, frame = face_feature("Mouth_Grin", face, tpl["grin"], {"yaw": 0.0, "pitch": mp + 0.02, "rot": 0.06}, INK)
    face_feature("Mouth_Grin_Teeth", grin, tpl["teeth"], {"yaw": 0.0, "pitch": mp + 0.02, "rot": 0.06}, CREAM,
                 rel=frame)
    sf = {"yaw": 0.0, "pitch": mp - 0.03, "oy": SHOUT["top"]}
    shout, frame = face_feature("Mouth_Shout", face, tpl["shout"], sf, INK)
    face_feature("Mouth_Shout_Tongue", shout, tpl["tongue"], sf, CORAL, rel=frame)
    face_feature("Mouth_Shout_Fang", shout, tpl["shout_fang"], sf, CREAM, rel=frame)
    face_feature("Mouth_Pout", face, tpl["pout"], {"yaw": -0.06, "pitch": mp - 0.01, "rot": 0.12}, INK)


def build_base():
    reset_scene()
    root = empty("ImpBase")
    root["rig_scale"] = RIG_SCALE
    root["radius"] = BODY["rx"] * RIG_SCALE
    root["bottom"] = -body_y(1.0) * RIG_SCALE
    build_object("Body", build_body(), parent=root, material="edo_spirit_body")
    build_object("Horns", build_horns(), parent=root, material="edo_spirit_body")
    for name, side in (("Arm_R", 1.0), ("Arm_L", -1.0)):
        arm = build_object(name, build_arm(side < 0), parent=root,
                           matrix=m_translate(v_scale(shoulder_point(side), RIG_SCALE)), material="edo_spirit_body")
        if side > 0:
            empty("Anchor_Hand_R", v_scale(HAND_GRIP, RIG_SCALE), arm)
    build_face(root)
    print("[edo] imp radius=%.4f bottom=%.4f top=%.4f" % (BODY["rx"] * RIG_SCALE, -body_y(1.0) * RIG_SCALE,
                                                        body_y(0.0) * RIG_SCALE))
    export_glb(os.path.join(out_dir(), "imp_base.glb"))


# ---------------------------------------------------------------------------
# Props (glb units, origin = the grip, pointing up +Y)
# ---------------------------------------------------------------------------
# 拨浪鼓, the pellet drum a street peddler twirls to call customers: a small two-faced drum of red
# lacquer on a stick, with a bead on a string at each side that strikes the heads as it turns.
DRUM = {"stick": 0.2, "r": 0.105, "depth": 0.06, "string": 0.075, "bead": 0.022}


def pellet_drum(root):
    d = DRUM
    spin = empty("Spin", (0.0, 0.0, 0.0), root)
    k = Kit()
    wood, gold, lacquer = PAL["cedarMid"], PAL["gold"], PAL["crimson"]
    hide = col("#f6e3bd", 0.35)
    cy = d["stick"] + d["r"]
    # the handle: a turned stick with a knob at the foot and a gold ferrule under the drum
    k.tube([(0.0, -0.05, 0.0), (0.0, d["stick"] + 0.02, 0.0)], wood, rx=0.014, segs=10, ow=0.6)
    k.sphere((0.0, -0.055, 0.0), 0.02, wood, ow=0.6)
    k.tube([(0.0, d["stick"] - 0.03, 0.0), (0.0, d["stick"] + 0.004, 0.0)], gold, rx=0.018, segs=10,
           mat=MAT["gold"], ow=0.5)
    # the drum: a lacquer shell (axis along Z, heads to the front and back), gold bands at both rims,
    # pale hide heads lit faintly from within like lantern paper, a red dot painted on each
    face_on = m_rot_x(math.pi * 0.5)
    shell = [(d["r"] * 0.97, -d["depth"] * 0.5), (d["r"], -d["depth"] * 0.3), (d["r"], d["depth"] * 0.3),
             (d["r"] * 0.97, d["depth"] * 0.5)]
    k.lathe(shell, None, lacquer, matrix=m_chain(m_translate((0.0, cy, 0.0)), face_on), segs=32, ow=0.8)
    for sz in (-1.0, 1.0):
        band = [(d["r"] * 0.95, -0.006), (d["r"] * 1.03, -0.004), (d["r"] * 1.03, 0.004), (d["r"] * 0.95, 0.006)]
        k.lathe(band, None, gold, matrix=m_chain(m_translate((0.0, cy, sz * d["depth"] * 0.47)), face_on), segs=32,
                mat=MAT["gold"], ow=0.5)
        k.add(superellipsoid(d["r"] * 0.93, d["r"] * 0.93, 0.004, 1, 1, 32, 6),
              m_translate((0.0, cy, sz * d["depth"] * 0.48)), hide, mat=MAT["paper"], ow=0.0)
        k.add(superellipsoid(d["r"] * 0.3, d["r"] * 0.3, 0.003, 1, 1, 20, 4),
              m_translate((0.0, cy, sz * d["depth"] * 0.5)), lacquer, ow=0.0)
    k.sphere((0.0, cy + d["r"] + 0.012, 0.0), 0.02, gold, mat=MAT["gold"], ow=0.5)
    kit_object("Drum", k, parent=spin)
    # the beads: each on a string from a pin at the drum's side, hanging down at rest
    for i, side in enumerate((1.0, -1.0)):
        swing = empty("Swing_%d" % (i + 1), parent=spin,
                      matrix=m_chain(m_translate((side * (d["r"] + 0.004), cy, 0.0)),
                                     m_rot_y(0.0 if side > 0 else math.pi)))
        b = Kit()
        b.tube([(0.0, 0.0, 0.0), (0.0, -d["string"], 0.0)], PAL["cream"], rx=0.0035, segs=5, ow=0.0)
        b.sphere((0.0, -d["string"] - d["bead"] * 0.6, 0.0), d["bead"], gold, mat=MAT["gold"], ow=0.7)
        kit_object("Bead_%d" % (i + 1), b, parent=swing)



IMP_PROPS = {"pellet_drum": pellet_drum}


def build_prop(name):
    reset_scene()
    root = empty("Prop_" + "".join(w.capitalize() for w in name.split("_")))
    IMP_PROPS[name](root)
    export_glb(os.path.join(out_dir(), "imp_prop_%s.glb" % name))
    print("[edo] imp_prop_%s.glb" % name)


def out_dir():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for a in argv:
        if a.startswith("--out-dir="):
            return os.path.abspath(a[len("--out-dir="):])
    return os.path.dirname(out_path("assets/models/x.glb"))


def only():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    return [a[len("--only="):] for a in argv if a.startswith("--only=")]


def main():
    wanted = only()
    if not wanted or "base" in wanted:
        build_base()
    for name in IMP_PROPS:
        if not wanted or name in wanted:
            build_prop(name)


if __name__ == "__main__":
    main()

"""Build the shared boss body (assets/models/boss_base.glb): the legends who visit the market.

Guests are small wandering spirits; the bosses (the Tengu, the Monkey King) are the legends those
spirits tell stories about. A legend keeps the guests' style (the same head and ink face, painted
shading, ink line and floating spirit hem, so it still floats like everyone else) on a body of its
own: a neck under the head, broad shoulders, a longer robe, wide kimono sleeves with real hands
that grip its props, and a fierce face (glaring eyes under heavy brows).

It is the spirit rig with a different form: build_spirit's head and hem functions run with the
boss's profile, so the cloak shader, blink, gaze and expressions all work unchanged. The rig
constants that differ (origin, shoulders, hand grip, hem tip) are exported as glTF extras on
SpiritBase; SpiritRig reads them from there.

Run: /opt/tools/bpyenv/bin/python tools/blender/build_boss.py
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import build_spirit as bs  # noqa: E402
from edo_geo import (  # noqa: E402
    build_object,
    empty,
    export_glb,
    hex_rgb,
    loft,
    m_point,
    m_rot_y,
    m_translate,
    out_path,
    reset_scene,
    smooth,
    superellipsoid,
    v_add,
    v_scale,
)

# ---------------------------------------------------------------------------
# The boss form: the spirit's head down to its jaw (so the face sits exactly as on a guest), then
# a neck, shoulders broader than the head, and a robe a third longer than the guest's shroud
# that flares to the same lobed, floating hem.
# ---------------------------------------------------------------------------
QR = 1.62
KEYS = [(0.0, 0.69, 0.0), (0.4, 0.632, -0.3), (0.58, 0.57, 0.1), (0.8, 0.78, 0.2), (1.22, 0.73, 0.02),
        (QR, 0.88, 0.55)]
SHOULDER = {"q": 0.8, "xMul": 0.92, "z": 0.02}
HEM_TIP_S = bs.B + QR + 0.02


_SAVED = {}


def use_boss_form():
    for k in ("QR", "L", "KEYS", "SHOULDER", "deform_w"):
        _SAVED.setdefault(k, getattr(bs, k))
    bs.QR = QR
    bs.L = bs.B + QR + bs.LIP
    bs.KEYS = KEYS
    bs.SHOULDER = SHOULDER
    bs.deform_w = boss_deform_w


def boss_deform_w(q):
    """Cloak weight (UV2.x: the billow and the lantern glow of the hem): the guest's runs from the
    neck down; a legend's robe stays solid and only its lower part floats and glows."""
    return smooth(QR - 0.55, QR + bs.LIP, q)


def use_guest_form():
    for k, v in _SAVED.items():
        setattr(bs, k, v)


_ORIGIN_Y = None


def origin_y():
    """Body-space height of the boss's lowest hem point (its glb origin)."""
    global _ORIGIN_Y
    if _ORIGIN_Y is None:
        use_boss_form()
        try:
            _ORIGIN_Y = min(p[1] for p in bs.build_body()["pos"])
        finally:
            use_guest_form()
    return _ORIGIN_Y


def on_body(th, q, off=0.0):
    """A point on the boss's body surface (glb frame, origin at the lowest hem point), q below
    the head's equator at angle th (0 = front), pushed `off` out along the radius: for props
    built to sit on the boss's body (the Tengu's wings)."""
    use_boss_form()
    try:
        rx, rz = bs.profile(bs.B + q)
    finally:
        use_guest_form()
    p = (math.sin(th) * (rx + off), -q, math.cos(th) * (rz + off))
    return (p[0] * bs.RIG_SCALE, (p[1] - origin_y()) * bs.RIG_SCALE, p[2] * bs.RIG_SCALE)


# ---------------------------------------------------------------------------
# Arms: a wide sleeve flaring from the shoulder to a broad open cuff, its open end shadowed, with
# a paw and thumb coming out of it (a hanging kimono pocket was tried first: on a moving arm it
# pointed every way but down). Built along +X from the shoulder hinge (right arm), like the guest's
# stubby arm; the left arm is the same turned 180 deg about Y.
# ---------------------------------------------------------------------------
PIVOT = 0.12  # buried root length inside the shoulder
SLEEVE_LEN = 0.5  # from the hinge to the sleeve's open end
HAND = (0.5, -0.015, 0.0)  # paw centre, arm space (body units)
GRAD_SLEEVE, GRAD_INSIDE, GRAD_HAND = 0.55, 0.97, 0.3  # body-gradient t (top pale .. hem deep)


def _sleeve():
    """The sleeve: a loft whose round section flares from the shoulder to a wide open end that
    closes in a shallow dish shaded like the inside."""
    n = 40
    rings = [0.5 - 0.5 * math.cos(math.pi * (i / n)) for i in range(n + 1)]

    def frame_at(t):
        x = -PIVOT + t * (SLEEVE_LEN + PIVOT)
        drop = 0.035 * smooth(0.2, 1.0, t)
        return {"p": (x, -drop, 0.0), "X": (0.0, 1.0, 0.0), "Z": (0.0, 0.0, 1.0), "T": (1.0, 0.0, 0.0)}

    def radius_at(t):
        flare = smooth(0.12, 0.97, t) ** 1.4  # a trumpet: narrow at the shoulder, wide at the cuff
        h = 0.14 + 0.13 * flare
        w = 0.14 + 0.12 * flare
        if t < 0.08:  # rounded root, buried in the shoulder
            k = math.sin(0.5 * math.pi * t / 0.08) ** 0.5
            h, w = h * k, w * k
        if t > 0.9:  # the end turns in to a dish
            k = 1.0 - 0.75 * smooth(0.9, 1.0, t) ** 0.8
            h, w = h * k, w * k
        return (h, w)

    g = loft(rings, 48, frame_at, radius_at, smooth_normals=True)
    uv, uv2 = [], []
    for t in g.ring_t:
        inside = smooth(0.93, 0.985, t)
        uv.append((GRAD_SLEEVE + (GRAD_INSIDE - GRAD_SLEEVE) * inside, 0.0))
        root = smooth(0.06, 0.2, t)
        uv2.append((0.0, root * root * (1.0 - 0.6 * inside)))
    return g, uv, uv2


def _hand():
    """A soft paw with a thumb on top, gripping (the prop's handle passes through its middle)."""
    parts = []
    paw = superellipsoid(0.1, 0.092, 0.108, 0.85, 0.85, 28, 20)
    parts.append((paw, m_translate(HAND)))
    thumb = superellipsoid(0.04, 0.034, 0.042, 0.9, 0.9, 16, 12)
    parts.append((thumb, m_translate(v_add(HAND, (-0.015, 0.075, 0.05)))))
    return parts


def build_arm(mirror):
    sleeve, uv, uv2 = _sleeve()
    pos, nrm, idx = list(sleeve.pos), list(sleeve.nrm), list(sleeve.idx)
    for g, m in _hand():
        base = len(pos)
        pos += [m_point(m, p) for p in g.pos]
        nrm += list(g.nrm)
        idx += [base + i for i in g.idx]
        uv += [(GRAD_HAND, 0.0)] * len(g.pos)
        uv2 += [(0.0, 0.85)] * len(g.pos)
    if mirror:
        ry = m_rot_y(math.pi)
        pos = [m_point(ry, p) for p in pos]
        nrm = [m_point(ry, n) for n in nrm]
    return {"pos": [v_scale(p, bs.RIG_SCALE) for p in pos], "nrm": nrm, "idx": idx, "uv": uv, "uv2": uv2,
            "color": [(0.0, 0.0, 0.0, 1.0)] * len(pos)}


# ---------------------------------------------------------------------------
# Fierce face: the guest's ink eyes with their tops cut on a slant (lower toward the nose, a
# glare), heavy brushed brows above them, and the same mouths.
# ---------------------------------------------------------------------------
GLARE = {"top": 0.052, "slope": 0.42}
## The legends' ink face sits a hair further off the head than a guest's, so a boss's own face
## patch (the Monkey King's) can lie on the head under it.
FACE_LIFT = 0.008
BROW = {"lift": 0.17, "len": 0.105, "slope": 0.36, "arch": 0.022, "width": 0.034}
CATCH_AT = (-0.03, 0.006)


def glare_eye(side):
    """Eye outline: the guest's ellipse, its top cut along a line that drops toward the nose
    (side = +1 for the eye at +x, whose nose side is -u)."""
    rx, ry = bs.EYE["rx"], bs.EYE["ry"]

    def boundary(phi):
        u, v = math.cos(phi) * rx, math.sin(phi) * ry
        top = GLARE["top"] + GLARE["slope"] * u * side
        return (u, min(v, top))
    return bs.dome_template(boundary, center=(0.0, -0.03), rings=10, segs=72, height=bs.EYE["h"],
                            rim_lift=bs.EYE["lift"], skirt=0.014, prof=6)


def brow(side):
    """A thick brushed brow, low and heavy at the nose end, lifting and thinning outward."""
    def curve(s):
        u = (s - 0.45) * 2 * BROW["len"]
        v = BROW["lift"] + BROW["slope"] * u * side + BROW["arch"] * (1 - ((s - 0.5) * 2) ** 2)
        return (u, v)
    return bs.ribbon_template(curve, samples=48, across=8, width=BROW["width"], taper=0.38, skirt=0.012)


def main():
    use_boss_form()
    reset_scene()
    body = bs.build_body()
    min_y = min(p[1] for p in body["pos"])

    def glb(p):
        return (p[0] * bs.RIG_SCALE, (p[1] - min_y) * bs.RIG_SCALE, p[2] * bs.RIG_SCALE)

    sh_x = bs.profile(bs.B + SHOULDER["q"])[0] * SHOULDER["xMul"]
    shoulder = (sh_x, -SHOULDER["q"], SHOULDER["z"])
    root = empty("SpiritBase")
    root["rig_scale"] = bs.RIG_SCALE
    root["rig_origin_y"] = min_y
    root["shoulder"] = list(shoulder)
    root["arm_pivot"] = PIVOT
    root["hand_grip"] = [HAND[0] * bs.RIG_SCALE, HAND[1] * bs.RIG_SCALE, HAND[2] * bs.RIG_SCALE]
    root["hem_tip_s"] = HEM_TIP_S
    root["boss"] = True
    body["pos"] = [glb(p) for p in body["pos"]]
    build_object("Body", body, parent=root, material="edo_spirit_body")
    for name, side in (("Arm_R", 1.0), ("Arm_L", -1.0)):
        p = glb((sh_x * side, shoulder[1], shoulder[2]))
        build_object(name, build_arm(side < 0), parent=root, matrix=m_translate(p), material="edo_spirit_body")

    head = bs.HeadSurface()
    tpl = bs.build_templates()
    tpl["catch"] = bs.seat(bs.dome_template(bs.ellipse(0.0185, 0.021, *CATCH_AT), center=CATCH_AT, rings=5, segs=28,
                                            height=0.0008, rim_lift=0.0009, skirt=0.003, prof=6), bs.EYE_TOP)
    for t in tpl.values():
        bs.seat(t, FACE_LIFT)
    face = empty("Face", glb((0.0, 0.0, 0.0)), root)
    ink = tuple(hex_rgb("#221a38")) + (0.9,)
    white = (1.0, 1.0, 1.0, 1.0)
    coral = tuple(hex_rgb("#e9928a")) + (0.8,)
    anchor = -0.32 * bs.EYE["ry"]
    for name, side in (("R", 1.0), ("L", -1.0)):
        f = {"yaw": side * bs.FACE["eyeYaw"], "pitch": bs.FACE["eyePitch"], "anchorV": anchor}
        eye, frame = bs.face_feature("Eye_" + name, face, head, bs.seat(glare_eye(side), FACE_LIFT), f, ink)
        bs.face_feature("Eye_%s_Highlight" % name, eye, head, tpl["catch"], f, white, rel=frame)
        hf = {"yaw": side * bs.FACE["eyeYaw"], "pitch": bs.FACE["eyePitch"] + 0.02, "rot": -side * 0.1}
        bs.face_feature("HappyEye_" + name, face, head, tpl["happyEye"], hf, ink)
        bf = {"yaw": side * bs.FACE["eyeYaw"], "pitch": bs.FACE["eyePitch"]}
        bs.face_feature("Brow_" + name, face, head, bs.seat(brow(side), FACE_LIFT), bf, ink)
    mp = bs.FACE["mouthPitch"]
    bs.face_feature("Mouth_Smile", face, head, tpl["smile"], {"yaw": 0.0, "pitch": mp, "sx": 1.2, "sy": 1.1}, ink)
    bs.face_feature("Mouth_O", face, head, tpl["mouthO"], {"yaw": 0.0, "pitch": mp - 0.012}, ink)
    md = {"yaw": 0.0, "pitch": mp + 0.012, "sx": 1.55, "sy": 1.5, "anchorV": bs.MD["top"]}
    mouth, frame = bs.face_feature("Mouth_Happy", face, head, tpl["mouthD"], md, ink)
    bs.face_feature("Mouth_Happy_Coral", mouth, head, tpl["tongue"], md, coral, rel=frame)
    empty("Anchor_Hat", glb((0.0, bs.B, 0.0)), root)
    for i in range(bs.HEM["n"]):
        th = bs.HEM["phase"] + (i / bs.HEM["n"]) * math.pi * 2
        empty("Anchor_HemTip_%d" % (i + 1), glb(bs.surf(HEM_TIP_S, th)), root)
    print("[edo] boss rig_origin_y=%.5f height=%.4f shoulder=(%.4f, %.4f, %.4f)"
          % (min_y, (bs.B - min_y) * bs.RIG_SCALE, *shoulder))
    export_glb(out_path("assets/models/boss_base.glb"))


if __name__ == "__main__":
    main()

"""Shared Edo stall kit: palette, small props, diegetic pips, chochin lanterns, tile roofs.

Port of tofu-stall-study/src/04_stall_shared.js. Stall-local space: origin on
the street at the stall centre, +Y up, customer side toward +Z.
"""

import math

from edo_geo import (
    MAT,
    Kit,
    band_extrude,
    clamp,
    col,
    lerp,
    m_chain,
    m_from_basis,
    m_rot_x,
    m_rot_y,
    m_translate,
    m_trs,
    rounded_box,
    smooth,
    surface,
    v_add,
    v_cross,
    v_len,
    v_lerp,
    v_madd,
    v_norm,
    v_scale,
    v_sub,
    wrap_emblem,
)

PAL = {
    "cedarDark": col("#3d2520"), "cedar": col("#5b3529"), "cedarMid": col("#7a4a33"),
    "hinoki": col("#c99a62"), "hinokiLight": col("#ddb47c"),
    "stone": col("#4a4262"), "stoneDark": col("#342d49"),
    "slate": col("#4d5486"), "slateDark": col("#353a66"), "slateRidge": col("#2c3058"), "soffit": col("#4a2e2a"),
    "teal": col("#2e6878"), "tealDark": col("#22505e"), "tealRidge": col("#1c3f4c"),
    "jade": col("#3fae9b"), "jadeDeep": col("#21806f"),
    "crimson": col("#bb3340"), "crimsonDeep": col("#7d1f2e"), "rose": col("#d4566f"), "roseDeep": col("#a63c58"),
    "cream": col("#f4e4c4"),
    "gold": col("#f2bf4e"), "goldDeep": col("#c88d2c"), "brass": col("#cfa456"),
    "ink": col("#1b1426"), "iron": col("#2e2836"), "ironRim": col("#4a4252"),
    "clay": col("#a85a3e"), "clayDark": col("#7a3d2d"),
    "tofu": col("#d98f34"), "tofuDark": col("#b06a26"), "bamboo": col("#e0c68a"), "bambooDark": col("#b39552"),
    "indigoCloth": col("#2f3f7a"), "plum": col("#2c2038"), "plumDark": col("#1f1729"),
    "lacquer": col("#6e2430"),
}


def _crust_fn(center_y, s):
    crust, fry = PAL["tofuDark"], PAL["tofu"]

    def fn(q):
        t = clamp((q[1] - (center_y - s)) / (2 * s), 0.0, 1.0)
        return (lerp(crust[0], fry[0] * 1.08, t), lerp(crust[1], fry[1] * 1.1, t), lerp(crust[2], fry[2] * 1.1, t), 0.0)

    return fn


def tofu_cube(kit, p, s=0.07, ry=0.0, rx=0.0):
    """Chunky golden-fried tofu cube (rounded, crust gradient)."""
    kit.add(rounded_box(s, s, s, s * 0.32, 2), m_trs(p, ry, rx, 0.0), PAL["tofu"], color_fn=_crust_fn(p[1], s))


def skewer(kit, base, direction, length=0.9, n=3, s=0.066):
    """Oversized bamboo skewer from `base` along `direction` with n threaded tofu cubes."""
    d = v_norm(direction)
    tip = v_madd(base, d, length)
    kit.tube([base, v_lerp(base, tip, 0.5), tip], PAL["bamboo"], rx=0.024, ry=0.024, segs=8, ow=0.6)
    yaw = math.atan2(d[0], d[2])
    pitch = math.asin(clamp(-d[1], -1.0, 1.0))
    for i in range(n):
        t = 0.42 + i * 0.17
        c = v_madd(base, d, length * t)
        m = m_chain(m_translate(c), m_rot_y(yaw), m_rot_x(pitch + math.pi / 2), m_rot_y(0.25 * i))
        kit.add(rounded_box(s, s, s, s * 0.32, 2), m, PAL["tofu"], color_fn=_crust_fn(c[1], s))


def gold_curl(kit, p, direction, size=0.2, color=None):
    """Gold upturned ridge curl (shibi-style flourish)."""
    color = color or PAL["gold"]
    d = v_norm((direction[0], 0.0, direction[2]))
    centre = v_add(p, (0.0, size, 0.0))
    pts = []
    n = 22
    for i in range(n + 1):
        t = i / n
        th = t * math.pi * 1.12
        rho = size * (1 - 0.35 * t)
        pts.append(v_add(centre, v_add(v_scale(d, math.sin(th) * rho), (0.0, -math.cos(th) * rho, 0.0))))
    kit.tube(pts, color, rx=size * 0.2, ry=size * 0.2, segs=12, radius_fn=lambda t: 1.15 - 0.6 * t, mat=MAT["gold"])
    kit.sphere(pts[-1], size * 0.11, color, mat=MAT["gold"])


def jewel_finial(kit, p, s=1.0, color=None):
    """Hoju jewel finial on a lotus collar."""
    color = color or PAL["gold"]
    pr = [(0, 0), (0.085, 0), (0.095, 0.025), (0.06, 0.045), (0.045, 0.06), (0.08, 0.085), (0.088, 0.12),
          (0.07, 0.16), (0.035, 0.2), (0.0, 0.24)]
    kit.lathe([(r * s, y * s) for r, y in pr], p, color, mat=MAT["gold"], segs=24)


def tassel(kit, p, length=0.3, color=None, cap=None):
    """Festival tassel: gold bead + cord + crimson tassel."""
    color = color or PAL["crimson"]
    cap = cap or PAL["gold"]
    kit.tube([p, v_add(p, (0.0, -length * 0.25, 0.0))], cap, rx=0.012, ry=0.012, segs=6, ow=0.0)
    kit.sphere(v_add(p, (0.0, -length * 0.28, 0.0)), 0.04, cap, mat=MAT["gold"])
    top = -length * 0.32
    prof = [(0, -length), (0.05, -length), (0.055, -length * 0.92), (0.04, top - 0.06), (0.03, top), (0, top)]
    kit.lathe(prof, p, color, segs=16)


def pip_bar(kit, center, n, spacing, r_lens=0.062, bar=None, bar_color=None, ring=None):
    """Recessed wooden pip housing + brass-rimmed cups on `kit`; returns one Kit per lens.

    Lenses are split out so each pip is its own named node in the glb
    (Pip_1..Pip_n); their UV.x carries the pip index for the shader.
    """
    bar_color = bar_color or PAL["cedarDark"]
    ring = ring or PAL["brass"]
    if bar:
        kit.box(center, bar, bar_color, r=0.025)
    z_face = center[2] + (bar[2] if bar else 0.0)
    lenses = []
    for i in range(n):
        x = center[0] + (i - (n - 1) / 2) * spacing
        rr = r_lens
        m = m_chain(m_translate((x, center[1], z_face)), m_rot_x(math.pi / 2))
        cup = [(0, -0.035), (rr * 1.42, -0.035), (rr * 1.42, 0.008), (rr * 1.3, 0.02), (rr * 1.12, 0.014),
               (rr * 1.04, -0.004), (0, -0.004)]
        kit.lathe(cup, None, ring, matrix=m, mat=MAT["gold"], segs=24, ow=0.6)
        lens = Kit()
        dome = [(0, -0.012), (rr, -0.012), (rr * 0.97, 0.006), (rr * 0.75, 0.02), (rr * 0.4, 0.027), (0, 0.029)]
        lens.lathe(dome, None, PAL["gold"], matrix=m, mat=MAT["pip"], pip=i + 1, segs=24, ow=0.0)
        lenses.append(lens)
    return lenses


# --------------------------------------------------------------------------
# Chochin upgrade lanterns (local origin = eave hook, hangs down -Y)
# --------------------------------------------------------------------------

LANTERN = {"R": 0.23, "H": 0.5, "cord": 0.17}


def lantern_kit(kind):
    k = Kit()
    fresh = kind == "fresh"
    big_r, height, cord = LANTERN["R"], LANTERN["H"], LANTERN["cord"]
    y_top = -cord - 0.05
    y_bot = y_top - height
    y_mid = (y_top + y_bot) / 2
    paper = col("#e2f4d6", 0.82) if fresh else col("#ffc768", 0.84)
    cap_col = col("#21161c")

    def r_at(y):
        t = clamp((y - y_bot) / height, 0.0, 1.0)
        rib = 1 - 0.035 * (abs(math.sin(math.pi * t * 7)) ** 0.7)
        return big_r * (0.64 + 0.36 * math.sin(math.pi * t)) * rib

    prof = [(0.0, y_bot)]
    ns = 84
    for i in range(ns + 1):
        y = y_bot + (height * i) / ns
        prof.append((r_at(y), y))
    prof.append((0.0, y_top))
    k.lathe(prof, (0.0, 0.0, 0.0), paper, mat=MAT["paper"], segs=36, ow=0.85)
    k.lathe([(0, -0.03), (big_r * 0.7, -0.03), (big_r * 0.74, -0.005), (big_r * 0.74, 0.03), (big_r * 0.68, 0.05),
             (0, 0.05)], (0.0, y_top - 0.012, 0.0), cap_col, segs=28)
    k.lathe([(0, -0.05), (big_r * 0.68, -0.05), (big_r * 0.74, -0.03), (big_r * 0.74, 0.005), (big_r * 0.7, 0.03),
             (0, 0.03)], (0.0, y_bot + 0.012, 0.0), cap_col, segs=28)
    k.tube([(0.0, 0.0, 0.0), (0.0, y_top + 0.03, 0.0)], cap_col, rx=0.016, ry=0.016, segs=6, ow=0.0)
    hook = [(math.sin(a) * 0.035, 0.02 + math.cos(a) * 0.035, 0.0)
            for a in [(i / 16) * math.pi * 2 for i in range(17)]]
    k.tube(hook, PAL["brass"], rx=0.011, ry=0.011, segs=6, closed=True, mat=MAT["gold"], ow=0.0)
    tassel(k, (0.0, y_bot - 0.035, 0.0), 0.2, PAL["jadeDeep"] if fresh else PAL["crimson"], PAL["gold"])

    def mapping(u, v, h):
        y = y_mid + v
        r = r_at(y) + h
        a = u / max(r_at(y), 1e-3)
        return (r * math.sin(a), y, r * math.cos(a))

    ink = col("#1a1220")
    if fresh:
        rot_a = -0.55

        def to_leaf(u, v):
            return (u * math.cos(-rot_a) - v * math.sin(-rot_a), u * math.sin(-rot_a) + v * math.cos(-rot_a))

        def lens(s):
            def inside(u, v):
                x, y = to_leaf(u, v - 0.012)
                rl, dx = 0.1625 * s, 0.0975 * s
                return math.hypot(x - dx, y) < rl and math.hypot(x + dx, y) < rl
            return inside

        k.add(wrap_emblem(lens(1.3), mapping, (0.0, 0.012), 0.25, 72, 5, 0.007, -0.02), None, ink, ow=0.0)
        k.add(wrap_emblem(lens(1.12), mapping, (0.0, 0.012), 0.22, 72, 5, 0.013, -0.015), None,
              col("#f5c85a", 0.35), mat=MAT["gold"], ow=0.0)
        k.add(wrap_emblem(lens(0.92), mapping, (0.0, 0.012), 0.2, 72, 5, 0.019, -0.01), None,
              col("#2fa98c", 0.18), ow=0.0)
        rib = []
        for i in range(15):
            t = i / 14
            ly = lerp(-0.165, 0.11, t)
            lx = 0.012 * math.sin(t * math.pi)
            u = lx * math.cos(rot_a) - ly * math.sin(rot_a)
            v = lx * math.sin(rot_a) + ly * math.cos(rot_a) + 0.012
            rib.append(mapping(u, v, 0.024))
        k.tube(rib, col("#ffd76a", 0.4), rx=0.012, ry=0.012, segs=8, mat=MAT["gold"], ow=0.0,
               radius_fn=lambda t: 1.25 if t < 0.25 else 1 - 0.6 * (t - 0.25))
    else:
        def star(s):
            def inside(u, v):
                r1, p1 = 0.135 * s, 0.6
                a = (abs(u) / r1) ** p1 + (abs(v) / r1) ** p1
                x2, y2 = (u + v) * math.sqrt(0.5), (v - u) * math.sqrt(0.5)
                r2, p2 = 0.082 * s, 0.72
                b = (abs(x2) / r2) ** p2 + (abs(y2) / r2) ** p2
                return a <= 1 or b <= 1 or math.hypot(u, v) < 0.035 * s
            return inside

        k.add(wrap_emblem(star(1.3), mapping, (0.0, 0.0), 0.25, 128, 5, 0.007, -0.02), None, ink, ow=0.0)
        k.add(wrap_emblem(star(1.0), mapping, (0.0, 0.0), 0.2, 128, 5, 0.018, -0.012), None,
              col("#ffc94a", 0.4), mat=MAT["gold"], ow=0.0)
        k.add(wrap_emblem(lambda u, v: math.hypot(u, v) < 0.03, mapping, (0.0, 0.0), 0.05, 28, 3, 0.026, -0.005),
              None, col("#c8303c", 0.3), ow=0.0)
    return k


# --------------------------------------------------------------------------
# Tile roofs
# --------------------------------------------------------------------------


def tile_relief(s, length, slope_v, o):
    """Round cover-tile bumps across u, tile courses along v (displacement, world units)."""
    n_r = max(1, round(length / o["pitch"]))
    f = ((s / length) * n_r) % 1 - 0.5
    bump = math.sqrt(max(0.0, 1 - (f / 0.33) ** 2))
    e = min(s, length - s)
    fade = smooth(0.04, 0.16, e)
    cf = (slope_v / o["course"]) % 1
    return (o["ribAmp"] * bump + o["courseAmp"] * (1 - cf)) * fade


def eave_disc(kit, p, axis, r, color, mat=0):
    """Eave tile-end disc (nokigawara) oriented along axis at p."""
    y = v_norm(axis)
    x = v_cross(y, (0.0, 1.0, 0.0))
    if v_len(x) < 1e-3:
        x = (1.0, 0.0, 0.0)
    x = v_norm(x)
    z = v_cross(x, y)
    m = m_from_basis(x, y, z, v_madd(p, y, -0.035))
    kit.lathe([(0, 0), (r, 0), (r * 1.04, 0.02), (r, 0.045), (r * 0.55, 0.05), (0, 0.05)], None, color,
              matrix=m, segs=14, mat=mat)


def gable_roof(kit, **kw):
    """Sloped yatai gable roof (ridge along X), sagging tile slopes, bargeboards, gable infill."""
    o = {"pitch": 0.25, "course": 0.24, "ribAmp": 0.035, "courseAmp": 0.014, "sag": 0.3, "endLift": 0.05,
         "thick": 0.075, "discR": 0.07, "cx": 0.0, "discCol": None, "discMat": 0, "noEndBlocks": False,
         "gableX": None}
    o.update(kw)

    def slope(front):
        def fn(u, v, relief=True):
            x = lerp(-o["hw"], o["hw"], u) + o["cx"]
            z0 = o["zF"] if front else o["zB"]
            y0 = o["yEF"] if front else o["yEB"]
            z = lerp(z0, o["zR"], v)
            end = (abs(2 * u - 1) ** 4) * o["endLift"] * (1 - v) * (1 - v)
            y = lerp(y0, o["yR"], v) - o["sag"] * (o["yR"] - y0) * v * (1 - v) + end
            if relief:
                length = 2 * o["hw"]
                slen = math.hypot(z0 - o["zR"], y0 - o["yR"]) * v
                y += tile_relief(u * length, length, slen, o)
            return (x, y, z)
        return fn

    n_r = round((2 * o["hw"]) / o["pitch"])
    for front in (True, False):
        s_fn = slope(front)
        kit.add(surface(lambda u, v: s_fn(u, v), n_r * 7, 26, hint=(0.0, 1.0, 0.0)), None, o["tile"], ow=0.5)

        def soffit(u, v, s_fn=s_fn):
            p = s_fn(u, v * 0.98, False)
            return (p[0], p[1] - o["thick"], p[2])

        kit.add(surface(soffit, 24, 10, hint=(0.0, -1.0, 0.0)), None, o["soffit"], ow=0.4)
        ep = []
        for i in range(33):
            p = s_fn(i / 32, 0, False)
            ep.append((p[0], p[1] - o["thick"] * 0.55, p[2]))
        kit.tube(ep, o["fascia"], rx=0.055, ry=0.07, e=0.4, segs=12)
        for i in range(n_r):
            u = (i + 0.5) / n_r
            p0, p1 = s_fn(u, 0), s_fn(u, 0.05)
            eave_disc(kit, p0, v_sub(p0, p1), o["discR"], o["discCol"] or o["ridge"], o["discMat"])
        for ue in (0, 1):
            bp = []
            for i in range(15):
                p = s_fn(ue, i / 14, False)
                bp.append((p[0] + (0.045 if ue else -0.045), p[1] + 0.02, p[2]))
            d = v_norm(v_sub(bp[-1], bp[-2]))
            bp.append(v_madd(bp[-1], d, 0.16))
            kit.tube(bp, o["barge"], rx=0.04, ry=0.085, e=0.4, segs=12)
    ry = o["yR"] + 0.05
    kit.tube([(o["cx"] - o["hw"] - 0.02, ry, o["zR"]), (o["cx"], ry, o["zR"]), (o["cx"] + o["hw"] + 0.02, ry, o["zR"])],
             o["ridge"], rx=0.11, ry=0.1, segs=16)
    if not o["noEndBlocks"]:
        for s in (-1, 1):
            kit.box((o["cx"] + s * (o["hw"] - 0.04), ry + 0.04, o["zR"]), (0.09, 0.13, 0.15), o["ridge"], r=0.05)
    if o["gableX"]:
        def y_at(z):
            front = z >= o["zR"]
            z0 = o["zF"] if front else o["zB"]
            y0 = o["yEF"] if front else o["yEB"]
            v = clamp((z0 - z) / (z0 - o["zR"]), 0.0, 1.0)
            return lerp(y0, o["yR"], v) - o["sag"] * (o["yR"] - y0) * v * (1 - v) - o["thick"] - 0.01

        for s in (-1, 1):
            g = band_extrude(lambda x: y_at(-x), lambda x: o["gableY"], -o["gableZ"][1], -o["gableZ"][0], 24, 0.06)
            kit.add(g, m_chain(m_translate((o["cx"] + s * o["gableX"], 0.0, 0.0)), m_rot_y(math.pi / 2)), o["gable"],
                    ow=0.7)
    return ry + 0.1


def hip_roof(kit, **kw):
    """Festival pavilion hip roof with gently upturned swept corners (rl = 0 -> pyramidal crown)."""
    o = {"pitch": 0.26, "course": 0.24, "ribAmp": 0.032, "courseAmp": 0.013, "sagExp": 1.45, "upturn": 0.22,
         "flare": 0.1, "thick": 0.08, "discR": 0.065, "cx": 0.0, "cz": 0.0, "rollR": 0.07, "stripe": None,
         "tipCol": None, "tipCurl": None, "discCol": None, "discMat": 0}
    o.update(kw)
    ax, az, rl = o["ax"], o["az"], o["rl"]
    faces = [
        {"e0": (-ax, az), "e1": (ax, az), "r0": (-rl, 0), "r1": (rl, 0), "len": 2 * ax},
        {"e0": (ax, az), "e1": (ax, -az), "r0": (rl, 0), "r1": (rl, 0), "len": 2 * az},
        {"e0": (ax, -az), "e1": (-ax, -az), "r0": (rl, 0), "r1": (-rl, 0), "len": 2 * ax},
        {"e0": (-ax, -az), "e1": (-ax, az), "r0": (-rl, 0), "r1": (-rl, 0), "len": 2 * az},
    ]

    def pt(face, u, v, relief=True):
        ex, ez = lerp(face["e0"][0], face["e1"][0], u), lerp(face["e0"][1], face["e1"][1], u)
        rx, rz = lerp(face["r0"][0], face["r1"][0], u), lerp(face["r0"][1], face["r1"][1], u)
        corner = abs(2 * u - 1) ** 5
        w = (1 - v) ** 2.2
        x, z = lerp(ex, rx, v), lerp(ez, rz, v)
        fl = 1 + o["flare"] * corner * w
        x *= fl
        z *= fl
        y = o["yE"] + (o["yR"] - o["yE"]) * (v ** o["sagExp"]) + o["upturn"] * corner * w
        if relief:
            slen = math.hypot(math.hypot(ex - rx, ez - rz), o["yR"] - o["yE"]) * v
            y += tile_relief(u * face["len"], face["len"], slen, o) * (1 - 0.6 * v)
        return (x + o["cx"], y, z + o["cz"])

    for face in faces:
        n_r = max(2, round(face["len"] / o["pitch"]))
        kit.add(surface(lambda u, v, f=face: pt(f, u, v), n_r * 7, 24, hint=(0.0, 1.0, 0.0)), None, o["tile"], ow=0.5)

        def soffit(u, v, f=face):
            p = pt(f, u, v * 0.9, False)
            return (p[0], p[1] - o["thick"], p[2])

        kit.add(surface(soffit, 20, 8, hint=(0.0, -1.0, 0.0)), None, o["soffit"], ow=0.35)
        for i in range(n_r):
            u = (i + 0.5) / n_r
            p0, p1 = pt(face, u, 0), pt(face, u, 0.05)
            eave_disc(kit, p0, v_sub(p0, p1), o["discR"], o["discCol"] or o["ridge"], o["discMat"])
    loop, loop2 = [], []
    for face in faces:
        for i in range(24):
            p = pt(face, i / 24, 0, False)
            rad = v_norm((p[0] - o["cx"], 0.0, p[2] - o["cz"]))
            loop.append((p[0] + rad[0] * 0.012, p[1] - o["thick"] * 0.5, p[2] + rad[2] * 0.012))
            loop2.append((p[0] - rad[0] * 0.03, p[1] - o["thick"] * 0.5 - 0.085, p[2] - rad[2] * 0.03))
    kit.tube(loop, o["fascia"], rx=0.055, ry=0.075, e=0.45, segs=12, closed=True)
    if o["stripe"]:
        kit.tube(loop2, o["stripe"], rx=0.035, ry=0.035, e=0.6, segs=10, closed=True)
    for fi, ue in ((0, 0), (0, 1), (2, 0), (2, 1)):
        face = faces[fi]
        hp = []
        for i in range(19):
            p = pt(face, ue, i / 18, False)
            hp.append((p[0], p[1] + 0.035, p[2]))
        kit.tube(hp, o["ridge"], rx=o["rollR"], ry=o["rollR"], segs=12)
        tip = hp[0]
        out = v_norm((tip[0] - o["cx"], 0.0, tip[2] - o["cz"]))
        if o["tipCurl"]:
            gold_curl(kit, v_add(tip, (0.0, -0.02, 0.0)), out, o["tipCurl"], o["tipCol"] or PAL["gold"])
        else:
            kit.tube([tip, v_add(v_madd(tip, out, 0.1), (0.0, 0.07, 0.0))], o["tipCol"] or o["ridge"],
                     rx=o["rollR"] * 0.9, ry=o["rollR"] * 0.9, segs=10, mat=MAT["gold"] if o["tipCol"] else 0)
    if rl > 0.01:
        y = o["yR"] + 0.045
        kit.tube([(o["cx"] - rl - 0.07, y, o["cz"]), (o["cx"], y, o["cz"]), (o["cx"] + rl + 0.07, y, o["cz"])],
                 o["ridge"], rx=0.09, ry=0.085, segs=14)

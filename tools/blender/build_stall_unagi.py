"""Unagi (Product / Food) -> assets/models/stall_unagi.glb

Edo kabayaki stall under the shared Food roof (stall_roofs.food_roof), the same height as every
other stall. The counter is split: on the left, whole eels hang by the jaw from a bamboo pole
against the lit back wall, near-black with a white belly; on the right, small glazed fillets on
bamboo skewers sit on a clay charcoal grill (konro), with a pot of sauce (tare) at the far left
and a round fan (uchiwa) by the grill. Same node names as the Smelly Tofu, so StreetStall drives
it as a product stall, plus two kinds of moving part (StreetStall animates them):
  Sway_N     each hanging eel, pivoted at its hook, swings a little
  ServeFan   the fan, pivoted on its handle, flaps when a guest is served

Run: blender --background --factory-startup --python tools/blender/build_stall_unagi.py [-- --out=PATH]
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import (  # noqa: E402
    MAT,
    Kit,
    col,
    empty,
    export_glb,
    kit_object,
    lerp,
    m_chain,
    m_rot_x,
    m_rot_y,
    m_translate,
    out_path,
    superellipsoid,
    tube,
    v_norm,
    smooth,
    m_from_basis,
    v_sub,
    m_mul,
    reset_scene,
    surface,
)
from edo_stall_kit import PAL, pip_bar  # noqa: E402
from stall_roofs import food_roof  # noqa: E402

# open front: the posts stand back, and the long counter and grill run out in front of them
# every stall stands the same height (agreed 2026-12-31): the eave matches the Smelly Tofu's
LIFT = 0.38
POST_X, POST_ZF, POST_ZB, BEAM_Y = 1.45, 0.25, -0.86, 2.18 + LIFT
COUNTER_TOP, COUNTER_FACE, COUNTER_BACK, COUNTER_HW = 0.8, 1.3, 0.5, 1.9
# split counter: the eels hang on the left, the grill takes the right half
GRILL = {"cx": 0.72, "hw": 0.66, "z": 0.94, "hd": 0.22, "top": 1.0}
ROOF = {"hw": 2.0, "zF": 1.22, "zB": -1.3, "yE": 2.28 + LIFT}
HOOKS = [(-1.72, 2.26 + LIFT, 1.12), (1.72, 2.26 + LIFT, 1.12)]
PIP_C = (0.0, 0.5, COUNTER_FACE)
HANG_Y, HANG_Z = 2.04 + LIFT, 0.36

GLAZE = col("#a8581a")
# one palette for the hanging eels and the grilled fillets, so they read as the same food
EEL_DARK = col("#24201e")
# a white leaning green on purpose: the street's magenta night light turns plain white pink
EEL_WHITE = col("#d6f2d0")
GLAZE_AMBER = col("#b8661e")[:3]
GLAZE_DARK = col("#4e220c")[:3]
CHAR = col("#2c1a10")[:3]


def frame(k):
    k.box((0, 0.07, -0.25), (1.62, 0.07, 0.72), PAL["cedarDark"], r=0.03)
    for x in (-POST_X, POST_X):
        for z in (POST_ZF, POST_ZB):
            k.box((x, BEAM_Y / 2 + 0.06, z), (0.1, BEAM_Y / 2 - 0.06, 0.1), PAL["cedarDark"], r=0.03)
            k.box((x, 0.18, z), (0.15, 0.05, 0.15), PAL["stone"], r=0.03)
        # a bracket from the front post out under the deep front eave
        k.tube([(x, 1.78 + LIFT, POST_ZF + 0.06), (x, 2.08 + LIFT, 0.72), (x, 2.2 + LIFT, 1.08)], PAL["cedar"], rx=0.05, ry=0.06,
               segs=8)
    for z in (POST_ZF, POST_ZB):
        k.box((0, BEAM_Y, z), (1.72, 0.1, 0.1), PAL["cedar"], r=0.03)
    k.box((0, 2.2 + LIFT, 1.04), (1.82, 0.06, 0.07), PAL["cedarDark"], r=0.025)
    for x in (-POST_X, POST_X):
        k.box((x, BEAM_Y, -0.3), (0.09, 0.09, 0.62), PAL["cedar"], r=0.03)
    for s in (-1, 1):
        hx, hy, hz = HOOKS[0 if s < 0 else 1]
        k.box((hx, hy, hz), (0.03, 0.05, 0.03), PAL["cedarDark"], r=0.012, ow=0.5)


def counter(k):
    """Long low counter standing out in front of the posts; its apron carries the shared pips."""
    zc, hd = (COUNTER_FACE + COUNTER_BACK) / 2, (COUNTER_FACE - COUNTER_BACK) / 2
    k.box((0, COUNTER_TOP / 2 + 0.07, zc), (COUNTER_HW - 0.04, COUNTER_TOP / 2 - 0.07, hd), PAL["cedarMid"], r=0.02)
    for x in (-COUNTER_HW + 0.06, -0.95, 0.95, COUNTER_HW - 0.06):
        k.box((x, COUNTER_TOP / 2 + 0.05, COUNTER_FACE), (0.045, COUNTER_TOP / 2 - 0.08, 0.02), PAL["cedarDark"],
              r=0.012)
    k.box((0, 0.2, COUNTER_FACE + 0.005), (COUNTER_HW - 0.04, 0.06, 0.03), PAL["cedarDark"], r=0.015)
    k.box((0, COUNTER_TOP + 0.03, zc + 0.02), (COUNTER_HW + 0.08, 0.04, hd + 0.05), PAL["hinoki"], r=0.025)


def grill(k):
    """Long clay konro: a trough of glowing charcoal with iron bars across it."""
    cx, hw, z, hd, top = GRILL["cx"], GRILL["hw"], GRILL["z"], GRILL["hd"], GRILL["top"]
    base = COUNTER_TOP + 0.07
    k.box((cx, (base + top) / 2, z), (hw, (top - base) / 2, hd), PAL["clay"], r=0.05)
    k.box((cx, top + 0.01, z), (hw + 0.03, 0.025, hd + 0.03), PAL["clayDark"], r=0.02)
    # charcoal bed glowing between the rims
    for i in range(14):
        x = cx - hw + 0.08 + i * (2 * hw - 0.16) / 13
        for j, dz in enumerate((-0.08, 0.02, 0.1)):
            e = 0.85 if (i + j) % 3 else 0.6
            k.box((x + 0.02 * ((i * 7 + j * 3) % 3 - 1), top - 0.02 + 0.012 * ((i + j) % 2), z + dz),
                  (0.04, 0.025, 0.035), col("#ff6a2a", e), mat=MAT["hot"], ry=0.6 * i + j, r=0.015, ow=0.0)
    k.box((cx, top - 0.035, z), (hw - 0.04, 0.012, hd - 0.03), col("#f0a038", 0.5), mat=MAT["hot"], r=0.006, ow=0.0)
    # iron grill bars running front to back
    n = 9
    for i in range(n):
        x = cx - hw + 0.06 + i * (2 * hw - 0.12) / (n - 1)
        k.tube([(x, top + 0.045, z - hd - 0.02), (x, top + 0.045, z + hd + 0.02)], PAL["iron"], rx=0.012, ry=0.012,
               segs=6, ow=0.3)
    for dz in (-hd - 0.02, hd + 0.02):
        k.tube([(cx - hw, top + 0.045, z + dz), (cx + hw, top + 0.045, z + dz)], PAL["ironRim"], rx=0.018, ry=0.018, segs=6,
               ow=0.4)


# a loose S down the body: heading swing (radians), half-waves along the body, tail turn
EEL_BEND = {"amp": 0.3, "waves": 1.9, "curl": 1.1}
EEL_R = 0.044
# (x, length, phase, bend side) for each eel on the left half of the counter
# (phases and sides chosen so neighbours keep a gap of at least 0.06 while they swing)
EELS = [(-1.0, 1.24, 3.5, 1.0), (-0.7, 1.3, 6.1, 1.0), (-0.4, 1.22, 2.2, -1.0), (-0.1, 1.27, 0.7, -1.0)]
EEL_TOP = HANG_Y - 0.36


def hanging_eel(k, x, z, top_y, length, seed=0.0, flip=1.0):
    """A whole eel hung by a hook through its jaw: round, long and slim, with a loose S-bend down the
    body and a tail that curls at the end. Near-black back, the white belly showing softly down the
    front (no hard edge), a clear head with a pointed snout, small eyes on its sides, small side fins
    behind the head and a low fin that rounds the tail. Plain face: it is for sale, so no smile."""
    sh = EEL_BEND
    n = 120
    ds = length / n
    pts, hx, hy = [], x, top_y
    for i in range(n + 1):
        u = i / n
        pts.append((hx, hy, z + 0.015 * math.sin(u * 4 + seed)))
        # heading: down, swinging gently side to side, the tail turning up at the end
        th = flip * (sh["amp"] * math.sin(math.pi * sh["waves"] * u + seed) * smooth(0.08, 0.3, u)
                     + sh["curl"] * smooth(0.74, 1.0, u) ** 1.3)
        hx += math.sin(th) * ds
        hy -= math.cos(th) * ds
    r0 = EEL_R

    def rad(u):
        if u < 0.055:                       # pointed snout up at the hook
            return 0.42 + 0.58 * math.sin(u / 0.055 * math.pi / 2)
        if u < 0.14:                        # a slightly fuller head, then the neck
            return 1.0 + 0.07 * math.sin((u - 0.055) / 0.085 * math.pi)
        if u < 0.62:
            return 1.0 - 0.1 * (u - 0.14) / 0.48
        return 0.9 * (1.0 - 0.82 * ((u - 0.62) / 0.38) ** 1.25)

    dorsal = v_norm((-flip * 0.3, 0.0, -0.95))   # back turned away and to one side, belly to the street

    def centre(p):
        # nearest point on the path (the body curls, so height alone is not enough)
        best, bi = 1e9, 0
        for q in range(0, n + 1):
            d2 = (p[0] - pts[q][0]) ** 2 + (p[1] - pts[q][1]) ** 2
            if d2 < best:
                best, bi = d2, q
        return pts[bi], bi / n

    def colour(p):
        c, u = centre(p)
        r = r0 * rad(u)
        d = ((p[0] - c[0]) * dorsal[0] + (p[2] - c[2]) * dorsal[2]) / max(r, 1e-4)
        belly = smooth(0.8, 0.97, -d) * 0.95 * (1.0 - smooth(0.8, 0.94, u))
        cc = [lerp(EEL_DARK[q], EEL_WHITE[q], belly) for q in range(3)]
        return (cc[0], cc[1], cc[2], 0.0)

    # up = +Z: the body runs near-vertical, where the default up would twist the tube into creases
    k.add(tube(pts, rx=r0, ry=r0, segs=18, up=(0.0, 0.0, 1.0), radius_fn=rad), None, EEL_DARK, color_fn=colour,
          ow=0.9)

    def frame_at(u):
        f_ = min(u * n, n - 1e-6)
        i = int(f_)
        c = [lerp(pts[i][q], pts[i + 1][q], f_ - i) for q in range(3)]
        t = v_norm(v_sub(pts[min(n, i + 1)], pts[i]))
        side = v_norm((-t[1], t[0], 0.0))           # in the plane of the bend
        return c, t, side

    # a low fin from mid-back round the tail tip, in the plane of the bend so it shows in silhouette
    def fin_fn(sgn, u0):
        def fin(a, v):
            u = lerp(u0, 1.0, a)
            c, t, side = frame_at(u)
            r = r0 * rad(u)
            w = 0.022 * smooth(0.0, 0.2, a) * (1.0 + 0.5 * smooth(0.8, 1.0, a))
            o = r * 0.8 + v * w
            return (c[0] + side[0] * sgn * o, c[1] + side[1] * sgn * o, c[2])
        return fin

    # the eel's long ribbon fins: one from mid-back, one from the vent, both running into the tail
    k.add(surface(fin_fn(1.0, 0.42), 70, 3, hint=(0.0, 0.0, 1.0), thick=0.008), None, EEL_DARK, ow=0.5)
    k.add(surface(fin_fn(-1.0, 0.55), 60, 3, hint=(0.0, 0.0, 1.0), thick=0.008), None, EEL_DARK, ow=0.5)
    c, t, side = frame_at(0.98)
    tipr = r0 * 0.25
    k.add(superellipsoid(tipr * 2.2, tipr * 1.2, 0.008, 1, 1, 10, 6),
          m_from_basis(t, side, (0.0, 0.0, 1.0), (c[0] + t[0] * 0.01, c[1] + t[1] * 0.01, c[2])), EEL_DARK, ow=0.4)
    # small side fins just behind the head, swept back
    c, t, side = frame_at(0.15)
    r = r0 * rad(0.15)
    for sg in (-1.0, 1.0):
        root = (c[0] + side[0] * sg * r * 0.85, c[1] + side[1] * sg * r * 0.85, c[2] + 0.012)
        out = v_norm((side[0] * sg * 0.75 + t[0] * 0.66, side[1] * sg * 0.75 + t[1] * 0.66, 0.0))
        k.add(superellipsoid(0.028, 0.017, 0.007, 1, 1, 10, 6),
              m_from_basis(out, v_norm((-out[1], out[0], 0.0)), (0.0, 0.0, 1.0),
                           (root[0] + out[0] * 0.022, root[1] + out[1] * 0.022, root[2])), EEL_DARK, ow=0.5)
    # small plain eyes on the sides of the head, and a straight mouth line across the snout
    ink = col("#0c0a0c")
    c, t, side = frame_at(0.07)
    r = r0 * rad(0.07)
    for sg in (-1.0, 1.0):
        e = (c[0] + side[0] * sg * r * 0.8, c[1] + side[1] * sg * r * 0.8, c[2] + r * 0.56)
        k.sphere(e, 0.01, ink, ow=0.0)
    c, t, side = frame_at(0.022)
    r = r0 * rad(0.022)
    k.tube([(c[0] - side[0] * r * 0.8, c[1] - side[1] * r * 0.8, c[2] + r * 0.62),
            (c[0] + side[0] * r * 0.8, c[1] + side[1] * r * 0.8, c[2] + r * 0.62)],
           col("#5a5250"), rx=0.004, ry=0.004, segs=5, ow=0.0)
    # iron hook through the jaw and a cord up to the pole
    k.tube([(x, top_y + 0.01, z), (x, top_y + 0.05, z), (x + 0.025, top_y + 0.08, z)], PAL["iron"], rx=0.008,
           ry=0.008, segs=6, ow=0.4)
    k.tube([(x + 0.025, top_y + 0.08, z), (x + 0.025, HANG_Y, z)], col("#d9c49a"), rx=0.006, ry=0.006, segs=5, ow=0.3)


def hanging_rail(k):
    """A bamboo pole across the front posts, under the beam, that the eels hang from."""
    k.tube([(-POST_X + 0.05, HANG_Y, HANG_Z), (POST_X - 0.05, HANG_Y, HANG_Z)], PAL["bamboo"], rx=0.03, ry=0.03,
           segs=10, ow=0.7)
    for x in (-0.9, 0.0, 0.9):
        k.box((x, HANG_Y, HANG_Z), (0.035, 0.034, 0.034), PAL["bambooDark"], r=0.012, ow=0.0)


def eel_fillets(k, n_pieces):
    """Grilled eel as it is served: short flat butterflied fillets, smooth and glossy amber with
    darker grilled edges, each on two skewers, propped on the grill and tilted toward the street.
    No stripes, ridges or ragged edges (those read as ribs and bacon)."""
    xs = [GRILL["cx"] + 0.32 * (i - (n_pieces - 1) / 2) for i in range(n_pieces)]
    # an eel opened flat is about two and a half times as wide as its body
    L, W, th, tilt = 0.29, 0.22, 0.016, 0.5
    y0 = GRILL["top"] + 0.07
    for xi, cx in enumerate(xs):
        cz = GRILL["z"] - W / 2 + 0.04

        def place(lx, ly, lz, cx=cx, cz=cz):
            zr = lz - W / 2
            ca, sa = math.cos(tilt), math.sin(tilt)
            return (cx + lx, y0 + ly * ca - zr * sa, cz + W / 2 + ly * sa + zr * ca)

        def top(u, v, place=place):
            ex, ez = abs(2 * u - 1), abs(2 * v - 1)
            corner = max(0.0, (ex ** 5 + ez ** 5) ** 0.2 - 0.78) / 0.22
            lx = (u - 0.5) * L * (1 - 0.12 * corner)
            lz = (v - 0.5) * W * (1 - 0.16 * corner)
            puff = 0.006 * (1 - ez ** 2.5) * (1 - ex ** 4)
            # a little unevenness along the edges, so it is not a moulded bar
            lz *= 1 + 0.02 * math.sin(u * 17 + cx * 5) * ez ** 3
            lx *= 1 + 0.015 * math.sin(v * 13 + cx * 3) * ex ** 3
            return place(lx, puff, lz)

        def colour(p, cx=cx):
            # glossy brown glaze on top, deepening toward the rim; black grilled skin on the sides
            ca, sa = math.cos(tilt), math.sin(tilt)
            dy, dz = p[1] - y0, p[2] - (GRILL["z"] - W / 2 + 0.04) - W / 2
            lz = -dy * sa + dz * ca + W / 2
            ly = dy * ca + dz * sa
            if ly < -th * 0.55:
                # the skin side: black, with the pale belly stripe down its middle, as on real kabayaki
                return EEL_WHITE if abs(lz / W - 0.5) < 0.12 else EEL_DARK
            if ly < -th * 0.15:
                return EEL_DARK            # black skin showing as a thin edge round the fillet
            u_, w_ = (p[0] - cx) / L, lz / W
            ex, ez = abs(2 * u_), abs(2 * w_ - 1)
            # glaze pooled amber in places, caramelised dark brown in others, charred near the edges
            m = (math.sin(u_ * 19 + w_ * 7 + cx * 4) + math.sin(u_ * 7 - w_ * 23 + cx) * 0.8
                 + math.sin(u_ * 31 + w_ * 13) * 0.4) / 2.2
            dark = min(1.0, max(0.0, 0.32 + 0.38 * m))
            c = [lerp(GLAZE_AMBER[q], GLAZE_DARK[q], dark) for q in range(3)]
            rim = max(ex, ez) ** 7
            c = [lerp(c[q], CHAR[q], 0.75 * rim) for q in range(3)]
            return (c[0], c[1], c[2], 0.0)

        k.add(surface(top, 28, 16, hint=(0.0, 1.0, 0.0), thick=th), None, GLAZE, color_fn=colour, ow=0.8)
        # two skewers through it, side by side, ends out toward the front
        for sx in (-0.085, 0.085):
            a = place(sx, -0.008, -W / 2 - 0.05)
            b = place(sx * 1.25, -0.008, W / 2 + 0.18)
            k.tube([a, b], PAL["bamboo"], rx=0.008, ry=0.008, segs=6, ow=0.5)


def tare_pot(k, p):
    x, y, z = p
    k.lathe([(0, 0), (0.12, 0), (0.17, 0.08), (0.18, 0.18), (0.14, 0.27), (0.12, 0.29), (0.13, 0.31), (0, 0.31)],
            (x, y, z), col("#4a2c24"), segs=24)
    k.lathe([(0, 0.0), (0.115, 0.0), (0.115, 0.01), (0, 0.01)], (x, y + 0.29, z), col("#2a120c"), segs=20, ow=0.0)
    k.tube([(x + 0.02, y + 0.22, z), (x + 0.16, y + 0.55, z - 0.08)], PAL["hinoki"], rx=0.018, ry=0.018, segs=6)
    k.box((x + 0.16, y + 0.56, z - 0.08), (0.03, 0.04, 0.02), PAL["hinoki"], r=0.01)


def fan(k, cx, cy, cz, r=0.3, lean=0.0):
    """Big round uchiwa standing in a bamboo holder: cream paper, red rim, an indigo wave."""
    def disc(rr, dz):
        return surface(lambda u, v: (cx + math.cos(u * 2 * math.pi) * rr * v,
                                     cy + math.sin(u * 2 * math.pi) * rr * v * 0.94, cz + dz), 40, 4,
                       hint=(0.0, 0.0, 1.0), thick=0.012)

    k.add(disc(r, 0.0), None, col("#b8352e"), ow=0.8)
    k.add(disc(r * 0.86, 0.008), None, PAL["cream"], ow=0.0)
    # seigaiha waves: three overlapping scallops of nested arcs across the lower half
    for wx in (-0.42, 0.0, 0.42):
        for ring in (0.36, 0.24, 0.12):
            arc = []
            for i in range(17):
                a = math.pi * i / 16
                arc.append((cx + (wx + math.cos(a) * ring) * r, cy - 0.5 * r + math.sin(a) * ring * r * 0.95,
                            cz + 0.024 + 0.002 * (wx == 0.0)))
            k.tube(arc, PAL["indigoCloth"], rx=0.014, ry=0.008, segs=6, ow=0.0)
    for i in range(9):
        a = math.pi * 2 * i / 9
        k.tube([(cx, cy - r * 0.9, cz + 0.016), (cx + math.cos(a) * r * 0.82, cy + math.sin(a) * r * 0.78, cz + 0.016)],
               col("#d9c49a"), rx=0.004, ry=0.004, segs=4, ow=0.0)
    k.tube([(cx, cy - r * 0.94, cz), (cx, cy - r - 0.3, cz)], PAL["bamboo"], rx=0.025, ry=0.025, segs=8)


def interior(k):
    amber_lo, amber_hi = (1.0, 0.6, 0.24), (1.0, 0.86, 0.52)

    def amber(p):
        t = min(max((p[1] - 0.2) / (2.0 + LIFT), 0.0), 1.0)
        return (lerp(amber_lo[0], amber_hi[0], t), lerp(amber_lo[1], amber_hi[1], t),
                lerp(amber_lo[2], amber_hi[2], t), 0.6)

    k.box((0, 1.13 + LIFT / 2, -0.82), (1.38, 1.0 + LIFT / 2, 0.035), col("#ffb04a", 0.9), mat=MAT["interior"], r=0.015, ow=0.3,
          color_fn=amber)
    for x in (0.14, 0.98):
        k.box((x, 1.15 + LIFT / 2, -0.77), (0.034, 0.98 + LIFT / 2, 0.025), PAL["cedarDark"], r=0.012, ow=0.6)
    for s in (-1, 1):
        k.box((s * 1.42, 1.13 + LIFT / 2, -0.3), (0.025, 1.0 + LIFT / 2, 0.55), PAL["cedar"], r=0.012)
    # small shelves only at the sides, so the eels hang against plain bright wall
    # a shelf of lacquered eel boxes over the grill half; the eels' half keeps plain bright wall
    sy = 1.72
    k.box((0.7, sy, -0.68), (0.62, 0.03, 0.12), PAL["hinoki"], r=0.015)
    for i, x in enumerate((0.3, 0.7, 1.1)):
        k.box((x, sy + 0.1, -0.68), (0.16, 0.07, 0.1), PAL["lacquer"] if i % 2 else col("#1f1416"), r=0.02)
        k.box((x, sy + 0.1, -0.575), (0.13, 0.04, 0.006), col("#c8303c") if i % 2 else PAL["goldDeep"], r=0.004,
              ow=0.0)
    # short indigo noren tucked at the outer pillars + a shallow valance: the centre stays open
    nz, ntop = 0.32, 2.12 + LIFT
    k.add(surface(lambda u, v: ((u - 0.5) * 2.9, ntop - v * 0.08, nz + 0.006 * math.sin(u * math.pi * 16) * v),
                  60, 2, hint=(0, 0, 1), thick=0.015), None, PAL["indigoCloth"], ow=0.6)


def base():
    k = Kit()
    frame(k)
    counter(k)
    grill(k)
    interior(k)
    tare_pot(k, (-1.5, COUNTER_TOP + 0.07, 0.88))
    hanging_rail(k)
    return k


def localised(kit, origin):
    """The kit moved so `origin` becomes its own origin, for a part that pivots there; colours
    stay where they were painted (color_fn reads the original position)."""
    out = Kit()
    back = m_translate((-origin[0], -origin[1], -origin[2]))
    for part in kit.parts:
        q = dict(part)
        q["matrix"] = m_mul(back, part["matrix"])
        fn = part["color_fn"]
        if fn:
            q["color_fn"] = lambda p, fn=fn: fn((p[0] + origin[0], p[1] + origin[1], p[2] + origin[2]))
        out.parts.append(q)
    return out


FAN_AT = m_chain(m_translate((1.58, COUNTER_TOP + 0.07 + 0.47, 1.06)), m_rot_y(-0.35), m_rot_x(-0.45))


def pip_housing(n, gold=False):
    k = Kit()
    lenses = pip_bar(k, PIP_C, n, 0.235, r_lens=0.064, bar=(0.15 + 0.12 * n, 0.1, 0.022), bar_color=col("#2a1915"))
    return k, lenses


def griddle(level):
    k = Kit()
    if level == "full":
        eel_fillets(k, 4)
    else:
        eel_fillets(k, 2)
    return k


def counter_stock(level):
    """Lacquered eel boxes (jubako) stacked at the right end of the counter."""
    k = Kit()
    n = 3 if level == "full" else 1
    for i in range(n):
        y = COUNTER_TOP + 0.07 + 0.065 + i * 0.13
        k.box((1.62, y, 0.72), (0.2, 0.06, 0.12), col("#1f1416"), r=0.02)
        k.box((1.62, y, 0.72), (0.205, 0.022, 0.125), PAL["lacquer"], r=0.008, ow=0.0)
    k.box((1.62, COUNTER_TOP + 0.07 + 0.13 * n + 0.012, 0.72), (0.05, 0.012, 0.13), PAL["crimson"], r=0.006, ow=0.0)
    return k


def main():
    reset_scene()
    root = empty("StallUnagi")
    kit_object("Base", base(), root)
    housing, lenses = pip_housing(5)
    kit_object("PipHousing", housing, root)
    pips = empty("Pips", parent=root)
    for i, lens in enumerate(lenses):
        kit_object("Pip_%d" % (i + 1), lens, pips)
    tiers = food_roof(ROOF["hw"], ROOF["zF"], ROOF["zB"], ROOF["yE"], upper=float(os.environ.get("ROOF_UPPER", "0.7")))
    roof = empty("Roof", parent=root)
    for t in ("T1", "T2", "T3"):
        kit_object("Roof_" + t, tiers[t], roof)
    stock = empty("Stock", parent=root)
    kit_object("Griddle_Full", griddle("full"), stock)
    kit_object("Griddle_Half", griddle("half"), stock)
    kit_object("Counter_Full", counter_stock("full"), stock)
    kit_object("Counter_Half", counter_stock("half"), stock)
    for i, (x, ln, sd, fl) in enumerate(EELS):
        eel = Kit()
        hanging_eel(eel, x, HANG_Z, EEL_TOP, ln, sd, fl)
        hook = (x, HANG_Y, HANG_Z)
        kit_object("Eel_%d" % (i + 1), localised(eel, hook), empty("Sway_%d" % (i + 1), hook, root))
    fan_kit = Kit()
    fan(fan_kit, 0.0, 0.0, 0.0, 0.2)
    kit_object("Fan", fan_kit, empty("ServeFan", parent=root, matrix=FAN_AT))
    empty("LanternHook_L", HOOKS[0], root)
    empty("LanternHook_R", HOOKS[1], root)
    empty("Anchor_LightMain", (0, 2.0 + LIFT, -0.35), root)
    empty("Anchor_LightHot", (GRILL["cx"], GRILL["top"] - 0.08, GRILL["z"] + 0.1), root)
    # no Anchor_Steam_*: the shared steam puffs cluttered the small fillets and drifted over the
    # eels, so this stall has no steam (StreetStall then makes none)
    print("[unagi] roof ridge %.2f top %.2f" % (tiers["ridge_y"], tiers["top_y"]))
    export_glb(out_path("assets/models/stall_unagi.glb"))


main()

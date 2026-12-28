"""Guest props (headgear and hand-held items) -> assets/models/prop_*.glb

Every guest is the one shared Basic Spirit Guest (spirit_base.glb). A guest's identity
comes from at most two props: one on the crown (Anchor_Hat) and one in a hand
(Anchor_Hand_R / Anchor_Hand_L, which SpiritRig adds at the stubby arm tips). The body
colour is never changed per guest: it is reserved for game state (rarity, status, bosses).
Which props a guest wears lives in assets/models/guest_props.json, read by
src/street3d/guest_props.gd.

Props use the stall channel layout (COLOR_0 rgb = base colour, a = emissive;
UV2 = (material code, ink weight)) so Godot gives them the shared edo_toon finish and the
stall sumi outline, exactly like stalls and enhancement lanterns.

Conventions (study space: +Y up, +Z toward the camera, units = spirit_base.glb units, where
the spirit is 1.33 tall):
  hat props    origin = the spirit's crown top (Anchor_Hat). The head below it is an
               ellipsoid centred at (0, -HEAD["ry"], 0) with radii HEAD["rx"/"ry"/"rz"].
  hand props   origin = the grip, in the middle of the stubby hand. Built pointing up
               (+Y); guest_props.json turns them into the arm's frame.

Run: blender --background --factory-startup --python tools/blender/build_props.py [-- --out-dir=DIR]

Node layout: Prop_<Name> (one mesh, origin at the attach point).
"""

import math
import random
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import (  # noqa: E402
    accumulate_normals,
    boundary_from_inside,
    Geom,
    orient_all,
    Kit,
    MAT,
    clamp,
    col,
    empty,
    export_glb,
    kit_object,
    lathe_smooth,
    loft,
    m_chain,
    m_from_basis,
    m_ident,
    m_rot_x,
    m_rot_z,
    m_translate,
    out_path,
    reset_scene,
    smooth,
    superellipsoid,
    surface,
    v_add,
    v_dot,
    v_len,
    v_norm,
    v_scale,
    v_sub,
    wrap_emblem,
)
from edo_stall_kit import PAL, tassel  # noqa: E402

# Head of the baked spirit (build_spirit.py A, B, C x RIG_SCALE), relative to the crown top.
HEAD = {"rx": 0.69 * 0.66, "ry": 0.68 * 0.66, "rz": 0.655 * 0.66}


def _part(kit, pivot):
    """A moving part: geometry built in prop space, re-centred on its pivot (main() puts the part's
    node at the pivot), for GuestProps to spin or sway."""
    part = Kit()
    part.merge(kit, m_translate((-pivot[0], -pivot[1], -pivot[2])))
    return part, pivot


def scaled(g, sx, sy, sz):
    """Non-uniform scale of a Geom (normals use the inverse-transpose)."""
    pos = [(p[0] * sx, p[1] * sy, p[2] * sz) for p in g.pos]
    nrm = [v_norm((n[0] / sx, n[1] / sy, n[2] / sz)) for n in g.nrm]
    return Geom(pos, nrm, list(g.idx), g.uv)


def ring(radius, y, z_mul=1.0, n=48, a0=0.0, a1=2 * math.pi):
    """Points on a horizontal (elliptical) arc; angle 0 = front (+Z), positive toward +X."""
    return [(math.sin(a0 + (a1 - a0) * i / n) * radius, y, math.cos(a0 + (a1 - a0) * i / n) * radius * z_mul)
            for i in range(n + 1)]


# --------------------------------------------------------------------------
# Samurai kabuto (hat): crimson-lacquer bowl, flared neck guard, gold kuwagata horns
# --------------------------------------------------------------------------

KABUTO = {
    "R": 0.47,  # dome radius at the rim (the head is ~0.40 wide there)
    "zmul": 0.94,  # depth vs width (the head is slightly shallower front to back)
    "yRim": -0.27,  # rim height below the crown, well above the eyes
    "Hd": 0.28,  # dome height above the rim lip
    "lip": 0.045,  # gold rim band height
    "guardA": math.radians(66),  # neck guard spans the back and sides, front kept open
    "guardDrop": 0.15,  # neck guard height (stays above the arms in every pose)
    "guardFlare": 0.2,  # how far the guard's hem flares out (wide, umbrella-like, so it reads from the front)
    "visorA": math.radians(58),
}


def _sstep(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def kabuto_kit():
    """One clean, layered helmet: every part either sits on another or tucks under the gold
    rim band, so nothing pierces anything (seams hide under the band)."""
    k = Kit()
    R, zm, y_rim, hd, lip = KABUTO["R"], KABUTO["zmul"], KABUTO["yRim"], KABUTO["Hd"], KABUTO["lip"]
    lacquer, lacquer_deep = PAL["crimson"], PAL["crimsonDeep"]
    gold, visor = PAL["gold"], PAL["plum"]

    # dome (hachi): a round, slightly squat bowl whose foot tucks inside the rim band
    prof = []
    n = 18
    for i in range(n + 1):
        ph = (i / n) * math.pi / 2
        prof.append((R * math.cos(ph) if i < n else 0.0, y_rim + lip * 0.6 + hd * math.sin(ph)))
    k.add(scaled(lathe_smooth(prof, 48), 1.0, 1.0, zm), m_ident(), lacquer)
    # gold rim band (koshimaki): a closed rounded ring hiding the dome, visor and guard seams
    band = [(R - 0.012, y_rim - 0.008), (R + 0.022, y_rim - 0.008), (R + 0.034, y_rim + 0.012),
            (R + 0.03, y_rim + lip * 0.8), (R + 0.012, y_rim + lip), (R - 0.012, y_rim + lip)]
    band.append(band[0])
    k.add(scaled(lathe_smooth(band, 48), 1.0, 1.0, zm), m_ident(), gold, mat=MAT["gold"])
    # dark lining under the brim: closes the gap between the band and the head so no sliver of
    # head shows under the rim; it stops just short of the head surface
    y_in = y_rim - 0.03
    dy = y_in + HEAD["ry"]
    r_head = HEAD["rx"] * math.sqrt(max(0.0, 1 - (dy / HEAD["ry"]) ** 2))
    k.add(scaled(lathe_smooth([(r_head + 0.008, y_in), (R - 0.004, y_rim + 0.004)], 48), 1.0, 1.0, zm), m_ident(),
          visor, ow=0.0)
    # gold top knob (tehen), seated into the dome's crown
    top = y_rim + lip * 0.6 + hd
    k.lathe([(0.0, -0.02), (0.07, -0.02), (0.068, 0.012), (0.045, 0.03), (0.0, 0.036)], (0.0, top, 0.0), gold,
            segs=24, mat=MAT["gold"])

    # visor (mabizashi): a rounded dark lacquer peak whose inner edge starts under the band
    av = KABUTO["visorA"]

    def visor_fn(u, v):
        a = -av + 2 * av * u
        reach = 0.1 * (0.4 + 0.6 * math.sin(math.pi * u))
        r = R + 0.004 + reach * v
        return (math.sin(a) * r, y_rim - 0.004 + 0.03 * v * v, math.cos(a) * r * zm)

    k.add(surface(visor_fn, 32, 4, hint=(0.0, 1.0, 0.0), thick=0.018), m_ident(), visor)

    # neck guard (shikoro) with turned-back side flaps (fukigaeshi): ONE swept, thickened sheet.
    # Its top edge starts under the band; the radius only grows going down, so it never folds into
    # itself. The lame bands and the gilded hem are painted, not modelled, so nothing pokes through.
    ga, drop, flare = KABUTO["guardA"], KABUTO["guardDrop"], KABUTO["guardFlare"]
    a0, a1 = ga, 2 * math.pi - ga
    y_top = y_rim + 0.006
    hook, hook_len = 0.12, 0.075  # share of u per side, and length of the turned-back flaps

    def guard_fn(u, v):
        r0 = R + 0.004 + flare * v ** 0.9 + _sstep(0.44, 0.56, v) * 0.016
        y = y_top - drop * v
        # the middle of the sheet is the flared guard round the back; each end continues into a
        # flap that turns outward until its face looks toward the camera (fukigaeshi)
        if hook < u < 1 - hook:
            a = a0 + (a1 - a0) * (u - hook) / (1 - 2 * hook)
            return (math.sin(a) * r0, y, math.cos(a) * r0 * zm)
        side = -1.0 if u <= hook else 1.0
        w = (hook - u) / hook if u <= hook else (u - (1 - hook)) / hook
        a = a0 if side < 0 else a1
        base = (math.sin(a) * r0, math.cos(a) * r0 * zm)
        n = (math.sin(a), math.cos(a))  # outward
        t = (-side * math.cos(a), side * math.sin(a))  # along the arc, toward the front
        t = (t[0], t[1]) if t[1] > 0 else (-t[0], -t[1])
        px, pz = base
        steps = 10
        for i in range(int(w * steps * 4)):
            ph = math.radians(85) * (i / (steps * 4))
            d = (t[0] * math.cos(ph) + n[0] * math.sin(ph), t[1] * math.cos(ph) + n[1] * math.sin(ph))
            px += d[0] * hook_len / (steps * 4)
            pz += d[1] * hook_len / (steps * 4)
        return (px, y + 0.02 * w * v, pz)

    def guard_col(p):
        r = math.hypot(p[0], p[2] / zm)
        v = max(0.0, min(1.0, (r - R) / (flare + 0.02)))
        if v > 0.9 and abs(math.atan2(p[0], p[2])) > a0:
            return gold  # gilded hem edge round the back
        return lacquer_deep if v < 0.5 else lacquer

    k.add(surface(guard_fn, 72, 8, hint=(0.0, 1.0, 0.0), thick=0.02), m_ident(), lacquer, color_fn=guard_col)
    # gold studs on the flaps' faces
    for u in (0.03, 0.97):
        p = guard_fn(u, 0.35)
        k.sphere((p[0], p[1], p[2] + 0.014), 0.03, gold, sy=0.9, mat=MAT["gold"])

    # crest (maedate): a gold mount on the dome's brow, kuwagata horns rising in a V, a sun disc
    y_m = y_rim + lip + 0.045
    ph = math.asin(max(0.0, min(1.0, (y_m - (y_rim + lip * 0.6)) / hd)))
    z_dome = R * math.cos(ph) * zm
    k.box((0.0, y_m, z_dome + 0.008), (0.07, 0.04, 0.03), gold, r=0.016, mat=MAT["gold"])
    for s in (-1, 1):
        pts = []
        for i in range(14):
            t = i / 13
            x = s * (0.035 + 0.23 * math.sin(t * math.pi * 0.5) ** 1.35)
            y = y_m + 0.02 + 0.46 * t
            z = z_dome + 0.03 + 0.03 * math.sin(t * math.pi) - 0.02 * t
            pts.append((x, y, z))
        k.tube(pts, gold, rx=0.032, ry=0.022, segs=12, radius_fn=lambda t: 1.0 - 0.45 * t, mat=MAT["gold"])
        k.sphere(pts[-1], 0.024, gold, mat=MAT["gold"])
    disc = scaled(superellipsoid(0.07, 0.07, 0.07, 1, 1, 24, 12), 1.0, 1.0, 0.3)
    k.add(disc, m_translate((0.0, y_m + 0.02, z_dome + 0.045)), gold, mat=MAT["gold"])
    sun = scaled(superellipsoid(0.045, 0.045, 0.045, 1, 1, 20, 10), 1.0, 1.0, 0.3)
    k.add(sun, m_translate((0.0, y_m + 0.02, z_dome + 0.062)), PAL["crimson"], ow=0.0)
    return k


# --------------------------------------------------------------------------
# Samurai katana (hand): sheathed, chunky, plum lacquer scabbard with gold fittings
# --------------------------------------------------------------------------

KATANA = {"grip": 0.085, "saya": 0.36}


def katana_kit():
    """Short, chunky sheathed katana. Origin = the middle of the grip, so the round stubby hand
    closes over the handle; the guard sits just above the fist."""
    k = Kit()
    gold, brass, wrap = PAL["gold"], PAL["brass"], PAL["indigoCloth"]
    saya, cord = PAL["lacquer"], PAL["gold"]
    g = KATANA["grip"]

    # handle (tsuka): indigo wrap, gold pommel cap seated on its end
    k.tube([(0.0, -g, 0.0), (0.0, 0.0, 0.0), (0.0, g, 0.0)], wrap, rx=0.034, ry=0.028, segs=12)
    k.lathe([(0.0, 0.0), (0.038, 0.0), (0.04, 0.022), (0.026, 0.034), (0.0, 0.036)], (0.0, -g - 0.012, 0.0), gold,
            segs=16, mat=MAT["gold"])
    # guard (tsuba): a chunky rounded disc, then a gold collar (habaki)
    y_t = g + 0.004
    k.lathe([(0.0, 0.0), (0.078, 0.0), (0.086, 0.012), (0.078, 0.024), (0.0, 0.024)], (0.0, y_t, 0.0), brass,
            segs=28, mat=MAT["gold"])
    k.lathe([(0.0, 0.0), (0.04, 0.0), (0.04, 0.03), (0.0, 0.03)], (0.0, y_t + 0.02, 0.0), gold, segs=16,
            mat=MAT["gold"])
    # scabbard (saya): gentle backward curve, slightly flattened; its mouth tucks into the collar
    y0 = y_t + 0.035
    L = KATANA["saya"]
    pts = [(0.0, y0 + L * i / 10, -0.035 * (i / 10) ** 2) for i in range(11)]
    k.tube(pts, saya, rx=0.04, ry=0.03, segs=14, radius_fn=lambda t: 1.0 - 0.1 * t)
    tip = pts[-1]
    k.lathe([(0.0, -0.02), (0.037, -0.02), (0.036, 0.01), (0.022, 0.03), (0.0, 0.036)], tip, gold, segs=16,
            mat=MAT["gold"])
    # two snug gold cord wraps just below the mouth of the scabbard
    for y in (y0 + 0.05, y0 + 0.085):
        k.tube(ring(0.043, y, 0.76, 20), cord, rx=0.012, ry=0.012, segs=8, closed=True, ow=0.5)
    return k


# --------------------------------------------------------------------------
# Lantern Bearer (the lantern herald): after the Edo lantern carrier who walked ahead of guests on
# dark roads, and the okuri-chochin, the ghost lantern of the Seven Wonders of Honjo that floats
# ahead of night travellers. Black lacquer, washi cream, vermilion and gold only (stall palette).
# --------------------------------------------------------------------------

LACQUER = col("#2a1d2e")  # black lacquer (plum-black, never pure black)
LACQUER_HI = col("#3d2a40")
WASHI = col("#fbe7bc", 0.86)  # lit washi paper (emissive)
VERMILION = col("#d2412f")

# A real jingasa is a shallow cone (about 23 degrees) worn on the head. The underside's slope is
# set so it rests on the crown between r 0.14 and 0.22 and the brim stands about 15 cm clear of
# the head outside that, so the hat sits on the head instead of hovering above it.
JINGASA = {"R": 0.5, "yApex": 0.06, "slope": 0.42, "round": 0.06, "thick": 0.024}


def jingasa_y(r):
    """Top surface of the jingasa: a straight cone with a softly rounded apex."""
    e = JINGASA["round"]
    return JINGASA["yApex"] - JINGASA["slope"] * (math.hypot(r, e) - e)


def jingasa_kit():
    """Lightweight lacquered travel hat (jingasa) with a gold crest on the brow, a gold-lined rim
    and a vermilion underside. It rests on the crown; a dark inner band hides the seam."""
    k = Kit()
    R, t = JINGASA["R"], JINGASA["thick"]
    gold = PAL["gold"]
    top = [(0.0, JINGASA["yApex"])] + [(R * i / 20, jingasa_y(R * i / 20)) for i in range(1, 21)]

    def lacquer_col(p):
        r = math.hypot(p[0], p[2])
        return LACQUER_HI if 0.62 * R < r < 0.7 * R else LACQUER  # one soft lacquer ring

    k.lathe(list(reversed(top)), (0.0, 0.0, 0.0), LACQUER, segs=72, color_fn=lacquer_col)
    k.lathe([(r, y - t) for r, y in top], (0.0, 0.0, 0.0), VERMILION, segs=72, ow=0.0)
    # gold-lined rolled rim
    k.tube(ring(R - 0.006, jingasa_y(R) - t * 0.5, 1.0, 72), gold, rx=0.018, ry=0.018, segs=8, closed=True,
           mat=MAT["gold"], ow=0.7)
    # small gold finial
    k.lathe([(0.0, -0.015), (0.04, -0.015), (0.038, 0.01), (0.02, 0.028), (0.0, 0.034)],
            (0.0, JINGASA["yApex"], 0.0), gold, segs=20, mat=MAT["gold"])
    # gold janome crest on the front slope: dark backing, gold ring, lacquer eye (stacked reliefs)
    a = 0.0
    r_c = R * 0.5

    def slope_map(u, v, h):
        # u across, v up the slope, h out of the surface; centred on the front at radius r_c
        r = r_c - v * 1.6
        y = jingasa_y(r)
        ang = a + u / max(r, 1e-3)
        n = v_norm((math.sin(ang) * 0.42, 1.0, math.cos(ang) * 0.42))
        return (math.sin(ang) * r + n[0] * h, y + n[1] * h, math.cos(ang) * r + n[2] * h)

    def disc(rad):
        return lambda u, v: math.hypot(u, v) < rad

    k.add(wrap_emblem(disc(0.075), slope_map, (0.0, 0.0), 0.1, 48, 4, 0.006, -0.012), None, LACQUER, ow=0.0)
    k.add(wrap_emblem(disc(0.064), slope_map, (0.0, 0.0), 0.09, 48, 4, 0.012, -0.008), None, gold,
          mat=MAT["gold"], ow=0.0)
    k.add(wrap_emblem(disc(0.032), slope_map, (0.0, 0.0), 0.05, 40, 3, 0.017, -0.004), None, LACQUER, ow=0.0)
    # inner band: from the underside down to just above the head surface
    y_in = -0.085
    dy = y_in + HEAD["ry"]
    r_head = HEAD["rx"] * math.sqrt(max(0.0, 1 - (dy / HEAD["ry"]) ** 2))
    r_top = max(r_head + 0.012, 0.29)
    k.add(scaled(lathe_smooth([(r_head + 0.014, y_in), (r_top, jingasa_y(r_top) - t - 0.004)], 48), 1.0, 1.0,
                 HEAD["rz"] / HEAD["rx"]), m_ident(), LACQUER, ow=0.0)
    return k


YUMIHARI = {"R": 0.12, "H": 0.4, "yBot": 0.16, "grip": 0.075, "bowOut": 0.11}


def yumihari_kit():
    """Bow lantern (yumihari-chochin): a ribbed washi cylinder held taut between lacquer caps by a
    bamboo bow whose lower end is the handle. Origin = the grip on the handle; the lantern stands
    upright above the fist, so nothing dangles into the body. Returns (kit, light centre)."""
    k = Kit()
    R, H, y_b = YUMIHARI["R"], YUMIHARI["H"], YUMIHARI["yBot"]
    y_t = y_b + H
    gold, bamboo, bamboo_dark = PAL["gold"], col("#c9a061"), col("#8a5f2c")

    # ribbed washi body (the ribs are real geometry, like the stall lanterns)
    def r_at(y):
        tt = clamp((y - y_b) / H, 0.0, 1.0)
        rib = 1 - 0.028 * (abs(math.sin(math.pi * tt * 11)) ** 0.7)
        return R * (0.9 + 0.1 * math.sin(math.pi * tt)) * rib

    prof = [(0.0, y_b)] + [(r_at(y_b + H * i / 120), y_b + H * i / 120) for i in range(121)] + [(0.0, y_t)]
    k.lathe(prof, (0.0, 0.0, 0.0), WASHI, segs=40, mat=MAT["paper"], ow=0.85)

    # lacquer caps with gold edge rings
    for y, up in ((y_t, 1), (y_b, -1)):
        k.lathe([(0.0, 0.0), (R * 0.98, 0.0), (R * 1.04, 0.012 * up), (R * 1.04, 0.034 * up), (R * 0.9, 0.046 * up),
                 (0.0, 0.046 * up)], (0.0, y - 0.006 * up, 0.0), LACQUER, segs=40)
        k.tube(ring(R * 1.045, y + 0.012 * up, 1.0, 40), gold, rx=0.008, ry=0.008, segs=6, closed=True,
               mat=MAT["gold"], ow=0.0)

    # vermilion janome crest on the front: dark backing, vermilion ring, washi eye (stacked reliefs)
    y_mid = (y_t + y_b) / 2

    def body_map(u, v, h):
        y = y_mid + v
        r = r_at(y) + h
        ang = u / max(r_at(y), 1e-3)
        return (r * math.sin(ang), y, r * math.cos(ang))

    def disc(rad):
        return lambda u, v: math.hypot(u, v) < rad

    k.add(wrap_emblem(disc(0.1), body_map, (0.0, 0.0), 0.13, 64, 5, 0.006, -0.02), None, LACQUER, ow=0.0)
    # the crest is painted on the paper, so it glows with the lantern
    k.add(wrap_emblem(disc(0.088), body_map, (0.0, 0.0), 0.12, 64, 5, 0.012, -0.015), None, col("#e0452f", 0.55),
          mat=MAT["paper"], ow=0.0)
    k.add(wrap_emblem(disc(0.044), body_map, (0.0, 0.0), 0.06, 48, 4, 0.018, -0.01), None, WASHI,
          mat=MAT["paper"], ow=0.0)

    # bamboo bow: the handle below the bottom cap, then an arc out to the side and back up to a
    # hook over the top cap (outward = +x, behind = -z, so it shows in the 2.5D view)
    g = YUMIHARI["grip"]
    k.tube([(0.0, -g, 0.0), (0.0, 0.0, 0.0), (0.0, y_b - 0.05, 0.0)], bamboo_dark, rx=0.022, ry=0.022, segs=10)
    k.lathe([(0.0, 0.0), (0.026, 0.0), (0.026, 0.02), (0.0, 0.024)], (0.0, -g - 0.012, 0.0), gold, segs=14,
            mat=MAT["gold"])
    out = YUMIHARI["bowOut"]
    bow = []
    for i in range(25):
        f = i / 24
        y = (y_b - 0.05) + (y_t + 0.07 - (y_b - 0.05)) * f
        s = math.sin(math.pi * f)
        d = R + out * s if 0.08 < f < 0.92 else R * (f / 0.08 if f <= 0.08 else (1 - f) / 0.08)
        bow.append((d * 0.72, y, -d * 0.69))
    k.tube(bow, bamboo, rx=0.014, ry=0.014, segs=8, ow=0.8)
    # top hook over the cap, and a short cord with a vermilion tassel at the bottom
    k.tube([bow[-1], (0.0, y_t + 0.07, 0.0), (0.0, y_t + 0.04, 0.0)], bamboo, rx=0.012, ry=0.012, segs=8, ow=0.6)
    # the tassel hangs free from the bottom cap and sways (its own node, Sway_Tassel)
    tk = Kit()
    tp = (R * 0.98, y_b - 0.02, 0.0)
    tassel(tk, tp, 0.15, VERMILION, gold)
    return {"kit": k, "light": (0.0, y_mid, 0.0), "parts": {"Sway_Tassel": _part(tk, tp)}}


# --- Dancer: a Gion maiko ------------------------------------------------------------------
# A junior maiko's hair (wareshinobu), sculpted as a few clean, glossy black sections rather than
# strands: hair swept up and away from the face, never a fringe. A soft hairline dips to a gentle
# point at the brow and sweeps back at the temples; a lifted roll above the brow (maege); two side
# wings that flare out beside the face and sweep back (bin); a rounded swell at the nape (tabo);
# and a large split bun on top (mage) with a red kanoko silk band in its split. Silk-flower
# hairpins (hana-kanzashi) sit on her left with three short hanging strands beside the face.

HAIR = col("#1c1e35")  # deep blue-black, never true black, so the toon bands show the shape
HAIR_SHINE = col("#6e7599")  # soft blue-grey for the crisp highlight strokes
ROSE = PAL["rose"]
PLUM_BLOSSOM = col("#f3b7c4")
CREAM = PAL["cream"]
SCALP_OFF = 0.018  # thin under-layer so no pale head shows between sections


def head_point(theta, phi, off):
    """A point off the head ellipsoid by `off`; theta from the crown, phi round (90 deg = front)."""
    rx, ry, rz = HEAD["rx"], HEAD["ry"], HEAD["rz"]
    return ((rx + off) * math.sin(theta) * math.cos(phi), -ry + (ry + off) * math.cos(theta),
            (rz + off) * math.sin(theta) * math.sin(phi))


def head_theta(y):
    return math.acos(clamp((y + HEAD["ry"]) / HEAD["ry"], -1.0, 1.0))


def _interp(keys, x):
    """Smooth (cosine) interpolation through (x, y) keys."""
    for (x0, y0), (x1, y1) in zip(keys, keys[1:]):
        if x <= x1:
            t = clamp((x - x0) / (x1 - x0), 0.0, 1.0)
            return y0 + (y1 - y0) * (0.5 - 0.5 * math.cos(math.pi * t))
    return keys[-1][1]


# hairline height below the crown, by angle from the front (degrees): a gentle point at the
# brow, swept back at the temples, then down beside the face to cheek level, so the hair frames
# the face instead of sitting on top like a cap; lowest at the nape
HAIRLINE = [(0.0, -0.2), (10.0, -0.185), (34.0, -0.16), (56.0, -0.3), (78.0, -0.48), (105.0, -0.52), (180.0, -0.55)]


def hair_line(phi):
    a = abs((math.degrees(phi) - 90.0 + 180.0) % 360.0 - 180.0)
    return _interp(HAIRLINE, a)


def hair_theta(phi):
    return head_theta(hair_line(phi))


def _dome(t, p=0.6):
    return math.sin(math.pi * clamp(t, 0.0, 1.0)) ** p


class HairSection:
    """A smooth swell of hair on the scalp over a (phi, theta) patch: s runs along phi, t along
    theta; height(s, t) is how far it stands off the scalp (zero at the patch edges)."""

    def __init__(self, phi0, phi1, th0, th1, height):
        self.phi0, self.phi1, self.th0, self.th1, self.height = phi0, phi1, th0, th1, height

    def angles(self, s, t):
        phi = self.phi0 + (self.phi1 - self.phi0) * s
        return self.th0(phi) + (self.th1(phi) - self.th0(phi)) * t, phi

    def point(self, s, t, lift=0.0):
        th, phi = self.angles(s, t)
        return head_point(th, phi, SCALP_OFF - 0.004 + self.height(s, t) + lift)

    def height_at(self, th, phi):
        lo, hi = sorted((self.phi0, self.phi1))
        phi = (phi - lo) % (2 * math.pi) + lo
        if not lo <= phi <= hi:
            return 0.0
        s = (phi - self.phi0) / (self.phi1 - self.phi0)
        a, b = self.th0(phi), self.th1(phi)
        t = (th - a) / (b - a)
        return self.height(s, t) if 0.0 <= t <= 1.0 else 0.0


def _const(v):
    return lambda phi: v


def maiko_sections():
    rad = math.radians
    # maege: the lifted roll above the brow, highest just behind the hairline, easing back over
    # the top
    maege = HairSection(rad(46), rad(134), hair_theta, _const(0.34),
                        lambda s, t: 0.055 * _dome(s, 0.85) * _dome(t ** 0.75, 0.55) * (1.0 - 0.35 * t))
    sections = [maege]
    # bin: the side wings, fullest low down so they flare out beside the face like a bell
    for side in (1.0, -1.0):
        def wing_th1(phi):
            return hair_theta(phi) + 0.02

        def wing_h(s, t):
            return 0.125 * _dome(s, 0.55) * _dome(t, 0.45) * (0.15 + 0.85 * t)

        if side > 0:
            sections.append(HairSection(rad(58), rad(-78), _const(0.46), wing_th1, wing_h))
        else:
            sections.append(HairSection(rad(122), rad(258), _const(0.46), wing_th1, wing_h))
    # tabo: the rounded swell at the nape
    sections.append(HairSection(rad(-52), rad(-128), _const(0.85), lambda phi: hair_theta(phi) + 0.02,
                                lambda s, t: 0.055 * _dome(s, 0.7) * _dome(t, 0.6)))
    return sections


def hair_offset(th, phi, sections):
    """How far the outer hair surface stands off the head ellipsoid at (theta, phi)."""
    return SCALP_OFF + max([0.0] + [sec.height_at(th, phi) for sec in sections])


def flower(k, centre, normal, size, petal, middle):
    """A five-petal silk flower lying on the surface with the given normal."""
    n = v_norm(normal)
    t = v_norm((n[2], 0.0, -n[0])) if abs(n[1]) < 0.95 else (1.0, 0.0, 0.0)
    b = (n[1] * t[2] - n[2] * t[1], n[2] * t[0] - n[0] * t[2], n[0] * t[1] - n[1] * t[0])
    for i in range(5):
        a = 2 * math.pi * i / 5
        d = (t[0] * math.cos(a) + b[0] * math.sin(a), t[1] * math.cos(a) + b[1] * math.sin(a),
             t[2] * math.cos(a) + b[2] * math.sin(a))
        p = (centre[0] + d[0] * size * 0.55, centre[1] + d[1] * size * 0.55, centre[2] + d[2] * size * 0.55)
        w = (d[1] * n[2] - d[2] * n[1], d[2] * n[0] - d[0] * n[2], d[0] * n[1] - d[1] * n[0])
        k.add(superellipsoid(size * 0.5, size * 0.2, size * 0.42, 1, 1, 10, 6), m_from_basis(d, n, w, p), petal,
              ow=0.3)
    k.sphere((centre[0] + n[0] * size * 0.25, centre[1] + n[1] * size * 0.25, centre[2] + n[2] * size * 0.25),
             size * 0.28, middle, mat=MAT["gold"])


def _lobe_point(c, r, al, be, scale=1.0):
    groove = 1.0 - 0.045 * math.sin(3.0 * be) ** 8
    rr = math.sin(be) * groove * scale
    return (c[0] + r[0] * math.cos(be) * scale, c[1] + r[1] * rr * math.cos(al), c[2] + r[2] * rr * math.sin(al))


def bun_lobe(cx, cy, cz, r):
    """One lobe of the split bun: a soft egg with a few broad combed grooves wrapping round it."""
    return surface(lambda u, v: _lobe_point((cx, cy, cz), r, 2 * math.pi * u, math.pi * (0.02 + 0.96 * v)), 36, 20)


def _taper(u, p=0.7):
    return math.sin(math.pi * clamp(u, 0.0, 1.0)) ** p


def shine_on_head(k, sections, phi0, phi1, th_c, half_w, bend=0.0):
    """A crisp, tapered highlight stroke lying just on the hair: along phi at height th_c, with
    a slight bend. Separate geometry, so its edges stay sharp (a vertex colour would blur)."""
    def f(u, v):
        phi = phi0 + (phi1 - phi0) * u
        th = th_c + bend * (u - 0.5) ** 2 + (2.0 * v - 1.0) * half_w * _taper(u)
        return head_point(th, phi, hair_offset(th, phi, sections) + 0.003)

    k.add(_outward(surface(f, 20, 2), (0.0, -HEAD["ry"], 0.0)), m_ident(), HAIR_SHINE, ow=0.0)


def shine_on_lobe(k, c, r, be0, be1, al_c, half_w):
    """A highlight stroke across a bun lobe, following its width (along be) near the top front."""
    def f(u, v):
        be = be0 + (be1 - be0) * u
        al = al_c + (2.0 * v - 1.0) * half_w * _taper(u)
        return _lobe_point(c, r, al, be, 1.012)

    k.add(_outward(surface(f, 16, 2), c), m_ident(), HAIR_SHINE, ow=0.0)


def _outward(g, centre):
    """Wind a sheet so its normals face away from `centre` (the head or the bun lobe)."""
    s = sum(v_dot(n, (q[0] - centre[0], q[1] - centre[1], q[2] - centre[2])) for q, n in zip(g.pos, g.nrm))
    if s < 0:
        g.idx = [i for t in range(0, len(g.idx), 3) for i in (g.idx[t], g.idx[t + 2], g.idx[t + 1])]
        g.nrm = [(-n[0], -n[1], -n[2]) for n in g.nrm]
    return g


def maiko_hair_kit():
    k = Kit()
    gold = PAL["gold"]
    sections = maiko_sections()

    # scalp under-layer up to the hairline
    def scalp(u, v):
        phi = 2 * math.pi * u
        th = 0.02 + (hair_theta(phi) - 0.02) * v
        return head_point(th, phi, SCALP_OFF)

    k.add(surface(scalp, 72, 18, hint=(0.0, 1.0, 0.0)), m_ident(), HAIR, ow=0.6)
    for sec in sections:
        g = _outward(surface(lambda u, v, sec=sec: sec.point(u, v), 48, 28), (0.0, -HEAD["ry"], 0.0))
        k.add(g, m_ident(), HAIR, ow=0.85)
    # the shine: a broken "angel ring" of tapered strokes across the crown (clear of the
    # flowers on her left), and one stroke along each side wing
    rad = math.radians
    for p0, p1, th, w in ((rad(50), rad(66), 0.8, 0.036), (rad(69), rad(97), 0.76, 0.048),
                          (rad(100), rad(113), 0.79, 0.034)):
        shine_on_head(k, sections, p0, p1, th, w, bend=0.06)
    shine_on_head(k, sections, rad(40), rad(-2), 1.02, 0.05, bend=0.1)
    shine_on_head(k, sections, rad(140), rad(182), 1.02, 0.05, bend=0.1)
    # the split bun, set toward the back with the red kanoko band in its split
    cy, cz = 0.114, -0.06
    lobe = (0.13, 0.105, 0.125)
    for sx in (1.0, -1.0):
        c = (sx * 0.118, cy, cz)
        g = _outward(bun_lobe(c[0], c[1], c[2], lobe), c)
        k.add(g, m_ident(), HAIR, ow=0.85)
        shine_on_lobe(k, c, lobe, math.pi * 0.2, math.pi * 0.8, math.radians(38), 0.16)
    by, bz = 0.108, 0.13
    k.add(superellipsoid(0.042, by, bz, 0.75, 0.75, 16, 14), m_translate((0.0, cy, cz)), VERMILION, ow=0.7)
    for a in (math.radians(-12), math.radians(62), math.radians(100)):  # kanoko: a few bold dots
        k.sphere((0.0, cy + (by + 0.002) * math.sin(a), cz + (bz + 0.002) * math.cos(a)), 0.018, CREAM)
    k.sphere((0.0, cy + 0.05, cz + bz + 0.004), 0.03, gold, mat=MAT["gold"])  # kanoko-dome pin
    # hana-kanzashi: silk flowers on her left, where the front roll meets the wing
    th0, ph0 = 0.58, math.radians(124)
    # three bold blossoms rather than many small ones, so they read at game size
    spots = [(0.0, 0.0, 0.1, ROSE), (0.16, -0.17, 0.08, PLUM_BLOSSOM), (0.15, 0.2, 0.075, CREAM)]
    for dth, dph, size, c in spots:
        th, ph = th0 + dth, ph0 + dph
        p = head_point(th, ph, hair_offset(th, ph, sections) + size * 0.3)
        n = v_norm((p[0], p[1] + HEAD["ry"], p[2]))
        flower(k, p, n, size, c, gold)
    # shidare: two short strands of two large blossoms each, hanging over the wing from a short
    # gold cord; each strand is its own node (Sway_Strand_1, _2) and sways from its hanging point
    parts = {}
    for j, dph in enumerate((-0.12, 0.1)):
        ph = ph0 + 0.36 + dph
        sk = Kit()
        y_h = -0.215 - 0.025 * j
        th_h = head_theta(y_h)
        hang = head_point(th_h, ph, hair_offset(th_h, ph, sections) + 0.03)
        prev = hang
        for i in range(2):
            y = -0.27 - 0.07 * i - 0.025 * j
            th = head_theta(y)
            p = head_point(th, ph, hair_offset(th, ph, sections) + 0.04)
            sk.tube([prev, p], gold, rx=0.005, ry=0.005, segs=6, ow=0.0, mat=MAT["gold"])
            n = v_norm((p[0], p[1] + HEAD["ry"], p[2]))
            flower(sk, p, n, 0.05, (PLUM_BLOSSOM, ROSE)[(i + j) % 2], gold)
            prev = p
        parts["Sway_Strand_%d" % (j + 1)] = _part(sk, hang)
    return {"kit": k, "parts": parts}


FAN = {"r_in": 0.1, "r_out": 0.27, "open": 120.0, "sticks": 15}


def maiogi_kit():
    """Open dance fan (maiogi): pleated gold leaf with vermilion bands at the edge and root,
    lacquer sticks and guards, gold rivet. Origin = the rivet, which sits in the fist; the fan
    opens upward in the x-y plane, facing +z."""
    k = Kit()
    r0, r1, n = FAN["r_in"], FAN["r_out"], FAN["sticks"]
    half = math.radians(FAN["open"]) * 0.5
    gold = PAL["gold"]
    pleat = 0.009

    def leaf(u, v, dz=0.0):
        a = math.pi * 0.5 - half + 2.0 * half * u
        r = r0 + (r1 - r0) * v
        k_ = u * (n - 1)
        z = pleat * (1.0 - 4.0 * abs(k_ - math.floor(k_) - 0.5)) * (0.4 + 0.6 * v)
        return (math.cos(a) * r, math.sin(a) * r, z + dz)

    nu = (n - 1) * 4
    bands = [(0.0, 0.12, VERMILION), (0.12, 0.84, gold), (0.84, 1.0, VERMILION)]
    for v0, v1, c in bands:
        m = MAT["gold"] if c is gold else MAT["paper"]
        k.add(surface(lambda u, v, v0=v0, v1=v1: leaf(u, v0 + (v1 - v0) * v), nu, 3, hint=(0.0, 0.0, 1.0)),
              m_ident(), c, mat=m, ow=0.8)
        k.add(surface(lambda u, v, v0=v0, v1=v1: leaf(u, v0 + (v1 - v0) * v, -0.004), nu, 3, hint=(0.0, 0.0, -1.0)),
              m_ident(), c, mat=m, ow=0.0)
    # sticks: thin lacquer ribs below the leaf, thicker guards at both ends
    for i in range(n):
        a = math.pi * 0.5 - half + 2.0 * half * i / (n - 1)
        guard = i in (0, n - 1)
        end = r1 + 0.008 if guard else r0 + 0.01
        dz = 0.008 if guard else -0.006
        pts = [(math.cos(a) * 0.012, math.sin(a) * 0.012, dz), (math.cos(a) * end, math.sin(a) * end, dz)]
        k.tube(pts, LACQUER if guard else LACQUER_HI, rx=0.011 if guard else 0.006, ry=0.006 if guard else 0.004,
               segs=6, ow=0.6 if guard else 0.0)
    k.lathe([(0.0, -0.012), (0.018, -0.012), (0.018, 0.012), (0.0, 0.012)], None, gold,
            matrix=m_rot_x(math.pi * 0.5), segs=16, mat=MAT["gold"], ow=0.5)
    return k



# --- Drunkard (`drunkard`): one big lacquered gourd ---------------------------------------
# Built as the Apothecary's medicine gourd; the hyotan is just as much the classic sake flask, so
# it now belongs to the Drunkard (the Peddler, `apothecary`, carries no prop). Gourds held
# medicine and sake across East Asia, and the two-bulb hyotan is the clearest flask shape there
# is, even at game size. One idea, done well: a large vermilion lacquer gourd sitting upright
# on the little hand, the way a child holds up a prize (the stub arms are too short for it to hang
# beside the body), one gold cord tied at the waist, and a honey-wood stopper in a dark lacquer
# collar.

GOURD_VERMILION = col("#e2502f")  # a touch brighter than stall vermilion so it stays red, not maroon, at night
GOURD_SHINE = col("#fffaf2", 0.8)  # crisp white gloss: self-lit (paper channel) so the cool night light cannot tint it
STOPPER = col("#d6a25a")  # honey wood: warm enough to stay wood-coloured under the cool night base

# outline (radius, height) of the gourd, origin at the base the fist holds: a full bottom bulb,
# a clear waist, a smaller top bulb (about two thirds the width), a short neck
GOURD = [(0.0, 0.0), (0.05, 0.003), (0.09, 0.022), (0.115, 0.06), (0.123, 0.105), (0.116, 0.148),
         (0.092, 0.185), (0.062, 0.21), (0.048, 0.226), (0.05, 0.24), (0.066, 0.26), (0.08, 0.287),
         (0.084, 0.318), (0.076, 0.35), (0.055, 0.374), (0.036, 0.388), (0.032, 0.398)]


def _catmull(points, per=6):
    """A smooth curve through the points (Catmull-Rom), for a clean lathe outline."""
    out = []
    pts = [points[0]] + list(points) + [points[-1]]
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        for j in range(per):
            t = j / per
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * (2 * p1[k] + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                                    + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in range(len(p1))))
    out.append(tuple(points[-1]))
    return out


def _gourd_r(y):
    prof = _catmull(GOURD)
    for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
        if y0 <= y <= y1 and y1 > y0:
            return r0 + (r1 - r0) * (y - y0) / (y1 - y0)
    return 0.0


def medicine_gourd_kit():
    """Origin = the middle of the base, which sits on the palm."""
    k = Kit()
    gold = PAL["gold"]
    top = GOURD[-1][1]
    k.lathe(_catmull(GOURD) + [(0.0, top)], (0.0, 0.0, 0.0), GOURD_VERMILION, segs=48, ow=0.9)
    # lacquer shine: one crisp tapered stroke down the lit side of each bulb
    for y0, y1 in ((0.045, 0.165), (0.262, 0.342)):
        def shine(u, v, y0=y0, y1=y1):
            y = y0 + (y1 - y0) * u
            a = math.radians(-38) + math.radians(14) * (2.0 * v - 1.0) * math.sin(math.pi * u) ** 0.8
            r = _gourd_r(y) * 1.008 + 0.0015
            return (math.sin(a) * r, y, math.cos(a) * r)

        k.add(surface(shine, 14, 2, hint=(-0.6, 0.0, 0.8)), m_ident(), GOURD_SHINE, mat=MAT["paper"], ow=0.0)
    # the gold cord tied round the waist, with a knot and two short ends
    wy = 0.228
    k.tube(ring(0.054, wy, 1.0, 40), gold, rx=0.009, ry=0.009, segs=8, closed=True, mat=MAT["gold"], ow=0.5)
    k.sphere((0.0, wy - 0.002, 0.058), 0.014, gold, mat=MAT["gold"], ow=0.5)
    for sx in (-1.0, 1.0):
        k.tube([(sx * 0.006, wy - 0.008, 0.062), (sx * 0.02, wy - 0.035, 0.07), (sx * 0.024, wy - 0.06, 0.068)],
               gold, rx=0.0075, ry=0.0075, segs=6, mat=MAT["gold"], ow=0.4)
    # dark lacquer collar and the pale wooden stopper
    k.lathe([(0.0, 0.0), (0.038, 0.0), (0.04, 0.012), (0.036, 0.02), (0.0, 0.02)], (0.0, top - 0.006, 0.0), LACQUER,
            segs=28, ow=0.6)
    k.lathe([(0.0, 0.0), (0.027, 0.0), (0.03, 0.03), (0.024, 0.042), (0.0, 0.044)], (0.0, top + 0.012, 0.0), STOPPER,
            segs=24, ow=0.6)
    return k


# ---------------------------------------------------------------------------
# Ninja: the stage ninja's hood (zukin). The all-black ninja comes from kabuki, where black-clad
# stagehands (kurogo) counted as invisible, so playwrights dressed stage ninja the same way. One
# idea: a deep indigo hood wrapped over the whole head down to the shoulders, with one eye slit
# (her eyes still carry every expression) and a knot at the back whose two tails sweep out
# behind her. Indigo, not true black, so the toon shading still shows the form at night.
# ---------------------------------------------------------------------------

HOOD = col("#2a3166")
HOOD_TAIL = col("#4654a8")  # the tails a shade lighter, so they show against the night street
HOOD_OFF = 0.024  # how far the cloth stands off the head
HOOD_HEM = -0.675  # hem height below the crown: just above the arms
SLIT_TOP = -0.385  # brow line of the eye slit
SLIT_SIDE = -0.47  # where the slit's top and bottom edges meet at its corners


def _slit_open(a):
    """1 across the front of the face, easing to 0 at the slit's corners (a = degrees from front)."""
    return 1.0 - _interp([(0.0, 0.0), (38.0, 0.0), (56.0, 1.0), (180.0, 1.0)], a)


def _slit_bottom(a):
    """The mask's top edge: a gentle arc pulled up over the nose and mouth, just under the eyes."""
    return _interp([(0.0, -0.548), (14.0, -0.562), (40.0, -0.578), (180.0, -0.578)], a)


def _hood_y(phi, part, v):
    a = abs((math.degrees(phi) - 90.0 + 180.0) % 360.0 - 180.0)
    o = _slit_open(a)
    top = SLIT_SIDE + (SLIT_TOP - SLIT_SIDE) * o
    bot = SLIT_SIDE + (_slit_bottom(a) - SLIT_SIDE) * o
    if part == 0:  # crown to the slit's top edge
        return 0.0 + (top - 0.0) * v
    return bot + (HOOD_HEM - bot) * v  # slit's bottom edge to the hem


KNOT_PHI, KNOT_Y = math.radians(290), -0.42


def _dir(th, phi):
    return (math.sin(th) * math.cos(phi), math.cos(th), math.sin(th) * math.sin(phi))


def _hood_folds(phi, y):
    """A few broad, soft folds where the cloth is pulled toward the knot at the back, fading out
    before the face, and a soft swell of cloth over the brow of the eye slit."""
    d = _dir(head_theta(min(y, -1e-4)), phi)
    kd = _dir(head_theta(KNOT_Y), KNOT_PHI)
    e1 = v_norm((-kd[2], 0.0, kd[0]))
    e2 = (kd[1] * e1[2] - kd[2] * e1[1], kd[2] * e1[0] - kd[0] * e1[2], kd[0] * e1[1] - kd[1] * e1[0])
    dist = math.acos(clamp(v_dot(d, kd), -1.0, 1.0))
    az = math.atan2(v_dot(d, e2), v_dot(d, e1))
    ridge = (0.5 + 0.5 * math.cos(6.0 * az + 0.4)) ** 3
    fold = 0.026 * ridge * math.exp(-(dist / 1.45) ** 2) * clamp((dist - 0.12) / 0.25, 0.0, 1.0)
    a = abs((math.degrees(phi) - 90.0 + 180.0) % 360.0 - 180.0)
    brow = 0.011 * _slit_open(a) * math.exp(-((y - (SLIT_TOP + 0.035)) / 0.035) ** 2)
    return fold + brow


def _hood_off(phi, y):
    """Cloth offset: snug on the head, standing off where the body swells into the shoulders,
    and flaring softly at the hem in a few gentle waves."""
    off = HOOD_OFF + 0.4 * max(0.0, -0.56 - y) ** 1.2 + _hood_folds(phi, y)
    off -= 0.011 * clamp(1.0 + y / 0.24, 0.0, 1.0) ** 2  # a softer, slightly flatter crown
    flare = clamp((y - (HOOD_HEM + 0.07)) / -0.07, 0.0, 1.0)
    return off + 0.028 * flare ** 2 * (1.0 + 0.35 * math.sin(5.0 * phi + 0.6))


def _hood_point(phi, y, extra=0.0):
    th = max(head_theta(min(y, -1e-4)), 0.06)  # a small crown cap closes the top
    return head_point(th, phi, _hood_off(phi, y) + extra)


def _hem_y(phi):
    return HOOD_HEM + 0.012 * math.sin(5.0 * phi + 0.6)


def ninja_hood_kit():
    k = Kit()
    centre = (0.0, -HEAD["ry"], 0.0)
    for part in (0, 1):
        def f(u, v, part=part):
            phi = 2 * math.pi * u
            y = _hood_y(phi, part, v)
            if part == 1:
                y = _hood_y(phi, 1, v) + (_hem_y(phi) - HOOD_HEM) * v
            # the cloth rises a touch at the crown, as if gathered there
            return _hood_point(phi, y)
        k.add(_outward(surface(f, 128, 40, hint=(0.0, 1.0, 0.0)), centre), m_ident(), HOOD, mat=MAT["cloth"],
              ow=0.85)
    # crown cap over the small opening at the top (one point where 96 seams met made an ink dot)
    cy = _hood_point(0.0, -1e-4)[1]
    k.add(superellipsoid(0.036, 0.009, 0.036, 1, 1, 24, 8), m_translate((0.0, cy - 0.002, 0.0)), HOOD,
          mat=MAT["cloth"], ow=0.0)
    rad = math.radians
    # soft rolled edges round the eye slit (same cloth, so they read as folds, not a frame)
    top = [_hood_point(rad(90 - 56 + 112 * i / 40), _hood_y(rad(90 - 56 + 112 * i / 40), 0, 1.0), 0.002)
           for i in range(41)]
    bot = [_hood_point(rad(90 + 56 - 112 * i / 40), _hood_y(rad(90 + 56 - 112 * i / 40), 1, 0.0), 0.002)
           for i in range(41)]
    k.tube(top + bot, HOOD, rx=0.009, segs=8, closed=True, ow=0.5, mat=MAT["cloth"])
    hem = [_hood_point(2 * math.pi * i / 90, _hem_y(2 * math.pi * i / 90), 0.0) for i in range(90)]
    k.tube(hem, HOOD, rx=0.009, segs=8, closed=True, ow=0.5, mat=MAT["cloth"])
    # the knot at the back of the head, and its two tails streaming out behind her to one side,
    # as if caught in the wind of her dash: from the front they trail past her shoulder
    kp = _hood_point(KNOT_PHI, KNOT_Y, 0.028)
    k.add(superellipsoid(0.065, 0.055, 0.048, 0.8, 0.8, 16, 12), m_translate(kp), HOOD, mat=MAT["cloth"], ow=0.8)
    tails = Kit()  # the two tails sway from the knot (their own node, Sway_Tails)
    for lift, reach, drop in ((0.0, 1.0, 0.0), (-0.07, 0.86, 0.06)):
        ctrl = [(kp[0] + 0.02, kp[1] + lift * 0.2, kp[2] - 0.03),
                (kp[0] + 0.16 * reach, kp[1] + 0.02 + lift * 0.5, kp[2] - 0.12),
                (kp[0] + 0.34 * reach, kp[1] - 0.04 + lift - drop * 0.5, kp[2] - 0.13),
                (kp[0] + 0.52 * reach, kp[1] + 0.0 + lift - drop, kp[2] - 0.09),
                (kp[0] + 0.68 * reach, kp[1] - 0.08 + lift - drop * 1.5, kp[2] - 0.05)]
        path = _catmull(ctrl, 10)

        def tail(u, v, path=path, reach=reach):
            x = u * (len(path) - 1)
            i = min(int(x), len(path) - 2)
            t = x - i
            a, b = path[i], path[i + 1]
            p = tuple(a[j] + (b[j] - a[j]) * t for j in range(3))
            d = v_norm(tuple(b[j] - a[j] for j in range(3)))
            w = v_norm((-d[2], 0.0, d[0]))  # across the band, level
            half = 0.072 * reach * (1.0 - 0.3 * u) * (1.0 - u ** 8)  # a broad band tapering to a point
            tw = 1.2 + 0.5 * math.sin(math.pi * 1.5 * u)  # flat face turned to the front, rippling
            up = (0.0, 1.0, 0.0)
            wv = tuple(w[j] * math.cos(tw) + up[j] * math.sin(tw) for j in range(3))
            sag = 0.012 * math.sin(math.pi * v)  # a soft crease down the middle of the band
            s = (2.0 * v - 1.0) * half
            return tuple(p[j] + wv[j] * s - up[j] * sag for j in range(3))
        tails.add(surface(tail, 36, 4, thick=0.012), m_ident(), HOOD_TAIL, mat=MAT["cloth"], ow=0.7)
    return {"kit": k, "parts": {"Sway_Tails": _part(tails, kp)}}

# ---------------------------------------------------------------------------
# Matchmaker (built for the Seamstress, who became the Tea Master and carries no spool): the red
# thread of fate that ties matched pairs, with a nod to Orihime of the Tanabata star festival. One
# idea: a big spool of bold red thread held between the paws, with a small gold needle pushed
# through the thread. The spool's chunky round shape and its red carry the read at game size (a
# needle alone is a thin line that vanishes); the needle is only a detail.
# ---------------------------------------------------------------------------

THREAD = col("#e23a44")  # bright red, so the thread stays red under the night light
THREAD_DEEP = col("#a8222f")  # the grooves between turns of thread
SPOOL_WOOD = col("#d9a45c")  # honey wood, warm enough to stay wood-coloured at night
SPOOL_WOOD_DEEP = col("#9a6a34")
SPOOL_HALF = 0.15  # half the spool's length (flange to flange), along x
SPOOL_R = 0.125  # flange radius
SPOOL_CORE = 0.104  # radius of the wound thread


def thread_spool_kit():
    """Spool lying along x, origin at its centre."""
    k = Kit()
    gold = PAL["gold"]
    to_x = m_rot_z(-math.pi / 2)  # lathes run along y; turn them to lie along x
    # wound thread: a fat drum with a few soft grooves between bands of turns
    w = SPOOL_HALF - 0.032
    prof = [(0.0, -w), (SPOOL_CORE - 0.006, -w), (SPOOL_CORE, -w + 0.008)]
    n = 4
    for i in range(n):
        y0 = -w + 2 * w * i / n
        y1 = -w + 2 * w * (i + 1) / n
        prof += [(SPOOL_CORE, y0 + 0.012), (SPOOL_CORE + 0.002, (y0 + y1) / 2), (SPOOL_CORE, y1 - 0.012),
                 (SPOOL_CORE - 0.002, y1)]
    prof[-1] = (SPOOL_CORE - 0.006, w)
    prof.append((0.0, w))
    k.add(lathe_smooth(prof, 48), to_x, THREAD, ow=0.8)
    # the flanges: chunky rounded discs with a raised rim, and a dark bore in the middle
    for sx in (1.0, -1.0):
        fl = [(0.0, 0.0), (SPOOL_R - 0.012, 0.0), (SPOOL_R, 0.008), (SPOOL_R, 0.024), (SPOOL_R - 0.012, 0.032),
              (0.035, 0.032), (0.0, 0.03)]
        if sx < 0:
            fl = [(r, -y) for r, y in fl]
        k.add(_outward(lathe_smooth(fl, 48), (0.0, 0.0, 0.0)), m_chain(m_translate((sx * w, 0.0, 0.0)), to_x),
              SPOOL_WOOD, ow=0.85)
        k.add(superellipsoid(0.008, 0.03, 0.03, 1, 1, 16, 8), m_translate((sx * (w + 0.031), 0.0, 0.0)),
              SPOOL_WOOD_DEEP, ow=0.0)
    # a small gold needle pushed through the thread, its eye standing out at the top front
    nd = v_norm((0.55, 0.62, 0.56))
    base = (-0.03, 0.02, 0.0)
    pts = [tuple(base[j] + nd[j] * t for j in range(3)) for t in (-0.02, 0.06, 0.13, 0.19)]
    k.tube(pts, gold, rx=0.011, segs=10, radius_fn=lambda t: 1.0 - 0.15 * t, mat=MAT["gold"], ow=0.6)
    eye = tuple(base[j] + nd[j] * 0.215 for j in range(3))
    k.add(superellipsoid(0.02, 0.028, 0.011, 1, 1, 14, 8),
          m_from_basis(v_norm((nd[2], 0.0, -nd[0])), nd, v_norm((-nd[0], 0.0, nd[2] + 1e-6)), eye),
          gold, mat=MAT["gold"], ow=0.6)
    # one short loose end of thread curling off the front of the drum
    end = [(0.04, -0.06, SPOOL_CORE - 0.004), (0.06, -0.1, SPOOL_CORE + 0.02), (0.05, -0.15, SPOOL_CORE + 0.035),
           (0.02, -0.18, SPOOL_CORE + 0.03)]
    tk = Kit()  # the loose end sways from where it leaves the drum (its own node, Sway_Thread)
    tk.tube(_catmull(end, 6), THREAD, rx=0.014, segs=10, radius_fn=lambda t: 1.0 - 0.3 * t ** 2, ow=0.6)
    return {"kit": k, "parts": {"Sway_Thread": _part(tk, end[0])}}

# ---------------------------------------------------------------------------
# Hungry Traveler: one idea, a bowl of plain white rice held out toward you, chopsticks raised
# in the other paw. He has only plain rice and is looking for something to go with it: the white
# dome against the vermilion inside of a black lacquer bowl says food at game size, and the
# held-out bowl says "more, please".
# ---------------------------------------------------------------------------

RICE_GRAIN = col("#ece4d2", 0.64)  # grain marks: a shade duller than the rice (warm, so they never read as dirt)
RICE = col("#fffaf0", 0.72)  # warm white, self-lit (paper channel) so the cool night base can't grey it
BOWL_RED = col("#d8432f")
BOWL_LACQUER = col("#2a1d2e")  # plum-black lacquer, never pure black
CHOPSTICK = col("#b5652f")  # vermilion-brown lacquered wood


def rice_bowl_kit():
    """Bowl upright, origin = the middle of its foot, which sits on the palm."""
    k = Kit()
    gold = PAL["gold"]
    # outer wall and foot ring: a deep, rounded donburi shape
    outer = [(0.0, 0.0), (0.052, 0.0), (0.056, 0.006), (0.054, 0.016), (0.07, 0.022), (0.1, 0.04),
             (0.122, 0.07), (0.134, 0.104), (0.138, 0.13)]
    inner = [(0.126, 0.13), (0.122, 0.106), (0.11, 0.076), (0.088, 0.05), (0.056, 0.036), (0.0, 0.032)]
    k.add(lathe_smooth(outer, 48), m_ident(), BOWL_LACQUER, ow=0.85)
    k.add(_outward(lathe_smooth(inner, 48), (0.0, 0.5, 0.0)), m_ident(), BOWL_RED, ow=0.0)
    # a rolled gold rim joining the two walls
    k.tube(ring(0.132, 0.131, 1.0, 48), gold, rx=0.0075, segs=8, closed=True, mat=MAT["gold"], ow=0.6)
    # one bold vermilion band round the outside, a little below the rim
    band = [(0.1255, 0.074), (0.131, 0.088), (0.1345, 0.1), (0.13, 0.102)]
    k.add(lathe_smooth([(0.123, 0.072)] + band, 48), m_ident(), BOWL_RED, ow=0.0)
    # the rice: one clean, generous dome rising well above the rim
    # the rice: one generous dome rising well above the rim, softly lumpy all over (and so along its
    # outline) like a heap of cooked rice, not a smooth ball; one mesh, no separate grains
    k.add(surface(_rice_point, 96, 32, hint=(0.0, 1.0, 0.0)), m_ident(), RICE, mat=MAT["paper"], ow=0.7)
    k.add(superellipsoid(0.124, 0.004, 0.124, 1, 1, 40, 4), m_translate((0.0, 0.12, 0.0)), RICE, mat=MAT["paper"],
          ow=0.0)  # closes the bottom of the dome inside the bowl
    # a sprinkle of grain marks lying flat on the dome: small crisp ovals a shade cooler than the
    # rice, low contrast (crisp shapes, because a painted vertex colour would only smudge)
    rng = random.Random(7)
    for _ in range(44):
        u, v = rng.random(), 0.06 + 0.8 * rng.random() ** 0.8
        p = _rice_point(u, v, 0.0012)
        n = v_norm((p[0] * 0.9, (p[1] - 0.12) * 1.6, p[2] * 0.9))
        t0 = v_norm((-n[2], 0.0, n[0])) if abs(n[1]) < 0.98 else (1.0, 0.0, 0.0)
        b0 = (n[1] * t0[2] - n[2] * t0[1], n[2] * t0[0] - n[0] * t0[2], n[0] * t0[1] - n[1] * t0[0])
        a = rng.uniform(0.0, math.pi)
        d = tuple(t0[j] * math.cos(a) + b0[j] * math.sin(a) for j in range(3))
        w = (n[1] * d[2] - n[2] * d[1], n[2] * d[0] - n[0] * d[2], n[0] * d[1] - n[1] * d[0])
        k.add(superellipsoid(0.013, 0.0015, 0.0055, 1, 1, 10, 3), m_from_basis(d, n, w, p), RICE_GRAIN,
              mat=MAT["paper"], ow=0.0)
    return k


def _rice_r(v):
    """Rice heap profile: v = 0 at the top, 1 at the rim; returns (radius, height)."""
    dome = [(0.0, 0.235), (0.045, 0.23), (0.082, 0.212), (0.108, 0.186), (0.122, 0.158), (0.127, 0.136),
            (0.124, 0.12)]
    x = v * (len(dome) - 1)
    i = min(int(x), len(dome) - 2)
    t = x - i
    return tuple(dome[i][j] + (dome[i + 1][j] - dome[i][j]) * t for j in range(2))


def _rice_point(u, v, lift=0.0):
    a = 2 * math.pi * u
    r, y = _rice_r(v)
    # soft lumps the size of a few grains: two crossed ripples plus a little irregularity,
    # fading out at the very top and where the rice meets the rim
    fade = math.sin(math.pi * clamp(v, 0.0, 1.0)) ** 0.6
    lump = (math.sin(15.0 * a + 7.0 * v) * math.sin(12.0 * v * math.pi + 3.0 * a)
            + 0.5 * math.sin(23.0 * a - 17.0 * v + 1.3)) * 0.0072 * fade
    n = v_norm((math.sin(a) * (0.2 + r), 0.6, math.cos(a) * (0.2 + r)))
    off = lump + lift
    return (math.sin(a) * r + n[0] * off, y + n[1] * off, math.cos(a) * r + n[2] * off)


def chopsticks_kit():
    """A pair held together and raised; origin = the grip, sticks pointing up (+y) and splayed a touch."""
    k = Kit()
    for sx in (1.0, -1.0):
        a, b = (sx * 0.008, -0.06, 0.0), (sx * 0.04, 0.26, 0.0)  # splayed a little, ready to pick up food
        k.tube([a, b], CHOPSTICK, rx=0.016, segs=8, radius_fn=lambda t: 1.0 - 0.5 * t, ow=0.6)
        k.sphere(a, 0.016, CHOPSTICK, ow=0.6)
    return k

# ---------------------------------------------------------------------------
# Playful Child: one idea, a big paper pinwheel (kazaguruma, the festival toy) on a short stick,
# raised as if running with it. Four broad, bright petals curl forward round a gold pin; the
# round shape and the colours say "play" at game size.
# ---------------------------------------------------------------------------

# each blade is folded paper: a bright or dark front with a contrasting back that shows where the
# corner curls over (stall palette: vermilion, indigo, gold, jade, cream; a dark beside every bright)
PINWHEEL_PAPER = [
    (col("#d8432f", 0.22), col("#f4e4c4", 0.3)),  # vermilion / cream
    (col("#2f3f7a", 0.12), col("#f2bf4e", 0.28)),  # indigo / gold
    (col("#f2bf4e", 0.22), col("#d8432f", 0.22)),  # gold / vermilion
    (col("#21806f", 0.12), col("#f4e4c4", 0.3)),  # jade / cream
]
PIN_STICK = col("#e8b85c", 0.12)  # warm bamboo (the pale palette bamboo greys under the night light)
PIN_NODE = col("#b88a3e", 0.08)
PINWHEEL_STICK = 0.33  # stick length above the grip
PINWHEEL_R = 0.245


def _blade_frame(a0):
    d = (math.cos(a0), math.sin(a0), 0.0)  # along the straight trailing edge, pin -> tip
    w = (-math.sin(a0), math.cos(a0), 0.0)  # across, toward the folded edge
    return d, w


def _blade_point(a0, u, v):
    """One folded blade: a pointed paper triangle from the pin to its tip, straight along its
    trailing edge (v = 0) and rising in a soft scoop toward the folded edge (v = 1)."""
    d, w = _blade_frame(a0)
    R, W = PINWHEEL_R, PINWHEEL_R * 0.64
    width = W * math.sin(math.pi * u ** 0.75) * (0.35 + 0.65 * u)
    along = R * u - 0.25 * width * v  # the folded edge sweeps back a little toward the pin
    across = width * v
    lift = 0.045 * v ** 1.6 * math.sin(math.pi * u ** 0.8)
    return v_add(v_add(v_scale(d, along), v_scale(w, across)), (0.0, 0.0, lift))


def _blade_lip(a0, u, t):
    """The rolled lip along the folded edge, where the paper turns over and shows its back."""
    d, w = _blade_frame(a0)
    e = _blade_point(a0, u, 1.0)
    r = 0.019 * math.sin(math.pi * u ** 0.8)
    th = math.pi * 0.95 * t
    return v_add(e, v_add(v_scale(w, r * math.sin(th)), (0.0, 0.0, r * (1.0 - math.cos(th)))))


def pinwheel_kit():
    """Stick up +y from the grip (origin); the wheel faces +z at the top and is its own node,
    Spin_Head, centred on the pin, so it can spin about its local z (never name a node with a
    -wheel, -col or similar suffix: Godot's importer turns those into physics nodes)."""
    k = Kit()
    wheel = Kit()
    gold = PAL["gold"]
    top = (0.0, PINWHEEL_STICK, 0.0)
    # a bamboo stick with a node partway up and one just under the wheel
    k.tube([(0.0, -0.06, 0.0), (0.0, PINWHEEL_STICK + 0.01, 0.0)], PIN_STICK, rx=0.019, segs=10, ow=0.6)
    k.sphere((0.0, -0.06, 0.0), 0.019, PIN_STICK, ow=0.6)
    for y in (0.12, PINWHEEL_STICK - 0.05):
        k.add(superellipsoid(0.023, 0.008, 0.023, 1, 1, 14, 6), m_translate((0.0, y, 0.0)), PIN_NODE, ow=0.5)
    lift = m_translate((0.0, 0.0, 0.03))
    for i, (front, back) in enumerate(PINWHEEL_PAPER):
        a0 = math.pi / 2 * i + 0.3
        # the blade in its front colour, and the rolled lip of its folded edge in its back colour
        wheel.add(surface(lambda u, v, a0=a0: _blade_point(a0, u, v), 16, 8, hint=(0.0, 0.0, 1.0), thick=0.004),
                  lift, front, mat=MAT["paper"], ow=0.75)
        wheel.add(surface(lambda u, t, a0=a0: _blade_lip(a0, u, t), 16, 5, thick=0.004), lift, back,
                  mat=MAT["paper"], ow=0.6)
    # the gold pin through the middle: a washer and a big round head in front (turns with the wheel)
    wheel.tube([(0.0, 0.0, 0.0), (0.0, 0.0, 0.06)], gold, rx=0.009, segs=8, mat=MAT["gold"], ow=0.5)
    wheel.add(superellipsoid(0.03, 0.03, 0.006, 1, 1, 18, 6), m_translate((0.0, 0.0, 0.045)), PAL["goldDeep"],
              mat=MAT["gold"], ow=0.5)
    wheel.sphere((0.0, 0.0, 0.07), 0.036, gold, mat=MAT["gold"], ow=0.6)
    return {"kit": k, "parts": {"Spin_Head": (wheel, top)}}


# ---------------------------------------------------------------------------
# Elder: one idea, a long, soft white beard, the kindly old man of folk tales. It grows from the
# cheeks and a crescent just under the mouth, so every expression stays clear, and flows down in
# long strands to one soft rounded point; it sways a touch. Built on the body's own front surface (sampled from
# spirit_base.glb), in Anchor_Hat space (crown top = origin).
# ---------------------------------------------------------------------------

BEARD = col("#fbf2e0", 0.42)  # warm cream white, self-lit (paper channel) so it stays white at night
BEARD_SHADE = col("#e0d2b6", 0.22)  # the underside tone
CROWN_Y = 1.33035  # crown top (Anchor_Hat) height in the glb
# body front z on the centre line, by height (glb units), and how it falls away to the sides
_BODY_FRONT = [(0.28, 0.421), (0.32, 0.408), (0.36, 0.397), (0.40, 0.389), (0.44, 0.385), (0.48, 0.384), (0.52, 0.387), (0.56, 0.393), (0.60, 0.401),
               (0.64, 0.412), (0.68, 0.418), (0.72, 0.425), (0.76, 0.428), (0.80, 0.428)]


def _head_front_z(x, y):
    """Front of the head ellipsoid (HEAD, centred one radius below the crown top), glb units."""
    dy = (y - CROWN_Y + HEAD["ry"]) / HEAD["ry"]
    q = max(0.0, 1.0 - dy * dy - (x / HEAD["rx"]) ** 2)
    return HEAD["rz"] * math.sqrt(q)


def _body_z(x, y):
    pts = _BODY_FRONT
    y = clamp(y, pts[0][0], pts[-1][0])
    for (y0, z0), (y1, z1) in zip(pts, pts[1:]):
        if y <= y1:
            zc = z0 + (z1 - z0) * (y - y0) / (y1 - y0)
            break
    return zc - 1.05 * x * x


def _sheet_pair(kit, fn, nu, nv, ow, front=None, back=None):
    """A soft mass lying on the body: fn(u, v, lift) with lift 1 for its front, 0 for its seat."""
    kit.add(surface(lambda u, v: fn(u, v, 1.0), nu, nv, hint=(0.0, 0.0, 1.0)), m_ident(), front or BEARD,
            mat=MAT["paper"], ow=ow)
    kit.add(surface(lambda u, v: fn(u, v, 0.0), nu, nv, hint=(0.0, 0.0, -1.0)), m_ident(), back or BEARD_SHADE,
            mat=MAT["paper"], ow=0.0)


def _beard_point(u, v, lift=1.0):
    """A narrow, wispy sage's beard: u across (-1 .. 1), v from the top (just under the mouth,
    between the moustache's drooping ends) down to a long, soft point with a slight curl. The top
    edge starts just inside the body, so it grows out of the face with no step and no ink line."""
    y_top = 0.7 + 0.022 * u * u  # the top corners tuck up under the moustache's drooping ends
    y = y_top + (0.372 - y_top) * v
    xc = 0.014 * math.sin(math.pi * v ** 1.2)  # a gentle sway
    half = 0.07 * (1.0 + 0.2 * math.sin(math.pi * min(1.0, v / 0.5))) * (1.0 - v ** 1.8) ** 0.55
    x = xc + half * u
    edge = math.sqrt(max(0.0, 1.0 - u * u))
    groove = 1.0 - 0.3 * min(1.0, max(0.0, (v - 0.12) / 0.2)) * math.exp(-(((u - 0.15 * (1 - v)) / 0.22) ** 2))
    depth = 0.045 * edge ** 0.6 * min(1.0, v / 0.12) ** 0.5 * (1.0 - v) ** 0.6 * groove
    seat = -0.004 + 0.01 * min(1.0, v / 0.15)
    return (x, y - CROWN_Y, _body_z(x, y) + seat + lift * depth)


def _moustache_point(sx, u, v, lift=1.0):
    """One side of a bushy moustache: a soft lobe starting at the middle just above the mouth,
    sweeping out and drooping down past the mouth's corner. u along it (0 = middle), v across."""
    t = u
    # centreline: out along the top of the mouth, then down past its corner
    cx = 0.006 + 0.1 * math.sin(math.pi / 2 * min(1.0, t * 1.25))
    cy = 0.796 - 0.012 * t - 0.11 * max(0.0, t - 0.42) ** 1.3 / 0.58 ** 1.3
    w = 0.042 * math.sin(math.pi * (0.06 + 0.94 * t)) ** 0.5 * (1.15 - 0.35 * t)
    # across: perpendicular-ish to the centreline (mostly vertical at the middle, sideways low down)
    ang = math.radians(90 - 70 * max(0.0, t - 0.4) / 0.6)
    off = (v - 0.5) * 2 * w
    x = sx * (cx - off * math.cos(ang) * 0.6)
    y = cy + off * math.sin(ang)
    d = 0.042 * math.sin(math.pi * v) ** 0.7 * math.sin(math.pi * (0.06 + 0.94 * t)) ** 0.5
    return (x, y - CROWN_Y, _body_z(x, y) + 0.003 + lift * d)


def _brow_point(sx, u, v, lift=1.0):
    """A bushy brow: thick, its inner end raised and its outer end drooping down past the corner
    of the eye, so he looks gentle (inner ends lower would look stern)."""
    x = sx * (0.085 + 0.175 * u)
    w = 0.082 * math.sin(math.pi * (0.04 + 0.96 * u)) ** 0.55 * (0.8 + 0.3 * u)
    top = 1.0 - 0.025 * u - 0.12 * max(0.0, u - 0.5) ** 1.4 / 0.5 ** 1.4
    y = top - (1.0 - v) * w + 0.008 * math.sin(3.5 * math.pi * u) * (v - 0.3)
    d = 0.04 * math.sin(math.pi * v) ** 0.75 * math.sin(math.pi * (0.04 + 0.96 * u)) ** 0.5
    return (x, y - CROWN_Y, _head_front_z(x, y) + 0.004 + lift * d)


def elder_beard_kit():
    """The Elder's face: bushy drooping brows and moustache (fixed to the face) and a narrow sage's
    beard, its own moving part (Sway_Beard) hung from just under the mouth. The beard's top band
    has no ink line, so it grows out of the face instead of reading as a lip."""
    k = Kit()
    for sx in (1.0, -1.0):
        _sheet_pair(k, lambda u, v, lift, sx=sx: _brow_point(sx, u, v, lift), 26, 9, 0.75)
        _sheet_pair(k, lambda u, v, lift, sx=sx: _moustache_point(sx, u, v, lift), 26, 9, 0.75)
    beard = Kit()
    split = 0.15
    for v0, v1, ow, nv in ((0.0, split, 0.0, 4), (split, 1.0, 0.8, 24)):
        _sheet_pair(beard, lambda u, v, lift, v0=v0, v1=v1: _beard_point(2 * u - 1, v0 + (v1 - v0) * v, lift), 24, nv,
                    ow)
    pivot = (0.0, 0.702 - CROWN_Y, _body_z(0.0, 0.702))
    return {"kit": k, "parts": {"Sway_Beard": _part(beard, pivot)}}


# A bent wooden walking stick: a gnarled shaft with a hooked crook above the grip (origin).
CANE = col("#b07a42", 0.08)  # warm, fairly light wood so it reads against the night street
CANE_DARK = col("#7a4e28")


def walking_stick_kit():
    k = Kit()
    shaft = [(0.0, -0.62, 0.0), (0.006, -0.42, 0.004), (-0.004, -0.2, -0.003), (0.0, 0.0, 0.0), (0.0, 0.07, 0.0)]
    k.tube(_catmull(shaft, 8), CANE, rx=0.028, segs=12, radius_fn=lambda t: 0.85 + 0.15 * t, ow=0.7)
    k.sphere(shaft[0], 0.024, CANE_DARK, ow=0.6)  # worn tip
    # the crook: curls forward over the paw and hooks down
    hx, hz = -0.85, 0.53  # the hook's direction: outward (the stick is held in the left paw), a little forward
    crook = [(hx * a, y, hz * a) for a, y in ((0.0, 0.07), (0.02, 0.12), (0.065, 0.14), (0.1, 0.115), (0.1, 0.075))]
    k.tube(_catmull(crook, 8), CANE, rx=0.028, segs=12, ow=0.7)
    k.sphere(crook[-1], 0.028, CANE, ow=0.7)
    for y in (-0.33, -0.12):  # a couple of knots
        k.add(superellipsoid(0.034, 0.022, 0.034, 1, 1, 12, 6), m_translate((0.0, y, 0.0)), CANE_DARK, ow=0.5)
    return k

# ---------------------------------------------------------------------------
# Peddler: one idea, a tall woven back basket (shoikago) piled high with goods, the travelling
# sellers who restocked Edo's street stalls. The pile rises over and out past his head (a
# parcel wrapped in vermilion cloth, two daikon radishes with leafy tops, a rolled straw mat), so the front
# reads too, with two dark straps over his shoulders and down his sides. Anchor_Hat space.
# ---------------------------------------------------------------------------

WEAVE = col("#d6a660", 0.1)
WEAVE_DARK = col("#8f6430")
STRAP = col("#4a3326")
BUNDLE = col("#e0472f", 0.18)
BUNDLE_DEEP = col("#a8302a", 0.1)
BUNDLE_BAND = col("#f2bf4e", 0.15)
DAIKON = col("#f8f4ea", 0.5)
LEAF = col("#62b85e", 0.2)
MAT_STRAW = col("#e2bd72", 0.2)
# body radius at the sides by height (glb units), and how much flatter the front and back are
_BODY_R = [(0.3, 0.452), (0.4, 0.408), (0.5, 0.398), (0.6, 0.419), (0.7, 0.443), (0.8, 0.453), (0.9, 0.455),
           (1.0, 0.446), (1.1, 0.413), (1.2, 0.345), (1.25, 0.265), (1.27, 0.236), (1.29, 0.193),
           (1.31, 0.14), (1.32, 0.107), (1.3304, 0.0)]
BASKET_Z = -0.66  # basket axis, behind the body
BASKET_TILT = math.radians(-7)  # the top leans back, away from the head


def _body_r(y, th):
    y = clamp(y, _BODY_R[0][0], _BODY_R[-1][0])
    for (y0, r0), (y1, r1) in zip(_BODY_R, _BODY_R[1:]):
        if y <= y1:
            r = r0 + (r1 - r0) * (y - y0) / (y1 - y0)
            break
    return r - 0.022 * math.cos(th) ** 2


def _on_body(th, y, out):
    """Point on the body surface at angle th (0 = front, +x side at pi/2) and height y, pushed out."""
    r = _body_r(y, th) + out
    return (math.sin(th) * r, y - CROWN_Y, math.cos(th) * r)


def _strap(sx):
    """A flat strap lying on the body: from the basket's top behind, over the shoulder and down
    his front, tucking under the arm's root."""
    ctrl = [(168, 1.0), (125, 1.07), (92, 1.04), (76, 0.9), (72, 0.74), (78, 0.6)]  # down the sides, clear of the face
    pts = _catmull([(math.radians(a), y, 0.0) for a, y in ctrl], 10)

    def fn(u, v, lift=1.0):
        i = min(int(u * (len(pts) - 1)), len(pts) - 2)
        t = u * (len(pts) - 1) - i
        th = pts[i][0] + (pts[i + 1][0] - pts[i][0]) * t
        y = pts[i][1] + (pts[i + 1][1] - pts[i][1]) * t
        a = _on_body(th, y, 0.014)
        b = _on_body(pts[i + 1][0], pts[i + 1][1], 0.014)
        c = _on_body(pts[i][0], pts[i][1], 0.014)
        tan = v_norm(v_sub(b, c))
        nrm = v_norm((math.sin(th), 0.0, math.cos(th)))
        side = v_norm((tan[1] * nrm[2] - tan[2] * nrm[1], tan[2] * nrm[0] - tan[0] * nrm[2],
                       tan[0] * nrm[1] - tan[1] * nrm[0]))
        w = 0.078
        p = v_add(a, v_scale(side, (v - 0.5) * w))
        bulge = 0.014 * math.sin(math.pi * v) ** 0.5
        p = v_add(p, v_scale(nrm, lift * bulge))
        return (sx * p[0], p[1], p[2])
    return fn


def _basket_m():
    return m_chain(m_translate((0.0, 0.0, BASKET_Z)), m_rot_x(BASKET_TILT))


def peddler_basket_kit():
    k = Kit()
    leaves = Kit()
    y0, y1 = 0.42 - CROWN_Y, 1.24 - CROWN_Y
    r0, r1 = 0.165, 0.245
    M = _basket_m()

    def R(y):
        return r0 + (r1 - r0) * (y - y0) / (y1 - y0)
    # the woven wall: tapered, flattened front to back, with a rolled rim and a few darker bands
    wall = [(0.0, y0), (r0 - 0.02, y0), (r0, y0 + 0.02)] + [(R(y0 + (y1 - y0) * i / 10), y0 + (y1 - y0) * i / 10)
                                                            for i in range(1, 11)]
    k.add(scaled(lathe_smooth(wall, 40), 1.0, 1.0, 0.72), M, WEAVE, ow=0.85)
    for f in (0.2, 0.45, 0.7):
        y = y0 + (y1 - y0) * f
        r = R(y) + 0.006
        band = [(r - 0.01, y - 0.018), (r + 0.004, y - 0.012), (r + 0.006, y), (r + 0.004, y + 0.012),
                (r - 0.01, y + 0.018)]
        k.add(scaled(lathe_smooth(band, 40), 1.0, 1.0, 0.72), M, WEAVE_DARK, ow=0.0)
    rim = [(r1 - 0.025, y1 - 0.01), (r1 + 0.012, y1 - 0.016), (r1 + 0.022, y1 + 0.004), (r1 + 0.008, y1 + 0.02),
           (r1 - 0.025, y1 + 0.016)]
    rim.append(rim[0])
    k.add(scaled(lathe_smooth(rim, 40), 1.0, 1.0, 0.72), M, WEAVE_DARK, ow=0.7)
    # the pile, in basket space (y up along the basket)
    top = y1
    # a parcel wrapped in vermilion cloth (furoshiki) in the middle: a soft-cornered box with the
    # cloth's corners tied in a big knot on top, the two tied ends flopping out to the sides
    k.add(superellipsoid(0.17, 0.11, 0.13, 0.35, 0.45, 28, 18), m_chain(M, m_translate((-0.02, top + 0.08, 0.0))),
          BUNDLE, mat=MAT["cloth"], ow=0.85)
    k.add(superellipsoid(0.05, 0.035, 0.045, 0.8, 0.8, 14, 10), m_chain(M, m_translate((-0.02, top + 0.2, 0.0))),
          BUNDLE_DEEP, mat=MAT["cloth"], ow=0.7)
    for sx in (1.0, -1.0):
        ear = m_chain(M, m_translate((-0.02 + sx * 0.075, top + 0.225, 0.0)), m_rot_z(-sx * 1.05))
        k.add(superellipsoid(0.03, 0.07, 0.022, 0.7, 0.8, 12, 10), ear, BUNDLE, mat=MAT["cloth"], ow=0.7)
    # the cloth's lighter band where it wraps round the box (one simple stripe, readable small)
    k.add(superellipsoid(0.174, 0.022, 0.134, 0.35, 0.45, 28, 6), m_chain(M, m_translate((-0.02, top + 0.08, 0.0))),
          BUNDLE_BAND, mat=MAT["cloth"], ow=0.0)
    # two daikon radishes standing up at one side, leafy tops (their own node, so the leaves sway)
    for dx, dz, h, lean in ((0.16, 0.02, 0.34, -0.22), (0.21, -0.06, 0.28, -0.42)):
        base = (dx, top - 0.06, dz)
        d = (math.sin(-lean), math.cos(lean), 0.0)
        tip = v_add(base, v_scale(d, h))
        k.add(_daikon_geom(base, tip), M, DAIKON, mat=MAT["paper"], ow=0.75)
        for j, spread in enumerate((-0.45, 0.0, 0.45)):
            leaves.add(_leaf_geom(tip, d, spread + lean * 0.3), m_ident(), LEAF, ow=0.7)
    # a rolled straw mat leaning out to the other side
    a = (-0.14, top - 0.08, -0.03)
    b = (-0.36, top + 0.34, -0.06)
    k.add(_roll_geom(a, b, 0.052), M, MAT_STRAW, ow=0.8)
    for f in (0.25, 0.75):
        p = v_add(a, v_scale(v_sub(b, a), f))
        k.add(_roll_geom(v_add(p, v_scale(v_norm(v_sub(b, a)), -0.012)), v_add(p, v_scale(v_norm(v_sub(b, a)), 0.012)),
                         0.056), M, STRAP, ow=0.0)
    # straps over both shoulders, down his front
    for sx in (1.0, -1.0):
        fn = _strap(sx)
        k.add(surface(lambda u, v, fn=fn: fn(u, v, 1.0), 48, 4, hint=(0.0, 0.0, 1.0)), m_ident(), STRAP,
              mat=MAT["cloth"], ow=0.6)
    pivot = (0.18, top + 0.3, -0.02)
    return {"kit": k, "parts": {"Sway_Leaves": _part(_apply(leaves, M), _xform(M, pivot))}}


def _xform(M, p):
    return tuple(M[i][0] * p[0] + M[i][1] * p[1] + M[i][2] * p[2] + M[i][3] for i in range(3))


def _apply(kit, M):
    out = Kit()
    out.merge(kit, M)
    return out


def _frame(a, b):
    d = v_norm(v_sub(b, a))
    up = (0.0, 0.0, 1.0) if abs(d[2]) < 0.9 else (1.0, 0.0, 0.0)
    x = v_norm((up[1] * d[2] - up[2] * d[1], up[2] * d[0] - up[0] * d[2], up[0] * d[1] - up[1] * d[0]))
    z = (d[1] * x[2] - d[2] * x[1], d[2] * x[0] - d[0] * x[2], d[0] * x[1] - d[1] * x[0])
    return x, d, z


def _roll_geom(a, b, r):
    """A closed rounded cylinder from a to b."""
    x, d, z = _frame(a, b)
    L = math.dist(a, b)
    prof = [(0.0, 0.0), (r * 0.9, 0.0), (r, r * 0.15), (r, L - r * 0.15), (r * 0.9, L), (0.0, L)]
    g = lathe_smooth(prof, 20)
    return _place(g, a, x, d, z)


def _daikon_geom(a, b):
    """A daikon: plump white root, rounded at the bottom, narrowing a little to its crown."""
    x, d, z = _frame(a, b)
    L = math.dist(a, b)
    prof = [(0.0, 0.0), (0.03, 0.01), (0.048, 0.06), (0.05, L * 0.6), (0.042, L * 0.95), (0.0, L)]
    return _place(lathe_smooth(prof, 18), a, x, d, z)


def _leaf_geom(base, d, spread):
    """A long leaf rising from the radish's crown and arching out."""
    def fn(u, v):
        ang = spread
        up = (math.sin(ang) * 0.5 + d[0] * 0.5, math.cos(ang) * 0.9, 0.0)
        out = (math.cos(ang), -math.sin(ang), 0.0)
        L = 0.17
        h = L * u
        arch = -0.06 * u * u
        w = 0.03 * math.sin(math.pi * u ** 0.8) * (v - 0.5) * 2
        return (base[0] + up[0] * h + out[0] * (w + arch * math.sin(ang)), base[1] + up[1] * h + arch * 0.5,
                base[2] + (v - 0.5) * 0.01 + 0.03 * math.sin(math.pi * u) * math.cos(3 * ang))
    return surface(fn, 10, 4, thick=0.006)


def _place(g, origin, x, y, z):
    pos = [v_add(origin, v_add(v_add(v_scale(x, p[0]), v_scale(y, p[1])), v_scale(z, p[2]))) for p in g.pos]
    nrm = [v_norm(v_add(v_add(v_scale(x, n[0]), v_scale(y, n[1])), v_scale(z, n[2]))) for n in g.nrm]
    return Geom(pos, nrm, list(g.idx), g.uv)

# ---------------------------------------------------------------------------
# Tea Master: a soft, flat round tea master's cap (the cap Sen no Rikyu wears in his portraits) and
# a round clay teapot (dobin) held up by its arched bamboo handle.
# ---------------------------------------------------------------------------

CAP = col("#3b3145")  # soft sumi-black cloth, a little warm so it isn't a hole at night
CAP_FOLD = col("#52465e")
TEAPOT = col("#c98a3e", 0.06)  # warm honey-amber glaze
TEAPOT_DEEP = col("#8e5626")
TEAPOT_RIM = col("#f0d9a8", 0.1)


def rikyu_cap_kit():
    """A soft cloth cap on the crown (Anchor_Hat = crown top): a snug band round the head, a smooth
    soft swell above it, and a broad, gently domed top where the cloth gathers toward the centre
    in a few soft radiating folds, with a small button. The folds and the band say "cloth cap"."""
    k = Kit()

    def head_r(y):  # the body's measured radius at height y (crown = 0)
        return _body_r(y + CROWN_Y, math.pi / 2)
    y0 = -0.058
    r0 = head_r(y0) + 0.012
    n_fold = 8

    def crown(u, v):
        """u round the cap, v from the band's top edge up over the swell to the centre."""
        a = 2 * math.pi * u
        # profile: rises from the band, swells out a little, rounds over into a gentle dome
        s = math.sin(math.pi / 2 * min(1.0, v / 0.45))
        r = (r0 + 0.018 * math.sin(math.pi * min(1.0, v / 0.5))) * (1.0 - max(0.0, v - 0.4) / 0.6) ** 0.8
        y = y0 + 0.035 + 0.085 * s + 0.018 * max(0.0, v - 0.4) / 0.6
        # soft folds radiating over the top, fading out at the edge and the centre
        fold = 0.007 * math.cos(n_fold * a) * math.sin(math.pi * clamp((v - 0.35) / 0.6, 0.0, 1.0))
        return (math.sin(a) * r, y + fold, math.cos(a) * r)
    k.add(surface(crown, 96, 28, hint=(0.0, 1.0, 0.0)), m_ident(), CAP, mat=MAT["cloth"], ow=0.85)
    # the band: a snug, slightly lighter roll round the head
    band = [(head_r(y0 + 0.018) + 0.002, y0 + 0.018), (r0 - 0.006, y0 - 0.004), (r0 + 0.008, y0 + 0.004),
            (r0 + 0.012, y0 + 0.02), (r0 + 0.006, y0 + 0.036), (r0 - 0.006, y0 + 0.04)]
    k.add(lathe_smooth(band, 64), m_ident(), CAP_FOLD, mat=MAT["cloth"], ow=0.8)
    # a small cloth button where the folds gather
    k.add(superellipsoid(0.024, 0.014, 0.024, 0.9, 0.9, 14, 8), m_translate((0.0, y0 + 0.14, 0.0)), CAP_FOLD,
          mat=MAT["cloth"], ow=0.7)
    return k


TEAPOT_GLAZE_LOW = col("#6b3a1e")  # the darker iron glaze that pools toward the foot
TEAPOT_CLAY = col("#b88a62")  # the unglazed clay foot
BAMBOO_NODE = col("#b39552")
CORD = col("#5a2e24")


def teapot_kit():
    """Origin = the paw's grip at the top of the arched handle; the pot hangs below it, its spout
    pointing forward (+z) and the handle spanning side to side over the lid."""
    k = Kit()
    cy = -0.24  # pot centre
    R = 0.12

    def glaze(p):  # honey amber above, darkening to iron brown toward the foot, a soft step
        t = clamp((p[1] - (cy - R * 0.3)) / (R * 0.35), 0.0, 1.0)
        return tuple(TEAPOT_GLAZE_LOW[i] + (TEAPOT[i] - TEAPOT_GLAZE_LOW[i]) * t for i in range(3)) + (TEAPOT[3],)
    body = [(R * 0.5, cy - R * 0.8), (R * 0.78, cy - R * 0.72), (R * 0.97, cy - R * 0.35), (R, cy),
            (R * 0.94, cy + R * 0.4), (R * 0.72, cy + R * 0.68), (R * 0.56, cy + R * 0.76)]
    k.lathe(body, (0.0, 0.0, 0.0), TEAPOT, segs=48, color_fn=glaze, ow=0.85)
    # unglazed clay foot ring
    k.lathe([(R * 0.5, cy - R * 0.8), (R * 0.56, cy - R * 0.86), (R * 0.52, cy - R * 0.92), (0.0, cy - R * 0.92)],
            (0.0, 0.0, 0.0), TEAPOT_CLAY, segs=40, ow=0.6)
    # a crisp shoulder ridge
    k.add(lathe_smooth([(R * 0.88, cy + R * 0.48), (R * 0.9, cy + R * 0.52), (R * 0.86, cy + R * 0.56)], 48),
          m_ident(), TEAPOT_RIM, ow=0.0)
    # lid: a gentle dome with a pale rim and a round knob
    ly = cy + R * 0.76
    k.add(lathe_smooth([(R * 0.55, ly + 0.002), (R * 0.56, ly + 0.01), (R * 0.42, ly + 0.03), (R * 0.15, ly + 0.04),
                        (0.0, ly + 0.042)], 40), m_ident(), TEAPOT, ow=0.7)
    k.add(lathe_smooth([(R * 0.53, ly - 0.004), (R * 0.6, ly), (R * 0.6, ly + 0.008), (R * 0.53, ly + 0.01)], 40),
          m_ident(), TEAPOT_RIM, ow=0.0)
    k.sphere((0.0, ly + 0.056, 0.0), 0.022, TEAPOT_GLAZE_LOW, ow=0.7)
    # spout: full at the body, curving up and forward, with a rolled lip
    sp = [(0.0, cy - 0.025, R * 0.8), (0.0, cy + 0.0, R * 1.18), (0.0, cy + 0.05, R * 1.42), (0.0, cy + 0.095, R * 1.55)]
    k.tube(_catmull(sp, 8), TEAPOT, rx=0.036, segs=14, radius_fn=lambda t: 1.0 - 0.5 * t ** 0.8, ow=0.8)
    d = v_norm(v_sub(sp[-1], sp[-2]))
    k.add(_roll_geom(v_sub(sp[-1], v_scale(d, 0.006)), v_add(sp[-1], v_scale(d, 0.008)), 0.022), m_ident(),
          TEAPOT_RIM, ow=0.6)
    # lugs on the shoulders (left and right of the spout), each with a cord wrap, and the arched
    # bamboo handle over the lid with two nodes; the grip is at its top
    lug_y = cy + R * 0.6
    arch = [(R * 0.72, lug_y, 0.0), (R * 0.86, lug_y + 0.09, 0.0), (R * 0.5, -0.008, 0.0), (0.0, 0.0, 0.0),
            (-R * 0.5, -0.008, 0.0), (-R * 0.86, lug_y + 0.09, 0.0), (-R * 0.72, lug_y, 0.0)]
    path = _catmull(arch, 8)
    k.tube(path, PAL["bamboo"], rx=0.017, segs=10, ow=0.75)
    for f in (0.3, 0.7):
        i = int(f * (len(path) - 1))
        dd = v_norm(v_sub(path[i + 1], path[i - 1]))
        k.add(_roll_geom(v_sub(path[i], v_scale(dd, 0.006)), v_add(path[i], v_scale(dd, 0.006)), 0.021), m_ident(),
              BAMBOO_NODE, ow=0.5)
    for sx in (1.0, -1.0):
        k.sphere((sx * R * 0.72, lug_y, 0.0), 0.022, TEAPOT_GLAZE_LOW, ow=0.6)
        k.add(_roll_geom((sx * R * 0.74, lug_y + 0.012, 0.0), (sx * R * 0.76, lug_y + 0.038, 0.0), 0.02), m_ident(),
              CORD, ow=0.5)
    return k

# ---------------------------------------------------------------------------
# Pilgrim: the Edo pilgrim on the road to Ise or Shikoku's 88 temples: a deep, peaked straw hat
# (sugegasa) and a tall wooden staff (kongozue) with a small brass bell that sways as he walks.
# ---------------------------------------------------------------------------

STRAW = col("#f0bf55", 0.12)  # saturated so it stays straw-gold, not pink, under the night light
STRAW_DARK = col("#d39a3c", 0.08)
STRAW_RIM = col("#8a5526")
STAFF = col("#dfa456", 0.1)  # light unvarnished wood, warm enough to read at night
STAFF_CLOTH = col("#d8432f", 0.12)
BELL = PAL["gold"]
SUGEGASA = {"R": 0.46, "y_rim": -0.165, "y_apex": 0.21}


def _sugegasa_y(r):
    """Top surface: steep near the point and flaring toward the rim, the peaked profile of a
    pilgrim's sedge hat (deeper and steeper than the Lantern Bearer's straight shallow jingasa)."""
    R, y0, y1 = SUGEGASA["R"], SUGEGASA["y_rim"], SUGEGASA["y_apex"]
    t = r / R
    return y1 - (y1 - y0) * t ** 0.8


def sugegasa_kit():
    """Deep peaked straw hat resting on the crown (Anchor_Hat = crown top): pale woven straw in fine,
    soft concentric bands, a darker bound rim, a small knob at the point, and a dark inner band that
    sits on the head so nothing floats."""
    k = Kit()
    R = SUGEGASA["R"]
    n = 90
    top = [(R * i / n, _sugegasa_y(R * i / n)) for i in range(n + 1)]

    def weave(p):  # fine bands of lighter and darker straw: the woven look
        r = math.hypot(p[0], p[2])
        return STRAW if math.cos(2 * math.pi * r / 0.034) > -0.35 else STRAW_DARK
    k.lathe(list(reversed(top)), (0.0, 0.0, 0.0), STRAW, segs=72, color_fn=weave, ow=0.85)
    k.lathe([(r, y - 0.02) for r, y in top], (0.0, 0.0, 0.0), STRAW_DARK, segs=72, ow=0.0)  # underside
    yr = _sugegasa_y(R)
    k.tube(ring(R - 0.004, yr - 0.01, 1.0, 72), STRAW_RIM, rx=0.015, ry=0.015, segs=8, closed=True, ow=0.75)
    k.sphere((0.0, SUGEGASA["y_apex"] + 0.01, 0.0), 0.022, STRAW_RIM, ow=0.6)

    def head_r(y):
        return max(_body_r(y + CROWN_Y, a) for a in (0.0, math.pi / 2, math.pi))
    yb = -0.05
    k.add(lathe_smooth([(head_r(yb) + 0.02, yb - 0.01), (head_r(yb) + 0.02, yb + 0.005), (0.12, 0.02)], 48),
          m_ident(), STRAW_RIM, ow=0.0)
    return k


def pilgrim_staff_kit():
    """Origin = the grip; a tall straight staff, square in section like a kongozue, standing from the
    ground to above his head, with a red cloth cover under its low pointed top and a brass bell on a
    short cord on the outer side (its own node, Sway_Bell, swinging front to back)."""
    k = Kit()
    bell = Kit()
    y_lo, y_hi = -0.6, 0.78
    k.tube([(0.0, y_lo, 0.0), (0.0, y_hi, 0.0)], STAFF, rx=0.026, segs=4, ow=0.75)
    k.add(lathe_smooth([(0.0, y_hi + 0.03), (0.024, y_hi + 0.012), (0.026, y_hi)], 4), m_ident(), STAFF, ow=0.75)
    k.add(lathe_smooth([(0.03, y_hi - 0.13), (0.036, y_hi - 0.11), (0.036, y_hi - 0.03), (0.03, y_hi - 0.01)], 4),
          m_ident(), STAFF_CLOTH, mat=MAT["cloth"], ow=0.75)
    k.add(lathe_smooth([(0.036, y_hi - 0.08), (0.04, y_hi - 0.075), (0.04, y_hi - 0.062), (0.036, y_hi - 0.057)], 4),
          m_ident(), BELL, mat=MAT["gold"], ow=0.0)
    hang = (-0.036, y_hi - 0.12, 0.0)
    bp = (-0.1, y_hi - 0.27, 0.0)
    bell.tube([hang, (-0.075, y_hi - 0.17, 0.0), (bp[0], bp[1] + 0.07, 0.0)], STRAW_RIM, rx=0.008, segs=6, ow=0.0)
    bell.add(lathe_smooth([(0.0, 0.077), (0.048, 0.067), (0.074, 0.022), (0.08, -0.022), (0.067, -0.054),
                           (0.0, -0.048)], 24), m_translate(bp), BELL, mat=MAT["gold"], ow=0.75)
    bell.add(superellipsoid(0.077, 0.007, 0.077, 1, 1, 20, 4), m_translate((bp[0], bp[1] - 0.013, bp[2])),
             PAL["goldDeep"], mat=MAT["gold"], ow=0.0)
    return {"kit": k, "parts": {"Sway_Bell": _part(bell, hang)}}

# ---------------------------------------------------------------------------
# Cat Lady: a cotton tenugui tied over her head, as Edo women wore one at work, with its two knotted
# corners standing up like cat ears, so she and her summoned Cat read as a pair. (Story: the Imado
# legend of the old woman whose cat asked her to make the first beckoning-cat figures.)
# ---------------------------------------------------------------------------

SCARF = col("#e8893a", 0.1)  # persimmon (kaki-shibu) orange: warm against the cool night street
SCARF_DOT = col("#eef2fb", 0.12)  # white shibori dots


def _scarf_hem(th):
    """Hem height (crown = 0): above the brows in front, lower at the sides and the nape."""
    return -0.2 - 0.07 * (0.5 - 0.5 * math.cos(th)) - 0.015 * math.sin(th) ** 2


def _scarf_point(th, v, off=0.014):
    """Point on the scarf: th round the head (0 = front), v from the hem (0) up to the crown (1)."""
    y = _scarf_hem(th) * (1.0 - v) ** 1.0
    r = max(_body_r(y + CROWN_Y, th) + off, 0.0) if v < 0.999 else 0.0
    # soft gathers toward the back, fading at the hem and the crown
    r += 0.006 * math.sin(6 * th) * math.sin(math.pi * v) * (0.5 - 0.5 * math.cos(th))
    return (math.sin(th) * r, y + off * v, math.cos(th) * r)


def cat_scarf_kit():
    """Tenugui over the head (Anchor_Hat = crown top): a persimmon-orange cloth with a few white
    dots, a soft folded edge along the brow, and two knotted corners standing up on top like cat
    ears."""
    k = Kit()

    def shell(u, v):
        return _scarf_point(2 * math.pi * u, v)
    k.add(surface(shell, 160, 44, hint=(0.0, 1.0, 0.0)), m_ident(), SCARF, mat=MAT["cloth"], ow=0.85)
    # the folded edge: a soft roll along the hem
    hem = [_scarf_point(2 * math.pi * i / 96, 0.0, 0.016) for i in range(96)]
    k.tube(hem, SCARF, rx=0.011, ry=0.009, segs=10, closed=True, mat=MAT["cloth"], ow=0.75)
    # white shibori dots in staggered rows, each a thin disc lying on the cloth
    for row in range(4):
        v = 0.12 + row * 0.24
        y = _scarf_hem(0.0) * (1.0 - v)
        circ = 2 * math.pi * max(_body_r(y + CROWN_Y, math.pi / 2), 0.05)
        n = max(3, int(circ / 0.16))
        for i in range(n):
            th = 2 * math.pi * (i + 0.5 * (row % 2)) / n
            if _near_ear(th, v):
                continue
            p = _scarf_point(th, v, 0.0185)
            q = _scarf_point(th, v + 0.01, 0.0185)
            t = _scarf_point(th + 0.01, v, 0.0185)
            nrm = v_norm(_cross(v_sub(t, p), v_sub(q, p)))
            if v_dot(nrm, v_sub(p, (0.0, -0.3, 0.0))) < 0:
                nrm = v_scale(nrm, -1)
            xa = v_norm(v_sub(t, p))
            za = _cross(xa, nrm)
            k.add(superellipsoid(0.024, 0.003, 0.024, 1, 1, 16, 4), m_from_basis(xa, nrm, za, p), SCARF_DOT,
                  mat=MAT["cloth"], ow=0.0)
    for side in (1.0, -1.0):
        _scarf_ear(k, side)
    return k


EAR_TH, EAR_V = 0.88, 0.56  # where the knots sit: the top corners of the head, a little forward of the sides


def _near_ear(th, v):
    for side in (1.0, -1.0):
        d = math.atan2(math.sin(th - side * EAR_TH), math.cos(th - side * EAR_TH))
        if abs(d) < 0.5 and abs(v - EAR_V) < 0.3:
            return True
    return False


def _cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def _scarf_ear(k, side):
    """One knotted corner: the cloth's corner standing up out of a soft knot like a cat's ear, a wide,
    thin soft triangle facing forward with a rounded point that leans out (the same shape as her
    Cat's ears)."""
    th = side * EAR_TH
    base = _scarf_point(th, EAR_V, 0.0)
    axis = v_norm((math.sin(th) * 0.42, 1.0, 0.04))
    fwd = v_norm(v_sub((0.0, 0.0, 1.0), v_scale(axis, axis[2])))
    xa = v_norm(_cross(axis, fwd))
    h = 0.25

    def frame_at(t):
        p = v_add(base, v_scale(axis, -0.012 + t * h))
        p = v_add(p, v_scale(xa, side * 0.035 * t * t))  # the point curls out a little
        return {"p": p, "X": xa, "Z": fwd, "T": axis}

    def radius_at(t):
        taper = (1.0 - t) ** 0.85
        tip = math.sqrt(max(0.0, 1.0 - ((t - 0.86) / 0.14) ** 2)) if t > 0.86 else 1.0
        return (0.115 * (0.14 + 0.86 * taper) * tip, 0.034 * (0.45 + 0.55 * taper) * tip)

    rings = [0.5 - 0.5 * math.cos(math.pi * (i / 30)) for i in range(31)]
    k.add(loft(rings, 32, frame_at, radius_at, smooth_normals=True), m_ident(), SCARF, mat=MAT["cloth"], ow=0.85)
    # the knot: a soft round bundle where the corner is tied
    kc = v_add(base, v_scale(axis, 0.004))
    k.add(superellipsoid(0.105, 0.03, 0.044, 0.8, 0.8, 24, 12), m_from_basis(xa, axis, fwd, kc), SCARF,
          mat=MAT["cloth"], ow=0.6)


# ---------------------------------------------------------------------------
# Spider Lady (Jorogumo: a beauty by day, the spider who feeds at night). The lady is her long,
# sleek black hair, parted in the middle like the ghost women of the old tales, and a wide crimson
# obi wrapped round her middle and tied in a bow at the back. Both stay in both forms. At Midnight
# the bow becomes a round spider body behind her and six chubby, gold-banded legs come out from
# under the sash at her sides (her arms, turned forward, are the front pair), and her eyes turn
# sly. Built in Anchor_Body space (glb units, origin at the lowest hem point); the hair is moved
# to Anchor_Hat space (crown top) at the end.
# ---------------------------------------------------------------------------

SILK = col("#d8394b", 0.06)  # crimson silk: stays red, not maroon, under the night light
SILK_DEEP = col("#9e2337", 0.03)  # the bow's knot and the shaded undersides
WEB_GOLD = col("#f6c453", 0.2)
LEG_SILK = col("#e2475a", 0.1)  # the legs a shade brighter, so they hold their red on the night street
# body cross-section r(y, th) = a + b cos(th) + c cos(2 th) (th = 0 at the front), measured on
# spirit_base.glb; above HEAD_CY the head is the HEAD ellipsoid
_BODY_RING = [(0.3, 0.4307, -0.0069, -0.0048), (0.32, 0.4216, -0.0059, -0.0054), (0.34, 0.4133, -0.0038, -0.0058),
              (0.36, 0.4059, -0.0031, -0.0055), (0.38, 0.3999, -0.0018, -0.0059), (0.4, 0.3953, -0.0012, -0.0057),
              (0.42, 0.3919, -0.0006, -0.006), (0.44, 0.3902, -0.0002, -0.0059), (0.46, 0.3894, 0.0, -0.0059),
              (0.48, 0.3894, 0.0001, -0.0059), (0.5, 0.3901, 0.0, -0.006), (0.52, 0.3919, 0.0, -0.0061),
              (0.54, 0.3945, 0.0, -0.0063), (0.56, 0.3961, 0.0, -0.0065), (0.58, 0.4002, 0.0, -0.0068),
              (0.6, 0.4052, 0.0, -0.0072), (0.62, 0.4113, 0.0, -0.0076), (0.64, 0.4144, 0.0, -0.0079),
              (0.66, 0.42, 0.0, -0.0083), (0.68, 0.4249, 0.0, -0.0088), (0.7, 0.4292, 0.0, -0.0093),
              (0.72, 0.4311, 0.0, -0.0095), (0.74, 0.4345, 0.0, -0.01), (0.76, 0.4373, 0.0, -0.0104),
              (0.78, 0.439, 0.0, -0.0107), (0.8, 0.4405, 0.0, -0.0109), (0.82, 0.442, 0.0, -0.0112),
              (0.84, 0.443, 0.0, -0.0114), (0.86, 0.4435, 0.0, -0.0115), (0.88, 0.4436, 0.0, -0.0115)]
HEAD_CY = CROWN_Y - HEAD["ry"]  # head centre height in the glb (0.8812)


def body_r(y, th):
    """Body radius at height y in direction th (0 = front, +x side at +pi/2), glb units."""
    if y >= HEAD_CY:
        k = math.sqrt(max(1e-6, 1.0 - ((y - HEAD_CY) / HEAD["ry"]) ** 2))
        return 1.0 / math.sqrt((math.sin(th) / (HEAD["rx"] * k)) ** 2 + (math.cos(th) / (HEAD["rz"] * k)) ** 2)
    y = clamp(y, _BODY_RING[0][0], _BODY_RING[-1][0])
    for r0, r1 in zip(_BODY_RING, _BODY_RING[1:]):
        if y <= r1[0]:
            t = (y - r0[0]) / (r1[0] - r0[0])
            a, b, c = (r0[k] + (r1[k] - r0[k]) * t for k in (1, 2, 3))
            return a + b * math.cos(th) + c * math.cos(2 * th)
    return _BODY_RING[-1][1]


def on_body(th, y, off):
    """A point `off` out from the body (horizontally) at angle th and height y."""
    r = body_r(y, th) + off
    return (math.sin(th) * r, y, math.cos(th) * r)


def _wrapped(th0, y0):
    """Local sheet space (u along the body round from th0, v up, h out) wrapped onto the body."""
    r0 = body_r(y0, th0)

    def at(u, v, h):
        return on_body(th0 + u / r0, y0 + v, h)
    return at


def _web_line(k, pts_fn, n, lw, color=WEB_GOLD, mat=MAT["gold"], out_fn=None):
    """A thin flat strip through the points pts_fn(t), lying on a surface that faces out from the
    body axis (or along out_fn(p))."""
    pts = [pts_fn(i / n) for i in range(n + 1)]
    pts = [p for p in pts if p is not None]
    if len(pts) < 2:
        return
    pos, nrm, idx = [], [], []
    for i, p in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        tng = v_norm(v_sub(b, a))
        out = out_fn(p) if out_fn else v_norm((p[0], 0.0, p[2]))
        side = v_norm(_cross(out, tng))
        pos += [v_add(p, v_scale(side, -lw / 2)), v_add(p, v_scale(side, lw / 2))]
        nrm += [out, out]
    for i in range(len(pts) - 1):
        a = 2 * i
        idx += [a, a + 2, a + 1, a + 1, a + 2, a + 3]
    orient_all(pos, idx, nrm)
    k.add(Geom(pos, nrm, idx), m_ident(), color, mat=mat, ow=0.0)


# ---- hair -------------------------------------------------------------------------------------
# The hair is one soft shell over the head, parameterised by the angle round from the front
# (deg, + toward +x) and m: the angle from the crown down over the head (0 .. pi/2 at HEAD_CY),
# then on down the body as distance / ry. Where it ends, by angle round from the front:
HAIR_FACE = 36.0  # the face window's half width: the hair frames the face outside the eyes (29 deg)
HAIR_BOTTOM = [(0.0, 1.16), (14.0, 1.15), (26.0, 1.11), (HAIR_FACE, 1.055),  # the hairline from the part
               (HAIR_FACE + 1.5, 0.535), (46.0, 0.5), (55.0, 0.535),  # two long locks either side of her face
               (64.0, 0.765), (88.0, 0.8), (108.0, 0.755),  # over the shoulders, angled back, clear of the arms
               (126.0, 0.5), (180.0, 0.47)]  # long down her back
HAIR_TIPS = 13.5  # the ends down her back fall in soft rounded tips this many degrees apart
HAIR_PART = 4.5  # half width of the centre part (deg)


def _hair_bottom(a):
    a = abs(a)
    y = _interp(HAIR_BOTTOM, a)
    if a > 126.0:  # soft rounded tips along the ends
        y += 0.03 * (1.0 - abs(math.cos(math.pi * (a - 126.0) / HAIR_TIPS))) * _sstep(126.0, 136.0, a)
    return y


def _m_of_y(y):
    if y >= HEAD_CY:
        return math.acos(clamp((y - HEAD_CY) / HEAD["ry"], -1.0, 1.0))
    return math.pi / 2 + (HEAD_CY - y) / HEAD["ry"]


def _hair_base(a_deg, m):
    """Point on the body and its outward normal at (angle round, m)."""
    th = math.radians(a_deg)
    if m <= math.pi / 2:
        st, ct = math.sin(m), math.cos(m)
        p = (HEAD["rx"] * st * math.sin(th), HEAD_CY + HEAD["ry"] * ct, HEAD["rz"] * st * math.cos(th))
        n = v_norm((p[0] / HEAD["rx"] ** 2, (p[1] - HEAD_CY) / HEAD["ry"] ** 2, p[2] / HEAD["rz"] ** 2))
        return p, n
    y = HEAD_CY - (m - math.pi / 2) * HEAD["ry"]
    return on_body(th, y, 0.0), (math.sin(th), 0.0, math.cos(th))


def _hair_thick(a_deg, y):
    a = abs(a_deg)
    t = 0.026
    # soft strands: shallow grooves running down from the part, fading out at the crown
    wave = 0.5 + 0.5 * math.cos(2 * math.pi * (a - HAIR_PART) / 13.0)
    t *= 1.0 - 0.16 * wave * _sstep(0.0, 0.08, 1.31 - y) * _sstep(HAIR_PART, HAIR_PART * 2.5, a)
    # the long locks swell a little toward their ends, so they hang with weight
    t += 0.012 * _sstep(38.0, 42.0, a) * (1.0 - _sstep(52.0, 56.0, a)) * _sstep(0.72, 0.58, y)
    t += 0.016 * _sstep(40.0, 70.0, a) * _sstep(0.74, 0.86, y) * (1.0 - _sstep(0.98, 1.1, y))  # soft fullness at the sides
    t += 0.01 * _sstep(100.0, 140.0, a) * (1.0 - _sstep(0.8, 0.9, y))  # the long fall down her back
    if a < HAIR_PART * 2.2:  # the centre part: a crease running back from the hairline
        t *= 1.0 - 0.5 * max(0.0, 1.0 - (a / (HAIR_PART * 2.2)) ** 2) * _sstep(0.95, 1.06, y)
    return t


def _hair_edge(a_deg, y):
    """0 at the hair's edges, 1 a few centimetres in: rounds the hair off to the body there."""
    yb = _hair_bottom(a_deg)
    f = clamp((y - yb) / 0.045, 0.0, 1.0)
    a = abs(a_deg)
    if a > HAIR_FACE and y < 1.07:  # the inner edge of each long lock beside the face
        f = min(f, clamp((a - HAIR_FACE) / 6.0, 0.0, 1.0) + clamp((y - 1.06) / 0.03, 0.0, 1.0))
    if 50.0 < a < 70.0 and y < 0.8:  # the outer edge of each long lock, below the shoulder line
        f = min(f, clamp((_interp([(50.0, 1.0), (55.0, 0.75), (66.0, 0.0)], a)) * 4.0, 0.0, 1.0)
                + clamp((y - 0.78) / 0.03, 0.0, 1.0))
    return math.sqrt(f)


def hair_off(a_deg, y):
    """How far the hair's outer surface stands off the body at (angle round, height); 0 where there
    is no hair (used by the clearance check too)."""
    if y < _hair_bottom(a_deg):
        return 0.0
    crown = 0.01 * _sstep(1.2, 1.33, y)  # the real crown is a little fuller than the head ellipsoid
    return 0.003 + crown + _hair_thick(a_deg, y) * _hair_edge(a_deg, y)


def hair_point(a_deg, t, lift=0.0, inner=False):
    m = t * _m_of_y(_hair_bottom(a_deg))
    p, n = _hair_base(a_deg, m)
    y = p[1]
    crown = 0.01 * _sstep(1.2, 1.33, y)
    e = _hair_edge(a_deg, y) if t < 0.999 else 0.0
    off = 0.003 + crown + (-0.006 * e if inner else _hair_thick(a_deg, y) * e + lift)
    return v_add(p, v_scale(n, off))


def _hair_cols():
    """Angles round for the hair's columns: fine at the face window's edges, where the hairline
    drops to the long locks."""
    cols = []
    a = -180.0
    while a < 180.0:
        near = min(abs(abs(a) - HAIR_FACE), abs(abs(a) - HAIR_FACE - 1.5))
        cols.append(a)
        a += 0.3 if near < 3.0 else (1.0 if abs(a) < 70 else 1.5)
    cols.append(180.0)
    return cols


def _hair_sheet(k, cols, rows, inner, color, ow):
    pos, idx = [], []
    for a in cols:
        for j in range(rows + 1):
            t = j / rows
            pos.append(hair_point(a, 1.0 - (1.0 - t) ** 1.25, inner=inner))
    nr = rows + 1
    for i in range(len(cols) - 1):
        for j in range(rows):
            a0, b0 = i * nr + j, (i + 1) * nr + j
            idx += [a0, b0, a0 + 1, a0 + 1, b0, b0 + 1]
    nrm = accumulate_normals(pos, idx)
    ref = [v_norm(v_sub(p, (0.0, HEAD_CY - 0.25, 0.0))) for p in pos]
    if inner:
        ref = [v_scale(r, -1) for r in ref]
    nrm = [n if v_dot(n, r) >= 0 else v_scale(n, -1) for n, r in zip(nrm, ref)]
    orient_all(pos, idx, nrm)
    k.add(Geom(pos, nrm, idx), m_ident(), color, mat=MAT["cloth"], ow=ow)


def _hair_out(p):
    return v_norm(v_sub(p, (0.0, HEAD_CY - 0.25, 0.0)))


def spider_hair_kit():
    """Long sleek black hair parted in the middle: it frames her face in two long locks to her
    cheeks, sits short over the shoulders (clear of her arms) and falls long down her back, with
    crisp shine strokes and one gold comb."""
    k = Kit()
    cols = _hair_cols()
    _hair_sheet(k, cols, 52, False, HAIR, 0.85)
    _hair_sheet(k, cols, 16, True, HAIR, 0.0)
    # shine: a broken halo of crisp strokes round the crown, either side of the part
    for sx in (1.0, -1.0):
        for a0, a1, y in ((9.0, 34.0, 1.205), (40.0, 72.0, 1.185), (86.0, 120.0, 1.18)):
            def stroke(t, a0=a0, a1=a1, y=y, sx=sx):
                a = sx * (a0 + (a1 - a0) * t)
                yy = y - 0.012 * math.sin(math.pi * t)
                return hair_point(a, _m_of_y(yy) / _m_of_y(_hair_bottom(a)), lift=0.0015)
            _web_line(k, stroke, 24, 0.016, HAIR_SHINE, MAT["cloth"], _hair_out)
    # a long stroke down each lock beside the face
    for sx in (1.0, -1.0):
        def lock(t, sx=sx):
            y = 1.0 - 0.27 * t
            a = sx * 47.0
            return hair_point(a, _m_of_y(y) / _m_of_y(_hair_bottom(a)), lift=0.0015)
        _web_line(k, lock, 20, 0.013, HAIR_SHINE, MAT["cloth"], _hair_out)
    # the comb: a gold half moon set into the hair above her right temple
    a, y = 50.0, 1.17
    p = hair_point(a, _m_of_y(y) / _m_of_y(_hair_bottom(a)))
    n = _hair_out(p)
    up = v_norm(v_sub((0.0, 1.0, 0.0), v_scale(n, n[1])))
    x = v_norm(_cross(up, n))
    up = v_norm(v_add(up, v_scale(x, 0.35)))  # tilted along the head
    x = v_norm(_cross(up, n))
    # the comb is a half spider web in gold: the day's one hint of what she is
    comb = Kit()
    rw = 0.105
    for j in range(5):
        ang = math.pi * j / 4
        comb.tube([(0.0, 0.0, 0.004), (rw * math.cos(ang), rw * math.sin(ang), 0.004)], PAL["gold"], rx=0.0065, segs=6,
                  mat=MAT["gold"], ow=0.3)
    for rr in (0.4, 0.72, 1.0):
        arc = []
        for i in range(25):
            ang = math.pi * i / 24
            sag = 1.0 - 0.1 * math.sin(4 * ang) ** 2 if rr < 1.0 else 1.0
            arc.append((rw * rr * sag * math.cos(ang), rw * rr * sag * math.sin(ang), 0.004))
        comb.tube(arc, PAL["gold"], rx=0.0085 if rr == 1.0 else 0.006, segs=6, mat=MAT["gold"], ow=0.3)
    comb.add(superellipsoid(0.012, 0.012, 0.007, 1, 1, 12, 6), m_translate((0.0, 0.0, 0.006)), PAL["gold"], mat=MAT["gold"],
             ow=0.3)
    k.merge(comb, m_from_basis(x, up, n, v_add(p, v_scale(n, -0.004))))
    # hat anchor space: the crown top is the origin
    out = Kit()
    out.merge(k, m_translate((0.0, -CROWN_Y, 0.0)))
    return out


# ---- sash -------------------------------------------------------------------------------------
# The arms rest against the body down to y 0.44 at the sides, so the obi sits just below them,
# where the cloak barely moves; its lower edge flares out a little so the cloak's sway stays
# inside it.
OBI_TOP, OBI_BOT = 0.452, 0.352


def _obi_off(v):
    """The band's profile, v 0 (top edge) .. 1 (bottom edge): rounded at both edges, standing a
    little further off toward the bottom."""
    base = 0.012 + 0.018 * v
    top = math.sqrt(clamp(v / 0.14, 0.0, 1.0))
    bot = 0.55 + 0.45 * math.sqrt(clamp((1.0 - v) / 0.12, 0.0, 1.0))
    return 0.003 + (base - 0.003) * top * bot


def obi_point(th, v, lift=0.0):
    y = OBI_TOP - (OBI_TOP - OBI_BOT) * v
    return on_body(th, y, _obi_off(v) + lift)


def _obi_band(k):
    k.add(surface(lambda u, v: obi_point(2 * math.pi * u, v), 160, 18, hint=(0.0, 0.0, 1.0)), m_ident(), SILK,
          mat=MAT["cloth"], ow=0.85)
    # the hidden underside of the flared lower edge, tucked back into the body
    k.add(surface(lambda u, v: on_body(2 * math.pi * u, OBI_BOT + 0.012 * v, -0.012 + (_obi_off(1.0) + 0.012) * (1 - v)),
                  160, 3, hint=(0.0, -1.0, 0.0)), m_ident(), SILK_DEEP, mat=MAT["cloth"], ow=0.0)
    # the obijime: a gold cord round the middle of the band
    k.tube([obi_point(2 * math.pi * i / 160, 0.5, 0.004) for i in range(160)], WEB_GOLD, rx=0.0065, segs=8, closed=True,
           mat=MAT["gold"], ow=0.4)


# the bow at her back: a fan of two puffed loops round the knot, kept inside her silhouette from
# the front
BACK_LOOP_IN, BACK_LOOP_OUT, BACK_LOOP_HALF = 0.045, 0.25, math.radians(38.0)


def _back_loop(sx, t, an, lift):
    at = _wrapped(math.pi, 0.425)
    rho = BACK_LOOP_IN + (BACK_LOOP_OUT - BACK_LOOP_IN) * t * math.sqrt(max(0.0, 1.0 - 0.55 * an * an))
    half = BACK_LOOP_HALF * (0.45 + 0.55 * _sstep(0.0, 0.55, t))
    phi = math.radians(6.0) + an * half
    tip = math.sqrt(max(0.0, 1.0 - max(0.0, (t - 0.6) / 0.4) ** 2))
    h = 0.03 + 0.05 * (0.3 + 0.7 * _sstep(0.0, 0.45, t)) * tip * max(0.0, 1.0 - an * an) ** 0.55
    return at(sx * rho * math.cos(phi), rho * math.sin(phi), h + lift)


def _back_bow(k):
    at = _wrapped(math.pi, 0.425)
    for sx in (1.0, -1.0):
        k.add(surface(lambda t, j, sx=sx: _back_loop(sx, 0.01 + 0.99 * t, -1 + 2 * j, 0.0), 40, 28,
                      hint=(0.0, 0.0, -1.0)), m_ident(), SILK, mat=MAT["cloth"], ow=0.85)
        k.add(surface(lambda t, j, sx=sx: _back_loop(sx, 0.01 + 0.99 * t, -1 + 2 * j, -0.035 - 0.02 * (1 - (2 * j - 1) ** 2)),
                      40, 12, hint=(0.0, 0.0, 1.0)), m_ident(), SILK_DEEP, mat=MAT["cloth"], ow=0.0)
    # two long ends hanging from the knot, standing off the cloak so its sway stays behind them
    for sx in (1.0, -1.0):
        def tail(s_, j, sx=sx, lift=1.0):
            a = -1 + 2 * j
            s_end = 1.0 - 0.18 * (1.0 - abs(a))
            ss = s_ * s_end
            u = sx * (0.018 + 0.05 * ss) + a * (0.03 + 0.012 * ss)
            v = -0.03 - 0.17 * ss
            return at(u, v, 0.035 + 0.025 * ss + lift * 0.012 * max(0.0, 1 - a * a) ** 0.5)
        k.add(surface(tail, 24, 10, hint=(0.0, 0.0, -1.0)), m_ident(), SILK, mat=MAT["cloth"], ow=0.8)
        k.add(surface(lambda s_, j, sx=sx: tail(s_, j, sx, -0.5), 24, 4, hint=(0.0, 0.0, 1.0)), m_ident(), SILK_DEEP,
              mat=MAT["cloth"], ow=0.0)
    # the knot
    kp = at(0.0, 0.0, 0.045)
    k.add(superellipsoid(0.05, 0.058, 0.035, 0.62, 0.7, 28, 16), m_translate(kp), SILK_DEEP, mat=MAT["cloth"], ow=0.8)


def spider_sash_kit():
    """Day: the wrapped obi with its bow tied at the back."""
    k = Kit()
    _obi_band(k)
    _back_bow(k)
    return k


# ---- midnight ---------------------------------------------------------------------------------
# legs: four a side, like a real spider. (root angle from the front toward +x, the direction it
# reaches, knee height, reach): the front pair reaches forward ahead of her arm, the other three
# fan back behind it, so her stubby arm sits in the gap
SPIDER_LEGS = [(54.0, 44.0, 0.585, 1.0), (104.0, 106.0, 0.575, 1.04), (128.0, 134.0, 0.555, 1.0),
               (152.0, 162.0, 0.53, 0.94)]
LEG_ROOT_Y = 0.335  # the legs leave the body just under the sash
LEG_TIP_Y = -0.09  # toes just off the ground, as if she stands on them
LEG_FEMUR, LEG_TIBIA, LEG_TARSUS = 0.034, 0.027, 0.02  # radii of the three segments


def _leg_joints(root_deg, dir_deg, knee_y, reach):
    """Root (inside the body), exit, knee, ankle, toe: in (angle, radius from the body axis, y)."""
    y0 = LEG_ROOT_Y
    rb = body_r(y0, math.radians(root_deg))
    return [(root_deg, rb - 0.03, y0), (root_deg + (dir_deg - root_deg) * 0.2, rb + 0.065, y0 + 0.012),
            (dir_deg, rb + 0.15 * reach, knee_y), (dir_deg, rb + 0.3 * reach, 0.24),
            (dir_deg, rb + 0.37 * reach, LEG_TIP_Y)]


def _polar(a_deg, r, y):
    t = math.radians(a_deg)
    return (math.sin(t) * r, y, math.cos(t) * r)


def _segment(a, b, bow, n=10):
    """Points from joint a to joint b (angle, radius, y), bowed out by `bow` (fraction of length)
    away from the body axis and up, so each segment is a soft curve, not a ruler line."""
    pa, pb = _polar(*a), _polar(*b)
    mid = v_scale(v_add(pa, pb), 0.5)
    ln = v_len(v_sub(pb, pa))
    out = v_norm((mid[0], 0.0, mid[2]))
    tng = v_norm(v_sub(pb, pa))
    nrm = v_norm(v_sub(v_add(out, (0.0, 1.0, 0.0)), v_scale(tng, v_dot(v_add(out, (0.0, 1.0, 0.0)), tng))))
    return [v_add(v_add(pa, v_scale(v_sub(pb, pa), i / n)), v_scale(nrm, bow * ln * math.sin(math.pi * i / n)))
            for i in range(n + 1)]


def spider_leg(root_deg, dir_deg, knee_y, reach):
    """One leg: a rounded thigh rising to a high knee, a long shin angling down and out, and a
    short foot dropping to a small round toe, with gold beads at the knee and ankle (the
    jorogumo's banded legs). Returns the kit and its root (the sway pivot)."""
    j = _leg_joints(root_deg, dir_deg, knee_y, reach)
    leg = Kit()
    thigh = _catmull([_polar(*j[0]), _polar(*j[1])], 4)[:-1] + _segment(j[1], j[2], 0.06, 12)
    leg.tube(thigh, LEG_SILK, rx=LEG_FEMUR, segs=16, radius_fn=lambda t: 1.0 - 0.12 * t, mat=MAT["cloth"], ow=0.8)
    leg.tube(_segment(j[2], j[3], 0.05, 14), LEG_SILK, rx=LEG_TIBIA, segs=14, radius_fn=lambda t: 1.0 - 0.18 * t,
             mat=MAT["cloth"], ow=0.75)
    leg.tube(_segment(j[3], j[4], -0.04, 10), LEG_SILK, rx=LEG_TARSUS, segs=12, radius_fn=lambda t: 1.0 - 0.45 * t,
             mat=MAT["cloth"], ow=0.7)
    knee, ankle, toe = _polar(*j[2]), _polar(*j[3]), _polar(*j[4])
    leg.add(superellipsoid(0.034, 0.034, 0.034, 1, 1, 16, 10), m_translate(knee), WEB_GOLD, mat=MAT["gold"], ow=0.5)
    leg.add(superellipsoid(0.025, 0.025, 0.025, 1, 1, 14, 8), m_translate(ankle), WEB_GOLD, mat=MAT["gold"], ow=0.5)
    leg.add(superellipsoid(0.012, 0.012, 0.012, 1, 1, 12, 8), m_translate(toe), LEG_SILK, mat=MAT["cloth"], ow=0.5)
    return leg, _polar(*j[0])


def _band(k, pts, t, r):
    """A gold band round the leg at parameter t along it."""
    i = min(len(pts) - 2, max(1, int(t * (len(pts) - 1))))
    c = pts[i]
    tng = v_norm(v_sub(pts[i + 1], pts[i - 1]))
    x = v_norm(_cross(tng, (0.0, 1.0, 0.0)) if abs(tng[1]) < 0.95 else _cross(tng, (1.0, 0.0, 0.0)))
    y = _cross(tng, x)
    ring = [v_add(c, v_add(v_scale(x, r * math.cos(2 * math.pi * j / 24)), v_scale(y, r * math.sin(2 * math.pi * j / 24))))
            for j in range(24)]
    k.tube(ring, WEB_GOLD, rx=0.0085, segs=10, closed=True, mat=MAT["gold"], ow=0.5)


def _spider_body(k):
    """Where the bow was: a round spider body behind her, crimson with gold bands like a jorogumo's
    stripes, tied to the sash by a short knot."""
    rb = body_r(0.43, math.pi)
    c = (0.0, 0.45, -(rb + 0.19))
    tilt = m_rot_x(math.radians(-18.0))  # its far end lifts a little
    M = m_chain(m_translate(c), tilt)
    k.add(superellipsoid(0.165, 0.15, 0.235, 1.0, 1.0, 36, 24), M, SILK, mat=MAT["cloth"], ow=0.85)
    for z in (0.09, -0.02, -0.12):
        ring = []
        for j in range(40):
            a = 2 * math.pi * j / 40
            # a band round the body at depth z (ellipsoid cross-section there), lying on its surface
            s = math.sqrt(max(0.0, 1.0 - (z / 0.235) ** 2))
            ring.append((0.166 * s * math.cos(a), 0.151 * s * math.sin(a), z))
        k.tube(ring, WEB_GOLD, matrix=M, rx=0.011, segs=10, closed=True, mat=MAT["gold"], ow=0.4)
    # the knot that ties it to the sash
    kp = on_body(math.pi, 0.425, 0.04)
    k.add(superellipsoid(0.05, 0.05, 0.04, 0.7, 0.7, 24, 14), m_translate(kp), SILK_DEEP, mat=MAT["cloth"], ow=0.7)


def spider_night_kit():
    """Midnight: the same sash, the bow become a spider body behind her, and six legs out from
    under the sash at her sides (four a side), each its own node so it can tap."""
    k = Kit()
    _obi_band(k)
    _spider_body(k)
    parts = {}
    for sx, side in ((1.0, "R"), (-1.0, "L")):
        for n, (root, aim, knee_y, reach) in enumerate(SPIDER_LEGS):
            leg, pivot = spider_leg(sx * root, sx * aim, knee_y, reach)
            parts["Sway_Leg_%s%d" % (side, n + 1)] = _part(leg, pivot)
    return {"kit": k, "parts": parts}

def _sly_inside(side):
    """Inside the sly eye: the guest's eye with a straight upper lid that slants down toward the
    nose (u points to +x on both eyes, so the right eye's nose side is -u)."""
    from build_spirit import EYE

    def inside(u, v):
        lid = 0.03 + side * 0.24 * u - 1.0 * u * u
        return (u / EYE["rx"]) ** 2 + (v / EYE["ry"]) ** 2 <= 1.0 and v <= lid
    return inside


def sly_eyes_build(root):
    """Midnight eyes: Eye_R / Eye_L (and their highlights), built exactly like the base spirit's
    eyes (same head wrap, pivot and ink) so SpiritRig moves and blinks them the same way, but with a
    flat lid slanting toward the nose: a cartoon sly look, still the guests' ink face. Their nodes sit
    where the base eyes sit under Face, so the prop rides Face with no offset."""
    import build_spirit as bs

    head = bs.HeadSurface()
    ink = tuple(bs.hex_rgb("#221a38")) + (0.9,)
    white = (1.0, 1.0, 1.0, 1.0)
    anchor = -0.32 * bs.EYE["ry"]
    catch_c = (-0.03, -0.038)
    for name, side in (("R", 1.0), ("L", -1.0)):
        bnd = boundary_from_inside(_sly_inside(side), (0.0, -0.04), 0.16, 96)
        tpl = bs.dome_template(bnd, center=(0.0, -0.04), rings=10, segs=96, height=bs.EYE["h"], rim_lift=bs.EYE["lift"],
                               skirt=0.014, prof=6)
        catch = bs.seat(bs.dome_template(bs.ellipse(0.017, 0.019, catch_c[0], catch_c[1]), center=catch_c, rings=5,
                                         segs=28, height=0.0008, rim_lift=0.0009, skirt=0.003, prof=6), bs.EYE_TOP)
        f = {"yaw": side * bs.FACE["eyeYaw"], "pitch": bs.FACE["eyePitch"], "anchorV": anchor}
        eye, frame = bs.face_feature("Eye_" + name, root, head, tpl, f, ink)
        bs.face_feature("Eye_%s_Highlight" % name, eye, head, catch, f, white, rel=frame)

# ---------------------------------------------------------------------------
# Tengu (boss): the mountain yokai of Edo stories, in a mountain monk's small black cap (tokin),
# whipping up winds with a feather fan. Two forms that swap each time its need flips (tengu_shift):
# the red long-nosed Tengu (wants Joy) and the crow Tengu (wants Food), whose beak reads as hungry.
# Its crimson body is the boss's own body colour (StreetModels.BOSS_COLORS).
# ---------------------------------------------------------------------------

TENGU_RED = col("#d24a3c", 0.03)
TENGU_RED_TIP = col("#e0604a", 0.05)
TOKIN = col("#2c2734", 0.02)
TOKIN_PLEAT = col("#4d4559")
FEATHER = col("#f8dc98", 0.3)
FEATHER_TIP = col("#6a3f2a")
FAN_HANDLE = col("#6e2a2a")
WING = col("#27222e", 0.02)
WING_EDGE = col("#8a809a", 0.05)
BEAK = col("#4a4458", 0.04)
BEAK_HI = col("#8c849c", 0.06)


def _feather(base, axis, across, length, width, normal, color_of, curl=0.0, thick=0.004, nu=6, nv=16):
    """One feather: a thin leaf from a point at its root to a rounded tip, curling a little toward
    `normal`; color_of(t) colours it along its length (t = 0 root, 1 tip)."""
    def fn(u, v):
        x = u * 2 - 1
        half = width * math.sin(math.pi * min(1.0, 0.15 + 0.85 * v ** 0.7)) ** 0.55 * (1.0 - 0.2 * v)
        if v > 0.82:
            half *= math.sqrt(max(0.0, 1.0 - ((v - 0.82) / 0.18) ** 2))
        p = v_add(base, v_scale(axis, v * length))
        p = v_add(p, v_scale(across, x * half))
        return v_add(p, v_scale(normal, curl * v * v * length + 0.003 * (1 - x * x)))
    g = surface(fn, nu, nv, hint=normal, thick=thick)
    k = Kit()
    k.add(g, m_ident(), color_of(0.0), color_fn=lambda q: color_of(clamp(v_dot(v_sub(q, base), axis) / length, 0.0, 1.0)),
          ow=0.7)
    return k


def _face_point(yaw, pitch):
    """Point and normal on the head (Face node space: head centre at the origin, glb units)."""
    import build_spirit as bs
    global _HEAD_SURFACE
    if _HEAD_SURFACE is None:
        _HEAD_SURFACE = bs.HeadSurface()
    p, n = _HEAD_SURFACE.sample(yaw, pitch)
    return v_scale(p, bs.RIG_SCALE), n


_HEAD_SURFACE = None


def tengu_nose_kit():
    """Face: the red Tengu's long nose, straight out from between the eyes and tilted up a little,
    tapering to a soft rounded tip, its root sunk into the face."""
    k = Kit()
    p, _ = _face_point(0.0, -0.15)
    d = v_norm((0.0, math.sin(math.radians(22)), math.cos(math.radians(22))))
    sink, L = 0.045, 0.34
    base = v_sub(p, v_scale(d, sink))
    xa = (1.0, 0.0, 0.0)
    za = v_norm(_cross(xa, d))

    def centre(t):  # straight out, lifting a little more toward the tip
        return v_add(v_add(base, v_scale(d, t * (L + sink))), v_scale(za, 0.03 * t * t))

    def frame_at(t):
        tan = v_norm(v_sub(centre(min(1.0, t + 0.01)), centre(max(0.0, t - 0.01))))
        return {"p": centre(t), "X": xa, "Z": v_norm(_cross(tan, xa)), "T": tan}

    def radius_at(t):
        r = 0.066 * (1.0 - 0.5 * t ** 0.8) + 0.01 * smooth(0.62, 0.9, t)  # thick root, a rounded tip
        if t > 0.86:
            r *= math.sqrt(max(0.0, 1.0 - ((t - 0.86) / 0.14) ** 2))
        return (r, r * 0.92)

    def shade(q):
        t = clamp(v_dot(v_sub(q, base), d) / (L + sink), 0.0, 1.0)
        return TENGU_RED_TIP if t > 0.72 else TENGU_RED
    rings = [0.5 - 0.5 * math.cos(math.pi * (i / 30)) for i in range(31)]
    k.add(loft(rings, 32, frame_at, radius_at, smooth_normals=True), m_ident(), TENGU_RED, color_fn=shade, ow=0.85)
    return k


def tokin_kit():
    """The mountain monk's small black cap (tokin) worn on the brow (Anchor_Hat = crown top): a
    six-sided cap with soft creases, flat-topped and standing up above the brow, so it shows over
    the head from the front and reads as a cap from the side."""
    k = Kit()
    a = math.radians(20)  # from the crown toward the front, so it stands up above the brow
    c = (0.0, -HEAD["ry"] + HEAD["ry"] * math.cos(a), HEAD["rz"] * math.sin(a))
    up = v_norm((0.0, math.cos(a) / HEAD["ry"], math.sin(a) / HEAD["rz"]))
    fwd = v_norm(_cross((1.0, 0.0, 0.0), up))
    xa = (1.0, 0.0, 0.0)
    R, H = 0.08, 0.15

    def hexr(th):  # a soft hexagon
        return math.cos(math.pi / 6) / math.cos(((th + math.pi / 6) % (math.pi / 3)) - math.pi / 6) * 0.35 + 0.65

    def cap(u, v):
        th = 2 * math.pi * u
        taper = 1.0 - 0.32 * v ** 1.4
        top = math.sqrt(max(0.0, 1.0 - max(0.0, (v - 0.82) / 0.18) ** 2)) if v > 0.82 else 1.0
        r = R * hexr(th) * taper * top
        h = -0.025 + H * min(v, 0.86) / 0.86 + 0.012 * max(0.0, v - 0.86) / 0.14
        return v_add(c, v_add(v_scale(up, h), v_add(v_scale(xa, math.sin(th) * r), v_scale(fwd, math.cos(th) * r))))

    def crease(q):
        d = v_sub(q, c)
        th = math.atan2(v_dot(d, xa), v_dot(d, fwd))
        f = ((th + math.pi / 6) % (math.pi / 3)) - math.pi / 6
        return TOKIN_PLEAT if abs(f) < 0.07 else TOKIN
    k.add(surface(cap, 120, 22, hint=up), m_ident(), TOKIN, color_fn=crease, ow=0.85)
    return k


def tengu_fan_kit():
    """Right paw: a feather fan (hauchiwa) held up by its handle: nine cream feathers with brown
    tips spread in an arc above a gold boss, on a short lacquered handle. Origin = the grip."""
    k = Kit()
    k.tube([(0.0, -0.07, 0.0), (0.0, 0.06, 0.0)], FAN_HANDLE, rx=0.016, segs=12, ow=0.75)
    for y in (-0.07, 0.035):
        k.add(lathe_smooth([(0.0, -0.006), (0.019, -0.006), (0.019, 0.006), (0.0, 0.006)], 16),
              m_translate((0.0, y, 0.0)), PAL["gold"], mat=MAT["gold"], ow=0.0)
    hub = (0.0, 0.075, 0.0)
    n = 9
    for i in range(n):
        ang = math.radians(-58 + 116 * i / (n - 1))
        axis = (math.sin(ang), math.cos(ang), 0.0)
        across = (math.cos(ang), -math.sin(ang), 0.0)
        z = 0.004 * abs(i - (n - 1) / 2)  # the middle feathers lie in front
        k.merge(_feather(v_add(hub, (0.0, 0.0, -z)), axis, across, 0.34 - 0.03 * abs(i - 4) / 4, 0.078,
                         (0.0, 0.0, 1.0), lambda t: FEATHER_TIP if t > 0.8 else FEATHER, curl=-0.05), m_ident())
    k.add(superellipsoid(0.032, 0.032, 0.014, 1, 1, 20, 8), m_translate(v_add(hub, (0.0, 0.0, 0.012))), PAL["gold"],
          mat=MAT["gold"], ow=0.6)
    return k


def _wing(sx, scale, spread, root_q=0.72, color=None, edge=None):
    """One folded wing on the back, in the toy style of the bodies: a soft, thick, rounded wing
    rising up and out from the shoulder blade, its leading edge a smooth arc and its trailing edge
    scalloped into four broad feather tips, dark with a paler band of tips. Returns (kit, root)."""
    k = Kit()
    import build_boss
    th = math.pi - sx * 0.5
    root = build_boss.on_body(th, root_q, -0.04)  # on the boss's shoulder blade
    color, edge = color or WING, edge or WING_EDGE
    out = v_norm((sx, 0.0, 0.0))
    up = (0.0, 1.0, 0.0)
    back = (0.0, 0.0, -1.0)
    a = math.radians(spread)  # how far the wing's span leans from straight up toward the side
    span_dir = v_norm(v_add(v_add(v_scale(up, math.cos(a)), v_scale(out, math.sin(a))), v_scale(back, 0.3)))
    normal = v_norm(v_add(back, v_scale(out, 0.25)))
    chord_dir = v_norm(_cross(normal, span_dir))  # across the wing, toward its trailing edge
    if v_dot(chord_dir, (0.0, -1.0, 0.0)) + v_dot(chord_dir, out) * 0.3 < 0:
        chord_dir = v_scale(chord_dir, -1)
    span = 0.34 * scale
    n_tip = 4

    def chord(u):  # chord length along the span: broad near the root, rounding to the tip
        return 0.2 * scale * math.sin(math.pi * min(1.0, 0.12 + 0.88 * u) ) ** 0.5 * (1.0 - 0.35 * u)

    def scallop(u):  # trailing edge: four rounded feather tips
        return 0.032 * scale * abs(math.sin(math.pi * n_tip * u)) ** 0.6

    def wing(u, v, side):
        c = chord(u) + scallop(u) * smooth(0.3, 1.0, v)
        p = v_add(root, v_scale(span_dir, u * span))
        p = v_add(p, v_scale(chord_dir, (v - 0.15) * c))
        # thick, soft cross-section: fullest near the leading edge, thinning to the tips
        t = 0.022 * scale * math.sin(math.pi * min(1.0, 0.05 + v)) ** 0.7 * (1.0 - 0.6 * u) + 0.002
        bow = 0.03 * scale * math.sin(math.pi * u) * (1.0 - v)  # a gentle arch along the span
        return v_add(p, v_scale(normal, side * t + bow))

    def shade(q):
        d = v_sub(q, root)
        u = clamp(v_dot(d, span_dir) / span, 0.0, 1.0)
        v = v_dot(d, chord_dir) / max(chord(u), 1e-4) + 0.15
        return edge if v > 0.74 else color
    for side, hint in ((1.0, normal), (-1.0, v_scale(normal, -1))):
        k.add(surface(lambda u, v, side=side: wing(u, v, side), 48, 20, hint=hint), m_ident(), color, color_fn=shade,
              ow=0.85)
    # a soft rounded root where the wing joins the back
    k.add(superellipsoid(0.055 * scale, 0.05 * scale, 0.035, 1, 1, 14, 8),
          m_from_basis(out, up, back, v_add(root, v_scale(normal, 0.0))), color, ow=0.6)
    return k, root


GARB_WHITE = col("#f3ede2", 0.3)
GARB_SASH = col("#2e2a3a", 0.02)
GARB_SASH_HI = col("#4a4458", 0.03)
BONTEN = col("#f7f1e6", 0.34)


def _body_frame(th, q, off):
    """Point, outward normal and the two surface tangents (d/dth, d/dq) on the boss's body."""
    import build_boss
    e = 1e-3
    p = build_boss.on_body(th, q, off)
    dth = v_sub(build_boss.on_body(th + e, q, off), build_boss.on_body(th - e, q, off))
    dq = v_sub(build_boss.on_body(th, q + e, off), build_boss.on_body(th, q - e, off))
    n = v_norm(_cross(dth, dq))
    if v_dot(n, (math.sin(th), 0.0, math.cos(th))) < 0:
        n = v_scale(n, -1)
    return p, n


def _band(path, width, thick, off, n=48, closed=False):
    """A soft flat band lying on the boss's body along path(t) -> (th, q)."""
    def frame_at(t):
        th, q = path(t)
        p, nrm = _body_frame(th, q, off)
        a, b = path(max(0.0, t - 0.01)), path(min(1.0, t + 0.01))
        tan = v_sub(_body_frame(b[0], b[1], off)[0], _body_frame(a[0], a[1], off)[0])
        tan = v_norm(v_sub(tan, v_scale(nrm, v_dot(tan, nrm))))
        across = v_norm(_cross(nrm, tan))
        return {"p": v_add(p, v_scale(nrm, thick * 0.5)), "X": across, "Z": nrm, "T": tan}

    def radius_at(t):
        k = 1.0 if closed else min(1.0, math.sin(math.pi * min(1.0, t * 12.0, (1.0 - t) * 12.0) * 0.5) ** 0.4 + 0.02)
        return (width * 0.5 * k, thick * 0.5 * k)
    rings = [i / n for i in range(n + 1)]
    return loft(rings, 20, frame_at, radius_at, smooth_normals=True)


def _bonten(r):
    """A fluffy pom-pom: a ball of soft tufts."""
    def fn(u, v):
        th, ph = 2 * math.pi * u, math.pi * v
        bump = 1.0 + 0.09 * math.sin(7 * th + 2 * math.sin(5 * ph)) * math.sin(6 * ph) ** 2
        return (r * bump * math.sin(ph) * math.sin(th), r * bump * math.cos(ph), r * bump * math.sin(ph) * math.cos(th))
    return surface(fn, 40, 24, hint=None)


def _tengu_garb(k):
    """The mountain monk's (yamabushi) dress the Tengu wears in Edo prints, laid on the boss's body:
    a broad white collar round the back of the neck whose two lapels cross on the chest, left
    over right, into a dark sash, and the six big white pom-poms (bonten) of the monk's vest down
    the front in two rows."""
    k.add(_band(lambda t: (math.pi * 0.3 + math.pi * 1.4 * t, 0.62), 0.17, 0.03, 0.0, n=64), m_ident(), GARB_WHITE,
          ow=0.75)
    for side, lift in ((-1.0, 0.0), (1.0, 0.012)):  # the right lapel first, the left lies over it
        def lapel(t, side=side):
            return (side * (math.pi * 0.3 - 1.22 * t), 0.62 + 0.5 * t)
        k.add(_band(lapel, 0.17, 0.03, lift, n=40), m_ident(), GARB_WHITE, ow=0.75)

    def sash(t):
        return (2 * math.pi * t, 1.16)

    def sash_shade(q):
        return GARB_SASH_HI if abs(q[1] - _body_frame(0.0, 1.16, 0.0)[0][1]) < 0.012 else GARB_SASH
    k.add(_band(sash, 0.15, 0.03, 0.0, n=96, closed=True), m_ident(), GARB_SASH, color_fn=sash_shade, ow=0.75)
    for side in (-1.0, 1.0):
        for i, q in enumerate((0.74, 0.88, 1.02)):
            p, nrm = _body_frame(side * (0.36 + 0.05 * i), q, 0.03)
            k.add(_bonten(0.068), m_translate(v_add(p, v_scale(nrm, 0.035))), BONTEN, ow=0.6)
    return k


def _wings_kit(scale, spread, root_q=0.72, color=None, edge=None, k=None):
    k = _tengu_garb(k or Kit())
    parts = {}
    for sx, side in ((1.0, "R"), (-1.0, "L")):
        w, root = _wing(sx, scale, spread, root_q, color, edge)
        parts["Sway_Wing_" + side] = _part(w, root)
    return {"kit": k, "parts": parts}


def tengu_wings_kit():
    """Body: the red Tengu's mountain monk's dress (collar, sash, pom-poms) and small dark wings
    on its back (each wing its own node, so it flaps)."""
    return _wings_kit(1.15, 60)


def crow_wings_kit():
    """Body: the crow Tengu's mountain monk's dress, a robe that ends in layered feathers under the
    sash, a fan of tail feathers at the back, and big wings folded high behind the shoulders so
    they frame its head from the front (each wing its own node, so it flaps)."""
    k = Kit()
    import build_boss

    def plume(th, q, length, width, out=0.02, curl=0.05):
        p, nrm = _body_frame(th, q, out)
        down = v_norm(v_sub(build_boss.on_body(th, q + 0.02, out), build_boss.on_body(th, q - 0.02, out)))
        axis = v_norm(v_add(down, v_scale(nrm, 0.22)))
        across = v_norm(_cross(nrm, axis))
        return _feather(p, axis, across, length, width, nrm, lambda t: CROW_SHEEN if t > 0.72 else CROW_FEATHER,
                        curl=curl, thick=0.006)
    for layer, (q, length, n, off) in enumerate(((1.2, 0.27, 12, 0.0), (1.25, 0.22, 12, 0.5))):
        for i in range(n):
            th = 2 * math.pi * (i + off) / n
            k.merge(plume(th, q, length * (0.9 + 0.1 * math.cos(3 * th)), 0.075, out=0.012 + 0.014 * layer), m_ident())
    for i in range(5):  # tail feathers fanning out behind
        th = math.pi + math.radians(-28 + 14 * i)
        k.merge(plume(th, 1.18, 0.34 - 0.04 * abs(i - 2), 0.055, out=0.04, curl=-0.12), m_ident())
    return _wings_kit(2.25, 26, root_q=0.62, color=CROW_FEATHER, edge=CROW_SHEEN, k=k)


def crow_beak_kit():
    """Face: the crow Tengu's big gold beak, built into the face from between the eyes over the
    mouth: a strong upper beak hooking down at the tip over a shorter lower one, a deeper gold
    along the gape and a paler ridge, so it reads at street size on the dark feathers."""
    k = Kit()
    p, _ = _face_point(0.0, -0.2)
    d = (0.0, 0.0, 1.0)
    sink = 0.07
    base = v_sub(p, v_scale(d, sink))
    up, xa = (0.0, 1.0, 0.0), (1.0, 0.0, 0.0)
    L_UP, L_LO = 0.31, 0.2

    def upper_at(t):
        hook = -0.075 * smooth(0.55, 1.0, t) ** 1.6
        q = v_add(base, (0.0, 0.018 + hook, t * (L_UP + sink)))
        return {"p": q, "X": xa, "Z": up, "T": v_norm((0.0, -0.1 * smooth(0.5, 1.0, t), 1.0))}

    def upper_r(t):
        w = 0.1 * (1.0 - t) ** 0.85 + 0.006
        h = 0.062 * (1.0 - t) ** 0.8 + 0.008
        if t > 0.9:
            s_ = math.sqrt(max(0.0, 1.0 - ((t - 0.9) / 0.1) ** 2))
            w, h = w * s_, h * s_
        return (w, h)

    def ridge(q):
        return CROW_GOLD_HI if (q[1] - base[1] > 0.045 and abs(q[0]) < 0.016) else CROW_GOLD
    rings = [0.5 - 0.5 * math.cos(math.pi * (i / 30)) for i in range(31)]
    k.add(loft(rings, 32, upper_at, upper_r, smooth_normals=True), m_ident(), CROW_GOLD, color_fn=ridge, ow=0.85)

    def lower_at(t):
        return {"p": v_add(base, (0.0, -0.038 - 0.016 * t, t * (L_LO + sink))), "X": xa, "Z": up, "T": d}

    def lower_r(t):
        w = 0.078 * (1.0 - t) ** 0.8 + 0.005
        h = 0.034 * (1.0 - t) ** 0.8 + 0.005
        if t > 0.88:
            s_ = math.sqrt(max(0.0, 1.0 - ((t - 0.88) / 0.12) ** 2))
            w, h = w * s_, h * s_
        return (w, h)
    k.add(loft(rings, 28, lower_at, lower_r, smooth_normals=True), m_ident(), CROW_GOLD_DEEP, ow=0.8)
    return k


CROW_FEATHER = col("#1b1826", 0.0)
CROW_SHEEN = col("#3d6573", 0.04)
CROW_GOLD = col("#f2b63c", 0.14)
CROW_GOLD_HI = col("#ffd877", 0.2)
CROW_GOLD_DEEP = col("#c98a22", 0.08)
CLAW = col("#2a2333")


def crow_head_kit():
    """The crow Tengu's head feathers (Anchor_Hat = crown top), in place of the monk's cap: a
    crest of five feathers sweeping up and back from the brow, and a fan of nape feathers lying
    down the back of the head and flaring out at the neck, so the round head reads as a bird's."""
    k = Kit()
    xa, up = (1.0, 0.0, 0.0), (0.0, 1.0, 0.0)

    def head_pt(a, side=0.0):  # a from the crown toward the front (+) or back (-), on the mid plane
        y = -HEAD["ry"] + HEAD["ry"] * math.cos(a)
        z = HEAD["rz"] * math.sin(a)
        n = v_norm((0.0, math.cos(a) / HEAD["ry"], math.sin(a) / HEAD["rz"]))
        return (side, y, z), n

    def color_of(t):
        return CROW_SHEEN if t > 0.7 else CROW_FEATHER
    for i in range(5):  # crest
        x = (i - 2) * 0.028
        p, n = head_pt(math.radians(14 - 4 * abs(i - 2)), x)
        p = v_sub(p, v_scale(n, 0.02))
        axis = v_norm(v_add(v_add(up, v_scale((0.0, 0.0, -1.0), 0.55 + 0.1 * abs(i - 2))), v_scale(xa, 0.35 * (i - 2) / 2)))
        across = v_norm(_cross((0.0, 0.0, 1.0), axis)) if abs(axis[2]) < 0.99 else xa
        k.merge(_feather(p, axis, across, 0.3 - 0.05 * abs(i - 2), 0.065, v_norm(_cross(axis, across)), color_of,
                         curl=-0.12, thick=0.007), m_ident())
    for i in range(9):  # nape fan: from the back of the head down to the neck
        f = (i - 4) / 4
        a = -math.radians(70)
        p, n = head_pt(a, 0.0)
        th = f * 0.9
        p = (HEAD["rx"] * 0.95 * math.sin(th) * math.cos(a) * 0.0 + math.sin(th) * HEAD["rx"] * 0.7, p[1],
             -math.cos(th) * HEAD["rz"] * 0.88)
        n = v_norm((math.sin(th), 0.25, -math.cos(th)))
        axis = v_norm(v_add((0.0, -1.0, 0.0), v_scale(n, 0.45)))
        across = v_norm(_cross(n, axis))
        k.merge(_feather(v_sub(p, v_scale(n, 0.01)), axis, across, 0.24 - 0.04 * abs(f), 0.06, n, color_of, curl=0.06,
                         thick=0.006), m_ident())
    return k


def _talons(k, grip, fist):
    """Gold toes wrapped round the grip (the fan's handle runs up through it), three in front and
    one behind, each ending in a dark claw: the crow Tengu's talons over its paw."""
    gx, gy, gz = grip
    R = 0.064 if not fist else 0.058
    for dy, a0, a1, rad in ((0.03, -20, 200, 0.017), (0.0, -30, 215, 0.018), (-0.03, -20, 200, 0.017),
                            (0.005, 160, 300, 0.015)):
        pts = []
        n = 12
        for j in range(n + 1):
            a = math.radians(a0 + (a1 - a0) * j / n)
            rr = R * (1.0 - 0.18 * (j / n) ** 2)
            pts.append((gx + rr * math.cos(a), gy + dy - 0.012 * (j / n), gz + rr * math.sin(a)))
        cut = n - 3
        k.tube(pts[:cut + 1], CROW_GOLD, rx=rad, segs=10, ow=0.7)
        k.tube(pts[cut:], CLAW, rx=rad * 0.85, segs=8, ow=0.6, radius_fn=lambda t: 1.0 - 0.8 * t)


def _crow_cuff(fist):
    """Arm (arm_r / arm_l, the sleeve's frame in glb units): layered feather points round the
    sleeve's open end, and the talons at the paw."""
    import build_boss
    k = Kit()
    sc = build_boss.bs.RIG_SCALE
    x_end = (build_boss.SLEEVE_LEN - 0.04) * sc
    r = 0.25 * sc
    for layer in range(2):
        for i in range(12):
            a = 2 * math.pi * (i + 0.5 * layer) / 12
            radial = (0.0, math.sin(a), math.cos(a))
            base = (x_end - 0.03 * layer, -0.035 * sc + radial[1] * r * (1.0 - 0.1 * layer), radial[2] * r * (1.0 - 0.1 * layer))
            axis = v_norm(v_add((1.0, 0.0, 0.0), v_scale(radial, 0.5)))
            across = v_norm(_cross(radial, axis))
            k.merge(_feather(base, axis, across, 0.085, 0.034, radial,
                             lambda t: CROW_SHEEN if t > 0.6 else CROW_FEATHER, curl=0.1, thick=0.005), m_ident())
    hand = tuple(c * sc for c in build_boss.HAND)
    _talons(k, hand, fist)
    return k


def crow_cuff_r_kit():
    """Right arm: feathered cuff and talons gripping the fan."""
    return _crow_cuff(False)


def crow_cuff_l_kit():
    """Left arm: feathered cuff and talons curled into a fist."""
    return _crow_cuff(True)


def crow_eyes_build(root):
    """The crow Tengu's eyes (face, "eyes": true): big round gold eyes with dark rims and round
    pupils, the top cut on a slight glare, built in the base eyes' frame so SpiritRig moves and
    blinks them; and gold happy eyes (HappyEye_R / HappyEye_L) that stay readable on the dark
    feathers, where ink ones would vanish."""
    import build_spirit as bs
    head = bs.HeadSurface()
    ink = tuple(bs.hex_rgb("#1a1428")) + (1.0,)
    gold = tuple(bs.hex_rgb("#f5bf3a")) + (1.0,)
    white = (1.0, 1.0, 1.0, 1.0)
    anchor = -0.32 * bs.EYE["ry"]
    for name, side in (("R", 1.0), ("L", -1.0)):
        def cut(rx, ry, top, slope, cy=0.0):
            def boundary(phi):
                u, v = math.cos(phi) * rx, cy + math.sin(phi) * ry
                return (u, min(v, top + slope * u * side))
            return boundary
        rim = bs.dome_template(cut(0.112, 0.124, 0.085, 0.25), center=(0.0, -0.02), rings=10, segs=72,
                               height=bs.EYE["h"], rim_lift=bs.EYE["lift"], skirt=0.014, prof=6)
        iris = bs.seat(bs.dome_template(cut(0.094, 0.106, 0.07, 0.25), center=(0.0, -0.02), rings=8, segs=72,
                                        height=0.001, rim_lift=0.0009, skirt=0.003, prof=6), bs.EYE_TOP)
        pupil = bs.seat(bs.dome_template(bs.ellipse(0.042, 0.052, 0.006 * side, -0.018), center=(0.006 * side, -0.018),
                                         rings=5, segs=40, height=0.0008, rim_lift=0.0009, skirt=0.003, prof=6),
                        bs.EYE_TOP + 0.0016)
        catch_c = (-0.034, 0.022)
        catch = bs.seat(bs.dome_template(bs.ellipse(0.019, 0.021, *catch_c), center=catch_c, rings=5, segs=28,
                                         height=0.0008, rim_lift=0.0009, skirt=0.003, prof=6), bs.EYE_TOP + 0.0032)
        f = {"yaw": side * bs.FACE["eyeYaw"], "pitch": bs.FACE["eyePitch"], "anchorV": anchor}
        eye, frame = bs.face_feature("Eye_" + name, root, head, rim, f, ink)
        bs.face_feature("Eye_%s_Iris" % name, eye, head, iris, f, gold, rel=frame)
        bs.face_feature("Eye_%s_Pupil" % name, eye, head, pupil, f, ink, rel=frame)
        bs.face_feature("Eye_%s_Highlight" % name, eye, head, catch, f, white, rel=frame)
        happy = bs.ribbon_template(lambda t: ((t - 0.5) * 2 * 0.09, 0.055 * (1 - ((t - 0.5) * 2) ** 2) - 0.026),
                                   samples=48, across=8, width=0.042, taper=0.55, skirt=0.012)
        hf = {"yaw": side * bs.FACE["eyeYaw"], "pitch": bs.FACE["eyePitch"] + 0.02, "rot": -side * 0.1}
        bs.face_feature("HappyEye_" + name, root, head, happy, hf, gold)


# ---------------------------------------------------------------------------
# Monkey King (boss): Son Goku of Journey to the West, the stone monkey who made himself the Great
# Sage Equal to Heaven, as a golden armoured legend on the boss body (gold is his body colour,
# StreetModels.BOSS_COLORS): a peach heart-shaped monkey face with round ears, a gold circlet with
# two long pheasant plumes, red-and-gold armour over a tiger-skin kilt with a curling tail, and his
# red staff with gold ends. An original design drawn from the novel.
# ---------------------------------------------------------------------------

MK_PEACH = col("#f2c6a0", 0.08)
MK_PEACH_DEEP = col("#f4a874", 0.2)
MK_FUR = col("#a8693d", 0.02)
MK_FUR_LIGHT = col("#e6aa62", 0.04)
MK_CHEEK = col("#f2c585", 0.08)
MK_CROWN = col("#a8693d", 0.02)
MK_GOLD = col("#f0be48", 0.12)
MK_RED = col("#b8302c", 0.03)
MK_RED_HI = col("#d4473a", 0.05)
MK_TIGER = col("#ec962f", 0.06)
MK_STRIPE = col("#3a2418", 0.0)
MK_PLUME = col("#8a4a26", 0.04)
MK_PLUME_LIGHT = col("#f0dcb0", 0.1)


def mk_face_build(root):
    """Face: the monkey's bare face, a big peach heart filling most of the front of the head, from
    above the brows round both eyes and down past the mouth to a soft point at the chin, its edge
    in soft scallops where the fur begins, lying on the head under the legends' ink face
    (build_boss lifts the ink a hair off the head for it)."""
    import build_spirit as bs
    head = bs.HeadSurface()
    peach = tuple(bs.hex_rgb("#f8b47c")) + (0.3,)

    def inside(u, v):
        for cx in (-0.24, 0.24):
            if (u - cx) ** 2 + ((v - 0.02) / 1.05) ** 2 <= 0.3 ** 2:
                return True
        return -0.42 <= v <= 0.02 and abs(u) <= 0.54 * ((v + 0.42) / 0.44) ** 0.6
    base = boundary_from_inside(inside, (0.0, -0.12), 0.7, 240)

    def bnd(phi):  # the bare face's edge in soft scallops, where the fur begins
        u, v = base(phi)
        du, dv = u, v + 0.12
        k = 1.0 + 0.045 * abs(math.sin(9 * phi)) ** 0.6
        return (du * k, -0.12 + dv * k)
    tpl = bs.seat(bs.dome_template(bnd, center=(0.0, -0.12), rings=14, segs=200, height=0.0012, rim_lift=0.0008,
                                   skirt=0.01, prof=6), 0.003)
    bs.face_feature("Face_Patch", root, head, tpl, {"yaw": 0.0, "pitch": 0.0}, peach)



def _head_point(theta, phi, out=0.0):
    """Point on the head (crown-origin glb frame, Anchor_Hat), theta from the crown, phi round
    from the front; pushed `out` along the normal. Returns (point, normal)."""
    rx, ry, rz = HEAD["rx"], HEAD["ry"], HEAD["rz"]
    d = (math.sin(theta) * math.sin(phi), math.cos(theta), math.sin(theta) * math.cos(phi))
    p = (rx * d[0], -ry + ry * d[1], rz * d[2])
    n = v_norm((d[0] / rx, d[1] / ry, d[2] / rz))
    return v_add(p, v_scale(n, out)), n


def mk_crown_kit():
    """Hat: the gold circlet (the binding band of the story) round his brow, a gold jewel at its
    front, round monkey ears with peach insides on either side of his head, and two long pheasant
    plumes sweeping up and back from the circlet, banded brown and cream (each its own node, so
    they bob)."""
    k = Kit()
    ring = [_head_point(math.radians(68 + 4 * math.cos(2 * math.pi * i / 72)), 2 * math.pi * i / 72, 0.008)[0]
            for i in range(72)]
    k.tube(ring, MK_GOLD, rx=0.016, ry=0.026, segs=10, closed=True, mat=MAT["gold"], ow=0.7)
    p, n = _head_point(math.radians(72), 0.0, 0.024)
    k.add(superellipsoid(0.04, 0.045, 0.02, 1, 1, 18, 10), m_from_basis((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), n, p),
          MK_GOLD, mat=MAT["gold"], ow=0.7)
    k.add(superellipsoid(0.018, 0.02, 0.016, 1, 1, 14, 8), m_from_basis((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), n,
                                                                         v_add(p, v_scale(n, 0.018))), MK_RED_HI, ow=0.5)
    for side in (1.0, -1.0):  # ears
        p, n = _head_point(math.radians(92), side * math.radians(88), -0.03)
        out = v_norm(v_add((side, 0.0, 0.0), (0.0, 0.05, 0.55)))  # big round ears standing out, facing forward
        up = (0.0, 1.0, 0.0)
        x = v_norm(_cross(up, out))
        c = v_add(p, (side * 0.09, 0.0, -0.02))
        k.tube([p, c], MK_FUR, rx=0.05, segs=12, ow=0.0)
        k.add(superellipsoid(0.13, 0.15, 0.04, 1, 1, 28, 14), m_from_basis(x, up, out, c), MK_FUR, ow=0.85)
        k.add(superellipsoid(0.095, 0.11, 0.016, 1, 1, 24, 12), m_from_basis(x, up, out, v_add(c, v_scale(out, 0.03))),
              MK_PEACH_DEEP, ow=0.0)
    # a small crest of soft fur tufts on top, between the plumes, so the round head reads as a
    # furry monkey's, not a smooth helmet
    for i, (ph, lean, ln) in enumerate(((-0.45, -0.5, 0.17), (0.0, 0.0, 0.24), (0.45, 0.5, 0.17))):
        p, n = _head_point(math.radians(30), ph, -0.04)
        d = v_norm(v_add(n, (lean * 0.45, 0.25, -0.45)))
        pts = [p, v_add(p, v_scale(d, ln * 0.55)), v_add(p, v_add(v_scale(d, ln), (lean * 0.06, -0.03, -0.06)))]
        k.tube(pts, MK_CROWN, rx=0.075, ry=0.055, segs=16, radius_fn=lambda t: max(0.04, 1.0 - t) ** 0.75, ow=0.8)
    parts = {}
    for side, name in ((1.0, "R"), (-1.0, "L")):
        root, n = _head_point(math.radians(64), side * 0.5, 0.02)
        pts = _catmull([root, v_add(root, (side * 0.1, 0.3, -0.1)), v_add(root, (side * 0.3, 0.56, -0.34)),
                        v_add(root, (side * 0.56, 0.62, -0.66)), v_add(root, (side * 0.76, 0.42, -0.94))], 10)

        def band(q, root=root):
            return MK_PLUME_LIGHT if math.sin(v_len(v_sub(q, root)) * 26.0) > 0.7 else MK_PLUME
        pk = Kit()
        pk.tube(pts, MK_PLUME, rx=0.05, ry=0.026, segs=12, radius_fn=lambda t: (1.0 - 0.85 * t) * min(1.0, 0.5 + t * 6),
                color_fn=band, ow=0.75)
        parts["Sway_Plume_" + name] = _part(pk, root)
    return {"kit": k, "parts": parts}


def mk_armor_kit():
    """Body: red-lacquered armour over his chest with a gold rim, a gold collar and two round gold
    mirror plates, a gold belt, a tiger-skin kilt (the tiger he skinned on his journey) below it,
    and a long tail curling up behind (its own node, so it sways)."""
    k = Kit()

    def plate(u, v, off=0.035):
        th = (u - 0.5) * 1.7
        q = 0.66 + 0.44 * v
        return _body_frame(th, q, off)[0]
    k.add(surface(plate, 40, 24, hint=(0.0, 0.0, 1.0), thick=0.014), m_ident(), MK_RED,
          color_fn=lambda q: MK_RED_HI if q[1] > _body_frame(0.0, 0.8, 0.0)[0][1] else MK_RED, ow=0.85)
    for path in ((lambda t: ((t - 0.5) * 1.7, 0.66)), (lambda t: ((t - 0.5) * 1.7, 1.1)),
                 (lambda t: (-0.85, 0.66 + 0.44 * t)), (lambda t: (0.85, 0.66 + 0.44 * t))):
        k.add(_band(path, 0.045, 0.03, 0.04, n=40), m_ident(), MK_GOLD, mat=MAT["gold"], ow=0.6)
    for side in (-1.0, 1.0):
        p, n = _body_frame(side * 0.34, 0.84, 0.055)
        x = v_norm(_cross((0.0, 1.0, 0.0), n))
        k.add(lathe_smooth([(0.0, 0.012), (0.07, 0.008), (0.085, 0.0), (0.085, -0.006), (0.0, -0.006)], 28),
              m_from_basis(x, n, v_norm(_cross(x, n)), p), MK_GOLD, mat=MAT["gold"], ow=0.7)
    k.add(_band(lambda t: (2 * math.pi * t, 0.62), 0.09, 0.035, 0.0, n=72, closed=True), m_ident(), MK_GOLD,
          mat=MAT["gold"], ow=0.7)
    k.add(_band(lambda t: (2 * math.pi * t, 1.15), 0.1, 0.035, 0.01, n=96, closed=True), m_ident(), MK_GOLD,
          mat=MAT["gold"], ow=0.7)

    def kilt(u, v):
        th = 2 * math.pi * u
        q = 1.2 + 0.26 * v
        p, n = _body_frame(th, q, 0.03 + 0.05 * v)
        hem = 0.035 * v * (0.5 + 0.5 * math.cos(th * 7))  # a ragged, pointed hem
        return v_add(p, (0.0, -hem, 0.0))

    def stripes(q):
        th = math.atan2(q[0], q[2])
        return MK_STRIPE if math.sin(th * 9.0 + q[1] * 14.0) > 0.62 else MK_TIGER
    k.add(surface(kilt, 120, 12, hint=None, thick=0.012), m_ident(), MK_TIGER, color_fn=stripes, ow=0.8)
    # tail: out from the small of the back, down and out, then up into a curl
    root, n = _body_frame(math.pi, 1.22, 0.02)
    c = [root, v_add(root, (0.1, -0.08, -0.2)), v_add(root, (0.34, -0.02, -0.34)), v_add(root, (0.52, 0.3, -0.36)),
         v_add(root, (0.54, 0.7, -0.3)), v_add(root, (0.42, 0.9, -0.26)), v_add(root, (0.3, 0.82, -0.24)),
         v_add(root, (0.33, 0.7, -0.24))]
    tk = Kit()
    tk.tube(_catmull(c, 8), MK_FUR, rx=0.05, segs=12, radius_fn=lambda t: 1.0 - 0.5 * t, ow=0.85)
    return {"kit": k, "parts": {"Sway_Tail": _part(tk, root)}}


def mk_staff_kit():
    """Right paw: his red staff with gold ends (the Ruyi Jingu Bang, which grows and shrinks at his
    word), held near its middle: lacquer red, with long gold caps ringed with bands at each end.
    Origin = the grip."""
    k = Kit()
    lo, hi = -0.8, 0.95
    k.tube([(0.0, lo + 0.12, 0.0), (0.0, hi - 0.12, 0.0)], MK_RED, rx=0.03, segs=16, ow=0.8)
    for a, b in ((lo, lo + 0.16), (hi - 0.16, hi)):
        k.tube([(0.0, a, 0.0), (0.0, b, 0.0)], MK_GOLD, rx=0.036, segs=16, mat=MAT["gold"], ow=0.8)
        for y in (a + 0.02, b - 0.02, (a + b) * 0.5):
            k.add(lathe_smooth([(0.0, -0.008), (0.042, -0.008), (0.042, 0.008), (0.0, 0.008)], 18),
                  m_translate((0.0, y, 0.0)), MK_GOLD, mat=MAT["gold"], ow=0.0)
    return k

PROPS = {
    "kabuto": kabuto_kit,
    "katana": katana_kit,
    "jingasa": jingasa_kit,
    "yumihari": yumihari_kit,
    "maiko_hair": maiko_hair_kit,
    "maiogi": maiogi_kit,
    "medicine_gourd": medicine_gourd_kit,
    "ninja_hood": ninja_hood_kit,
    "thread_spool": thread_spool_kit,
    "rice_bowl": rice_bowl_kit,
    "chopsticks": chopsticks_kit,
    "pinwheel": pinwheel_kit,
    "elder_beard": elder_beard_kit,
    "walking_stick": walking_stick_kit,
    "peddler_basket": peddler_basket_kit,
    "rikyu_cap": rikyu_cap_kit,
    "teapot": teapot_kit,
    "sugegasa": sugegasa_kit,
    "pilgrim_staff": pilgrim_staff_kit,
    "cat_scarf": cat_scarf_kit,
    "tengu_nose": tengu_nose_kit,
    "tokin": tokin_kit,
    "tengu_fan": tengu_fan_kit,
    "tengu_wings": tengu_wings_kit,
    "crow_wings": crow_wings_kit,
    "crow_beak": crow_beak_kit,
    "crow_head": crow_head_kit,
    "crow_cuff_r": crow_cuff_r_kit,
    "crow_cuff_l": crow_cuff_l_kit,
    "mk_crown": mk_crown_kit,
    "mk_armor": mk_armor_kit,
    "mk_staff": mk_staff_kit,
    "spider_hair": spider_hair_kit,
    "spider_sash": spider_sash_kit,
    "spider_night": spider_night_kit,
}


def out_dir():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for a in argv:
        if a.startswith("--out-dir="):
            return os.path.abspath(a[len("--out-dir="):])
    return os.path.dirname(out_path("assets/models/x.glb"))


# props built straight into Blender objects under the prop root (face shells that copy the base
# spirit's own feature nodes)
NODE_PROPS = {
    "sly_eyes": sly_eyes_build,
    "crow_eyes": crow_eyes_build,
    "mk_face": mk_face_build,
}


def only():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    return [a[len("--only="):] for a in argv if a.startswith("--only=")]


def main():
    wanted = only()
    for name, build_into in NODE_PROPS.items():
        if wanted and name not in wanted:
            continue
        reset_scene()
        root = empty("Prop_%s" % name.capitalize())
        build_into(root)
        export_glb(os.path.join(out_dir(), "prop_%s.glb" % name))
        print("[edo] prop_%s.glb" % name)
    for name, build in PROPS.items():
        if wanted and name not in wanted:
            continue
        reset_scene()
        built = build()
        parts = {}
        if isinstance(built, dict):  # {"kit", "light", "parts": {node name: (kit, pivot)}}
            kit, light, parts = built["kit"], built.get("light"), built.get("parts", {})
        else:
            kit, light = built if isinstance(built, tuple) else (built, None)
        root = kit_object("Prop_%s" % name.capitalize(), kit)
        if light is not None:
            empty("Anchor_Light", light, root)  # GuestProps hangs the prop's light here
        # moving parts: each its own node at its pivot, so GuestProps can animate it (a spinning
        # pinwheel); the part's geometry is built around the pivot
        for part_name, (part_kit, pivot) in parts.items():
            node = empty(part_name, pivot, root)
            kit_object(part_name + "_Mesh", part_kit, parent=node)
        path = os.path.join(out_dir(), "prop_%s.glb" % name)
        export_glb(path)
        print("[edo] prop_%s.glb" % name)


if __name__ == "__main__":
    main()

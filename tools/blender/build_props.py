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
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import (  # noqa: E402
    MAT,
    Geom,
    Kit,
    clamp,
    col,
    empty,
    export_glb,
    kit_object,
    lathe_smooth,
    m_ident,
    m_translate,
    out_path,
    reset_scene,
    surface,
    superellipsoid,
    v_norm,
    wrap_emblem,
)
from edo_stall_kit import PAL, tassel  # noqa: E402

# Head of the baked spirit (build_spirit.py A, B, C x RIG_SCALE), relative to the crown top.
HEAD = {"rx": 0.69 * 0.66, "ry": 0.68 * 0.66, "rz": 0.655 * 0.66}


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
    tassel(k, (R * 0.98, y_b - 0.02, 0.0), 0.15, VERMILION, gold)
    return k, (0.0, y_mid, 0.0)


PROPS = {
    "kabuto": kabuto_kit,
    "katana": katana_kit,
    "jingasa": jingasa_kit,
    "yumihari": yumihari_kit,
}


def out_dir():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for a in argv:
        if a.startswith("--out-dir="):
            return os.path.abspath(a[len("--out-dir="):])
    return os.path.dirname(out_path("assets/models/x.glb"))


def main():
    for name, build in PROPS.items():
        reset_scene()
        built = build()
        kit, light = built if isinstance(built, tuple) else (built, None)
        root = kit_object("Prop_%s" % name.capitalize(), kit)
        if light is not None:
            empty("Anchor_Light", light, root)  # GuestProps hangs the prop's light here
        path = os.path.join(out_dir(), "prop_%s.glb" % name)
        export_glb(path)
        print("[edo] prop_%s.glb" % name)


if __name__ == "__main__":
    main()

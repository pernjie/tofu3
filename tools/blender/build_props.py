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
)
from edo_stall_kit import PAL  # noqa: E402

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
    "R": 0.475,  # bowl radius at its rim (head is 0.425 wide there)
    "zmul": 0.94,  # bowl depth vs width (the head is slightly shallower front to back)
    "yRim": -0.29,  # rim height below the crown (well above the eyes)
    "H": 0.31,  # bowl height above the rim
    "lames": 3,
}


def kabuto_kit():
    k = Kit()
    R, zm, y_rim, H = KABUTO["R"], KABUTO["zmul"], KABUTO["yRim"], KABUTO["H"]
    lacquer, lacquer_deep = PAL["crimson"], PAL["crimsonDeep"]
    gold, cord, visor = PAL["gold"], PAL["indigoCloth"], PAL["plum"]

    # bowl (hachi): a squat dome sitting over the crown
    prof = []
    for i in range(15):
        t = i / 14
        prof.append((R * math.sqrt(max(0.0, 1 - t * t)) if i < 14 else 0.0, y_rim + H * math.sin(t * math.pi / 2)))
    k.add(scaled(lathe_smooth(prof, 40), 1.0, 1.0, zm), m_ident(), lacquer)
    # gold rivet cap (tehen) and rim band (koshimaki)
    k.lathe([(0.0, 0.0), (0.075, 0.0), (0.07, 0.025), (0.04, 0.045), (0.0, 0.05)],
            (0.0, y_rim + H - 0.012, 0.0), gold, segs=20, mat=MAT["gold"])
    k.tube(ring(R + 0.006, y_rim + 0.022, zm), gold, rx=0.026, ry=0.026, segs=8, closed=True, mat=MAT["gold"], ow=0.6)

    # visor (mabizashi): a dark lacquer peak over the brow, lifted slightly at the front
    a_v = math.radians(68)

    def visor_fn(u, v):
        a = -a_v + 2 * a_v * u
        r = R + 0.005 + 0.105 * v
        return (math.sin(a) * r, y_rim - 0.004 + 0.035 * v, math.cos(a) * r * zm)

    k.add(surface(visor_fn, 24, 3, hint=(0.0, 1.0, 0.0), thick=0.022), m_ident(), visor)

    # neck guard (shikoro): three flared lacquer lames round the back and sides (front kept open)
    a0, a1 = math.radians(62), math.radians(298)
    for i in range(KABUTO["lames"]):
        r_top = R + 0.015 + 0.055 * i
        y_top = y_rim + 0.012 - 0.088 * i

        def lame_fn(u, v, r_top=r_top, y_top=y_top):
            a = a0 + (a1 - a0) * u
            r = r_top + 0.07 * v
            return (math.sin(a) * r, y_top - 0.1 * v, math.cos(a) * r * zm)

        k.add(surface(lame_fn, 40, 3, hint=(0.0, 0.0, -1.0), thick=0.022), m_ident(), lacquer if i % 2 == 0 else lacquer_deep)
        # indigo lacing cord along each lame's lower edge
        k.tube(ring(r_top + 0.07, y_top - 0.1, zm, 40, a0, a1), cord, rx=0.016, ry=0.016, segs=6, ow=0.5)

    # turned-back side flaps (fukigaeshi) with a gold boss, the helmet's "wings" in silhouette
    for s in (-1, 1):
        a = s * a0

        def flap_fn(u, v, a=a, s=s):
            y = y_rim + 0.01 - 0.2 * u
            r = R + 0.03 + 0.12 * v
            aa = a + s * (0.18 + 0.35 * v)  # sweep outward and back
            return (math.sin(aa) * r, y, math.cos(aa) * r * zm)

        k.add(surface(flap_fn, 3, 4, hint=(math.sin(a), 0.0, math.cos(a)), thick=0.024), m_ident(), lacquer)
        aa = a + s * 0.36
        rr = R + 0.095
        k.sphere((math.sin(aa) * (rr + 0.02), y_rim - 0.09, math.cos(aa) * (rr + 0.02) * zm), 0.032, gold,
                 mat=MAT["gold"])

    # crest (maedate): gold kuwagata horns rising in a V from a gold mount, with a crimson sun disc
    z_front = R * zm
    root_y = y_rim + 0.07
    for s in (-1, 1):
        pts = []
        for i in range(13):
            t = i / 12
            x = s * (0.05 + 0.25 * math.sin(t * math.pi * 0.5) ** 1.4)
            y = root_y + 0.5 * t
            z = z_front + 0.04 + 0.03 * math.sin(t * math.pi)
            pts.append((x, y, z))
        k.tube(pts, gold, rx=0.036, ry=0.024, segs=10, radius_fn=lambda t: 1.0 - 0.5 * t, mat=MAT["gold"])
        k.sphere(pts[-1], 0.03, gold, mat=MAT["gold"])
    k.box((0.0, root_y, z_front + 0.02), (0.085, 0.045, 0.025), gold, r=0.015, mat=MAT["gold"])
    disc = scaled(superellipsoid(0.075, 0.075, 0.075, 1, 1, 20, 10), 1.0, 1.0, 0.32)
    k.add(disc, m_translate((0.0, root_y + 0.075, z_front + 0.05)), gold, mat=MAT["gold"])
    sun = scaled(superellipsoid(0.048, 0.048, 0.048, 1, 1, 18, 8), 1.0, 1.0, 0.35)
    k.add(sun, m_translate((0.0, root_y + 0.075, z_front + 0.068)), PAL["crimson"], ow=0.0)
    return k


# --------------------------------------------------------------------------
# Samurai katana (hand): sheathed, chunky, plum lacquer scabbard with gold fittings
# --------------------------------------------------------------------------

def katana_kit():
    k = Kit()
    gold, brass, wrap = PAL["gold"], PAL["brass"], PAL["indigoCloth"]
    saya, cord = PAL["plum"], PAL["crimson"]

    # handle (tsuka): indigo cord wrap through the fist, gold pommel cap
    k.tube([(0.0, -0.13, 0.0), (0.0, 0.0, 0.0), (0.0, 0.1, 0.0)], wrap, rx=0.036, ry=0.03, segs=10)
    k.lathe([(0.0, 0.0), (0.04, 0.0), (0.042, 0.03), (0.0, 0.035)], (0.0, -0.16, 0.0), gold, segs=14,
            mat=MAT["gold"])
    for y in (-0.08, -0.03, 0.03, 0.07):  # chunky wrap diamonds read as bumps at game zoom
        k.box((0.0, y, 0.031), (0.022, 0.016, 0.006), brass, r=0.005, rz=math.pi / 4, ow=0.0)
    # guard (tsuba) and collar (habaki)
    k.lathe([(0.0, 0.0), (0.088, 0.0), (0.094, 0.012), (0.088, 0.026), (0.0, 0.026)], (0.0, 0.1, 0.0), brass,
            segs=24, mat=MAT["gold"])
    k.box((0.0, 0.145, 0.0), (0.04, 0.02, 0.032), gold, r=0.01, mat=MAT["gold"])

    # scabbard (saya): a gentle backward curve, slightly flattened like the real thing
    pts = []
    for i in range(11):
        t = i / 10
        pts.append((0.0, 0.16 + 0.6 * t, -0.05 * t * t))
    k.tube(pts, saya, rx=0.044, ry=0.03, segs=12, radius_fn=lambda t: 1.0 - 0.12 * t)
    k.tube([(0.0, 0.16, 0.0), (0.0, 0.19, -0.0005)], gold, rx=0.048, ry=0.034, segs=12, mat=MAT["gold"], ow=0.6)
    tip = pts[-1]
    k.sphere((tip[0], tip[1] + 0.005, tip[2]), 0.04, gold, sy=1.3, mat=MAT["gold"])
    # crimson cord (sageo) knotted below the mouth of the scabbard: the samurai's accent colour
    for y in (0.235, 0.27):
        k.tube(ring(0.05, y, 0.72, 16), cord, rx=0.014, ry=0.014, segs=6, closed=True, ow=0.5)
    k.tube([(0.0, 0.25, 0.04), (0.03, 0.2, 0.06), (0.05, 0.13, 0.05)], cord, rx=0.016, ry=0.016, segs=6, ow=0.5)
    return k


PROPS = {
    "kabuto": kabuto_kit,
    "katana": katana_kit,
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
        kit_object("Prop_%s" % name.capitalize(), build())
        path = os.path.join(out_dir(), "prop_%s.glb" % name)
        export_glb(path)
        print("[edo] prop_%s.glb" % name)


if __name__ == "__main__":
    main()

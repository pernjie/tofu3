"""Shared roof tiers by need type (stall variant guidelines, 2026-12-31).

The roof is its own model, chosen in the game by the stall's need, whatever body the stall
borrows (StreetModels.stall_roof_scene, StreetStall.set_need): Hotpot is a Food stall on the
service body, so it wears the Food roof. tools/blender/build_stall_roofs.py builds
assets/models/roof_{food,joy,any}.glb from this module; the stall bodies carry no roof.

Every roof reads its tier the same way: T1 one roof, T2 a second layer on a louvred upper storey
plus gold ridge trim, T3 a third layer of the same width stacked on top (a pagoda that only grows,
never skinnier), with a jewel finial and gold curls. Each upper storey is nearly as wide as the
roof it carries and stands down into the roof below, so the layers read as stacked, never
floating. T2 and T3 are additive nodes. The roof carries nothing else: no vents, signs or flags
(Pern Jie, 2026-12-31).

  food   bright vermilion tiles on a gable roof, the side gables closed with cedar
  joy    teal tiles on a hip roof (its shape tells it from Food too)
  any    "wild": pale pearl white tiles on a gable roof (Paper Offerings)

Food and Joy have about the same lightness in the game's evening light, so neither looks heavier
(Pern Jie, 2026-12-31); wild is lighter. Gold is for tiers only. The evening light shifts colours
toward blue-violet, so these are authored warmer than they read in the game. A new need is a
palette and a line in ROOFS, with a colour clearly different from those in use.

Every stall is the same width (STALL_ROOF_HW), depth (ROOF_ZF..ROOF_ZB) and height at the front
eave (STALL_EAVE_Y), so any roof fits any body and no stall gets its outline from its size.

    tiers = roof_tiers("food")
    tiers["T1"], tiers["T2"], tiers["T3"]   Kits
    tiers["ridge_y"], tiers["top_y"]        heights
"""

from edo_geo import MAT, Kit, col
from edo_stall_kit import PAL, gable_roof, gold_curl, hip_roof, jewel_finial

# every stall: one roof width (a gap between neighbours on a 4.3 slot leaves room for the side
# lanterns), one depth, one front-eave height (the Smelly Tofu's), one counter width
STALL_ROOF_HW = 1.9
ROOF_ZF = 1.32
ROOF_ZB = -1.5
STALL_EAVE_Y = 2.66
STALL_COUNTER_HW = 1.6
# the eave hooks for enhancement lanterns
STALL_HOOK_X = 1.7
# under the front eave of every roof, the hip roof's swept corners included
HOOK_Y = 2.56
# the upper layers' width as a share of the main roof
UPPER = 0.7
# the closed side gables of the gable roofs: inset from the roof's ends, above the posts
GABLE = {"gableX": 1.5, "gableY": 2.68, "gableZ": (-0.98, 0.78)}
# T3: "layer" stacks a third layer as wide as the second; "crown" is the earlier small pyramidal
# crown (kept so the change is easy to undo)
T3_STYLE = "layer"

FOOD = {
    "tile": col("#ff6234"), "ridge": col("#7a2a20"), "soffit": col("#3a2220"),
    "fascia": col("#3d2520"), "barge": col("#3d2520"), "gable": PAL["cedar"],
}
JOY = {
    "tile": col("#4aa761"), "ridge": col("#2a5a50"), "soffit": col("#203634"),
    "fascia": col("#25403a"), "barge": col("#25403a"),
}
# wild (any need): a pale pearl white. Authored warm and yellowish because the evening light
# tints everything blue-violet; in the game it reads as an off-white
WILD = {
    "tile": col("#fcfa90"), "ridge": col("#6a6458"), "soffit": col("#3a3630"),
    "fascia": col("#4a4438"), "barge": col("#4a4438"), "gable": PAL["cedar"],
}


def _storey(k, hw, hd, base, top, cz, louvres=2, louvre_y=None):
    """An upper storey: dark cedar walls with corner posts and louvred slats, from `base` (down
    inside the roof below) to `top` (just under the roof it carries)."""
    k.box((0.0, (base + top) / 2, cz), (hw, (top - base) / 2, hd), PAL["cedarDark"], r=0.03)
    for s in (-1, 1):
        k.box((s * (hw - 0.04), (base + top) / 2, cz), (0.05, (top - base) / 2 + 0.01, hd + 0.02), PAL["cedar"],
              r=0.02, ow=0.6)
        if louvres:
            y0 = louvre_y if louvre_y is not None else top - 0.1 - (louvres - 1) * 0.11
            for i in range(louvres):
                k.box((0.0, y0 + i * 0.11, cz + s * (hd + 0.012)), (hw - 0.1, 0.022, 0.024), PAL["hinoki"],
                      r=0.01, rx=s * 0.55, ow=0.6)


def _crown(t3, cz, ax3, az3, y_below, y3e, c):
    """The earlier T3 (T3_STYLE "crown"): a pyramidal crown on its own small storey."""
    _storey(t3, ax3 - 0.14, az3 - 0.12, y_below - 0.2, y3e, cz, louvres=0)
    hip_roof(t3, cx=0, cz=cz, ax=ax3, az=az3, rl=0, yE=y3e, yR=y3e + 0.22, sagExp=1.3, upturn=0.08, flare=0.1,
             pitch=0.2, discR=0.045, rollR=0.042, tile=c["tile"], ridge=c["ridge"], soffit=c["soffit"],
             fascia=c["fascia"], stripe=None, tipCol=PAL["gold"], discCol=PAL["gold"], discMat=MAT["gold"])
    jewel_finial(t3, (0.0, y3e + 0.24, cz), 0.8)
    return y3e + 0.5


def _gable_layer(k, hw2, cz, base, c):
    """An upper gable layer: a louvred storey from `base`, carrying a short gable roof as wide
    as hw2. Returns its eave and ridge heights."""
    top = base + 0.48
    _storey(k, hw2 - 0.24, 0.3, base, top, cz)
    y_e = top + 0.02
    y_r = y_e + 0.3
    gable_roof(k, hw=hw2, zF=cz + 0.44, zB=cz - 0.44, zR=cz, yEF=y_e, yEB=y_e, yR=y_r, sag=0.25, endLift=0.04,
               pitch=0.22, discR=0.055, thick=0.06, tile=c["tile"], ridge=c["ridge"], soffit=c["soffit"],
               fascia=c["fascia"], barge=c["barge"], noEndBlocks=True)
    for s in (-1, 1):
        k.box((s * (hw2 - 0.05), y_r + 0.1, cz), (0.07, 0.1, 0.12), PAL["goldDeep"], r=0.04, mat=MAT["gold"])
    return y_e, y_r


def _hip_layer(k, hw2, cz, base, c, deep=0.26):
    """An upper hip layer: a louvred storey from `base` (the hip slopes on all four sides, so it
    stands deeper into the roof below than on a gable), carrying a hip roof as wide as hw2."""
    top = base + deep + 0.32
    _storey(k, hw2 - 0.24, 0.32, base, top, cz, louvre_y=base + deep + 0.12)
    y_e = top + 0.02
    y_r = y_e + 0.3
    hip_roof(k, cx=0, cz=cz, ax=hw2, az=0.5, rl=0.3 * hw2, yE=y_e, yR=y_r, sagExp=1.4, upturn=0.14, flare=0.08,
             pitch=0.22, discR=0.055, rollR=0.055, tile=c["tile"], ridge=c["ridge"], soffit=c["soffit"],
             fascia=c["fascia"], stripe=None)
    for s in (-1, 1):
        k.box((s * 0.3 * hw2, y_r + 0.08, cz), (0.06, 0.08, 0.1), PAL["goldDeep"], r=0.04, mat=MAT["gold"])
    return y_e, y_r


def gable_tiers(c, z_front=ROOF_ZF, z_back=ROOF_ZB, hw=STALL_ROOF_HW, y_eave=STALL_EAVE_Y, pitch_h=0.55,
                upper=UPPER, t3_style=None):
    """The Food and wild roofs: a gable roof with closed side gables, then gable layers."""
    t3_style = t3_style or T3_STYLE
    z_r = (z_front + z_back) / 2 - 0.06
    y_r = y_eave + pitch_h
    t1, t2, t3 = Kit(), Kit(), Kit()
    gable_roof(t1, hw=hw, zF=z_front, zB=z_back, zR=z_r, yEF=y_eave, yEB=y_eave + 0.12, yR=y_r,
               tile=c["tile"], ridge=c["ridge"], soffit=c["soffit"], fascia=c["fascia"], barge=c["barge"],
               gable=c["gable"], **GABLE)

    # T2: a louvred upper storey carrying a second layer; gold ridge trim
    hw2 = hw * upper
    _, y2r = _gable_layer(t2, hw2, z_r, y_r - 0.14, c)
    t2.tube([(-hw + 0.02, y_r + 0.15, z_r), (hw - 0.02, y_r + 0.15, z_r)], PAL["gold"], rx=0.03, ry=0.025, segs=8,
            mat=MAT["gold"], ow=0.5)

    # T3: a third layer as wide as the second, a jewel finial, gold curls at the lower ridge ends
    if t3_style == "crown":
        top_y = _crown(t3, z_r, 0.4 * upper / 0.5, 0.36, y2r, y2r + 0.16, c)
    else:
        _, y3r = _gable_layer(t3, hw2, z_r, y2r - 0.1, c)
        jewel_finial(t3, (0.0, y3r + 0.1, z_r), 0.8)
        top_y = y3r + 0.38
    for s in (-1, 1):
        gold_curl(t3, (s * (hw - 0.08), y_r + 0.13, z_r), (s, 0, 0), 0.13)
        gold_curl(t3, (s * (hw2 - 0.06), y2r + 0.08, z_r), (s, 0, 0), 0.09)
    return {"T1": t1, "T2": t2, "T3": t3, "ridge_y": y_r, "top_y": top_y, "z_ridge": z_r}


def hip_tiers(c, z_front=ROOF_ZF, z_back=ROOF_ZB, hw=STALL_ROOF_HW - 0.12, y_eave=STALL_EAVE_Y, pitch_h=0.6,
              upper=UPPER, t3_style=None):
    """The Joy roof: a hip roof, then hip layers. hw is a little inside the shared roof width: the
    hip roof's swept corners flare out past it, so its outline matches the gable roof's."""
    t3_style = t3_style or T3_STYLE
    cz = (z_front + z_back) / 2
    az = (z_front - z_back) / 2
    rl = 0.36 * hw
    y_r = y_eave + pitch_h
    t1, t2, t3 = Kit(), Kit(), Kit()
    hip_roof(t1, cx=0, cz=cz, ax=hw, az=az, rl=rl, yE=y_eave, yR=y_r, sagExp=1.45, upturn=0.2, flare=0.1,
             pitch=0.26, tile=c["tile"], ridge=c["ridge"], soffit=c["soffit"], fascia=c["fascia"], stripe=None)

    hw2 = hw * upper
    _, y2r = _hip_layer(t2, hw2, cz, y_r - 0.4, c)
    t2.tube([(-rl, y_r + 0.12, cz), (rl, y_r + 0.12, cz)], PAL["gold"], rx=0.03, ry=0.024, segs=8, mat=MAT["gold"],
            ow=0.5)

    if t3_style == "crown":
        top_y = _crown(t3, cz, 0.4 * upper / 0.5, 0.36, y2r, y2r + 0.16, c)
    else:
        _, y3r = _hip_layer(t3, hw2, cz, y2r - 0.3, c, deep=0.2)
        jewel_finial(t3, (0.0, y3r + 0.08, cz), 0.8)
        top_y = y3r + 0.36
    for s in (-1, 1):
        gold_curl(t3, (s * rl, y_r + 0.1, cz), (s, 0, 0), 0.13)
        gold_curl(t3, (s * 0.3 * hw2, y2r + 0.06, cz), (s, 0, 0), 0.09)
    return {"T1": t1, "T2": t2, "T3": t3, "ridge_y": y_r, "top_y": top_y, "z_ridge": cz}


ROOFS = {"food": (gable_tiers, FOOD), "joy": (hip_tiers, JOY), "any": (gable_tiers, WILD)}


def roof_tiers(need, **kw):
    """The three tiers of the roof for a need ("food", "joy" or "any")."""
    fn, c = ROOFS[need]
    return fn(c, **kw)

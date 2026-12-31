"""Shared roof tiers by need type (stall variant guidelines, 2026-12-31).

Every Food stall gets the same three roof tiers, fitted to its own footprint, so the tier
reads the same way on every stall: T1 one warm red eave, T2 a second layer on a louvred upper
storey plus gold ridge trim, T3 a pyramidal crown on its own small storey, with a jewel finial
and gold curls. Each upper storey is nearly as wide as the roof it carries and stands down into
the roof below, so the layers read as stacked, never floating. T2 and T3 are additive nodes. The roof carries nothing else: no vents, signs or flags (Pern Jie, 2026-12-31).
`upper` sets the upper layers' width as a share of the main eave.

    tiers = food_roof(hw=2.0, z_front=1.25, z_back=-1.25, y_eave=2.28)
    tiers["T1"], tiers["T2"], tiers["T3"]   Kits
    tiers["ridge_y"], tiers["top_y"]        heights
"""

from edo_geo import MAT, Kit, col
from edo_stall_kit import PAL, gable_roof, gold_curl, hip_roof, jewel_finial

FOOD = {
    "tile": col("#a63a2c"), "ridge": col("#5e1f1c"), "soffit": col("#3a2220"),
    "fascia": col("#3d2520"), "barge": col("#3d2520"),
}


def food_roof(hw, z_front, z_back, y_eave, pitch_h=0.55, c=None, upper=0.5):
    c = c or FOOD
    z_r = (z_front + z_back) / 2 - 0.06
    y_r = y_eave + pitch_h
    t1, t2, t3 = Kit(), Kit(), Kit()
    gable_roof(t1, hw=hw, zF=z_front, zB=z_back, zR=z_r, yEF=y_eave, yEB=y_eave + 0.12, yR=y_r,
               tile=c["tile"], ridge=c["ridge"], soffit=c["soffit"], fascia=c["fascia"], barge=c["barge"])
    # the roof shows the tier and nothing else: no vents, signs or flags on it (Pern Jie, 2026-12-31)

    # T2: a louvred upper storey carrying a second layer; gold ridge trim. Its walls stand down
    # into the main roof (below the ridge) and run almost to the upper eaves' ends, so the
    # upper layer sits on them instead of floating over a small block.
    hw2 = hw * upper
    k3 = upper / 0.5
    cup_h = 0.28
    sw, sd = hw2 - 0.24, 0.3                      # storey half-width and half-depth
    base = y_r - 0.14                             # down inside the main roof
    top = y_r + 0.06 + cup_h
    t2.box((0.0, (base + top) / 2, z_r), (sw, (top - base) / 2, sd), PAL["cedarDark"], r=0.03)
    for s in (-1, 1):
        t2.box((s * (sw - 0.04), (base + top) / 2, z_r), (0.05, (top - base) / 2 + 0.01, sd + 0.02), PAL["cedar"],
               r=0.02, ow=0.6)
        # louvred slats across the front and back walls
        for i in range(2):
            t2.box((0.0, y_r + 0.12 + i * 0.11, z_r + s * (sd + 0.012)), (sw - 0.1, 0.022, 0.024), PAL["hinoki"],
                   r=0.01, rx=s * 0.55, ow=0.6)
    y2e = top + 0.02
    y2r = y2e + 0.3
    gable_roof(t2, hw=hw2, zF=z_r + 0.44, zB=z_r - 0.44, zR=z_r, yEF=y2e, yEB=y2e, yR=y2r, sag=0.25, endLift=0.04,
               pitch=0.22, discR=0.055, thick=0.06, tile=c["tile"], ridge=c["ridge"], soffit=c["soffit"],
               fascia=c["fascia"], barge=c["barge"], noEndBlocks=True)
    for s in (-1, 1):
        t2.box((s * (hw2 - 0.05), y2r + 0.1, z_r), (0.07, 0.1, 0.12), PAL["goldDeep"], r=0.04, mat=MAT["gold"])
    t2.tube([(-hw + 0.02, y_r + 0.15, z_r), (hw - 0.02, y_r + 0.15, z_r)], PAL["gold"], rx=0.03, ry=0.025, segs=8,
            mat=MAT["gold"], ow=0.5)

    # T3: pyramidal crown on its own small storey, which also stands down into the layer below;
    # jewel finial, gold curls at both ridge ends
    ax3, az3 = 0.4 * k3, 0.36
    y3e = y2r + 0.16
    t3.box((0.0, (y2r - 0.2 + y3e) / 2, z_r), (ax3 - 0.14, (y3e - y2r + 0.2) / 2, az3 - 0.12), PAL["cedarDark"],
           r=0.03)
    for s in (-1, 1):
        t3.box((s * (ax3 - 0.17), (y2r - 0.2 + y3e) / 2, z_r), (0.04, (y3e - y2r + 0.2) / 2 + 0.01, az3 - 0.1),
               PAL["cedar"], r=0.02, ow=0.6)
    hip_roof(t3, cx=0, cz=z_r, ax=ax3, az=az3, rl=0, yE=y3e, yR=y3e + 0.22, sagExp=1.3, upturn=0.08, flare=0.1,
             pitch=0.2, discR=0.045, rollR=0.042, tile=c["tile"], ridge=c["ridge"], soffit=c["soffit"],
             fascia=PAL["crimsonDeep"], stripe=None, tipCol=PAL["gold"], discCol=PAL["gold"], discMat=MAT["gold"])
    jewel_finial(t3, (0.0, y3e + 0.24, z_r), 0.8)
    for s in (-1, 1):
        gold_curl(t3, (s * (hw - 0.08), y_r + 0.13, z_r), (s, 0, 0), 0.13)
        gold_curl(t3, (s * (hw2 - 0.06), y2r + 0.08, z_r), (s, 0, 0), 0.09)
    return {"T1": t1, "T2": t2, "T3": t3, "ridge_y": y_r, "top_y": y3e + 0.5, "z_ridge": z_r}

"""Twilight cobblestone street plinth -> assets/models/plinth_cobble.glb

The stall study's bevelled street slab (Geo.roundedBox(6.5, 0.26, 3.05, r=0.1,
seg=3) at y = -0.26, z = +0.15; top face at y = 0). The cobbles, joints,
stacked side courses and the warm stall light pools are all shaded in Godot by
assets/shaders/cobble_plinth.gdshader, so the mesh stays a clean low-poly slab.

UV (TEXCOORD_0): clean planar top-down map of the slab footprint, 0..1 across
x in [-6.5, 6.5] and z in [-2.9, 3.2] (UV.y grows toward the front, +Z).
cobble_plinth.gdshader turns UV back into metres via `uv_to_metres`.
UV2.y = 0.6 sumi ink weight (matches the study's street outline).

Run: blender --background --factory-startup --python tools/blender/build_plinth.py [-- --out=PATH]
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import build_object, export_glb, out_path, reset_scene, rounded_box  # noqa: E402

HALF = (6.5, 0.26, 3.05)
CENTRE = (0.0, -0.26, 0.15)


def main():
    reset_scene()
    g = rounded_box(HALF[0], HALF[1], HALF[2], 0.1, 3)
    pos = [(p[0] + CENTRE[0], p[1] + CENTRE[1], p[2] + CENTRE[2]) for p in g.pos]
    x0, z0 = CENTRE[0] - HALF[0], CENTRE[2] - HALF[2]
    uv = [((p[0] - x0) / (2 * HALF[0]), (p[2] - z0) / (2 * HALF[2])) for p in pos]
    data = {
        "pos": pos,
        "nrm": g.nrm,
        "idx": g.idx,
        "uv": uv,
        "uv2": [(0.0, 0.6)] * len(pos),
        "color": [(0.3, 0.27, 0.42, 0.0)] * len(pos),
    }
    build_object("PlinthCobble", data, material="edo_plinth")
    export_glb(out_path("assets/models/plinth_cobble.glb"))


main()

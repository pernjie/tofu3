"""Shared stall roofs by need -> assets/models/roof_food.glb, roof_joy.glb, roof_any.glb

The game puts the roof for a stall's need on whatever body the stall uses (StreetStall.set_need),
so the bodies carry no roof. See stall_roofs.py for the tiers.

Run: blender --background --factory-startup --python tools/blender/build_stall_roofs.py [-- --out=DIR]

Node layout (Godot toggles these by name):
  Roof
    Roof_T1..Roof_T3     nested roof tiers (T2/T3 are additive)
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import empty, export_glb, kit_object, reset_scene  # noqa: E402
from stall_roofs import ROOFS, roof_tiers  # noqa: E402


def out_dir():
    for a in sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []:
        if a.startswith("--out="):
            return a.split("=", 1)[1]
    return os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models")


def main():
    for need in ROOFS:
        reset_scene()
        root = empty("Roof")
        tiers = roof_tiers(need)
        for t in ("T1", "T2", "T3"):
            kit_object("Roof_" + t, tiers[t], root)
        print("[roof %s] ridge %.2f top %.2f" % (need, tiers["ridge_y"], tiers["top_y"]))
        export_glb(os.path.join(out_dir(), "roof_%s.glb" % need))


main()

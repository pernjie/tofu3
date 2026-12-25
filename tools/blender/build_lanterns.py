"""Chochin upgrade lanterns -> assets/models/lantern_fresh.glb + lantern_exotic.glb

Port of lanternKit() in tofu-stall-study/src/04_stall_shared.js. Local origin
is the eave hook; the lantern hangs down -Y and faces +Z. Each emblem is a
raised 3D relief (dark sumi backing + gold rim + colour inlay) wrapped onto
the ribbed paper barrel, so it stays bold and unmistakable at the 2.5D view.

  fresh  : cream-jade paper, jade-gold leaf with gold midrib
  exotic : amber-gold paper, gold 4-point star with lotus diagonals + crimson heart

Run: blender --background --factory-startup --python tools/blender/build_lanterns.py [-- --out-dir=DIR]

Node layout: Lantern_<Kind> (mesh, origin at hook) + Anchor_Light (paper centre).
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from edo_geo import empty, export_glb, kit_object, out_path, reset_scene  # noqa: E402
from edo_stall_kit import LANTERN, lantern_kit  # noqa: E402


def out_dir():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for a in argv:
        if a.startswith("--out-dir="):
            return os.path.abspath(a[len("--out-dir="):])
    return os.path.dirname(out_path("assets/models/x.glb"))


def main():
    y_mid = -LANTERN["cord"] - 0.05 - LANTERN["H"] / 2
    for kind in ("fresh", "exotic"):
        reset_scene()
        root = kit_object("Lantern_%s" % kind.capitalize(), lantern_kit(kind))
        empty("Anchor_Light", (0.0, y_mid, 0.0), root)
        export_glb(os.path.join(out_dir(), "lantern_%s.glb" % kind))


main()

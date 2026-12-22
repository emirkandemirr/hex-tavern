"""Asset: agac (kaynak: odun). blender -b -P art-src/kaynak_agac.py -> art/out/icon_tree.png (320x320, pivot = hex merkezi)"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stylelock as S  # noqa: E402
import parts as P  # noqa: E402

OUT = os.path.join(S.ROOT, "art", "out", "icon_tree.png")


def build(mats, center=(0.0, 0.0), seed=1):
    P.hex_base(mats, center, seed, decor=True)
    P.tree(center, mats, seed=seed)


def run(live=False, out=OUT):
    S.begin(live, "Asset_kaynak_agac")
    mats = S.make_materials()
    build(mats)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    S.render_to(out)
    return out


if __name__ == "__main__":
    run(live=False)

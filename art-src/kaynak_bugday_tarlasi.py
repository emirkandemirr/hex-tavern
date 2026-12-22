"""Asset: bugday tarlasi (kaynak: bugday). blender -b -P art-src/kaynak_bugday_tarlasi.py -> art/out/icon_farmWheat.png (320x320, pivot = hex merkezi)"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stylelock as S  # noqa: E402
import parts as P  # noqa: E402

OUT = os.path.join(S.ROOT, "art", "out", "icon_farmWheat.png")


def build(mats, center=(0.0, 0.0), seed=1):
    cx, cy = center
    P.dirt_base(mats, center, seed, decor=False)
    rng = random.Random(seed)
    for i, y in enumerate((-0.42, -0.21, 0.0, 0.21, 0.42)):
        half = 0.60 if abs(y) < 0.45 else 0.40
        P.wheat_row(cx - half, cx + half, cy + y, mats, rng)
    # cit: on-sol ve on-sag kenar boyunca
    k = 0.86
    P.fence((cx - 0.866 * k, cy - 0.5 * k), (cx, cy - 1.0 * k), mats)
    P.fence((cx, cy - 1.0 * k), (cx + 0.866 * k, cy - 0.5 * k), mats)
    P.hay_bale((cx - 0.58, cy + 0.12), mats, rot=0.5)
    P.hay_bale((cx - 0.60, cy + 0.12), mats, rot=0.5)
    P.scarecrow((cx + 0.40, cy + 0.30), mats)


def run(live=False, out=OUT):
    S.begin(live, "Asset_kaynak_bugday_tarlasi")
    mats = S.make_materials()
    build(mats)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    S.render_to(out)
    return out


if __name__ == "__main__":
    run(live=False)

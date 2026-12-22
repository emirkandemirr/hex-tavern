"""Asset: toprak hex zemini. blender -b -P art-src/hex_toprak.py -> art/out/icon_dirt.png (320x320, pivot merkez)"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stylelock as S  # noqa: E402
import parts as P  # noqa: E402

OUT = os.path.join(S.ROOT, "art", "out", "icon_dirt.png")


def build(mats, center=(0.0, 0.0), seed=1):
    P.dirt_base(mats, center, seed)


def run(live=False, out=OUT):
    S.begin(live, "Asset_hex_toprak")
    mats = S.make_materials()
    build(mats)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    S.render_to(out)
    return out


if __name__ == "__main__":
    run(live=False)

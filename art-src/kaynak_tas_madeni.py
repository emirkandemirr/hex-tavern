"""Asset: tas madeni (kaynak: tas). blender -b -P art-src/kaynak_tas_madeni.py -> art/out/icon_stoneCave.png (320x320, pivot = hex merkezi)"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stylelock as S  # noqa: E402
import parts as P  # noqa: E402

OUT = os.path.join(S.ROOT, "art", "out", "icon_stoneCave.png")


def build(mats, center=(0.0, 0.0), seed=1):
    cx, cy = center
    P.hex_base(mats, center, seed, decor=False)
    rng = random.Random(seed)
    # kaya kutlesi (arka ve yanlar), koyu -> acik
    for i, (p, r, m, sq) in enumerate([((0.0, 0.28, 0.45), 0.58, "stone_dark", 0.9), ((-0.38, 0.12, 0.30), 0.44, "stone", 0.85),
                                       ((0.42, 0.14, 0.32), 0.42, "stone", 0.85), ((0.04, 0.22, 0.88), 0.38, "stone_light", 0.85),
                                       ((-0.22, 0.30, 0.70), 0.30, "stone", 0.9), ((0.28, 0.26, 0.66), 0.28, "stone_dark", 0.9)]):
        P.blob("rock%d" % i, (cx + p[0], cy + p[1], p[2]), r, mats[m], None, squash=sq)
    # maden agzi: ahsap cerceve + karanlik acilis
    yf = cy - 0.30
    P.box("mine_hole", (0.36, 0.05, 0.40), (cx, yf, 0.20), mats["door"], None, bevel=False)
    for sx in (-1, 1):
        P.box("mine_post", (0.06, 0.07, 0.46), (cx + sx * 0.21, yf - 0.02, 0.23), mats["wood_dark"], None)
    P.box("mine_beam", (0.54, 0.08, 0.07), (cx, yf - 0.02, 0.46), mats["wood_wall"], None)
    P.box("mine_beam2", (0.60, 0.07, 0.05), (cx, yf - 0.03, 0.52), mats["wood_dark"], None)
    # kristaller (mavi), yan kayada
    P.crystal((cx + 0.46, cy - 0.20), mats, None, h=0.34, r=0.08)
    P.crystal((cx + 0.56, cy - 0.10), mats, None, h=0.22, r=0.06)
    P.crystal((cx + 0.36, cy - 0.30), mats, None, h=0.18, r=0.05)
    # maden arabasi ve tas yigini
    P.box("cart", (0.22, 0.15, 0.10), (cx - 0.46, cy - 0.40, 0.11), mats["wood_dark"], None, rot=(0, 0, 0.3))
    for dx, dy in ((-0.52, -0.46), (-0.40, -0.34)):
        P.box("wheel", (0.05, 0.03, 0.05), (cx + dx, cy + dy, 0.035), mats["stone_dark"], None, bevel=False)
    for dx in (-0.03, 0.04, 0.10):
        P.blob("ore", (cx - 0.46 + dx, cy - 0.40 + dx * 0.3, 0.20), 0.05, mats["stone_light"], None, squash=0.8)
    # kazma
    P.box("pick_handle", (0.025, 0.025, 0.30), (cx + 0.18, cy - 0.42, 0.15), mats["wood_wall"], None, rot=(0.0, 0.5, 0.0), bevel=False)
    P.box("pick_head", (0.16, 0.03, 0.03), (cx + 0.22, cy - 0.42, 0.29), mats["stone_dark"], None, rot=(0.0, 0.5, 0.0), bevel=False)
    for dx, dy in ((0.12, -0.50), (-0.12, -0.52), (0.62, -0.42)):
        P.grass_tuft((cx + dx, cy + dy), mats, rng)


def run(live=False, out=OUT):
    S.begin(live, "Asset_kaynak_tas_madeni")
    mats = S.make_materials()
    build(mats)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    S.render_to(out)
    return out


if __name__ == "__main__":
    run(live=False)

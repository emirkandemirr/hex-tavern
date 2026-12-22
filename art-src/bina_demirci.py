"""Asset: demirci (bina). blender -b -P art-src/bina_demirci.py -> art/out/icon_blacksmith.png (320x320, pivot = hex merkezi)"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stylelock as S  # noqa: E402
import parts as P  # noqa: E402

OUT = os.path.join(S.ROOT, "art", "out", "icon_blacksmith.png")


def build(mats, center=(0.0, 0.0), seed=1):
    cx, cy = center
    P.hex_base(mats, center, seed, decor=False)
    rng = random.Random(seed)
    for (dx, dy) in ((0.62, -0.50), (0.72, 0.10)):
        P.grass_tuft((cx + dx, cy + dy), mats, rng)
    P.flower((cx + 0.52, cy - 0.60), mats, color="flower_white")
    root = P.empty("blacksmith", (cx, cy, 0.0), (0, 0, math.radians(30.0)))
    L, D, WH, RISE, OVER = 1.05, 0.80, 0.78, 0.34, 0.08
    yf, xl = -D / 2.0, -L / 2.0
    P.foundation(L, D, mats, root)
    P.wall("walls", L, D, WH, mats["stone"], root)
    P.corner_posts(L, D, WH, mats, root)
    P.beam("beam_top", L, yf - 0.02, WH - 0.05, mats, root)
    P.beam_end("beam_top_e", D, xl - 0.02, WH - 0.05, mats, root)
    P.gable_roof(L, D, WH, RISE, OVER, mats, root, roof_key="stone_dark")
    # tas bloklari: on ve sol uc duvarda (ritmik tas cizgileri)
    for z in (0.28, 0.42, 0.56):
        P.box("course", (L - 0.10, 0.012, 0.012), (0, yf - 0.004, z), mats["stone_dark"], root, bevel=False)
        P.box("course", (0.012, D - 0.10, 0.012), (xl - 0.004, 0, z), mats["stone_dark"], root, bevel=False)
    # ocak agzi (on yuz): karanlik acilis + kor
    P.box("forge_mouth", (0.34, 0.05, 0.36), (0.18, yf - 0.02, 0.28), mats["door"], root, bevel=False)
    P.box("forge_fire", (0.24, 0.055, 0.14), (0.18, yf - 0.03, 0.20), mats["window"], root, bevel=False)
    P.box("forge_fire2", (0.12, 0.06, 0.08), (0.18, yf - 0.035, 0.18), mats["flower_red"], root, bevel=False)
    P.box("forge_frame", (0.44, 0.06, 0.05), (0.18, yf - 0.02, 0.50), mats["stone_light"], root)
    for sx in (-1, 1):
        P.box("forge_jamb", (0.05, 0.06, 0.44), (0.18 + sx * 0.20, yf - 0.02, 0.24), mats["stone_light"], root)
    P.door("door", -0.26, yf - 0.02, (0.24, 0.50), mats, root)
    P.window("win_end", (xl - 0.02, 0.0, 0.46), (0.22, 0.22), mats, root, face="left", shutters=False, flowers=False)
    # buyuk baca + parlayan agiz + duman
    chim = (0.30, 0.16, WH + 0.06)
    P.chimney(chim, mats, root, w=0.24, h=0.62)
    P.smoke((chim[0], chim[1], chim[2] + 0.74), mats, root)
    # kulplu anvil, kutuk, su varili, komur
    P.anvil((-0.58, yf - 0.18), mats, root, rot=0.2)
    P.barrel("barrel", (-0.30, yf - 0.28), mats, root, r=0.10, h=0.20)
    P.stone_path(0.18, yf - 0.04, mats, root, n=3)
    for dx, dy in ((0.38, yf - 0.10), (0.46, yf - 0.16), (0.42, yf - 0.20)):
        P.blob("coal", (dx, dy, 0.04), 0.045, mats["door"], root, squash=0.7)


def run(live=False, out=OUT):
    S.begin(live, "Asset_bina_demirci")
    mats = S.make_materials()
    build(mats)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    S.render_to(out)
    return out


if __name__ == "__main__":
    run(live=False)

"""Asset: taverna. blender -b -P art-src/bina_taverna.py  ->  art/out/icon_tavern.png (320x320, pivot = hex merkezi)"""
import math
import os
import sys
import random

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stylelock as S  # noqa: E402
import parts as P  # noqa: E402

OUT = os.path.join(S.ROOT, "art", "out", "icon_tavern.png")

LENGTH, DEPTH, WALL_H, RISE, OVER = 1.20, 0.80, 0.90, 0.36, 0.08
YAW_DEG = 30.0      # hex kenarina paralel -> iki yuz (on + sol uc) kameraya gorunur


def build(mats, center=(0.0, 0.0), seed=3):
    P.hex_base(mats, center, seed, decor=False)
    rng = random.Random(seed)
    # taban dekoru: bina disinda, on/sag kenarlarda kucuk detaylar (dunya koordinati)
    for (dx, dy) in ((0.58, -0.50), (0.70, 0.08)):
        P.grass_tuft((center[0] + dx, center[1] + dy), mats, rng)
    P.flower((center[0] + 0.50, center[1] - 0.58), mats, color="flower_red")
    P.flower((center[0] + 0.66, center[1] - 0.30), mats, color="flower_white")
    P.rock((center[0] - 0.72, center[1] - 0.05), mats)

    root = P.empty("tavern", (center[0], center[1], 0.0), (0, 0, math.radians(YAW_DEG)))
    L, D = LENGTH, DEPTH
    yf = -D / 2.0
    xl = -L / 2.0
    P.foundation(L, D, mats, root)
    P.wall("walls", L, D, WALL_H, mats["wood_wall"], root, (0, 0, 0.0))
    P.corner_posts(L, D, WALL_H, mats, root)
    # kiris + tahta cizgileri + koltuk destekleri
    P.beam("beam_top", L, yf - 0.02, WALL_H - 0.05, mats, root)
    P.beam("beam_mid", L, yf - 0.02, 0.17, mats, root)
    P.beam_end("beam_top_e", D, xl - 0.02, WALL_H - 0.05, mats, root)
    P.beam_end("beam_mid_e", D, xl - 0.02, 0.17, mats, root)
    P.planks_front(L, yf - 0.004, 0.25, WALL_H - 0.12, mats, root)
    P.planks_end(D, xl - 0.004, 0.25, WALL_H - 0.12, mats, root)
    P.brace_front(L / 2 - 0.30, L / 2 - 0.02, WALL_H - 0.12 - 0.30, WALL_H - 0.12, yf - 0.01, mats, root)
    P.brace_front(-L / 2 + 0.32, -L / 2 + 0.02, WALL_H - 0.12 - 0.30, WALL_H - 0.12, yf - 0.01, mats, root)
    P.brace_end(D / 2 - 0.02, D / 2 - 0.30, WALL_H - 0.12, WALL_H - 0.12 - 0.28, xl - 0.01, mats, root)
    # kapi, pencereler, fener
    P.door("door", -0.25, yf - 0.02, (0.26, 0.52), mats, root)
    P.lantern(-0.25 + 0.24, yf - 0.02, 0.64, mats, root)
    P.window("win1", (0.20, yf - 0.02, 0.52), (0.22, 0.26), mats, root)
    P.window("win2", (0.47, yf - 0.02, 0.52), (0.22, 0.26), mats, root)
    P.window("win_end", (xl - 0.02, 0.0, 0.52), (0.26, 0.26), mats, root, face="left", flowers=False)
    # cati, cati penceresi, baca, duman
    P.gable_roof(L, D, WALL_H, RISE, OVER, mats, root)
    P.dormer(-0.22, -0.20, 0.98, mats, root)
    chim = (0.40, 0.12, WALL_H + 0.10)
    P.chimney(chim, mats, root)
    P.smoke((chim[0], chim[1], chim[2] + 0.62), mats, root)
    # tabela, varil, kasa, cuval, tas yol
    P.hanging_sign(xl - 0.03, yf - 0.02, WALL_H - 0.10, mats, root)
    P.barrel("barrel1", (-0.50, yf - 0.20), mats, root)
    P.barrel("barrel2", (-0.74, yf - 0.12), mats, root, r=0.105, h=0.21)
    P.crate("crate1", (0.15, yf - 0.20), 0.17, mats, root, rot=math.radians(8))
    P.crate("crate2", (0.17, yf - 0.20 + 0.0), 0.11, mats, root, rot=math.radians(-12))
    P.sack((0.38, yf - 0.20), mats, root)
    P.stone_path(-0.25, yf - 0.04, mats, root)


def run(live=False, out=OUT):
    S.begin(live, "Asset_bina_taverna")
    mats = S.make_materials()
    build(mats)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    S.render_to(out)
    return out


if __name__ == "__main__":
    run(live=False)

"""Asset: zar kulesi (bina). blender -b -P art-src/bina_zar_kulesi.py -> art/out/icon_diceTower.png (320x320, pivot = hex merkezi)"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stylelock as S  # noqa: E402
import parts as P  # noqa: E402

OUT = os.path.join(S.ROOT, "art", "out", "icon_diceTower.png")


def build(mats, center=(0.0, 0.0), seed=1):
    cx, cy = center
    P.hex_base(mats, center, seed, decor=False)
    rng = random.Random(seed)
    for (dx, dy) in ((0.62, -0.50), (-0.66, 0.30)):
        P.grass_tuft((cx + dx, cy + dy), mats, rng)
    P.flower((cx + 0.54, cy - 0.58), mats, color="flower_red")
    P.flower((cx - 0.60, cy - 0.45), mats, color="flower_white")
    R0, H = 0.42, 1.15
    # govde: sekizgen kule, taban genis, ust dar (koni gövde)
    P.prism("tower_base", R0 + 0.07, 0.0, 0.18, mats["stone_light"], mats["stone"], (cx, cy), sides=8, start_deg=22.5)
    P.prism("tower", R0, 0.18, H, mats["stone"], mats["stone"], (cx, cy), sides=8, start_deg=22.5)
    for i, z in enumerate((0.40, 0.62, 0.84)):
        P.prism("tower_band%d" % i, R0 + 0.012, z, z + 0.035, mats["stone_dark"], mats["stone_dark"], (cx, cy), sides=8, start_deg=22.5)
    P.prism("tower_top", R0 + 0.06, H, H + 0.09, mats["stone_light"], mats["stone_dark"], (cx, cy), sides=8, start_deg=22.5)
    P.merlons(R0 + 0.04, H + 0.09, 8, mats, None) if False else None
    for i in range(8):
        a = 2 * math.pi * i / 8 + math.pi / 8 + 0.0
        P.box("merlon", (0.13, 0.10, 0.12), (cx + (R0 + 0.01) * math.cos(a), cy + (R0 + 0.01) * math.sin(a), H + 0.09 + 0.06), mats["stone_light"], None, rot=(0, 0, a + math.pi / 2))
    # kapi + ok yuvalari + pencere (on yuze bakan yuzler)
    fy = cy - (R0 * math.cos(math.radians(22.5))) - 0.01
    P.box("door_f", (0.24, 0.05, 0.40), (cx, fy, 0.20 + 0.18), mats["wood_dark"], None)
    P.box("door", (0.18, 0.06, 0.34), (cx, fy - 0.006, 0.17 + 0.18), mats["door"], None, bevel=False)
    P.box("door_arch", (0.26, 0.055, 0.05), (cx, fy, 0.60), mats["stone_light"], None)
    P.box("slit1", (0.045, 0.05, 0.20), (cx - 0.24, fy + 0.07, 0.72), mats["door"], None, rot=(0, 0, math.radians(35)), bevel=False)
    P.box("slit2", (0.045, 0.05, 0.20), (cx + 0.24, fy + 0.07, 0.72), mats["door"], None, rot=(0, 0, math.radians(-35)), bevel=False)
    P.box("win", (0.12, 0.05, 0.14), (cx, fy + 0.0, 0.92), mats["window"], None, bevel=False)
    # tepede zarlar
    P.die((cx - 0.10, cy + 0.02, H + 0.15), 0.26, mats, None, rot=math.radians(20))
    P.die((cx + 0.17, cy - 0.04, H + 0.15), 0.18, mats, None, rot=math.radians(-25))
    # bayrak
    P.box("pole", (0.02, 0.02, 0.4), (cx + 0.26, cy + 0.20, H + 0.35), mats["wood_dark"], None, bevel=False)
    P.box("flag", (0.20, 0.015, 0.11), (cx + 0.36, cy + 0.20, H + 0.50), mats["flower_red"], None, bevel=False)
    # yerde zarlar
    P.die((cx + 0.55, cy - 0.30, 0.0), 0.14, mats, None, rot=math.radians(35))
    P.die((cx - 0.50, cy - 0.42, 0.0), 0.12, mats, None, rot=math.radians(-20))
    P.stone_path(0.0, -R0 + cy - 0.03 + 0.0, mats, None, n=3) if False else None


def run(live=False, out=OUT):
    S.begin(live, "Asset_bina_zar_kulesi")
    mats = S.make_materials()
    build(mats)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    S.render_to(out)
    return out


if __name__ == "__main__":
    run(live=False)

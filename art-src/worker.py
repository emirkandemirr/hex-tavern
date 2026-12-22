"""Isci sprite'lari (3 meslek). blender -b -P art-src/worker.py -> art/out/worker_<job>.png (96x128)
Pivot: goruntu merkezi = (0,0,0.5) -> ayaklar merkezin ~26 px altinda."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stylelock as S  # noqa: E402
import parts as P  # noqa: E402

W, H = 96, 128
CENTER_Z = 0.6


def figure(mats, job):
    root = P.empty("worker", rot=(0, 0, math.radians(145)))
    root.scale = (1.25, 1.25, 1.25)
    tunic = {"wood": "cloth_red", "wheat": "cloth_cream", "stone": "cloth_blue",
              "guest_a": "leaf", "guest_b": "dirt_side", "guest_c": "cloth_cream"}[job]
    # bacaklar + botlar
    for x in (-0.075, 0.075):
        P.box("leg", (0.11, 0.12, 0.26), (x, 0, 0.17), mats["wood_dark"], root)
        P.box("boot", (0.12, 0.16, 0.07), (x, 0.015, 0.035), mats["door"], root)
    # govde + kemer
    P.box("torso", (0.34, 0.22, 0.34), (0, 0, 0.43), mats[tunic], root)
    P.box("belt", (0.35, 0.23, 0.05), (0, 0, 0.33), mats["door"], root)
    # kollar
    for x in (-0.22, 0.22):
        P.box("arm", (0.09, 0.10, 0.26), (x, 0, 0.43), mats[tunic], root)
        P.box("hand", (0.08, 0.08, 0.07), (x, 0, 0.27), mats["skin"], root)
    # bas
    P.blob("head", (0, 0, 0.76), 0.17, mats["skin"], root)
    P.box("hair", (0.30, 0.10, 0.07), (0, -0.07, 0.80), mats["door"], root)
    P.box("nose", (0.04, 0.05, 0.04), (0, 0.15, 0.75), mats["skin"], root, bevel=False)
    for x in (-0.065, 0.065):
        P.box("eye", (0.045, 0.03, 0.05), (x, 0.155, 0.78), mats["door"], root, bevel=False)
    # misafirler (tavernaya gelen musteriler): alet yok
    if job.startswith("guest"):
        if job == "guest_a":   # tuylu sapka
            P.cone("hat", (0, -0.02, 0.88), 0.24, 0.10, mats["roof_dark"], root, segments=8)
            P.box("feather", (0.03, 0.03, 0.18), (0.12, 0.0, 0.98), mats["window"], root, rot=(0, 0.5, 0))
        elif job == "guest_b":   # kukuleta
            P.blob("hood", (0, -0.03, 0.82), 0.21, mats["roof_dark"], root, squash=0.9)
        else:   # kel, elinde bira kupasi
            P.box("mug", (0.10, 0.10, 0.12), (0.22, 0.10, 0.30), mats["beer_amber"], root)
            P.box("mug_h", (0.03, 0.03, 0.06), (0.29, 0.10, 0.30), mats["wood_light"], root)
        return root
    # meslege ozel
    if job == "wood":   # nalbur sapkasi + balta
        P.box("cap", (0.30, 0.24, 0.07), (0, -0.02, 0.92), mats["wood_wall"], root)
        P.box("axe_h", (0.04, 0.04, 0.46), (0.22, 0.06, 0.33), mats["wood_light"], root, rot=(0.3, 0, 0))
        P.box("axe_b", (0.16, 0.04, 0.12), (0.30, 0.14, 0.52), mats["metal"], root, rot=(0.3, 0, 0))
    elif job == "wheat":   # hasir sapka + orak/bugday demeti
        P.cone("hat", (0, -0.02, 0.88), 0.25, 0.08, mats["hay"], root, segments=8)
        P.cone("hatTop", (0, -0.02, 0.93), 0.13, 0.09, mats["hay"], root, segments=8)
        P.box("sc_h", (0.04, 0.04, 0.44), (0.22, 0.06, 0.33), mats["wood_light"], root, rot=(0.25, 0, 0))
        P.box("sc_b", (0.22, 0.03, 0.05), (0.28, 0.12, 0.56), mats["metal"], root, rot=(0.25, 0, 0.5))
    else:   # kask + kazma
        P.blob("helm", (0, -0.02, 0.87), 0.18, mats["stone"], root, squash=0.6)
        P.box("pick_h", (0.04, 0.04, 0.46), (0.22, 0.06, 0.33), mats["wood_light"], root, rot=(0.3, 0, 0))
        P.box("pick_b", (0.26, 0.04, 0.05), (0.22, 0.14, 0.54), mats["metal"], root, rot=(0.3, 0, 0))
    return root


def run(job, out):
    S.begin(False, "Asset_worker_" + job)
    mats = S.make_materials()
    figure(mats, job)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    S.render_to(out, W, H, center=(0.0, 0.0, CENTER_Z))


if __name__ == "__main__":
    for job in ("wood", "wheat", "stone", "guest_a", "guest_b", "guest_c"):
        run(job, os.path.join(S.ROOT, "art", "out", ("worker_%s_hi.png" if S.HI > 1 else "worker_%s.png") % job))

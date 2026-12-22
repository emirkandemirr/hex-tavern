"""UI ikonlari (low-poly, oyun isigi). blender -b -P art-src/ui_icons.py -> art/out/ui_*.png
stone, wood, wheat, gold, beer (192x192) ve hammer (360x360)."""
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stylelock as S  # noqa: E402
import parts as P  # noqa: E402
import kaykit as K  # noqa: E402


def bbox(objs):
    mn = Vector((1e9,) * 3)
    mx = Vector((-1e9,) * 3)
    for o in objs:
        if o.type != "MESH":
            continue
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            for i in range(3):
                mn[i] = min(mn[i], w[i])
                mx[i] = max(mx[i], w[i])
    return mn, mx


def fit(root, size=2.1):
    """Koku olcekle, merkezi (0,0,0)'a getir."""
    bpy.context.view_layer.update()
    kids = [o for o in S.CUR.objects if o.type == "MESH"]
    mn, mx = bbox(kids)
    dim = max(mx - mn)
    root.scale = (size / dim,) * 3
    bpy.context.view_layer.update()
    mn, mx = bbox(kids)
    c = (mn + mx) / 2
    root.location = (-c.x, -c.y, -c.z)


def build_stone(mats):
    r = K.load("decoration/props/resource_stone", yaw=30)
    return r


def build_wood(mats):
    return K.load("decoration/props/resource_lumber", yaw=30)


def build_wheat(mats):
    root = P.empty("wheat", rot=(0, 0, math.radians(20)))
    n = 9
    for i in range(n):
        a = 2 * math.pi * i / n
        lean = 0.16
        x, y = 0.07 * math.cos(a), 0.07 * math.sin(a)
        rot = (-lean * math.sin(a), lean * math.cos(a), 0)
        P.box("stalk", (0.03, 0.03, 0.9), (x * 1.6, y * 1.6, 0.45), mats["hay"], root, rot=rot, bevel=False)
        P.box("ear", (0.07, 0.07, 0.24), (x * 1.6 + 0.085 * math.cos(a), y * 1.6 + 0.085 * math.sin(a), 0.98), mats["gold"], root, rot=rot, bevel=False)
        P.cone("tip", (x * 1.6 + 0.1 * math.cos(a), y * 1.6 + 0.1 * math.sin(a), 1.08), 0.04, 0.1, mats["gold"], root, segments=4)
    P.prism("band", 0.15, 0.36, 0.44, mats["wood_dark"], mats["wood_dark"], sides=8, parent=root)
    return root


def build_gold(mats):
    root = P.empty("gold")
    for i, (x, y) in enumerate([(0, 0), (0.05, 0.02), (-0.04, 0.05)]):
        P.prism("coin", 0.5, i * 0.13, i * 0.13 + 0.12, mats["gold"], mats["gold_dark"], center=(x, y), sides=14, parent=root)
    P.prism("coin_up", 0.5, 0.45, 0.57, mats["gold"], mats["gold_dark"], center=(0.9, 0.3), sides=14, parent=root)
    return root


def build_beer(mats):
    root = P.empty("beer", rot=(0, 0, math.radians(-20)))
    P.prism("mug", 0.42, 0, 0.9, mats["beer_amber"], mats["beer_amber"], sides=10, parent=root)
    P.prism("foam", 0.45, 0.9, 1.08, mats["flower_white"], mats["flower_white"], sides=10, parent=root)
    P.blob("foam_b", (0.12, 0.05, 1.12), 0.22, mats["flower_white"], root, squash=0.8)
    P.blob("foam_c", (-0.15, -0.05, 1.1), 0.2, mats["flower_white"], root, squash=0.8)
    P.box("handle_a", (0.32, 0.1, 0.1), (0.55, 0, 0.72), mats["wood_wall"], root, bevel=False)
    P.box("handle_b", (0.1, 0.1, 0.5), (0.7, 0, 0.45), mats["wood_wall"], root, bevel=False)
    P.box("handle_c", (0.32, 0.1, 0.1), (0.55, 0, 0.2), mats["wood_wall"], root, bevel=False)
    P.prism("band1", 0.44, 0.2, 0.28, mats["wood_dark"], mats["wood_dark"], sides=10, parent=root)
    P.prism("band2", 0.44, 0.62, 0.7, mats["wood_dark"], mats["wood_dark"], sides=10, parent=root)
    return root


def build_hammer(mats):
    # Disk plaka kameraya doner; uzerinde capraz cekic (UI dugmesi)
    root = P.empty("hammer", rot=(math.radians(43.35), 0, 0))
    P.prism("rim", 1.25, 0.0, 0.16, mats["metal"], mats["stone_dark"], sides=24, parent=root)
    P.prism("face", 1.1, 0.16, 0.26, mats["wood_wall"], mats["wood_dark"], sides=24, parent=root)
    tool = P.empty("tool", loc=(0, 0, 0.26), rot=(0, 0, math.radians(-40)), parent=root)
    tool.scale = (1.15, 1.15, 1.15)
    P.box("handle", (0.18, 1.9, 0.16), (0, 0.0, 0.1), mats["wood_light"], tool)
    P.box("head", (1.0, 0.42, 0.34), (0, 0.8, 0.2), mats["metal"], tool)
    P.box("head_r", (0.22, 0.46, 0.38), (0.42, 0.8, 0.2), mats["stone_dark"], tool)
    P.box("head_l", (0.22, 0.46, 0.38), (-0.42, 0.8, 0.2), mats["stone_dark"], tool)
    return root


ICONS = {
    "stone": (build_stone, 192, 2.1), "wood": (build_wood, 192, 2.1), "wheat": (build_wheat, 192, 2.1),
    "gold": (build_gold, 192, 2.1), "beer": (build_beer, 192, 2.1), "hammer": (build_hammer, 360, 2.6),
}


def render_icon(name, out):
    builder, px, size = ICONS[name]
    S.begin(False, "ui_" + name)
    mats = S.make_materials()
    root = builder(mats)
    fit(root, size)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    S.render_to(out, px, px, center=(0.0, 0.0, 0.0))


if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(ICONS)
    for n in which:
        render_icon(n, os.path.join(S.ROOT, "art", "out", "ui_%s.png" % n))

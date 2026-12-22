"""KayKit Medieval Hexagon (CC0) -> oyun kamerasi/isigi ile 2D render.
blender -b -P art-src/kaykit.py  -> art/out/kk_*.png  ve onizleme/kk_sheet.png"""
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stylelock as S  # noqa: E402

PACK = os.path.join(S.ROOT, "art", "vendor", "kaykit_medieval_hexagon", "gltf")
S.SUN_STRENGTH = 1.7
S.AMBIENT_STRENGTH = 0.75
SC = 1.0 / 1.1547
BSC = 1.3   # bina olcegi (hex icinde daha dolgun)
TILE_Z = 0.35  # plaka kalinligi   # pakin hex R=1.1547 -> bizim R=1.0 (genislik 131 px)


def tint(objs, rgb):
    """Zemin dokusunu paletteki cime dogru carpar (multiply)."""
    for o in objs:
        if o.type != "MESH":
            continue
        for i, m in enumerate(o.data.materials):
            m = m.copy(); o.data.materials[i] = m
            nt = m.node_tree
            bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            inp = bsdf.inputs["Base Color"]
            mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "MULTIPLY"
            mix.inputs[0].default_value = 1.0
            mix.inputs[7].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
            if inp.links:
                src = inp.links[0].from_socket
                nt.links.new(src, mix.inputs[6])
            else:
                mix.inputs[6].default_value = inp.default_value
            nt.links.new(mix.outputs[2], inp)


def load(rel, center=(0.0, 0.0), yaw=0.0, scale=1.0, z=0.0):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(PACK, rel + ".gltf"))
    new = [o for o in bpy.data.objects if o not in before]
    root = bpy.data.objects.new("kk_root", None)
    S.CUR.collection.objects.link(root)
    for o in new:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        if o.parent is None:
            o.parent = root
        S.CUR.collection.objects.link(o)
    zs = TILE_Z if rel.startswith("tiles/") else 1.0
    sc = scale if rel.startswith("tiles/") else scale * BSC
    if rel.startswith("tiles/"):
        tint(new, (0.50, 0.75, 0.55))
    root.scale = (SC * sc, SC * sc, SC * sc * (zs if zs != 1.0 else 1.0))
    root.rotation_euler = (0, 0, math.radians(yaw))
    root.location = (center[0], center[1], z)
    return root


def compose(spec, center=(0.0, 0.0)):
    for rel, kw in spec:
        kw = dict(kw)
        c = kw.pop("center", center)
        load(rel, center=c, **kw)


ASSETS = {
    "grass":     [("tiles/base/hex_grass", {})],
    "dirt":      [("tiles/base/hex_grass", {}), ("buildings/neutral/building_dirt", {"scale": 0.80})],
    "dirt_b":    [("tiles/base/hex_grass", {}), ("buildings/neutral/building_dirt", {"scale": 0.80, "yaw": 60})],
    "dirt_c":    [("tiles/base/hex_grass", {}), ("buildings/neutral/building_dirt", {"scale": 0.80, "yaw": 180})],
    "dirt_d":    [("tiles/base/hex_grass", {}), ("buildings/neutral/building_dirt", {"scale": 0.80, "yaw": 300})],
    "tree_b":    [("tiles/base/hex_grass", {}), ("decoration/nature/trees_B_medium", {"scale": 0.9})],
    "tree_c":    [("tiles/base/hex_grass", {}), ("decoration/nature/trees_A_small", {"scale": 1.0})],
    "tree_d":    [("tiles/base/hex_grass", {}), ("decoration/nature/trees_B_large", {"scale": 0.8})],
    "windmill":  [("tiles/base/hex_grass", {}), ("buildings/green/building_windmill_green", {"scale": 1.1})],
    "lumbermill": [("tiles/base/hex_grass", {}), ("buildings/green/building_lumbermill_green", {"scale": 1.1})],
    "tavern":    [("tiles/base/hex_grass", {}), ("buildings/green/building_tavern_green", {"scale": 1.15})],
    "blacksmith": [("tiles/base/hex_grass", {}), ("buildings/green/building_blacksmith_green", {"scale": 1.15})],
    "stoneCave": [("tiles/base/hex_grass", {}), ("buildings/green/building_mine_green", {"scale": 0.85})],
    "farmWheat": [("tiles/base/hex_grass", {}), ("buildings/neutral/building_grain", {"scale": 0.74})],
    "tree":      [("tiles/base/hex_grass", {}), ("decoration/nature/trees_A_medium", {"scale": 0.9})],
    "tavernRich": [("tiles/base/hex_grass", {}), ("buildings/green/building_tavern_green", {"scale": 1.0}),
        ("decoration/props/barrel", {"center": (-0.62, -0.40), "scale": 1.3}),
        ("decoration/props/barrel", {"center": (-0.80, -0.12), "scale": 1.3, "yaw": 40}),
        ("decoration/props/crate_A_small", {"center": (-0.42, -0.66), "scale": 1.3, "yaw": 15}),
        ("decoration/props/sack", {"center": (0.55, -0.55), "scale": 1.4}),
        ("decoration/props/bucket_water", {"center": (0.30, -0.70), "scale": 1.4})],
    "diceTower": [("tiles/base/hex_grass", {}), ("buildings/green/building_tower_A_green", {"scale": 0.8})],
}


def render_layer(name, layer, out):
    """Katmanli render: layer=ground -> zemin+golge (obje kameraya gorunmez ama golge/yansima birakir),
    layer=top -> yalniz obje (zemin kameraya gorunmez ama isigi etkiler)."""
    S.begin(False, "kk_%s_%s" % (name, layer))
    compose([(r, dict(k)) for r, k in ASSETS[name]])
    roots = sorted([o for o in bpy.data.objects if o.name.startswith("kk_root")], key=lambda o: o.name)
    def desc(r):
        out_ = []
        st = [r]
        while st:
            x = st.pop()
            out_.append(x)
            st.extend(x.children)
        return out_
    hide = roots[1:] if layer == "ground" else roots[:1]
    for r in hide:
        for o in desc(r):
            o.visible_camera = False
    os.makedirs(os.path.dirname(out), exist_ok=True)
    S.render_to(out)


def render_asset(name, out, yaw_all=0.0):
    S.begin(False, "kk_" + name)
    spec = [(r, dict(k, yaw=k.get("yaw", 0.0) + yaw_all)) for r, k in ASSETS[name]]
    compose(spec)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    S.render_to(out)


if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(ASSETS)
    layer = os.environ.get("LAYER")
    for n in which:
        if layer:
            render_layer(n, layer, os.path.join(S.ROOT, "art", "out", "kk_%s_%s%s.png" % (n, layer, "_hi" if S.HI > 1 else "")))
        else:
            render_asset(n, os.path.join(S.ROOT, "art", "out", ("kk_%s_hi.png" if S.HI > 1 else "kk_%s.png") % n))

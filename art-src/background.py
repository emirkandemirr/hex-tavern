"""Menu arka plani: low-poly daglar/tepeler, gun batimi gokyuzu. blender -b -P art-src/background.py -> art/out/bg_lowpoly.png (1792x980)"""
import math
import os
import random
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stylelock as S  # noqa: E402
import kaykit as K  # noqa: E402

W, H = 1792, 980
OUT = os.path.join(S.ROOT, "art", "out", "bg_lowpoly.png")
ROWS = [  # (y, olcek, parcalar, aralik carpani)
    (80, 8.0, ["decoration/nature/mountain_A_grass_trees", "decoration/nature/mountain_B_grass_trees", "decoration/nature/mountain_C_grass_trees"], 0.9),
    (48, 4.5, ["decoration/nature/mountain_B_grass_trees", "decoration/nature/hills_A_trees", "decoration/nature/mountain_C_grass_trees"], 1.2),
    (24, 2.4, ["decoration/nature/hills_B_trees", "decoration/nature/hills_A_trees", "decoration/nature/hills_C_trees"], 1.8),
]


def sky(scene):
    w = bpy.data.worlds.new("Sky")
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes["Background"]
    ts = nt.nodes.new("ShaderNodeTexSky")
    ts.sky_type = "MULTIPLE_SCATTERING"
    ts.sun_elevation = math.radians(7)
    ts.sun_rotation = math.radians(0)
    ts.air_density = 1.6
    nt.links.new(ts.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 0.1
    scene.world = w


def run(out=OUT):
    scene = S.begin(False, "Asset_bg")
    S.make_materials()
    random.seed(7)
    for y, sc, names, gap in ROWS:
        x = -60.0
        while x < 60.0:
            K.load(random.choice(names), center=(x, y + random.uniform(-2, 2)), yaw=random.choice([0, 60, 120, 180, 240, 300]), scale=sc * random.uniform(0.9, 1.15))
            x += 1.75 * sc * gap * random.uniform(0.85, 1.1)
    # zemin
    bpy.ops.mesh.primitive_plane_add(size=300, location=(0, 40, -0.05))
    g = bpy.context.object
    m = bpy.data.materials.new("ground"); m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = S.hex_to_linear("#6F9A2B")
    g.data.materials.append(m)
    S.setup_light(scene)
    sky(scene)
    sun = [o for o in scene.objects if o.type == "LIGHT"][0]
    sun.rotation_euler = (math.radians(68), 0, math.radians(-55))
    sun.data.energy = 3.2
    sun.data.color = (1.0, 0.82, 0.6)
    cam_d = bpy.data.cameras.new("cam"); cam_d.lens = 32
    cam = bpy.data.objects.new("cam", cam_d); scene.collection.objects.link(cam)
    cam.location = (0, -6, 3.0); cam.rotation_euler = (math.radians(89), 0, 0)
    cam_d.dof.use_dof = True
    cam_d.dof.focus_distance = 5.0
    cam_d.dof.aperture_fstop = 2.0
    scene.camera = cam
    scene.render.resolution_x, scene.render.resolution_y = W, H
    S.setup_render(scene, out)
    scene.render.film_transparent = False
    scene.cycles.samples = 48
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    run()

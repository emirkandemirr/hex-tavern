"""Önizleme: blender -b -P art-src/kit/preview.py -- <çıktı.png> model1 model2 ...  (oyun kamerası açısı ve ışığı)"""
import bpy, sys, os, math
from mathutils import Vector
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
a = sys.argv[sys.argv.index("--") + 1:]; out, names = os.path.abspath(a[0]), a[1:]
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
cols = min(4, len(names)); rows = math.ceil(len(names) / cols); SX, SY = 2.3, 3.0
for i, n in enumerate(names):
    p = next(p for p in (os.path.join(ROOT, d, n + ".glb") for d in ("Assets/Models", "hextavern_test_set")) if os.path.exists(p))
    before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=p)
    for o in set(bpy.data.objects) - before:
        if o.parent is None: o.location += Vector((i % cols * SX, -(i // cols) * SY, 0))
bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -.43)); g = bpy.context.object
m = bpy.data.materials.new("g"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs[0].default_value = (.35, .33, .42, 1); g.data.materials.append(m)
t = math.radians(43.35); c = bpy.data.cameras.new("c"); c.type = "ORTHO"
W, H = 480 * cols, 480 * rows; c.ortho_scale = max(SX * cols, SY * math.cos(t) * rows * W / H) * 1.05
co = bpy.data.objects.new("c", c); sc.collection.objects.link(co); co.rotation_euler = (t, 0, 0)
co.location = Vector(((cols - 1) * SX / 2, -(rows - 1) * SY / 2, .35)) + Vector((0, -math.sin(t), math.cos(t))) * 40; sc.camera = co
l = bpy.data.lights.new("s", "SUN"); l.energy = 3.2; l.color = (1, .89, .72); l.angle = .05
lo = bpy.data.objects.new("s", l); lo.rotation_euler = (math.radians(50), 0, math.radians(-38)); sc.collection.objects.link(lo)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; b = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND"); b.inputs[0].default_value = (.62, .62, .86, 1); b.inputs[1].default_value = .7
sc.render.engine = "CYCLES"; sc.cycles.samples = 24; sc.cycles.use_denoising = True; sc.view_settings.view_transform = "Standard"
sc.render.resolution_x, sc.render.resolution_y, sc.render.filepath = W, H, out
bpy.ops.render.render(write_still=True)

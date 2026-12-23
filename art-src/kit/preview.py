"""Önizleme: blender -b -P art-src/kit/preview.py -- [--petek] <çıktı.png> model1 model2 ...
Model adı yerine .glb yolu da verilebilir. Oyun kamerası açısı ve ışığı. Kadraj modellerin gerçek boyuna göre kurulur, uzun bina kesilmez.
--petek: modelleri bitişik altıgenlere, her birini 60 derece adımla döndürerek dizer (zemin uyumu için)."""
import bpy, sys, os, math
from mathutils import Vector
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
a = sys.argv[sys.argv.index("--") + 1:]; petek = "--petek" in a; a = [x for x in a if x != "--petek"]
out, names = os.path.abspath(a[0]), a[1:]
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
t = math.radians(43.35); UP = Vector((0, math.cos(t), math.sin(t)))
cols = min(5 if petek else 4, len(names)); GAP = .25
def span(objs):
    """Ekran düzleminde (sağ, yukarı) en küçük ve en büyük değerler"""
    bpy.context.view_layer.update()
    q = [o.matrix_world @ v.co for o in objs if o.type == "MESH" for v in o.data.vertices]
    return min(p.x for p in q), max(p.x for p in q), min(p.dot(UP) for p in q), max(p.dot(UP) for p in q)
items = []
for i, n in enumerate(names):
    p = n if n.endswith(".glb") else next(p for p in (os.path.join(ROOT, d, n + ".glb") for d in ("Assets/Models", "hextavern_test_set")) if os.path.exists(p))
    before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=p)
    new = [o for o in bpy.data.objects if o not in before]; pivot = bpy.data.objects.new("p", None); sc.collection.objects.link(pivot)
    for o in new:
        if o.parent is None: o.parent = pivot
    items.append((pivot, new))
if petek:
    for i, (pv, _) in enumerate(items):
        r, k = i // cols, i % cols
        pv.location = (1.732 * (k + .5 * (r % 2)), -1.5 * r, 0); pv.rotation_euler = (0, 0, math.radians(60 * i))
else:
    S = [span(o) for _, o in items]; cw = max(s[1] - s[0] for s in S) + GAP; ch = max(s[3] - s[2] for s in S) + GAP
    for i, ((pv, _), s) in enumerate(zip(items, S)):
        pv.location = (i % cols * cw - (s[0] + s[1]) / 2, -(i // cols) * ch / math.cos(t), 0)
u0, u1, v0, v1 = span([o for _, new in items for o in new]); u0 -= .2; u1 += .2; v0 -= .2; v1 += .2
bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -.43)); g = bpy.context.object
m = bpy.data.materials.new("g"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs[0].default_value = (.35, .33, .42, 1); g.data.materials.append(m)
px = min(480 * cols / (u1 - u0) * 1.2, 2400 / max(u1 - u0, v1 - v0)); W, H = round((u1 - u0) * px), round((v1 - v0) * px)
c = bpy.data.cameras.new("c"); c.type = "ORTHO"; c.ortho_scale = max(u1 - u0, v1 - v0)
co = bpy.data.objects.new("c", c); sc.collection.objects.link(co); co.rotation_euler = (t, 0, 0)
co.location = Vector(((u0 + u1) / 2, 0, 0)) + UP * (v0 + v1) / 2 + Vector((0, -math.sin(t), math.cos(t))) * 60; sc.camera = co
l = bpy.data.lights.new("s", "SUN"); l.energy = 3.2; l.color = (1, .89, .72); l.angle = .05
lo = bpy.data.objects.new("s", l); lo.rotation_euler = (math.radians(50), 0, math.radians(-38)); sc.collection.objects.link(lo)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; b = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND"); b.inputs[0].default_value = (.62, .62, .86, 1); b.inputs[1].default_value = .7
sc.render.engine = "CYCLES"; sc.cycles.samples = 24; sc.cycles.use_denoising = True; sc.view_settings.view_transform = "Standard"
sc.render.resolution_x, sc.render.resolution_y, sc.render.filepath = W, H, out
bpy.ops.render.render(write_still=True)

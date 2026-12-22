"""Oyun arka planı: kit parçalarından low-poly manzara, puslu ve düşük kontrast.
blender -b -P art-src/kit/background.py [-- çıktı.png]   -> Assets/Art/UI/bg_kit.png (1792x980)
Harita ortada ve solda durduğu için detay kenarlarda, orta alan boş çayır. Malzeme yalnız HT_Palette;
gökyüzü ve pus dünya rengidir (pus, derinlik render'ı ile sonradan karıştırılır)."""
import math, os, random, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
from mathutils import Vector, noise
from kit import B, OUT, ROOT, to_object

W, H = 1792, 980
DST = os.path.join(ROOT, "Assets", "Art", "UI", "bg_kit.png")
rnd = random.Random(12)
HORIZON, ZENITH = (.80, .81, .78), (.60, .68, .75)          # sRGB
SAT, CONTRAST, PIVOT = .82, .82, .50                       # haritayla yarışmasın
lin = lambda c: tuple(((v + .055) / 1.055) ** 2.4 for v in c)

def ground_z(x, y):
    """Orta düz, kenarlara doğru hafif yükselen çayır"""
    e = max(0, abs(x) / (12 + y * .42) - .55)
    return noise.noise(Vector((x * .06, y * .06, 3))) * .5 * min(1, e * 3) + e * e * 5

def ground():
    b = B(); xs = [i * 3.2 for i in range(-55, 56)]; ys = [-4 + j * 3.2 for j in range(62)]; n = len(xs)
    V = [(x + rnd.uniform(-.9, .9), y + rnd.uniform(-.9, .9), 0) for y in ys for x in xs]; V = [(x, y, ground_z(x, y)) for x, y, _ in V]
    F, C = [], []
    for j in range(len(ys) - 1):
        for i in range(n - 1):
            a = j * n + i; edge = abs(xs[i]) > 10 + ys[j] * .42
            for f in ((a, a + 1, a + n + 1), (a, a + n + 1, a + n)): F.append(f); C.append(rnd.choice(["grass2+", "grass2+", "grass2+", "grass2"] if edge else ["grass2+"]))
    return b.add(V, F, C)

def terrace(b, x, y, r, h, levels, seed):
    """Altıgen kaya basamakları: taş gövde, çim kapak. Üst yüzlerin (merkez, yarıçap, z) listesini verir."""
    q = random.Random(seed); z = ground_z(x, y) - .6; out = []
    for i in range(levels):
        hh = h * q.uniform(.8, 1.2) + (.6 if i == 0 else 0); ph = q.uniform(0, 1)
        b.frustum((x, y, z), r * 1.05, r * .97, hh, "stone" if i % 2 else "stone-", n=6, phase=ph)
        b.frustum((x, y, z + hh - .02), r * 1.02, r * .95, h * .13, "leaf2-", n=6, top="grass2+", phase=ph)
        z += hh + h * .11; out.append((x, y, r * .95, z, r * .55))
        r *= q.uniform(.58, .70); x += q.uniform(-.3, .3) * r; y += q.uniform(.15, .45) * r
    return out

def mountains(b):
    for i in range(19):
        x = -170 + i * 19 + rnd.uniform(-5, 5); k = .55 + .45 * min(1, abs(x) / 95)      # ortada alçak
        h, r, y = rnd.uniform(25, 37) * k, rnd.uniform(17, 25), rnd.uniform(168, 188)
        n = 7; ph = rnd.uniform(0, 1); rings = [(0, 1.0), (.45, .58), (.74, .27)]; V = []
        for t, s in rings: V += [(x + math.cos(ph + j * math.tau / n) * r * s * rnd.uniform(.86, 1.12), y + math.sin(ph + j * math.tau / n) * r * s, h * t * rnd.uniform(.92, 1.08) - 1) for j in range(n)]
        V.append((x + rnd.uniform(-2, 2), y, h)); F = [tuple(reversed(range(n)))]; C = ["stone2"]
        for s in range(2):
            for j in range(n): F.append((s*n+j, s*n+(j+1)%n, (s+1)*n+(j+1)%n, (s+1)*n+j)); C.append(("grass2-", "stone2+")[s])
        for j in range(n): F.append((2*n+j, 2*n+(j+1)%n, 3*n)); C.append("cream")
        b.add(V, F, C)

def build():
    b = B(); mountains(b); spots = []
    for i in range(22):                                          # uzak tepeler
        x = -120 + i * 11.5 + rnd.uniform(-4, 4); y = rnd.uniform(84, 135); k = .55 + .6 * min(1, abs(x) / 70)
        r = rnd.uniform(11, 17); h = rnd.uniform(5, 9) * k
        b.blob((x, y, -.5), r, "grass2", seed=i, jitter=.07, sub=1, squash=(1.25, .8, h / r), colors=["grass2", "grass2-", "leaf-"])
        for _ in range(int(3 + 9 * min(1, abs(x) / 60))):        # yamaç ormanı
            a, d = rnd.uniform(math.pi, math.tau), rnd.uniform(.15, .8); zz = h * math.sqrt(max(0, 1 - d * d)) * .93 - .7
            spots.append((x + math.cos(a) * r * 1.2 * d, y + math.sin(a) * r * .76 * d, zz, rnd.uniform(2.6, 3.8)))
    T = []
    for t in ((19.5, 33, 5.2, 3.2, 3, 1), (29, 40, 6.5, 4.4, 4, 2), (13.8, 41, 3.2, 1.5, 2, 3), (22.5, 24.5, 3.0, 1.5, 2, 4), (37, 54, 8, 5, 3, 5),
              (-20.5, 34, 5.0, 2.9, 3, 6), (-30, 43, 6.5, 4.2, 4, 7), (-14.6, 42, 3.0, 1.4, 2, 8), (-40, 58, 8, 5, 3, 9), (21, 60, 5, 2.6, 2, 10), (-22, 63, 5, 2.4, 2, 11)):
        T += terrace(b, *t)
    for x, y, r, z, inner in T:
        for _ in range(3):
            a = rnd.uniform(0, math.tau); d = rnd.uniform(inner * 1.15, r * .84) if inner < r * .8 else 0
            if math.sin(a) < .55: spots.append((x + math.cos(a) * d, y + math.sin(a) * d, z - .05, rnd.uniform(1.5, 2.3) * (1.0 if r > 2 else .8)))
    for _ in range(700):                                         # kenar ormanı, ortada açıklık
        y = rnd.uniform(26, 80); half = (y + 4) * .53; x = rnd.uniform(-1.08, 1.08) * half; e = abs(x) / half   # e: kadrajın kenarına oran
        if e < .52 or rnd.random() > (e - .48) * 1.3 or any(math.hypot(x - t[0], y - t[1]) < t[2] + 1.2 for t in T): continue
        spots.append((x, y, ground_z(x, y) - .1, rnd.uniform(1.9, 3.0)))
    for _ in range(26):                                          # kaya kümeleri
        s = rnd.choice((-1, 1)); y = rnd.uniform(17, 40); x = s * (y + 4) * .53 * rnd.uniform(.62, .98); r = rnd.uniform(.25, .8)
        b.blob((x, y, ground_z(x, y) + r * .25), r, "stone", seed=rnd.randrange(999), jitter=.16, sub=0, squash=(1.2, 1, .75), colors=["stone", "stone-", "stone+"])
    to_object("land", b); to_object("ground", ground())
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, "prop_tree.glb")); t = next(o for o in bpy.context.selected_objects if o.type == "MESH"); me = t.data
    bpy.data.objects.remove(t)
    for x, y, z, s in spots:
        o = bpy.data.objects.new("tree", me); o.location = (x, y, z); o.rotation_euler = (0, 0, rnd.uniform(0, 6.28)); o.scale = (s, s, s * rnd.uniform(1, 1.25)); bpy.context.scene.collection.objects.link(o)

def scene():
    sc = bpy.context.scene; c = bpy.data.cameras.new("c"); c.lens = 34; c.clip_end = 500
    o = bpy.data.objects.new("c", c); o.location = (0, -4, 8.5); o.rotation_euler = (math.radians(90 - 9.0), 0, 0); sc.collection.objects.link(o); sc.camera = o
    l = bpy.data.lights.new("s", "SUN"); l.energy, l.color, l.angle = 2.3, (1, .93, .82), .12
    s = bpy.data.objects.new("s", l); s.rotation_euler = (math.radians(48), 0, math.radians(-38)); sc.collection.objects.link(s)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (.66, .68, .82, 1); bg.inputs[1].default_value = .95
    r = sc.render; r.engine = "CYCLES"; sc.cycles.samples = 48; sc.cycles.use_denoising = True; sc.view_settings.view_transform = "Standard"
    r.resolution_x, r.resolution_y = W, H; r.film_transparent = True; r.image_settings.color_mode = "RGBA"

def render(path):
    bpy.context.scene.render.filepath = path; bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(path, check_existing=False); im.colorspace_settings.name = "Non-Color"
    return np.array(im.pixels[:], dtype=np.float32).reshape(H, W, 4)

def depth_material():
    """Yalnız ara render: kameraya uzaklık (0-220) gri olarak"""
    m = bpy.data.materials.new("ara_derinlik"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    cd, dv, em, ou = (nt.nodes.new(t) for t in ("ShaderNodeCameraData", "ShaderNodeMath", "ShaderNodeEmission", "ShaderNodeOutputMaterial"))
    dv.operation = "DIVIDE"; dv.inputs[1].default_value = 220
    nt.links.new(cd.outputs["View Distance"], dv.inputs[0]); nt.links.new(dv.outputs[0], em.inputs[0]); nt.links.new(em.outputs[0], ou.inputs[0]); return m

if __name__ == "__main__":
    out = os.path.abspath(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else DST
    bpy.ops.wm.read_factory_settings(use_empty=True); build(); scene(); sc = bpy.context.scene; tmp = tempfile.mkdtemp()
    a = render(os.path.join(tmp, "a.png"))
    bpy.context.view_layer.material_override = depth_material(); sc.view_settings.view_transform = "Raw"; sc.cycles.samples = 16
    d = render(os.path.join(tmp, "d.png"))[..., 0] * 220
    v = np.linspace(0, 1, H)[:, None, None]                      # 0 alt, 1 üst
    k = np.clip((v - .66) / .34, 0, 1) ** .8; sky = np.array(HORIZON) * (1 - k) + np.array(ZENITH) * k; sky = np.broadcast_to(sky, (H, W, 3))
    al = a[..., 3:]; rgb = a[..., :3]
    g = rgb @ np.array([.3, .59, .11]); rgb = g[..., None] + (rgb - g[..., None]) * SAT; rgb = PIVOT + (rgb - PIVOT) * CONTRAST
    f = (1 - np.exp(-np.clip(d - 14, 0, None) / 95))[..., None]; rgb = rgb * (1 - f) + np.array(HORIZON) * f
    rgb = rgb * al + sky * (1 - al); rgb += (np.random.default_rng(1).random((H, W, 1)) - .5) / 255        # bant oluşmasın
    px = np.concatenate([np.clip(rgb, 0, 1), np.ones((H, W, 1))], -1).astype(np.float32)
    im = bpy.data.images.new("o", W, H); im.colorspace_settings.name = "Non-Color"; im.pixels.foreach_set(px.ravel()); im.filepath_raw = out; im.file_format = "PNG"; im.save(); print("BG", out)

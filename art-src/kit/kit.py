"""HexTavern stüdyo kiti. Orijinal kit.py elimizde olmadığı için onaylı modellerin (hextavern_test_set)
palet, ölçü ve malzeme kurallarına göre yeniden yazıldı. Orijinal gelirse onunla karşılaştırılacak.

Eksenler (Blender): Z yukarı, ÖN = -Y (Godot'ta +Z). Hex sivri ucu +-Y'de, köşe yarıçapı 0.985, üst yüz z=0.
Kullanım:
    from kit import B, export
    b = B(); b.box((0,0,.2), (.4,.3,.4), "stone"); export({"building_x": b})
Renk: "ad" (orta ton), "ad+" açık, "ad-" koyu.
"""
import bpy, bmesh, math, os, random, sys
from mathutils import Vector, Matrix, Euler

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "Assets", "Models")
PALETTE = os.path.join(ROOT, "hextavern_test_set", "hextavern_palette.png")
# 64x12 palet: 16 sütun, 3 satır (üst açık, orta, alt koyu)
COLORS = ["grass", "grass2", "dirt", "dirt2", "wheat", "wheat2", "stone", "stone2",
          "plaster", "timber", "wood", "roof", "leaf", "leaf2", "cream", "glow"]
# Su ve üzüm: 16 sütun dolu. Modeller karenin ortasını (2. piksel) okur, ilk iki karenin en soldaki pikseli boştu: resim boyu ve eski modeller değişmez.
EDGE = {"water": .5 / 64, "grape": 4.5 / 64}
R = 0.985

def uv_of(c):
    tone = {"+": 0, "-": 2}.get(c[-1], 1)
    if c.rstrip("+-") in EDGE: return (EDGE[c.rstrip("+-")], 1 - (tone + .5) / 3)
    i = COLORS.index(c.rstrip("+-"))
    return ((i + .5) / 16, 1 - (tone + .5) / 3)

class B:
    """Yüzey biriktirici. Her parça kapalı bir kabuk olmalı ki yüzey yönü doğru hesaplansın."""
    def __init__(self):
        self.v, self.f, self.c = [], [], []

    def add(self, verts, faces, colors, m=None):
        o = len(self.v)
        self.v += [(m @ Vector(p)) if m else Vector(p) for p in verts]
        self.f += [[o + i for i in f] for f in faces]
        self.c += colors if isinstance(colors, list) else [colors] * len(faces)
        return self

    def merge(self, other, loc=(0, 0, 0), rz=0, s=1.0):
        return self.add(other.v, other.f, list(other.c), Matrix.LocRotScale(Vector(loc), Euler((0, 0, rz)), Vector((s, s, s))))

    def box(self, center, size, c, rot=(0, 0, 0), top=None):
        """top: üst yüz için ayrı renk"""
        x, y, z = (k / 2 for k in size)
        V = [(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]
        F = [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
        return self.add(V, F, [c, top or c, c, c, c, c], Matrix.LocRotScale(Vector(center), Euler(rot), None))

    def beam(self, a, b, w, c, d=None):
        """a'dan b'ye kare kesitli kiriş"""
        a, b = Vector(a), Vector(b); z = b - a
        q = z.to_track_quat("Z", "Y")
        d = d or w; x, y, L = w / 2, d / 2, z.length / 2
        V = [(-x,-y,-L),(x,-y,-L),(x,y,-L),(-x,y,-L),(-x,-y,L),(x,-y,L),(x,y,L),(-x,y,L)]
        F = [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
        return self.add(V, F, c, Matrix.LocRotScale((a + b) / 2, q, None))

    def frustum(self, base, r0, r1, h, c, n=8, top=None, rot=(0, 0, 0), phase=0.0):
        """Kesik koni; r1=0 koni. rot tabandan döndürür."""
        ring = lambda r, z: [(math.cos(phase + i * 2 * math.pi / n) * r, math.sin(phase + i * 2 * math.pi / n) * r, z) for i in range(n)]
        V = ring(r0, 0); F = [tuple(reversed(range(n)))]; C = [c]
        if r1 <= 1e-5:
            V.append((0, 0, h))
            for i in range(n): F.append((i, (i + 1) % n, n)); C.append(c)
        else:
            V += ring(r1, h)
            for i in range(n): F.append((i, (i + 1) % n, n + (i + 1) % n, n + i)); C.append(c)
            F.append(tuple(range(n, 2 * n))); C.append(top or c)
        return self.add(V, F, C, Matrix.LocRotScale(Vector(base), Euler(rot), None))

    def blob(self, center, r, c, seed=0, jitter=.12, sub=1, squash=(1, 1, 1), colors=None):
        """Yontulmuş ikosfer (kaya, taç, çuval). colors: rastgele ton listesi. sub=1: 80 üçgen, sub=0: 20"""
        rnd = random.Random(seed); bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub + 1 if sub else 1, radius=1)
        V = [Vector(v.co) * r * (1 + rnd.uniform(-jitter, jitter)) for v in bm.verts]
        V = [Vector((p.x * squash[0], p.y * squash[1], p.z * squash[2])) for p in V]
        F = [tuple(v.index for v in f.verts) for f in bm.faces]; bm.free()
        return self.add(V, F, [rnd.choice(colors) if colors else c for _ in F], Matrix.Translation(center))

    def gable(self, center, size, h, c, side=None, over=0.0, rz=0, thick=.05):
        """Beşik çatı: mahya X ekseninde. size=(uzunluk, derinlik), center=saçak hizası. side=alınlık rengi"""
        L, D = size; m = Matrix.LocRotScale(Vector(center), Euler((0, 0, rz)), None)
        x, y = L / 2, D / 2
        self.add([(-x,-y,0),(x,-y,0),(x,y,0),(-x,y,0),(-x,0,h),(x,0,h)],
                 [(3,2,1,0),(0,1,5,4),(2,3,4,5),(1,2,5),(3,0,4)], side or c, m)
        X = x + over; s = h / y; Y = y + over; z0 = -over * s
        for k in (1, -1):
            V = [(-X, -k*Y, z0), (X, -k*Y, z0), (X, 0, h), (-X, 0, h)]
            V += [(a, b, z + thick) for a, b, z in V]
            self.add(V, [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)], c, m)
        return self

    def hexslab(self, top="grass", side="grass", soil="dirt", rim=.12, bottom=-.42, r=R):
        """Standart hex plaka: üst yüz, çim kenarı, toprak altı (onaylı tile_* ölçüleri)"""
        for r0, z0, r1, z1, c, t in ((r * .944, bottom, r, -rim, soil, soil), (r, -rim, r, 0, side, top)):
            self.frustum((0, 0, z0), r0, r1, z1 - z0, c, n=6, top=t, phase=math.pi / 6)
        return self

    def tris(self):
        return sum(len(f) - 2 for f in self.f)

def _materials():
    img = bpy.data.images.get("hextavern_palette.png") or bpy.data.images.load(PALETTE)
    out = []
    for n in ("HT_Palette", "HT_Glow"):
        m = bpy.data.materials.get(n)
        if not m:
            m = bpy.data.materials.new(n); m.use_nodes = True
            nt = m.node_tree; p = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
            t = nt.nodes.new("ShaderNodeTexImage"); t.image = img; t.interpolation = "Closest"
            nt.links.new(t.outputs[0], p.inputs["Base Color"]); p.inputs["Roughness"].default_value = 1
            if n == "HT_Glow":
                nt.links.new(t.outputs[0], p.inputs["Emission Color"]); p.inputs["Emission Strength"].default_value = 1
        out.append(m)
    return out

def to_object(name, b, parent=None, loc=(0, 0, 0)):
    me = bpy.data.meshes.new(name); me.from_pydata(b.v, [], b.f)
    mats = _materials(); used_glow = any(c.startswith("glow") for c in b.c)
    me.materials.append(mats[0])
    if used_glow: me.materials.append(mats[1])
    uv = me.uv_layers.new(name="UVMap")
    for p, c in zip(me.polygons, b.c):
        p.use_smooth = False; p.material_index = 1 if c.startswith("glow") else 0
        for li in p.loop_indices: uv.data[li].uv = uv_of(c)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)      # tüm yüzeyler dışa baksın
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    o.location = loc
    if parent: o.parent = parent
    return o

def export(models):
    """models: {ad: B} veya {ad: (B, {alt_düğüm_adı: (B, konum)})}. Hareketli parça ayrı düğüm olur.
    İç içe düğüm: (B, konum, {alt_düğüm_adı: (B, konum[, ...])}); konumlar üst düğüme göredir."""
    def attach(parts, parent):
        n = 0
        for pn, (pb, loc, *sub) in parts.items():
            n += pb.tris() + attach(sub[0] if sub else {}, to_object(pn, pb, parent, loc))
        return n
    os.makedirs(OUT, exist_ok=True)
    for name, spec in models.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        body, parts = spec if isinstance(spec, tuple) else (spec, {})
        o = to_object(name, body)
        total = body.tris() + attach(parts, o)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB",
                                  export_yup=True, export_apply=True, export_animations=False)
        print("KIT", name, total, "üçgen")

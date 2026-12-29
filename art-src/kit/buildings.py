"""HexTavern binaları. blender -b -P art-src/kit/buildings.py [-- model ... --out klasör]   (argümansız: hepsi; klasör verilmezse Assets/Models)

Taverna gövdesi elle modellenmez: onaylı hextavern_test_set/building_tavern.glb okunur, yalnız eklenen
veya değişen parçalar burada kurulur. Dışa aktarmadan önce hiçbir üst/yan bakıştan görünmeyen yüzler atılır.
Renk eki "~": her yüzeye rastgele ton (onaylı modellerdeki kiremit/kiriş dokusu).
"""
import bpy, bmesh, math, os, random, sys
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import B, ROOT, OUT, to_object

T, RF, WD, ST, S2 = "timber~", "roof~", "wood~", "stone~", "stone2~"
PI = math.pi
# Sur bağlantısı (sehir.md 5: sur hücre kaplamaz, 4. ve 5. halka arasındaki hex kenarına kurulur). Oyun birimi: hücre köşe yarıçapı 1, kenar 1.
# building_gate bir kenarın yerine geçer: kökeni kenar ortası, kule merkezleri hex köşelerinde (+-kenar/2, 0), dış yüz -Y (Godot +Z).
# Sur parçası köşeden köşeye `kenar` boyunda, ekseni kenar çizgisinde olmalı; `kalin` ve `ust` aşılmazsa ucu kulenin (r .185-.20) içinde kaybolur.
SUR = dict(kenar=1.0, kalin=.18, govde=.34, ust=.45)

class K(B):
    rnd = random.Random(1)
    def add(self, verts, faces, colors, m=None):
        cs = colors if isinstance(colors, list) else [colors] * len(faces)
        return super().add(verts, faces, [c[:-1] + self.rnd.choice(["", "", "+", "-"]) if c[-1] == "~" else c for c in cs], m)

# ---------- ortak parçalar (yerel ön yüz -Y) ----------
def window(b, x, y, z, w=.22, h=.22, rz=0):
    k = K(); k.box((0, 0, 0), (w, .04, h), T); k.box((0, -.006, 0), (w - .06, .04, h - .06), "glow")
    k.box((0, 0, 0), (.02, .062, h - .06), T); k.box((0, 0, 0), (w - .06, .062, .02), T)
    b.merge(k, (x, y, z), rz)

def door(b, x, y, w=.28, h=.34, z=.03):
    b.box((x, y, z + h / 2), (w, .05, h), T); b.box((x, y - .012, z + h / 2 - .01), (w - .08, .05, h - .06), "wood")
    for s in (-1, 1): b.box((x + s * w * .17, y - .037, z + h / 2 - .01), (.008, .008, h - .06), T)
    b.box((x + w * .22, y - .042, z + h / 2 - .01), (.022, .015, .022), "wheat")
    b.box((x, y - .08, .034), (w + .06, .12, .068), "stone", top="stone+")

def lantern(b, x, y, z):
    """z: gövde ortası"""
    b.frustum((x, y, z + .035), .056, 0, .04, T, n=4, phase=PI / 4)
    b.box((x, y, z - .042), (.06, .06, .014), T); b.box((x, y, z), (.055, .055, .07), "glow+")

def lamp_post(b, x, y, h=.5, dx=.09):
    b.box((x, y, .02), (.09, .09, .04), ST); b.box((x, y, h / 2), (.036, .036, h), T)
    b.box((x + dx / 2, y, h - .02), (abs(dx) + .05, .03, .03), T); lantern(b, x + dx, y, h - .11)

def pennant(b, x, y, z, h, L):
    """Direkli üçgen flama, +X'e uçar"""
    b.box((x, y, z + h / 2), (.022, .022, h), T); t = z + h; f = L * .5; e = .007
    b.add([(x + (L if i == 1 else 0), y + sy, t - (0, f / 2, f)[i]) for sy in (-e, e) for i in range(3)],
          [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], "wheat+")

def barrel(b, x, y, z=0, r=.07, h=.14, water=False, n=8):
    for z0, r0, r1 in ((0, .8 * r, r), (h / 2, r, .8 * r)): b.frustum((x, y, z + z0), r0, r1, h / 2, WD, n=n, top="timber")
    for t in (.24, .76): b.frustum((x, y, z + h * t - .008), .94 * r, .94 * r, .016, "stone2-", n=n)
    if water: b.frustum((x, y, z + h - .01), .68 * r, .68 * r, .014, "stone+", n=n)

def tiled_gable(b, x, y, z, L, D, h, over=.07, cols=9, rows=5, rz=0, side="plaster", barge=True):
    """Onaylı tavernanın kiremit çatısı: levha + kabartma kiremit sıraları + mahya + alın tahtaları. Mahya yerel X'te."""
    k = K(); k.gable((0, 0, 0), (L, D), h, "roof", side=side, over=over, thick=.05)
    X, s = L / 2 + over, h / (D / 2); Y = D / 2 + over; a = math.atan(s); w = 2 * X / cols; run = Y / rows
    for sg in (-1, 1):
        for r in range(rows - 1 if rows > 2 else rows):
            yy = Y - (r + .5) * run
            for i in range(cols):
                k.box((-X + (i + .5) * w, sg * yy, h - yy * s + .05 + .006), (w * .96, run / math.cos(a) * .97, .03), RF, rot=(-sg * (a - .09), 0, 0))
    k.box((0, 0, h + .065), (2 * X + .02, .06, .045), T)
    if barge:
        for e in (-1, 1):
            for sg in (-1, 1): k.beam((e * X, sg * (Y + .01), h - (Y + .01) * s + .025), (e * X, 0, h + .03), .04 + .006 * sg, T, .075)
    b.merge(k, (x, y, z), rz)

def relief(b, x0, x1, y, z0, z1, n, rz=0, at=(0, 0)):
    """Duvarda kabartma taşlar; yerel -Y yüzünde"""
    k = K()
    for _ in range(n):
        w = k.rnd.uniform(.07, .11)
        k.box((k.rnd.uniform(x0 + w / 2, x1 - w / 2), y, k.rnd.uniform(z0 + .03, z1 - .03)), (w, k.rnd.uniform(.018, .03), .05), ST)
    b.merge(k, (*at, 0), rz)

def chimney(b, x, y, z0, z1, w, d):
    b.box((x, y, (z0 + z1) / 2), (w, d, z1 - z0), "stone")
    b.box((x, y, z1 + .02), (w + .05, d + .05, .05), S2); b.box((x, y, z1 + .05), (w * .6, d * .6, .06), "timber-")
    n = int((z1 - z0) / .075)
    for i in range(n):
        for px, py, rz in ((0, -d / 2, 0), (w / 2 * (1 if x > 0 else -1), 0, 1)):
            q = (w if not rz else d); u = b.rnd.uniform(-.25, .25) * q; z = z0 + (i + .5) * (z1 - z0) / n
            b.box((x + px + (0 if rz else u), y + py + (u if rz else 0), z), (.02, .07, .042) if rz else (.07, .02, .042), ST)

def die(b, c, s, rot, body, pip, vals=(5, 3, 2, 6, 4, 1), n=6):
    """Pahlı zar. vals: üst, ön(-Y), sağ(+X), arka, sol, alt"""
    m = Matrix.LocRotScale(Vector(c), __import__("mathutils").Euler(rot), None); a, e = s / 2, s / 2 * .8
    bm = bmesh.new()
    for i in range(3):
        for sg in range(8):
            p = [e * (1 if sg >> j & 1 else -1) for j in range(3)]; p[i] *= a / e; bm.verts.new(p)
    bmesh.ops.convex_hull(bm, input=bm.verts); bmesh.ops.dissolve_limit(bm, angle_limit=.01, verts=bm.verts, edges=bm.edges)
    bm.verts.index_update(); b.add([v.co.copy() for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], body, m); bm.free()
    g = s * .25; P = {1: [(0, 0)], 2: [(-g, -g), (g, g)], 3: [(-g, -g), (0, 0), (g, g)], 4: [(-g, -g), (g, g), (-g, g), (g, -g)]}
    P[0] = []; P[5] = P[4] + [(0, 0)]; P[6] = P[4] + [(-g, 0), (g, 0)]
    face = [Matrix(), Matrix.Rotation(PI / 2, 4, "X"), Matrix.Rotation(PI / 2, 4, "Y"), Matrix.Rotation(-PI / 2, 4, "X"), Matrix.Rotation(-PI / 2, 4, "Y"), Matrix.Rotation(PI, 4, "X")]
    for fm, v in zip(face, vals):
        for px, py in P[v]:
            k = B(); k.frustum((px, py, a - .01), s * .105, s * .105, .01 + s * .025, pip, n=n); b.add(k.v, k.f, k.c, m @ fm)

# ---------- onaylı taverna ----------
def approved_tavern():
    """Onaylı modelin kapalı parçaları: [(B, min, max)]"""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "hextavern_test_set", "building_tavern.glb"))
    o = next(o for o in bpy.data.objects if o.type == "MESH"); bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); uv = bm.loops.layers.uv[0]; seen, out = set(), []
    for f0 in bm.faces:
        if f0 in seen: continue
        st, fs = [f0], []; seen.add(f0)
        while st:
            f = st.pop(); fs.append(f)
            for v in f.verts:
                for g in v.link_faces:
                    if g not in seen: seen.add(g); st.append(g)
        vs = list({v for f in fs for v in f.verts}); ix = {v: i for i, v in enumerate(vs)}; k = B()
        def col(f):
            u = f.loops[0][uv].uv; return kit.COLORS[int(u.x * 16)] + "+ -"[int((1 - u.y) * 3)].strip()
        k.add([v.co.copy() for v in vs], [[ix[v] for v in f.verts] for f in fs], [col(f) for f in fs])
        out.append((k, *[Vector([fn(v.co[i] for v in vs) for i in range(3)]) for fn in (min, max)]))
    bm.free(); return out

def inside(p, x=(-9, 9), y=(-9, 9), z=(-9, 9)):
    return all(p[1][i] >= r[0] - 1e-3 and p[2][i] <= r[1] + 1e-3 for i, r in enumerate((x, y, z)))

def tavern_base(drop=()):
    b = K(); parts = approved_tavern()
    for p in parts:
        if inside(p, x=(-.6, -.24), y=(-.7, -.56)) or any(inside(p, **d) for d in drop): continue
        step = inside(p, x=(-.18, .18), y=(-.47, -.31), z=(-.01, .065))           # basamak kaideyle çakışıyordu: 4 mm yukarı
        stone = inside(p, x=(.16, .245), y=(-.32, -.28), z=(.115, .175))          # iki kabartma taş çakışıyordu: 4 mm öne
        b.merge(p[0], (0, -.004 if stone else 0, .004 if step else 0))
    sign(b); return b, parts

def sign(b):
    """Tabela: koyu yuvarlak pano üstünde iri, köpüklü bira kupası"""
    y, cx, cz = -.585, -.375, .235
    b.box((-.20, y, .02), (.09, .09, .04), ST); b.box((-.20, y, .24), (.042, .042, .48), T)
    b.box((-.345, y, .435), (.33, .04, .04), T)
    for x in (cx - .08, cx + .08): b.box((x, y, .40), (.012, .012, .05), "stone2")
    b.box((cx, y + .012, cz), (.27, .028, .30), "timber-"); b.box((cx, y + .008, cz), (.235, .028, .265), "timber-")
    # kupa: panodan öne çıkan yarım fıçı
    b.frustum((cx + .025, y - .015, cz - .115), .082, .074, .15, "wheat", n=8, phase=PI / 8)
    for zz in (-.10, .0): b.frustum((cx + .02, y - .015, cz + zz), .086, .084, .018, "wheat-", n=8, phase=PI / 8)
    for (px, pz, r) in ((-.052, .052, .048), (.02, .066, .06), (.085, .05, .046)):
        b.blob((cx + .02 + px - .015, y - .02, cz + pz), r, "plaster+", seed=3, sub=0, jitter=.05, squash=(1, 1.1, .8))
    hx = cx - .07
    for p, q, t in (((hx + .02, .012), (hx - .045, .012), .026), ((hx - .045, .027), (hx - .045, -.087), .032), ((hx - .045, -.072), (hx + .02, -.072), .026)):
        b.beam((p[0], y - .025, cz + p[1]), (q[0], y - .025, cz + q[1]), t, "wheat")

def tavern(): return tavern_base()[0]

def tavern_l2(l3=False):
    drop = [dict(x=(.2, .56), y=(-.52, -.355), z=(0, .15)),                 # bank: yerine kanat geldi
            dict(x=(.14, .24), y=(-.4, -.3), z=(.27, .42)),                 # sağ fener kanada taşındı
            dict(x=(.21, .45), y=(-.43, -.26), z=(.1, .7)),                 # kanadın içinde kalan pencereler
            dict(x=(-.55, -.47), y=(-.07, .19), z=(.12, .36))]              # sol yan pencere: yerine baca
    b, parts = tavern_base(drop)
    # sağ ön kanat: alınlığı öne bakan iki katlı çıkma
    x0, x1, y0, y1 = .2, .53, -.5, -.28; xc, w = (x0 + x1) / 2, x1 - x0; yc, d = (y0 + y1) / 2, y1 - y0
    b.box((xc, yc - .01, .033), (w + .05, d + .03, .066), S2); b.box((xc, yc, .22), (w, d, .34), "stone")
    b.box((xc, yc - .01, .385), (w + .06, d + .06, .05), T); b.box((xc, yc - .005, .57), (w + .02, d + .02, .32), "plaster")
    b.box((xc, yc - .01, .715), (w + .05, d + .05, .04), T)
    for x in (x0, x1): b.box((x, y0 - .015, .55), (.04, .04, .33), T)
    relief(b, x0, x1, y0 - .005, .07, .36, 5)
    tiled_gable(b, xc, y0 + .19, .73, .40, w + .03, .27, over=.06, cols=4, rows=3, rz=PI / 2)
    window(b, xc, y0 - .005, .22, .23, .22); window(b, xc, y0 - .02, .56, .2, .22)
    window(b, xc, y0 - .015, .82, .11, .11)
    window(b, x1 + .01, yc, .56, .15, .2, PI / 2)
    b.box((xc, y0 - .055, .435), (.2, .06, .05), WD)
    for i, c in enumerate(("roof", "leaf", "wheat", "leaf")): b.blob((xc - .072 + i * .048, y0 - .055, .475), .026, c, seed=i, sub=0)
    lantern(b, .165, -.40, .335)
    # ikinci çatı penceresi: onaylının küçük kopyası
    k = B()
    for p in parts:
        if inside(p, x=(-.23, .23), y=(-.37, .09), z=(.755, 1.25)) and p[2].x - p[1].x < .5 and not any(c.startswith("roof") for c in p[0].c[:1]) or inside(p, x=(-.225, .225), y=(-.37, .09), z=(.98, 1.25)) and len(p[0].f) == 20: k.merge(p[0])
    b.merge(k, (-.415, -.045, .115), s=.85)
    # ikinci baca: sol yan duvarda yerden yükselen
    b.box((-.62, .06, .03), (.2, .32, .06), S2); b.box((-.625, .06, .3), (.15, .26, .52), "stone")
    relief(b, -.13, .13, -.075, .08, .54, 5, -PI / 2, (-.625, .06)); relief(b, -.075, .075, -.13, .08, .54, 4, 0, (-.625, .06))
    chimney(b, -.625, .06, .5, 1.6, .14, .17)
    if l3:
        # kule: çatının sol arkasından çıkar
        tx, ty, w = -.21, .19, .34
        b.box((tx, ty, 1.2), (w, w, .8), "plaster")
        b.box((tx, ty, 1.27), (w + .04, w + .04, .04), T); b.box((tx, ty, 1.62), (w + .07, w + .07, .05), T)
        for sx in (-1, 1):
            for sy in (-1, 1): b.box((tx + sx * w / 2, ty + sy * w / 2, 1.23), (.045, .045, .78), T)
        window(b, tx, ty - w / 2 - .01, 1.45, .2, .24)
        for s in (-1, 1): window(b, tx + s * (w / 2 + .01), ty, 1.45, .2, .24, s * PI / 2)
        z, r = 1.64, .31
        for i in range(4):                                                    # kademeli kiremit külah
            r1 = .31 * (1 - (i + 1) / 4); b.frustum((tx, ty, z), r + .012, max(r1, .012), .115, RF, n=8, phase=PI / 8); z += .11; r = r1
        b.blob((tx, ty, z + .02), .035, "wheat", sub=0)
        pennant(b, tx, ty, z, .32, .3)
        lamp_post(b, .61, -.38, .5, .07); lamp_post(b, -.60, -.40, .5, .085)
        pennant(b, xc, y0 - .03, 1.05, .2, .17)
    return b

def tavern_l3(): return tavern_l2(True)

# ---------- yeni binalar ----------
def blacksmith():
    b = K()
    # alçak taş dükkân
    b.box((-.05, .17, .03), (1.06, .62, .06), S2); b.box((-.05, .17, .24), (.98, .54, .38), "stone")
    b.box((-.05, .17, .43), (1.04, .60, .05), T)
    relief(b, -.53, .2, -.105, .08, .4, 12); relief(b, -.25, .25, -.495, .08, .4, 5, -PI / 2, (-.05, .17))
    tiled_gable(b, -.05, .17, .45, .98, .54, .36, over=.08, cols=8, rows=4, side="plaster")
    door(b, 0, -.11, .26, .36); window(b, -.33, -.105, .25, .24, .2)
    window(b, -.545, .17, .24, .2, .2, -PI / 2)
    # ocak kütlesi ve geniş baca
    fx, fy = .38, -.14
    b.box((fx, fy - .02, .036), (.46, .50, .072), S2)
    b.box((fx - .165, fy, .25), (.09, .40, .40), "stone"); b.box((fx + .165, fy, .25), (.09, .40, .40), "stone")   # yanaklar
    b.box((fx, fy + .12, .25), (.25, .16, .40), "stone-"); b.box((fx, fy + .01, .09), (.25, .38, .10), "stone")
    b.box((fx, fy + .02, .28), (.238, .05, .30), "glow")                                                              # ocağın kor arkası
    for i, (px, py, r) in enumerate(((-.07, -.07, .05), (.0, -.11, .055), (.075, -.07, .05), (.03, -.03, .05), (-.04, -.02, .045))):
        b.blob((fx + px, fy + py, .155), r * 1.15, "glow", seed=i, sub=0, squash=(1, 1, .7), colors=["glow", "glow-", "timber-"])
    b.box((fx, fy - .185, .47), (.46, .07, .08), T)                                                                   # lento
    b.frustum((fx, fy, .45), .325, .235, .28, "stone", n=4, phase=PI / 4)                                             # davlumbaz
    b.box((fx, fy, 1.05), (.33, .33, .7), "stone")
    for i in range(8):
        z = .75 + i * .082
        for u in ((-.09, .07) if i % 2 else (-.03,)):
            b.box((fx + u + b.rnd.uniform(-.02, .02), fy - .165, z), (.1, .022, .05), ST)
            b.box((fx - .165, fy + u, z), (.022, .1, .05), ST); b.box((fx + .165, fy + u, z), (.022, .1, .05), ST)
    b.box((fx, fy, 1.10), (.37, .37, .045), S2); b.box((fx, fy, 1.42), (.41, .41, .07), S2)
    b.box((fx, fy, 1.47), (.33, .33, .05), S2); b.box((fx, fy, 1.485), (.22, .22, .035), "timber-")
    for i, s in enumerate((-1, 1)): b.box((fx + s * .165, fy - .205, .22), (.07, .02, .05), ST); b.box((fx + s * .165, fy - .205, .34), (.06, .02, .05), ST)
    # örs, kütük üstünde
    ax, ay = -.32, -.40
    b.frustum((ax, ay, 0), .1, .09, .15, WD, n=8, top="wood+")
    b.box((ax, ay, .165), (.13, .1, .03), "stone2-"); b.box((ax, ay, .2), (.08, .06, .05), "stone2-")
    b.box((ax + .01, ay, .25), (.2, .1, .06), "stone2", top="stone2+"); b.frustum((ax - .09, ay, .25), .045, 0, .13, "stone2+", n=6, rot=(0, -PI / 2, 0))
    b.beam((ax + .02, ay - .02, .29), (ax + .12, ay + .03, .33), .02, "wood+"); b.box((ax + .02, ay - .02, .295), (.045, .075, .04), "stone2-")
    # su fıçısı, kılıç ve nal
    barrel(b, -.56, -.20, 0, .095, .21, water=True)
    b.box((0, -.155, .455), (.2, .03, .17), "timber-")
    k = B(); pts = [(.05 * math.cos(t), .055 * math.sin(t)) for t in [math.radians(a) for a in (-55, -10, 40, 90, 140, 190, 235)]]
    for p, q in zip(pts, pts[1:]): k.beam((p[0], 0, p[1]), (q[0], 0, q[1]), .024, "stone+")
    b.merge(k, (0, -.18, .455)); lantern(b, -.17, -.17, .33)
    return b

def lumbermill():
    b = K(); hw, y0, y1, ze, h = .33, -.14, .5, .66, .42
    b.box((0, .17, .025), (.76, .74, .05), S2)
    for i in range(7): b.box((-.30 + i * .10, .17, .055), (.094, .70, .03), WD)
    # açık ön; arkada ve yan arkada tahta duvar
    b.box((0, y1 - .03, .36), (.66, .04, .6), "timber-")
    for i in range(7): b.box((-.28 + i * .093, y1 - .055, .36), (.085, .02, .6), "wood-")
    for s in (-1, 1):
        b.box((s * hw, .32, .2), (.03, .34, .06), WD); b.box((s * hw, .32, .36), (.03, .34, .06), WD)
        for y in (y0, .15, y1 - .03): b.box((s * hw, y, .36), (.055, .055, .6), T)
        b.box((s * hw, .17, ze - .01), (.06, .74, .05), T)
        b.beam((s * hw, y0, .46), (s * .2, y0, .66), .035, T)
        b.beam((s * (hw + .02), y0, ze), (0, y0, ze + h), .05 + .005 * s, T)
    b.box((0, y0, ze), (.74, .05, .05), T); b.box((0, y0, ze + .19), (.045, .045, .36), T)
    b.box((0, y0 - .035, ze + .17), (.17, .02, .17), "timber-")
    tiled_gable(b, 0, .17, ze, .66, .70, h, over=.06, cols=5, rows=4, rz=PI / 2, side="wood-")
    lantern(b, -.22, y0 - .02, .56); lantern(b, .22, y0 - .02, .56)
    # testere tezgâhı: disk ön yüze paralel
    sx, sy, sz = .17, -.45, .35
    b.box((sx, sy + .06, .27), (.64, .07, .04), WD); b.box((sx, sy - .055, .27), (.64, .05, .04), WD)
    for x in (-.10, .43):
        b.box((x, sy, .125), (.045, .16, .25), T)
    b.box((.17, sy + .06, .10), (.56, .03, .035), T)
    b.beam((-.13, sy + .075, .35), (.16, sy + .075, .35), .1, WD)
    k = K(); k.frustum((-.11, sy + .075, .345), .058, .055, .58, "timber~", n=8, rot=(0, PI / 2, 0), top="cream"); b.merge(k)
    # tomruk yığını (uçları öne bakar)
    r = .058
    for row, n in ((0, 3), (1, 2), (2, 1)):
        for i in range(n):
            x = -.53 + (i - (n - 1) / 2) * r * 2.02; z = r + row * r * 1.75; o = b.rnd.uniform(-.02, .02)
            b.frustum((x, .30 + o, z), r, r * .94, .5, "timber~", n=8, top="cream", rot=(PI / 2, 0, 0))
            b.frustum((x, -.198 + o, z), r * .5, r * .45, .006, "wood+", n=6, rot=(PI / 2, 0, 0))
    # kalas istifi
    for l in range(5):
        for i in range(3):
            b.box((.50 + (i - 1) * .078 + b.rnd.uniform(-.006, .006), .03 + b.rnd.uniform(-.02, .02), .045 + l * .05), (.07, .46, .03), WD if (l + i) % 2 else "wood+")
        if l < 4:
            for y in (-.12, .18): b.box((.50, y, .07 + l * .05), (.22, .03, .02), T)
    # testere: kökeni disk merkezi, Blender Y = Godot Z ekseninde döner
    s = K(); n, R0, R1, t = 16, .215, .265, .012; V = []; F = []
    for y in (-t, t):
        for i in range(n):
            a = 2 * PI * i / n; V += [(R0 * math.cos(a), y, R0 * math.sin(a)), (R1 * math.cos(a + .22), y, R1 * math.sin(a + .22))]
    m = 2 * n; F = [list(range(m)), list(range(2 * m - 1, m - 1, -1))] + [(i, (i + 1) % m, m + (i + 1) % m, m + i) for i in range(m)]
    s.add(V, F, ["stone+", "stone"] + ["stone2"] * m)
    s.frustum((0, .02, 0), .17, .17, .04, "stone", n=12, rot=(PI / 2, 0, 0)); s.frustum((0, .03, 0), .055, .05, .065, "timber-", n=6, rot=(PI / 2, 0, 0))
    for i in range(4):
        a = PI / 2 * i + .4; s.box((.115 * math.cos(a), -.018, .115 * math.sin(a)), (.05, .012, .022), "stone2-", rot=(0, -a, 0))
    return b, {"spin_z_saw": (s, (sx, sy, sz))}

def dice_tower():
    b = K()
    oc = lambda z, r0, r1, h, c, **k: b.frustum((0, .1, z), r0, r1, h, c, n=8, phase=PI / 8, **k)
    oc(0, .37, .37, .06, S2); oc(.06, .33, .30, .44, ST); oc(.48, .325, .325, .05, T); oc(.53, .275, .265, .62, "plaster")
    for i in range(8):
        a = PI / 8 + i * PI / 4; c, s = math.cos(a), math.sin(a)
        b.beam((.275 * c, .1 + .275 * s, .52), (.265 * c, .1 + .265 * s, 1.15), .042, T)
    oc(.83, .287, .285, .035, T)
    # kiremit etek ve zar terası
    oc(1.08, .43, .30, .17, "roof")
    for i in range(16):                                                       # etekte kabartma kiremit
        aa = PI / 4 * (i // 2); o = -.075 if i % 2 else .075
        b.box((.345 * math.cos(aa) - o * math.sin(aa), .1 + .345 * math.sin(aa) + o * math.cos(aa), 1.165), (.028, .14, .15), RF, rot=(0, -.62, aa)); oc(1.05, .40, .43, .035, T)
    oc(1.24, .33, .41, .07, T); oc(1.31, .43, .43, .04, WD)
    for i in range(8):
        a = PI / 8 + i * PI / 4; a2 = a + PI / 4; p, q = [(.405 * math.cos(t), .1 + .405 * math.sin(t)) for t in (a, a2)]
        b.box((*p, 1.39), (.05, .05, .12), T); b.beam((*p, 1.42), (*q, 1.42), .028, T)
    die(b, (-.165, .08, 1.52), .33, (0, 0, .3), "cream", "timber-", (5, 3, 2, 4, 6, 2))
    die(b, (.185, .13, 1.52), .31, (0, 0, -.38), "roof", "plaster+", (6, 4, 5, 3, 2, 1))
    door(b, 0, -.205, .24, .34)
    ap = math.cos(PI / 8); window(b, 0, .1 - .265 * ap - .01, .70, .15, .2)
    for s in (-1, 1): window(b, s * (.27 * ap + .005), .1, .98, .13, .17, s * PI / 2)
    window(b, 0, .1 - .265 * ap - .005, .98, .13, .15)
    # oluk: sağ ön yüzdeki ağızdan tepsiye
    A, Z = Vector((.17, -.14, .80)), Vector((.40, -.33, .17)); d = (Z - A); u = Vector((d.y, -d.x, 0)).normalized() * -1; up = u.cross(d).normalized()
    if up.z < 0: up = -up
    b.box((.17, -.10, .86), (.22, .10, .22), T, rot=(0, 0, .68)); b.box((.195, -.135, .86), (.15, .06, .15), "timber-", rot=(0, 0, .68))
    def slab(off, w, h, c):
        n = []
        for p in (A, Z):
            for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)): n.append(p + u * (off + sx * w / 2) + up * (sz * h / 2 + (h / 2 if w < .1 else 0)))
        b.add(n, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], c)
    slab(0, .19, .025, "wood+"); slab(-.095, .025, .08, T); slab(.095, .025, .08, T)
    for t in (.45, .8):
        p = A + d * t; b.box((p.x, p.y, p.z / 2 - .02), (.035, .035, p.z), T)
    for t, r, c, pc in ((.25, (.4, .7, .3), "cream", "timber-"), (.68, (.9, .3, .9), "roof", "plaster+")): die(b, A + d * t + up * .065, .1, r, c, pc, n=4)
    tx, ty = .40, -.37
    b.frustum((tx, ty, 0), .19, .20, .07, T, n=6); b.frustum((tx, ty, .065), .165, .165, .012, "leaf-", n=6)
    for i in range(6):
        p, q = [(tx + .19 * math.cos(t), ty + .19 * math.sin(t), .085) for t in (i * PI / 3, (i + 1) * PI / 3)]; b.beam(p, q, .03, WD, .05)
    die(b, (tx - .05, ty - .06, .13), .11, (0, 0, .5), "cream", "timber-", (6, 5, 4, 3, 2, 1), n=4)
    die(b, (tx + .075, ty + .01, .13), .11, (0, 0, -.3), "roof", "plaster+", (3, 2, 4, 5, 6, 1), n=4)
    lantern(b, -.17, -.27, .36)
    return b

# ---------- köy: evler ve pazar (studio/tasarim/gorevler.md 9 ve 10) ----------
def hwin(b, x, y, z, w, h, rz=0):
    """Ev penceresi: ince kasa, küçük boyda da camı görünür"""
    k = K(); k.box((0, 0, 0), (w, .036, h), T); k.box((0, -.007, 0), (w - .034, .036, h - .034), "glow")
    k.box((0, 0, 0), (.013, .056, h - .034), T); k.box((0, 0, 0), (w - .034, .056, .013), T); b.merge(k, (x, y, z), rz)

def shutters(b, x, y, z, w, h, c, rz=0):
    """Pencere kanatları; evleri tavernadan ayıran ev işareti"""
    k = K()
    for s in (-1, 1): k.box((s * (w / 2 + .032), -.004, 0), (.058, .03, h), c); k.box((s * (w / 2 + .032), -.02, 0), (.05, .014, .018), c + "-")
    b.merge(k, (x, y, z), rz)

def frame(b, w, d, y, z0, z1, mids=()):
    """Ahşap köşe dikmeleri ve üst kuşak; gövde (0, y) ortalı"""
    for sx in (-1, 1):
        for sy in (-1, 1): b.box((sx * w / 2, y + sy * d / 2, (z0 + z1) / 2), (.045, .045, z1 - z0), T)
    for x in mids: b.box((x, y - d / 2 - .002, (z0 + z1) / 2), (.036, .036, z1 - z0), T)
    b.box((0, y, z1 - .015), (w + .036, d + .036, .038), T)

def hip_roof(b, x, y, z, w, h, over=.07, rows=4, cols=4):
    """Kare kırma çatı: dört yüz, üstte daralan kiremit sıraları, köşe mahyaları"""
    H = w / 2 + over; s = h / (w / 2); top = h + .03; b.frustum((x, y, z - over * s), H * 2 ** .5, 0, h + over * s + .03, "roof", n=4, phase=PI / 4)
    zz = z - over * s; hh = top + over * s; a = math.atan(hh / H); run = H / rows
    for i in range(4):
        k = K()
        for r in range(rows - 1):
            yy = H - (r + .5) * run; n = cols - r; half = yy - run * .5; tw = 2 * half / n
            for j in range(n): k.box((-half + (j + .5) * tw, -yy, hh * (1 - yy / H) + .008), (tw * .95, run / math.cos(a) * .95, .028), RF, rot=(a - .09, 0, 0))
        b.merge(k, (x, y, zz), i * PI / 2)
        c, q = [(1, 1), (-1, 1), (-1, -1), (1, -1)][i]
        b.beam((x + c * H, y + q * H, zz + .012), (x, y, zz + hh + .012), .045, T)

def fence(b, pts, h=.13):
    for p in pts: b.box((*p, h / 2), (.03, .03, h), T)
    for p, q in zip(pts, pts[1:]):
        for z in (.05, .10): b.beam((*p, z), (*q, z), .018, WD)

def house_a():
    """Uzun ve alçak: mahya yatay, yanda yerden baca, solda odunluk sundurması"""
    b = K(); y = .10; w, d = .66, .42; f = y - d / 2
    b.box((0, y, .03), (w + .06, d + .06, .06), S2); b.box((0, y, .12), (w, d, .14), "stone"); b.box((0, y, .33), (w - .012, d - .012, .30), "plaster")
    frame(b, w, d, y, .18, .48, (-.12, .12)); b.box((0, y, .19), (w + .03, d + .03, .03), T)
    tiled_gable(b, 0, y, .48, w - .02, d, .32, over=.05, cols=6, rows=4)
    door(b, 0, f - .01, .19, .30)
    for s in (-1, 1): hwin(b, s * .225, f - .012, .30, .14, .17)
    for s in (-1, 1): shutters(b, s * .225, f - .012, .30, .11, .17, "leaf")
    hwin(b, -w / 2 - .005, y, .60, .11, .11, -PI / 2)
    # yan baca
    b.box((.385, y + .02, .22), (.13, .22, .44), "stone"); relief(b, -.09, .09, -.065, .05, .42, 4, PI / 2, (.385, y + .02)); relief(b, -.055, .055, -.11, .05, .42, 3, 0, (.385, y + .02))
    chimney(b, .385, y + .02, .42, .96, .12, .13)
    # odunluk
    for q in (-.10, .16): b.box((-.53, y + q, .13), (.03, .03, .26), T)
    b.add([(-.58, y - .16, .235), (-.32, y - .16, .37), (-.32, y + .22, .37), (-.58, y + .22, .235), (-.58, y - .16, .27), (-.32, y - .16, .405), (-.32, y + .22, .405), (-.58, y + .22, .27)],
          [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], "wood-")
    r = .036
    for row, n in ((0, 3), (1, 2), (2, 1)):
        for i in range(n): b.frustum((-.43 + (i - (n - 1) / 2) * r * 2, y + .14, r + row * r * 1.75), r, r, .27 + b.rnd.uniform(-.02, .02), T, n=6, top="cream", rot=(PI / 2, 0, 0))
    fence(b, [(.20, -.38), (.34, -.36), (.47, -.27)])
    for i, (x, q) in enumerate(((.24, -.30), (.32, -.27), (.39, -.21))): b.blob((x, q, .035), .05, "leaf", seed=i, sub=0, squash=(1, 1, .8), colors=["leaf", "leaf+", "leaf2"]); b.blob((x, q - .02, .08), .02, ("roof+", "cream", "wheat")[i], seed=i, sub=0)
    return b, {"smoke": (None, (.385, y + .02, 1.03))}

def house_b():
    """Dar ve iki katlı: alınlık öne bakar, üst kat taşar, yanda çamaşır ipi"""
    b = K(); y = .10; w, d = .42, .46; f = y - d / 2; W, D = w + .08, d + .08; F = y - D / 2
    b.box((0, y, .03), (w + .06, d + .06, .06), S2); b.box((0, y, .21), (w, d, .34), "stone")
    relief(b, -w / 2, w / 2, f - .003, .22, .36, 4); relief(b, -d / 2, d / 2, -w / 2 - .003, .08, .36, 4, -PI / 2, (0, y))
    b.box((0, y, .395), (W + .02, D + .02, .045), T); b.box((0, y, .55), (W, D, .29), "plaster"); frame(b, W, D, y, .41, .70)
    for s in (-1, 1): b.beam((s * (w / 2 - .02), f - .012, .27), (s * (w / 2 - .02), F + .01, .38), .035, T); b.beam((s * W / 2, F - .004, .43), (s * .125, F - .004, .66), .03, T)
    tiled_gable(b, 0, y, .70, D - .02, W, .36, over=.07, cols=5, rows=4, rz=PI / 2)
    door(b, -.05, f - .01, .18, .30); hwin(b, .125, f - .01, .23, .10, .13)
    hwin(b, 0, F - .012, .555, .17, .17); shutters(b, 0, F - .012, .555, .14, .17, "roof")
    b.box((0, F - .05, .455), (.20, .055, .04), WD)
    for i, c in enumerate(("wheat", "leaf", "cream", "leaf")): b.blob((-.07 + i * .047, F - .05, .485), .024, c, seed=i, sub=0)
    hwin(b, 0, F - .012, .83, .09, .09); hwin(b, W / 2 + .005, y, .555, .14, .15, PI / 2)
    chimney(b, -.15, y + .10, .72, 1.17, .12, .12)
    # çamaşır ipi
    px, py = .56, -.10; b.box((px, py, .20), (.028, .028, .40), T); b.box((px, py, .385), (.10, .024, .024), T)
    A, Z = Vector((.24, py + .02, .37)), Vector((px, py, .37)); b.beam(A, Z, .009, "cream-")
    for t, tw, h, c in ((.24, .07, .14, "cream"), (.52, .085, .11, "roof+"), (.80, .065, .15, "plaster+")): p = A.lerp(Z, t); b.box((p.x, p.y, p.z - h / 2), (tw, .012, h), c)
    barrel(b, -.29, -.06, 0, .06, .13, water=True)
    return b, {"smoke": (None, (-.15, y + .10, 1.24))}

def house_c():
    """Kare ve basık: kırma çatının tepesinde baca, kapı üstünde küçük saçak, yanda sebze tarhı"""
    b = K(); y = .12; w = .50; f = y - w / 2
    b.box((0, y, .03), (w + .06, w + .06, .06), S2); b.box((0, y, .24), (w, w, .40), "plaster"); b.box((0, y, .09), (w + .02, w + .02, .10), "stone")
    frame(b, w, w, y, .14, .47); hip_roof(b, 0, y, .47, w, .34, over=.05)
    chimney(b, 0, y, .66, 1.04, .13, .13)
    door(b, 0, f - .01, .18, .29)
    for s in (-1, 1): hwin(b, s * .176, f - .01, .28, .115, .16); hwin(b, s * (w / 2 + .005), y, .29, .14, .16, s * PI / 2); shutters(b, s * (w / 2 + .005), y, .29, .11, .16, "wheat2", s * PI / 2)
    # giriş saçağı
    for s in (-1, 1): b.beam((s * .085, f - .01, .30), (s * .085, f - .10, .38), .028, T)
    tiled_gable(b, 0, f - .05, .38, .13, .17, .09, over=.02, cols=2, rows=2, rz=PI / 2)
    b.box((0, f - .14, .014), (.30, .10, .028), "stone-")
    # tarh ve çit
    b.box((.42, -.10, .012), (.24, .34, .03), "dirt2"); 
    for i in range(3):
        for j in range(2):
            p = (.37 + j * .10, -.21 + i * .11)
            if (i + j) % 2: b.blob((*p, .045), .042, "wheat2+", seed=i, sub=0, squash=(1.1, 1.1, .8), colors=["wheat2+", "wheat+"]); b.box((*p, .085), (.012, .012, .03), "leaf-")
            else: b.blob((*p, .042), .046, "leaf2", seed=i, sub=0, squash=(1, 1, .75), colors=["leaf2", "leaf2+", "leaf"])
    fence(b, [(.29, -.29), (.43, -.30), (.56, -.28), (.57, -.10), (.56, .07)], .12)
    return b, {"smoke": (None, (0, y, 1.11))}

def market():
    """Pazar tezgâhı: çizgili tente arkada, mallar önde açıkta. Satıcı tezgâhla tente arasında durur: (0, .01)."""
    b = K(); hw = .46; y0, y1, z0, z1 = .12, .44, .64, .74
    for s in (-1, 1):
        b.box((s * (hw - .02), y0 + .04, .32), (.042, .042, .64), T); b.box((s * (hw - .02), y1 - .04, .36), (.042, .042, .72), T)
        for q in (y0 + .04, y1 - .04): b.box((s * (hw - .02), q, .02), (.075, .075, .04), ST)
        b.beam((s * (hw - .02), y0 + .04, .615), (s * (hw - .02), y1 - .04, .69), .034, T)
    b.beam((-hw, y0 + .04, .625), (hw, y0 + .04, .625), .034, T); b.beam((-hw, y1 - .04, .70), (hw, y1 - .04, .70), .034, T)
    n = 8; sw = 2 * (hw + .05) / n
    for i in range(n):                                     # çizgili bez + üçgen saçak
        x = -hw - .05 + i * sw; c = "cream" if i % 2 else "roof"; q = [(y0 - .05, z0 - .01), ((y0 + y1) / 2, (z0 + z1) / 2 + .012), (y1 + .05, z1 + .03)]
        V = [(x + dx, yy, zz + dz) for dz in (0, .022) for yy, zz in q for dx in (0, sw)]
        b.add(V, [(0, 2, 3, 1), (2, 4, 5, 3), (6, 7, 9, 8), (8, 9, 11, 10), (0, 1, 7, 6), (4, 10, 11, 5), (0, 6, 8, 2), (2, 8, 10, 4), (1, 3, 9, 7), (3, 5, 11, 9)], c)
        e = y0 - .052; b.add([(x, e, z0 + .012), (x + sw, e, z0 + .012), (x + sw / 2, e, z0 - .075), (x, e - .012, z0 + .012), (x + sw, e - .012, z0 + .012), (x + sw / 2, e - .012, z0 - .075)],
                               [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], c)
    # tezgâh: öne eğik kasalar
    cy = -.24; b.box((0, cy, .225), (.90, .27, .035), WD); b.box((0, cy - .115, .12), (.86, .025, .17), "wood-")
    for x in (-.41, -.14, .14, .41): b.box((x, cy - .13, .115), (.035, .03, .23), T); b.box((x, cy + .11, .105), (.035, .035, .21), T)
    def crate(x, fill):
        k = K(); w, d, h = .20, .21, .06; k.box((0, 0, .008), (w, d, .016), "timber")
        for s in (-1, 1): k.box((s * w / 2, 0, h / 2), (.016, d + .016, h), WD); k.box((0, s * d / 2, h / 2), (w, .016, h), WD)
        fill(k); o = K(); m = Matrix.Translation((x, cy, .262)) @ Matrix.Rotation(.16, 4, "X"); b.add(k.v, k.f, k.c, m)
    def heap(c, r, sq=1):
        def g(k):
            for i in range(2):
                for j in range(3): k.blob((-.043 + i * .086 + (.02 if j == 1 else 0) - .007, -.062 + j * .062, .045), r, c, seed=i * 3 + j, sub=0, jitter=.08, squash=(1, 1, sq), colors=[c, c + "+", c])
        return g
    crate(-.325, heap("roof", .043)); crate(-.105, heap("leaf2", .045, .85))
    def bread(k):
        for i in range(3): k.blob((-.06 + i * .06, 0, .05), .05, "wheat2", seed=i, sub=0, jitter=.05, squash=(.6, 1.6, .7), colors=["wheat2", "wheat2+"])
    crate(.115, bread)
    # peynir tekeri ve kupa
    b.frustum((.31, cy + .055, .243), .068, .068, .055, "wheat", n=9, top="wheat+")
    b.add([(.27, cy - .10, .243), (.40, cy - .075, .243), (.37, cy - .01, .243), (.27, cy - .10, .295), (.40, cy - .075, .295), (.37, cy - .01, .295)],
          [(2, 1, 0), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], ["wheat", "wheat+", "wheat+", "wheat+", "wheat+"])
    # yanlar: bira fıçısı, buğday demeti, çuval
    barrel(b, -.57, -.03, 0, .09, .19, n=7)
    for x, q, r in ((.57, -.06, .09),): b.blob((x, q, r * .85), r, "plaster", seed=int(q * 50), sub=0, jitter=.06, squash=(1, .9, 1.05), colors=["plaster", "plaster-", "plaster+"]); b.frustum((x, q, r * 1.6), .022, .04, .035, "wood+", n=5)
    b.frustum((.55, .20, 0), .06, .035, .12, "wheat2", n=7); b.frustum((.55, .20, .12), .04, .04, .02, "roof", n=7); b.frustum((.55, .20, .14), .035, .085, .10, "wheat", n=7); b.frustum((.55, .20, .24), .085, .03, .06, "wheat+", n=7)
    lantern(b, -hw + .02, y0 - .02, .50)
    return b

# ---------- köy: gözcü kulesi ve şövalye çadırı (gorevler.md 11 ve 12) ----------
def watchtower():
    """Duvarsız, çatısız ahşap iskele: açık çaprazlar, önde merdiven, tepede ateş sepeti. Zar kulesi dolu gövdelidir, bu içi görünendir."""
    b = K(); y = .10; h0, h1, zp = .33, .19, .86
    C4 = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    at = lambda i, z: Vector((C4[i % 4][0] * (h0 + (h1 - h0) * z / zp), y + C4[i % 4][1] * (h0 + (h1 - h0) * z / zp), z))
    for i in range(4):
        p = at(i, 0); b.box((p.x, p.y, .035), (.12, .12, .07), ST, rot=(0, 0, .2 * i)); b.beam(at(i, .03), at(i, zp), .05, T)
        for z in (.40,): b.beam(at(i, z), at(i + 1, z), .034, T)
        if i != 0:                                         # önde merdiven var, çapraz yok
            b.beam(at(i, .08), at(i + 1, .40), .026, WD); b.beam(at(i + 1, .08), at(i, .40), .026, WD)
        b.beam(at(i, .42), at(i + 1, .82), .026, WD); b.beam(at(i + 1, .42), at(i, .82), .026, WD)
    # seyir yeri
    H = .29
    for s in (-1, 1): b.box((0, y + s * .17, zp + .012), (2 * H + .02, .045, .045), T)
    for i in range(6): b.box((-H + (i + .5) * H / 3, y, zp + .05), (H / 3 * .93, 2 * H, .032), WD)
    zf = zp + .066
    P = [(-H, y - H), (-.10, y - H), (.10, y - H), (H, y - H), (H, y + H), (-H, y + H)]
    for p in P: b.box((p[0] * .95, y + (p[1] - y) * .95, zf + .095), (.044, .044, .19), T)
    for i, j in ((0, 1), (2, 3), (3, 4), (4, 5), (5, 0)):
        for z, w in ((.155, .034), (.08, .022)): b.beam((P[i][0] * .95, y + (P[i][1] - y) * .95, zf + z), (P[j][0] * .95, y + (P[j][1] - y) * .95, zf + z), w, T if w > .03 else WD)
    # merdiven
    A, Z = Vector((0, -.50, 0)), Vector((0, y - H - .015, zf + .10))
    for s in (-1, 1): b.beam(A + Vector((s * .075, 0, 0)), Z + Vector((s * .075, 0, 0)), .03, WD)
    for i in range(9): p = A.lerp(Z, (i + .7) / 9.4); b.beam(p - Vector((.075, 0, 0)), p + Vector((.075, 0, 0)), .022, "wood+")
    # ateş sepeti: direk üstünde dövme demir kafes
    x0, zb = 0, zf + .31
    b.box((x0, y, zf + .15), (.05, .05, .30), T)
    for i in range(4): a = PI / 4 + i * PI / 2; b.beam((x0 + .10 * math.cos(a), y + .10 * math.sin(a), zf), (x0, y, zf + .15), .024, T)
    b.frustum((x0, y, zb - .02), .05, .10, .035, "stone2-", n=8)
    for i in range(8):
        a = i * PI / 4; c, s = math.cos(a), math.sin(a); b.beam((x0 + .092 * c, y + .092 * s, zb), (x0 + .135 * c, y + .135 * s, zb + .13), .018, "stone2-")
        a2 = a + PI / 4; b.beam((x0 + .125 * c, y + .125 * s, zb + .10), (x0 + .125 * math.cos(a2), y + .125 * math.sin(a2), zb + .10), .02, "stone2")
    for i in range(4): a = i * 1.7 + .3; c, s = math.cos(a), math.sin(a); b.beam((x0 + .085 * c, y + .085 * s, zb + .02), (x0 - .05 * c, y - .05 * s, zb + .15 + .012 * i), .034, "wood" if i % 2 else "timber+")
    # dipte odun yığını ve uyarı borusu
    r = .042
    for row, n in ((0, 3), (1, 2)):
        for i in range(n): b.frustum((.47 + (i - (n - 1) / 2) * r * 2, .16, r + row * r * 1.75), r, r, .26, T, n=6, top="cream", rot=(PI / 2, 0, 0))
    barrel(b, -.45, -.12, 0, .07, .15, water=True, n=7)
    lantern(b, -.235, y - H - .02, zp - .05)
    return b, {"fire": (None, (x0, y, zb + .10))}

def knight_tent():
    """Yuvarlak şövalye otağı: arduvaz-krem dilimler, yamalı bez, önde askı, yanda sancak. Alt düğümler: banner (bez), gear (miğfer + kılıç)"""
    b = K(); y, n = .12, 12; ph = -PI / 2 - PI / n; k = 1 / math.cos(PI / n)
    col = lambda i: "stone2+" if i % 2 else "cream"
    def ring(r, z): return [(r * k * math.cos(ph + i * 2 * PI / n), y + r * k * math.sin(ph + i * 2 * PI / n), z) for i in range(n)]
    # duvar: ön dilim (0) açık, içi karanlık
    V = ring(.36, 0) + ring(.345, .38); q = lambda i: (i, (i + 1) % n, n + (i + 1) % n, n + i)
    b.add(V, [q(i) for i in range(n)] + [tuple(reversed(range(n))), tuple(range(n, 2 * n))], ["timber-" if i == 0 else col(i) for i in range(n)] + ["timber-"] * 2)
    # külah: hafif çökük iki kademe
    V = ring(.425, .345) + ring(.17, .64) + [(0, y, .93)]
    b.add(V, [tuple(reversed(range(n)))] + [q(i) for i in range(n)] + [(n + i, n + (i + 1) % n, 2 * n) for i in range(n)], ["timber-"] + [col(i) for i in range(n)] * 2)
    R0, R1 = ring(.428, .352), ring(.436, .352)
    for i in range(n):                                     # saçak dişleri
        j = (i + 1) % n; m = lambda R: tuple((R[i][t] + R[j][t]) / 2 - (.075 if t == 2 else 0) for t in range(3))
        b.add([R0[i], R0[j], m(R0), R1[i], R1[j], m(R1)], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], "cream" if i % 2 else "stone2")
    b.box((0, y, .95), (.03, .03, .10), T); b.blob((0, y, 1.01), .035, "wheat+", sub=0)
    # kapı perdeleri: iki yana toplanmış
    f = y - .36
    for s in (-1, 1):
        b.add([(s * .10, f - .006, .37), (s * .012, f - .012, .37), (s * .085, f - .03, .14), (s * .10, f - .05, 0), (s * .15, f + .02, 0), (s * .10, f + .02, .37), (s * .012, f + .01, .37), (s * .085, f + .01, .14)],
              [(0, 1, 2), (0, 2, 3), (0, 3, 4), (5, 7, 6), (5, 4, 7), (0, 5, 6, 1), (1, 6, 7, 2), (2, 7, 4, 3), (0, 4, 5)], "cream+")
        b.box((s * .092, f - .03, .15), (.045, .03, .025), "roof")
    b.box((0, f - .02, .03), (.13, .22, .05), "cream"); b.box((0, f - .045, .045), (.138, .15, .05), "roof")       # yatağın ucu
    # yamalar
    for a, z, w, c in ((-.62, .50, .085, "roof"), (.95, .47, .07, "wheat2")):
        t = -PI / 2 + a; rr = .425 - (z - .345) * .864; b.box((rr * math.cos(t) * 1.01, y + rr * math.sin(t) * 1.01, z + .008), (w, w, .014), c, rot=(.857, 0, a))
    for a in (.5, 1.6, 2.7, 3.7, 4.8, 5.8):                 # gergi ipleri
        t = -PI / 2 + a; c, s = math.cos(t), math.sin(t); b.beam((.42 * c, y + .42 * s, .345), (.54 * c, y + .54 * s, .02), .010, "cream-"); b.box((.54 * c, y + .54 * s, .025), (.026, .026, .06), T)
    # askı: miğfer üstte, kılıç ve kalkan
    x, q0 = .36, -.42
    b.box((x, q0, .21), (.04, .04, .42), T); b.box((x, q0, .02), (.20, .04, .035), T); b.box((x, q0, .02), (.04, .18, .034), T); b.box((x + .02, q0, .36), (.29, .035, .035), T)
    for u in (.075, .165): b.box((x + u + .005, q0 - .03, .368), (.016, .05, .016), "wood+")                                # kılıç mandalları
    gear = K(); hh = K()                                   # miğfer ve kılıç: şövalye kuşanınca gizlenir
    for z, r0, r1, h, c in ((0, .088, .098, .07, "stone2+"), (.07, .098, .09, .045, "stone+"), (.115, .09, .042, .05, "stone+")): hh.frustum((0, 0, z), r0, r1, h, c, n=8, phase=PI / 8)
    hh.box((0, -.088, .075), (.125, .024, .024), "timber-"); hh.box((0, -.094, .05), (.02, .022, .10), "wheat+")
    for i, (dy, dz, r) in enumerate(((-.035, .185, .036), (.02, .20, .044), (.075, .165, .04), (.105, .105, .03))): hh.blob((0, dy, dz), r, "roof+", seed=i, sub=0, squash=(.6, 1, 1))
    m = Matrix.Translation((x, q0, .40)) @ Matrix.Rotation(-.30, 4, "X"); gear.add(hh.v, hh.f, hh.c, m)
    sx = x + .125; sy = q0 - .035
    gear.box((sx, sy, .20), (.056, .016, .27), "stone+"); gear.box((sx, sy - .006, .21), (.014, .010, .23), "stone2"); gear.frustum((sx, sy, .068), .0395, 0, .06, "stone+", n=4, phase=PI / 4, rot=(PI, 0, 0))
    gear.box((sx, sy, .34), (.14, .034, .03), "wheat"); gear.box((sx, sy, .39), (.026, .026, .08), "wood-"); gear.blob((sx, sy, .44), .024, "wheat+", sub=0)
    o0 = Vector((x, q0, .36)); gear.v = [v - o0 for v in gear.v]
    k2 = K(); w = .075; sh = [(-w, .09), (w, .09), (w, -.01), (0, -.11), (-w, -.01)]                             # kalkan
    k2.add([(u, -.012, v) for u, v in sh] + [(u, .012, v) for u, v in sh], [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)], "stone2")
    for q in (-1, 1): k2.beam((q * .058, -.014, .0), (0, -.0145 - .001 * q, .05), .012, "wheat+", .026)                    # arma: çatı kuşağı
    m = Matrix.Translation((x - .10, q0 - .06, .115)) @ Matrix.Rotation(-.28, 4, "X"); b.add(k2.v, k2.f, k2.c, m)
    # koltuk değneği
    b.beam((-.23, f - .12, 0), (-.20, f + .03, .30), .022, "wood"); b.beam((-.245, f + .032, .305), (-.155, f + .032, .30), .028, "wood+")
    # sancak direği ve ayrı bez
    px, py, pz = -.50, -.20, 1.10
    b.box((px, py, .02), (.10, .10, .05), ST); b.box((px, py, pz / 2), (.032, .032, pz), T); b.frustum((px, py, pz), .03, 0, .075, "wheat+", n=4)
    g = K(); N, L, Hh, e = 5, .40, .24, .006; V = []
    for i in range(N + 1):
        u = L * i / N; dy = .018 * math.sin(i * 1.5); 
        for sgn in (-e, e): V += [(u, dy + sgn, 0), (u, dy + sgn, -Hh)]
    F = []
    for i in range(N):
        o = 4 * i; F += [(o, o + 1, o + 5, o + 4), (o + 3, o + 2, o + 6, o + 7), (o + 2, o, o + 4, o + 6), (o + 1, o + 3, o + 7, o + 5)]
    F += [(0, 2, 3, 1)]; o = 4 * N; dy = .018 * math.sin(N * 1.5); V += [(L * .80, .0, -Hh / 2 - .0)] ; F += [(o, o + 1, o + 3, o + 2)]
    V.pop(); C = (["roof"] * 4) * N + ["roof", "roof"]; g.add(V, F, C)
    for v in ((L, 0), (L, -Hh / 2)):                       # kırlangıç kuyruğu
        g.add([(L, dy - e, v[1]), (L, dy - e, v[1] - Hh / 2), (L + .11, dy - e, v[1] - (0 if v[1] == 0 else Hh / 2)), (L, dy + e, v[1]), (L, dy + e, v[1] - Hh / 2), (L + .11, dy + e, v[1] - (0 if v[1] == 0 else Hh / 2))],
              [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], "roof")
    o = [(.0, .075), (.055, 0), (0, -.075), (-.055, 0)]                                                                  # arma: baklava
    g.add([(.17 + u, sy_, -.12 + v) for sy_ in (-.012, .034) for u, v in o], [(3, 2, 1, 0), (4, 5, 6, 7)] + [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)], "wheat+")
    return b, {"banner": (g, (px + .016, py, pz - .04)), "gear": (gear, tuple(o0))}

# ---------- şehir: mahalleler, kasaba evleri, kapı (studio/seviye/sehir.md) ----------
# Kiremit kırmızısı tavernanın işareti: buradaki çatılar kayrak ("stone2") veya ahşap ("wood"). En çok 1.5 birim, evler 1.25.
def recolor(b, i0, to):
    """i0'dan sonra eklenen kiremitleri başka malzemeye çevirir"""
    b.c[i0:] = [to + c[4:] if c.startswith("roof") else c for c in b.c[i0:]]

def gable_in(b, to, *a, **k):
    i = len(b.c); tiled_gable(b, *a, **k); recolor(b, i, to)

def arch(b, x, y, z, r, d, c, n=7, t=.05):
    """Önden görünen taş kemer: yarım daire üstünde n kama taşı"""
    F = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    for i in range(n):
        q = [(R * math.cos(a), R * math.sin(a)) for R, a in ((r - t / 2, PI * i / n), (r - t / 2, PI * (i + 1) / n), (r + t / 2, PI * (i + 1) / n), (r + t / 2, PI * i / n))]
        e = d / 2 + .006 * (i % 2); b.add([(x + u, y + s * e, z + v) for s in (-1, 1) for u, v in q], F, c)

def ring_path(b, pts, w, c, y=0, d=None):
    """Önden görünen düz yüzlü şerit (simit, tekerlek, lir): köşeler gönyeli, aralık ve çakışan yüz yok. Kapalıysa ilk nokta = son nokta."""
    n, h, Q = len(pts), (d or w) / 2, []; shut = math.dist(pts[0], pts[-1]) < 1e-6
    U = [((q[0] - p[0]) / math.dist(p, q), (q[1] - p[1]) / math.dist(p, q)) for p, q in zip(pts, pts[1:])]
    for i, (x, z) in enumerate(pts):
        u, v = (U[i - 1] if i else U[-1 if shut else 0]), (U[i] if i < n - 1 else U[0 if shut else -1])
        nx, nz = -(u[1] + v[1]), u[0] + v[0]; L = math.hypot(nx, nz) or 1; nx, nz = nx / L, nz / L
        k = w / 2 / max(.6, abs(nz * u[0] - nx * u[1])); Q += [(x + nx * k, y - h, z + nz * k), (x - nx * k, y - h, z - nz * k), (x - nx * k, y + h, z - nz * k), (x + nx * k, y + h, z + nz * k)]
    F = [(4 * i + a, 4 * i + (a + 1) % 4, 4 * i + 4 + (a + 1) % 4, 4 * i + 4 + a) for i in range(n - 1) for a in range(4)]
    if not shut: F += [(3, 2, 1, 0), (4 * n - 4, 4 * n - 3, 4 * n - 2, 4 * n - 1)]
    b.add(Q, F, c)

def loaf(b, x, y, z, r, i=0, rz=0):
    k = K(); k.frustum((0, 0, -r * .5), r * .92, r, r * .55, "wheat2", n=8); k.frustum((0, 0, r * .05), r, r * .5, r * .6, "wheat2+", n=8); k.box((0, 0, r * .66), (r * .9, r * .2, r * .08), "cream"); b.merge(k, (x, y, z), rz)

def guild_bakers():
    """Fırıncılar: dev kubbe fırın, arkada yüksek baca, yanda ekmek sundurması ve simit tabela"""
    b = K(); cx, cy = -.15, .13
    b.box((0, .07, .035), (1.04, .86, .07), S2)
    b.frustum((cx, cy, .06), .405, .395, .17, ST, n=12); b.frustum((cx, cy, .225), .415, .41, .035, S2, n=12)
    P = [(.39, .25), (.375, .36), (.325, .47), (.245, .56), (.135, .625), (.0, .65)]
    for i, ((r0, z0), (r1, z1)) in enumerate(zip(P, P[1:])): b.frustum((cx, cy, z0), r0, r1, z1 - z0, ("plaster-", "plaster~", "plaster", "plaster~", "plaster")[i], n=12)
    # ağız: taş kemer, kor, raf
    f = cy - .40
    b.box((cx, f + .02, .20), (.36, .16, .26), "stone"); b.box((cx, f - .045, .235), (.20, .05, .15), "glow"); b.frustum((cx, f - .02, .31), .10, .10, .05, "glow", n=10, rot=(PI / 2, 0, 0))
    for s in (-1, 1):
        for z in (.13, .22): b.box((cx + s * .13, f - .055, z), (.06, .06, .085), ST)
    arch(b, cx, f - .055, .29, .125, .06, ST, 7, .065); b.box((cx, f - .10, .115), (.34, .16, .05), S2)
    for i in range(3): loaf(b, cx - .09 + i * .09, f - .12, .165, .045, i)
    b.beam((cx - .27, f - .09, .0), (cx - .22, f + .02, .46), .018, WD); b.box((cx - .216, f + .025, .50), (.085, .016, .12), "wood+", rot=(.22, 0, 0))      # kürek
    b.box((cx, .47, .20), (.30, .17, .34), "stone"); relief(b, -.13, .13, .0, .1, .36, 3, -PI / 2, (cx - .15, .47)); chimney(b, cx, .46, .34, 1.32, .19, .17)
    b.frustum((cx, .37, .42), .10, .05, .16, "stone-", n=4, phase=PI / 4)
    # sundurma
    x0, x1, y0, y1 = .28, .52, -.22, .42
    for x in (x0 + .01, x1 - .02): b.box((x, y0, .25), (.036, .036, .44), T); b.box((x, y1, .32), (.036, .036, .58), T)
    b.box(((x0 + x1) / 2, y1 + .005, .32), (.26, .025, .50), "wood-")
    b.box(((x0 + x1) / 2, .10, .565), (.36, .78, .026), "wood-", rot=(.21, 0, 0))
    for r in range(6):
        for i in range(3): yy = -.225 + r * .13; b.box((x0 - .0 + i * .118, yy, .588 + (yy - .10) * .213), (.112, .128, .024), WD, rot=(.27, 0, 0))
    for z, yy in ((.24, -.16), (.36, .10)): b.box(((x0 + x1) / 2, yy, z), (.27, .19, .026), WD)
    b.box(((x0 + x1) / 2, -.24, .16), (.25, .022, .16), "wood-")
    for i in range(6): loaf(b, x0 + .045 + i % 3 * .078, -.20 + i // 3 * .09, .275, .046, i)
    for i in range(3): b.blob((x0 + .045 + i * .078, .06, .40), .042, "wheat2", seed=i, sub=0, squash=(1, 1, .75), colors=["wheat2", "wheat2+"])
    for i, (x, y, r) in enumerate(((.45, -.38, .08), (.33, -.39, .068))): b.blob((x, y, r * .85), r, "plaster", seed=i + 3, sub=0, jitter=.06, squash=(1, .9, 1.05), colors=["plaster", "plaster-", "plaster+"]); b.frustum((x, y, r * 1.6), .02, .036, .03, "wood+", n=5)
    # simit tabela
    q = [(.012, -.06), (-.055, .03), (-.10, .05), (-.125, .005), (-.10, -.055), (-.04, -.085), (.04, -.085), (.10, -.055), (.125, .005), (.10, .05), (.055, .03), (.010, -.03)]
    px, pz = .40, .64; b.box((px, y0 - .06, .59), (.03, .03, .16), T); ring_path(b, [(px + u * 1.25, pz + .05 + v * 1.35) for u, v in q], .034, "wheat2+", y0 - .06, .05)
    return b, {"smoke": (None, (cx, .46, 1.40))}

def guild_coopers():
    """Fıçıcılar: yatık dev fıçı dükkân; kapı fıçının kapağında, çevrede fıçı, çember ve tahta"""
    b = K(); zc, n = .52, 14; ph = PI / n
    b.box((0, .10, .035), (.98, .84, .07), S2)
    P = [(.50, .355), (.34, .415), (.12, .44), (-.10, .415), (-.27, .355)]
    for (y0, r0), (y1, r1) in zip(P, P[1:]): b.frustum((0, y0, zc), r0, r1, y0 - y1, WD, n=n, rot=(PI / 2, 0, 0), phase=ph, top="wood-")
    for y, r in ((.47, .374), (.26, .437), (-.02, .437), (-.235, .374)): b.frustum((0, y + .025, zc), r, r, .05, "stone2-", n=n, rot=(PI / 2, 0, 0), phase=ph)
    # kapak: girintili tahtalar, kapı, yuvarlak pencereler
    f = -.275; b.frustum((0, f + .004, zc), .315, .315, .012, "timber", n=n, rot=(PI / 2, 0, 0), phase=ph)
    for i in range(6): x = -.25 + i * .10; h = 2 * math.sqrt(max(.01, .30 ** 2 - x * x)); b.box((x, f - .012, zc), (.092, .016, h * .97), "wood+" if i % 2 else "wood")
    b.box((0, f - .02, zc + .115), (.58, .022, .045), T); door(b, 0, f - .025, .22, .36, .20 - .0)
    b.c[-6:] = ["stone"] * 6; b.box((0, f - .12, .10), (.30, .20, .20), "stone", top="stone+"); b.box((0, f - .245, .05), (.36, .10, .10), "stone", top="stone+")
    for s in (-1, 1): b.frustum((s * .205, f - .015, zc + .03), .062, .062, .025, T, n=8, rot=(PI / 2, 0, 0)); b.frustum((s * .205, f - .02, zc + .03), .043, .043, .026, "glow", n=8, rot=(PI / 2, 0, 0))
    b.frustum((0, f - .015, zc + .215), .055, .055, .025, T, n=8, rot=(PI / 2, 0, 0)); b.frustum((0, f - .02, zc + .215), .037, .037, .026, "glow", n=8, rot=(PI / 2, 0, 0))
    for y in (-.14, .36):                                  # beşik
        b.box((0, y, .11), (.84, .09, .09), T)
        for s in (-1, 1): b.beam((s * .39, y, .10), (s * .33, y, .34), .075, T)
    chimney(b, .16, .30, .84, 1.24, .14, .14)
    # yanlar
    for x, y, z in ((.50, -.16, 0), (.50, .05, 0), (.50, -.055, .175)): barrel(b, x, y, z, .10, .19)
    barrel(b, .37, -.40, 0, .085, .17, water=True)
    for i in range(3):                                     # demir çember yığını
        k = K(); q = [(.095 * math.cos(a * PI / 4), .095 * math.sin(a * PI / 4)) for a in range(9)]
        for p, w in zip(q, q[1:]): k.beam((*p, 0), (*w, 0), .018, "stone2")
        b.merge(k, (-.36 + i * .012, -.42 + i * .01, .014 + i * .024), i * .3)
    for i in range(5): b.box((-.535 + i % 3 * .055, .08 + i % 2 * .01, .03 + i // 3 * .036), (.048, .42, .03), WD if i % 2 else "wood+")
    b.beam((-.42, -.24, .0), (-.385, -.19, .52), .045, "wood+", .018); b.beam((-.48, -.22, .0), (-.41, -.17, .48), .045, "wood", .018)
    lantern(b, -.17, f - .06, .33)
    return b, {"smoke": (None, (.16, .30, 1.31))}

def guild_carpenters():
    """Marangozlar: yarısı çatılı yarısı iskelet hâlinde atölye, önünde vinç ve sehpa"""
    b = K(); y, w, d = .14, .88, .50; f, bk = y - d / 2, y + d / 2; ze, h = .56, .32
    b.box((-.02, y - .01, .03), (w + .10, d + .12, .06), S2)
    for i in range(8): b.box((-.42 + i * .114, y, .066), (.107, d - .01, .022), WD)
    X = (-.44, -.02, .20, .42)
    for x in X:
        for yy in (f, bk): b.box((x, yy, .32), (.05, .05, .52), T)
    for yy in (f, bk): b.box((-.01, yy, ze - .0), (w + .06, .05, .05), T)
    # kapalı sol yarı
    b.box((-.23, y, .31), (.40, d - .04, .48), "plaster"); b.box((-.23, y, .135), (.424, d + .008, .15), "stone")
    b.box((-.23, f - .002, .34), (.40, .03, .03), T); door(b, -.10, f - .01, .19, .33, .05); window(b, -.31, f - .01, .33, .15, .18); window(b, -.445, y, .33, .17, .17, -PI / 2)
    gable_in(b, "wood", -.24, y, ze, .44, d + .02, h, over=.055, cols=5, rows=4)
    # iskelet sağ yarı
    s = h / (d / 2 + .01)
    for x in (.08, .20, .31, .42):
        for q in (-1, 1): b.beam((x, y + q * (d / 2 + .06), ze - .06 * s + .03), (x, y, ze + h + .03), .032, "cream-", .045)
        b.beam((x, y - .13, ze + .16), (x, y + .13, ze + .16), .024, "cream-")
    b.box((.22, y, ze + h + .035), (.46, .045, .045), "cream-")
    for t in (.30, .68): b.beam((.03, f - .0 + t * d / 2, ze + t * h + .035), (.45, f - .0 + t * d / 2, ze + t * h + .035), .022, "wood")
    for x in (.055, .155, .255): b.box((x, y + .19, ze + .11), (.09, .16, .02), WD, rot=(-math.atan(s), 0, 0))                    # çakılan ilk tahtalar
    b.beam((.42, f, .10), (.20, f, ze), .028, T); b.beam((.42, bk, .10), (.20, bk, ze), .028, T)
    # içeride tezgâh, tekerlek
    b.box((.22, y + .06, .25), (.30, .15, .035), "wood+")
    for u in (.10, .34): b.box((u, y + .06, .16), (.03, .12, .17), T)
    b.box((.24, y + .05, .285), (.10, .045, .035), "stone2"); b.box((.14, y + .08, .285), (.045, .09, .03), "wheat2+")
    k = K(); q = [(.095 * math.cos(a * PI / 4), .095 * math.sin(a * PI / 4)) for a in range(9)]; ring_path(k, q, .024, "wood+")
    for a in range(4): k.beam((.09 * math.cos(a * PI / 4), 0, .09 * math.sin(a * PI / 4)), (-.09 * math.cos(a * PI / 4), 0, -.09 * math.sin(a * PI / 4)), .014, "wood")
    m = Matrix.Translation((.30, f - .05, .15)) @ Matrix.Rotation(-.25, 4, "X"); b.add(k.v, k.f, k.c, m)
    # vinç
    mx, my = .52, -.17
    b.box((mx, my, .025), (.18, .18, .05), ST); b.box((mx, my, .62), (.055, .055, 1.20), T)
    tip = Vector((.20, -.42, 1.24)); b.beam((mx + .10, my + .045, 1.02), tip, .042, WD); b.beam((mx, my, .72), (mx - .22, my - .10, 1.10), .03, T); b.beam((mx, my, 1.22), tip.lerp(Vector((mx, my, 1.05)), .3) + Vector((0, 0, .03)), .012, "cream-")
    b.beam(tip, (tip.x, tip.y, .69), .013, "cream-"); b.box((tip.x, tip.y, .635), (.40, .055, .055), "cream", rot=(0, .06, .25))
    for u in (-.10, .10): b.beam((tip.x, tip.y, .73), (tip.x + u, tip.y + u * .25, .655), .012, "cream-")
    # sehpa, kereste, merdiven
    for x in (-.52, -.26):
        for q in (-1, 1): b.beam((x, -.36 + q * .06, 0), (x, -.36, .17), .024, T)
    b.box((-.38, -.36, .185), (.46, .08, .028), "cream-"); b.box((-.30, -.35, .215), (.13, .022, .035), "stone2", rot=(0, 0, .5))
    for l in range(3):
        for i in range(2): b.box((-.565 + i * .07, y + .06, .02 + l * .042), (.062, .40, .034), "cream-" if (l + i) % 2 else "wood+")
    chimney(b, -.33, y + .13, .72, 1.12, .12, .12)
    return b, {"smoke": (None, (-.33, y + .13, 1.19))}

def guild_dicers():
    """Zarcılar: dev bir zarın içine kurulmuş atölye; ön yüzün noktaları ışıklı yuvarlak pencere"""
    b = K(); s, y = .78, .12; zc = .07 + s / 2; f = y - s / 2
    b.box((0, .10, .035), (.94, .86, .07), S2)
    die(b, (0, y, zc), s, (0, 0, 0), "cream-", "timber-", (5, 0, 3, 0, 2, 0), n=10)
    for sx in (-1, 1): b.box((sx * .30, f - .012, .12), (.16, .05, .10), ST); b.box((sx * (s / 2 + .005), y, .12), (.05, .62, .10), ST)
    g = s * .27
    for sx in (-1, 1):
        for sz in (-1, 1):
            p = (sx * g, f + .012, zc + sz * g * .98 + (.035 if sz < 0 else 0)); k = K(); k.frustum((0, 0, 0), .098, .092, .036, T, n=10, rot=(PI / 2, 0, 0)); k.frustum((0, -.004, 0), .072, .072, .036, "glow", n=10, rot=(PI / 2, 0, 0))
            k.box((0, -.038, 0), (.014, .012, .14), T); k.box((0, -.038, 0), (.14, .012, .014), T); b.merge(k, p)
    door(b, 0, f - .012, .20, .34, .06); b.beam((-.14, f - .03, .43), (0, f - .05, .485), .035, T, .07); b.beam((.14, f - .03, .43), (0, f - .05, .485), .037, T, .07)
    chimney(b, .24, y + s / 2 + .06, .07, 1.20, .15, .13)
    # önde: oyma tezgâhı, zarlar, devrik kâse
    b.box((-.36, -.42, .15), (.26, .15, .03), WD)
    for u in (-.46, -.26): b.box((u, -.42, .07), (.03, .12, .14), T)
    die(b, (-.40, -.42, .215), .10, (0, 0, .4), "cream", "timber-", (3, 5, 2, 0, 1, 0), n=5); die(b, (-.29, -.43, .20), .07, (0, 0, -.3), "roof", "plaster+", (4, 1, 2, 0, 3, 0), n=4)
    k = K(); k.frustum((0, 0, 0), .075, .10, .19, "timber", n=9, top="timber-"); k.frustum((0, 0, .165), .106, .106, .025, "wheat", n=9); k.frustum((0, 0, .188), .088, .088, .006, "timber-", n=9)
    m = Matrix.Translation((.47, -.30, .095)) @ Matrix.Rotation(PI / 2, 4, "X") @ Matrix.Rotation(-.45, 4, "Y"); b.add(k.v, k.f, k.c, m)
    die(b, (.32, -.45, .075), .15, (0, 0, .5), "roof", "plaster+", (6, 3, 2, 0, 5, 0), n=6); die(b, (.20, -.53, .05), .10, (0, 0, -.25), "cream", "timber-", (2, 4, 1, 0, 3, 0), n=5)
    return b, {"smoke": (None, (.24, y + s / 2 + .06, 1.27))}

def guild_minstrels():
    """Çalgıcılar: sekizgen açık sahne, sivri ahşap çatı, önde çalgılar ve dev lavta tabela"""
    b = K(); y = .16; n = 8; ph = PI / 8; C = lambda i, r: (r * math.cos(ph + i * PI / 4), y + r * math.sin(ph + i * PI / 4))
    b.frustum((0, y, 0), .50, .49, .13, ST, n=n, phase=ph, top="wood"); b.box((0, -.30, .055), (.72, .36, .11), ST); b.box((0, -.30, .118), (.74, .38, .02), "wood")
    for i in range(7): b.box((-.315 + i * .105, -.31, .134), (.098, .36, .016), WD)
    b.box((0, -.535, .035), (.30, .10, .07), "stone", top="stone+")
    for i in range(n):
        p, q = C(i, .43), C(i + 1, .43); b.box((*p, .42), (.045, .045, .60), T)
        b.beam((*p, .70), (*q, .70), .045, T)
        m = [(p[t] + q[t]) / 2 for t in (0, 1)]
        for e in (p, q): b.beam((e[0] * .98, y + (e[1] - y) * .98, .56), (e[0] * .6 + m[0] * .4, e[1] * .6 + m[1] * .4, .69), .026, T)
        if i not in (4, 5, 6): b.beam((*p, .30), (*q, .30), .028, WD); b.beam((*p, .20), (*q, .20), .02, WD)                        # yan ve arka korkuluk
    # külah: üç kademe tahta kiremit + kaburga
    Z = [(.54, .70), (.37, .86), (.20, 1.03), (.05, 1.20)]
    for (r0, z0), (r1, z1) in zip(Z, Z[1:]): b.frustum((0, y, z0), r0 + .02, r1 + .012, z1 - z0 + .012, WD, n=n, phase=ph)
    for i in range(n): p = C(i, .56); b.beam((*p, .70), (0, y, 1.215), .026, T)
    b.frustum((0, y, 1.19), .055, .045, .05, "wheat", n=8)
    # tepede lir
    q = [(-.045, 0), (-.075, .06), (-.06, .13), (-.085, .18)]
    for s_ in (-1, 1): ring_path(b, [(s_ * u, 1.25 + v) for u, v in q], .024, "wheat+", y)
    b.beam((-.07, y, 1.385), (.07, y, 1.385), .02, "wheat+"); b.box((0, y, 1.25), (.11, .03, .03), "wheat+")
    for u in (-.022, .022): b.box((u, y, 1.32), (.007, .007, .13), "cream+")
    # sahnenin önünde sarkan flama ipi
    for s_ in (-1, 1): b.box((s_ * .45, -.44, .37), (.03, .03, .74), T); b.blob((s_ * .45, -.44, .76), .028, "wheat+", sub=0)
    L = [(-.45 + i * .15, .735 - .09 * (1 - (i / 3 - 1) ** 2)) for i in range(7)]
    for i, ((x0, z0), (x1, z1)) in enumerate(zip(L, L[1:])):
        b.beam((x0, -.44, z0), (x1, -.44, z1), .009, "cream-"); x, z = (x0 + x1) / 2, (z0 + z1) / 2
        b.frustum((x, -.44, z - .10), .0, .058, .10, ("wheat+", "leaf2", "cream+")[i % 3], n=4, phase=0)
    # davul, arp, tabure
    b.frustum((-.22, -.24, .14), .088, .088, .14, "roof", n=10, top="cream+"); b.frustum((-.22, -.24, .145), .094, .094, .02, "wheat", n=10); b.frustum((-.22, -.24, .262), .094, .094, .02, "wheat", n=10); b.frustum((-.22, -.24, .280), .078, .078, .008, "cream+", n=10)
    for s_ in (-1, 1): b.beam((-.22 + s_ * .05, -.29, .30), (-.22 - s_ * .02, -.19, .305), .012, "wood+")
    ring_path(b, [(-.02, .15), (.12, .17), (.15, .42), (.06, .40), (-.02, .46), (-.04, .40), (-.02, .15)], .028, "wheat2", -.12)
    for i in range(4): b.beam((.01 + i * .032, -.12, .16), (.0 + i * .035, -.12, .41), .006, "cream+")
    b.frustum((.0, -.33, .14), .055, .055, .075, WD, n=7, top="wood+")
    # dev lavta
    k = K(); O = [(0, -.02), (.085, .0), (.125, .07), (.115, .15), (.06, .24), (.026, .29)]; O = O + [(-u, v) for u, v in O[:0:-1]]; N = len(O)
    k.add([(u, -.03, v) for u, v in O] + [(u * .8, .045, v * .9 + .01) for u, v in O], [tuple(range(N)), tuple(range(2 * N - 1, N - 1, -1))] + [(i, (i + 1) % N, N + (i + 1) % N, N + i) for i in range(N)], ["wheat2+"] + ["wood"] * (N + 1))
    k.box((0, -.02, .40), (.042, .035, .26), "timber"); k.box((0, .005, .555), (.055, .03, .09), "timber-", rot=(-.5, 0, 0)); k.frustum((0, -.029, .135), .036, .036, .008, "timber-", n=8, rot=(PI / 2, 0, 0)); k.box((0, -.036, .045), (.085, .012, .018), "timber-")
    for u in (-.012, .0, .012): k.box((u, -.041, .29), (.004, .004, .48), "cream+")
    m = Matrix.Translation((.28, -.36, .16)) @ Matrix.Rotation(-.25, 4, "X") @ Matrix.Rotation(.16, 4, "Y"); b.add(k.v, k.f, k.c, m)
    b.beam((.30, -.22, .14), (.31, -.27, .42), .024, T)
    return b

def storeys(b, y, w, d, z1, z2, mids=(), jut=.07, rel=5):
    """Taş zemin kat + taşan sıva üst kat; (alt ön yüz, üst ön yüz) döner"""
    f, W, D = y - d / 2, w + jut, d + jut
    b.box((0, y, .03), (w + .06, d + .06, .06), S2); b.box((0, y, z1 / 2 + .02), (w, d, z1 - .04), "stone")
    relief(b, -w / 2, w / 2, f - .003, .07, z1 - .02, rel); relief(b, -d / 2, d / 2, -w / 2 - .003, .07, z1 - .02, rel // 2 + 1, -PI / 2, (0, y))
    b.box((0, y, z1 + .01), (W + .02, D + .02, .045), T); b.box((0, y, (z1 + z2) / 2 + .01), (W, D, z2 - z1), "plaster"); frame(b, W, D, y, z1 + .02, z2, mids)
    return f, y - D / 2

def townhouse_a():
    """Geniş kayrak çatılı: mahya yatay, iki çatı penceresi, sokağa bakan üç pencere"""
    b = K(); y = .10; w, d = .70, .44; f, F = storeys(b, y, w, d, .36, .68, (-.13, .13))
    gable_in(b, "stone2", 0, y, .68, w + .04, d + .07, .32, over=.055, cols=7, rows=4)
    door(b, 0, f - .01, .18, .30)
    for s in (-1, 1): hwin(b, s * .22, f - .01, .22, .15, .15)
    for x in (-.255, 0, .255): hwin(b, x, F - .01, .53, .13, .17)
    for s in (-1, 1):                                      # çatı pencereleri
        k = K(); k.box((0, .08, .05), (.15, .22, .16), "plaster"); hwin(k, 0, -.035, .06, .11, .11); gable_in(k, "stone2", 0, .09, .13, .22, .15, .085, over=.025, cols=2, rows=2, rz=PI / 2); b.merge(k, (s * .20, F + .07, .77))
    hwin(b, (w + .07) / 2 + .003, y, .53, .13, .16, PI / 2); hwin(b, -(w + .07) / 2 - .003, y, .53, .13, .16, -PI / 2)
    chimney(b, .0, y + .06, .90, 1.17, .16, .13)
    b.box((-.22, f - .05, .125), (.17, .05, .04), WD)
    for i, c in enumerate(("leaf", "cream", "leaf", "wheat")): b.blob((-.28 + i * .04, f - .05, .152), .022, c, seed=i, sub=0)
    return b, {"smoke": (None, (0, y + .06, 1.24))}

def townhouse_b():
    """Dar ahşap çatılı: alınlık önde, iki kat üst üste taşar, yanda dükkân tentesi"""
    b = K(); y = .09; w, d = .48, .50; f, F = storeys(b, y, w, d, .36, .68)
    gable_in(b, "wood", 0, y, .68, d + .05, w + .07, .38, over=.06, cols=5, rows=4, rz=PI / 2)
    door(b, -.12, f - .01, .17, .30); hwin(b, .11, f - .01, .22, .17, .17)
    for s in (-1, 1): hwin(b, s * .135, F - .01, .53, .13, .17); shutters(b, s * .135, F - .01, .53, .10, .17, "leaf") if s < 0 else None
    hwin(b, 0, F - .012, .83, .11, .13)
    for s in (-1, 1): b.beam((s * (w / 2 - .02), f - .012, .24), (s * (w / 2 - .02), F + .01, .35), .032, T); hwin(b, s * ((w + .07) / 2 + .003), y, .53, .14, .16, s * PI / 2)
    chimney(b, .15, y + .12, .74, 1.17, .12, .12)
    # yan tezgâh
    for q in (-.10, .20): b.box((.50, y + q, .15), (.028, .028, .30), T)
    for i in range(5): b.box((.385, y - .13 + i * .09, .335), (.30, .088, .02), "cream" if i % 2 else "stone2", rot=(0, .30, 0))
    b.box((.40, y + .05, .15), (.20, .32, .028), WD); b.box((.49, y + .05, .075), (.02, .30, .13), "wood-")
    for i in range(3): b.frustum((.41, y - .05 + i * .10, .164), .032, .042, .055, ("stone2+", "wheat2", "cream")[i], n=7, top="timber-")
    
    barrel(b, -.33, -.10, 0, .06, .13, n=7)
    return b, {"smoke": (None, (.15, y + .12, 1.24))}

def townhouse_c():
    """Bitişik ikiz: yan yana iki dar alınlık, biri kayrak biri ahşap, farklı boyda"""
    b = K(); y = .10; d = .46
    for s, w, z1, z2, h, c in ((-1, .36, .36, .72, .29, "stone2"), (1, .34, .33, .60, .27, "wood")):
        k = K(); q = .03 if s > 0 else 0; f, F = storeys(k, y + q, w, d - q, z1, z2, (), .05, 3)
        gable_in(k, c, 0, y + q, z2, d + .03 - q, w + .03, h, over=.035, cols=4, rows=4, rz=PI / 2)
        k.box((0, y + q, z2 + h - .02), (.07, d + .04, .06), T)
        door(k, -.07 * s, f - .01, .15, .27); hwin(k, .095 * s, f - .01, .21, .11, .14)
        if s < 0:
            for u in (-.085, .085): hwin(k, u, F - .01, .55, .12, .17)
            hwin(k, 0, F - .01, .815, .09, .10)
        else: hwin(k, 0, F - .01, .465, .19, .14); hwin(k, 0, F - .01, .685, .08, .09)
        hwin(k, s * ((w + .05) / 2 + .003), y, .50, .12, .14, s * PI / 2); b.merge(k, (s * .20 + .01, 0, 0))
    chimney(b, .02, y + .10, .66, 1.18, .13, .15); lantern(b, .0, y - d / 2 - .05, .29)
    fence(b, [(.23, -.33), (.36, -.34), (.47, -.28)], .11)
    for i, (x, q) in enumerate(((.29, -.27), (.39, -.255))): b.blob((x, q, .032), .042, "leaf", seed=i, sub=0, squash=(1, 1, .8), colors=["leaf", "leaf+", "leaf2"]); b.blob((x, q - .01, .072), .017, ("cream", "wheat", "cream")[i], seed=i, sub=0)
    return b, {"smoke": (None, (.02, y + .10, 1.25))}

def _burc(b, x, z=.50):
    """Kenar ucundaki yarım burç: komşu parçayla üst üste biner, köşe açığı kapanır"""
    b.frustum((x, 0, 0), .135, .125, z - .06, "stone", n=6); b.frustum((x, 0, z - .06), .150, .150, .06, S2, n=6)

def _sur_govde(b, x0, x1, h=.34):
    w = x1 - x0; m = (x0 + x1) / 2
    b.box((m, 0, .03), (w, .21, .06), S2); b.box((m, 0, h / 2), (w, .16, h), "stone")
    for i in range(int(w / .16)):
        x = x0 + .10 + i * .16
        for e in (-1, 1): b.box((x + (.04 if i % 2 else 0), e * .081, .12 + .10 * (i % 2)), (.085, .016, .05), ST)

def sur():
    """Sur parçası, bir hex kenarı. Dış yüz -Y: mazgal dişleri dışta, arkası yürüyüş yolu"""
    b = K(); _burc(b, -.5); _burc(b, .5); _sur_govde(b, -.40, .40)
    for x in (-.28, 0, .28): b.box((x, -.055, .39), (.15, .05, .11), ST)
    return b

def sur_mesale():
    """Meşaleli sur parçası: iki yüzde, akşam okunsun"""
    b = sur()
    for e in (-1, 1): b.beam((0, e * .085, .20), (0, e * .135, .30), .026, T); b.frustum((0, e * .138, .295), .030, .010, .075, "glow+", n=5)
    return b

def sur_gecit():
    """İşçi geçidi: iki taş ayak, üstünde saçaklı ahşap kiriş. Sur çizgisi kopmaz, işçi altından geçer"""
    b = K(); _burc(b, -.5); _burc(b, .5)
    for s in (-1, 1):
        b.box((s * .37, 0, .33), (.11, .17, .66), "stone"); b.box((s * .37, 0, .03), (.15, .21, .06), S2)
        b.box((s * .37, -.088, .40), (.07, .014, .05), ST); b.box((s * .37, .088, .22), (.07, .014, .05), ST)
        b.beam((s * .32, 0, .52), (s * .20, 0, .66), .035, WD)
    b.box((0, 0, .685), (.94, .12, .05), T)
    b.add([(-.50, -.13, .71), (.50, -.13, .71), (.50, .13, .71), (-.50, .13, .71), (-.46, 0, .83), (.46, 0, .83)],
          [(0, 1, 5, 4), (2, 3, 4, 5), (1, 2, 5), (3, 0, 4), (3, 2, 1, 0)], S2)
    b.box((0, 0, .008), (.62, .22, .016), "stone-")
    return b

def sur_catlak():
    """Çatlak kol: ortası inmiş duvar, dibinde moloz, üstünde tahta destek"""
    b = K(); _burc(b, -.5); _burc(b, .5); _sur_govde(b, -.40, -.12, .30); _sur_govde(b, .14, .40, .25)
    b.box((0, 0, .06), (.30, .15, .12), "stone-")
    for x, y, r in ((-.06, -.15, .06), (.08, -.17, .045), (.02, .15, .055), (-.12, .13, .04), (.15, .14, .04)): b.box((x, y, r / 2), (r * 1.5, r * 1.3, r), ST, rot=(0, 0, x * 9))
    b.beam((-.22, -.10, .04), (.20, -.10, .27), .035, WD); b.beam((-.20, -.10, .27), (.22, -.10, .04), .035, WD)
    return b

def gate():
    """Şehir kapısı. Yerel X = sur kenarı, dış yüz -Y, yol Y boyunca. Kuleler tam hex köşelerinde: sur hangi açıdan gelirse kulenin içinde biter."""
    b = K(); xk = SUR["kenar"] / 2; rt, n = .20, 10; ph = PI / n; zt = .80
    for s in (-1, 1):
        x = s * xk
        b.frustum((x, 0, 0), rt + .025, rt + .015, .08, S2, n=n, phase=ph)
        for i in range(5): z = .07 + i * .147; b.frustum((x, 0, z), rt - i * .003, rt - (i + 1) * .003, .15, "stone" if i % 2 else ST, n=n, phase=ph)
        for i in range(12):                                # kabartma taş
            a = b.rnd.uniform(0, 2 * PI); z = b.rnd.uniform(.14, .74); r = (rt - .004) * math.cos(PI / n); a = ph + PI / n + round((a - ph) / (2 * PI / n)) * 2 * PI / n
            b.box((x + r * math.cos(a), r * math.sin(a), z), (.022, .08, .045), ST, rot=(0, 0, a))
        b.frustum((x, 0, zt), rt, rt + .045, .05, S2, n=n, phase=ph); b.frustum((x, 0, zt + .05), rt + .035, rt + .035, .15, "plaster", n=n, phase=ph)
        for i in range(n): a = ph + i * 2 * PI / n; r = rt + .036; b.box((x + r * math.cos(a), r * math.sin(a), zt + .125), (.03, .03, .15), T, rot=(0, 0, a))
        for e in (-1, 1): hwin(b, x, e * (rt + .035) * math.cos(PI / n) + e * .004 - (0 if e < 0 else 0), zt + .125, .085, .095, 0 if e < 0 else PI)
        b.frustum((x, 0, zt + .195), rt + .05, rt + .05, .03, T, n=n, phase=ph)
        Z = [(rt + .085, zt + .215), (.175, zt + .33), (.075, zt + .45), (.0, zt + .54)]
        for (r0, z0), (r1, z1) in zip(Z, Z[1:]): b.frustum((x, 0, z0), r0 + .012, r1, z1 - z0, S2, n=n, phase=ph)
        b.blob((x, 0, zt + .55), .028, "wheat+", sub=0); pennant(b, x, 0, zt + .54, .16, .15 * s) if s > 0 else pennant(b, x, 0, zt + .54, .16, .15)
        for e in (-1, 1): b.box((x, e * (rt * .99), .42), (.035, .03, .13), "timber-")                                             # mazgal
    # kemer: iki yüzde kama taşları; geçit .46 geniş, .53 yüksek
    hw, za = .23, .30
    for s in (-1, 1): b.box((s * (hw + .06), 0, za / 2), (.12, .27, za), "stone")
    N = 8; q = [(hw * math.cos(PI * i / N), za + hw * math.sin(PI * i / N)) for i in range(N + 1)]
    for i in range(N):                                     # kemerin üstünü dolduran dilimler
        (x0, z0), (x1, z1) = q[i], q[i + 1]; b.add([(x0, -.13, z0), (x1, -.13, z1), (x1, -.13, .60), (x0, -.13, .60), (x0, .13, z0), (x1, .13, z1), (x1, .13, .60), (x0, .13, .60)], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], "stone")
    for s in (-1, 1): b.box((s * (hw + .06), 0, .45), (.12, .26, .30), "stone")
    for e in (-1, 1):
        arch(b, 0, e * .135, za, hw + .03, .05, "stone~", 9, .075)
        for s in (-1, 1):
            for z in (.06, .16, .255): b.box((s * (hw + .035), e * .135, z), (.075, .05, .085), ST)
    # inik ucu görünen demir ızgara, açık kanatlar
    for i in range(6): x = -.18 + i * .072; zz = za + math.sqrt(hw * hw - x * x); b.box((x, 0, zz - .045), (.016, .016, .11), "stone2-")
    b.box((0, 0, .475), (.36, .014, .014), "stone2-")
    for s in (-1, 1): b.box((s * (hw - .015), .235, .21), (.03, .20, .40), WD); [b.box((s * (hw - .018), .235, z), (.04, .205, .025), "stone2-") for z in (.10, .32)]
    # kemer üstü ahşap gözcü odası
    b.box((0, 0, .615), (.66, .32, .045), T); b.box((0, 0, .765), (.62, .28, .26), "plaster")
    for e in (-1, 1):
        for x in (-.29, -.10, .10, .29): b.box((x, e * .142, .765), (.032, .03, .26), T)
        for x in (-.20, 0, .20): hwin(b, x, e * .145, .745, .12, .12, 0 if e < 0 else PI)
        for x in (-.22, 0, .22): b.beam((x, e * .125, .53), (x, e * .155, .60), .034, T)
    gable_in(b, "stone2", 0, 0, .885, .56, .30, .17, over=.05, cols=6, rows=3, barge=False)
    # arma: üstünde kupa (şehir tavernadan doğdu)
    for e in (-1, 1):
        k = K(); k.box((0, -.0, 0), (.13, .02, .13), "timber-"); k.frustum((.008, -.012, -.045), .032, .03, .065, "wheat", n=7); k.box((.008, -.02, .03), (.08, .045, .025), "plaster+"); k.box((-.036, -.018, -.012), (.022, .02, .045), "wheat+"); b.merge(k, (0, e * .172, .565), 0 if e < 0 else PI)
    # ateş kâseleri
    P = {}
    for s in (-1, 1):
        x, yy = s * .335, -.27; b.box((x, yy, .16), (.035, .035, .32), T); b.box((x, yy, .015), (.09, .09, .03), ST); b.frustum((x, yy, .31), .035, .062, .055, "stone2-", n=7, top="timber-"); P["fire_" + "lr"[s > 0]] = (None, (x, yy, .37))
    return b, P

def round_shield(b, x, y, z, r, c, rz=0):
    k = K(); q = (PI / 2, 0, 0)
    k.frustum((0, 0, 0), r, r, .024, T, n=10, rot=q); k.frustum((0, -.006, 0), r * .84, r * .84, .026, c, n=10, rot=q)
    k.box((0, -.024, 0), (r * .34, .014, r * 1.66), "cream+"); k.frustum((0, -.024, 0), r * .28, r * .14, .028, "wheat+", n=7, rot=q); b.merge(k, (x, y, z), rz)

def barracks():
    """Kışla: taş tabanlı alçak koğuş, yanında gözetleme çıkması ve sancak, önde talim avlusu: hedef, silahlık, saman kukla"""
    b = K(); y, w, d = .17, .92, .48; f, x0 = y - d / 2, -.08; ze = .50
    b.box((x0, y, .03), (w + .10, d + .10, .06), S2); b.box((0, -.30, .018), (1.02, .46, .036), "dirt")
    b.box((x0, y, .17), (w, d, .24), "stone"); relief(b, x0 - w / 2, x0 + w / 2, f, .08, .28, 9)
    b.box((x0, y, .39), (w - .03, d - .03, .24), "plaster")
    for u in (-.44, -.15, .15, .44): b.box((x0 + u, f + .005, .39), (.042, .035, .24), T)
    for z in (.29, .50): b.box((x0, f + .004, z), (w + .02, .038, .034), T)
    door(b, x0, f - .012, .22, .36, .05); window(b, x0 - .295, f + .002, .395, .15, .13); window(b, x0 + .295, f + .002, .395, .15, .13)
    tiled_gable(b, x0, y, ze, w + .02, d, .30, over=.06, cols=8, rows=4)
    for s in (-1, 1): round_shield(b, x0 + s * .295, f - .035, .185, .080, "roof")
    # sağda gözetleme çıkması
    tx, ty = .43, .20; b.box((tx, ty, .40), (.27, .30, .80), "stone"); b.box((tx, ty, .05), (.31, .34, .10), S2)
    b.box((tx, ty, .82), (.35, .38, .05), T); window(b, tx, ty - .152, .56, .12, .16)
    for sx in (-1, 1):
        for sy in (-1, 1): b.box((tx + sx * .145, ty + sy * .16, .90), (.075, .075, .12), "stone+")
        b.box((tx + sx * .150, ty, .875), (.05, .30, .07), "stone")
    for sy in (-1, 1): b.box((tx, ty + sy * .165, .875), (.27, .05, .07), "stone")
    pennant(b, tx, ty, .84, .52, .30)
    # talim avlusu
    k = K(); q = (PI / 2, 0, 0)                                                # hedef tahtası
    for i, (r, c) in enumerate(((.125, "cream+"), (.088, "roof"), (.048, "cream+"), (.020, "roof"))): k.frustum((0, -.010 * i, 0), r, r, .034 if i == 0 else .014, c, n=10, rot=q)
    b.merge(k, (-.38, -.36, .21), -.25)
    for s in (-1, 1): b.beam((-.38 + s * .10, -.36, .0), (-.38 + s * .02, -.33, .34), .026, T)
    for u in (.12, .40): b.box((u, -.30, .13), (.030, .030, .26), T)          # silahlık
    for z in (.10, .22): b.box((.26, -.30, z), (.31, .024, .024), WD)
    for i in range(3):
        u = .185 + i * .075; b.beam((u, -.335, .02), (u, -.300, .40), .016, "wood"); b.frustum((u, -.300, .395), .020, .002, .065, "stone+", n=4)
    b.box((.02, -.46, .13), (.030, .030, .26), T); b.blob((.02, -.46, .235), .068, "wheat2", seed=5, sub=0, jitter=.08, squash=(1, .8, 1.2)); b.blob((.02, -.46, .345), .046, "wheat2+", seed=6, sub=0, jitter=.08)
    b.beam((-.10, -.46, .27), (.14, -.46, .27), .026, WD)
    lamp_post(b, -.54, -.10, .46, .08)
    return b

def aqueduct(step):
    """Su Kemeri, üç aşama. 1: iki ayak ve iskele, 2: ayaklar ve ilk kemerler, 3: akan su. Kemer X boyunca, su soldaki havuza düşer."""
    b = K(); X = (-.42, -.02, .38); y, d = .10, .24; zs, za = .50, .74          # ayak x'leri; kemer başlangıcı, oluk tabanı
    r = .5 * (X[1] - X[0]) - .055
    def pier(x, h):
        b.box((x, y, .05), (.23, d + .12, .10), S2); n = max(1, round(h / .10))
        for i in range(n):
            z = .10 + (h - .10) * (i + .5) / n
            b.box((x, y, z), (.155 - .008 * (i % 2), d - .010 * (i % 2), (h - .10) / n), ST)
    def scaffold(x0, x1, h):
        for x in (x0, x1):
            for s in (-1, 1): b.box((x, y + s * .20, h / 2), (.028, .028, h), T)
        for z in (h * .52, h * .95):
            b.box(((x0 + x1) / 2, y - .20, z), (x1 - x0 + .10, .024, .024), WD); b.box(((x0 + x1) / 2, y - .165, z + .018), (x1 - x0 + .06, .10, .016), WD)
        b.beam((x0, y - .215, .02), (x1, y - .215, h * .5), .020, T)
    def blocks(x, yy, n):
        for i in range(n): b.box((x + (i % 3) * .105 - .1, yy + .02 * (i % 2), .04 + .08 * (i // 3)), (.095, .11, .075), ST, rot=(0, 0, .12 * ((i * 7) % 3 - 1)))
    def arches(xs):
        for k in xs:
            c = (X[k] + X[k + 1]) / 2; arch(b, c, y, zs, r + .02, d, "stone+", n=7, t=.07)
            n = 6                                                     # kemerle oluk arası dolgu
            for i in range(n):
                u = -r - .055 + (2 * r + .11) * (i + .5) / n; q = max(0, (r + .04) ** 2 - u * u) ** .5
                b.box((c + u, y, (zs + q + za) / 2), ((2 * r + .11) / n, d - .04, za - zs - q), ST)
    if step == 1:
        pier(X[0], .46); pier(X[1], .30); b.box((X[2], y, .04), (.23, d + .12, .08), S2); scaffold(-.56, .10, .62); blocks(.30, -.30, 5)
        b.box((-.30, -.36, .03), (.34, .16, .04), WD); b.frustum((-.06, -.40, 0), .055, .07, .08, WD, n=7, top="stone2+")     # kalas ve harç kovası
        b.beam((.42, .30, 0), (.42, .30, .80), .05, T); b.beam((.47, .30, .78), (.02, .16, .86), .040, WD)      # vinç
        b.beam((.06, .17, .84), (.06, .17, .50), .012, "wheat"); b.box((.06, .17, .45), (.10, .10, .08), "stone+")
        return b
    for x in X: pier(x, zs if step == 2 else za)
    if step == 2:
        arches([0]); scaffold(.02, .44, .78); blocks(.34, -.34, 4); b.box((-.22, y, za + .03), (.62, d + .05, .06), S2)
        for x in (.08, .30): b.beam((x, y - .10, zs - .02), (.18, y - .10, zs + .15), .026, WD)          # kalıp
        b.box((-.36, -.34, .03), (.30, .15, .04), WD)
        return b
    arches([0, 1])
    b.box((-.02, y, za + .025), (1.02, d + .06, .05), S2)
    for s in (-1, 1): b.box((-.02, y + s * .115, za + .095), (1.02, .055, .10), ST, top="stone+")
    b.box((-.02, y, za + .075), (1.02, .18, .06), "water", top="water+")
    b.box((.47, y, .43), (.18, .32, .86), ST); b.box((.47, y, .88), (.24, .38, .05), S2); b.frustum((.47, y, .905), .20, 0, .20, "roof", n=4, phase=PI / 4)   # su başı kulesi
    window(b, .47, y - .162, .55, .09, .13)
    b.box((-.555, y, .47), (.055, .15, .66), "water", top="water+"); b.box((-.565, y, .30), (.050, .08, .34), "water+")      # düşen su
    q = (-.52, -.08)                                                     # havuz
    b.frustum((q[0], q[1] + .06, 0), .27, .27, .11, ST, n=8, top="stone+", phase=PI / 8); b.frustum((q[0], q[1] + .06, .105), .215, .215, .012, "water", n=8, top="water+", phase=PI / 8)
    for i, (x, yy) in enumerate(((-.10, -.30), (.12, -.36), (.30, -.24))): b.blob((x, yy, .05), .085, "leaf", seed=i + 3, sub=0, jitter=.1, squash=(1.1, 1, .8), colors=["leaf", "leaf+", "leaf2"])
    lamp_post(b, .02, -.48, .46, .08)
    return b

def buyut(b, k, kz):
    """Büyük yapı değirmenden yüksek dursun, hex'ten taşmasın"""
    b.v = [Vector((v.x * k, v.y * k, v.z * kz)) for v in b.v]; return b

# ---------- dışa aktarma ----------
def cull(o):
    """Üstten ve yanlardan (tüm yönlerden) hiçbir ışının ulaşmadığı yüzleri at"""
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); bvh = BVHTree.FromBMesh(bm)
    N, D = 220, []
    for i in range(N):
        z = -.12 + 1.12 * (i + .5) / N; r = math.sqrt(1 - z * z); D.append(Vector((r * math.cos(i * 2.39996), r * math.sin(i * 2.39996), z)))
    W = [(1/3, 1/3, 1/3)] + [tuple(.92 if j == i else .04 for j in range(3)) for i in range(3)] + [tuple(.02 if j == i else .49 for j in range(3)) for i in range(3)] + [tuple(.6 if j == i else .2 for j in range(3)) for i in range(3)]
    dead = []
    for f in bm.faces:
        ds = [d for d in D if d.dot(f.normal) > .02]; v = [x.co for x in f.verts]
        ps = [v[0] * a + v[1] * b + v[2] * c + f.normal * 2e-4 for a, b, c in W]
        if (max(p.z for p in v) < .004) or not any(bvh.ray_cast(p, d)[0] is None for p in ps for d in ds): dead.append(f)
    bmesh.ops.delete(bm, geom=dead, context="FACES"); bm.to_mesh(o.data); bm.free(); return len(dead)

def save(name, spec):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    body, parts = spec if isinstance(spec, tuple) else (spec, {})
    o = to_object(name, body); dead = 0 if name == "building_tavern" else cull(o)   # onaylı gövdeye dokunma
    kids = []
    for n, (pb, loc) in parts.items():
        if pb: kids.append(to_object(n, pb, o, loc)); continue
        e = bpy.data.objects.new(n, None); bpy.context.scene.collection.objects.link(e); e.parent = o; e.location = loc   # boş düğüm (duman yeri)
    vs = [v.co for v in o.data.vertices]
    foot = max(math.hypot(v.x, v.y) for v in vs if v.z < .1); wide = max(abs(v.x) for v in vs)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True, export_apply=True, export_animations=False)
    print("KIT", name, sum(len(x.data.polygons) for x in [o] + kids), "üçgen, atılan", dead, "taban r %.2f yarı en %.2f boy %.2f" % (foot, wide, max(v.z for v in vs)))

MODELS = {"building_blacksmith": blacksmith, "building_lumbermill": lumbermill, "building_dice_tower": dice_tower,
          "building_tavern": tavern, "building_tavern_l2": tavern_l2, "building_tavern_l3": tavern_l3,
          "building_house_a": house_a, "building_house_b": house_b, "building_house_c": house_c, "building_market": market,
          "building_watchtower": watchtower, "building_knight_tent": knight_tent,
          "building_guild_bakers": guild_bakers, "building_guild_coopers": guild_coopers, "building_guild_carpenters": guild_carpenters,
          "building_guild_dicers": guild_dicers, "building_guild_minstrels": guild_minstrels,
          "building_townhouse_a": townhouse_a, "building_townhouse_b": townhouse_b, "building_townhouse_c": townhouse_c, "building_gate": gate, "building_barracks": barracks,
          **{"building_aqueduct_%d" % i: (lambda i=i: buyut(aqueduct(i), 1.08, 1.4)) for i in (1, 2, 3)},
          "prop_wall": sur, "prop_wall_torch": sur_mesale, "prop_wall_gap": sur_gecit, "prop_wall_broken": sur_catlak}

if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if "--out" in want: i = want.index("--out"); OUT = os.path.abspath(want[i + 1]); os.makedirs(OUT, exist_ok=True); del want[i:i + 2]
    want = want or list(MODELS)
    for n in want:
        K.rnd = random.Random(7); save(n, MODELS[n]())

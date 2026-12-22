"""HexTavern binaları. blender -b -P art-src/kit/buildings.py [-- model ...]   (argümansız: hepsi)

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
    P[5] = P[4] + [(0, 0)]; P[6] = P[4] + [(-g, 0), (g, 0)]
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
    kids = [to_object(n, pb, o, loc) for n, (pb, loc) in parts.items()]
    vs = [v.co for v in o.data.vertices]
    foot = max(math.hypot(v.x, v.y) for v in vs if v.z < .1); wide = max(abs(v.x) for v in vs)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True, export_apply=True, export_animations=False)
    print("KIT", name, sum(len(x.data.polygons) for x in [o] + kids), "üçgen, atılan", dead, "taban r %.2f yarı en %.2f boy %.2f" % (foot, wide, max(v.z for v in vs)))

MODELS = {"building_blacksmith": blacksmith, "building_lumbermill": lumbermill, "building_dice_tower": dice_tower,
          "building_tavern": tavern, "building_tavern_l2": tavern_l2, "building_tavern_l3": tavern_l3}

if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(MODELS)
    for n in want:
        K.rnd = random.Random(7); save(n, MODELS[n]())

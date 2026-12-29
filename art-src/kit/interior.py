"""HexTavern taverna içi parça takımı ve TASLAK sahneleri (0.6). Oyuna hiçbir şey aktarmaz; yalnız sahne kurar ve render alır.

    blender -b -P art-src/kit/interior.py -- <klasör> [denetim 1 2 3 yakin gecit zor sekil serbest donus parca tablo]     (argümansız: tablo hariç hepsi)
Canlı Blender'da: import interior; interior.purge(); interior.build_state(1); interior.show(1)
Yalnız "HT_Taverna_*" sahnelerine ve "ic_" önekli verilere dokunur; dosyayı sıfırlamaz.
Parça tablosu ve yerleştirme kuralları: studio/tasarim/ic_parcalar.md

Izgara dışarıyla aynı: sivri ucu +-Y'de altıgen, sütun adımı 1.732, sıra adımı 1.5. Yürüme düzlemi z=0.
Arka duvar altıgenlerin omuz hizasından (y=+0.5) düz geçer: arkada kalan uçları duvar örter, zeminde boşluk kalmaz.
Dik kenarlar yan duvar, alt eğik kenarlar açık öndür. Duvar modülü yarım hücre enindedir (0.866). Hepsini shell() kurar.
"""
import bpy, bmesh, json, math, os, random, sys
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import B, ROOT, R
import chars

T, RF, WD, ST, S2, PI = "timber~", "roof~", "wood~", "stone~", "stone2~", math.pi
PX, PY, W, H = math.sqrt(3), 1.5, math.sqrt(3) / 2, 1.35      # sütun, sıra, duvar modülü eni, duvar boyu
FL = "dirt2+"                                                  # zemin tahtası: mobilyadan bir ton koyu

# ---------- yardımcılar ----------
# K, _barrel, _lantern, lamp_post, relief, _die: buildings.py'deki kardeşlerinin kopyası. Bilerek bağlı değil; orası değişince burası kırılmaz.
class K(B):
    """Renk eki "~": her yüzeye rastgele ton"""
    rnd = random.Random(1)
    def add(self, verts, faces, colors, m=None):
        cs = colors if isinstance(colors, list) else [colors] * len(faces)
        return super().add(verts, faces, [c[:-1] + self.rnd.choice(["", "", "+", "-"]) if c[-1] == "~" else c for c in cs], m)

def _lantern(b, x, y, z):
    b.frustum((x, y, z + .035), .056, 0, .04, T, n=4, phase=PI / 4)
    b.box((x, y, z - .042), (.06, .06, .014), T); b.box((x, y, z), (.055, .055, .07), "glow+")

def lamp_post(b, x, y, h=.5, dx=.09):
    b.box((x, y, .02), (.09, .09, .04), ST); b.box((x, y, h / 2), (.036, .036, h), T)
    b.box((x + dx / 2, y, h - .02), (abs(dx) + .05, .03, .03), T); _lantern(b, x + dx, y, h - .11)

def _barrel(b, x, y, z=0, r=.07, h=.14, n=8):
    for z0, r0, r1 in ((0, .8 * r, r), (h / 2, r, .8 * r)): b.frustum((x, y, z + z0), r0, r1, h / 2, WD, n=n, top="timber")
    for t in (.24, .76): b.frustum((x, y, z + h * t - .008), .94 * r, .94 * r, .016, "stone2-", n=n)

def relief(b, x0, x1, y, z0, z1, n, at=(0, 0)):
    """Duvarda kabartma taşlar; yerel -Y yüzünde"""
    k = K()
    for _ in range(n):
        w = k.rnd.uniform(.07, .11)
        k.box((k.rnd.uniform(x0 + w / 2, x1 - w / 2), y, k.rnd.uniform(z0 + .03, z1 - .03)), (w, k.rnd.uniform(.018, .03), .05), ST)
    b.merge(k, (*at, 0))

def _die(b, c, s, body, pip, vals=(5, 3, 2, 6, 4, 1), n=4):
    """Pahlı zar. vals: üst, ön(-Y), sağ(+X), arka, sol, alt"""
    m = Matrix.Translation(Vector(c)); a, e = s / 2, s / 2 * .8; bm = bmesh.new()
    for i in range(3):
        for sg in range(8):
            p = [e * (1 if sg >> j & 1 else -1) for j in range(3)]; p[i] *= a / e; bm.verts.new(p)
    bmesh.ops.convex_hull(bm, input=bm.verts); bmesh.ops.dissolve_limit(bm, angle_limit=.01, verts=bm.verts, edges=bm.edges)
    bm.verts.index_update(); b.add([v.co.copy() for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], body, m); bm.free()
    g = s * .25; P = {1: [(0, 0)], 2: [(-g, -g), (g, g)], 3: [(-g, -g), (0, 0), (g, g)], 4: [(-g, -g), (g, g), (-g, g), (g, -g)]}
    P[5] = P[4] + [(0, 0)]; P[6] = P[4] + [(-g, 0), (g, 0)]
    R4 = lambda t, ax: Matrix.Rotation(t, 4, ax)
    for fm, v in zip([Matrix(), R4(PI / 2, "X"), R4(PI / 2, "Y"), R4(-PI / 2, "X"), R4(-PI / 2, "Y"), R4(PI, "X")], vals):
        for px, py in P[v]:
            k = B(); k.frustum((px, py, a - .01), s * .105, s * .105, .01 + s * .025, pip, n=n); b.add(k.v, k.f, k.c, m @ fm)

def shift(dy):
    """Parçayı kökenine oturtur (yerel Y kaydırma)"""
    def deco(f):
        def g(b): k = K(); f(k); B.add(b, [(x, y + dy, z) for x, y, z in k.v], k.f, list(k.c))
        g.__name__ = f.__name__; g.__doc__ = f.__doc__; return g
    return deco

def put(b, o, loc=(0, 0, 0), rot=(0, 0, 0), s=1.0):
    B.add(b, o.v, o.f, list(o.c), Matrix.LocRotScale(Vector(loc), Euler(rot), Vector((s, s, s)))); return b

def hexpoly(r): return [(r * math.cos(PI / 6 + i * PI / 3), r * math.sin(PI / 6 + i * PI / 3)) for i in range(6)]

def clip(poly, nx, ny, d):
    """nx*x + ny*y <= d yarım düzlemi"""
    out = []
    for (ax, ay), (bx, by) in zip(poly, poly[1:] + poly[:1]):
        p, q = nx * ax + ny * ay - d, nx * bx + ny * by - d
        if p <= 0: out.append((ax, ay))
        if p * q < 0: t = p / (p - q); out.append((ax + (bx - ax) * t, ay + (by - ay) * t))
    return [p for i, p in enumerate(out) if math.dist(p, out[i - 1]) > 1e-4]

def prism(b, poly, z0, z1, c, top=None, side=None):
    n = len(poly)
    if n < 3: return
    b.add([(x, y, z0) for x, y in poly] + [(x, y, z1) for x, y in poly],
          [tuple(reversed(range(n))), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)],
          [c, top or c] + [side or c] * n)

def planks(b, poly, z0, z1, n, cols, gap=.014, split=True, h=.97, side=None):
    """Çokgeni X boyunca tahtalara böler. side: tahta yanlarının rengi"""
    w = 2 * h / n
    for i in range(n):
        s = clip(clip(poly, 0, 1, -h + (i + 1) * w - gap / 2), 0, -1, h - i * w - gap / 2)
        if len(s) < 3: continue
        c = b.rnd.choice(cols)
        if split and max(p[0] for p in s) - min(p[0] for p in s) > .9:
            x = b.rnd.uniform(-.35, .35)
            prism(b, clip(s, 1, 0, x - gap / 2), z0, z1, c, side=side); prism(b, clip(s, -1, 0, -x - gap / 2), z0, z1, b.rnd.choice(cols), side=side)
        else: prism(b, s, z0, z1, c, side=side)

FLOORC = [FL, FL, "dirt", "dirt-", "dirt2+", "dirt-"]

def base(b, half=False):
    """Dış hex plakasıyla aynı profil: ahşap kenar, taş temel"""
    for r0, z0, r1, z1, c, t in ((.944, -.42, .998, -.13, "stone2", "stone2"), (.998, -.13, .998, -.03, "timber", "timber-")):
        p0, p1 = hexpoly(r0), hexpoly(r1)
        if half: p0, p1 = clip(p0, -1, 0, 0), clip(p1, -1, 0, 0)
        n = len(p0)
        b.add([(x, y, z0) for x, y in p0] + [(x, y, z1) for x, y in p1],
              [tuple(reversed(range(n))), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], [c, t] + [c] * n)

# ---------- zemin ----------
# Tahta yanları koyu: güneş derzin içine girince çizgiler silinmesin (oyunda tahta üç yöne döner)
def zemin_ahsap(b): base(b); planks(b, hexpoly(.978), -.03, 0, 6, FLOORC, side="timber-")
def zemin_ahsap_yarim(b): base(b, True); planks(b, clip(hexpoly(.978), -1, 0, -.004), -.03, 0, 6, FLOORC, split=False, side="timber-")
def zemin_tas(b, half=False):
    base(b, half); cut = (lambda p: clip(p, -1, 0, -.004)) if half else (lambda p: p)
    prism(b, cut(hexpoly(.36)), -.03, 0, "stone")
    o, i = hexpoly(.978), hexpoly(.385)
    for k in range(6):
        for t0, t1 in ((.015, .49), (.51, .985)):
            q = [tuple(Vector(p[k]).lerp(Vector(p[(k + 1) % 6]), t)) for p, t in ((i, t0), (o, t0), (o, t1), (i, t1))]
            prism(b, cut(q), -.03, b.rnd.uniform(-.006, .002), b.rnd.choice(["stone", "stone-", "stone2+", "stone"]))
def zemin_tas_yarim(b): zemin_tas(b, True)
def arsa(b):
    """Henüz açılmamış hücre: alçak temel"""
    b.hexslab("stone2-", "stone2-", "stone2-", rim=.05, bottom=-.16, r=.93)
    for a in range(6): t = a * PI / 3 + PI / 6; b.box((math.cos(t) * .78, math.sin(t) * .78, .06), (.06, .06, .12), "timber+")

# ---------- duvar (iç yüz y=0, dışarı +Y; köken alt orta) ----------
def _wall(b, stone=False):
    b.box((0, .08, .05), (W, .16, .62), "stone")
    b.box((0, .085, (.36 + H) / 2), (W, .13, H - .36), "stone-" if stone else "plaster")
    if stone: relief(b, -W / 2 + .05, W / 2 - .02, -.0, .05, 1.2, 22, at=(0, .02))
    else: relief(b, -W / 2 + .05, W / 2 - .02, -.0, .04, .34, 5)
    b.box((0, .06, .375), (W, .16, .05), T)
    b.box((0, .07, H), (W, .2, .08), T)
    b.box((-W / 2, .05, .66), (.085, .17, 1.32), T)
def duvar(b): _wall(b)
def duvar_payanda(b):
    _wall(b); b.beam((-W / 2 + .04, .02, .42), (W / 2 - .04, .02, H - .06), .07, T, .06)
def duvar_tas(b): _wall(b, True)
def duvar_pencere(b):
    _wall(b); z, w, h = .84, .5, .56
    b.box((0, .0, z), (w, .07, h), T)
    for x in (-1, 1):
        for y in (-1, 1): b.box((x * .108, -.012, z + y * .122), (.186, .07, .214), "glow-" if x + y else "glow")
    b.box((0, -.05, z - h / 2 - .01), (w + .1, .14, .045), WD)
    for i, c in enumerate(("leaf", "roof", "leaf2", "wheat")): b.blob((-.17 + .11 * i, -.06, z - h / 2 + .045), .045, c, seed=i, sub=0)
def duvar_kapi(b):
    _wall(b); w, h = .56, .86
    b.box((0, 0, h / 2), (w, .09, h), T)
    for i in range(3): b.box((-.145 + .145 * i, -.02, h / 2 - .02), (.138, .08, h - .09), WD)
    for z in (.2, .62): b.box((-.02, -.064, z), (.4, .012, .045), "stone2-")
    b.box((.15, -.075, .42), (.045, .04, .045), "wheat"); b.box((0, -.09, .012), (.6, .2, .035), "stone+")

def _side(b, y0, y1, h0, h1):
    """x=0 ekseninde y0'dan y1'e (y0 > y1). Köken hücre merkezi hizası. Kesit oda: öne doğru alçalır."""
    L = y0 - y1; b.box((0, (y0 + y1) / 2, .03), (.16, L, .66), "stone")
    if h0 > .5:
        q = [(y0, .36), (y1, .36), (y1, h1), (y0, h0)]; V = [(x, y, z) for x in (-.06, .06) for y, z in q]
        b.add(V, [(0, 1, 2, 3), (7, 6, 5, 4)] + [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)], "plaster")
    b.beam((0, y0, h0), (0, y1, h1), .19, T, .08)
LOW = .42
def yan_inis(b): _side(b, .5, -.5, H, LOW)            # tam hücre kenarı, üstünde arka duvar varsa
def yan_alcak(b): _side(b, .5, -.5, LOW, LOW)         # tam hücre kenarı
def yan_yarim(b): _side(b, 1, -1, LOW, LOW)           # yarım hücre / bölünen hücre
def yan_ek(b): _side(b, .25, -.25, LOW, LOW)          # girintide arka duvara bağlanan kısa parça
def kose_direk(b): b.box((0, .07, .56), (.22, .22, 1.74), T); b.box((0, .07, 1.45), (.26, .26, .05), "timber+")
def uc_direk(b): b.box((0, 0, .09), (.21, .13, .8), T); b.box((0, 0, .5), (.24, .16, .04), "timber+")
def korkuluk(b):
    """Öne taşan hücrenin yanı: ince, alçak; salonun görünüşünü bölmez"""
    b.box((0, 0, .17), (.08, 1.0, .08), T); b.box((0, 0, .0), (.1, 1.0, .06), T)
    for y in (-.44, 0, .44): b.box((0, y, .1), (.1, .08, .26), T)
def duvar_alcak(b):
    """Önlü arkalı iki odayı ayıran alçak bölme; arkasını örtmez"""
    b.box((0, 0, .2), (W, .13, .4), "stone"); relief(b, -W / 2, W / 2, -.065, .03, .38, 6); b.box((0, 0, LOW), (W, .19, .07), T)
def _gecit_taban(b):
    """Bölünen hücrenin ortasında 1.0 açıklık: iki yanda alçak duvar, kalın söveler, geçiş yönünde yolluk"""
    for s in (-1, 1):
        b.box((0, s * .75, .03), (.16, .5, .66), "stone"); b.box((0, s * .77, LOW), (.19, .46, .08), T)
    for r, z, c in ((0, .012, "wheat"), (.05, .016, "roof")): b.box((0, 0, z / 2), (1.62 - 2 * r, .56 - 2 * r, z), c)
    for x in (-.55, .55): b.box((x, 0, .012), (.07, .46, .012), "wheat")
def gecit_kemer(b):
    """Seçenek A: kemerli kapı kasası"""
    _gecit_taban(b)
    for s in (-1, 1): b.box((0, s * .5, .53), (.24, .13, 1.1), T); b.box((0, s * .5, .04), (.32, .2, .12), S2); b.beam((0, s * .46, .82), (0, s * .2, 1.06), .1, T)
    b.box((0, 0, 1.1), (.24, 1.2, .1), T)
    for x in (-.2, .2): _lantern(b, x, -.5, .8); b.box((x / 2, -.5, .88), (.2, .03, .03), T)
def gecit_kapi(b):
    """Seçenek B: üst kirişsiz; açık duran kanat kameraya dönük, sövelerde fener"""
    _gecit_taban(b)
    for s, h in ((1, 1.0), (-1, .47)): b.box((0, s * .5, h / 2), (.2, .14, h), T); b.box((0, s * .5, .04), (.3, .22, .12), S2); b.box((0, s * .5, h + .015), (.25, .19, .04), "timber+")
    _lantern(b, 0, .5, 1.085)      # ön söve alçak: yolluğu örtmesin
    for i in range(3): b.box((.19 + .15 * i, .5, .44), (.143, .05, .78), WD)
    for z in (.22, .64): b.box((.33, .468, z), (.44, .02, .05), "stone2-")
    b.box((.5, .45, .42), (.045, .04, .045), "wheat")

# ---------- mobilya ----------
def masa_altigen(b):
    prism(b, hexpoly(.41), .25, .275, "timber"); planks(b, hexpoly(.43), .275, .305, 4, ["wood+", "wood", "wood+"], gap=.008, split=False, h=.43)
    b.box((0, 0, .13), (.1, .1, .25), T)
    for a in range(3): put(b, B().box((0, 0, .025), (.5, .07, .05), "timber"), rot=(0, 0, a * PI / 3))
def masa_uzun(b):
    planks(b, [(-.56, -.22), (.56, -.22), (.56, .22), (-.56, .22)], .265, .305, 3, ["wood+", "wood"], gap=.008, split=False, h=.22)
    for x in (-.4, .4):
        b.box((x, 0, .25), (.07, .38, .04), T)
        for s in (-1, 1): b.beam((x, s * .17, 0), (x, -s * .1, .25), .05, T)
    b.box((0, 0, .1), (.8, .04, .05), T)
def masa_fici(b):
    _barrel(b, 0, 0, 0, r=.2, h=.33, n=10); b.frustum((0, 0, .33), .3, .3, .035, "wood", n=10, top="wood+")
def tabure(b):
    b.frustum((0, 0, .108), .115, .125, .035, "wood", n=8, top="wood+")
    for i in range(3):
        a = i * math.tau / 3 + .5; b.beam((math.cos(a) * .1, math.sin(a) * .1, 0), (math.cos(a) * .06, math.sin(a) * .06, .11), .032, T)
def bank(b):
    b.box((0, 0, .125), (.95, .16, .036), "wood", top="wood+")
    for x in (-.36, .36): b.box((x, 0, .055), (.05, .13, .11), T)
def tezgah(b):
    """Tezgâh kolu: hücre merkezinden kenara. İki yüzü de ön; iki kol düz, 120 derecelik iki kol köşe yapar"""
    b.box((W / 2, 0, .16), (W, .24, .32), "timber")
    for s in (-1, 1):
        for i in range(4): b.box(((i + .5) * W / 4, s * .125, .165), (W / 4 - .012, .03, .25), WD)
        for z in (.03, .3): b.box((W / 2, s * .14, z), (W, .03, .05), T)
    b.box((W / 2, 0, .345), (W, .38, .05), "wood", top="wood+")
def tezgah_gobek(b):
    """Kolların birleştiği altıgen göbek"""
    prism(b, hexpoly(.2), 0, .32, "timber"); prism(b, hexpoly(.225), .32, .374, "wood", "wood+")
def tezgah_musluk(b):
    """Tezgâh üstü yatık fıçı"""
    k = K(); _barrel(k, 0, 0, -.15, r=.13, h=.3, n=8); put(b, k, (0, 0, .15), (PI / 2, 0, 0))
    for y in (-.09, .09): b.box((0, y, .02), (.24, .05, .05), T)
    b.box((0, -.18, .1), (.03, .08, .03), "wheat"); b.box((0, -.2, .13), (.018, .018, .06), "wheat+")
def fici(b): _barrel(b, 0, 0, 0, r=.17, h=.38, n=10)
def fici_istifi(b):
    """Üç yatık fıçı, kızak üstünde"""
    for x, z in ((-.21, .2), (.21, .2), (0, .54)):
        k = K(); _barrel(k, 0, 0, -.23, r=.19, h=.46, n=8); put(b, k, (x, 0, z), (PI / 2, PI / 8, 0))
        b.box((x, -.25, z - .06), (.035, .07, .035), "wheat")
    for y in (-.15, .15): b.box((0, y, .02), (.86, .06, .06), T)
def raf(b):
    """Duvar rafı: şişe, kupa, kavanoz"""
    for z in (.62, .9):
        b.box((0, -.08, z), (.76, .17, .03), WD)
        for x in (-.3, .3): b.beam((x, .0, z - .1), (x, -.13, z - .01), .03, T)
        x = -.31
        while x < .33:
            k = b.rnd.choice("sskc")
            if k == "s": c = b.rnd.choice(["leaf", "leaf2-", "roof", "wheat2"]); b.frustum((x, -.08, z + .015), .036, .036, .1, c, n=6); b.frustum((x, -.08, z + .115), .016, .016, .06, c + "-" if c[-1] != "-" else c, n=4)
            elif k == "k": b.frustum((x, -.08, z + .015), .042, .038, .085, "wheat", n=6, top="plaster+"); b.box((x + .05, -.08, z + .06), (.02, .015, .05), "wheat-")
            else: b.frustum((x, -.08, z + .015), .05, .04, .09, "stone+", n=6, top="roof")
            x += .115
@shift(-0.34)
def ocak_kucuk(b):
    b.box((0, -.02, .035), (1.02, .62, .07), S2)
    for x in (-.36, .36): b.box((x, .12, .32), (.2, .3, .5), "stone"); relief(b, x - .1, x + .1, -.035, .08, .54, 4)
    b.box((0, .25, .32), (.56, .05, .5), "timber-"); b.box((0, .1, .61), (1.02, .38, .09), T)
    b.add([(-.38,-.02,.65),(.38,-.02,.65),(.38,.28,.65),(-.38,.28,.65),(-.2,.08,1.06),(.2,.08,1.06),(.2,.28,1.06),(-.2,.28,1.06)],
          [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)], "stone")
    b.box((0, .19, 1.3), (.38, .24, .5), "stone"); b.box((0, .19, 1.56), (.44, .3, .06), S2); b.box((0, .19, 1.585), (.24, .14, .03), "timber-")
    ates(b, 0, .06, .07, 1.0)
def ates(b, x, y, z, s):
    for a, u in ((.35, -.05), (-.35, .05)): put(b, B().frustum((0, 0, -.17), .035, .035, .34, "wood-", n=6, top="wood+"), (x, y + u * s, z + .04 * s), (0, PI / 2, a), s)
    for dx, r, h, c in ((0, .1, .32, "glow"), (-.1, .07, .2, "glow-"), (.1, .075, .23, "glow-"), (.02, .06, .2, "glow+")):
        b.frustum((x + dx * s, y - (.05 * s if c == "glow+" else 0), z + .05 * s), r * s, 0, h * s, c, n=5, phase=dx * 9)
@shift(-0.36)
def ocak_buyuk(b):
    b.box((0, -.1, .035), (1.66, .84, .07), S2)
    for x in (-.62, .62):
        b.box((x, .08, .4), (.3, .44, .66), "stone"); relief(b, x - .15, x + .15, -.145, .09, .68, 6); b.box((x, .06, .1), (.36, .5, .1), S2)
    b.box((0, .25, .4), (.95, .05, .66), "timber-")
    b.box((0, .04, .78), (1.62, .56, .11), T); b.box((0, .04, .85), (1.7, .62, .04), WD)
    b.add([(-.62,-.1,.87),(.62,-.1,.87),(.62,.28,.87),(-.62,.28,.87),(-.32,.04,1.4),(.32,.04,1.4),(.32,.28,1.4),(-.32,.28,1.4)],
          [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)], "stone")
    b.box((0, .17, 1.62), (.56, .3, .5), "stone"); b.box((0, .17, 1.88), (.64, .38, .07), S2); b.box((0, .17, 1.91), (.36, .2, .03), "timber-")
    ates(b, 0, .02, .07, 1.35)
def kazan(b):
    for i in range(3): t = i * math.tau / 3 + .5; b.beam((math.cos(t) * .1, math.sin(t) * .1, 0), (math.cos(t) * .07, math.sin(t) * .07, .08), .025, "timber-")
    b.frustum((0, 0, .05), .08, .13, .08, "stone2-", n=8); b.frustum((0, 0, .13), .13, .115, .09, "stone2-", n=8, top="wheat2")
    b.beam((.03, 0, .18), (.13, .04, .34), .02, "wood+")
def odun_yigini(b):
    for i, (y, z) in enumerate(((-.12, .06), (0, .06), (.12, .06), (-.06, .165), (.06, .165), (0, .27))):
        put(b, B().frustum((0, 0, -.2), .058, .058, .4, b.rnd.choice(["wood-", "timber+", "wood"]), n=6, top="wood+"), (0, y, z), (0, PI / 2, .02 * i))
def avize(b):
    """Tavansız odanın avizesi: köşe direğinden hücre ortasına uzanan kol. Direk iki tabure arasına, altıgenin köşesine gelir"""
    px, py = math.cos(PI / 6) * .8, math.sin(PI / 6) * .8; r = .27; z = 1.0; top = 1.48
    b.frustum((px, py, 0), .12, .09, .06, S2, n=6); b.box((px, py, top / 2), (.075, .075, top), T, rot=(0, 0, PI / 6))
    e = (-math.cos(PI / 6) * .06, -math.sin(PI / 6) * .06, top); b.beam((px * 1.08, py * 1.08, top), e, .06, T, .07); b.beam((px, py, 1.12), (px * .55, py * .55, top - .02), .05, T)
    p = [(math.cos(i * PI / 3) * r, math.sin(i * PI / 3) * r, z) for i in range(6)]
    for i in range(6):
        b.beam(p[i], p[(i + 1) % 6], .05, "timber"); x, y, _ = p[i]
        b.box((x, y, z + .06), (.045, .045, .08), "cream+"); b.frustum((x, y, z + .1), .024, 0, .075, "glow+", n=4)
        if i % 2 == 0: b.beam(p[i], (0, 0, z + .3), .014, "stone2-")
    b.box((0, 0, (z + .3 + top) / 2), (.022, .022, top - z - .3), "stone2-")
def samdan(b):
    """Ayaklı şamdan: küçük köşe ışığı"""
    b.frustum((0, 0, 0), .13, .05, .06, T, n=6); b.box((0, 0, .36), (.04, .04, .66), T); b.box((0, 0, .66), (.34, .035, .035), T)
    for x, z in ((-.15, .68), (0, .7), (.15, .68)): b.box((x, 0, z + .04), (.045, .045, .08), "cream+"); b.frustum((x, 0, z + .08), .024, 0, .075, "glow+", n=4)
def aplik(b): b.box((0, -.02, .98), (.08, .05, .14), T); b.box((0, -.07, 1.03), (.03, .12, .03), T); _lantern(b, 0, -.12, .94)
def mum(b): b.frustum((0, 0, 0), .05, .05, .014, "wheat-", n=6); b.box((0, 0, .055), (.036, .036, .085), "cream+"); b.frustum((0, 0, .1), .022, 0, .06, "glow+", n=4)
def kupa(b):
    b.frustum((0, 0, 0), .04, .036, .075, "wheat", n=7); b.blob((0, 0, .08), .04, "plaster+", seed=2, sub=0, squash=(1, 1, .5)); b.box((.05, 0, .04), (.028, .014, .05), "wheat-")
def kadeh(b):
    b.frustum((0, 0, 0), .030, .026, .010, "stone+", n=7); b.frustum((0, 0, .010), .009, .009, .030, "stone+", n=6); b.frustum((0, 0, .038), .018, .036, .042, "stone+", n=7, top="grape")
def tabak(b):
    b.frustum((0, 0, 0), .06, .085, .014, "plaster+", n=8); b.blob((-.015, 0, .035), .042, "wheat2", seed=4, sub=0, squash=(1.2, .8, .7)); b.box((.045, .015, .025), (.03, .04, .025), "leaf2")
@shift(0.55)
def yatak(b):
    """Başı duvara (y=0) dayalı"""
    for y, h in ((-.03, .46), (-1.07, .26)):
        b.box((0, y, h / 2), (.62, .06, h), T); b.box((0, y, h), (.68, .08, .05), WD)
    b.box((0, -.55, .12), (.6, 1.0, .1), WD); b.box((0, -.55, .2), (.55, .98, .09), "cream+")
    b.box((0, -.72, .225), (.6, .64, .1), "roof", top="roof+"); b.box((0, -.42, .24), (.61, .1, .09), "cream+")
    b.box((0, -.72, .228), (.61, .1, .1), "wheat")
    b.box((0, -.2, .265), (.4, .2, .07), "plaster+", rot=(.12, 0, 0))
def _yatak(b, x, y0, y1, w, z=0, quilt="roof"):
    """Döşek, yastık, yorgan: başı y0'da"""
    n = y0 - y1
    b.box((x, (y0 + y1) / 2, z + .12), (w, n, .08), WD); b.box((x, (y0 + y1) / 2, z + .19), (w - .05, n - .03, .08), "cream+")
    b.box((x, y1 + n * .32, z + .215), (w, n * .6, .09), quilt, top=quilt + "+"); b.box((x, y1 + n * .62, z + .23), (w + .01, .08, .08), "cream+")
    b.box((x, y0 - .14, z + .255), (w * .68, .18, .06), "plaster+", rot=(.12, 0, 0))
def oda_yatakhane(b):
    """İki ranza, dört kişi. Köşeleri doludur"""
    for x, q in ((-.42, "leaf"), (.42, "wheat2")):
        for dx in (-.29, .29):
            for y in (.42, -.56): b.box((x + dx, y, .47), (.06, .06, .94), T)
        for z in (.02, .5): _yatak(b, x, .4, -.54, .54, z, q)
        for z in (.34, .82): b.box((x, .43, z), (.6, .04, .1), WD)
        b.box((x, -.57, .86), (.6, .04, .06), WD)
    for i in range(4): b.box((0, -.5, .16 + i * .17), (.2, .035, .035), WD)      # ortadaki merdiven
    for x in (-.1, .1): b.box((x, -.5, .4), (.035, .04, .78), T)
def oda_yolcu(b):
    """Tek yatak, komodin, sandık"""
    for y, h in ((.42, .5), (-.6, .28)): b.box((-.36, y, h / 2), (.6, .06, h), T); b.box((-.36, y, h), (.66, .08, .05), WD)
    _yatak(b, -.36, .4, -.58, .56)
    k = K(); komodin(k); put(b, k, (.22, .3, 0)); k = K(); mum(k); put(b, k, (.22, .28, .275))
    k = K(); sandik(k); put(b, k, (.52, .28, 0), s=.8)
def oda_konak(b):
    """Direkli geniş yatak; köşeler, duvar ve zemin oyuncunun süsüne kalır"""
    for x in (-.34, .34):
        for y, h in ((.42, 1.2), (-.62, 1.0)):
            b.box((x, y, h / 2), (.07, .07, h), T); b.box((x, y, h + .03), (.1, .1, .07), "wheat")
        b.box((x, -.1, 1.02), (.04, 1.04, .05), WD); b.box((x, .3, .74), (.05, .2, .54), "roof", top="roof+"); b.box((x, .3, .56), (.065, .22, .05), "wheat")
    b.box((0, .43, .42), (.66, .06, .8), WD); b.box((0, .39, .66), (.4, .03, .2), "roof"); b.box((0, .37, .66), (.14, .03, .1), "wheat+")
    b.box((0, .43, 1.17), (.72, .05, .12), "roof", top="roof+"); b.box((0, .4, 1.1), (.72, .03, .03), "wheat")
    b.box((0, -.62, .2), (.66, .06, .34), WD)
    _yatak(b, 0, .4, -.6, .62, .05); b.box((0, -.28, .285), (.63, .08, .1), "wheat")
def merdiven(b):
    """Dik merdiven: x=0 duvar yanı, öne iner"""
    for i in range(7): b.box((0, .42 - i * .13, 1.24 - i * .19), (.44, .17, .05), WD)
    for x in (-.24, .24):
        k = K(); k.box((0, 0, 0), (.05, .07, 1.62), T); put(b, k, (x, .02, .64), (-.61, 0, 0))
        b.box((x, -.44, .3), (.05, .05, .6), T); k = K(); k.box((0, 0, 0), (.04, .045, 1.35), "timber+"); put(b, k, (x, -.04, .98), (-.61, 0, 0))
def merdiven_iskele(b):
    """Kat sürerken: dayalı el merdiveni, kalas yığını"""
    for x in (-.14, .14): k = K(); k.box((0, 0, 0), (.045, .045, 1.5), WD); put(b, k, (x, .22, .7), (-.3, 0, 0))
    for i in range(6): b.box((0, .02 + i * .075, .16 + i * .22), (.3, .035, .035), T)
    for i in range(5): b.box((.02 * (i % 2), -.3 - .09 * (i % 3), .04 + .06 * (i // 3)), (.75, .08, .05), WD)
def merdiven_basi(b):
    """Üst katta merdivenin indiği boşluk ve korkuluğu"""
    b.box((0, .05, .006), (.62, .8, .012), "timber-"); b.box((0, .05, .014), (.52, .7, .012), "dirt-")
    for i in range(3): b.box((0, -.2 + i * .17, .02 + .0), (.46, .1, .02 - i * .004), WD if i == 0 else "timber")
    for x in (-.31, .31):
        for y in (.44, .05, -.34): b.box((x, y, .2), (.05, .05, .4), T)
        b.box((x, .05, .41), (.07, .86, .04), WD)
    b.box((0, .44, .41), (.66, .07, .04), WD); b.box((0, .44, .2), (.05, .05, .4), T)
def cati_alin(b):
    """Çatı katının alınlığı: iki hücrelik arka duvarın üstüne oturan üçgen, yuvarlak pencere, kiremit kenar. Köken duvar yüzü, orta alt"""
    w, h = 2 * W, 1.0
    V = [(x, y, z) for y in (.03, .15) for x, z in ((-w, H), (w, H), (0, H + h))]
    b.add(V, [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], "plaster")
    for s in (-1, 1):
        b.beam((s * (w + .16), .03, H - .06), (0, .03, H + h + .03), .13, T, .3)
        b.beam((s * (w + .2), .06, H + .02), (0, .06, H + h + .13), .08, RF, .42)
        b.beam((s * w * .5, .0, H + .02), (s * w * .5, .0, H + h * .5), .08, T, .08)
        b.beam((s * w * .5, .0, H + .1), (s * .1, .0, H + h * .62), .06, T, .06)
    b.box((0, .0, H + h * .74), (.7, .1, .07), T)
    k = K(); k.frustum((0, 0, 0), .24, .24, .1, T, n=8); k.frustum((0, 0, .05), .18, .18, .07, "glow", n=8); put(b, k, (0, .06, H + .34), (PI / 2, 0, 0))
    for r in ((.36, .03, .035), (.035, .03, .36)): b.box((0, -.07, H + .34), r, T)
def mahzen_fici(b):
    """Yatık büyük fıçı, kızağı ve musluğu; başı kameraya"""
    k = K(); _barrel(k, 0, 0, -.42, r=.42, h=.84, n=12); put(b, k, (0, .05, .52), (PI / 2, PI / 12, 0))
    for y in (-.2, .3):
        b.box((0, y, .05), (.86, .1, .1), T)
        for x in (-.32, .32): b.box((x, y, .16), (.14, .1, .16), T)
    b.box((0, -.4, .52), (.5, .04, .07), T); b.box((0, -.42, .3), (.05, .1, .05), "wheat"); b.box((0, -.46, .35), (.03, .03, .08), "wheat+")
def mahzen_kazi(b):
    """Mahzen kazılırken: toprak yığını, kalas, kürek"""
    b.blob((-.12, .05, .08), .3, "dirt", seed=3, squash=(1.2, 1, .7), colors=["dirt", "dirt-", "dirt2+"]); b.blob((.24, -.1, .05), .18, "dirt-", seed=8, sub=0, squash=(1.1, 1, .7))
    for i in range(3): b.box((.02 * i, -.34 - .1 * i, .03), (.8, .085, .05), WD)
    k = K(); k.box((0, 0, .3), (.035, .035, .6), WD); k.box((0, 0, .02), (.15, .03, .18), "stone2"); put(b, k, (-.1, .05, .2), (-.2, .25, 0))
def komodin(b): b.box((0, 0, .13), (.28, .24, .24), WD); b.box((0, 0, .26), (.33, .29, .03), "wood+"); b.box((0, -.125, .15), (.2, .02, .09), T); b.box((0, -.14, .15), (.03, .02, .03), "wheat")
def sandik(b):
    b.box((0, 0, .1), (.44, .28, .18), WD); k = B(); k.frustum((0, 0, -.225), .15, .15, .45, "wood", n=8, phase=PI / 8); put(b, k, (0, 0, .2), (0, PI / 2, 0))
    for x in (-.16, .16):
        b.box((x, 0, .1), (.045, .3, .2), "timber"); k = B(); k.frustum((0, 0, x - .022), .162, .162, .045, "timber", n=8, phase=PI / 8); put(b, k, (0, 0, .2), (0, PI / 2, 0))
    b.box((0, -.15, .2), (.07, .03, .08), "wheat")
def kasa(b):
    b.box((0, 0, .14), (.3, .3, .26), "timber-")
    for i in range(3):
        for s in (-1, 1): b.box((0, s * .155, .05 + i * .095), (.34, .025, .08), WD); b.box((s * .155, 0, .05 + i * .095), (.025, .29, .08), WD)
    for i, c in enumerate(("roof", "wheat", "leaf", "roof+", "leaf2")): b.blob((-.08 + .08 * (i % 3), -.07 + .13 * (i // 3), .285), .06, c, seed=i, sub=0)
def cuval(b): b.blob((0, 0, .15), .16, "cream-", seed=5, jitter=.05, squash=(1, .85, .95), colors=["cream-", "plaster-", "cream-"]); b.frustum((0, 0, .25), .05, .075, .07, "cream", n=6); b.frustum((0, 0, .25), .055, .055, .022, "timber", n=6)
def kiler_rafi(b):
    """Ayaklı raf: peynir, ekmek, kavanoz"""
    for x in (-.38, .38): b.box((x, -.13, .5), (.05, .24, 1.0), T)
    for z in (.12, .44, .76): b.box((0, -.13, z), (.8, .26, .035), WD)
    b.frustum((-.2, -.14, .14), .12, .12, .09, "wheat", n=8, top="wheat+"); b.frustum((-.19, -.14, .23), .1, .1, .08, "wheat+", n=8); b.frustum((.14, -.14, .14), .13, .13, .1, "wheat", n=8, top="wheat+")
    for i in range(3): b.blob((-.23 + .19 * i, -.14, .5), .075, "wheat2", seed=i, sub=0, squash=(1.2, .9, .8))
    for i, c in enumerate(("roof", "leaf", "roof", "wheat2")): b.frustum((-.27 + .18 * i, -.14, .78), .06, .05, .12, "stone+", n=6); b.frustum((-.27 + .18 * i, -.14, .9), .055, .055, .025, c, n=6)
def aski_et(b):
    """Duvar askısı: but, sarımsak, sosis"""
    b.box((0, -.09, 1.1), (.74, .035, .035), T)
    for x in (-.33, .33): b.box((x, -.04, 1.1), (.04, .1, .05), T)
    for x, c, r, q in ((-.22, "roof", .085, 1.5), (0, "plaster+", .055, 1), (.2, "roof-", .075, 1.6)):
        b.box((x, -.09, 1.04), (.012, .012, .1), "cream"); b.blob((x, -.09, 1.0 - r * q), r, c, seed=int(r * 99), sub=0, squash=(1, .8, q))
    b.blob((0, -.09, .85), .05, "plaster+", seed=1, sub=0)
def hali(b):
    for r, z, c in ((.76, .010, "wheat"), (.71, .014, "roof"), (.46, .018, "wheat-"), (.41, .022, "roof-"), (.16, .026, "wheat")): prism(b, hexpoly(r), .001, z, c)
def paspas(b): b.box((0, 0, .008), (.7, .4, .014), "wheat2-"); b.box((0, 0, .012), (.58, .28, .014), "roof-")
def sahne(b):
    """Müzisyen kürsüsü"""
    prism(b, hexpoly(.8), 0, .1, "timber"); planks(b, hexpoly(.83), .1, .135, 5, ["wood", "wood-", "wood+"], split=False, h=.83)
def lavta(b):
    z = .125; b.blob((0, 0, z), .11, "wheat2", seed=2, jitter=.02, squash=(1, .45, 1.15)); b.frustum((0, -.052, z + .02), .03, .03, .008, "timber-", n=6, rot=(PI / 2, 0, 0))
    b.beam((0, -.02, z + .1), (0, -.02, z + .32), .032, T, .025); b.box((0, .005, z + .35), (.05, .03, .08), "timber-", rot=(-.5, 0, 0))
def davul(b): b.frustum((0, 0, 0), .13, .13, .17, "roof", n=8, top="cream+"); [b.frustum((0, 0, z), .137, .137, .025, "wheat", n=8) for z in (.0, .14)]; b.frustum((0, 0, .165), .115, .115, .008, "cream+", n=8)
def zar_masasi(b):
    prism(b, hexpoly(.56), .24, .28, "timber"); prism(b, hexpoly(.5), .28, .292, "leaf-", "leaf")
    p = hexpoly(.53)
    for i in range(6): b.beam((*p[i], .3), (*p[(i + 1) % 6], .3), .06, WD, .06)
    b.frustum((0, 0, 0), .3, .16, .06, T, n=6, phase=PI / 6); b.frustum((0, 0, .05), .1, .14, .2, T, n=6, phase=PI / 6)
    b.frustum((.2, .17, .292), .05, .062, .11, "roof", n=7, top="timber-")
    for i, (x, y) in enumerate(((-.3, .1), (-.24, .17), (-.33, .19), (.3, -.1))): b.frustum((x, y, .292), .04, .04, .015 + .018 * (i % 3), "wheat+", n=6)
def zar(b): _die(b, (0, 0, .52), 1.0, "cream+", "timber-")
def flama(b):
    """Duvar flaması: hex arma"""
    b.box((0, -.05, 1.2), (.44, .035, .035), T); y = -.05
    for e, c, w in ((.006, "roof", .36), (.011, "roof+", .27)):
        V = [(-w / 2, 1.19), (w / 2, 1.19), (w / 2, .66 + (.36 - w) * .5), (0, .52 + (.36 - w) * .6), (-w / 2, .66 + (.36 - w) * .5)]
        n = 5; b.add([(x, y + s * e, z) for s in (-1, 1) for x, z in V], [tuple(range(n)), tuple(reversed(range(n, 2 * n)))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], c)
    b.frustum((0, y - .01, .92), .09, .09, .012, "wheat", n=6, rot=(PI / 2, 0, 0), phase=PI / 6)
def _nisan(b):
    """Kazanılan nişan flaması: yeşil, çatal uçlu, altın şeritli (kırmızı flama satın alınan süs)"""
    b.box((0, -.05, 1.22), (.5, .04, .04), WD); y = -.05
    for x in (-.25, .25): b.frustum((x - .02, y, 1.22), .035, .035, .04, "wheat", n=6, rot=(0, PI / 2, 0))
    for e, c, w, t in ((.005, "wheat", .42, 0), (.010, "leaf-", .36, .035)):
        V = [(-w / 2, 1.2), (w / 2, 1.2), (w / 2, .52 + t * 1.6), (0, .66 + t), (-w / 2, .52 + t * 1.6)]
        for q in ((0, 1, 3), (1, 2, 3), (0, 3, 4)):                  # içbükey uç: üç ayrı üçgen levha
            P = [V[k] for k in q]; b.add([(x, y + s * e, z) for s in (-1, 1) for x, z in P], [(0, 1, 2), (5, 4, 3)] + [(i, 3 + i, 3 + (i + 1) % 3, (i + 1) % 3) for i in range(3)], c)
def nisan_yedi(b):
    """Zar 7: üç ve dört"""
    _nisan(b)
    for x, z, a, P in ((-.075, 1.02, .2, ((-1, -1), (0, 0), (1, 1))), (.07, .87, -.15, ((-1, -1), (1, 1), (-1, 1), (1, -1)))):
        b.box((x, -.08, z), (.14, .05, .14), "cream+", rot=(0, a, 0))
        for u, v in P: u *= .038; v *= .038; b.box((x + u * math.cos(a) + v * math.sin(a), -.107, z - u * math.sin(a) + v * math.cos(a)), (.028, .012, .028), "timber-", rot=(0, a, 0))
def nisan_ugurlu(b):
    """Dört yapraklı yonca"""
    _nisan(b); b.beam((0, -.07, .95), (.05, -.07, .78), .022, "leaf2-", .03)
    for i in range(4): t = PI / 4 + i * PI / 2; b.frustum((math.cos(t) * .068, -.06, .96 + math.sin(t) * .068), .068, .05, .03, "leaf2+", n=6, rot=(PI / 2, 0, 0), phase=t)
    b.frustum((0, -.085, .96), .025, .02, .012, "wheat+", n=6, rot=(PI / 2, 0, 0))
def nisan_dost(b):
    """Tokuşan iki kupa"""
    _nisan(b)
    for s in (-1, 1):
        k = B(); k.box((0, 0, 0), (.085, .05, .13), "wheat"); k.box((0, -.004, -.05), (.095, .05, .022), "wheat-"); k.box((s * .062, 0, 0), (.035, .03, .075), "wheat-"); k.box((0, -.002, .075), (.1, .055, .04), "plaster+")
        put(b, k, (s * .068, -.085, .94), (0, -s * .3, 0))
def nisan_comert(b):
    """Tabakta somun ve üç altın"""
    _nisan(b); b.box((0, -.08, .87), (.24, .05, .025), "plaster+"); b.blob((0, -.085, .925), .075, "wheat2", seed=4, sub=0, squash=(1.35, .5, .75))
    for x in (-.07, 0, .07): b.frustum((x, -.065, 1.05 + (.03 if x == 0 else 0)), .03, .03, .02, "wheat+", n=6, rot=(PI / 2, 0, 0))
def altin_kupa(b):
    """Tabeladaki kupanın içerideki kardeşi: duvara veya ocak davlumbazına"""
    k = B(); k.frustum((0, .02, 0), .27, .27, .04, "timber", n=8, rot=(PI / 2, 0, 0), phase=PI / 8); k.frustum((0, -.01, 0), .235, .235, .02, "timber-", n=8, rot=(PI / 2, 0, 0), phase=PI / 8)
    k.frustum((.02, -.06, -.13), .092, .082, .18, "wheat", n=8, phase=PI / 8)
    for z in (-.12, .02): k.frustum((.02, -.06, z), .097, .095, .02, "wheat-", n=8, phase=PI / 8)
    for x, z, r in ((-.05, .07, .05), (.02, .09, .062), (.085, .07, .048)): k.blob((x, -.07, z), r, "plaster+", seed=3, sub=0, jitter=.05)
    for p, q in (((-.06, .02), (-.13, .02)), ((-.13, .035), (-.13, -.09)), ((-.13, -.075), (-.06, -.075))): k.beam((p[0], -.06, p[1]), (q[0], -.06, q[1]), .03, "wheat")
    put(b, k, (0, -.02, .95))
def sapka_nazmi(b):
    """Nazmi'nin tüylü şapkası, duvarda askıda (chars.guest_a ile aynı biçim)"""
    k = B(); k.frustum((0, 0, 0), .24, .25, .025, "timber", n=8, top="timber+"); k.frustum((0, 0, .025), .145, .14, .035, "wheat", n=8); k.frustum((0, 0, .06), .14, .1, .1, "timber+", n=8)
    q = [(0, 0), (.045, .06), (.07, .14), (.055, .23), (.015, .175), (-.012, .085)]; n = len(q)
    k.add([(.13 + u, d + v * .3, .03 + v) for d in (-.014, .014) for u, v in q], [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], "cream+")
    b.box((0, -.03, 1.0), (.09, .05, .09), "timber"); b.box((0, -.13, .86), (.3, .24, .03), "timber"); put(b, k, (0, -.17, .885), (.3, 0, 0), .8)
def _bayrak(b, c):
    """Dost köyün flaması: düz kesim, tek renk, ahşap iki çıta (nişan çatal uçlu, satın alınan flama kırmızı ve sivri)"""
    for z in (1.2, .56): b.box((0, -.05, z), (.46, .04, .04), WD)
    b.box((0, -.048, .88), (.40, .010, .62), "cream+"); b.box((0, -.052, .88), (.33, .014, .60), c)
def flama_taskale(b):
    """Taş grisi: üç mazgallı kale"""
    _bayrak(b, "stone2-"); b.box((0, -.07, .84), (.20, .03, .17), "stone+"); b.box((0, -.086, .80), (.06, .014, .09), "timber-")
    for x in (-.08, 0, .08): b.box((x, -.07, .95), (.05, .03, .06), "stone+")
def flama_kurucay(b):
    """Toprak rengi: buğday başağı ve altında kuru çayın kıvrımı"""
    _bayrak(b, "dirt2"); b.beam((0, -.068, .76), (0, -.068, 1.06), .018, "wheat")
    for i in range(3):
        for s in (-1, 1): b.beam((s * .008, -.072, .87 + i * .065), (s * .062, -.072, .925 + i * .065), .034, "wheat+", .020)
    b.frustum((0, -.072, 1.08), .026, .012, .05, "wheat+", n=6)
    for i in range(4): b.beam((-.12 + i * .06, -.066, .68 + .03 * (i % 2)), (-.06 + i * .06, -.066, .71 - .03 * (i % 2)), .022, "stone2+")
def flama_yedikuyu(b):
    """Koyu yeşil: halka olmuş yedi altın benek (yedi kuyu, uğurlu yedi)"""
    _bayrak(b, "leaf2-")
    for i in range(7):
        t = PI / 2 + i * 2 * PI / 7; b.frustum((math.cos(t) * .105, -.058, .89 + math.sin(t) * .125), .034, .030, .022, "wheat+", n=6, rot=(PI / 2, 0, 0))
def direk_fener(b): lamp_post(b, 0, 0, .62)
def saksi(b):
    b.frustum((0, 0, 0), .09, .13, .17, "roof", n=8, top="dirt2-"); b.frustum((0, 0, .15), .14, .14, .03, "roof+", n=8, top="dirt2-")
    for i, (x, y, z, r) in enumerate(((0, 0, .34, .15), (.09, -.04, .27, .1), (-.09, .02, .28, .1))): b.blob((x, y, z), r, "leaf", seed=i, sub=0, colors=["leaf", "leaf2", "leaf+"])

# ---------- katalog ----------
# yer: hücre = hücre merkezine; köşe = altıgenin 6 köşe yuvasından birine (merkezden 0.6, açı 30+60k); duvar = arka duvar modülüne;
#      duvar-hücre = iki modülü de duvar olan hücrenin arkasına; üst = masa/tezgâh/ocak üstüne; zemin = eşyanın altına
# dönüş: 6 = 60 derecelik altı yön; 1 = yalnız 0 (yüzü kameraya)
ITEMS = {
    "masa_altigen": ("hücre", 6, "6 tabure: 60 derecede bir, merkezden 0.56, yüzü merkeze"),
    "masa_uzun": ("hücre", 6, "2 bank: yerel y ±0.36; oturma x ±0.24, y ±0.38, yüzü masaya (4 kişi)"),
    "masa_fici": ("hücre", 6, "ayakta 6 nokta: 60 derecede bir, merkezden 0.52"),
    "zar_masasi": ("hücre", 6, "6 tabure: 60 derecede bir, merkezden 0.66"),
    "tezgah": ("hücre", 6, "merkezden kenara kol; 1-3 kol birleşir. Tezgâhtar yerel y +0.33"), "tezgah_gobek": ("hücre", 6, "kolların birleştiği yer"),
    "sahne": ("hücre", 6, "üstünde 1-2 müzisyen, z 0.135"), "yatak": ("hücre", 6, "yatan 1 kişi; başucu yerel +y. Tasarım kuralı: arka duvarlı hücre, 0 dönüş"),
    "oda_yatakhane": ("hücre", 1, "üst kat; yatanlar üst ranzada"), "oda_yolcu": ("hücre", 1, "üst kat"), "oda_konak": ("hücre", 1, "üst kat; dört köşe süse açık"),
    "merdiven": ("hücre", 1, "misafir odasının kapısı yanında"), "merdiven_iskele": ("hücre", 1, "kat yapılırken"), "merdiven_basi": ("hücre", 1, "üst katın sahanlığı"),
    "cati_alin": ("duvar", 1, "çatı katının arka duvarı üstü"), "mahzen_fici": ("hücre", 1, "mahzen; yıllanan şarap"), "mahzen_kazi": ("hücre", 1, "mahzen kazılırken"),
    "avize": ("hücre", 4, "masayla aynı hücrede durur; direği taburelerin arasındaki köşeye gelir. 60 ve 240 yok: direk halkanın önüne veya arkasına düşer"),
    "fici_istifi": ("hücre", 6, "-"), "ocak_kucuk": ("duvar-hücre", 1, "köken duvar yüzü"), "ocak_buyuk": ("duvar-hücre", 1, "köken duvar yüzü"),
    "raf": ("duvar", 1, "altına tezgâh veya köşe eşyası girer"), "kiler_rafi": ("duvar", 1, "yere basar"), "aski_et": ("duvar", 1, "-"), "aplik": ("duvar", 1, "modül ortası veya iki modülün direği"),
    "flama": ("duvar", 1, "-"), "nisan_yedi": ("duvar", 1, "Yedi Nişanı (`seven`)"), "nisan_ugurlu": ("duvar", 1, "Uğurlu El (`lucky`)"), "nisan_dost": ("duvar", 1, "Sadık Dostlar (`loyal`)"), "nisan_comert": ("duvar", 1, "Cömert Sofra (`safety`)"),
    "altin_kupa": ("duvar", 1, "büyük ocağın davlumbazına da asılır: y -0.41, z +0.22"),
    "sapka_nazmi": ("duvar", 1, "Nazmi'nin hikâyesinin kazancı"),
    "flama_taskale": ("duvar", 1, "dost Taşkale"), "flama_kurucay": ("duvar", 1, "dost Kuruçay"), "flama_yedikuyu": ("duvar", 1, "dost Yedikuyu"),
    "tabure": ("köşe", 6, "1 kişi, oturma z 0.145"), "bank": ("hücre", 6, "2 kişi: x ±0.24"), "fici": ("köşe", 6, "-"), "kasa": ("köşe", 6, "-"), "cuval": ("köşe", 6, "-"),
    "komodin": ("köşe", 6, "-"), "sandik": ("köşe", 6, "-"), "odun_yigini": ("köşe", 6, "-"), "kazan": ("köşe", 6, "-"), "davul": ("köşe", 6, "kürsü üstüne de konur"),
    "samdan": ("köşe", 6, "-"), "direk_fener": ("köşe", 6, "-"), "saksi": ("köşe", 6, "-"),
    "hali": ("zemin", 6, "üstüne her eşya konur"), "paspas": ("zemin", 6, "giriş hücresi"),
    "tezgah_musluk": ("üst", 6, "tezgâh üstü, z 0.37"), "mum": ("üst", 6, "-"), "kupa": ("üst", 6, "-"), "kadeh": ("üst", 6, "-"), "tabak": ("üst", 6, "-"), "zar": ("üst", 6, "ölçek 0.15"), "lavta": ("üst", 6, "ozanın elinde"),
}
WALLS = {"duvar": "arka duvar, düz", "duvar_payanda": "arka duvar, çapraz payandalı", "duvar_pencere": "arka duvar, pencere", "duvar_kapi": "arka duvar, kapı", "duvar_tas": "arka duvar, taş (kiler)",
         "duvar_alcak": "önlü arkalı oda bölmesi; geçit için bir modül boş bırakılır", "yan_inis": "hücrenin dik kenarı, üstünde arka duvar varken", "yan_alcak": "hücrenin dik kenarı, üstünde arka duvar yokken",
         "yan_yarim": "yarım hücrenin veya ortadan bölünen hücrenin duvarı", "korkuluk": "arkası duvara bağlı olmayan, öne taşan hücrenin yanı", "yan_ek": "girintide yan duvarı alttaki arka duvara bağlar", "kose_direk": "arka duvar dizisinin iki ucu",
         "uc_direk": "alçak duvarın boşta kalan ucu", "gecit_kapi": "oda geçidi: ortadan bölünen hücrenin merkezine", "gecit_kemer": "geçidin elenen seçeneği"}
FLOORS = ["zemin_ahsap", "zemin_ahsap_yarim", "zemin_tas", "zemin_tas_yarim", "arsa"]
NAMES = {n: globals()[n] for n in [*FLOORS, *WALLS, *ITEMS]}

# ---------- sahne ----------
TRI = {}
def mesh(sc, name, b):
    """kit.to_object bağlamdaki sahneye bağlar; bağlam bizim sahnemize çevrilir, yalnız mesh saklanır"""
    m = bpy.data.meshes.get("ic_" + name)
    if m: return m
    with bpy.context.temp_override(scene=sc): o = kit.to_object("ic_" + name, b)
    m = o.data; bpy.data.objects.remove(o); return m

GEO = {}
def geo(name):
    """Parçanın yüzeyleri; Blender verisi üretmeden (sızıntı ve ölçü denemesi için)"""
    if name not in GEO: K.rnd = random.Random(sum(map(ord, name))); GEO[name] = K(); NAMES[name](GEO[name])
    return GEO[name]

def part(sc, name):
    m = bpy.data.meshes.get("ic_" + name) or mesh(sc, name, geo(name)); TRI[name] = len(m.polygons); return m

def xy(q, r): return PX * (q + .5 * (r % 2)), -PY * r
def slot(q, r, k, d=.6):
    """k. köşe yuvası (0 = sağ arka, saat yönünün tersine)"""
    x, y = xy(q, r); t = PI / 6 + k * PI / 3; return x + math.cos(t) * d, y + math.sin(t) * d

def slots(C, i, r):
    """Hücrenin boş köşe yuvaları [(k, x, y)]; C iç koordinatlı (2q + r%2, r). Üst uç (k=1) duvarın arkasında kalabilir; duvar önünde 0 ve 2 öne çekilir"""
    x, y = i * W, -PY * r; up = [(i + s, r - 1) in C for s in (1, -1)]
    return [(k, x + math.cos(PI / 6 + k * PI / 3) * .6, y + (.2 if k == 0 and not up[0] or k == 2 and not up[1] else math.sin(PI / 6 + k * PI / 3) * .6)) for k in range(6) if k != 1 or all(up)]
def wall_turns(name):
    """Arka duvarlı hücrede izinli dönüşler: {derece: öne kaydırma payı}. Pay en çok 0.1; kürsünün arka ucu duvara gömülür, görünmez"""
    v = [(p.x, p.y) for p in geo(name).v] + ([(x, s * .44) for x in (-.475, .475) for s in (-1, 1)] if name == "masa_uzun" else []); out = {}
    for k in range(6):
        y = max(x * math.sin(k * PI / 3) + y * math.cos(k * PI / 3) for x, y in v)
        if (y <= .6 or name == "sahne") and (name != "avize" or k in (0, 2, 3, 5)): out[60 * k] = 0 if name == "sahne" else round(max(0, y - .5), 2)
    return out

class Room:
    def __init__(self, sc, dx=0, dy=0): self.sc, self.d = sc, Vector((dx, dy, 0))
    def obj(self, me, name, loc, rz=0, s=1.0, parent=None, rot=None):
        o = bpy.data.objects.new(name, me); self.sc.collection.objects.link(o); o.location = Vector(loc) + (Vector() if parent else self.d)
        o.rotation_euler = rot or (0, 0, rz); o.scale = (s, s, s); o.parent = parent; return o
    def p(self, name, x, y, z=0, rz=0, s=1.0, rot=None): return self.obj(part(self.sc, name), "ic_" + name, (x, y, z), rz, s, rot=rot)
    def lamp(self, x, y, z, e, r=.08, c=(1, .55, .24)):
        l = bpy.data.lights.new("ic_isik", "POINT"); l.energy = e; l.color = c; l.shadow_soft_size = r
        o = bpy.data.objects.new("ic_isik", l); self.sc.collection.objects.link(o); o.location = Vector((x, y, z)) + self.d
    def person(self, kind, x, y, rz=0, z=0, sit=False, arms=None, arm_l=None):
        body, sub = CH[kind]
        o = self.obj(mesh(self.sc, "k_" + kind, body), "ic_k_" + kind, (x, y, z), rz)
        for n, (b, loc, *_) in sub.items():                      # alet (tool) taşınmaz: içeride el boş
            th = (-1.45 if n == "leg_l" else -1.38) if sit and n[:3] == "leg" else 0
            if n[:3] == "arm": th = (arms if arms is not None else (-.75 if sit else 0)); th = arm_l if n == "arm_l" and arm_l is not None else th
            self.obj(mesh(self.sc, "k_" + kind + "_" + n, b), "ic_k_" + n, loc, rot=(th, 0, 0), parent=o)
        return o
    def table(self, x, y, kind="masa_altigen", seats=(), stools=(), stuff=(), rug=False, rz=0, candle=True):
        """Açılar 60'ın katı. seats: {açı: karakter}; stools: boş tabure açıları; stuff: (parça, dx, dy)"""
        if rug: self.p("hali", x, y)
        self.p(kind, x, y, rz=rz); top = {"masa_fici": .365, "zar_masasi": .292}.get(kind, .305)
        if kind == "masa_uzun":
            for s in (-1, 1): self.p("bank", x - math.sin(rz) * s * .36, y + math.cos(rz) * s * .36, rz=rz)
            for k, who in dict(seats).items():                   # k: 0,1 arka bank; 2,3 ön bank
                a, s = (-.24, .24)[k % 2], 1 if k < 2 else -1; b = .38 * s
                self.person(who, x + math.cos(rz) * a - math.sin(rz) * b, y + math.sin(rz) * a + math.cos(rz) * b, rz + (0 if s > 0 else PI), sit=True)
        else:
            rad = {"zar_masasi": .66, "masa_fici": .52}.get(kind, .56)
            for a in list(stools) + list(seats):
                t = math.radians(a) + rz; px, py = x + math.cos(t) * rad, y + math.sin(t) * rad
                if kind != "masa_fici": self.p("tabure", px, py, rz=t)
                if a in dict(seats): self.person(seats[a], px, py, t - PI / 2, sit=kind != "masa_fici")
        if candle: self.p("mum", x, y, top); self.lamp(x, y, top + .28, 2.6, .04)
        for n, dx, dy in stuff: self.p(n, x + dx, y + dy, top, rz=dx * 7 + dy * 3)
    def avize(self, x, y, k=0):
        self.p("avize", x, y, rz=k * PI / 3); self.lamp(x, y, .92, 20, .2, (1, .62, .3))

# ---------- kabuk: hücre kümesinden zemin ve duvar ----------
def shell(cells, stone=(), halves=(), mods=None, walls=(), low=(), locked=()):
    """Herhangi bir hücre kümesini kapatır; yerleşim listesi döner: [(parça, x, y, z, rz)].
    cells/stone/locked: (q, r). halves: elle eklenen yarım hücre {(q, r): zemin yönü ±1}. mods: {(modül sütunu, r): duvar türü}.
    walls: oda bölmesi [(q, r, tür)] - tür "gecit_kapi"/"yan_yarim" hücreyi ortadan böler; "kenar" hücrenin sol dik kenarı.
    low: alçak yatay bölme modülleri [(modül sütunu, r)]."""
    J = lambda c: (2 * c[0] + c[1] % 2, c[1]); C = {J(c) for c in cells}; S = {J(c) for c in stone}; mods = mods or {}; out, segs, backs = [], [], set()
    X = lambda i: i * W; Y = lambda r: -PY * r
    half = {J(k): v for k, v in dict(halves).items() if J(k) not in C}
    for (i, r) in {(i + d, r) for i, r in C for d in (-2, 2)} - C:              # çentik: bir yandaki üç komşu dolu, karşı yan boş -> yarım hücre
        for s in (1, -1):
            if all((i + a * s, r + b) in C for a, b in ((2, 0), (1, -1), (1, 1))) and (i - 2 * s, r) not in C: half[(i, r)] = s
    for i, r in sorted(C): st = (i, r) in S; out.append(("zemin_tas" if st else "zemin_ahsap", X(i), Y(r), 0, 0 if st else (i + r) // 2 % 3 * PI / 3))
    for (i, r), s in half.items(): out.append(("zemin_tas_yarim" if (i + 2 * s, r) in S else "zemin_ahsap_yarim", X(i), Y(r), 0, 0 if s > 0 else PI))
    for c in map(J, locked):
        if c not in C: out.append(("arsa", X(c[0]), Y(c[1]), -.28, 0))
    up = lambda i, r, s: (i + s, r - 1) not in C and half.get((i + s, r - 1)) != -s
    for i, r in C:
        for s in (-1, 1):
            if up(i, r, s):
                m = i + (s - 1) // 2; backs.add((m, r)); out.append((mods.get((m, r), "duvar"), X(m + .5), Y(r) + .5, 0, 0))
            if (i + 2 * s, r) not in C and half.get((i + 2 * s, r)) != -s:
                x = i + s; out.append(("yan_inis" if up(i, r, s) else "yan_alcak", X(x), Y(r), 0, 0)); segs.append((x, Y(r) + .5, Y(r) - .5))
                if (i + s, r + 1) in C: out.append(("yan_ek", X(x), Y(r) - .75, 0, 0)); segs.append((x, Y(r) - .5, Y(r) - 1))
    for (i, r) in half: out.append(("yan_yarim", X(i), Y(r), 0, 0)); segs.append((i, Y(r) + 1, Y(r) - 1))
    for q, r, k in walls:
        i, _ = J((q, r))
        if k == "kenar": out.append(("yan_inis" if up(i, r, -1) else "yan_alcak", X(i - 1), Y(r), 0, 0)); segs.append((i - 1, Y(r) + .5, Y(r) - .5))
        else: out.append((k, X(i), Y(r), 0, 0)); segs.append((i, Y(r) + 1, Y(r) - 1))
    posts = {(m + e, Y(r) + .5) for m, r in backs for e in (0, 1) if (m + (1 if e else -1), r) not in backs}
    out += [("kose_direk", X(x), y, 0, 0) for x, y in sorted(posts)]
    onback0 = lambda x, y: any(abs(Y(r) + .5 - y) < 1e-6 and m <= x <= m + 1 for m, r in backs)
    def tied(x, y): return onback0(x, y) or any(s[0] == x and abs(s[2] - y) < 1e-6 and tied(x, s[1]) for s in segs)      # duvar zinciri yukarıda arka duvara bağlı mı
    rails = set()
    for n, (x, a, b) in enumerate(segs):
        for kind, step in (("yan_alcak", 1), ("yan_yarim", 2)):
            e = (kind, X(x), (a + b) / 2, 0, 0)
            if a - b == step and e in out and not tied(x, a):
                out.remove(e); rails.add(n); out += [("korkuluk", X(x), (a + b) / 2 + d, 0, 0) for d in ((0,) if step == 1 else (.5, -.5))]
    onback = lambda x, y: any(abs(Y(r) + .5 - y) < 1e-6 and m <= x <= m + 1 for m, r in backs)
    ends = set()
    for n, (x, a, b) in enumerate(segs):
        for y in (a, b) if n not in rails else ():
            if not onback(x, y) and not any(k != n and s[0] == x and y in s[1:] for k, s in enumerate(segs)): ends.add((x, y))
    lows = set(low)
    for m, r in sorted(lows):
        out.append(("duvar_alcak", X(m + .5), Y(r) + .5, 0, 0))
        ends |= {(m + e, Y(r) + .5) for e in (0, 1) if (m + (1 if e else -1), r) not in lows and not any(s[0] == m + e and s[2] <= Y(r) + .5 <= s[1] for s in segs)}
    return out + [("uc_direk", X(x), y, 0, 0) for x, y in sorted(ends)], C, half

def leaks(out, C, half, n=90):
    """Her hücre merkezinden z=0.2'de yatay ışınlar: zeminden çıkan ışın ya duvara çarpmalı ya da açık ön (alt eğik) kenardan geçmeli. Kaçan ışın sayısı"""
    V, F = [], []
    for name, x, y, z, rz in out:
        if name[:5] == "zemin" or name == "arsa": continue
        g = geo(name); o = len(V); V += [v + Vector((x, y, z)) for v in g.v]; F += [[o + i for i in f] for f in g.f]
    t = BVHTree.FromPolygons(V, F); P = [(i * W, -PY * r, 0, i, r) for i, r in C] + [(i * W, -PY * r, s, i, r) for (i, r), s in half.items()]
    def on(x, y):
        for cx, cy, s, _, _ in P:
            a, b = x - cx, y - cy
            if abs(a) <= W + 1e-4 and abs(a * .5 + b * W) <= W + 1e-4 and abs(a * .5 - b * W) <= W + 1e-4 and a * s >= -1e-4: return True
        return False
    front = [((cx, cy - 1), (cx + e * W, cy - .5)) for cx, cy, s, i, r in P for e in (-1, 1) if s in (0, e) and (i + e, r + 1) not in C and half.get((i + e, r + 1)) != -e]
    def near(px, py):
        for (ax, ay), (bx, by) in front:
            dx, dy = bx - ax, by - ay; f = max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
            if math.hypot(px - ax - f * dx, py - ay - f * dy) < .05: return True
        return False
    bad = 0
    for i, r in C:
        cx, cy = i * W + .013, -PY * r + .007
        for k in range(n):
            a = (k + .37) * math.tau / n; dx, dy = math.cos(a), math.sin(a); h = t.ray_cast(Vector((cx, cy, .2)), Vector((dx, dy, 0)), 40)
            if h[0] is not None and all(on(cx + dx * u, cy + dy * u) for u in [j * .2 for j in range(1, int((h[3] - .12) / .2) + 1)] + [max(0, h[3] - .12)]): continue
            u = 0
            while on(cx + dx * u, cy + dy * u): u += .02
            if h[0] is not None and h[3] < u + .12: continue
            bad += not near(cx + dx * u, cy + dy * u)
    return bad

BASE = {(q, r) for r in range(3) for q in range(3 - r % 2)}                    # başlangıç salonu
GROW = [(3, 0), (2, 1), (3, 2), (1, 3), (0, 3), (2, 3)]                       # salonun 6 hücresi (tasarımdaki açılış sırası)
GUEST, CELLAR = [(-1, 0), (-2, 0), (-2, 1)], [(4, 0), (5, 0), (4, 1)]
def tavern_shell(opened, sides=(), gecit="gecit_kapi", locked=()):
    """Oyundaki salon: açılmış hücrelere göre kabuk. Oda hücresi açılınca bölünen geçit hücresi kendiliğinden gelir"""
    o, sd = set(opened), set(sides); C = BASE | o | sd; walls, halves = [], {}; stone = {(2, 0), (1, 3) if (1, 3) in o else (1, 2)} | (sd & set(CELLAR))
    mods = {(i - 1, 0): m for i, m in enumerate(["duvar", "duvar", "duvar_pencere", "duvar_kapi", "duvar", "duvar", "duvar_pencere", "duvar_payanda"])}
    mods.update({(i - 5, 0): m for i, m in enumerate(["duvar_payanda", "duvar_pencere", "duvar", "duvar_pencere"])}); mods.update({(7 + i, r): "duvar_tas" for i in range(4) for r in (0, 1)})
    if sd & set(GUEST):
        C.add((-1, 1)); stone.add((-1, 1)); walls.append((-1, 1, gecit))
        if (-1, 0) in sd: walls.append((0, 0, "kenar"))
        if {(-2, 0), (-2, 1)} <= sd: halves[(-3, 1)] = 1
    if sd & set(CELLAR):
        C.add((3, 1)); stone.add((3, 1)); walls.append((3, 1, gecit))
        if (4, 0) in sd: walls.append((4, 0, "kenar"))
        if {(5, 0), (4, 1)} <= sd: halves[(5, 1)] = -1
    return shell(C, stone, halves, mods, walls, (), locked)
def subsets(L): return [[c for k, c in enumerate(L) if n >> k & 1] for n in range(1 << len(L))]

def grow(seed, n=None, wide=5, deep=4):
    """Rastgele bağlı oda şekli"""
    g = random.Random(seed); n = n or g.randint(6, 14); C = {(2, 1)}
    while len(C) < n:
        q, r = g.choice(sorted(C)); o = r % 2
        a = g.choice([(q + 1, r), (q - 1, r), (q + o, r - 1), (q + o - 1, r - 1), (q + o, r + 1), (q + o - 1, r + 1)])
        if 0 <= a[0] < wide and 0 <= a[1] < deep: C.add(a)
    return C

CH = {}
def purge():
    """Yalnız kendi sahnelerimizi boşaltır ve sahipsiz kalan ic_ verisini siler (kod değişince eski mesh kalmasın)"""
    for sc in bpy.data.scenes:
        if sc.name.startswith("HT_Taverna_"):
            for o in list(sc.collection.all_objects): bpy.data.objects.remove(o)
    for col in (bpy.data.meshes, bpy.data.lights, bpy.data.cameras, bpy.data.curves):
        for d in list(col):
            if d.name.startswith("ic_") and not d.users: col.remove(d)

def scene(name):
    """Kendi sahnemizi temizleyip yeniden açar; başka sahneye dokunmaz"""
    sc = bpy.data.scenes.get(name)
    if sc:
        for o in list(sc.collection.all_objects): bpy.data.objects.remove(o)
    else: sc = bpy.data.scenes.new(name)
    if not CH: CH.update({n: chars.MODELS["char_" + n]() for n in ("farmer", "miner", "lumberjack", "guest_a", "guest_b", "guest_c")})
    return sc

def node_mat(name, color=None, emit=None):
    m = bpy.data.materials.get(name)
    if not m:
        m = bpy.data.materials.new(name)
        if not m.node_tree: m.use_nodes = True
        p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); p.inputs["Roughness"].default_value = 1
        if color: p.inputs["Base Color"].default_value = (*color, 1)
        if emit: p.inputs["Emission Color"].default_value = (*emit, 1); p.inputs["Emission Strength"].default_value = 1
    return m

TILT = math.radians(43.35); UP = Vector((0, math.cos(TILT), math.sin(TILT))); AWAY = Vector((0, -math.sin(TILT), math.cos(TILT)))      # oyun kamerası: ~46.65 derece yükseliş
def stage(sc, center=(2.6, -1.35), width=15.5, sun=2.1, amb=.5, ground=True):
    """Kamera, güneş ve sunum fonu (oyun parçası değil)"""
    wn = "ic_dunya" if sun < 2.5 else "ic_dunya_acik"; w = bpy.data.worlds.get(wn) or bpy.data.worlds.new(wn)
    if not w.node_tree: w.use_nodes = True
    g = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND"); g.inputs[0].default_value = (.62, .62, .86, 1); g.inputs[1].default_value = amb; sc.world = w
    c = bpy.data.cameras.new("ic_kamera"); c.type = "ORTHO"; o = bpy.data.objects.new("ic_kamera", c); sc.collection.objects.link(o)
    o.rotation_euler = (TILT, 0, 0); sc.camera = o; aim(sc, center, width)
    l = bpy.data.lights.new("ic_gunes", "SUN"); l.energy = sun; l.color = (1, .85, .66); l.angle = .05; l.use_shadow = ground
    o = bpy.data.objects.new("ic_gunes", l); o.rotation_euler = (math.radians(42), 0, math.radians(-32)); sc.collection.objects.link(o)
    me = bpy.data.meshes.get("ic_fon") or bpy.data.meshes.new("ic_fon")
    if not me.vertices: me.from_pydata([(-60, -60, 0), (60, -60, 0), (60, 60, 0), (-60, 60, 0)], [], [(0, 1, 2, 3)]); me.materials.append(node_mat("ic_fon", (.115, .10, .17)))
    o = bpy.data.objects.new("ic_fon", me); sc.collection.objects.link(o)
    if ground: o.location.z = -.44
    else: o.rotation_euler = (TILT, 0, 0); o.location = -AWAY * 9
    r = sc.render; r.resolution_x, r.resolution_y = 1920, 1080; sc.view_settings.view_transform = "Standard"
def aim(sc, center, width): sc.camera.data.ortho_scale = width; sc.camera.location = Vector((center[0], 0, 0)) + UP * center[1] + AWAY * 40
def text(sc, s, pos, size=.17, align="CENTER"):
    t = bpy.data.curves.new("ic_yazi", "FONT"); t.body = s; t.size = size; t.align_x = align; t.materials.append(node_mat("ic_yazi", emit=(.95, .88, .72)))
    k = bpy.data.objects.new("ic_yazi", t); sc.collection.objects.link(k); k.rotation_euler = (TILT, 0, 0); k.location = pos

def place(rm, out):
    for n, x, y, z, rz in out: rm.p(n, x, y, z, rz)

# ---------- üç gelişim hali ----------
LO, HI = -W, 7 * W                               # salonun sol duvarı ve genişlemiş sağ duvarı
def counter(rm, big):
    rm.p("tezgah", 0, 0); rm.p("tezgah", 0, 0, rz=PI); rm.person("guest_c", .42, .33)
    for i in (-.5, .5): rm.p("raf", i * W, .5)
    rm.p("tezgah_musluk", -.42, .02, .37); rm.p("kupa", .1, -.08, .37); rm.p("mum", .72, -.04, .37); rm.lamp(.72, -.1, .75, 4)
    if big: rm.p("tezgah", PX, 0, rz=PI); rm.p("tezgah_gobek", PX, 0); rm.p("tabak", 1.2, -.04, .37); rm.p("kupa", 1.55, -.08, .37, 2)
def entrance(rm, c):
    x0, y0 = xy(*c); rm.p("paspas", x0, y0)
    for k, a in ((3, 0), (5, PI)): x, y = slot(*c, k, .72); rm.p("direk_fener", x, y, rz=a); rm.lamp(x + math.cos(a) * .12, y - .15, .5, 3)

def build_state(n, gecit="gecit_kapi"):
    sc = scene(f"HT_Taverna_{n}"); rm = Room(sc); stage(sc); M = xy; right = LO + PX * (3 if n == 1 else 4)
    out = tavern_shell(GROW if n > 1 else [], GUEST + CELLAR if n == 3 else [], gecit, {1: GROW, 2: GUEST + CELLAR, 3: []}[n])[0]
    place(rm, [("duvar", *p[1:]) if n == 3 and p[0] == "duvar_payanda" and p[1] > 0 else p for p in out])      # nişan asılan modül düz duvar olur
    counter(rm, n > 1)
    if n > 1: rm.p("fici", *slot(1, 0, 5, .72))
    # --- ocak ve müzik ---
    ox = PX * 2
    if n < 3: rm.p("odun_yigini", right - .34, -1.45, rz=PI / 2)
    if n == 1: rm.p("ocak_kucuk", ox, .5); rm.lamp(ox, -.14, .42, 26, .12); rm.p("fici", LO + .3, -1.25); rm.p("fici", LO + .3, -1.68)
    else:
        rm.p("ocak_buyuk", ox, .5); rm.p("kazan", *slot(2, 0, 5, .62)); rm.lamp(ox, -.32, .5, 46, .15)
        for x, k in ((-.6, "kupa"), (.55, "mum"), (.68, "kupa")): rm.p(k, ox + x, -.05, .87)
        sx = PX * 3; rm.p("sahne", sx, -.05); rm.p("davul", sx + .5, .18, .135)
        rm.person("guest_a", sx - .05, 0, .1, .135, arms=-.95, arm_l=-1.1); rm.p("lavta", sx - .1, -.2, .29, rot=(0, .95, .1))
        if n == 2: rm.p("fici", LO + .3, -1.62)
    rm.p("aplik", right - W if n > 1 else PX, .5); rm.lamp(right - W if n > 1 else PX, .3, .92, 5)
    e = (1, 2 if n == 1 else 3); ex, ey = M(*e); entrance(rm, e)
    # --- masalar ---
    if n == 1:
        rm.table(*M(1, 1), seats={180: "farmer", 60: "miner"}, stools=(300,), stuff=(("kupa", -.24, .06), ("kupa", .16, .18), ("tabak", 0, -.2)))
        rm.table(*M(0, 2), seats={60: "lumberjack"}, stools=(0, 240), stuff=(("kupa", .1, .2), ("tabak", -.18, .02)))
        rm.p("saksi", *slot(2, 2, 5)); rm.person("guest_b", ex + .1, ey + .25, -2.5)
    else:
        rm.table(*M(0, 1), seats={180: "farmer", 0: "guest_b"}, stools=(300,), stuff=(("kupa", -.24, .06), ("kupa", .24, .05), ("tabak", 0, -.2)))
        if n == 2: rm.table(*M(1, 1), seats={60: "miner"}, stools=(0, 240), stuff=(("kupa", .12, .2), ("tabak", -.16, .05)))
        else:
            dx, dy = M(1, 1); rm.table(dx, dy, "zar_masasi", seats={180: "miner", 60: "guest_b", 0: "farmer"}, stools=(300,), rug=True, candle=False)
            rm.p("zar", dx - .1, dy - .14, .292, .5, .15); rm.p("zar", dx + .12, dy - .05, .292, 1.2, .15)
        rm.avize(*M(1, 1), 2)
        rm.table(*M(2, 1), seats={120: "lumberjack"}, stools=(0, 300), stuff=(("kupa", -.14, .18), ("tabak", .16, 0)))
        rm.table(*M(0, 2), "masa_uzun", seats={0: "miner" if n == 3 else "farmer", 1: "lumberjack"}, stuff=(("kupa", -.3, .08), ("tabak", .28, .02), ("kupa", .42, -.1)))
        rm.table(*M(3, 2), seats={180: "farmer", 60: "miner"}, stools=(300,), stuff=(("kupa", -.22, .06), ("kupa", .12, .2), ("tabak", .08, -.18)))
        rm.table(*M(2, 3), "masa_fici", seats={180: "guest_b", 0: "miner" if n == 2 else "lumberjack"}, stuff=(("kupa", -.17, .05), ("kupa", .15, .08)))
        rm.person("guest_a" if n == 3 else "guest_b", ex, ey + .3, PI - .3); rm.p("saksi", *slot(0, 3, 3))
    if n == 3:
        rm.p("altin_kupa", ox, .09, .22); [rm.lamp(x * W + .1, -1.2, 1.05, 5) for x in (-1, 7)]; rm.p("nisan_yedi", 6.5 * W, .5)
        # misafir odası
        for q in (-2, -1): rm.p("yatak", M(q, 0)[0], -.05)
        kx = -3 * W; rm.p("komodin", kx, .3); rm.p("mum", kx, .28, .275); rm.lamp(kx, .02, .62, 13)
        rm.p("hali", *M(-2, 1)); rm.p("sandik", -5 * W + .38, -1.5); x, y = slot(-2, 1, 0); rm.p("samdan", x, y); rm.lamp(x, y - .15, .8, 5); rm.person("guest_b", M(-2, 1)[0] - .1, -1.5, .5)
        # kiler
        rm.p("fici_istifi", *M(4, 0)); rm.p("kiler_rafi", 9.5 * W, .5); rm.p("aski_et", 10.5 * W, .5); rm.p("fici", *slot(5, 0, 0, .55)); rm.p("cuval", *slot(5, 0, 5))
        rm.p("kasa", 11 * W - .62, -1.5); rm.p("cuval", 11 * W - .28, -1.35); rm.p("cuval", *slot(4, 1, 5)); rm.p("kasa", *slot(4, 1, 0), rz=PI / 3)
        rm.person("farmer", M(4, 1)[0] - .2, -1.5, -.5); rm.p("aplik", 9 * W, .5); rm.lamp(9 * W, .15, .9, 13)
    return sc

# ---------- denemeler ----------
def furnish(rm, C, seed):
    """Rastgele döşeme: kurallara uyan her yerleşim düzgün durmalı"""
    g = random.Random(seed); cells = sorted(C, key=lambda c: (c[1], c[0])); done = set()
    for i, r in cells:
        if (i - 1, r - 1) not in C and (i + 1, r - 1) not in C: x, y = i * W, -PY * r; rm.p("ocak_kucuk", x, y + .5); rm.lamp(x, y - .14, .42, 22, .12); done.add((i, r)); break
    pool = ["masa_altigen", "masa_uzun", "zar_masasi", "yatak", "fici_istifi", "sahne", "masa_fici", "slot", "slot", "avize", "", "tezgah"]; g.shuffle(pool)
    for n, (i, r) in enumerate(c for c in cells if c not in done):
        k = pool[n % len(pool)]; x, y = i * W, -PY * r; wall = not ((i - 1, r - 1) in C and (i + 1, r - 1) in C)
        rz = math.radians(g.choice([t for t in range(0, 360, 60) if k not in ITEMS or not wall or t in wall_turns(k)] or [0])); y -= wall_turns(k).get(round(math.degrees(rz)), 0) if wall and k in ITEMS else 0; free = [t for t in (0, 60, 180, 300) if not wall or t != 60]
        if k == "slot":
            for _, sx, sy in g.sample(slots(C, i, r), 2): rm.p(g.choice(["fici", "kasa", "cuval", "sandik", "saksi", "odun_yigini"]), sx, sy, rz=rz)
        elif k == "avize": rm.table(x, y, stools=(0, 180, 240)); rm.avize(x, y, g.choice((0, 2, 3, 5)))
        elif k == "tezgah":
            for t in g.choice(((0, 240), (180, 300))) if wall else (g.choice((0, 60, 180, 240)),): rm.p(k, x, y, rz=math.radians(t)); last = t
            if not wall: rm.p(k, x, y, rz=math.radians(last + 120))
            rm.p("tezgah_gobek", x, y)
        elif k[:4] in ("masa", "zar_"): rm.table(x, y, k, stools=free if k != "masa_uzun" else (), rz=rz if k == "masa_uzun" else 0)
        elif k: rm.p(k, x, y, rz=rz)

SEEDS = (3, 8, 11, 17, 21, 42)
def build_shapes():
    """6 rastgele oda; pencere, kapı ve payanda da rastgele"""
    sc = scene("HT_Taverna_Sekiller"); stage(sc, (12.5, -4.55), 29.5)
    for k, sd in enumerate(SEEDS):
        g = random.Random(sd); C = grow(sd, 8 + k); mods = {(m, r): g.choice(["duvar", "duvar", "duvar_payanda", "duvar_pencere", "duvar_kapi"]) for m in range(-2, 12) for r in range(4)}
        xs = [xy(*c)[0] for c in C]; rs = min(c[1] for c in C); rm = Room(sc, k % 3 * 10 + 2.5 - (min(xs) + max(xs)) / 2, -(k // 3) * 8.2 + rs * PY)
        out, J, half = shell(C, [c for c in C if g.random() < .2], mods=mods); place(rm, out); furnish(rm, J, sd)
    return sc

def hardest(n=6):
    """64 salon birleşiminden köşesi, ucu ve eki en çok olanlar; birbirine benzemeyenler seçilir"""
    P = sorted(subsets(GROW), key=lambda o: -sum(p[0] in ("kose_direk", "uc_direk", "yan_ek") for p in tavern_shell(o)[0])); pick = []
    for o in P:
        if all(len(set(o) ^ set(p)) >= 2 for p in pick): pick.append(o)
        if len(pick) == n: break
    return pick
def build_hard():
    sc = scene("HT_Taverna_Zor"); stage(sc, (12.6, -4.5), 28.5)
    for k, o in enumerate(hardest()):
        rm = Room(sc, k % 3 * 9.6 + .4, -(k // 3) * 8.0); place(rm, tavern_shell(o, locked=GROW)[0]); counter(rm, False); rm.p("ocak_kucuk", 2 * PX, .5); rm.lamp(2 * PX, -.14, .42, 26, .12)
        rm.table(*xy(1, 1), stools=(180, 60)); rm.table(*xy(0, 2), stools=(0, 60)); entrance(rm, (1, 3) if (1, 3) in o else (1, 2))
    return sc

def build_free():
    """Serbest döşeme örneği: girintili oda; döndürülmüş eşya, tezgâh köşesi, yatay alçak bölme"""
    sc = scene("HT_Taverna_Serbest"); rm = Room(sc); stage(sc, (3.9, -1.75), 13.6); M = xy
    cells = {(1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (3, 1), (0, 2), (1, 2), (2, 2), (3, 2), (4, 2), (2, 3), (3, 3), (0, 3)}
    mods = {(1, 0): "duvar_payanda", (2, 0): "duvar_pencere", (7, 1): "duvar_pencere", (-1, 2): "duvar_pencere"}
    place(rm, shell(cells, {(2, 0), (1, 2)}, mods=mods, low=[(4, 3), (7, 3)])[0])
    rm.p("ocak_kucuk", M(2, 0)[0], .5); rm.lamp(M(2, 0)[0], -.14, .42, 26, .12)
    x, y = M(1, 0); rm.p("sahne", x, y - .1); rm.person("guest_a", x, y, .1, .135, arms=-.95, arm_l=-1.1); rm.p("lavta", x - .05, y - .2, .29, rot=(0, .95, .1))
    x, y = M(0, 1); rm.p("tezgah", x, y); rm.p("tezgah", x, y, rz=-2 * PI / 3); rm.p("tezgah_gobek", x, y); rm.p("mum", x + .5, y, .37); rm.lamp(x + .5, y - .1, .75, 4); rm.p("raf", W * .5, y + .5); rm.person("guest_c", x - .35, y + .2, .5); rm.p("kupa", x + .25, y - .05, .37)
    rm.table(*M(1, 1), "masa_uzun", rz=PI / 3, seats={0: "miner", 3: "farmer"}, stuff=(("kupa", .1, .2),)); rm.p("fici", *slot(2, 1, 0)); rm.p("fici", *slot(2, 1, 3)); rm.p("odun_yigini", *slot(2, 1, 5), rz=PI / 3)
    rm.p("fici_istifi", *M(3, 1)); rm.table(*M(3, 2), "zar_masasi", rug=True, seats={0: "lumberjack", 120: "guest_b"}, stools=(240,), candle=False); rm.p("zar", M(3, 2)[0], M(3, 2)[1] - .08, .292, .5, .15); rm.avize(*M(3, 2), 0)
    rm.table(*M(2, 2), seats={120: "farmer", 0: "miner"}, stools=(240,), stuff=(("kupa", -.1, .2), ("tabak", .1, -.15))); rm.p("yatak", *M(3, 3), rz=PI / 3); rm.p("komodin", *slot(3, 3, 5)); rm.p("hali", *M(2, 3)); x, y = slot(2, 3, 5); rm.p("samdan", x, y); rm.lamp(x, y - .1, .8, 6)
    rm.p("sandik", *slot(4, 2, 0)); rm.p("saksi", *slot(4, 2, 5)); rm.p("saksi", *slot(0, 3, 3)); rm.p("kasa", *slot(0, 2, 2)); rm.p("cuval", *slot(0, 2, 3)); rm.p("bank", *M(0, 3)); rm.person("lumberjack", *M(1, 2), 2.6)
    return sc

def build_turns():
    """Serbest eşyalar altı yönde, birer hücre üstünde"""
    sc = scene("HT_Taverna_Donus"); rows = ["masa_altigen", "masa_uzun", "masa_fici", "zar_masasi", "tezgah", "yatak", "fici_istifi", "avize", "samdan", "sandik", "komodin", "kasa", "odun_yigini", "direk_fener"]
    stage(sc, (10.6, -4.35), 26.0, sun=3, amb=.6)
    for n, k in enumerate(rows):
        bx, y = n // 7 * 13.0, -(n % 7) * 2.05; text(sc, k.replace("_", " "), (bx - 1.0, y, .1), .26, "RIGHT")
        for i in range(6):
            x = bx + i * 1.8; rz = i * PI / 3; rm = Room(sc); rm.p("zemin_tas", x, y); ox, oy = (0, 0) if ITEMS[k][0] == "hücre" else (math.cos(PI / 6) * .6, -math.sin(PI / 6) * .6)
            rm.p(k, x + ox, y + oy, rz=rz)
            if k == "masa_altigen": [rm.p("tabure", x + math.cos(a) * .56, y + math.sin(a) * .56, rz=a) for a in (rz, rz + 2 * PI / 3)]
            if k == "masa_uzun": [rm.p("bank", x - math.sin(rz) * s * .36, y + math.cos(rz) * s * .36, rz=rz) for s in (-1, 1)]
            if k == "tezgah": rm.p(k, x, y, rz=rz + 2 * PI / 3); rm.p("tezgah_gobek", x, y)
    return sc

def build_sheet():
    """Parça tablosu: oyun açısı, ad ve üçgen sayısı"""
    sc = scene("HT_Taverna_Parcalar"); rm = Room(sc); cols = 12; cw, ch = 1.95, 1.93; names = list(NAMES); rows = -(-len(names) // cols)
    stage(sc, (0, -(rows - 1) / 2 * ch - .1), cols * cw + .3, sun=3.0, amb=.6, ground=False)
    for i, n in enumerate(names):
        me = part(sc, n); rz = -.75 if n[:3] in ("yan", "gec") else 0; m = Matrix.Rotation(rz, 3, "Z"); q = [m @ v.co for v in me.vertices]
        e = max(max(p.x for p in q) - min(p.x for p in q), max(p.dot(UP) for p in q) - min(p.dot(UP) for p in q))
        s = min(max(1, .85 / e), 1.35 / e); q = [p * s for p in q]      # tabloda okunsun diye küçükler büyütülür
        x0, x1 = min(p.x for p in q), max(p.x for p in q); v0, v1 = min(p.dot(UP) for p in q), max(p.dot(UP) for p in q)
        cx, cv = (i % cols - (cols - 1) / 2) * cw, -(i // cols) * ch; rm.p(n, 0, 0, 0, rz, s).location = Vector((cx - (x0 + x1) / 2, 0, 0)) + UP * (cv - (v0 + v1) / 2 + .12)
        text(sc, f"{n.replace('_', ' ')}\n{TRI[n]}", Vector((cx, 0, 0)) + UP * (cv - .82) + AWAY * 6)
    return sc

def check(count=100):
    """Ölçü ve kapanma denetimi; ekrana basar, hata sayısını döner"""
    err = 0
    for n in NAMES:
        t = geo(n).tris(); err += t > 500
        if t > 500: print("IC HATA üçgen", n, t)
    for n, (yer, *_) in ITEMS.items():
        v = geo(n).v; hexn = max(max(abs(p.x), abs(p.x * .5 + p.y * W), abs(p.x * .5 - p.y * W)) for p in v) / W; rad = max(math.hypot(p.x, p.y) for p in v); z0 = min(p.z for p in v); bad = None
        if yer == "hücre" and hexn > (1.02 if n == "tezgah" else 1): bad = f"hücreyi aşıyor {hexn:.2f}"
        if yer == "köşe" and rad > W * .4 + .001: bad = f"köşe yuvasını aşıyor {rad:.2f} > {W * .4:.2f}"
        if yer in ("hücre", "köşe", "zemin", "üst") and not -.021 <= z0 <= .02: bad = f"taban z={z0:.3f}"
        if yer.startswith("duvar") and (max(p.y for p in v) > .06 or max(abs(p.x) for p in v) > (W if "hücre" in yer else W / 2)): bad = f"duvar modülünü aşıyor y={max(p.y for p in v):.2f} x={max(abs(p.x) for p in v):.2f}"
        if bad: print("IC UYARI", n, bad); err += 1
    broken = [n for n, *_ in shell(BASE)[0]]; drop = lambda k: leaks([p for p in shell(BASE)[0] if p[0] != k], *shell(BASE)[1:])
    print("IC OZDENETIM parça silinince yakalanan ışın:", {k: drop(k) for k in ("duvar", "yan_inis", "yan_alcak", "yan_yarim")})
    tests = {"salon 64": [tavern_shell(o) for o in subsets(GROW)], "yan oda 64": [tavern_shell(GROW, s) for s in subsets(GUEST + CELLAR)], f"rastgele {count}": [shell(grow(s)) for s in range(count)], "goruntudeki 6": [shell(grow(sd, 8 + k)) for k, sd in enumerate(SEEDS)]}
    for t, L in tests.items():
        r = [leaks(*x) for x in L]; err += sum(map(bool, r)); print("IC KAPANMA", t, "| deneme", len(r), "| açık veren", sum(map(bool, r)), "| kaçan ışın", sum(r), [i for i, k in enumerate(r) if k][:10])
    print("IC DENETIM hata", err); return err

def table_rows():
    size = lambda n: "{:.2f} x {:.2f} x {:.2f}".format(*[max(p[i] for p in geo(n).v) - min(p[i] for p in geo(n).v) for i in range(3)])
    def turns(n, y):
        if y != "hücre": return "yuva y 0.2" if y == "köşe" else "-"
        t = wall_turns(n); p = max(t.values()); return ("hepsi" if len(t) == ITEMS[n][1] else ", ".join(map(str, t))) + (f"; {p:.2f} öne" if p else "")
    a = ["| Ad | Boyut (x, y, z) | Yer | Dönüş | Arka duvarlı hücrede | Oturma noktası / not | Üçgen |", "|---|---|---|---|---|---|---|"] + [f"| `{n}` | {size(n)} | {y} | { {6: '6 yön', 4: '0, 120, 180, 300', 1: 'yalnız 0'}[d] } | {turns(n, y)} | {t} | {geo(n).tris()} |" for n, (y, d, t) in ITEMS.items()]
    b = ["| Ad | Boyut (x, y, z) | Ne zaman | Üçgen |", "|---|---|---|---|"] + [f"| `{n}` | {size(n)} | {t} | {geo(n).tris()} |" for n, t in [*WALLS.items(), *((f, "zemin") for f in FLOORS)]]
    return "\n".join(a), "\n".join(b)

def show(n):
    """Canlı oturumda sahneyi kamera bakışıyla göster"""
    w = bpy.context.window; w.scene = bpy.data.scenes[f"HT_Taverna_{n}"]
    for a in w.screen.areas:
        if a.type == "VIEW_3D": s = a.spaces[0]; s.region_3d.view_perspective = "CAMERA"; s.shading.type = "RENDERED"

def render(sc, path, samples=64):
    sc.render.engine = "CYCLES"; sc.cycles.samples = samples; sc.cycles.use_denoising = True; sc.render.filepath = path
    sc.render.image_settings.file_format = "PNG"; bpy.ops.render.render(write_still=True, scene=sc.name)

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; out = os.path.abspath(a[0]); os.makedirs(out, exist_ok=True)
    want = a[1:] or ["denetim", "1", "2", "3", "yakin", "gecit", "zor", "sekil", "serbest", "donus", "parca"]; to = lambda n: os.path.join(out, n + ".png")
    if "denetim" in want: check()
    if "tablo" in want: open(os.path.join(out, "tablo.md"), "w", encoding="utf8").write("\n\n".join(table_rows()))
    for i, n in ((1, "hal_1_baslangic"), (2, "hal_2_orta"), (3, "hal_3_ileri")):
        if str(i) in want: render(build_state(i), to(n))
    if "yakin" in want:
        for i, c, w in ((1, (1.73, -.95), 8.6), (3, (2.6, -.95), 9.6)): sc = build_state(i); aim(sc, c, w); render(sc, to(f"yakin_hal_{i}"))
    if "gecit" in want:
        for k in ("gecit_kemer", "gecit_kapi"): sc = build_state(3, k); aim(sc, (-1.2, -.55), 6.2); render(sc, to(k))
    for k, f, n in (("zor", build_hard, "deneme_salon_en_zor_6"), ("sekil", build_shapes, "deneme_rastgele_odalar"), ("serbest", build_free, "ornek_serbest_doseme"), ("donus", build_turns, "deneme_donusler"), ("parca", build_sheet, "parca_tablosu")):
        if k in want: render(f(), to(n))

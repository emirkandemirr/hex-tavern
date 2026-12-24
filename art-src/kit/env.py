"""Zemin, doğa ve taşınan yükler.
blender -b -P art-src/kit/env.py [-- --out klasör] [model1 model2 ...]   (argüman yoksa hepsi; --out yoksa Assets/Models)"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import B, export
from mathutils import Vector

TAU = math.tau

def patch(b, pts, z, c, h=.012):
    """Zemine yatık ince leke: üst yüz + kısa etek (dışbükey çokgen, saat yönü tersi)"""
    n = len(pts)
    V = [(x, y, z - .02) for x, y in pts] + [(x, y, z + h) for x, y in pts]
    F = [tuple(reversed(range(n))), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return b.add(V, F, c)

def oval(x, y, rx, ry, rz=0, n=7, rnd=None, jit=.1):
    out = []
    for i in range(n):
        a = i * TAU / n; k = 1 + (rnd.uniform(-jit, jit) if rnd else 0)
        px, py = math.cos(a) * rx * k, math.sin(a) * ry * k
        out.append((x + px * math.cos(rz) - py * math.sin(rz), y + px * math.sin(rz) + py * math.cos(rz)))
    return out

def hexring(r, rnd=None, jit=0.0):
    """Köşe + kenar ortası, 12 nokta; oynama yalnız içe doğru"""
    out = []
    for i in range(12):
        a = math.pi / 6 + i * math.pi / 6
        k = r * (1 if i % 2 == 0 else math.cos(math.pi / 6)) - (rnd.uniform(0, jit) if rnd else 0)
        out.append((math.cos(a) * k, math.sin(a) * k))
    return out

def tuft(b, x, y, rnd, h=.085, n=4):
    """Onaylı tile_grass'taki gibi yelpaze ot: her yaprak 4 üçgenlik sivri koni"""
    for i in range(n):
        a = i * TAU / n + rnd.uniform(-.4, .4); t = rnd.uniform(.25, .5)
        b.frustum((x + math.cos(a) * .012, y + math.sin(a) * .012, 0), .013, 0, h * rnd.uniform(.75, 1.1),
                  rnd.choice(["grass", "grass2", "grass2+"]), n=3, rot=(-math.sin(a) * t, math.cos(a) * t, 0), phase=a)

def pebble(b, x, y, r, rnd):
    b.blob((x, y, r * .35), r, "stone", seed=rnd.randrange(999), jitter=.18, sub=0, squash=(1.15, .95, .7), colors=["stone", "stone+", "stone-"])

def dirt(kind):
    rnd = random.Random({"a": 3, "b": 11, "c": 23, "d": 31}[kind])
    b = B().hexslab(top="grass", side="grass")
    patch(b, hexring(.94, rnd, .03), 0, "dirt")
    z = .012                                               # toprak üst yüzü
    P = lambda x, y, rx, ry, rz, c: patch(b, oval(x, y, rx, ry, rz, 7, rnd), z, c, .006)
    if kind == "a":                                        # birkaç taş
        P(-.30, .32, .24, .15, .4, "dirt-")
        for x, y, r in ((-.42, .36, .065), (-.32, .42, .04), (.42, -.36, .05), (.50, -.27, .032), (-.12, -.55, .035)): pebble(b, x, y, r, rnd)
    elif kind == "b":                                      # eski saban izi
        for i, (y, w) in enumerate(((-.40, .30), (-.27, .42), (-.14, .36))):
            patch(b, oval(-.08 + i * .05, y, w, .028, .06, 6, rnd, .06), z, "dirt-", .006)
        pebble(b, .40, .42, .036, rnd)
    elif kind == "c":                                      # seyrek ot
        P(.36, .30, .17, .11, .6, "grass"); P(-.20, -.30, .24, .14, -.3, "dirt-")
        for x, y in ((.30, .34), (.42, .24), (-.46, .22), (-.05, -.58)): tuft(b, x, y, rnd)
    else:                                                  # patika: basılmış açık iz
        up, dn = [], []
        for i in range(8):
            t = i / 7; x = -.60 + t * 1.2; y = math.sin(t * 5.2) * .13 - .02; w = (.03, .07, .085, .075, .09, .08, .065, .025)[i]
            up.append((x, y + w)); dn.append((x, y - w))
        patch(b, dn + up[::-1], z, "dirt+", .006)
        pebble(b, -.36, .34, .036, rnd)
        tuft(b, .52, -.30, rnd, .07, 3)
    return b

def wheat():
    rnd = random.Random(7)
    b = B().hexslab(top="grass", side="grass")
    patch(b, hexring(.93), 0, "dirt2")
    rows = 8
    for r in range(rows):
        y = -.665 + r * .19
        lim = min(.745, 1.732 * (.885 - abs(y)))
        # sürülmüş toprak sırtı (önceki modeldeki gibi)
        x0, x1, w, h = -lim - .03, lim + .03, .062, .045
        b.add([(x0,y-w,0),(x1,y-w,0),(x1,y+w,0),(x0,y+w,0),(x0+.03,y-w*.5,h),(x1-.03,y-w*.5,h),(x1-.03,y+w*.5,h),(x0+.03,y+w*.5,h)],
              [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)], "dirt2+")
        n = max(3, round(2 * lim / .094))
        for i in range(n):
            x = -lim + 2 * lim * i / (n - 1) + rnd.uniform(-.015, .015); yy = y + (.022 if i % 2 else -.022)
            h = rnd.uniform(.175, .235); lx, ly = rnd.uniform(-.035, .035), rnd.uniform(-.045, .005)
            b.add([(x-.011,yy-.009,.02),(x+.011,yy-.009,.02),(x,yy+.012,.02),(x+lx*.6,yy+ly*.6,h)], [(2,1,0),(0,1,3),(1,2,3),(2,0,3)], "wheat2")
            bx, by, k = x + lx * .5, yy + ly * .5, rnd.uniform(.034, .040)
            c = rnd.choice(["wheat", "wheat", "wheat+", "wheat2+"])
            m = Vector((x + lx * .8, yy + ly * .8, h)); a = rnd.uniform(0, 1.5)
            V = [(bx, by, h - .095)] + [(m.x + math.cos(a + j * TAU / 4) * k, m.y + math.sin(a + j * TAU / 4) * k, h) for j in range(4)] + [(x + lx * 1.5, yy + ly * 1.5, h + .125)]
            b.add(V, [(0, 1 + (j + 1) % 4, 1 + j) for j in range(4)] + [(1 + j, 1 + (j + 1) % 4, 5) for j in range(4)], c)
    return b

# --- taşınan yükler: köken taban ortası, uzun kenar X ekseninde (işçinin eni) ---
def carry_wood():
    b = B()
    for y, z, L, c in ((-.036, .034, .23, "wood"), (.036, .034, .21, "timber+"), (0, .095, .22, "wood-")):
        o = len(b.c); b.frustum((-L / 2, y, z), .036, .036, L, c, n=6, top="wheat+", rot=(0, math.pi / 2, 0)); b.c[o] = "wheat+"
    for x in (-.055, .055):                                # ip
        q = [(-.056, -.001), (.056, -.001), (.077, .034), (.038, .115), (.02, .131), (-.02, .131), (-.038, .115), (-.077, .034)]
        n = len(q); V = [(x - .008, *p) for p in q] + [(x + .008, *p) for p in q]
        b.add(V, [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], "cream-")
    return b

def carry_wheat():
    b = B(); rot = (0, math.pi / 2, 0); z = .055
    b.frustum((-.12, 0, z), .05, .027, .10, "wheat2", n=7, rot=rot)
    b.frustum((-.025, 0, z), .034, .034, .022, "roof", n=7, rot=rot)
    b.frustum((-.004, 0, z), .027, .052, .07, "wheat2", n=7, rot=rot)
    for i in range(7):
        a = i * TAU / 7; r = .036 if i else 0
        y, zz = math.cos(a) * r, z + math.sin(a) * r
        b.frustum((.05, y, zz), .021, 0, .085, "wheat+" if i % 2 else "wheat", n=4, rot=(0, math.pi / 2, math.cos(a) * .3))
    return b

def carry_stone():
    b = B()
    for x, y, z, r, s in ((-.062, 0, .045, .058, 4), (.055, -.012, .042, .056, 9), (0, .01, .105, .05, 15)):
        b.blob((x, y, z), r, "stone", seed=s, jitter=.13, sub=0, squash=(1.05, .95, .88), colors=["stone", "stone+", "stone+", "stone-"])
    b.box((.02, -.055, .028), (.06, .05, .05), "stone2+", rot=(.1, .1, .5))
    return b

# --- göl ve av yeri (0.7.0): tarla gibi hücrenin tamamı ---
def fish(b, x, y, z, L, rz=0, tilt=0, c=("stone+", "cream", "stone2")):
    """Yan duran balık: iki uçlu gövde, kuyruk, göz. L boy, rz yön"""
    from mathutils import Matrix
    f = B(); r = L * .20
    pts = [(-.50, .10), (-.25, .75), (.05, 1.0), (.32, .55)]
    V = [(L * u, 0, r * k) for u, k in pts] + [(L * u, 0, -r * k) for u, k in pts] + [(L * u, -r * .42 * k, 0) for u, k in pts] + [(L * u, r * .42 * k, 0) for u, k in pts] + [(-L * .56, 0, 0), (L * .44, 0, 0)]
    F, C = [], []
    for i in range(3):
        for a, s in ((0, c[0]), (4, c[1])):
            F += [(a + i, a + i + 1, 8 + i + 1, 8 + i), (a + i, a + i + 1, 12 + i + 1, 12 + i)]; C += [s, s]
    for i, t in ((0, 16), (3, 17)): F += [(i, 8 + i, t), (i, 12 + i, t), (4 + i, 8 + i, t), (4 + i, 12 + i, t)]; C += [c[0], c[0], c[1], c[1]]
    f.add(V, F, C)
    f.add([(L * .34, -.008, 0), (L * .62, -.008, r * 1.05), (L * .52, -.008, 0), (L * .62, -.008, -r * 1.05), (L * .34, .008, 0), (L * .62, .008, r * 1.05), (L * .52, .008, 0), (L * .62, .008, -r * 1.05)],
          [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], c[2])
    f.add([(-L * .12, -.006, r * .85), (L * .20, -.006, r * .7), (L * .16, -.006, r * 1.35), (-L * .12, .006, r * .85), (L * .20, .006, r * .7), (L * .16, .006, r * 1.35)], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], c[2])
    f.box((-L * .36, 0, r * .18), (L * .05, r * .62, L * .05), "timber-")
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(tilt, 4, "Y")
    return b.add(f.v, f.f, list(f.c), M)

def lake():
    """Göl: kumlu kıyı, basamaklı su, iskele, saz, nilüfer ve sıçrayan balık"""
    rnd = random.Random(11); b = B().hexslab(top="grass", side="grass")
    patch(b, hexring(.90, rnd, .05), 0, "cream-", .012)
    patch(b, hexring(.80, rnd, .07), .004, "water+", .014)
    patch(b, [(x * 1.0 + .02, y - .01) for x, y in hexring(.68, rnd, .08)], .010, "water", .016)
    patch(b, oval(.06, -.04, .38, .30, .3, 9, rnd, .10), .016, "water-", .018)
    for x, y, L, a in ((-.42, -.28, .20, .1), (-.34, -.34, .11, .1), (.44, .16, .16, -.2), (.05, .47, .15, .15), (-.02, -.46, .17, 0), (.08, -.51, .09, 0), (-.46, .24, .12, 0)): b.box((x, y, .036), (L, .020, .008), "cream+", rot=(0, 0, a))      # parıltı
    # iskele
    for i in range(6): b.box((-.20 + rnd.uniform(-.008, .008), .60 - i * .105, .105), (.25, .088, .024), ("wood", "wood+", "wood-")[i % 3], rot=(0, 0, rnd.uniform(-.03, .03)))
    for sx in (-1, 1):
        for y in (.10, .58): b.frustum((-.20 + sx * .10, y, -.01), .022, .020, .17, "timber", n=6, top="timber+")
    for cx, cy, k in ((.56, .36, 6), (-.62, -.10, 5), (.30, -.62, 5)):      # saz öbekleri
        for i in range(k):
            x, y, h = cx + rnd.uniform(-.09, .09), cy + rnd.uniform(-.07, .07), rnd.uniform(.20, .32)
            b.beam((x, y, 0), (x + rnd.uniform(-.03, .03), y, h), .014, rnd.choice(["leaf2-", "leaf", "leaf2"]))
            if i % 2: b.frustum((x, y, h * .78), .020, .018, .075, "timber+", n=5)
    for x, y, r in ((.36, -.36, .075), (.48, -.26, .055), (-.40, .10, .06)): patch(b, oval(x, y, r, r * .92, 0, 7), .030, "leaf2", .010)
    b.blob((.36, -.36, .058), .028, "cream+", seed=2, sub=0, squash=(1, 1, .8), colors=["cream+"])
    for r in (.15,):                                       # halka ve sıçrayan balık
        P = oval(.14, -.08, r, r * .8, 0, 8)
        for p, q in zip(P, P[1:] + P[:1]): b.beam((*p, .040), (*q, .040), .016, "cream")
    fish(b, .13, -.08, .23, .38, .25, .75)
    pebble(b, .66, -.24, .05, rnd); pebble(b, -.66, .30, .045, rnd); pebble(b, .02, -.74, .04, rnd)
    return b

def deer(b, x, y, rz, s=1.0):
    """Geyik: yandan okunur; baş kalkık, çatal boynuz"""
    from mathutils import Matrix
    d = B(); c, k = "wood", "wood-"
    d.box((0, 0, .235), (.24, .105, .115), c, rot=(0, -.05, 0), top="wood+"); d.box((.0, 0, .185), (.19, .085, .03), "cream-")
    for lx, ly in ((-.09, -.032), (-.09, .032), (.09, -.032), (.09, .032)): d.beam((lx, ly, .20), (lx * 1.06, ly, .055), .034, k); d.beam((lx * 1.06, ly, .06), (lx * 1.06, ly, 0), .028, "timber-")
    d.beam((-.10, 0, .25), (-.165, 0, .385), .070, c, .062); d.box((-.195, 0, .405), (.105, .062, .062), "wood+", rot=(0, .25, 0)); d.box((-.248, 0, .390), (.026, .04, .034), "timber-")
    for t in (-1, 1):
        d.box((-.150, t * .048, .432), (.022, .05, .03), k, rot=(t * .5, 0, 0)); d.box((-.205, t * .033, .418), (.016, .008, .018), "timber-")
        a = (-.160, t * .020, .435); m = (-.135, t * .062, .510); e = (-.165, t * .092, .590)
        d.beam(a, m, .017, "cream-"); d.beam(m, e, .014, "cream-"); d.beam(m, (-.205, t * .070, .555), .013, "cream-"); d.beam((-.150, t * .078, .552), (-.108, t * .100, .600), .012, "cream-")
    d.box((.128, 0, .262), (.03, .036, .05), "cream+", rot=(0, .4, 0))
    b.add([v * s for v in d.v], d.f, list(d.c), Matrix.Translation((x, y, .0)) @ Matrix.Rotation(rz, 4, "Z")); return b

def bush(b, x, y, r, seed):
    b.blob((x, y, r * .62), r, "leaf", seed=seed, jitter=.10, sub=0, squash=(1.1, 1, .85), colors=["leaf", "leaf+", "leaf-"])
    b.blob((x + r * .7, y - r * .3, r * .45), r * .66, "leaf", seed=seed + 1, jitter=.10, sub=0, squash=(1.1, 1, .8), colors=["leaf", "leaf+"])

def hunt():
    """Av yeri: koyu otlu açıklık, çalılar, devrik kütük, bir geyik ve bir tavşan"""
    rnd = random.Random(23); b = B().hexslab(top="grass2", side="grass")
    patch(b, oval(.04, -.10, .58, .46, .2, 10, rnd, .08), 0, "grass2-", .012); patch(b, oval(-.10, -.30, .30, .16, .1, 8, rnd, .1), .008, "dirt+", .012)
    for x, y, r, s in ((-.52, .34, .17, 3), (.50, .40, .19, 8), (.02, .60, .15, 14), (.62, -.26, .13, 21)): bush(b, x, y, r, s)
    for x, y, h in ((-.24, .56, .62), (.30, .62, .50)):     # iki çam
        b.frustum((x, y, 0), .040, .032, .14, "timber", n=6)
        for i in range(3): b.frustum((x, y, .10 + i * h * .24), .19 - i * .048, .02, h * .36, ("leaf-", "leaf-", "leaf")[i], n=7, phase=i * .4)
    b.frustum((-.62, -.22, .055), .058, .052, .30, "timber+", n=7, top="wheat+", rot=(0, math.pi / 2, .5))
    deer(b, .12, .02, .25, 1.25)
    x, y = -.30, -.42                                       # tavşan
    b.blob((x, y, .055), .06, "plaster-", seed=4, sub=0, jitter=.05, squash=(1.35, .9, 1), colors=["plaster-", "cream-"]); b.blob((x - .07, y, .10), .036, "plaster-", seed=5, sub=0, jitter=.04, colors=["plaster-"])
    for t in (-1, 1): b.beam((x - .062, y + t * .014, .125), (x - .045, y + t * .022, .195), .014, "cream-")
    b.blob((x + .082, y, .062), .022, "cream+", seed=1, sub=0, colors=["cream+"])
    for x, y in ((.40, -.52), (-.10, -.66), (.70, .06), (-.72, .05), (.22, -.42), (-.44, -.56)): tuft(b, x, y, rnd, .10, 5)
    return b

def carry_fish():
    b = B(); b.beam((-.12, 0, .150), (.12, 0, .150), .016, "wood")
    for x, z in ((-.062, .072), (.020, .066), (.086, .074)): fish(b, x, 0, z, .150, 0, math.pi / 2)
    return b

def haunch(b, k=1.0, c="roof"):
    """But: iri et, ucunda kemik"""
    b.frustum((-.10 * k, 0, .062 * k), .034 * k, .066 * k, .07 * k, c, n=8, rot=(0, math.pi / 2, 0)); b.frustum((-.03 * k, 0, .062 * k), .066 * k, .056 * k, .06 * k, c + "+", n=8, rot=(0, math.pi / 2, 0))
    b.frustum((.03 * k, 0, .062 * k), .056 * k, .022 * k, .06 * k, c, n=8, rot=(0, math.pi / 2, 0)); b.frustum((.085 * k, 0, .062 * k), .014 * k, .013 * k, .055 * k, "cream", n=6, rot=(0, math.pi / 2, 0))
    for y in (-.015, .015): b.blob((.145 * k, y * k, .062 * k), .021 * k, "cream+", seed=3, sub=0, jitter=.04, colors=["cream+", "cream"])
    b.frustum((-.107 * k, 0, .062 * k), .028 * k, .034 * k, .008 * k, "cream-", n=8, rot=(0, math.pi / 2, 0))
    return b

def carry_game(): return haunch(B(), 1.05)

def grapes(b, x, y, z, seed=1):
    """Salkım: aşağı incelen iki koyu kırmızı topak (palette mor yok)"""
    b.blob((x, y, z), .056, "roof-", seed=seed, sub=0, jitter=.14, colors=["roof-", "roof-", "roof"]); b.blob((x + .004, y, z - .062), .036, "roof-", seed=seed + 5, sub=0, jitter=.12, colors=["roof-", "roof"])
    return b

def carry_grape(n=13):
    """Üzüm dolu hasır sepet"""
    b = B(); b.frustum((0, 0, 0), .070, .098, .085, "wheat2", n=8, top="timber"); b.frustum((0, 0, .072), .104, .104, .020, "wheat2-", n=8, top="timber")
    rnd = random.Random(5)
    for i in range(n): a = i * 2.4; r = .018 * math.sqrt(i * 13 / n) * 1.15; b.blob((math.cos(a) * r, math.sin(a) * r, .118 - r * .35), .030 * math.sqrt(13 / n), "roof-", seed=i, sub=0, jitter=.05, colors=["roof-", "roof"])
    b.box((.05, -.03, .150), (.07, .05, .010), "leaf+", rot=(.2, .3, .4)); b.beam((0, 0, .13), (.01, 0, .175), .012, "timber+")
    return b

def vineyard():
    """Bağ: toprak sıralar üstünde üç çardak, asma ve salkımlar, bir sepet"""
    rnd = random.Random(31); b = B().hexslab(top="grass", side="grass")
    patch(b, hexring(.84, rnd, .04), 0, "dirt+", .010)
    for j, (y, w) in enumerate(((.42, .44), (.0, .62), (-.42, .44))):
        patch(b, [(-w - .08, y - .085), (w + .08, y - .085), (w + .10, y + .07), (-w - .10, y + .07)], .006, "dirt", .022)
        n = 3 if w < .5 else 4; X = [-w + i * 2 * w / (n - 1) for i in range(n)]
        for x in X: b.beam((x, y, 0), (x + rnd.uniform(-.01, .01), y, .37), .034, "timber")
        for z in (.20, .34): b.beam((-w - .04, y, z), (w + .04, y, z), .016, "wood+")
        m = int(w * 2 / .17)
        for i in range(m + 1):
            x = -w + i * 2 * w / m; z = .33 + rnd.uniform(-.02, .03)
            b.blob((x, y + rnd.uniform(-.02, .03), z), rnd.uniform(.080, .100), "leaf", seed=j * 20 + i, jitter=.14, sub=0, squash=(1.1, .8, .8), colors=["leaf", "leaf+", "leaf2"])
            if i % 2 == 0: b.beam((x, y, 0), (x + .02, y + .01, .28), .022, "timber+")
            else: grapes(b, x, y - .075, .262, seed=i + j * 9)
    c = carry_grape(6); b.merge(c, (.56, -.62, .004), .4, 1.15)
    for x, y in ((-.62, -.52), (.74, .10)): tuft(b, x, y, rnd, .09, 4)
    return b

# --- taş yol: zemin hücresinin üstüne konan ince parça (studio/tasarim/gorevler.md 8) ---
# Ad = kolların yönleri: 0 = +X, her adım 60 derece saat yönünün tersi (Godot'ta Y ekseninde +60). prop_road_013 = 0, 1 ve 3 yönüne kol.
# 64 birleşimin hepsi bu 14 parçanın 60 derecelik dönüşleriyle kurulur. Ağızlar kenar ortasında, hepsi aynı kesitte biter.
ROADS = ["", "0", "01", "02", "03", "012", "013", "014", "024", "0123", "0124", "0134", "01234", "012345"]
R_EDGE = .985 * math.cos(math.pi / 6)
R_W, R_BASE, R_TOP, R_GAP = .185, .030, .046, .020      # yarı genişlik, harç üstü, taş üstü, derz

def cap(b, P, z0, z1, c, ch=0.0):
    """Alt yüzü olmayan alçak kabuk (altı zemine gömülü): üst çokgen + etek"""
    n = len(P); g = sum((Vector(p) for p in P), Vector((0, 0))) / n
    Q = [Vector(p) + (g - Vector(p)).normalized() * ch for p in P]
    V = [(x, y, z0) for x, y in P] + [(q.x, q.y, z1) for q in Q]
    return b.add(V, [tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], c)

def stone_at(b, P, rnd):
    cap(b, P, R_BASE - .006, R_TOP + rnd.uniform(-.005, .005), rnd.choice(["stone", "stone", "stone+", "stone-", "stone2+"]), .013)

def road(arms):
    rnd = random.Random("yol" + arms); b = B(); D = [int(c) for c in arms]; w = R_W - .016; g = R_GAP / 2
    U = lambda k: Vector((math.cos(k * TAU / 6), math.sin(k * TAU / 6)))
    J = lambda q=.007: rnd.uniform(-q, q)
    def strip(at, s0, s1, rows, hw=lambda s, side: w, first_open=False, single=()):
        """at(s, t): şerit koordinatından düzleme. Taş sıraları s boyunca; ağız kenarında oynama yok, derz yarım."""
        cut = [s0 + (s1 - s0) * i / rows for i in range(rows + 1)]; cut = [c if i in (0, rows) else c + J(.014) for i, c in enumerate(cut)]
        for i in range(rows):
            a, z = cut[i] + g, cut[i + 1] - g; ja = 0 if i == 0 else 1; jz = 0 if i == rows - 1 else 1
            la, ra, lz, rz = hw(a, 1), hw(a, -1), hw(z, 1), hw(z, -1)
            if i in single: stone_at(b, [at(a, -ra), at(z + J() * jz, -rz), at(z + J() * jz, lz), at(a, la)], rnd); continue
            m = (.05 if i % 2 else -.045) + J(.02); ma = max(-ra * .4, min(la * .4, m))
            stone_at(b, [at(a + J() * ja, -ra), at(z + J() * jz, -rz), at(z + J() * jz, m - g), at(a + J() * ja, ma - g)], rnd)
            stone_at(b, [at(a + J() * ja, ma + g), at(z + J() * jz, m + g), at(z + J() * jz, lz), at(a + J() * ja, la)], rnd)
    if len(D) == 2:                                        # düz ya da yay: kenarlara dik girer
        k = D[1] - D[0]
        if k == 3: at = lambda s, t: (s, t); s0, s1, n = -R_EDGE, R_EDGE, 1
        else:
            th = k * TAU / 6; rad = R_EDGE * math.tan(th / 2); C = U(D[0]) * R_EDGE + Vector((0, rad)); L = rad * (math.pi - th)
            def at(s, t):                                  # t: merkeze uzak taraf eksi
                a = -math.pi / 2 - s / rad; q = rad - t; return (C.x + math.cos(a) * q, C.y + math.sin(a) * q)
            s0, s1, n = 0, L, 5
        S = [s0 + (s1 - s0) * i / n for i in range(n + 1)]
        cap(b, [at(s, -R_W) for s in S] + [at(s, R_W) for s in reversed(S)], -.045, R_BASE, "stone2-")
        strip(at, s0, s1, max(4, round((s1 - s0) / .213)))
        return b
    if len(D) < 2:                                         # uç ve tek başına hücre: yuvarlak taşlık
        r = .30; P = []
        a0 = math.asin(R_W / r) if D else 0; n = 8 if D else 9
        for i in range(n + (1 if D else 0)):
            a = a0 + (TAU - 2 * a0) * i / n; P.append((math.cos(a) * r, math.sin(a) * r))
        if D: P += [(R_EDGE, -R_W), (R_EDGE, R_W)]
        cap(b, P, -.045, R_BASE, "stone2-")
        stone_at(b, [(math.cos(i * TAU / 6 + .3) * .105, math.sin(i * TAU / 6 + .3) * .105) for i in range(6)], rnd)
        for i in range(6):
            a, z = i * TAU / 6 + .5236 + .06, (i + 1) * TAU / 6 + .5236 - .06; o = r - .022
            stone_at(b, [(math.cos(a) * .135, math.sin(a) * .135), (math.cos(a) * o, math.sin(a) * o), (math.cos((a+z)/2) * o, math.sin((a+z)/2) * o), (math.cos(z) * o, math.sin(z) * o), (math.cos(z) * .135, math.sin(z) * .135)], rnd)
        if D: strip(lambda s, t: (s, t), r - .02, R_EDGE, 3)
        return b
    # kavşak: ortada altıgen taş, her kolda sıralar
    n = len(D); P = []; gap = [((D[(i + 1) % n] - D[i]) % 6) for i in range(n)]
    for i, k in enumerate(D):
        u = U(k); v = Vector((-u.y, u.x)); P += [tuple(u * R_EDGE - v * R_W), tuple(u * R_EDGE + v * R_W)]
        if gap[i] < 3: P.append(tuple(Vector((math.cos((k + gap[i] / 2) * TAU / 6), math.sin((k + gap[i] / 2) * TAU / 6))) * (R_W / math.sin(gap[i] * TAU / 12))))
        elif gap[i] > 3:
            for q in range(gap[i] - 2): P.append(tuple(U(k + 1.5 + q) * R_W * 1.035))
    cap(b, P, -.045, R_BASE, "stone2-")
    r0 = .20; d = [r0 - g if k in D else R_W - .022 for k in range(6)]; H = []
    for k in range(6):                                     # komşu iki yarı düzlemin kesişimi
        u, v = U(k), U(k + 1); e, f = d[k], d[(k + 1) % 6]; det = u.x * v.y - u.y * v.x; H.append(((e * v.y - f * u.y) / det, (f * u.x - e * v.x) / det))
    stone_at(b, H, rnd)
    for i, k in enumerate(D):
        u = U(k); v = Vector((-u.y, u.x)); tl, tr = gap[i], gap[i - 1]
        lim = lambda s, side, tl=tl, tr=tr: min(w, s * math.tan((tl if side > 0 else tr) * TAU / 12) - g * 1.2) if (tl if side > 0 else tr) < 3 else w
        rows, single = {3: (3, (0,)), 4: (3, (0,)), 5: (3, (0, 1)), 6: (2, (0,))}[n]
        strip(lambda s, t, u=u, v=v: tuple(u * s + v * t), r0, R_EDGE, rows, lim, single=single)
    return b

def camp():
    """Sisin içindeki gezgin kampı: sönmüş ateş, serili yatak, çıkın, yan yana duran botlar"""
    rnd = random.Random(6); b = B()
    # sönmüş ateş
    fx, fy = -.20, -.16; patch(b, oval(fx, fy, .13, .12, 0, 7, rnd), .010, "stone2-", .006)
    for i in range(6):
        a = i * TAU / 6 + .2; b.blob((fx + math.cos(a) * .165, fy + math.sin(a) * .155, .032), .046, "stone", seed=i + 3, jitter=.16, sub=0, squash=(1.1, 1, .85), colors=["stone", "stone-", "stone2+"])
    for a, h in ((.3, .03), (2.2, .045), (1.2, .06)):
        c, s = math.cos(a) * .10, math.sin(a) * .10; b.beam((fx - c, fy - s, .022), (fx + c, fy + s, h), .034, "timber-")
    # yatak: serili hasır, geriye atılmış battaniye, rulo yastık
    z = .35; c, s = math.cos(z), math.sin(z); W = lambda x, y: (.24 + x * c - y * s, .10 + x * s + y * c)
    b.box((*W(0, 0), .024), (.25, .56, .028), "plaster-", rot=(0, 0, z)); b.box((*W(0, -.09), .046), (.275, .34, .032), "roof", rot=(0, 0, z))
    b.box((*W(.01, .075), .062), (.27, .075, .03), "roof+", rot=(0, 0, z + .06))
    b.frustum((*W(-.105, .215), .075), .045, .045, .21, "cream-", n=6, rot=(0, math.pi / 2, z))
    # çıkın: sopaya bağlı bohça, kütüğe dayalı
    b.frustum((-.42, .13, .062), .07, .064, .34, "timber", n=7, top="wood+", rot=(0, math.pi / 2, .75))
    b.beam((-.46, .02, .012), (-.20, .42, .30), .022, "wood")
    b.blob((-.17, .43, .20), .085, "leaf", seed=5, jitter=.07, sub=0, squash=(1, 1, .95), colors=["wheat2", "wheat2-", "wheat2"])
    for sx in (-1, 1): b.frustum((-.185, .415, .275), .02, .032, .055, "wheat2+", n=4, rot=(.35 * sx, .5 * sx, 0))
    for i, x in enumerate((.02, .105)):                    # botlar
        y = -.36 + i * .015; b.box((x, y, .035), (.058, .115, .046), "timber-", rot=(0, 0, .15)); b.box((x - .004, y + .03, .085), (.054, .056, .062), "timber", rot=(0, 0, .15))
    tuft(b, .50, -.22, rnd); tuft(b, -.55, -.12, rnd, .08, 3)
    for v in b.v: v.z += .022                              # toprak leke, zemindeki çim lekelerinin üstünde kalsın
    patch(b, oval(.0, -.02, .64, .54, .2, 10, rnd, .07), 0, "dirt", .030)
    return b

def plain():
    """Ayrıntısız çim hücre: yolun ve kampın altına; öteki zeminlerin çiçeği ve taşı yoldan fırlar"""
    from ground import slab
    return slab()

# --- şehir zemini (studio/seviye/sehir.md): dikişsiz taş döşeme ---
# Hücre kenarına oturan taşların merkezi tam kenar çizgisindedir ve yerleri simetriktir: komşu hücrede öbür yarıları vardır.
# Bu yüzden cobble_a, cobble_b ve plaza kendi türüyle HER 60 derecelik dönüşte dikişsiz birleşir.
def clip(P, nx, ny, d):
    out = []
    for (ax, ay), (bx, by) in zip(P, P[1:] + P[:1]):
        p, q = nx * ax + ny * ay - d, nx * bx + ny * by - d
        if p <= 1e-9: out.append((ax, ay))
        if p * q < -1e-14: t = p / (p - q); out.append((ax + (bx - ax) * t, ay + (by - ay) * t))
    return [p for i, p in enumerate(out) if math.dist(p, out[i - 1]) > 1e-4]

HEXP = [(kit.R * math.cos(math.pi / 6 + i * TAU / 6), kit.R * math.sin(math.pi / 6 + i * TAU / 6)) for i in range(6)]

def stones(sites, gap):
    """Her merkezin taşı: komşularla orta dikmelerden derz payı düşülür, hücre kenarında pay yoktur"""
    out = []
    for i, (x, y) in enumerate(sites):
        P = HEXP
        for j, (u, v) in enumerate(sites):
            L = math.hypot(u - x, v - y)
            if i != j and L < .95: n = ((u - x) / L, (v - y) / L); P = clip(P, *n, n[0] * (x + u) / 2 + n[1] * (y + v) / 2 - gap / 2)
        out.append(P)
    return out

def paved(joint, side):
    b = B(); b.frustum((0, 0, -.42), .90, kit.R, .30, "dirt", n=6, phase=math.pi / 6)
    b.c[:] = ["dirt+"] + ["dirt", "dirt", "dirt", "dirt+", "dirt-", "dirt-"] + ["dirt"]
    return b.frustum((0, 0, -.12), kit.R, kit.R, .12, side, n=6, top=joint, phase=math.pi / 6)

def cobble(kind):
    """Şehir sokağı: iri, düzensiz, neredeyse tek tonlu taş. Yapılar ve taş yol öne çıksın diye sakin."""
    rnd = random.Random({"a": 4, "b": 9}[kind]); b = paved("stone-", "stone2")
    edge = [tuple(Vector(HEXP[i]).lerp(Vector(HEXP[(i + 1) % 6]), k / 3)) for i in range(6) for k in range(3)]
    lim = R_EDGE - .205; pts = []; N = 13
    inside = lambda p, m: max(p[0] * math.cos(k * TAU / 6) + p[1] * math.sin(k * TAU / 6) for k in range(6)) <= m
    while len(pts) < N:
        p = (rnd.uniform(-.8, .8), rnd.uniform(-.8, .8))
        if inside(p, lim) and all(math.dist(p, q) > .27 for q in pts): pts.append(p)
    for _ in range(3):                                     # gevşetme: taş boyları birbirine yaklaşır, düzensizlik kalır
        for i, P in enumerate(stones(pts + edge, 0)[:N]):
            c = (sum(p[0] for p in P) / len(P), sum(p[1] for p in P) / len(P)); m = max(c[0] * math.cos(k * TAU / 6) + c[1] * math.sin(k * TAU / 6) for k in range(6))
            pts[i] = tuple(q * min(1, lim / m) for q in c)
    odd = set(rnd.sample(range(N), 2))
    for i, P in enumerate(stones(pts + edge, .015)):
        cap(b, P, -.004, .010 if i >= N else .010 + rnd.uniform(-.002, .002), "stone+" if i in odd else "stone")
    if kind == "b": p = min(pts, key=lambda q: q[0] + q[1]); tuft(b, p[0] * 1.22, p[1] * 1.22, rnd, .06, 3)      # derz otu
    return b

def plaza():
    """Taverna meydanı: açık renk altıgen plaka taş; iç taşların bir kısmı ikiye bölünmüş. Tek ton: karışık ton küp yanılsaması yapıyor"""
    rnd = random.Random(2); b = paved("plaster-", "stone"); s = 2 * R_EDGE / 4; h = s * math.sqrt(3) / 2; S = []
    for j in range(-3, 4):
        for i in range(-4, 5):
            p = ((i + .5 * (j & 1)) * s, j * h); m = max(p[0] * math.cos(k * TAU / 6) + p[1] * math.sin(k * TAU / 6) for k in range(6))
            if m < R_EDGE + 1e-6: S.append((m > R_EDGE - .01, p))
            elif m < R_EDGE + s * .7: S.append((True, p))
    P = stones([p for _, p in S], .016)
    for (e, p), q in zip(S, P):
        if len(q) < 3: continue
        if e or rnd.random() < .6: cap(b, q, -.004, .010, "plaster"); continue
        a = (rnd.randrange(3) + .5) * TAU / 6; n = (math.cos(a), math.sin(a)); d = n[0] * p[0] + n[1] * p[1]
        for t in (1, -1): cap(b, clip(q, t * n[0], t * n[1], t * d - .007), -.004, .010 + rnd.uniform(-.0015, .0015), rnd.choice(["plaster", "plaster", "cream-"]))
    return b

# --- şehir ve çayır eşyaları ---
def well():
    """Meydan kuyusu: örme bilezik, ahşap çatı (kırmızı değil; o tavernanın), çıkrık ve kova"""
    rnd = random.Random(3); b = B(); n = 8
    b.frustum((0, 0, 0), .235, .235, .035, "stone2", n=n)
    for lv in range(2):                                    # örgü taşlar
        for i in range(n):
            a = (i + .5 * lv) * TAU / n; b.box((math.cos(a) * .165, math.sin(a) * .165, .075 + lv * .075), (.062, .108, .07), rnd.choice(["stone", "stone", "stone+", "stone-"]), rot=(0, 0, a))
    b.frustum((0, 0, .19), .205, .20, .03, "stone+", n=n, top="stone+"); b.frustum((0, 0, .19), .135, .135, .034, "stone2-", n=n, top="stone2-")
    for s in (-1, 1): b.box((s * .175, 0, .34), (.036, .042, .30), "timber"); b.beam((s * .175, -.105, .478), (s * .175, .105, .478), .03, "timber")
    b.beam((-.215, 0, .365), (.225, 0, .365), .034, "wood"); b.beam((.225, 0, .365), (.225, -.055, .335), .02, "timber")
    b.frustum((-.045, 0, .365), .03, .03, .09, "wheat2-", n=5, rot=(0, math.pi / 2, 0))                          # halat
    b.beam((0, -.03, .36), (0, -.03, .30), .010, "wheat2-"); b.frustum((0, -.03, .235), .036, .046, .06, "wood", n=7, top="stone2+")
    for t in (-1, 1):                                      # iki yüzde üçer sıra tahta
        for j in range(3):
            u = (j + .5) / 3; y = t * (.165 * (1 - u) + .01); z = .475 + u * .125
            b.box((rnd.uniform(-.006, .006), y, z + .012), (.46, .072, .018), ("wood-", "wood", "wood-")[j], rot=(-t * .65, 0, 0))
    b.beam((-.235, 0, .622), (.235, 0, .622), .028, "timber")
    return b

LIGHT = (.115, 0, .545)
def street_lamp():
    """Sokak feneri: taş ayak, ahşap direk, demir kol. `light` boş düğümü alevin yerindedir."""
    b = B(); b.frustum((0, 0, 0), .062, .052, .05, "stone", n=6, top="stone+"); b.box((0, 0, .34), (.036, .036, .62), "timber"); b.frustum((0, 0, .65), .03, 0, .04, "timber+", n=4, phase=math.pi / 4)
    b.beam((-.03, 0, .615), (.145, 0, .615), .022, "stone2-"); b.beam((.0, 0, .52), (.075, 0, .612), .018, "stone2-"); x, _, z = LIGHT
    b.box((x, 0, .597), (.010, .010, .03), "stone2-"); b.frustum((x, 0, z + .03), .052, .012, .032, "stone2-", n=6); b.frustum((x, 0, z - .042), .034, .046, .074, "glow", n=6); b.frustum((x, 0, z - .056), .03, .042, .016, "stone2-", n=6)
    for i in range(3): a = i * TAU / 3; b.beam((x + math.cos(a) * .036, math.sin(a) * .036, z - .044), (x + math.cos(a) * .048, math.sin(a) * .048, z + .032), .010, "stone2-")
    return b, {"light": (B(), LIGHT)}

def fence():
    """Hücre kenarı çiti. Köken HÜCRE MERKEZİ, parça 0 yönünün (+X) kenarında; yollar gibi r * 60 derece döner. Uç direkleri köşede
    altıgendir: komşu parçanın direğiyle üst üste gelince tek direk olur."""
    rnd = random.Random(8); b = B(); x, h = R_EDGE, kit.R / 2
    for s in (-1, 1): b.frustum((x, s * h, -.06), .032, .030, .26, "timber", n=6, top="wood", phase=math.pi / 6); b.frustum((x, s * h, .20), .030, .006, .028, "wood", n=6, phase=math.pi / 6)
    for y in (-.17, .17): b.box((x + .004, y, .075), (.034, .036, .24), "timber+", rot=(rnd.uniform(-.06, .06), 0, 0))
    for z, d in ((.150, .012), (.072, -.008)):
        b.beam((x - .022, -h, z + d), (x - .022, .03, z - d * .6), .032, "wood", .018); b.beam((x - .026, -.03, z - d), (x - .022, h, z + d * .5), .032, "wood-" if z < .1 else "wood", .018)
    return b

def scarecrow():
    """Korkuluk: çapraz sırık, saman dolu gömlek, sarkık keçe şapka, kolunda karga"""
    b = B(); b.beam((0, 0, -.02), (.015, 0, .50), .03, "timber"); b.beam((-.235, 0, .345), (.235, -.01, .375), .026, "timber")
    b.frustum((.004, 0, .175), .098, .06, .20, "stone2", n=7); b.frustum((.004, 0, .150), .075, .10, .03, "wheat", n=7); b.box((.035, -.078, .235), (.05, .014, .05), "roof", rot=(.18, 0, .3)); b.box((0, 0, .218), (.17, .15, .018), "wheat2-", rot=(0, 0, .39))
    for s, z in ((-1, .345), (1, .372)):                   # kollar ve uçlarında saman
        b.beam((s * .03, 0, .355), (s * .175, 0, z), .062, "stone2+", .058)
        for d in (-.024, .0, .024): b.beam((s * .168, d * .5, z), (s * .235, d * 1.3, z - .012 + d * .7), .018, "wheat")
    b.blob((.014, -.004, .452), .072, "plaster", seed=3, jitter=.05, sub=0, squash=(1, .95, 1.05), colors=["plaster", "plaster-", "plaster"])
    for x in (-.012, .038): b.box((x, -.066, .462), (.014, .012, .014), "timber-")
    b.beam((-.012, -.066, .432), (.042, -.066, .438), .010, "timber-")
    b.frustum((.014, 0, .488), .125, .118, .012, "timber", n=8, rot=(.06, -.14, 0)); b.frustum((.012, 0, .497), .068, .058, .035, "roof-", n=7, top="timber+", rot=(.06, -.14, 0)); b.frustum((.008, 0, .52), .060, .012, .075, "timber+", n=7, rot=(.30, -.32, 0))
    x, z = .19, .428; b.blob((x, 0, z), .034, "timber-", seed=1, jitter=.03, sub=0, squash=(1.35, .8, .9)); b.blob((x - .038, -.006, z + .03), .022, "timber-", seed=2, jitter=.03, sub=0); b.frustum((x - .056, -.008, z + .03), .008, 0, .024, "wheat", n=3, rot=(0, -1.5, 0)); b.beam((x + .03, 0, z), (x + .075, .004, z - .008), .024, "timber-", .010)
    return b

def haystack():
    """Ot yığını: sırıklı kubbe, üç kat, dibinde dökülmüş tutam ve dayalı tırmık"""
    rnd = random.Random(12); b = B(); n = 10
    patch(b, oval(0, 0, .30, .27, .3, 9, rnd, .12), 0, "wheat2-", .010)
    for z, h, r0, r1, c in ((0, .15, .205, .185, "wheat2-"), (.085, .16, .245, .155, "wheat-"), (.185, .145, .205, .085, "wheat-"), (.275, .13, .135, .022, "wheat")):   # üst üste binen kat kat ot, etekleri dişli
        V, F, C = [], [], []; w = rnd.random() * TAU
        for i in range(n): a = w + i * TAU / n; k = r0 * (1 + (.035 if i % 2 else -.045)); V.append((math.cos(a) * k, math.sin(a) * k * .95, z + (-.022 if i % 2 and z else 0)))
        for i in range(n): a = w + i * TAU / n; k = r1 * (1 + (.06 if i % 2 else -.06)); V.append((math.cos(a) * k, math.sin(a) * k * .95, z + h))
        V += [(0, 0, z + .02), (0, 0, z + h)]
        for i in range(n):
            q = (i + 1) % n; F += [(i, q, n + q, n + i), (q, i, 2 * n), (n + i, n + q, 2 * n + 1)]; C += [c if i % 3 else ("wheat2+" if c == "wheat-" else "wheat-" if c == "wheat" else "wheat2"), "wheat2-", c]
        b.add(V, F, C)
    b.beam((0, 0, .38), (.012, 0, .47), .022, "timber")
    for i in range(7): a = i * TAU / 7 + .3; b.frustum((math.cos(a) * .215, math.sin(a) * .205, .035), .022, 0, .10, rnd.choice(["wheat-", "wheat2+"]), n=3, rot=(-math.sin(a) * 1.35, math.cos(a) * 1.35, 0))     # taşan saplar
    p, q = Vector((.31, -.12, 0)), Vector((.135, -.085, .36)); b.beam(p, q, .02, "wood"); w = Vector((.0, 1, 0)) * .062
    b.beam(q - w, q + w, .022, "wood-"); u = (q - p).normalized().cross(Vector((0, 1, 0))) * -.04
    for t in (-1, -.33, .33, 1): b.beam(q + w * t, q + w * t + u, .012, "wood+")
    return b

MODELS = {f"tile_dirt_{k}": (lambda k=k: dirt(k)) for k in "abcd"}
MODELS |= {"tile_wheat": wheat, "prop_carry_wood": carry_wood, "prop_carry_wheat": carry_wheat, "prop_carry_stone": carry_stone}
MODELS |= {"tile_lake": lake, "tile_hunt": hunt, "prop_carry_fish": carry_fish, "prop_carry_game": carry_game, "tile_vineyard": vineyard, "prop_carry_grape": carry_grape}
MODELS |= {"prop_road_" + (a or "x"): (lambda a=a: road(a)) for a in ROADS}
MODELS |= {"prop_camp": camp, "tile_plain": plain}
MODELS |= {"tile_cobble_a": lambda: cobble("a"), "tile_cobble_b": lambda: cobble("b"), "tile_plaza": plaza, "prop_well": well,
           "prop_street_lamp": street_lamp, "prop_fence": fence, "prop_scarecrow": scarecrow, "prop_haystack": haystack}

def _node(name, b, parent=None, loc=(0, 0, 0), mesh=kit.to_object):
    """Boş B() = boş düğüm (ışık yeri)"""
    if b.v: return mesh(name, b, parent, loc)
    import bpy
    o = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(o); o.location = loc; o.parent = parent; return o
kit.to_object = _node

if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if "--out" in want: i = want.index("--out"); kit.OUT = os.path.abspath(want[i + 1]); del want[i:i + 2]
    export({n: MODELS[n]() for n in (want or MODELS)})

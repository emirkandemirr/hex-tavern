"""İşçiler ve misafirler. blender -b -P art-src/kit/chars.py [-- [--out klasör] model1 ...]
Boy ~0.60, ön yüz -Y, köken ayak tabanı ortası. Alt düğümler: leg_l, leg_r, arm_l, arm_r (l = karakterin solu = +X).
Eklem kökenleri kalça ve omuzda; yürüme için X ekseninde döndürülür. İşçilerde alet, arm_r altında ayrı `tool` düğümü; kökeni el (sapın tutulduğu yer)."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import B, export

HIP, SHO = .175, .345          # kalça ve omuz yüksekliği

def loft(b, rings, c, n=8, x=0, y=0):
    """Üst üste halkalar: (z, rx, ry[, dy]). c tek renk veya ara başına liste. Düz yüz öne bakar."""
    V, F, C = [], [], []; k = 1 / math.cos(math.pi / n)
    for r in rings:
        z, rx, ry = r[:3]; dy = r[3] if len(r) > 3 else 0
        V += [(x + math.cos((i + .5) * math.tau / n) * rx * k, y + dy + math.sin((i + .5) * math.tau / n) * ry * k, z) for i in range(n)]
    c = c if isinstance(c, list) else [c] * (len(rings) - 1)
    F.append(tuple(reversed(range(n)))); C.append(c[0])
    for s in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n; F.append((s*n+i, s*n+j, (s+1)*n+j, (s+1)*n+i)); C.append(c[s])
    F.append(tuple(range((len(rings)-1)*n, len(rings)*n))); C.append(c[-1])
    return b.add(V, F, C)

def head(b, skin, eye="timber-"):
    loft(b, [(.355, .062, .058), (.385, .098, .092), (.455, .112, .106), (.515, .098, .094), (.55, .052, .05)], skin)
    for x in (-.042, .042): b.box((x, -.103, .45), (.021, .014, .032), eye)
    b.box((0, -.112, .425), (.026, .03, .026), skin.rstrip("+-") if skin.endswith("+") else skin)

def torso(b, c, belt="timber", fat=1.0, buckle=True):
    f = fat
    loft(b, [(.145, .098*f, .076*f), (.205, .092*f, .072*f), (.235, .092*f, .072*f), (.315, .092*f, .07*f), (.36, .058, .05)],
         [c + "-", belt, c, c])
    if buckle: b.box((0, -.074*f, .22), (.034, .012, .026), "wheat")

def leg(trouser, boot):
    b = B(); loft(b, [(-.10, .033, .036), (.0, .039, .042)], trouser, n=6)
    b.box((0, -.012, -.135), (.074, .108, .08), boot)
    return b

def arm(side, sleeve, skin):
    """side=+1 sol. Kol hafif dışa açık."""
    b = B(); s = side
    b.beam((0, 0, 0), (s*.022, -.008, -.10), .056, sleeve, .062)
    b.beam((s*.022, -.008, -.098), (s*.026, -.012, -.118), .062, sleeve + "-", .066)
    b.box((s*.028, -.014, -.142), (.048, .05, .046), skin)
    return b

def figure(body, legs, al, ar, w=.112, tool=None):
    sub = ({"tool": (tool, HAND)},) if tool else ()
    return (body, {"leg_l": (legs, (.048, 0, HIP)), "leg_r": (legs, (-.048, 0, HIP)),
                   "arm_l": (al, (w, 0, SHO - .012)), "arm_r": (ar, (-w, 0, SHO - .012), *sub)})

HAND = (-.028, -.014, -.142)
def handle(b, lo, hi, tilt=.10):
    """Elden (0,0,0) geçen sap; öne doğru hafif yatık. Üst ucu döndürür."""
    a, t = (0, -tilt * lo, lo), (0, -tilt * hi, hi)
    b.beam(a, t, .022, "wood"); return t

def lumberjack():
    b = B(); torso(b, "roof"); head(b, "wood+")
    loft(b, [(.348, .05, .035), (.375, .092, .05), (.418, .108, .052)], "timber", n=6, y=-.062)   # sakal
    loft(b, [(.485, .117, .112), (.52, .117, .112), (.565, .098, .094), (.592, .05, .05)], ["timber+", "roof-", "roof-"])   # bere
    b.box((0, -.074, .275), (.125, .012, .012), "roof-")
    ar, tl = arm(-1, "roof", "wood+"), B(); x, y, z = handle(tl, -.10, .27)
    z -= .035; w = .015                                   # balta: ağız dışa (-X)
    tl.add([(x+.028,y-w,z-.024),(x+.028,y+w,z-.024),(x+.028,y+w,z+.024),(x+.028,y-w,z+.024),(x-.085,y-.004,z-.062),(x-.085,y+.004,z-.062),(x-.085,y+.004,z+.05),(x-.085,y-.004,z+.05)],
           [(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)], ["stone2","stone+","stone","stone","stone+","stone+"])
    return figure(b, leg("timber+", "timber-"), arm(1, "roof", "wood+"), ar, tool=tl)

def fork(b, lean=.62, out=.20, hi=.165, lo=-.15, prong=.095, w=.043):
    """Yaba: sap öne ve hafif dışa yatık. Baş, duruşta omzun önünde ve şapka kenarının altında; vuruşta kenarın önünden geçer."""
    from mathutils import Vector
    d = Vector((-out, -lean, 1)).normalized(); x = Vector((1, 0, 0)); x = (x - d * x.dot(d)).normalized(); t = d * hi
    b.beam(d * lo, t, .022, "wood"); b.beam(t - x * (w + .012), t + x * (w + .012), .024, "wood-")
    for k in (-1, 0, 1): b.beam(t + x * w * k, t + x * w * k * 1.12 + d * prong, .019, "stone+")

def farmer():
    b = B(); torso(b, "cream", "wood-", buckle=False); head(b, "wood+")
    b.box((0, -.066, .265), (.10, .03, .11), "grass2")     # tulum göğsü
    for x in (-.043, .043): b.box((x, -.058, .33), (.02, .03, .045), "grass2-", rot=(-.35, 0, 0))
    loft(b, [(.49, .205, .195), (.503, .20, .19), (.518, .115, .108)], "wheat", n=9)     # hasır şapka
    loft(b, [(.51, .108, .102), (.533, .105, .1), (.575, .085, .08), (.592, .045, .042)], ["roof", "wheat+", "wheat+"], n=9)
    ar, tl = arm(-1, "cream", "wood+"), B()
    fork(tl)
    return figure(b, leg("grass2", "timber"), arm(1, "cream", "wood+"), ar, tool=tl)

def miner():
    b = B(); torso(b, "stone", "timber"); head(b, "cream")
    b.box((0, -.09, .398), (.08, .03, .02), "stone2-")     # bıyık
    loft(b, [(.485, .137, .135, -.006), (.503, .134, .132, -.006), (.508, .12, .114), (.56, .10, .095), (.592, .05, .048)], ["stone2-", "stone2-", "stone2", "stone2+"])
    b.box((0, -.112, .54), (.056, .04, .048), "timber-"); b.box((0, -.134, .54), (.038, .014, .034), "glow+")
    ar, tl = arm(-1, "stone", "cream"), B(); x, y, z = handle(tl, -.10, .27)
    z -= .022; p = [(-.125, -.045), (-.065, .004), (0, .014), (.065, .004), (.125, -.045)]   # kazma: kavisli iki uç, savurma düzleminde (başa girmez)
    for (x0, z0), (x1, z1), w in zip(p, p[1:], (.024, .034, .034, .024)):
        tl.beam((x, y + x0, z + z0), (x, y + x1, z + z1), w, "stone" if w > .03 else "stone+", .026)
    return figure(b, leg("dirt2", "timber-"), arm(1, "stone", "cream"), ar, tool=tl)

def fisher():
    """Balıkçı: koyu yağmurluk, geniş kenarlı şapka, ak sakal, olta"""
    b = B(); torso(b, "stone2", "timber"); head(b, "wood+")
    loft(b, [(.352, .046, .034), (.378, .088, .05), (.418, .104, .052)], "cream", n=6, y=-.062)
    loft(b, [(.145, .112, .092), (.21, .100, .080)], "stone2-", n=8)
    loft(b, [(.478, .168, .175, .018), (.495, .158, .162, .014), (.512, .112, .108)], "wheat2", n=9)
    loft(b, [(.505, .110, .106), (.55, .098, .094), (.588, .055, .052)], ["wheat2+", "wheat2"], n=9)
    ar, tl = arm(-1, "stone2", "wood+"), B()
    tl.beam((0, .012, -.10), (0, -.10, .22), .020, "wood"); tl.beam((0, -.10, .22), (0, -.27, .44), .012, "wood+"); tl.beam((0, -.27, .44), (0, -.285, .20), .005, "cream+")
    tl.blob((0, -.285, .19), .017, "roof+", seed=2, sub=0, colors=["roof+", "cream+"]); tl.frustum((-.026, -.022, -.01), .022, .022, .030, "timber", n=7, rot=(0, math.pi / 2, 0))
    return figure(b, leg("dirt2", "timber-"), arm(1, "stone2", "wood+"), ar, tool=tl)

def vintner():
    """Bağcı: mor yelek, yeşil önlük, geniş hasır şapka, sırtta küfe, elde budama bıçağı"""
    b = B(); torso(b, "cream", "timber"); head(b, "wood+")
    b.box((0, -.066, .30), (.125, .026, .085), "grape-"); b.box((0, -.072, .21), (.13, .024, .12), "leaf-")
    b.box((0, -.092, .40), (.075, .028, .018), "timber")     # bıyık
    loft(b, [(.488, .165, .160), (.502, .160, .155), (.516, .110, .104)], "wheat2+", n=9)
    loft(b, [(.508, .106, .102), (.555, .092, .088), (.585, .050, .048)], ["grape-", "wheat2+"], n=9)
    b.frustum((0, .125, .15), .060, .088, .16, "wheat2-", n=8, top="timber-")     # küfe
    for i, (x, y) in enumerate(((0, .10), (.04, .14), (-.04, .14), (0, .165), (.02, .12))): b.blob((x, y, .325), .030, "grape", seed=i, sub=0, colors=["grape-", "grape"])
    ar, tl = arm(-1, "cream", "wood+"), B()
    tl.beam((0, 0, -.03), (0, -.045, .03), .024, "wood"); tl.beam((0, -.045, .03), (0, -.105, .075), .020, "stone+", .012); tl.beam((0, -.105, .075), (0, -.105, .125), .015, "stone+", .010)
    return figure(b, leg("dirt2", "timber"), arm(1, "cream", "wood+"), ar, tool=tl)

def hunter():
    """Avcı: yeşil başlık ve pelerin, sırtta sadak, elde yay"""
    b = B(); torso(b, "leaf", "timber"); head(b, "cream+")
    loft(b, [(.15, .118, .022, .092), (.33, .092, .02, .07), (.368, .062, .02, .05)], "leaf-", n=6)
    loft(b, [(.32, .108, .088), (.372, .070, .062)], "leaf-", n=8)
    loft(b, [(.40, .124, .075, .042), (.475, .130, .098, .030), (.54, .112, .104, .016), (.595, .048, .05, .036)], ["leaf-", "leaf", "leaf"], n=8)
    b.box((0, -.088, .522), (.17, .055, .022), "leaf+", rot=(.25, 0, 0))
    b.frustum((.045, .115, .20), .036, .044, .20, "timber", n=6, top="timber-", rot=(0, .28, 0))
    for i, x in enumerate((.095, .115, .13)): b.beam((x - .01, .115, .38), (x + .006, .115, .455), .010, "wood+"); b.box((x + .008, .115, .455), (.024, .008, .036), ("cream+", "roof+", "cream+")[i], rot=(0, .28, 0))
    ar, tl = arm(-1, "leaf", "cream+"), B()
    P = [(-.012, .235), (-.075, .15), (-.098, .06), (-.098, -.06), (-.075, -.15), (-.012, -.235)]        # yay: gövde öne kavisli, kiriş geride
    for (y0, z0), (y1, z1) in zip(P, P[1:]): tl.beam((0, y0 + .08, z0), (0, y1 + .08, z1), .020, "wood+")
    tl.beam((0, .068, .235), (0, .068, -.235), .006, "cream+"); tl.box((0, -.018, 0), (.026, .026, .07), "timber")
    return figure(b, leg("dirt2", "timber"), arm(1, "leaf", "cream+"), ar, tool=tl)

def waiter():
    """Garson: krem gömlek, kiremit yelek, uzun önlük; sol elinde tepsi (arm_l altında `tool`)"""
    b = B(); torso(b, "cream", "timber", buckle=False); head(b, "cream+")
    for s in (-1, 1): b.beam((s * .070, -.050, .205), (s * .060, -.050, .345), .052, "roof", .058)
    loft(b, [(.200, .096, .076, .004), (.335, .094, .072, .008), (.352, .070, .058, .008)], "roof", n=8, y=.010)
    b.add([(-.078, -.092, .235), (.078, -.092, .235), (.092, -.108, .075), (-.092, -.108, .075), (-.078, -.074, .235), (.078, -.074, .235), (.092, -.094, .075), (-.092, -.094, .075)],
          [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], "cream+")
    loft(b, [(.225, .099, .080), (.248, .099, .080)], "plaster-", n=8)
    loft(b, [(.43, .114, .060, .046), (.50, .120, .100, .014), (.552, .102, .094, .006), (.585, .05, .048)], "wood-", n=8); b.box((-.02, -.092, .535), (.13, .05, .034), "wood-", rot=(.1, 0, .12))
    b.beam((-.040, -.112, .413), (0, -.120, .408), .016, "wood-"); b.beam((.040, -.112, .413), (0, -.120, .408), .016, "wood-")
    al = B(); al.beam((0, 0, 0), (.030, -.012, -.085), .058, "cream", .062); al.beam((.030, -.006, -.082), (.036, -.105, -.045), .050, "cream-", .052); al.box((.036, -.128, -.034), (.05, .05, .04), "cream+")
    tr = B(); tr.frustum((0, 0, 0), .098, .106, .014, "wood", n=10, top="wood+")
    body, parts = figure(b, leg("timber+", "timber-"), al, arm(-1, "cream", "cream+"))
    parts["arm_l"] = (*parts["arm_l"], {"tray": (tr, (.036, -.145, -.012))})
    return body, parts

def guest_a():
    """Gezgin: hardal tunik, geniş kenarlı tüylü şapka, omuz pelerini"""
    b = B(); torso(b, "wheat2", "timber"); head(b, "cream+")
    loft(b, [(.15, .115, .022, .092), (.33, .088, .02, .068), (.365, .06, .018, .05)], "roof-", n=6)          # pelerin
    loft(b, [(.325, .10, .083), (.372, .066, .06)], "roof", n=8)
    loft(b, [(.488, .185, .165), (.502, .19, .17), (.512, .11, .105)], "timber", n=8)
    loft(b, [(.505, .106, .102), (.53, .103, .099), (.592, .082, .078)], ["wheat", "timber+"], n=8)
    # tüy: yana ve arkaya yatık yaprak biçimi
    q = [(0, 0), (.032, .045), (.05, .10), (.04, .165), (.012, .125), (-.008, .06)]; n = len(q)
    V = [(.092 + u, d + v * .45, .515 + v) for d in (-.012, .012) for u, v in q]
    b.add(V, [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], "cream+")
    return figure(b, leg("timber+", "timber-"), arm(1, "wheat2", "cream+"), arm(-1, "wheat2", "cream+"))

def guest_b():
    """Kukuletalı: yere yakın geniş cüppe, sivri başlık, gölgede yüz"""
    b = B()
    loft(b, [(.055, .15, .125), (.21, .115, .092), (.225, .115, .092), (.32, .10, .08), (.375, .062, .058)], ["leaf-", "wood", "leaf-", "leaf"])
    head(b, "wood+")
    loft(b, [(.35, .10, .075, .03), (.40, .132, .09, .035), (.475, .138, .10, .03), (.535, .12, .11, .02), (.60, .05, .055, .05), (.625, .016, .02, .085)], ["leaf-", "leaf", "leaf", "leaf", "leaf-"])
    q = [(-.106, -.052, .375), (-.118, -.078, .50), (-.06, -.096, .552), (.06, -.096, .552), (.118, -.078, .50), (.106, -.052, .375)]
    for p0, p1 in zip(q, q[1:]): b.beam(p0, p1, .03, "leaf+", .03)                                          # başlık ağzı
    return figure(b, leg("timber", "timber-"), arm(1, "leaf", "wood+"), arm(-1, "leaf", "wood+"), .122)

def guest_c():
    """Göbekli müdavim: kel, kızıl sakal, elinde köpüklü kupa"""
    b = B(); f = 1.0
    loft(b, [(.14, .115, .095), (.19, .135, .118, -.012), (.215, .137, .121, -.014), (.29, .118, .10, -.006), (.36, .062, .054)], ["stone2-", "timber", "plaster", "plaster"])
    for s in (-1, 1): b.beam((s*.105, -.058, .222), (s*.078, -.052, .34), .05, "stone2", .075)          # açık yelek
    head(b, "wood+")
    loft(b, [(.33, .04, .03), (.365, .088, .048), (.415, .109, .054)], "roof", n=6, y=-.064)
    b.box((0, -.118, .407), (.10, .022, .02), "roof-")
    loft(b, [(.405, .117, .05), (.468, .119, .05)], "roof-", n=6, y=.062)                                 # ense saçı
    ar = B(); ar.beam((0, 0, 0), (-.03, -.012, -.085), .062, "plaster", .066)                              # dirsek bükük, kupa önde
    ar.beam((-.03, -.005, -.082), (-.022, -.085, -.07), .052, "plaster-", .054); ar.box((-.02, -.108, -.066), (.05, .046, .05), "wood+")
    x, y = -.02, -.155
    ar.frustum((x, y, -.105), .04, .036, .085, "wood", n=7); ar.frustum((x, y, -.09), .043, .043, .014, "stone2", n=7)
    ar.blob((x, y, -.014), .038, "cream+", seed=2, sub=0, squash=(1, 1, .55))
    ar.box((x - .05, y, -.062), (.03, .014, .05), "wood-")
    return figure(b, leg("dirt2", "timber-"), arm(1, "plaster", "wood+"), ar, .135)

def shell(b, front, back, c, inner=None):
    """İki ızgara (satır satır noktalar) arasında kapalı ince kabuk: pelerin, önlük, zırh üstü bez. back = ön yüzün arkasında kalan ızgara."""
    R, n = len(front), len(front[0]); V = [p for g in (front, back) for row in g for p in row]; F, C = [], []
    I = lambda t, j, i: t * R * n + j * n + i
    for j in range(R - 1):
        for i in range(n - 1):
            for t in (0, 1): F.append((I(t, j, i), I(t, j, i + 1), I(t, j + 1, i + 1), I(t, j + 1, i))); C.append((inner or c) if t else c)
        for i in (0, n - 1): F.append((I(0, j, i), I(1, j, i), I(1, j + 1, i), I(0, j + 1, i))); C.append(c)
    for i in range(n - 1):
        for j in (0, R - 1): F.append((I(0, j, i), I(0, j, i + 1), I(1, j, i + 1), I(1, j, i))); C.append(c)
    b.add(V, F, C)

def crest(b, y, z, w, h, tilt=0):
    """Sancaktaki altın baklava; tilt: pelerin eğimi"""
    q = [(0, -h), (w, 0), (0, h), (-w, 0)]; T = math.tan(tilt)
    b.add([(u, y - v * T + d, z + v) for d in (-.010, .010) for u, v in q], [(0, 1, 2, 3), (7, 6, 5, 4)] + [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)], "wheat+")

def cape(b, c, z0, w0, y0, w1, y1, torn=False):
    """Omuzdan yere inen pelerin. z0 etek, w yarı genişlik, y arka uzaklık (0 üst, 1 etek). Yanları kolların dışına taşar ki önden de görünsün."""
    n, zt, G = 6, .358, ([], [])
    for k in (0, .5, 1):
        w = w0 + (w1 - w0) * k ** .7
        for t, g in zip((.014, 0), G):
            row = []
            for i in range(n):
                u = 2 * i / (n - 1) - 1; z = zt + (z0 - zt) * k + ((0, .045, .01, .0, .06, .02)[i] if torn and k == 1 else 0)
                row.append((u * w, y0 + (y1 - y0) * k + (.013 if i % 2 else -.007) * k - .045 * u * u + t, z))
            g.append(row)
    shell(b, *G, c, c + "-")
    a = math.atan2(y1 - y0, zt - z0); z = zt - .125; y = y0 + (y1 - y0) * (zt - z) / (zt - z0) + .010
    crest(b, y, z, .040, .066, a)

def plate(b, c, dark):
    """Göğüs zırhı: kalkık göğüs, dar bel, dilimli etek"""
    loft(b, [(.128, .112, .092), (.205, .096, .077), (.228, .092, .074), (.30, .108, .09, -.006), (.345, .094, .072), (.368, .062, .056)], [c, "timber", c, c, dark])
    b.box((0, -.08, .217), (.036, .014, .03), "wheat")

def surcoat(b, c, torn=False):
    """Kemerden sarkan sancak renginde bez"""
    lo = (.075, .10, .08) if torn else (.07, .062, .07)
    f = [[(x, -.084, .206) for x in (-.046, 0, .046)], [(x, -.108, z) for x, z in zip((-.056, 0, .056), lo)]]
    shell(b, f, [[(x, y + .013, z) for x, y, z in r] for r in f], c)

def armleg(c, dark):
    b = leg(dark, dark); b.box((0, -.036, -.052), (.056, .03, .05), c); return b

def armarm(s, c, hand):
    b = B(); b.beam((0, 0, 0), (s*.024, -.009, -.118), .058, c, .064); b.box((s*.028, -.014, -.142), (.05, .052, .05), hand); return b

def tash(b, c):
    for s in (-1, 1): b.beam((s * .004, -.119, .410), (s * .06, -.103, .386), .026, c, .024)

def pauldron(b, s, c, dark):
    """Omuzluk, omuz eklemini örter"""
    loft(b, [(-.038, .054, .066), (.004, .056, .068), (.042, .026, .032)], [dark, c], n=6, x=s * .012)

def knight():
    """Yaralı şövalye: başı açık ve sargılı, matlaşmış zırh, yırtık pelerin, sol kolu askıda.
    Askıdaki kol gövdededir; arm_l yalnız omuz başıdır ki yürürken askı sallanmasın."""
    b = B(); plate(b, "stone", "stone2"); head(b, "wood+")
    for s in (-1, 1): b.box((s * .043, -.106, .475), (.04, .018, .013), "timber", rot=(0, s * .12, 0))
    tash(b, "timber")
    loft(b, [(.395, .092, .035, .064), (.47, .113, .062, .048), (.528, .110, .106, .003), (.565, .086, .082, .004), (.59, .042, .04, .008)], "timber", n=8)     # saç, enseye iner
    loft(b, [(.497, .121, .121, .002), (.528, .114, .114, .004)], "cream+", n=8)                                  # sargı
    b.beam((.118, .03, .51), (.135, .055, .44), .034, "cream+", .012)
    loft(b, [(.325, .122, .092), (.376, .07, .062)], "roof", n=6)                                               # pelerin yakası
    b.box((-.055, -.09, .272), (.034, .02, .034), "stone2-", rot=(0, .5, .5))                                    # göçük
    cape(b, "roof", .055, .118, .091, .198, .15, torn=True); surcoat(b, "roof", True)
    # askıdaki kol
    b.beam((.118, 0, .335), (.142, -.022, .235), .058, "stone2", .064)
    b.beam((.146, -.022, .232), (.006, -.122, .262), .056, "stone2", .058); b.box((-.012, -.128, .266), (.046, .046, .046), "wood+")
    b.add([(.166, -.018, .262), (.012, -.142, .292), (.03, -.142, .222), (.150, -.040, .186), (.150, .016, .262), (.010, -.088, .292), (.03, -.088, .222), (.136, .0, .186)],
          [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], "cream+")
    b.beam((.02, -.122, .285), (-.066, -.062, .375), .028, "cream+", .016); b.beam((.152, -.018, .255), (.07, -.035, .38), .028, "cream+", .016)
    al = B(); al.blob((.004, 0, 0), .05, "stone2+", seed=3, jitter=.02, sub=0)
    ar = armarm(-1, "stone2", "wood+"); pauldron(ar, -1, "stone+", "stone2-")
    return figure(b, armleg("stone", "stone2-"), al, ar)

def knight_well():
    """İyileşmiş şövalye: açık yüzlü miğfer, kızıl sorguç, onarılmış pelerin, solda kınında kılıç"""
    b = B(); plate(b, "stone+", "stone"); head(b, "wood+"); tash(b, "timber")
    for s in (-1, 1): b.box((s * .1, -.028, .432), (.026, .10, .10), "stone")                                  # yanaklık
    loft(b, [(.41, .112, .05), (.49, .12, .06)], "stone", n=6, y=.062)                                          # enselik
    loft(b, [(.488, .126, .122), (.512, .126, .122), (.557, .106, .102), (.60, .045, .044)], ["wheat", "stone+", "stone+"], n=8)
    b.box((0, -.124, .468), (.018, .018, .06), "wheat")
    q = [(-.085, .575), (-.045, .655), (.03, .69), (.105, .665), (.155, .58), (.165, .49), (.115, .53), (.05, .585)]; n = len(q)      # sorguç
    b.add([(x, y, z) for x in (-.024, .024) for y, z in q], [tuple(range(n)), tuple(reversed(range(n, 2 * n)))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], ["roof+"] * (n + 2))
    loft(b, [(.325, .122, .092), (.376, .07, .062)], "roof", n=6)
    crest(b, -.094, .280, .026, .042)
    cape(b, "roof", .045, .118, .091, .205, .155); surcoat(b, "roof")
    A, Z = (.112, -.085, .238), (.140, .082, .112)                                                              # kın ve kabza
    b.beam(A, Z, .026, "timber", .042)
    b.beam((.103, -.062, .188), (.116, -.112, .288), .026, "wheat"); b.beam(A, (.102, -.150, .286), .026, "wood"); b.box((.101, -.155, .290), (.030, .028, .030), "wheat+")
    al, ar = armarm(1, "stone", "timber"), armarm(-1, "stone", "timber")
    pauldron(al, 1, "stone+", "stone"); pauldron(ar, -1, "stone+", "stone")
    return figure(b, armleg("stone+", "stone"), al, ar, .116)

def merchant():
    """Pazar satıcısı: çan etekli elbise, geniş beyaz önlük, tepeden düğümlü yemeni, kolunda elma sepeti"""
    b = B(); c = "stone2"
    loft(b, [(.05, .165, .14), (.075, .165, .14), (.205, .105, .086), (.225, .10, .082), (.315, .098, .08), (.366, .058, .052)], [c + "-", c, "timber", c + "+", c + "+"], n=8)
    # önlük: eteğin ön üç yüzüne sarılır
    def wrap(z, rx, ry, o=.011, side=.5):
        t = math.tan(math.pi / 8); rx += o; ry += o; x, y = rx * t, ry; e = (x + (rx - x) * side, -(y + (ry * t - y) * side))
        return [(-e[0], e[1], z), (-x, -y, z), (x, -y, z), e + (z,)]
    rows = [(.228, .10, .082), (.20, .107, .088), (.085, .161, .137)]
    shell(b, [wrap(*r) for r in rows], [wrap(*r, o=-.004) for r in rows], "cream+")
    f = [[(x, -.092, .325) for x in (-.05, .05)], [(x, -.094, .222) for x in (-.05, .05)]]; shell(b, f, [[(x, y + .016, z) for x, y, z in r] for r in f], "cream+")
    b.box((0, -.135, .150), (.082, .02, .042), "cream-", rot=(-.40, 0, 0))                                        # cep
    for s in (-1, 1): b.beam((0, .082, .222), (s * .062, .112, .175), .03, "cream+", .02); b.box((s * .04, -.072, .345), (.022, .04, .04), "cream+", rot=(-.5, 0, 0))
    head(b, "cream", "timber-")
    for s in (-1, 1): b.box((s * .062, -.0975, .42), (.024, .008, .015), "roof+", rot=(0, 0, s * .3))              # al yanak
    loft(b, [(.475, .108, .04), (.515, .108, .05), (.545, .08, .04)], "timber", n=6, y=-.062)                    # kâkül
    loft(b, [(.385, .085, .05, .055), (.44, .122, .09, .03), (.515, .124, .108, .012), (.562, .096, .088, .008), (.592, .045, .042, .008)], ["roof", "roof", "roof+", "roof+"], n=8)
    b.box((0, -.05, .592), (.04, .04, .036), "roof")                                                             # tepe düğümü
    for s in (-1, 1): b.add([(s * .012, -.05 + d, .588) for d in (-.014, .014)] + [(s * .095, -.045 + d, .625) for d in (-.014, .014)] + [(s * .062, -.045 + d, .672) for d in (-.014, .014)], [(0, 2, 4), (5, 3, 1), (0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 1, 0)], "roof+")
    al = B(); al.beam((0, 0, 0), (.036, .0, -.098), .058, c + "+", .062); al.beam((.036, .01, -.096), (.03, -.10, -.075), .046, "cream", .046)
    # sepet: dirsekte
    x, y, z = .098, -.03, -.17
    al.frustum((x, y, z), .058, .078, .07, "wood", n=7, top="wood-"); al.frustum((x, y, z + .062), .084, .084, .016, "wood+", n=7)
    for p, q in (((x, y - .075, z + .07), (x - .02, y - .045, z + .155)), ((x - .02, y - .045, z + .155), (x - .02, y + .045, z + .155)), ((x - .02, y + .045, z + .155), (x, y + .075, z + .07))): al.beam(p, q, .018, "wood+")
    for i, (u, v) in enumerate(((-.03, -.03), (.035, -.02), (.0, .035))): al.blob((x + u, y + v, z + .088), .036, "roof", seed=i, sub=0, jitter=.05, colors=["roof", "roof+"] if i != 1 else ["leaf2", "leaf2+"])
    ar = arm(-1, c + "+", "cream")
    return figure(b, leg("timber", "timber-"), al, ar)

# --- ordu: tavernadan toplanan gönüllüler, sancak rengi kızıl. Zırhları derme çatma ki şövalyeden ayrılsınlar. ---
def shield():
    """Kalkanlı: tencere miğfer, kapitone yelek, solda yuvarlak ahşap kalkan"""
    b = B(); torso(b, "dirt2+", "timber"); head(b, "cream+")
    loft(b, [(.19, .106, .084), (.29, .106, .084), (.345, .080, .070)], "roof", n=8)
    for z in (.225, .27): loft(b, [(z, .110, .088), (z + .010, .110, .088)], "roof-", n=8)
    loft(b, [(.488, .124, .120), (.508, .150, .146), (.520, .150, .146), (.526, .112, .108), (.575, .094, .090), (.605, .040, .038)], ["stone", "stone+", "stone+", "stone", "stone+"], n=8)
    b.box((0, -.062, .372), (.10, .05, .03), "cream-")
    al = arm(1, "dirt2+", "cream+"); s = B()
    r = (math.pi / 2, 0, 0)
    s.frustum((0, 0, 0), .150, .150, .026, "timber", n=10, rot=r); s.frustum((0, -.006, 0), .130, .130, .028, "roof", n=10, rot=r)
    s.box((0, -.024, 0), (.050, .016, .258), "cream+"); s.frustum((0, -.026, 0), .042, .022, .034, "wheat+", n=7, rot=r)
    al.merge(s, (.030, -.066, -.108), .22)
    ar, tl = arm(-1, "dirt2+", "cream+"), B()
    t = handle(tl, -.17, .40, .06); tl.frustum((0, t[1], t[2] - .005), .026, .003, .085, "stone+", n=4)
    return figure(b, leg("timber+", "timber-"), al, ar, tool=tl)

def archer():
    """Okçu: tüylü kızıl şapka, krem gömlek, sırtta sadak, elde yay. Avcının yeşil başlığı yoktur."""
    b = B(); torso(b, "cream", "timber"); head(b, "wood+")
    loft(b, [(.19, .104, .082), (.29, .102, .080), (.340, .074, .064)], "roof", n=8)
    b.beam((.075, -.080, .325), (-.080, -.084, .215), .024, "timber", .014)
    loft(b, [(.43, .114, .060, .046), (.50, .120, .100, .014)], "timber", n=8)
    loft(b, [(.518, .140, .136, .004), (.532, .140, .136, .004), (.537, .108, .106), (.580, .092, .088, .010), (.600, .040, .040, .020)], ["roof-", "roof-", "roof", "roof+"], n=7)
    b.beam((.105, .010, .540), (.150, .085, .660), .012, "cream+", .040)
    b.frustum((.045, .115, .20), .036, .044, .20, "timber", n=6, top="timber-", rot=(0, .28, 0))
    for x in (.095, .115, .13): b.beam((x - .01, .115, .38), (x + .006, .115, .455), .010, "wood+"); b.box((x + .008, .115, .455), (.024, .008, .036), "cream+", rot=(0, .28, 0))
    ar, tl = arm(-1, "cream", "wood+"), B()
    P = [(-.012, .235), (-.075, .15), (-.098, .06), (-.098, -.06), (-.075, -.15), (-.012, -.235)]
    for (y0, z0), (y1, z1) in zip(P, P[1:]): tl.beam((0, y0 + .08, z0), (0, y1 + .08, z1), .020, "wood")
    tl.beam((0, .068, .235), (0, .068, -.235), .006, "cream+"); tl.box((0, -.018, 0), (.026, .026, .07), "timber")
    return figure(b, leg("dirt2", "timber"), arm(1, "cream", "wood+"), ar, tool=tl)

def envoy():
    """Taşkale elçisi: taş grisi uzun cüppe, dört köşe başlık, örgü sakal, elinde kurdeleli tomar"""
    b = B(); head(b, "cream+")
    loft(b, [(.10, .122, .100), (.205, .100, .080), (.235, .098, .078), (.32, .106, .084), (.366, .064, .056)], ["stone2", "wheat", "stone2+", "stone2+"], n=8)
    b.add([(x, y, z) for y in (-.112, -.090) for x, z in ((-.034, .10), (.034, .10), (.030, .215), (-.030, .215))], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], "stone+")
    loft(b, [(.310, .128, .104), (.350, .106, .090), (.378, .066, .058)], "stone", n=8)
    loft(b, [(.240, .016, .014), (.300, .040, .026), (.385, .080, .040), (.410, .086, .040)], "timber+", n=6, y=-.100)
    b.box((0, -.130, .275), (.040, .034, .014), "wheat+")
    loft(b, [(.43, .114, .060, .046), (.495, .120, .100, .014)], "timber+", n=8)
    b.box((0, .004, .515), (.236, .226, .040), "stone2-"); b.box((0, .004, .568), (.196, .186, .072), "stone2"); b.box((0, -.096, .566), (.042, .014, .042), "wheat+")
    ar, tl = arm(-1, "stone2+", "cream+"), B()
    tl.beam((0, -.02, -.085), (0, -.05, .115), .046, "cream+"); tl.box((0, -.036, .016), (.052, .054, .024), "roof")
    return figure(b, leg("stone2-", "timber-"), arm(1, "stone2+", "cream+"), ar, tool=tl)

def envoy_kurucay():
    """Kuruçay elçisi: güneşte solmuş hasır şapka, yamalı toprak yelek, boynunda mavi atkı, elinde boş testi"""
    b = B(); head(b, "wood+")
    loft(b, [(.12, .112, .094), (.205, .098, .080), (.235, .098, .080), (.315, .100, .080), (.36, .062, .054)], ["dirt2+", "timber", "dirt2+", "dirt2+"], n=8)
    for x, z in ((-.045, .285), (.05, .165)): b.box((x, -.088, z), (.044, .014, .040), "wheat2", rot=(0, .2, 0))      # yamalar
    loft(b, [(.325, .098, .088), (.350, .110, .098), (.378, .078, .072)], "stone2+", n=8)
    b.box((.05, -.100, .285), (.040, .020, .095), "stone2+", rot=(0, -.12, 0))
    b.beam((-.055, -.112, .415), (.055, -.112, .415), .026, "timber", .022)                                          # bıyık
    loft(b, [(.505, .196, .186), (.525, .205, .195), (.545, .112, .106), (.610, .078, .074), (.622, .040, .038)], ["wheat2-", "wheat2", "wheat2", "wheat2+"], n=9)
    loft(b, [(.546, .114, .108), (.566, .106, .100)], "roof-", n=9)
    ar, tl = arm(-1, "cream+", "wood+"), B()
    loft(tl, [(-.15, .036, .036), (-.10, .064, .064), (-.05, .060, .060), (-.015, .028, .028), (.012, .040, .040)], ["roof", "roof+", "roof", "roof+"], n=8, y=-.03)
    return figure(b, leg("dirt2", "timber"), arm(1, "cream+", "wood+"), ar, tool=tl)

def envoy_yedikuyu():
    """Yedikuyu elçisi: tüylü geniş bere, kiremit pelerin, altın kuşak, elinde kocaman bir zar"""
    b = B(); head(b, "cream+")
    loft(b, [(.12, .110, .092), (.205, .096, .078), (.238, .098, .080), (.315, .098, .078), (.36, .062, .054)], ["leaf2-", "wheat", "leaf2-", "leaf2"], n=8)
    loft(b, [(.235, .150, .126, .018), (.300, .138, .116, .014), (.350, .108, .094, .006), (.382, .066, .060)], ["roof-", "roof", "roof+"], n=8)
    b.box((0, -.112, .345), (.036, .024, .036), "wheat+", rot=(0, math.pi / 4, 0))
    for s in (-1, 1): b.beam((s * .010, -.117, .412), (s * .062, -.108, .424), .016, "timber", .010)
    b.box((0, -.108, .378), (.026, .024, .036), "timber")
    loft(b, [(.515, .122, .116), (.545, .176, .164), (.580, .168, .156), (.600, .080, .074)], ["leaf2-", "leaf2", "leaf2+"], n=9)
    b.beam((.10, .02, .575), (.19, .08, .70), .030, "cream+", .012)
    ar, tl = arm(-1, "leaf2", "cream+"), B()
    tl.box((0, -.045, -.010), (.105, .105, .105), "plaster+", rot=(.15, 0, .2))
    for u, v in ((-.028, -.028), (0, 0), (.028, .028)): tl.box((u, -.102, -.012 + v), (.019, .010, .019), "timber-")
    return figure(b, leg("stone2-", "timber-"), arm(1, "leaf2", "cream+"), ar, tool=tl)

# --- köylüler: taverna kalabalığı. Meslek işareti taşımazlar. Etekleri tabure üstünün (.143) altına inmez ki otursunlar. ---
def villager_a():
    """Yaşlı: kambur, dağınık ak saç, kemere inen sakal, örgü şal, baston (`tool`: içeride taşınmaz)"""
    b = B()
    loft(b, [(.135, .108, .09), (.205, .098, .082), (.228, .098, .082, .004), (.30, .102, .098, .022), (.35, .078, .08, .006), (.37, .05, .05, -.02)], ["dirt2", "timber", "dirt2+", "dirt2+", "dirt2+"])
    loft(b, [(.262, .138, .118, .012), (.282, .136, .116, .014), (.345, .104, .10, .008), (.385, .058, .056, -.02)], ["wood", "plaster", "plaster"], n=8)      # şal
    h = B(); head(h, "wood+")
    for x in (-1, 1):
        h.box((x * .044, -.108, .477), (.05, .026, .02), "cream+", rot=(0, x * .25, 0))                         # gür kaş
        h.blob((x * .108, .014, .462), .05, "cream+", seed=4 + x, jitter=.12, sub=0, squash=(.75, 1.15, 1.1))     # yan saç
    h.blob((0, .082, .455), .075, "cream+", seed=2, jitter=.08, sub=0, squash=(1.25, .6, .95))
    b.merge(h, (0, -.045, -.035))
    loft(b, [(.215, .018, .014, -.012), (.275, .055, .032, -.006), (.355, .09, .046, .0), (.382, .10, .05, .006)], "cream+", n=6, y=-.112)     # sakal
    b.beam((-.05, -.166, .376), (.05, -.166, .376), .026, "cream+", .022)
    ar, tl = arm(-1, "dirt2+", "wood+"), B()
    tl.beam((0, -.035, -.166), (0, 0, .03), .022, "wood"); tl.beam((0, .032, .036), (0, -.042, .04), .03, "wood+", .028)
    z = .312; return (b, {"leg_l": (leg("timber", "timber-"), (.048, 0, HIP)), "leg_r": (leg("timber", "timber-"), (-.048, 0, HIP)),
                              "arm_l": (arm(1, "dirt2+", "wood+"), (.114, -.012, z)), "arm_r": (ar, (-.114, -.012, z), {"tool": (tl, HAND)})})

def villager_b():
    """Genç ve iri: geniş omuz, sıvalı kalın kollar, kısa saç, pantolon askısı"""
    b = B(); c = "stone2+"
    loft(b, [(.14, .112, .088), (.205, .11, .086), (.232, .112, .088), (.33, .152, .104, -.004), (.378, .118, .086), (.40, .06, .056)], ["timber+", "timber-", c, c, c])
    b.box((0, -.09, .218), (.04, .014, .03), "stone+")
    for s in (-1, 1): b.beam((s * .062, -.092, .232), (s * .074, -.106, .33), .024, "cream", .012); b.beam((s * .074, -.106, .328), (s * .07, -.05, .394), .024, "cream", .012); b.beam((s * .03, .092, .232), (s * .07, .108, .334), .024, "cream", .012); b.beam((s * .07, .108, .332), (s * .07, .045, .398), .024, "cream", .012)
    h = B(); head(h, "wood+")
    loft(h, [(.36, .07, .05), (.392, .106, .06)], "wood", n=6, y=-.045)                                         # geniş çene
    loft(h, [(.44, .106, .062, .042), (.50, .113, .098, .014), (.548, .108, .10, .004), (.572, .09, .084, .004)], "timber-", n=8)     # kısa düz saç
    for x in (-1, 1): h.box((x * .043, -.106, .476), (.042, .018, .014), "timber-")
    b.merge(h, (0, -.004, .028))
    def big(s):
        a = B(); a.beam((0, 0, .012), (s*.026, -.004, -.052), .084, c, .09); a.beam((s*.024, -.004, -.05), (s*.034, -.014, -.135), .066, "wood+", .07)
        a.box((s*.036, -.018, -.162), (.06, .062, .054), "wood+"); return a
    l = B(); loft(l, [(-.10, .04, .04), (.0, .046, .044)], "timber+", n=6); l.box((0, -.012, -.137), (.086, .116, .08), "timber-")
    return (b, {"leg_l": (l, (.056, 0, HIP + .002)), "leg_r": (l, (-.056, 0, HIP + .002)), "arm_l": (big(1), (.158, 0, .352)), "arm_r": (big(-1), (-.158, 0, .352))})

def villager_c():
    """İnce uzun: dar gövde, boyna iki kat sarılı çizgili atkı, ucu arkada savrulur"""
    b = B(); c = "stone2-"
    loft(b, [(.135, .086, .07), (.215, .076, .062), (.236, .076, .062), (.36, .082, .064), (.415, .05, .046)], ["stone2-", "timber+", c, c])
    b.box((0, -.064, .225), (.03, .012, .026), "wheat")
    h = B(); head(h, "cream")
    loft(h, [(.39, .10, .05, .052), (.47, .114, .072, .036), (.53, .108, .098, .008), (.58, .082, .078, -.008), (.612, .034, .04, -.03)], ["wheat2-", "wheat2-", "wheat2-", "wheat2"], n=8)     # öne kabaran saç
    b.merge(h, (0, 0, .082), 0, .97)
    loft(b, [(.372, .092, .08), (.398, .104, .092), (.424, .092, .082)], ["wheat", "cream+"], n=8); loft(b, [(.418, .082, .076), (.444, .092, .084, -.002), (.466, .078, .072)], ["wheat", "cream+"], n=8)
    p = [(.05, .075, .405), (.066, .125, .372), (.078, .165, .322), (.092, .19, .262), (.112, .222, .212)]
    for i, (q, r) in enumerate(zip(p, p[1:])): b.beam(q, r, .062, ("wheat", "cream+")[i % 2], .02)
    p = [(-.045, -.088, .40), (-.05, -.082, .335), (-.052, -.078, .275)]
    for i, (q, r) in enumerate(zip(p, p[1:])): b.beam(q, r, .05, ("cream+", "wheat")[i % 2], .02)
    def thin(s):
        a = B(); a.beam((0, 0, 0), (s*.018, -.006, -.125), .046, c, .052); a.beam((s*.018, -.006, -.122), (s*.022, -.01, -.142), .052, "wheat", .056); a.box((s*.024, -.012, -.166), (.04, .044, .046), "cream"); return a
    l = B(); loft(l, [(-.10, .027, .031), (.0, .033, .036)], "dirt2-", n=6); l.box((0, -.014, -.135), (.062, .11, .08), "timber-")
    return (b, {"leg_l": (l, (.04, 0, HIP)), "leg_r": (l, (-.04, 0, HIP)), "arm_l": (thin(1), (.096, 0, .378)), "arm_r": (thin(-1), (-.096, 0, .378))})

def villager_d():
    """Çocuk: boyu yetişkinin 0.7'si, iri baş, dik perçem, elinde tahta kılıç (`tool`). Yalnız köyde dolaşır."""
    b = B(); c = "leaf2"
    loft(b, [(.088, .084, .068), (.142, .07, .057), (.158, .07, .057), (.215, .068, .055), (.25, .04, .038)], [c, "timber", c + "+", c + "+"])
    h = B(); head(h, "wood+")
    loft(h, [(.41, .104, .055, .046), (.485, .116, .10, .012), (.54, .10, .092, .006), (.572, .055, .055, .01)], "timber", n=8)
    for x, y, r, t in ((0, .03, .3, .0), (-.05, -.03, -.35, -.5), (.055, -.02, -.2, .5)): h.frustum((x, y, .548), .034, 0, .075, "timber+", n=4, rot=(r, t, 0))     # perçem
    b.merge(h, (0, 0, -.045), 0, .80)
    k = .68; hip, sho = .175 * k, .228; small = lambda o: B().merge(o, (0, 0, 0), 0, k)
    ar, tl = small(arm(-1, c + "+", "wood+")), B()
    tl.beam((0, .010, -.03), (0, -.032, .128), .026, "plaster+", .014); tl.beam((-.038, -.004, .020), (.038, -.004, .020), .02, "plaster-")
    return (b, {"leg_l": (small(leg("dirt2", "timber-")), (.034, 0, hip)), "leg_r": (small(leg("dirt2", "timber-")), (-.034, 0, hip)),
                    "arm_l": (small(arm(1, c + "+", "wood+")), (.078, 0, sho)), "arm_r": (ar, (-.078, 0, sho), {"tool": (tl, tuple(q * k for q in HAND))})})

# --- sıradan müşteriler: masada yukarıdan bakınca baş ve omuzdan ayrılırlar (üç yuvarlak / çapraz bere + kürk / yüksek sırt yükü) ---
def patron_a():
    """Kahkahacı kadın: iki yanda iri topuz, krem bluz, deri korse, pantolon"""
    b = B(); c = "cream+"
    loft(b, [(.135, .112, .09), (.20, .094, .074), (.225, .086, .068), (.275, .094, .078)], ["wood-", "timber", "wood-"])
    loft(b, [(.27, .098, .080), (.325, .096, .076), (.366, .058, .05)], c)
    for z in (.238, .262): b.box((0, -.078, z), (.052, .012, .009), "cream", rot=(-.15, 0, 0))                   # korse bağı
    head(b, "cream")
    for s in (-1, 1):
        b.box((s * .062, -.0975, .42), (.022, .008, .014), "roof+", rot=(0, 0, s * .3))
        b.blob((s * .142, .022, .515), .066, "timber-", seed=5, jitter=.06, sub=0, squash=(.95, 1, 1.05), colors=["timber-", "timber"])       # topuz
        b.frustum((s * .098, .018, .500), .058, .056, .026, "leaf2+", n=6, rot=(0, s * 1.35, 0))                    # kurdele
    loft(b, [(.40, .098, .045, .056), (.47, .115, .072, .038), (.535, .106, .098, .006), (.572, .066, .062, .006)], "timber-", n=8)
    loft(b, [(.488, .098, .034), (.532, .096, .042), (.55, .07, .036)], "timber-", n=6, y=-.068)                 # perçem
    def sl(s):                                                                                                  # balon kol
        q = B(); loft(q, [(-.088, .036, .038), (-.055, .05, .05), (-.012, .046, .048), (.016, .024, .026)], c, n=6, x=s * .012)
        q.beam((s*.016, -.006, -.082), (s*.024, -.012, -.125), .044, "cream", .046); q.box((s*.027, -.014, -.146), (.044, .048, .044), "cream"); return q
    return figure(b, leg("dirt2", "timber-"), sl(1), sl(-1), .11)

def patron_b():
    """Seyyar satıcı: başını aşan sırt sepeti, üstünde dürülü yaygı, yanında tava; pos bıyık"""
    b = B(); torso(b, "stone+", "timber"); head(b, "wood+")
    for s in (-1, 1):
        b.beam((s * .062, -.066, .345), (s * .066, -.082, .235), .024, "timber", .012); b.beam((s * .06, -.068, .342), (s * .062, .08, .372), .024, "timber", .012)       # kayışlar
        b.beam((s * .006, -.118, .412), (s * .078, -.10, .388), .032, "timber", .026)
        b.box((s * .043, -.106, .478), (.042, .018, .014), "timber")
    loft(b, [(.425, .108, .05, .046), (.50, .116, .096, .012), (.545, .10, .094, .004), (.578, .05, .048, .004)], "timber", n=8)
    # sepet: tabureye değmez, otururken masadan uzakta kalır
    y = .155; b.frustum((0, y, .20), .088, .118, .27, "wheat2-", n=8, top="timber-", phase=math.pi / 8)
    for z, q in ((.225, .096), (.325, .110), (.445, .124)): b.frustum((0, y, z), q, q + .002, .026, "wheat2", n=8, phase=math.pi / 8)
    b.frustum((-.19, y + .005, .535), .062, .062, .38, "cream+", n=7, top="plaster-", rot=(0, math.pi / 2, 0))
    for s in (-1, 1): b.frustum((s * .10 - .014, y + .005, .535), .067, .067, .028, "leaf2-", n=7, rot=(0, math.pi / 2, 0))
    b.blob((0, y - .02, .475), .085, "wheat2", seed=4, sub=0, jitter=.06, squash=(1.05, .9, .5), colors=["leaf2-", "leaf2"])
    b.frustum((.122, y, .33), .062, .066, .018, "stone2-", n=8, rot=(0, math.pi / 2, 0)); b.beam((.131, y, .385), (.131, y, .475), .018, "stone2")      # tava
    return figure(b, leg("dirt2", "timber-"), arm(1, "stone+", "wood+"), arm(-1, "stone+", "wood+"))

def patron_c():
    """Varlıklı şişman: yana yatık kocaman bere, ak kürk yaka, altın zincir"""
    b = B(); c = "stone2-"
    loft(b, [(.14, .122, .102), (.19, .142, .126, -.012), (.215, .144, .128, -.014), (.29, .128, .110, -.006), (.36, .07, .06)], ["stone2", "wheat", c, c])
    b.box((0, -.146, .203), (.044, .014, .034), "wheat+")
    rnd = [(i * math.tau / 9, .118 + .008 * (i % 2)) for i in range(9)]                                       # kürk yaka: tutam tutam
    for i, (a, q) in enumerate(rnd): b.blob((math.cos(a) * q, math.sin(a) * q * .86, .345 - .012 * math.sin(a + math.pi) * 0), .046, "cream+", seed=i, sub=0, jitter=.10, squash=(1, 1, .85), colors=["cream+", "cream+", "cream"])
    for s in (-1, 1): b.beam((s * .056, -.128, .325), (0, -.142, .262), .014, "wheat+", .012)
    b.frustum((0, -.142, .252), .022, .022, .012, "wheat+", n=6, rot=(math.pi / 2, 0, 0))
    h = B(); head(h, "cream+")
    for s in (-1, 1): h.box((s * .06, -.099, .422), (.03, .01, .02), "roof+", rot=(0, 0, s * .3)); h.beam((s * .012, -.117, .408), (s * .05, -.106, .412), .014, "timber", .014)
    loft(h, [(.40, .100, .058, .046), (.455, .116, .080, .034), (.51, .113, .100, .012)], "timber", n=8)
    b.merge(h, (0, 0, .012))
    t = B(); loft(t, [(0, .112, .108), (.022, .114, .110), (.034, .182, .168), (.066, .176, .162), (.092, .09, .085)], ["leaf2-", "leaf2-", "leaf2", "leaf2+"], n=9); t.frustum((0, 0, .088), .014, .010, .026, "leaf2-", n=5)
    from mathutils import Matrix
    M = Matrix.Translation((.022, .006, .500)) @ Matrix.Rotation(.21, 4, "Y") @ Matrix.Rotation(-.10, 4, "X"); b.add(t.v, t.f, t.c, M)
    b.frustum((-.062, -.112, .53), .020, .016, .014, "wheat+", n=6, rot=(math.pi / 2, 0, 0))                      # broş
    def sl(s): q = arm(s, c, "cream+"); q.beam((s*.021, -.008, -.094), (s*.026, -.012, -.122), .074, "cream+", .076); return q
    return figure(b, leg("stone2-", "timber-"), sl(1), sl(-1), .142)

MODELS = {"char_" + f.__name__: f for f in (lumberjack, farmer, miner, fisher, hunter, vintner, waiter, guest_a, guest_b, guest_c, knight, knight_well, shield, archer, envoy, envoy_kurucay, envoy_yedikuyu, merchant, villager_a, villager_b, villager_c, villager_d, patron_a, patron_b, patron_c)}

if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if "--out" in want: i = want.index("--out"); kit.OUT = os.path.abspath(want[i + 1]); del want[i:i + 2]
    export({n: MODELS[n]() for n in (want or MODELS)})

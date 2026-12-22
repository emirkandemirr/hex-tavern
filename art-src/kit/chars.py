"""İşçiler ve misafirler. blender -b -P art-src/kit/chars.py [-- model1 ...]
Boy ~0.60, ön yüz -Y, köken ayak tabanı ortası. Alt düğümler: leg_l, leg_r, arm_l, arm_r (l = karakterin solu = +X).
Eklem kökenleri kalça ve omuzda; yürüme için X ekseninde döndürülür. İşçilerde alet, arm_r altında ayrı `tool` düğümü; kökeni el (sapın tutulduğu yer)."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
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

MODELS = {"char_" + f.__name__: f for f in (lumberjack, farmer, miner, guest_a, guest_b, guest_c)}

if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    export({n: MODELS[n]() for n in (want or MODELS)})

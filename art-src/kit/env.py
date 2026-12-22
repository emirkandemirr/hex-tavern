"""Zemin, doğa ve taşınan yükler.
blender -b -P art-src/kit/env.py [-- model1 model2 ...]   (argüman yoksa hepsi)"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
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

MODELS = {f"tile_dirt_{k}": (lambda k=k: dirt(k)) for k in "abcd"}
MODELS |= {"tile_wheat": wheat, "prop_carry_wood": carry_wood, "prop_carry_wheat": carry_wheat, "prop_carry_stone": carry_stone}

if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    export({n: MODELS[n]() for n in (want or MODELS)})

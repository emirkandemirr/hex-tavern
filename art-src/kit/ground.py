"""Boş bölgelerin zemin çeşitleri (studio/seviye/genisleme.md (e)).
blender -b -P art-src/kit/ground.py [-- model1 ...]   (argüman yoksa hepsi)
Kurallar: en çok 500 üçgen, orta alan açık, yükseklik <= .30. Patika uçları karşılıklı kenar ortalarında:
60 derecelik her dönüşte yine kenar ortasına denk gelir."""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import B, R, export
from env import patch, oval, tuft, pebble, TAU

EDGE = R * math.cos(math.pi / 6)

def flower(b, x, y, c, rnd, h=.085, r=.026):
    """İnce sap + sekiz yüzlü baş: 12 üçgen"""
    b.frustum((x, y, 0), .008, 0, h, "grass2", n=3)
    V = [(x + r * math.cos(i * TAU / 4 + .4), y + r * math.sin(i * TAU / 4 + .4), h) for i in range(4)] + [(x, y, h - r * .8), (x, y, h + r * .9)]
    b.add(V, [((i + 1) % 4, i, 4) for i in range(4)] + [(i, (i + 1) % 4, 5) for i in range(4)],
          [rnd.choice([c, c + "+", c + "-"]) for _ in range(8)])

def meadow():
    rnd = random.Random(5); b = B().hexslab()
    P = lambda x, y, rx, ry, rz, c: patch(b, oval(x, y, rx, ry, rz, 7, rnd), 0, c, .008)
    P(-.42, .34, .27, .19, .7, "leaf2"); P(.46, -.26, .25, .18, .9, "leaf2"); P(.12, .66, .20, .12, .1, "grass+"); P(-.30, -.52, .24, .13, -.5, "grass+")
    for cx, cy, n, s, c in ((-.44, .34, 7, .17, "cream"), (.47, -.27, 6, .16, "cream"), (.12, .66, 4, .11, "wheat"), (-.31, -.53, 4, .13, "wheat")):
        for i in range(n):                                 # ayçiçeği dizilimi: üst üste binmez
            a = i * 2.4 + cx * 9; q = s * math.sqrt((i + .4) / n)
            flower(b, cx + q * math.cos(a), cy + q * math.sin(a), c, rnd, rnd.uniform(.07, .105))
    for x, y in ((.40, .36), (-.62, -.10), (.10, -.62)): tuft(b, x, y, rnd)
    return b

def stump(b, x, y, r, h, rnd):
    a0 = rnd.uniform(0, 1)
    b.frustum((x, y, -.01), r * 1.25, r, h + .01, "timber", n=7, phase=a0, top="wood+")
    b.frustum((x, y, h - .004), r * .62, r * .58, .009, "wood", n=6, phase=a0)
    for i in range(3):                                     # kök çıkıntıları
        a = a0 + .5 + i * TAU / 3; c, s = math.cos(a), math.sin(a)
        b.beam((x + c * r * .8, y + s * r * .8, .05), (x + c * r * 1.7, y + s * r * 1.7, -.005), .04, "timber-")

def stumps():
    rnd = random.Random(12); b = B().hexslab()
    P = lambda x, y, rx, ry, rz, c: patch(b, oval(x, y, rx, ry, rz, 7, rnd), 0, c, .008)
    P(-.44, .26, .22, .17, .3, "dirt"); P(.50, .10, .17, .15, .3, "grass2"); P(-.03, -.50, .36, .17, .2, "grass2")
    for x, y, r, h in ((-.46, .28, .088, .14), (.50, .12, .074, .11), (.14, .64, .066, .09)): stump(b, x, y, r, h, rnd)
    # devrik gövde, ön kenarda
    x, y, rz, L, r = -.27, -.53, .22, .50, .062; rot = (0, math.pi / 2, rz); c, s = math.cos(rz), math.sin(rz)
    b.frustum((x, y, r * .85), r, r * .86, L, "timber", n=7, rot=rot, top="wood+"); b.c[-9] = "wood+"
    b.frustum((x - .003 * c, y - .003 * s, r * .85), r * .55, r * .55, L + .006, "wood", n=6, rot=rot)
    b.beam((x + .30 * c, y + .30 * s, .08), (x + .27 * c, y + .27 * s + .03, .17), .032, "timber-")   # kırık dal
    for px, py in ((-.62, -.10), (.36, .42), (.46, -.34)): tuft(b, px, py, rnd)
    return b

def path():
    rnd = random.Random(8); b = B().hexslab(); N = 9
    def strip(w, z, c, h):
        up, dn = [], []
        for i in range(N + 1):
            t = i / N; x = (-1 + 2 * t) * (EDGE - .002); y = .085 * math.sin(t * TAU) * math.sin(t * math.pi)
            k = 0 if i in (0, N) else rnd.uniform(-.014, .014)     # uçlar sabit: komşu patikayla birleşir
            up.append((x, y + w + k)); dn.append((x, y - w + k))
        patch(b, dn + up[::-1], z, c, h)
    strip(.150, 0, "dirt", .006); strip(.105, .006, "dirt+", .005)
    for x, y, a in ((-.44, .27, .15), (.44, -.34, -.2)):   # kilometre taşları
        b.box((x, y, .07), (.10, .07, .16), "stone+", rot=(0, 0, a)); b.frustum((x, y, .15), .066, .03, .035, "stone", n=4, rot=(0, 0, a), phase=math.pi / 4, top="stone+")
        b.box((x, y, .012), (.15, .12, .03), "stone-", rot=(0, 0, a))
    for x, y, r in ((-.30, .24, .03), (.30, -.30, .026), (.16, .24, .03)): pebble(b, x, y, r, rnd)
    patch(b, oval(.20, .52, .22, .13, .3, 7, rnd), 0, "leaf2", .008); patch(b, oval(-.24, -.50, .24, .14, -.3, 7, rnd), 0, "grass2", .008)
    for x, y in ((.28, .50), (-.34, -.46), (-.56, .30), (.02, -.62)): tuft(b, x, y, rnd)
    return b

MODELS = {"tile_meadow": meadow, "tile_stumps": stumps, "tile_path": path}

if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    export({n: MODELS[n]() for n in (want or MODELS)})

"""Boş bölgelerin zemin çeşitleri (studio/seviye/genisleme.md (e)).
blender -b -P art-src/kit/ground.py [-- model1 ...]   (argüman yoksa hepsi)
Kurallar: en çok 500 üçgen, orta alan açık, yükseklik <= .30. Patika uçları karşılıklı kenar ortalarında, pahın içinde biter:
60 derecelik her dönüşte yine kenar ortasına denk gelir."""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import B, R, export
from env import patch, oval, tuft, pebble, TAU

EDGE = R * math.cos(math.pi / 6)
RIM = .945                                  # pah iç yarıçapı; detaylar bunun içinde kalır

def slab():
    """Onaylı tile_grass'ın gövdesi birebir: toprak (yüz yüz üç ton), koyu çim yan, pahlı çim kenar"""
    b = B(); ph = math.pi / 6
    b.frustum((0, 0, -.42), .90, R, .30, "dirt", n=6, phase=ph)
    b.c[:] = ["dirt+"] + ["dirt", "dirt", "dirt", "dirt+", "dirt-", "dirt-"] + ["dirt"]      # taban, 60..360 derece yanlar, üst
    b.frustum((0, 0, -.12), R, R, .09, "grass-", n=6, phase=ph)
    b.frustum((0, 0, -.03), R, RIM, .03, "grass", n=6, phase=ph)
    return b

def flower(b, x, y, c, rnd, h=.085, r=.026):
    """İnce sap + sekiz yüzlü baş: 12 üçgen"""
    b.frustum((x, y, 0), .008, 0, h, "grass2", n=3)
    V = [(x + r * math.cos(i * TAU / 4 + .4), y + r * math.sin(i * TAU / 4 + .4), h) for i in range(4)] + [(x, y, h - r * .8), (x, y, h + r * .9)]
    b.add(V, [((i + 1) % 4, i, 4) for i in range(4)] + [(i, (i + 1) % 4, 5) for i in range(4)],
          [rnd.choice([c, c + "+", c + "-"]) for _ in range(8)])

def meadow():
    rnd = random.Random(5); b = slab()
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
    rnd = random.Random(12); b = slab()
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
    rnd = random.Random(8); b = slab(); N = 9
    def strip(w, z, c, h):
        up, dn = [], []
        for i in range(N + 1):
            t = i / N; x = (-1 + 2 * t) * (RIM * math.cos(math.pi / 6) - .004); y = .085 * math.sin(t * TAU) * math.sin(t * math.pi)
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

def bush(b, x, y, r, rnd, n=3):
    """Alçak yayvan çalı: iç içe n topak"""
    a0 = rnd.uniform(0, TAU)
    for i in range(n):
        a = a0 + i * TAU / n; q = r * (.0 if i == 0 else .85); k = r * (1 if i == 0 else rnd.uniform(.6, .75))
        b.blob((x + q * math.cos(a), y + q * math.sin(a), k * .42), k, "leaf-", seed=rnd.randrange(999), jitter=.12, sub=0,
               squash=(1.15, 1.05, .8), colors=["leaf", "leaf-", "leaf-", "grass2-"])

def heath():
    rnd = random.Random(21); b = slab()
    P = lambda x, y, rx, ry, rz, c: patch(b, oval(x, y, rx, ry, rz, 7, rnd), 0, c, .008)
    P(-.45, .28, .29, .20, .8, "grass2-"); P(.45, -.33, .27, .18, .8, "grass2-"); P(.24, .58, .24, .14, -.4, "grass2")
    for x, y, r, n in ((-.50, .24, .11, 3), (-.34, .44, .08, 2), (.48, -.36, .10, 3), (.32, .56, .095, 2), (-.22, -.62, .08, 2)): bush(b, x, y, r, rnd, n)
    for x, y in ((.54, -.15), (.61, -.20), (.63, -.10), (.55, -.05)): flower(b, x, y, "roof", rnd, rnd.uniform(.08, .11), .03)
    for x, y in ((-.58, -.12), (.12, .66)): tuft(b, x, y, rnd)
    return b

def dry_tuft(b, x, y, rnd, h=.12):
    """Kuru ot: seyrek, dışa açılan saman sapları"""
    for i in range(4):
        a = i * TAU / 4 + rnd.uniform(-.4, .4); t = rnd.uniform(.25, .6)
        b.frustum((x + math.cos(a) * .012, y + math.sin(a) * .012, 0), .012, 0, h * rnd.uniform(.7, 1.1), rnd.choice(["wheat2-", "wheat2-", "wheat-"]),
                  n=3, rot=(-math.sin(a) * t, math.cos(a) * t, 0), phase=a)

def pebbles():
    rnd = random.Random(17); b = slab()
    P = lambda x, y, rx, ry, rz, c: patch(b, oval(x, y, rx, ry, rz, 7, rnd), 0, c, .008)
    P(-.40, -.34, .30, .19, -.5, "grass-"); P(.46, .26, .27, .18, .9, "grass-"); P(-.20, .58, .24, .13, .2, "grass-")
    for x, y, r in ((-.50, -.30, .095), (-.34, -.44, .07), (-.30, -.26, .045), (.44, .34, .09), (.56, .20, .062), (.36, .18, .042),
                    (-.26, .60, .068), (-.12, .53, .042), (.30, -.56, .055), (.42, -.50, .035)):
        b.blob((x, y, r * .18), r, "stone", seed=rnd.randrange(999), jitter=.12, sub=0, squash=(1.25, 1, .48), colors=rnd.choice([["stone", "stone+"], ["stone2+", "stone2+", "stone-"]]))
    for x, y in ((-.62, -.12), (-.16, -.52), (.62, .02), (.24, .40), (-.42, .50)): dry_tuft(b, x, y, rnd)
    return b

def shroom(b, x, y, s, rnd, cap="roof+"):
    a = rnd.uniform(0, 1)
    b.frustum((x, y, -.005), .020 * s, .015 * s, .062 * s, "cream", n=4, phase=a)
    b.frustum((x, y, .052 * s), .050 * s, .024 * s, .034 * s, cap, n=6, phase=a); b.c[-8] = "cream-"

def mushroom():
    rnd = random.Random(4); b = slab()
    P = lambda x, y, rx, ry, rz, c: patch(b, oval(x, y, rx, ry, rz, 8, rnd, .06), 0, c, .008)
    P(.38, -.32, .31, .27, .3, "grass2"); P(-.44, .34, .27, .19, .7, "grass2")
    for i in range(7):                                     # peri halkası; bir yanı açık, krem ve kiremit karışık ki göze batmasın
        a = .9 + i * TAU / 8; shroom(b, .38 + .215 * math.cos(a), -.32 + .185 * math.sin(a), rnd.uniform(.75, 1.2), rnd, "roof+" if i % 3 == 0 else "cream-")
    for x, y, r, s in ((-.47, .34, .15, 3), (-.29, .42, .085, 8)):      # yosunlu taş: üste bakan yüzler yosun
        o, v0 = len(b.f), len(b.v); b.blob((x, y, r * .35), r, "stone", seed=s, jitter=.12, sub=0, squash=(1.15, 1, .8), colors=["stone", "stone-"])
        for i in range(o, len(b.f)):
            if sum(b.v[k].z for k in b.f[i]) / 3 > r * .62: b.c[i] = rnd.choice(["leaf", "leaf", "leaf2-"])
    shroom(b, -.55, .15, 1.0, rnd); shroom(b, -.47, .12, .75, rnd, "cream-")
    for x, y in ((.30, .56), (-.36, -.50), (.64, .10)): tuft(b, x, y, rnd)
    return b

MODELS = {"tile_meadow": meadow, "tile_stumps": stumps, "tile_path": path, "tile_heath": heath, "tile_pebbles": pebbles, "tile_mushroom": mushroom}

if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    export({n: MODELS[n]() for n in (want or MODELS)})

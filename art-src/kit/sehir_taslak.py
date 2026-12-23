"""Şehir aşamalarının KABA taslağı (studio/seviye/sehir.md). Oyuna girmez, yalnız karar görüntüsü.
blender -b -P art-src/kit/sehir_taslak.py [-- 1 2 3 4 sur] [--hizli] [--out klasör]     çıktı: art/sehir/asama_N.png, asama_4_surlu.png
Hücreler oyundaki (x, y) hücreleridir, başlangıç = yeni oyun yerleşimi (layout 3). Bakış ve gündüz ışığı dört aşamada aynıdır.
Hazır modeller (ev, pazar, taş yol dahil) Assets/Models'tan gelir. Kaba kütleler: iki katlı ev, 3 mahalle, kapı, sur, kuyu, fener, taş zemin."""
import bpy, math, os, random, sys
from mathutils import Vector, Matrix, Euler
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings as bl
from buildings import K, T, RF, WD, ST, S2, PI
from kit import B, ROOT, to_object
A = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
FAST = "--hizli" in A
OUT = os.path.abspath(A[A.index("--out") + 1]) if "--out" in A else os.path.join(ROOT, "art", "sehir")
WANT = [a for a in A if a in ("1", "2", "3", "4", "sur")] or ["1", "2", "3", "4", "sur"]
ZOOM, PPU = 1.08, 131 / 3 ** .5                # oyun kamerası: 1.5 başlangıç, 0.5 en uzak
FIT = 1 / .985

# ---------- harita ----------
START = [(x, y) for y, (a, b) in {2: (4, 8), 3: (3, 8), 4: (3, 9), 5: (2, 9), 6: (2, 10), 7: (2, 9), 8: (3, 9), 9: (3, 8)}.items() for x in range(a, b + 1)]
DIRT = [(5, 5), (6, 5), (4, 6), (5, 6), (7, 6), (8, 6), (4, 7), (5, 7), (6, 7), (7, 7), (4, 8), (5, 8)]
OPEN = {(4, 10): "", (5, 10): "", (6, 10): "", (7, 10): "", (8, 10): "",                 # surun içinde kalacak beş hücre
        (2, 3): "wood", (2, 4): "wood", (1, 5): "wood", (2, 8): "", (2, 9): "wheat", (3, 10): "wheat", (1, 7): "", (1, 6): "",
        (9, 9): "wheat", (9, 10): "wheat", (10, 8): "", (9, 3): "stone", (10, 4): "stone", (10, 5): "", (10, 7): "", (9, 2): "wood",
        (6, 11): "", (5, 11): "", (7, 11): ""}
RES = {(3, 5): "wood", (4, 4): "wood", (5, 4): "wood", (7, 8): "wheat", (8, 8): "wheat", (7, 5): "stone", (8, 4): "stone"}
WORK = {(4, 6): "building_lumbermill", (8, 7): "building_mill", (7, 6): "building_blacksmith", (8, 5): "building_dice_tower"}
WORK2 = {(4, 5): "building_lumbermill", (7, 7): "building_mill", (7, 4): "building_blacksmith"}
WORK3 = {(4, 3): "building_lumbermill", (7, 9): "building_mill", (8, 3): "building_blacksmith"}
WEST = [(5, 7), (4, 7), (3, 7), (2, 7)]
SOUTH = [(6, 8), (6, 9), (6, 10)]
NORTH = [(5, 6), (5, 5), (6, 4)]
H1, H2, H3 = [(5, 8), (5, 9), (4, 9)], [(3, 6), (2, 6), (5, 10), (7, 10)], [(5, 3), (6, 3), (6, 2), (7, 3), (5, 2), (8, 9), (8, 10)]
YARD = [(3, 8), (4, 8), (3, 9)]                 # kışla çayırı
STAGE = {
    1: dict(tavern="building_tavern", work=[WORK, WORK2], road=[], houses=[], tall=[], ward={}, square=[], folk=3),
    2: dict(tavern="building_tavern_l2", work=[WORK, WORK2], road=WEST, houses=H1, tall=[], ward={}, square=[], folk=7),
    3: dict(tavern="building_tavern_l3", work=[WORK, WORK2, WORK3], road=WEST + SOUTH, houses=H1 + H2, tall=[(5, 9), (3, 6), (7, 10), (5, 8)],
            ward={(4, 10): "firin", (2, 5): "fici"}, square=[(5, 7), (6, 7), (6, 8)], folk=16),
    4: dict(tavern="building_tavern_l3", work=[WORK, WORK2, WORK3], road=WEST + SOUTH + NORTH, houses=H1 + H2 + H3,
            tall=H1 + H2 + H3[1:], ward={(4, 10): "firin", (2, 5): "fici", (7, 2): "calgi"}, square=[(5, 7), (6, 7), (6, 8)], folk=30)}

def pos(c): return Vector((3 ** .5 * (c[0] + .5 * (c[1] & 1)), -1.5 * c[1], 0))
def near(c):
    x, y = c; o = y & 1                         # 0 = +X, saat yönünün tersine 60'ar derece (prop_road_* adlarıyla aynı)
    return [(x + 1, y), (x + o, y - 1), (x - 1 + o, y - 1), (x - 1, y), (x - 1 + o, y + 1), (x + o, y + 1)]
def ring(c, t=(6, 6)):
    q = lambda p: p[0] - ((p[1] - (p[1] & 1)) >> 1)
    a, b = q(c) - q(t), c[1] - t[1]; return max(abs(a), abs(b), abs(a + b))
def hsh(c): return (c[0] * 73856093 ^ c[1] * 19349663) & 0x7fffffff

# ---------- kaba kütleler ----------
def tall_house(v):
    """İki katlı kasaba evi; v=0 mahya yatay, v=1 alınlık önde"""
    b = K(); y = .06; w, d = (.70, .50) if v == 0 else (.52, .58); f = y - d / 2; W, D = w + .09, d + .09; F = y - D / 2
    b.box((0, y, .03), (w + .06, d + .06, .06), S2); b.box((0, y, .22), (w, d, .36), "stone"); bl.relief(b, -w / 2, w / 2, f - .003, .24, .38, 5)
    b.box((0, y, .42), (W + .02, D + .02, .045), T); b.box((0, y, .60), (W, D, .34), "plaster"); bl.frame(b, W, D, y, .44, .78, (-.13, .13) if v == 0 else ())
    if v == 0: bl.tiled_gable(b, 0, y, .78, W - .02, D, .34, over=.07, cols=7, rows=4)
    else: bl.tiled_gable(b, 0, y, .78, D - .02, W, .40, over=.07, cols=6, rows=4, rz=PI / 2); bl.window(b, 0, F - .012, .92, .11, .12)
    bl.door(b, -.10, f - .01, .19, .31)
    for x in ((.13, .26) if v == 0 else (.14,)): bl.window(b, x, f - .01, .24, .10, .15)
    for x in ((-.26, 0, .26) if v == 0 else (-.14, .14)): bl.window(b, x, F - .012, .60, .13, .18)
    bl.chimney(b, .22 if v == 0 else -.17, y + .12, .85, 1.24, .13, .13); bl.lantern(b, .03, f - .07, .34)
    to = "stone2" if v == 0 else "wood"         # kiremit kırmızısı tavernanın işareti: kasaba evi kayrak veya ahşap çatılı
    b.c = [to + c[4:] if c.startswith("roof") else c for c in b.c]
    return b

def bakery():
    """Fırıncılar: kocaman kubbe fırın, yüksek baca, ön tezgâhta ekmek"""
    b = K(); b.box((0, .08, .05), (1.02, .84, .10), S2)
    b.frustum((-.14, .12, .10), .40, .37, .20, ST, n=10); b.frustum((-.14, .12, .30), .37, .24, .20, "plaster", n=10); b.frustum((-.14, .12, .50), .24, .06, .10, "plaster+", n=10, top="plaster+")
    b.box((-.14, -.26, .22), (.28, .07, .24), S2); b.box((-.14, -.285, .20), (.19, .05, .16), "glow")
    bl.chimney(b, -.14, .34, .3, 1.30, .20, .20)
    for x in (.27, .49): b.box((x, -.22, .22), (.035, .035, .44), T); b.box((x, .30, .28), (.035, .035, .56), T)
    b.box((.38, .04, .50), (.36, .66, .04), "roof", rot=(.21, 0, 0)); b.box((.38, -.20, .24), (.30, .16, .04), WD)
    for i in range(3): b.blob((.29 + i * .09, -.20, .30), .055, "wheat2+", seed=i, sub=0, squash=(.7, 1.4, .8))
    return b

def cooper():
    """Fıçıcılar: yatık dev fıçı biçiminde dükkân"""
    b = K(); b.box((0, .08, .04), (1.0, .82, .08), S2); r = .40
    for s, a, c in ((-1, -.38, .86), (1, .36, .86)): pass
    for x0, r0, r1 in ((-.46, .36, .44), (-.15, .44, .44), (.15, .44, .36)): b.frustum((x0, .10, .48), r0, r1, .31 if x0 != -.15 else .30, WD, n=12, top="wood", rot=(0, PI / 2, 0))
    for x, q in ((-.40, .385), (-.17, .45), (.13, .45), (.38, .385)): b.frustum((x, .10, .48), q, q, .045, "stone2-", n=12, rot=(0, PI / 2, 0))
    for x in (-.32, .32): b.box((x, .10, .10), (.10, .70, .12), T)
    bl.door(b, 0, -.33, .24, .40, .08); b.gable((0, -.32, .50), (.36, .16), .12, "roof", over=.04, rz=0)
    for x, y in ((-.36, -.32), (.34, -.34), (.50, -.20)): bl.barrel(b, x, y, .0, .09, .19)
    bl.barrel(b, .42, -.27, .19, .08, .16)
    return b

def bandstand():
    """Çalgıcılar: sekizgen açık sahne, sivri çatı, flamalar"""
    b = K(); b.frustum((0, .02, 0), .56, .54, .16, ST, n=8, top="wood", phase=PI / 8); b.box((0, -.56, .05), (.34, .14, .10), "stone+")
    for i in range(8):
        a = PI / 8 + i * PI / 4; p = Vector((math.cos(a) * .47, .02 + math.sin(a) * .47, 0)); b.box((p.x, p.y, .46), (.05, .05, .62), T)
    b.frustum((0, .02, .74), .62, .0, .52, RF, n=8, phase=PI / 8); b.frustum((0, .02, .71), .58, .60, .05, T, n=8, phase=PI / 8)
    bl.pennant(b, 0, .02, 1.22, .34, .30)
    for s in (-1, 1): bl.pennant(b, s * .52, -.12, .16, .62, .20 * s)
    b.frustum((-.12, -.12, .16), .10, .12, .16, "roof", n=8, top="cream"); b.box((.14, -.06, .28), (.05, .05, .24), "wheat2", rot=(.2, .3, 0)); b.blob((.12, -.06, .22), .08, "wheat2+", sub=0, squash=(1, .5, 1.2))
    return b

def well():
    b = K(); b.frustum((0, 0, 0), .17, .16, .17, ST, n=8, top="stone2-")
    for s in (-1, 1): b.box((s * .15, 0, .26), (.035, .035, .52), T)
    b.gable((0, 0, .48), (.36, .28), .14, "roof", over=.03); b.beam((-.15, 0, .38), (.15, 0, .38), .03, WD); return b

def lamp(): b = K(); bl.lamp_post(b, 0, 0, .58); return b

def paved(tone, mix):
    """Taş döşeli hücre: üst yüzde sık küçük taşlar"""
    r = random.Random(5); b = B(); b.hexslab(top=tone + "-", side="grass", soil="dirt"); s = .19
    for j in range(-5, 6):
        for i in range(-5, 6):
            x, y = (i + .5 * (j & 1)) * s, j * s * .84
            if abs(x) < .76 and abs(x) * .5 + abs(y) * .866 < .76: b.box((x, y, .008), (s * .88, s * .72, .022), r.choice(mix), rot=(0, 0, r.uniform(-.08, .08)))
    return b

def wall_seg():
    """Bir hex kenarı (uzunluk 1); yerel X boyunca, dış yüz -Y"""
    b = K(); b.box((0, 0, .17), (1.04, .15, .34), "stone"); bl.relief(b, -.5, .5, -.078, .04, .32, 7); b.box((0, 0, .35), (1.04, .18, .03), S2)
    for i in range(4): b.box((-.375 + i * .25, -.055, .405), (.14, .06, .09), ST)
    b.frustum((.5, 0, 0), .13, .12, .46, ST, n=6, top="stone+"); return b

def gate():
    """Şehir kapısı: iki kule, kemer, flamalar. Yol yerel Y boyunca geçer"""
    b = K()
    for s in (-1, 1):
        x = s * .39; b.frustum((x, 0, 0), .21, .185, .80, ST, n=8, top="stone"); b.frustum((x, 0, .80), .23, .23, .07, S2, n=8)
        b.frustum((x, 0, .87), .27, 0, .42, RF, n=8); bl.pennant(b, x, 0, 1.25, .26, .22 * s); bl.window(b, x, -.20, .55, .09, .15)
    b.box((0, 0, .62), (.50, .22, .20), "stone"); b.box((0, 0, .74), (.52, .26, .04), S2)
    for i in range(3): b.box((-.16 + i * .16, -.09, .79), (.10, .07, .08), ST)
    for s in (-1, 1): b.box((s * .19, -.05, .26), (.03, .20, .50), WD, rot=(0, 0, s * .9)); bl.lantern(b, s * .24, -.24, .40)
    return b

def smoke():
    b = K()
    for i, (x, z, q) in enumerate(((0, .04, .055), (.05, .17, .075), (.13, .32, .10), (.25, .48, .12))): b.blob((x, 0, z), q, "cream+", seed=i, sub=1, jitter=.06)
    return b
def hay():
    b = K(); b.frustum((0, 0, 0), .17, .19, .12, "wheat2", n=8); b.frustum((0, 0, .12), .19, 0, .20, "wheat", n=8); return b
def dummy():
    b = K(); b.box((0, 0, .20), (.035, .035, .40), T); b.box((0, 0, .28), (.26, .03, .03), T); b.blob((0, 0, .25), .075, "wheat2", sub=0, squash=(1, .8, 1.5)); b.blob((0, 0, .42), .05, "plaster", sub=0); return b
def rail():
    b = K(); bl.fence(b, [(-.5, 0), (-.17, 0), (.17, 0), (.5, 0)], .16); return b
ROUGH = {"tall0": lambda: tall_house(0), "tall1": lambda: tall_house(1), "firin": bakery, "fici": cooper, "calgi": bandstand, "well": well, "lamp": lamp,
         "paved": lambda: paved("plaster", ["plaster-", "plaster-", "cream-", "stone+"]), "street": lambda: paved("stone", ["stone+", "stone+", "stone", "dirt+", "plaster-"]), "wall": wall_seg, "gate": gate, "hay": hay, "smoke": smoke, "dummy": dummy, "rail": rail}

# ---------- sahne ----------
LIB = {}
def lib(n):
    """Model bir kez yüklenir, sahneye koleksiyon kopyası olarak konur"""
    if n in LIB: return LIB[n]
    c = bpy.data.collections.new(n); old = set(bpy.data.objects)
    if n in ROUGH: K.rnd = random.Random(7); to_object(n, ROUGH[n]())
    else:
        fog = n == "fog"; f = "tile_grass" if fog else n
        p = os.path.join(ROOT, "Assets", "Models", f + ".glb")
        if not os.path.exists(p): raise SystemExit("model yok: " + f)
        bpy.ops.import_scene.gltf(filepath=p)
    for o in set(bpy.data.objects) - old:
        for u in list(o.users_collection): u.objects.unlink(o)
        c.objects.link(o)
        if o.type != "MESH": continue
        for s in o.material_slots:
            if n == "fog": s.material = FOG
            elif n == "smoke": s.material = SMOKE
            elif s.material and s.material.name.startswith("HT_Glow"):
                next(x for x in s.material.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Emission Strength"].default_value = 1.1
    LIB[n] = c; return c

def put(n, at, rz=0.0, s=1.0):
    e = bpy.data.objects.new(n, None); e.instance_type = "COLLECTION"; e.instance_collection = lib(n)
    e.location = at; e.rotation_euler = (0, 0, rz); e.scale = (s, s, s) if not isinstance(s, tuple) else s; bpy.context.scene.collection.objects.link(e); return e

def road_piece(c, arms):
    for k in range(6):
        n = "prop_road_" + ("".join(str(a) for a in sorted((d - k) % 6 for d in arms)) or "x")
        if os.path.exists(os.path.join(ROOT, "Assets", "Models", n + ".glb")): put(n, pos(c), k * PI / 3, FIT); return

def build(stage, wall=False):
    global FOG, SMOKE
    LIB.clear(); bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; S = STAGE[stage]; rnd = random.Random(3)
    FOG = bpy.data.materials.new("fog"); FOG.use_nodes = True; p = FOG.node_tree.nodes["Principled BSDF"]; p.inputs["Base Color"].default_value = (.20, .27, .24, 1); p.inputs["Roughness"].default_value = 1; p.inputs["Alpha"].default_value = .50
    SMOKE = bpy.data.materials.new("smoke"); SMOKE.use_nodes = True; p = SMOKE.node_tree.nodes["Principled BSDF"]; p.inputs["Base Color"].default_value = (.95, .92, .86, 1); p.inputs["Roughness"].default_value = 1; p.inputs["Alpha"].default_value = .42
    land = set(START) | set(OPEN); res = {**RES, **{c: t for c, t in OPEN.items() if t}}
    work = {c: n for w in S["work"] for c, n in w.items()}; ward, houses = S["ward"], S["houses"]; road = S["road"]; T0 = (6, 6)
    yard = YARD if stage >= 3 else []
    used = [set(res), set(work), set(ward), set(houses), set(road) | set(S["square"]), set(yard), {T0}]
    for i, a in enumerate(used):                                  # hiçbir hücrede iki şey olmasın
        assert a <= land, (stage, a - land)
        for b in used[i + 1:]: assert not a & b, (stage, a & b)
    for h in houses: assert any(n in road or n in houses for n in near(h)), h
    for h in ward: assert sum(n in houses for n in near(h)) >= 2, h
    for c in list(houses) + list(ward) + list(road) + yard: assert ring(c) <= 4, c
    free = [c for c in land if ring(c) <= 4 and not any(c in u for u in used)]
    print("SEHIR aşama", stage, "ev", len(houses), "mahalle", len(ward), "yol", len(road), "işlik", len(work), "4 halka içinde boş hücre", len(free))
    # zemin
    town = set(houses) | set(ward) | set(road)
    for c in sorted(land):
        t = res.get(c)
        if t in ("wheat", "stone"): put("tile_" + t, pos(c), hsh(c) % 6 * PI / 3, FIT); continue
        n = "tile_grass"
        if c in S["square"]: n = "paved"
        elif stage == 4 and c in town: n = "street"
        elif c in road or c == (1, 7) and stage >= 2 or c == (6, 11) and stage >= 3: n = "tile_plain"
        elif c in DIRT and not any(c in u for u in used): n = "tile_dirt_" + "abcd"[hsh(c) % 4]
        elif not any(c in u for u in used) and hsh(c) % 5 < 3: n = ["tile_meadow", "tile_heath", "tile_pebbles", "tile_mushroom"][hsh(c) // 5 % 4]
        put(n, pos(c), hsh(c) % 6 * PI / 3 if n not in ("paved", "street") else 0, FIT)
    m = 1 if stage == 4 else 0
    fog = {n for c in land for n in near(c) if n not in land and -m <= n[0] <= 12 + m and -m <= n[1] <= 11 + m}
    for c in fog: put("fog", pos(c), hsh(c) % 6 * PI / 3, FIT)
    # kaynak, işlik, taverna
    for c, t in res.items():
        if t == "wood":
            r = random.Random(hsh(c)); a0 = r.random() * 6
            for i in range(5): a = a0 + i * 1.2566 + r.uniform(-.2, .2); q = r.uniform(.46, .56); put("prop_tree", pos(c) + Vector((math.cos(a) * q, math.sin(a) * q, 0)), r.random() * 6, r.uniform(.72, 1))
    for c, n in work.items(): put(n, pos(c))
    put(S["tavern"], pos(T0), 0, 1.12 if stage >= 3 else 1)     # kasabadan sonra taverna %12 büyür; hücreyi aşmaz
    # yol: komşu yol hücresine, tavernaya ve kapıya kol
    square = S["square"]; net = set(road) | {T0}
    exits = {(2, 7): 3} if stage >= 2 else {}
    if stage >= 3: exits[(6, 10)] = 5
    for c in road:
        if c in square: continue
        arms = [d for d, n in enumerate(near(c)) if n in net or n in square or exits.get(c) == d]
        if c == (6, 4): arms = [d for d in arms] + [d for d, n in enumerate(near(c)) if n in ((5, 3), (6, 3))]
        road_piece(c, sorted(set(arms)))
    if stage >= 2: road_piece((1, 7), [0, 3])
    if stage >= 3: road_piece((6, 11), [2, 5])
    # evler
    for i, c in enumerate(houses):
        if c in S["tall"]: v = hsh(c) // 3 % 2; put("tall%d" % v, pos(c), rnd.uniform(-.10, .10), .90); top = (.20, .16, 1.17) if v == 0 else (-.15, .16, 1.17)
        else: put("building_house_" + "abc"[i % 3], pos(c), rnd.uniform(-.12, .12)); top = ((.385, .12, .97), (-.15, .20, 1.24), (0, .12, 1.05))[i % 3]
        if stage < 4 or i % 2 == 0: put("smoke", pos(c) + Vector(top))
    for c, n in ward.items(): put(n, pos(c))
    # meydan: tavernanın hemen önündeki (5,7) ve (6,7) alçak kalır, pazar bir sıra geride (6,8) durur; tente taverna tabelasını kapatmasın
    if square:
        put("building_market", pos((6, 8)) + Vector((-.36, .10, .02)), .10, .80); put("building_market", pos((6, 8)) + Vector((.46, -.18, .02)), -.12, .74)
        put("well", pos((6, 7)) + Vector((.30, -.20, .02)), .2)
        for c, dx, dy in (((5, 7), -.62, .25), ((6, 7), .62, .25), ((6, 8), -.70, -.38), ((6, 8), .1, -.72)): put("lamp", pos(c) + Vector((dx, dy, .02)))
        for c in road:
            if c not in square and (stage == 4 or c in ((3, 7), (6, 9))): put("lamp", pos(c) + Vector((.30, .42, .02) if c != (3, 7) else (0, .42, .02)))
    # kışla çayırı
    if yard:
        C = sum((pos(c) for c in yard), Vector()) / 3
        for c in yard:
            for d, n in enumerate(near(c)):
                if n not in yard and not (c == (4, 8) and d == 1): a = d * PI / 3; put("rail", pos(c) + Vector((math.cos(a), math.sin(a), 0)) * .80, a + PI / 2, .96)
        for v in ((-.7, .35), (-.45, .1), (.9, .3)): put("hay", C + Vector((*v, 0)))
        for v in ((.05, -.15), (.45, -.25), (-.2, -.75)): put("dummy", C + Vector((*v, 0)))
    # kapı ve sur
    edge = lambda c, d: (pos(c) + Vector((math.cos(d * PI / 3), math.sin(d * PI / 3), 0)) * .866, d * PI / 3 + PI / 2)
    if stage == 4: p, a = edge((6, 10), 5); put("gate", p, a)
    if wall:
        n = 0
        for x in range(0, 13):
            for y in range(0, 12):
                if ring((x, y)) != 4: continue
                for d, q in enumerate(near((x, y))):
                    if ring(q) != 5 or ((x, y), d) == ((6, 10), 5): continue
                    p, a = edge((x, y), d)
                    if ((x, y), d) == ((2, 7), 3): put("gate", p, a, (.9, .9, .9)); continue
                    put("wall", p, a); n += 1
        print("SEHIR sur parçası", n)
    # insanlar: yol, meydan ve taverna önü
    spots = [pos(c) + Vector((dx, dy, .04)) for c in (road if len(road) > 4 else road * 2) for dx, dy in ((-.45, -.10), (.38, .08), (.05, -.14))] if road else []
    if square: spots += [pos(c) + Vector((dx, dy, .03)) for c in ((6, 7), (5, 7), (6, 8)) for dx, dy in ((-.35, -.25), (.35, -.30), (.05, .35), (.5, .15), (0, -.55)) if c != (5, 7) or dy < 0]
    door = [pos(T0) + Vector(v) for v in ((.02, -.98, 0), (.42, -1.02, 0), (.82, -.74, 0))]   # soldaki bira tabelası açık kalsın
    rnd.shuffle(spots); got = []
    for s in door + spots:
        if len(got) < S["folk"] and all((s - g).length > .34 for g in got): got.append(s)
    for i, s in enumerate(got): put("char_guest_" + "abc"[i % 3], s, rnd.uniform(-1, 1), .95)
    for c, n, v in (((3, 5), "char_lumberjack", (.62, -.55, 0)), ((5, 4), "char_lumberjack", (-.1, -.7, 0)), ((7, 8), "char_farmer", (-.2, -.1, .02)), ((8, 8), "char_farmer", (.3, .1, .02)),
                    ((9, 9), "char_farmer", (0, 0, .02)), ((7, 5), "char_miner", (-.45, -.6, 0)), ((8, 4), "char_miner", (.5, -.6, 0))): put(n, pos(c) + Vector(v), rnd.uniform(-1, 1))
    # bakış: oyunun ortografik kamerası (46.65 derece), dört aşamada aynı yer ve yakınlık
    t = math.radians(43.35); UP = Vector((0, math.cos(t), math.sin(t))); BACK = Vector((0, -math.sin(t), math.cos(t)))
    ctr = pos(T0) + UP * .30; W = 1920 / ZOOM / PPU
    cd = bpy.data.cameras.new("c"); cd.type = "ORTHO"; cd.ortho_scale = W; cd.clip_end = 200; co = bpy.data.objects.new("c", cd); sc.collection.objects.link(co)
    co.rotation_euler = (t, 0, 0); co.location = ctr + BACK * 50; sc.camera = co
    im = bpy.data.images.load(os.path.join(ROOT, "Assets", "Art", "UI", "bg_kit.png")); bm = bpy.data.materials.new("bg"); bm.use_nodes = True; nt = bm.node_tree; nt.nodes.clear()
    tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = im; em = nt.nodes.new("ShaderNodeEmission"); o_ = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(tx.outputs[0], em.inputs[0]); nt.links.new(em.outputs[0], o_.inputs[0])
    h = max(W * 9 / 16, W * im.size[1] / im.size[0]) / 2 * 1.03; w = h * im.size[0] / im.size[1]; R = Vector((1, 0, 0)); me = bpy.data.meshes.new("bg"); C = ctr - BACK * 60
    me.from_pydata([C - R * w - UP * h, C + R * w - UP * h, C + R * w + UP * h, C - R * w + UP * h], [], [(0, 1, 2, 3)]); uv = me.uv_layers.new()
    for i, q in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))): uv.data[i].uv = q
    me.materials.append(bm); bg = bpy.data.objects.new("bg", me); sc.collection.objects.link(bg)
    for v in ("visible_shadow", "visible_diffuse", "visible_glossy", "visible_transmission"): setattr(bg, v, False)
    l = bpy.data.lights.new("s", "SUN"); l.energy = 3.5; l.color = (1, .89, .72); l.angle = .05; lo = bpy.data.objects.new("s", l); lo.rotation_euler = (math.radians(46), 0, math.radians(-38)); sc.collection.objects.link(lo)
    wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True; bk = next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND"); bk.inputs[0].default_value = (.66, .66, .84, 1); bk.inputs[1].default_value = .80
    sc.render.engine = "CYCLES"; sc.cycles.samples = 12 if FAST else 40; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 3; sc.cycles.transparent_max_bounces = 8
    sc.render.threads_mode = "FIXED"; sc.render.threads = 6                    # makine başka işlerle de dolu
    sc.view_settings.view_transform = "Standard"; sc.render.resolution_x, sc.render.resolution_y = 1920, 1080; sc.render.resolution_percentage = 60 if FAST else 100
    os.makedirs(OUT, exist_ok=True); sc.render.filepath = os.path.join(OUT, "asama_%d%s.png" % (stage, "_surlu" if wall else "")); bpy.ops.render.render(write_still=True); print("SEHIR", sc.render.filepath)

for a in WANT: build(4 if a == "sur" else int(a), a == "sur")

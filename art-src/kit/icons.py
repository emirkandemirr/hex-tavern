"""UI ikonları ve portreler; kit parçaları ve Assets/Models modellerinden, saydam zemin.
blender -b -P art-src/kit/icons.py [-- ad1 ad2 ...] [--sheet çıktı.png]
Rozet (UIStyle.badge) dolu alanı kırpıp büyüttüğü için gölge/hale yok; siluet kareye yakın tutulur."""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
from mathutils import Vector, Euler
from kit import B, OUT, ROOT, to_object
from chars import loft

DST = os.path.join(ROOT, "Assets", "Art", "UI", "kit")
TAU = math.tau

# --- kaynak ikonları: sahnedekilerin kalın, az parçalı hali ---
def stone():
    b = B()
    for x, y, z, r, s in ((-.05, .10, .30, .36, 4), (-.33, -.16, .16, .23, 9), (.27, -.14, .18, .26, 15)):
        b.blob((x, y, z), r, "stone+", seed=s, jitter=.12, sub=0, squash=(1.05, .95, .95), colors=["stone+", "stone+", "stone+", "stone"])
    return b

def wood():
    b = B()
    for y, z in ((-.17, .16), (.17, .16), (0, .45)):
        b.frustum((-.42, y, z), .165, .165, .84, "wood+", n=8, rot=(0, math.pi / 2, 0), phase=math.pi / 8)
        b.frustum((.415, y, z), .125, .125, .02, "wheat+", n=8, rot=(0, math.pi / 2, 0), phase=math.pi / 8)
        b.frustum((.43, y, z), .055, .055, .02, "wheat2", n=8, rot=(0, math.pi / 2, 0), phase=math.pi / 8)
    return b

def wheat():
    b = B()
    loft(b, [(0, .19, .14), (.30, .085, .075), (.40, .085, .075), (.56, .17, .12)], ["wheat2", "wheat2", "wheat2+"], n=8)
    loft(b, [(.29, .115, .10), (.40, .115, .10)], "roof+", n=8)
    for i, (a, y) in enumerate(((-.62, 0), (-.31, .03), (0, .05), (.31, .03), (.62, 0), (-.17, -.08), (.17, -.08))):
        s, L = math.sin(a), .40 if i < 5 else .30; base = Vector((s * .20, y, .47))
        d = Vector((s, -.05, math.cos(a))).normalized(); m = base + d * L * .42; px, r = d.cross(Vector((0, 1, 0))).normalized(), .085
        py = d.cross(px); V = [base] + [m + px * r * math.cos(j * TAU / 4) + py * r * math.sin(j * TAU / 4) for j in range(4)] + [base + d * L * 1.15]
        b.add(V, [(0, 1 + (j + 1) % 4, 1 + j) for j in range(4)] + [(1 + j, 1 + (j + 1) % 4, 5) for j in range(4)], "wheat+" if i % 2 == 0 else "wheat")
    return b

def beer():
    b = B()
    loft(b, [(0, .29, .29), (.08, .29, .29), (.08, .27, .27), (.46, .27, .27), (.46, .29, .29), (.54, .29, .29), (.62, .27, .27)],
         ["wood", "wood", "wheat", "wood", "wood", "wheat"], n=10)
    for x, y, z, r, s in ((0, 0, .66, .26, 2), (-.19, -.10, .66, .15, 5), (.02, -.20, .65, .15, 8), (.20, -.06, .67, .14, 3), (-.05, .1, .78, .15, 6)):
        b.blob((x, y, z), r, "cream+", seed=s, sub=1, jitter=.05, squash=(1, 1, .72), colors=["cream+", "cream+", "cream"])
    for p, q in (((.25, 0, .47), (.47, 0, .45)), ((.45, 0, .49), (.45, 0, .12)), ((.47, 0, .15), (.25, 0, .13))): b.beam(p, q, .10, "wood+", .12)
    return b

def fish():
    import env
    b = B(); env.fish(b, 0, 0, .3, 1.0, 0, .45, ("stone+", "cream+", "stone2+")); return b

def game():
    import env
    b = env.haunch(B(), 3.4); a = B(); from mathutils import Matrix
    return a.add(b.v, b.f, list(b.c), Matrix.Rotation(-.55, 4, "Y"))

def grill():
    """Tahta tabakta kızarmış balık, yanında ot"""
    import env
    b = B(); b.frustum((0, 0, 0), .50, .56, .07, "wood", n=12, top="wood+"); f = B(); env.fish(f, 0, 0, 0, .92, 0, 0, ("wheat2", "wheat+", "wood"))
    from mathutils import Matrix
    b.add(f.v, f.f, list(f.c), Matrix.Translation((0, -.02, .20)) @ Matrix.Rotation(-.95, 4, "X"))
    for x, r in ((-.34, .1), (.36, .12)): b.blob((x, .22, .13), r, "leaf2+", seed=3, sub=0, colors=["leaf2+", "leaf+"])
    b.blob((.20, -.36, .12), .075, "roof+", seed=6, sub=0, colors=["roof+"]); return b

def stew():
    """Çömlek kâsede yahni, içinde kaşık"""
    b = B(); loft(b, [(0, .22, .22), (.07, .20, .20), (.12, .36, .36), (.38, .46, .46), (.46, .47, .47), (.46, .40, .40), (.40, .38, .38)], ["timber+", "timber+", "timber+", "wood", "wood+", "timber", "roof"], n=12)
    for x, y, r, c in ((-.18, -.08, .11, "roof+"), (.10, -.16, .10, "wheat+"), (.06, .12, .11, "roof+"), (-.10, .16, .09, "leaf2+"), (.24, .02, .08, "leaf2+"), (-.02, -.02, .09, "wheat+")): b.blob((x, y, .43), r, c, seed=int(r * 90), sub=0, colors=[c])
    b.beam((.16, .06, .44), (.52, .16, .86), .07, "wood+", .05); return b

def bread():
    """Üstü çizikli köy somunu"""
    b = B(); b.blob((0, 0, .24), .46, "wheat2", seed=4, sub=2, jitter=.02, squash=(1.08, .80, .62), colors=["wheat2", "wheat2+"])
    for x in (-.22, 0, .22): b.beam((x - .07, -.20, .50 - abs(x) * .22), (x + .07, .16, .54 - abs(x) * .22), .07, "cream+", .05)
    return b

def grape():
    b = B()
    for z, r, n in ((.62, .20, 6), (.48, .25, 7), (.33, .19, 6), (.19, .11, 4), (.07, 0, 1)):
        for i in range(n): a = i * TAU / n + z * 7; b.blob((math.cos(a) * r, math.sin(a) * r, z), .115, "grape", seed=i, sub=1, jitter=.03, colors=["grape", "grape", "grape+"])
    b.beam((0, 0, .68), (.05, 0, .92), .06, "timber+")
    for x, a in ((-.22, .5), (.26, -.4)): b.blob((x, -.02, .80), .20, "leaf2", seed=4, sub=0, jitter=.08, squash=(1.2, .8, .30), colors=["leaf2", "leaf+"])
    return b

def wine():
    """Toprak sürahi ve dolu kadeh"""
    b = B()
    for z, r0, r1, h, c in ((0, .19, .28, .16, "wood"), (.16, .28, .27, .18, "wood+"), (.34, .27, .13, .22, "wood"), (.56, .13, .12, .10, "wood-"), (.66, .13, .18, .08, "wood+")): b.frustum((-.20, .06, z), r0, r1, h, c, n=10, top="grape")
    b.beam((-.42, .06, .60), (-.54, .06, .46), .055, "wood-"); b.beam((-.54, .06, .47), (-.45, .06, .28), .055, "wood-")
    x, y = .28, -.16; b.frustum((x, y, 0), .15, .13, .04, "stone+", n=10); b.frustum((x, y, .04), .035, .035, .18, "stone+", n=8)
    b.frustum((x, y, .21), .07, .19, .13, "stone+", n=10); b.frustum((x, y, .34), .19, .175, .13, "stone+", n=10, top="grape"); return b

def coin(b, m_loc, rot, r=.27, h=.085):
    c = B(); c.frustum((0, 0, 0), r, r, h, "wheat2+", n=12, top="wheat+")
    c.frustum((0, 0, h - .004), r * .74, r * .74, .02, "wheat2", n=12, top="wheat")
    from mathutils import Matrix
    return b.add(c.v, c.f, list(c.c), Matrix.LocRotScale(Vector(m_loc), Euler(rot), None))

def gold():
    b = B()
    for i, (x, y) in enumerate(((0, 0), (.02, -.015), (-.015, .01), (.01, 0))): coin(b, (-.14 + x, .10 + y, i * .098), (0, 0, i * .2))
    for i in range(2): coin(b, (.36, .0 + i * .02, i * .098), (0, 0, i * .3), .25)
    coin(b, (.06, -.28, .26), (math.radians(68), 0, math.radians(8)), .27)
    return b

def hammer():
    """Kameraya dik düzlemde çapraz çekiç"""
    b = B(); a = math.radians(-38); ux, uz = Vector((math.cos(a), 0, math.sin(a))), Vector((-math.sin(a), 0, math.cos(a)))
    P = lambda u, w, y=0: ux * u + uz * w + Vector((0, y, 0))
    b.beam(P(0, -.52), P(0, .40), .13, "wood+", .13); b.beam(P(0, -.56), P(0, -.40), .16, "wheat2", .16)
    b.beam(P(-.20, .36), P(.20, .36), .27, "stone+", .27)
    for s in (-1, 1): b.beam(P(s * .19, .36), P(s * .33, .36), .33, "stone", .33)
    b.beam(P(0, .49), P(0, .53), .15, "wheat", .15)
    return b

# ad: (kaynak, (en, boy), yaw, kamera yüksekliği)  yaw: modelin kendi çevresinde dönüşü (derece)
KITS = {"icon_stone": (stone, 0, 28), "icon_wood": (wood, -58, 24), "icon_wheat": (wheat, 0, 12),
        "icon_beer": (beer, -12, 22), "icon_fish": (fish, 0, 4), "icon_game": (game, 0, 10), "icon_grill": (grill, 0, 38), "icon_stew": (stew, 0, 34), "icon_bread": (bread, 0, 34), "icon_grape": (grape, 0, 8), "icon_wine": (wine, 0, 16), "icon_gold": (gold, 0, 30), "icon_hammer": (hammer, 12, 8)}
WORKERS = {"worker_wood": ("char_lumberjack", 24, 12), "worker_wheat": ("char_farmer", 24, 6), "worker_stone": ("char_miner", 24, 10), "worker_fish": ("char_fisher", 24, 6), "worker_game": ("char_hunter", 24, 8), "worker_grape": ("char_vintner", 24, 6), "worker_garson": ("char_waiter", -20, 10)}
BUILDS = {"icon_clear": ("tile_stumps", 24, 30), "icon_aqueduct": ("building_aqueduct_3", 24, 22), "icon_barracks": ("building_barracks", 24, 22), "icon_gate": ("building_gate", 20, 16), "icon_market": ("building_market", 0, 28), "icon_bakers": ("building_guild_bakers", 28, 24), "icon_coopers": ("building_guild_coopers", 28, 24), "icon_carpenters": ("building_guild_carpenters", 28, 24), "icon_dicers": ("building_guild_dicers", 28, 24), "icon_minstrels": ("building_guild_minstrels", 28, 24),
          "icon_house": ("building_house_a", 28, 24), "icon_road": ("prop_road_03", 30, 40), "icon_tavern": ("building_tavern", 28, 26), "icon_tavern_l2": ("building_tavern_l2", 28, 26), "icon_tavern_l3": ("building_tavern_l3", 28, 26),
          "icon_blacksmith": ("building_blacksmith", 28, 28), "icon_lumbermill": ("building_lumbermill", 28, 28),
          "icon_windmill": ("building_mill", 22, 22), "icon_dice_tower": ("building_dice_tower", 28, 24)}

def light(kind, energy, rot, color, angle=.3):
    l = bpy.data.lights.new("l", "SUN"); l.energy, l.color, l.angle = energy, color, angle
    o = bpy.data.objects.new("l", l); o.rotation_euler = [math.radians(v) for v in rot]; bpy.context.scene.collection.objects.link(o)

def shot(name, size, yaw, elev):
    sc = bpy.context.scene; W, H = size
    root = bpy.data.objects.new("root", None); sc.collection.objects.link(root)
    for o in [o for o in bpy.data.objects if o.parent is None and o.type in ("MESH", "EMPTY") and o is not root]: o.parent = root
    root.rotation_euler = (0, 0, math.radians(yaw)); bpy.context.view_layer.update()
    rot = Euler((math.radians(90 - elev), 0, 0)); R = rot.to_matrix(); inv = R.transposed()
    pts = [inv @ (o.matrix_world @ v.co) for o in bpy.data.objects if o.type == "MESH" for v in o.data.vertices]
    lo = [min(p[k] for p in pts) for k in range(3)]; hi = [max(p[k] for p in pts) for k in range(3)]
    c = bpy.data.cameras.new("c"); c.type = "ORTHO"; c.sensor_fit = "HORIZONTAL"
    c.ortho_scale = max(hi[0] - lo[0], (hi[1] - lo[1]) * W / H) / .95; c.clip_end = 100
    co = bpy.data.objects.new("c", c); sc.collection.objects.link(co); co.rotation_euler = rot
    co.location = R @ Vector(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, hi[2] + 10)); sc.camera = co
    k = 1.25 if name in WORKERS else 1; light("key", 3.6 * k, (48, 0, -38), (1, .93, .80)); light("fill", 1.0, (65, 0, 50), (.80, .84, 1)); light("rim", 2.2, (-60, 0, 20), (1, .90, .72))
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (.80, .80, .92, 1); bg.inputs[1].default_value = .75
    r = sc.render; r.engine = "CYCLES"; sc.cycles.samples = 64; sc.cycles.use_denoising = True; sc.view_settings.view_transform = "Standard"
    r.film_transparent = True; r.image_settings.file_format = "PNG"; r.image_settings.color_mode = "RGBA"
    r.resolution_x, r.resolution_y, r.filepath = W, H, os.path.join(DST, name + ".png"); bpy.ops.render.render(write_still=True)

def make(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if name in KITS:
        f, yaw, el = KITS[name]; to_object(name, f()); size = (192, 192)
    else:
        m, yaw, el = (WORKERS.get(name) or BUILDS[name]); size = (192, 256) if name in WORKERS else (256, 256)
        bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, m + ".glb"))
        for o in list(bpy.data.objects):                     # portre: bacaksız büst, yüz ve alet büyük okunur
            if o.name.startswith("leg_"): bpy.data.objects.remove(o)
            elif name in WORKERS and o.name.startswith("arm_r"): o.location.x -= .025; o.location.z += .03
    shot(name, size, yaw, el); print("ICON", name)

# --- inceleme tablosu: 76 px, koyu kahve ---
def load(p):
    im = bpy.data.images.load(p, check_existing=False); im.colorspace_settings.name = "Non-Color"; w, h = im.size
    return np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]

def fit(a, box):
    """Dolu alanı kırp, uzun kenarı box piksele alan ortalamasıyla indir (UIStyle.badge gibi)"""
    ys, xs = np.where(a[..., 3] > 0); a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy(); a[..., :3] *= a[..., 3:]
    k = box / max(a.shape[:2])
    def W(n):
        m = max(1, round(n * k)); e = np.linspace(0, n, m + 1); i = np.arange(n)
        w = np.clip(np.minimum(e[1:, None], i + 1) - np.maximum(e[:-1, None], i), 0, None); return w / w.sum(1, keepdims=True)
    return np.einsum("ij,jkc,lk->ilc", W(a.shape[0]), a, W(a.shape[1]))

def sheet(path):
    names = list(KITS) + list(WORKERS) + list(BUILDS); C = 150; can = np.ones((470, C * len(names), 4), np.float32); can[..., :3] = (.17, .11, .07)
    def put(a, cx, cy):
        h, w = a.shape[:2]; y, x = int(cy - h / 2), int(cx - w / 2); d = can[y:y+h, x:x+w]; d[..., :3] = a[..., :3] + d[..., :3] * (1 - a[..., 3:])
    yy, xx = np.mgrid[:470, :can.shape[1]]
    for i, n in enumerate(names):
        a = load(os.path.join(DST, n + ".png")); cx = C * i + C / 2
        put(fit(a, 140), cx, 85); put(fit(a, 76), cx, 215)
        for cy, r, f in ((310, 38, 49), (410, 33, 50)):       # rozet: 76 px / %64 ve 66 px / %76
            d = np.hypot(xx - cx, yy - cy); can[d < r, :3] = (.91, .66, .29); can[d < r - 4, :3] = (.24, .155, .095); put(fit(a, f), cx, cy)
    im = bpy.data.images.new("sheet", can.shape[1], 470); im.colorspace_settings.name = "Non-Color"
    im.pixels = can[::-1].ravel().tolist(); im.filepath_raw = path; im.file_format = "PNG"; im.save()

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []; out = None
    if "--sheet" in a: i = a.index("--sheet"); out = os.path.abspath(a[i + 1]); a = a[:i] + a[i + 2:]
    os.makedirs(DST, exist_ok=True)
    for n in a or [*KITS, *WORKERS, *BUILDS]: make(n)
    if out: sheet(out)

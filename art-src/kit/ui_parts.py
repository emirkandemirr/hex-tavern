"""Arayüz parçaları: tavernanın eşyaları (studio/tasarim/arayuz_yonu.md). Hepsi kit paletinden gerçek low-poly parça,
tam karşıdan (ortografik), ışık dünyadaki gibi soldan-üstten sıcak güneş + mavi dolgu.
blender -b -P art-src/kit/ui_parts.py [-- ad1 ad2 ...]   -> Assets/Art/UI/kit/parts/*.png + parts.json

Modelleme birimi = ekran pikseli (1x); x sağa, y AŞAĞI, z izleyiciye. PNG 2 kat. parts.json değerleri PNG pikselidir.
Ayrıntı yalnız köşe dilimlerinde; render sonrası settle() gerilen dilimleri gerilme yönünde tam düzleştirir."""
import json, math, os, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
from mathutils import Vector, Matrix
from kit import B, ROOT, to_object

DST = os.path.join(ROOT, "Assets", "Art", "UI", "kit", "parts")
S = 2                                     # çözünürlük katı
TAU = math.tau
SHADOW, SHADOW_A = np.array([.11, .065, .05]), .42

# ---------- geometri yardımcıları (y aşağı) ----------
def inset(P, d):
    """Çokgeni kenarlarından d kadar içeri kaydırır (saat yönü fark etmez)"""
    n = len(P); A = sum(P[i][0] * P[(i+1) % n][1] - P[(i+1) % n][0] * P[i][1] for i in range(n)); s = 1 if A > 0 else -1; out = []
    for i in range(n):
        p0, p, p1 = (Vector(P[(i + k) % n]).to_2d() for k in (-1, 0, 1))
        a, b = (p - p0).normalized(), (p1 - p).normalized(); na, nb = Vector((-a.y, a.x)) * s, Vector((-b.y, b.x)) * s
        m = na + nb; m = m / max(.35, 1 + na.dot(nb)); out.append((p.x + m.x * d, p.y + m.y * d))
    return out

def slab(b, P, z0, z1, c, ch=2.5, side=None, edge=None):
    """Pahlı kalın levha: yan yüz, pah, üst yüz"""
    n = len(P); Q = inset(P, ch); V = [(x, y, z0) for x, y in P] + [(x, y, z1 - ch * .9) for x, y in P] + [(x, y, z1) for x, y in Q]
    F = [tuple(range(n)), tuple(range(2*n, 3*n))]; C = [side or c, c]
    for k in range(2):
        for i in range(n): F.append((k*n+i, k*n+(i+1) % n, (k+1)*n+(i+1) % n, (k+1)*n+i)); C.append((side or c) if k == 0 else (edge or c))
    b.add(V, F, C); return b

def rect(x0, y0, x1, y1, cut=(6, 6, 6, 6)):
    """Kesik köşeli dikdörtgen; cut: SÜ, SağÜ, SağA, SA. Öğe sayı ya da (yatay, dikey)"""
    k = [(c, c) if not isinstance(c, tuple) else c for c in cut]
    P = [(x0, y0 + k[0][1]), (x0 + k[0][0], y0), (x1 - k[1][0], y0), (x1, y0 + k[1][1]), (x1, y1 - k[2][1]), (x1 - k[2][0], y1), (x0 + k[3][0], y1), (x0, y1 - k[3][1])]
    return [p for i, p in enumerate(P) if p != P[i-1]]

def flat(b, P, z, c, h=.5): return slab(b, P, z - 1, z + h, c, ch=.3)
def ngon(x, y, r, n, ph=0, ry=None): return [(x + math.cos(ph + i*TAU/n) * r, y + math.sin(ph + i*TAU/n) * (ry or r)) for i in range(n)]

def nail(b, x, y, z, r=4.2, c="stone2"):
    """Dövme çivi başı: altı yüzlü alçak piramit"""
    slab(b, ngon(x, y, r, 6, .3), z - 1, z + 1.5, c, ch=.6)
    P = ngon(x, y, r * .86, 6, .3); V = [(px, py, z + 1.4) for px, py in P] + [(x, y, z + r * .75)]
    b.add(V, [tuple(range(6))] + [(i, (i+1) % 6, 6) for i in range(6)], c + "+" if c[-1] not in "+-" else c)

def knot(b, x, y, z, r, c1, c2):
    flat(b, ngon(x, y, r * 1.5, 7, .2, r), z, c1, .4); flat(b, ngon(x + r * .1, y, r * .75, 6, .5, r * .48), z + .4, c2, .4)

def crack(b, x, y, dx, dy, w, z, c):
    """Uçtan içe daralan yarık"""
    L = math.hypot(dx, dy); nx, ny = -dy / L * w, dx / L * w
    flat(b, [(x - nx, y - ny), (x + dx * .45 - nx * .3, y + dy * .45 - ny * .9), (x + dx, y + dy), (x + dx * .5 + nx * .7, y + dy * .5 + ny * .4), (x + nx, y + ny)], z, c, .3)

# ---------- parçalar ----------
# her biri: (B, (en, boy), margin, content, seçenekler); ölçüler 1x piksel, sıra sol-üst-sağ-alt
def plank():
    """Kaynak kirişi: iki tahta, iki demir kuşak"""
    b = B(); W, H = 176, 92
    slab(b, rect(4, 24, 170, 84, ((3, 5), (6, 3), (4, 8), (7, 4))), 0, 12, "timber", 3)
    slab(b, rect(7, 4, 166, 27, ((5, 4), (3, 6), 1, 1)), 0, 14, "timber+", 3)
    crack(b, 5, 62, 30, -5, 1.5, 12, "timber-"); crack(b, 169, 47, -26, 3, 1.2, 12, "timber-"); knot(b, 134.5, 71, 12, 3.6, "timber-", "dirt2-"); crack(b, 8, 15, 15, 1, 1, 14, "timber")
    for x in (19, 142):
        slab(b, rect(x, 2, x + 14, 86, (3, 3, 3, 3)), 10, 18, "stone2-", 1.8); nail(b, x + 7, 14, 18, 3.6, "stone"); nail(b, x + 7, 74, 18, 3.6, "stone")
    return b, (W, H), (44, 32, 50, 26), (44, 12, 44, 14), {}

def shelf():
    """Yapı rafı: koyu arka tahta, önde kalın raf tahtası, altta iki ahşap payanda"""
    b = B(); W, H = 200, 140
    slab(b, rect(10, 4, 188, 112, ((7, 5), (5, 8), 1, 1)), 0, 6, "timber-", 2.5)
    slab(b, rect(6, 3, 192, 20, ((6, 5), (4, 7), (3, 3), (5, 4))), 0, 12, "timber", 3)
    for x, s in ((13, 1), (185, -1)): slab(b, [(x, 116), (x + s * 26, 116), (x + s * 26, 121), (x + s * 11, 136), (x, 136)], 0, 16, "timber", 2.5)
    slab(b, rect(3, 98, 195, 122, ((4, 4), (3, 6), (7, 6), (4, 8))), 0, 24, "timber+", 4.5)
    crack(b, 5, 115, 30, -2, 1.2, 24, "timber-"); knot(b, 162, 111, 24, 3.4, "timber", "timber-"); crack(b, 187, 14, -20, -3, 1, 12, "timber-")
    nail(b, 18, 107, 24, 3.6, "stone"); nail(b, 180, 110, 24, 3.6, "stone"); crack(b, 13, 60, 0.1, -26, 1, 6, "dirt2-")
    return b, (W, H), (44, 28, 48, 48), (20, 26, 22, 44), {}

def sign():
    """Hafta sonu tabelası: birbirine geçmiş dört kalas, içerde koyu pano, köşelerde çivi"""
    b = B(); W, H = 240, 220
    slab(b, rect(18, 18, 220, 200, (2, 2, 2, 2)), 0, 5, "timber-", 1.5)
    for x0, x1, k in ((12, 38, ((5, 5), (4, 7), (6, 4), (4, 4))), (200, 226, ((4, 4), (6, 5), (4, 7), (5, 4)))): slab(b, rect(x0, 5, x1, 212, k), 0, 15, "timber", 3.5)
    slab(b, rect(3, 16, 236, 44, ((4, 9), (8, 5), (5, 8), (7, 4))), 0, 23, "timber+", 4)
    slab(b, rect(5, 172, 234, 200, ((7, 5), (4, 8), (8, 6), (4, 9))), 0, 23, "timber+", 4)
    for x in (25, 213):
        for y in (30, 186): nail(b, x, y, 23, 5)
    crack(b, 4, 33, 15, 2, 1.4, 23, "timber-"); crack(b, 235, 182, -17, 3, 1.4, 23, "timber-"); knot(b, 192, 27, 23, 4, "timber", "timber-"); knot(b, 48, 190, 23, 3.4, "timber", "timber-")
    crack(b, 208, 57, 1, -14, 1.2, 15, "timber-")
    return b, (W, H), (62, 58, 62, 66), (52, 56, 54, 62), {}

PAPER, FOLD = "cream", "plaster-"
def parchment():
    """Parşömen: düzensiz kesilmiş, sağ alt köşesi kıvrık. Orta alan bomboş."""
    b = B(); W, H = 150, 130
    P = [(6, 26), (5, 13), (9, 10), (7, 5), (17, 6), (22, 4), (120, 4), (131, 6), (139, 4), (143, 9), (141, 17), (143, 26), (143, 92), (118, 121), (30, 121), (22, 123), (12, 120), (6, 122), (4, 112), (7, 106), (6, 96)]
    slab(b, P, 0, 3, PAPER, 1.2, side="plaster-", edge="plaster")
    flat(b, [(8, 24), (8, 12), (18, 8), (24, 7)], 3, "plaster", .3); flat(b, [(9, 118), (8, 104), (28, 119)], 3, "plaster", .3)
    # kıvrık köşe: kâğıdın arka yüzü, kalkık üçgen
    V = [(143, 92, 3), (118, 121, 3), (119, 97, 11), (143, 92, 2), (118, 121, 2), (119, 97, 9.5)]
    b.add(V, [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], FOLD)
    return b, (W, H), (32, 30, 36, 38), (18, 14, 18, 16), {}

def slip():
    """Sipariş fişi: üstü katlanmış, altı yırtık küçük kâğıt; parşömenden dar ve beyaz"""
    b = B(); W, H = 110, 84
    P = [(6, 8), (102, 8), (102, 60), (99, 66), (102, 73), (95, 76), (89, 72), (82, 75), (76, 74), (32, 74), (26, 76), (20, 72), (14, 76), (9, 73), (6, 76)]
    slab(b, P, 0, 2.5, "plaster", 1, side="plaster-", edge="cream")
    slab(b, [(4, 5), (9, 3), (101, 3), (105, 6), (104, 14), (100, 15), (8, 15), (4, 13)], 2, 7, "cream", 2, side="plaster-", edge="cream")
    return b, (W, H), (32, 20, 32, 20), (14, 20, 14, 14), {}

def _invite(W, H, grand):
    b = B(); e = 9 if grand else 6
    if grand:   # içe oyuk köşeli kalın kiremit kapak, arada koyu kat
        q = 13; P = [(4, 4+q), (4+q*.55, 4+q*.55), (4+q, 4), (W-8-q, 4), (W-8-q*.55, 4+q*.55), (W-8, 4+q), (W-8, H-9-q), (W-8-q*.55, H-9-q*.55), (W-8-q, H-9), (4+q, H-9), (4+q*.55, H-9-q*.55), (4, H-9-q)]
        slab(b, P, 0, 5, "roof", 2.5); slab(b, inset(P, 7), 4, 7, "roof-", 1); slab(b, inset(P, 10), 6, 10, PAPER, 1.2, side="plaster-", edge="plaster")
    else:
        P = rect(4, 4, W - 8, H - 9, (12, 12, 12, 12)); slab(b, P, 0, 4, "roof-", 2); slab(b, inset(P, 5), 3, 7, PAPER, 1.2, side="plaster-", edge="plaster")
    z = 10 if grand else 7; L, T, Rr, Bt = 4, 4, W - 8, H - 9
    for sx, sy, cx, cy in ((1, 1, L, T), (-1, 1, Rr, T), (-1, -1, Rr, Bt), (1, -1, L, Bt)):   # köşe süsü
        if grand:
            c = (cx + sx * 25, cy + sy * 25); slab(b, [(c[0], c[1] - 6), (c[0] + 6, c[1]), (c[0], c[1] + 6), (c[0] - 6, c[1])], z - 1, z + 1.6, "roof", 1.2)
            for dx, dy in ((13, 0), (0, 13)): flat(b, ngon(c[0] + sx * dx, c[1] + sy * dy, 2.6, 4), z, "roof-", .5)
        else: flat(b, [(cx + sx * 9, cy + sy * 24), (cx + sx * 24, cy + sy * 9), (cx + sx * 24, cy + sy * 12), (cx + sx * 12, cy + sy * 24)], z, "roof", .5)
    m = 50 if grand else 34
    return b, (W, H), (m, m, m + 4, m + 5), (22, 22, 26, 27) if grand else (18, 18, 22, 23), {}
def invite(): return _invite(140, 140, False)
def invite_grand(): return _invite(180, 170, True)

# --- düğmeler: arkada sabit kalın gövde, üstünde yüz. Tuval ve gövde dört hâlde aynı; yalnız yüz oynar ---
LIP = 6
STATE = {"normal": 0, "hover": -2, "pressed": LIP - 1, "disabled": 0}
def block(b, W, H, state, face, under, edge, cuts, ch=3):
    """Gövde yüzün en alt konumundan başlar ki basılınca üstten sırıtmasın"""
    d = STATE[state]; x0, y0, x1, y1 = 5, 6, W - 8, H - 7
    slab(b, rect(x0, y0 + LIP, x1, y1, cuts), 0, 8, under, 2)
    P = rect(x0, y0 + d, x1, y1 - LIP + d, cuts); slab(b, P, 0, 16, face, ch, side=under, edge=edge); return d, x0, y0 + d, x1, y1 - LIP + d

def btn(state, main=False):
    b = B(); W, H = 104, 70; f, u, e = ("roof", "roof-", "roof+") if main else ("wood+", "wood-", "wood+")
    d, x0, y0, x1, y1 = block(b, W, H, state, f, u, e, ((8, 7), (6, 9), (9, 7), (7, 8)) if not main else (11, 11, 11, 11), 3 if not main else 3.6)
    z = 16
    if main:    # boya kalkmış köşeler: altından ahşap
        flat(b, [(x0 + 4, y1 - 17), (x0 + 10, y1 - 14), (x0 + 12, y1 - 9), (x0 + 19, y1 - 4), (x0 + 12, y1 - 4), (x0 + 4, y1 - 11)], z, "wood+", .3)
        flat(b, [(x1 - 20, y0 + 4), (x1 - 12, y0 + 4), (x1 - 4, y0 + 12), (x1 - 4, y0 + 15), (x1 - 10, y0 + 12), (x1 - 13, y0 + 8)], z, "wood", .3)
    else:       # damar, budak
        crack(b, x0 + 2, y1 - 10, 19, -2, 1, z, "wood-"); knot(b, x1 - 13, y1 - 9, z, 2.8, "wood", "wood-"); crack(b, x1 - 2, y0 + 15, -14, 2, .8, z, "wood")
    if state != "disabled":
        for x in (x0 + 11, x1 - 11): nail(b, x, y0 + 10, z, 3.2, "stone2-" if not main else "stone2")
    return b, (W, H), (30, 24, 32, 30), (16, 10 + d, 19, 17 - d), {"state": state, "tint": "main" if main else None}

def card(state):
    """Yapı kartı: aynı takoz, daha iri; solda ikon için oyulmuş gibi duran koyu pay yok, orta alan boş. Köşebentli."""
    b = B(); W, H = 150, 120; d, x0, y0, x1, y1 = block(b, W, H, state, "wood+", "wood-", "wood+", ((9, 8), (7, 11), (11, 9), (8, 10)), 4); z = 16
    crack(b, x0 + 3, y1 - 25, 26, -3, 1.2, z, "wood"); crack(b, x0 + 3, y1 - 12, 20, 1, 1, z, "wood-"); knot(b, x1 - 19, y1 - 15, z, 4, "wood", "wood-"); crack(b, x1 - 3, y1 - 27, -22, 3, 1, z, "wood")
    if state != "disabled":     # üst köşelerde demir köşebent
        for s, cx in ((1, x0), (-1, x1)):
            slab(b, [(cx + s * 3, y0 + 10), (cx + s * 10, y0 + 3), (cx + s * 28, y0 + 3), (cx + s * 25, y0 + 12), (cx + s * 12, y0 + 12), (cx + s * 12, y0 + 25), (cx + s * 3, y0 + 28)], z - 2, z + 2.5, "stone2-", 1)
            nail(b, cx + s * 10, y0 + 10, z + 2.5, 2.8, "stone")
    return b, (W, H), (42, 40, 44, 42), (16, 12 + d, 19, 19 - d), {"state": state}

def hexp(cx, cy, r): return ngon(cx, cy, r, 6, math.pi / 6)
def hex_btn(state):
    b = B(); W, H = 128, 146; d = {"normal": 0, "hover": -2, "pressed": 7}[state]; cx, cy, r = 62.5, 66, 60
    slab(b, hexp(cx, cy + 8, r), 0, 8, "wood-", 2); slab(b, hexp(cx, cy + d, r), 0, 18, "wood+", 4.5, side="wood-"); P = hexp(cx, cy + d, r * .80)
    # yüzde oyuk: içi koyu, çekiç üstünde okunur
    slab(b, P, 0, 18.6, "wood", .4); n = 6; Q = hexp(cx, cy + d, r * .73); V = [(x, y, 18.7) for x, y in P] + [(x, y, 18.7) for x, y in Q]
    flat(b, Q, 18.6, "timber", .4)
    for a in (-150, -30, 90): nail(b, cx + math.cos(math.radians(a)) * r * .885, cy + d + math.sin(math.radians(a)) * r * .885, 18, 3.6, "stone2-")
    crack(b, cx - 49, cy + d + 17, 3, -20, 1.2, 18, "wood-")
    return b, (W, H), (0, 0, 0, 0), (22, 18 + d, 25, 34 - d), {"state": state}

def hex_plate():
    """Portre zemini: ahşap çerçeveli koyu altıgen"""
    b = B(); W, H = 78, 88; slab(b, hexp(37.5, 41, 37), 0, 6, "wood-", 3); slab(b, hexp(37.5, 41, 30), 4, 6.8, "timber-", .5)
    return b, (W, H), (0, 0, 0, 0), (10, 9, 13, 15), {}

def bar_back():
    """Oluk: iki uçta kertikli takoz, arada koyu yatak"""
    b = B(); W, H = 84, 28; slab(b, rect(8, 4, 73, 22, (1, 1, 1, 1)), 0, 3, "timber-", .5)
    for y0, y1 in ((3, 7), (19, 23)): slab(b, rect(6, y0, 75, y1, (0, 0, 0, 0)), 0, 9, "timber+", 1.3)
    for x0, x1 in ((3, 13), (68, 78)):
        slab(b, rect(x0, 2, x1, 24, (3, 3, 3, 3)), 0, 12, "wood-", 2); flat(b, rect((x0 + x1) / 2 - .9, 7, (x0 + x1) / 2 + .9, 19, (0, 0, 0, 0)), 12, "timber-", .3)
    return b, (W, H), (18, 9, 20, 11), (13, 7, 16, 9), {"sh": (1.5, 2)}

def bar_fill():
    """Yeşil boyalı çıta (altın değil)"""
    b = B(); W, H = 40, 12; slab(b, rect(0, 0, 40, 12, (2, 2, 2, 2)), 0, 6, "leaf2", 2.6)
    return b, (W, H), (6, 4, 6, 4), (0, 0, 0, 0), {"sh": None}

def link(b, cy, front):
    c = "stone2"
    if front:
        P = [(4, cy - 6), (9.5, cy - 11), (15, cy - 6), (15, cy + 6), (9.5, cy + 11), (4, cy + 6)]
        for i in range(6): p, q = P[i], P[(i+1) % 6]; b.beam((*p, 6), (*q, 6), 3.6, "stone" if i % 2 else "stone2+", 3.6)
    else: slab(b, rect(7.5, cy - 11, 11.5, cy + 11, (1.5,) * 4), 7, 13, "stone2+", 1.2)
def chain():
    """Dikeyde döşenir: 32 px'te bir tekrar"""
    b = B()
    for i in range(-2, 5): link(b, 8 + i * 16, i % 2 == 0)
    return b, (20, 32), (0, 0, 0, 0), (0, 0, 0, 0), {"sh": None}

def nail_part():
    b = B(); nail(b, 9.5, 9.5, 0, 8, "stone2"); return b, (22, 22), (0, 0, 0, 0), (0, 0, 0, 0), {"sh": (2, 2.5)}

def seal():
    """Mum mühür: taşmış kenar, basılmış kupa"""
    b = B(); cx, cy = 32, 32; r = [28, 26, 29, 27, 25, 28.5, 27, 29, 26, 27.5, 25.5]
    slab(b, [(cx + math.cos(i*TAU/11) * r[i], cy + math.sin(i*TAU/11) * r[i]) for i in range(11)], 0, 8, "roof", 5, edge="roof")
    slab(b, ngon(cx, cy, 18.5, 9, .1), 7, 8.8, "roof-", .6)
    slab(b, rect(23, 25, 36, 43, (2, 2, 2, 2)), 8, 12, "roof+", 1.4); slab(b, [(22, 25), (24, 20), (29, 18), (34, 19), (37, 24), (36, 27), (23, 27)], 8, 13.5, "roof+", 1.6)
    for p, q in (((36, 30), (41, 30)), ((41, 29), (41, 38)), ((41, 38), (36, 38))): b.beam((*p, 10), (*q, 10), 2.6, "roof+", 3)
    return b, (68, 70), (0, 0, 0, 0), (0, 0, 0, 0), {"sh": (2, 3)}

def bell(b, cx, cy, k=1.0):
    """Yüzlü el çanı: koyu demir, ahşap sap (ekseni y)"""
    n = 10; R = [(-14, 5), (-11, 9), (0, 11.5), (9, 16), (13, 20), (17, 20)]; C = ["stone", "stone", "stone", "stone+", "stone2"]; V = []
    for y, r in R: V += [(cx + math.cos((i+.5)*TAU/n) * r * k, cy + y * k, 22 + math.sin((i+.5)*TAU/n) * r * k * .8) for i in range(n)]
    F = [tuple(range(n)), tuple(range((len(R)-1)*n, len(R)*n))]; c = ["stone", "stone2-"]
    for s in range(len(R)-1):
        for i in range(n): F.append((s*n+i, s*n+(i+1)%n, (s+1)*n+(i+1)%n, (s+1)*n+i)); c.append(C[s])
    b.add(V, F, c); slab(b, rect(cx - 4*k, cy - 27*k, cx + 4*k, cy - 13*k, (2, 2, 1, 1)), 14, 28, "roof", 2)
    slab(b, ngon(cx, cy + 20*k, 4.6*k, 7), 10, 24, "stone2", 2)

def icon_sound(on):
    b = B(); bell(b, 32, 33, 1.0)
    if on:
        for s in (-1, 1):
            for r, h in ((21, 8), (28, 13)):
                P = [(32 + s * (r - 3), 26 - h), (32 + s * r, 26 - h * .4), (32 + s * r, 26 + h * .4), (32 + s * (r - 3), 26 + h)]
                for p, q in zip(P, P[1:]): b.beam((*p, 30), (*q, 30), 3.4, "timber-", 3.4)
    else:
        b.beam((10, 53, 48), (54, 9, 48), 8, "timber-", 4); b.beam((9, 54, 52), (55, 8, 52), 4.6, "roof+", 5)
    return b, (64, 64), (0, 0, 0, 0), (0, 0, 0, 0), {"sh": (1.5, 2)}

def icon_sun():
    """Kiremit güneş, krem yüz: altın rengi yalnız para ve yıldızda"""
    b = B(); c = 31
    for i in range(8):
        a = i * TAU / 8; L = 28 if i % 2 == 0 else 24; u, v = Vector((math.cos(a), math.sin(a))), Vector((-math.sin(a), math.cos(a)))
        p, q, t = u * 15 + v * 6, u * 15 - v * 6, u * L; V = [(c + w.x, c + w.y, z) for z in (0, 4) for w in (p, q, t)] + [(c + u.x * 17, c + u.y * 17, 8)]
        b.add(V, [(0, 1, 2), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5), (3, 4, 6), (4, 5, 6), (5, 3, 6)], "roof+")
    P = ngon(c, c, 15, 10, .3); V = [(x, y, 0) for x, y in P] + [(x, y, 7) for x, y in P] + [(c, c, 13)]; n = 10
    b.add(V, [tuple(range(n))] + [(i, (i+1)%n, n+(i+1)%n, n+i) for i in range(n)] + [(n+i, n+(i+1)%n, 2*n) for i in range(n)], "cream+")
    return b, (64, 64), (0, 0, 0, 0), (0, 0, 0, 0), {"sh": (1.5, 2)}

def icon_star():
    b = B(); c = (31, 32.5); P = [(c[0] + math.sin(i*TAU/10) * (28 if i % 2 == 0 else 12.5), c[1] - math.cos(i*TAU/10) * (28 if i % 2 == 0 else 12.5)) for i in range(10)]
    V = [(x, y, 0) for x, y in P] + [(x, y, 4) for x, y in P] + [(*c, 14)]
    b.add(V, [tuple(range(10))] + [(i, (i+1)%10, 10+(i+1)%10, 10+i) for i in range(10)] + [(10+i, 10+(i+1)%10, 20) for i in range(10)], ["wheat2"] * 11 + ["wheat+", "wheat"] * 5)
    return b, (64, 66), (0, 0, 0, 0), (0, 0, 0, 0), {"sh": (1.5, 2)}

PARTS = {"plank": plank, "shelf": shelf, "sign": sign, "parchment": parchment, "slip": slip, "invite": invite, "invite_grand": invite_grand}
for s in STATE:
    PARTS["btn_" + s] = lambda s=s: btn(s); PARTS["btn_main_" + s] = lambda s=s: btn(s, True); PARTS["card_" + s] = lambda s=s: card(s)
    if s != "disabled": PARTS["hex_btn_" + s] = lambda s=s: hex_btn(s)
PARTS |= {"hex_plate": hex_plate, "bar_back": bar_back, "bar_fill": bar_fill, "chain": chain, "nail": nail_part, "seal": seal,
          "icon_sound_on": lambda: icon_sound(True), "icon_sound_off": lambda: icon_sound(False), "icon_sun": icon_sun, "icon_star": icon_star}

# ---------- render ----------
def load(p):
    im = bpy.data.images.load(p, check_existing=False); im.colorspace_settings.name = "Non-Color"; w, h = im.size
    a = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im); return a.reshape(h, w, 4)[::-1].astype(np.float64)
def save(a, p):
    h, w = a.shape[:2]; im = bpy.data.images.new("o", w, h, alpha=True); im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(np.clip(a, 0, 1)[::-1].astype(np.float32).ravel()); im.filepath_raw = p; im.file_format = "PNG"; im.save(); bpy.data.images.remove(im)

def render(b, W, H):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
    b.v = [Vector((p[0], -p[1], p[2])) * .01 for p in b.v]; to_object("ui", b)
    c = bpy.data.cameras.new("c"); c.type = "ORTHO"; c.sensor_fit = "HORIZONTAL"; c.ortho_scale = W * .01; o = bpy.data.objects.new("c", c); o.location = (W * .005, -H * .005, 5); sc.collection.objects.link(o); sc.camera = o
    l = bpy.data.lights.new("s", "SUN"); l.energy, l.color, l.angle = 3.3, (1, .92, .80), .03
    s = bpy.data.objects.new("s", l); s.rotation_euler = Vector((-.42, .62, .82)).to_track_quat("Z", "Y").to_euler(); sc.collection.objects.link(s)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.66, .66, .86, 1); bg.inputs[1].default_value = .62
    r = sc.render; r.engine = "CYCLES"; sc.cycles.samples = 96; sc.cycles.use_denoising = True; sc.view_settings.view_transform = "Standard"; r.film_transparent = True
    r.image_settings.file_format = "PNG"; r.image_settings.color_mode = "RGBA"; r.resolution_x, r.resolution_y = W * S, H * S
    r.filepath = os.path.join(tempfile.gettempdir(), "ht_ui_part.png"); bpy.ops.render.render(write_still=True); return load(r.filepath)

def shadow(a, off):
    """Sert, kısa gölge: siluetin kaydırılmış kopyası"""
    dx, dy = (int(round(v * S)) for v in off); sh = np.zeros(a.shape[:2]); sh[dy:, dx:] = a[:a.shape[0]-dy, :a.shape[1]-dx, 3]; al = a[..., 3]; sa = sh * SHADOW_A * (1 - al); out = al + sa
    a = a.copy(); a[..., :3] = (a[..., :3] * al[..., None] + SHADOW * sa[..., None]) / np.maximum(out, 1e-6)[..., None]; a[..., 3] = out; return a

def settle(a, m):
    """Gerilen dilimleri gerilme yönünde tek tip yapar: 9 dilimde hiçbir şey uzamaz"""
    l, t, r, bt = m; h, w = a.shape[:2]; p = a.copy(); p[..., :3] *= p[..., 3:]
    p[:t, l:w-r] = p[:t, l:w-r].mean(1, keepdims=True); p[h-bt:, l:w-r] = p[h-bt:, l:w-r].mean(1, keepdims=True)
    p[t:h-bt, :l] = p[t:h-bt, :l].mean(0, keepdims=True); p[t:h-bt, w-r:] = p[t:h-bt, w-r:].mean(0, keepdims=True); p[t:h-bt, l:w-r] = p[t:h-bt, l:w-r].mean((0, 1), keepdims=True)
    p[..., :3] /= np.maximum(p[..., 3:], 1e-6); return p

def make(name):
    b, (W, H), m, ct, o = PARTS[name](); a = render(b, W, H); st = o.get("state")
    if st: a[..., :3] *= .92 if o.get("tint") == "main" else 1.15      # yazı karşıtlığı: ahşap açık (koyu yazı), kiremit koyu (krem yazı)
    if st == "hover": a[..., :3] = a[..., :3] * 1.07 + .015
    elif st == "pressed": a[..., :3] *= .92
    elif st == "disabled":      # aynı takozun güneşte solmuş hâli
        g = a[..., :3] @ np.array([.3, .59, .11]); pale = np.array([1.0, .87, .70]) if o.get("tint") != "main" else np.array([1.0, .76, .66]); a[..., :3] = a[..., :3] * .30 + (g[..., None] * .70 + .33) * pale * .72
    if o.get("sh", 1) is not None: a = shadow(a, o.get("sh", (3, 4)))
    M = [int(v * S) for v in m]
    if any(M): a = settle(a, M)
    save(a, os.path.join(DST, name + ".png")); print("PART", name, W * S, H * S)
    return {"margin": M, "content": [max(0, int(v * S)) for v in ct]}

if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []; os.makedirs(DST, exist_ok=True); jp = os.path.join(DST, "parts.json")
    J = json.load(open(jp, encoding="utf8")) if want and os.path.exists(jp) else {}
    for n in want or PARTS: J[n] = make(n)
    with open(jp, "w", encoding="utf8", newline="\n") as f: f.write("{\n" + ",\n".join(f'  "{n}": {json.dumps(J[n])}' for n in PARTS if n in J) + "\n}\n")

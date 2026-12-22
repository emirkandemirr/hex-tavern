"""Ortak parcalar: hex taban, duvar, temel, cati, pencere, kapi, baca, varil, tabela, cicek, duman...
Butun binalar bunlardan toplanir -> ayni aileden gorunurler. Renk sadece palet materyalleri (pal_*) ile.
Birim: Blender birimi (1 birim zemin x = 75.6 px, 1 birim dikey = 51.9 px). Bkz art/CONVENTIONS.md
Stil: low-poly, duz renk, kenarlarda hafif bevel (isik yakalar), buyuk renk alanlari + kucuk ritmik detay.
"""
import math
import random

import bmesh
import bpy
import stylelock as S

BEVEL = 0.012


def _mesh_obj(name, bm, mats, parent=None, loc=(0, 0, 0), rot=(0, 0, 0)):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = False
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    ob.rotation_euler = rot
    return S.link(ob, parent)


def box(name, size, loc, mat, parent=None, rot=(0, 0, 0), bevel=True):
    """loc = kutu merkezi. bevel: ince parcalarda kapali olmali (kalinlik*0.3'u gecmez)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel:
        b = min(BEVEL, min(size) * 0.3)
        if b > 0.002:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, offset_type="OFFSET", segments=1, affect="EDGES")
    return _mesh_obj(name, bm, [mat], parent, loc, rot)


def prism(name, radius, z0, z1, top_mat, side_mat, center=(0, 0), sides=6, start_deg=90, parent=None):
    """Duzgun cokgen prizma. sides=6, start_deg=90 -> sivri ustlu hex (oyundaki hex)."""
    bm = bmesh.new()
    ang = [math.radians(start_deg + 360.0 * k / sides) for k in range(sides)]
    top = [bm.verts.new((radius * math.cos(a), radius * math.sin(a), z1)) for a in ang]
    bot = [bm.verts.new((radius * math.cos(a), radius * math.sin(a), z0)) for a in ang]
    ftop = bm.faces.new(top)
    bm.faces.new(list(reversed(bot)))
    for k in range(sides):
        bm.faces.new((top[k], bot[k], bot[(k + 1) % sides], top[(k + 1) % sides]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    for f in bm.faces:
        f.material_index = 0 if f is ftop else 1
    return _mesh_obj(name, bm, [top_mat, side_mat], parent, (center[0], center[1], 0.0))


def blob(name, loc, r, mat, parent=None, squash=1.0, subdiv=1):
    """Dusuk poligonlu kure/tas (icosphere)."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=r)
    if squash != 1.0:
        bmesh.ops.scale(bm, vec=(1.0, 1.0, squash), verts=bm.verts)
    return _mesh_obj(name, bm, [mat], parent, loc)


def cone(name, loc, r, h, mat, parent=None, segments=4):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segments, radius1=r, radius2=0.0, depth=h)
    return _mesh_obj(name, bm, [mat], parent, (loc[0], loc[1], loc[2] + h / 2.0))


def empty(name, loc=(0, 0, 0), rot=(0, 0, 0), parent=None):
    ob = bpy.data.objects.new(name, None)
    ob.location = loc
    ob.rotation_euler = rot
    return S.link(ob, parent)


# ---------------------------------------------------------------- hex taban
def flower(loc, mats, parent=None, color="flower_white", h=0.10):
    box("stem", (0.012, 0.012, h), (loc[0], loc[1], h / 2.0), mats["leaf"], parent, bevel=False)
    box("bloom", (0.05, 0.05, 0.025), (loc[0], loc[1], h + 0.012), mats[color], parent, bevel=False)
    box("bloom_c", (0.02, 0.02, 0.03), (loc[0], loc[1], h + 0.016), mats["hay"], parent, bevel=False)


def grass_tuft(loc, mats, rng, parent=None):
    """3 bicak: farkli boy, iki ton."""
    for i, (dx, dy) in enumerate(((0.0, 0.0), (0.045, 0.02), (-0.03, 0.04))):
        cone("blade", (loc[0] + dx, loc[1] + dy, 0.0), 0.028, rng.uniform(0.09, 0.17),
             mats["grass_dark"] if i != 1 else mats["grass_light"], parent, segments=3)


def rock(loc, mats, parent=None, r=0.07):
    blob("rock", (loc[0], loc[1], r * 0.35), r, mats["stone"], parent, squash=0.6)
    blob("rock_s", (loc[0] + r * 1.1, loc[1] - r * 0.4, r * 0.2), r * 0.55, mats["stone_light"], parent, squash=0.6)


def hex_base(mats, center=(0.0, 0.0), seed=1, top="grass_top", decor=True):
    """Cimli hex zemin blogu. Ust yuz z=0, kalinlik SLAB_T. Kenar tam hex -> komsularla dikissiz.
    Dekor (leke, ot, cicek, tas) kenarlardan uzak tutulur; silueti bozmaz."""
    T = S.SLAB_T
    cap = 0.12
    # toprak katmanlari (yan yuzde seritli goruntu)
    bands = [(-T, -T + 0.05, "dirt_dark"), (-T + 0.05, -T + 0.13, "dirt_side"),
             (-T + 0.13, -T + 0.17, "dirt_dark"), (-T + 0.17, -cap, "dirt_side")]
    for i, (a, b, m) in enumerate(bands):
        prism("hex_dirt%d" % i, S.R, a, b, mats[m], mats[m], center)
    prism("hex_cap", S.R, -cap, 0.0, mats[top], mats["grass_mid"], center)
    if not decor:
        return
    rng = random.Random(seed)
    tones = ["grass_light", "grass_mid", "grass_dark", "grass_light"]
    for i in range(4):          # buyuk renk lekeleri, kademeli yukseklik
        a, d = rng.uniform(0, 6.283), rng.uniform(0.0, 0.42)
        r = rng.uniform(0.15, 0.25)
        prism("pad%d" % i, r, 0.0, 0.005 + 0.004 * (i + 1), mats[tones[i]], mats[tones[i]],
              (center[0] + d * math.cos(a), center[1] + d * math.sin(a)), start_deg=rng.uniform(0, 60))
    for i in range(5):
        a, d = rng.uniform(0, 6.283), rng.uniform(0.12, 0.58)
        grass_tuft((center[0] + d * math.cos(a), center[1] + d * math.sin(a)), mats, rng)
    for i in range(4):
        a, d = rng.uniform(0, 6.283), rng.uniform(0.15, 0.58)
        flower((center[0] + d * math.cos(a), center[1] + d * math.sin(a)), mats,
               color=("flower_white", "flower_red", "hay", "flower_white")[i])
    if seed % 2 == 0:
        a, d = rng.uniform(0, 6.283), rng.uniform(0.25, 0.5)
        rock((center[0] + d * math.cos(a), center[1] + d * math.sin(a)), mats)


# ---------------------------------------------------------------- bina parcalari
def wall(name, w, d, h, mat, parent, loc=(0, 0, 0)):
    return box(name, (w, d, h), (loc[0], loc[1], loc[2] + h / 2.0), mat, parent)


def foundation(length, depth, mats, parent, h=0.13):
    """Tas temel: koyu taban + sira sira tas bloklar (on ve sol uc)."""
    box("foundation", (length + 0.05, depth + 0.05, h), (0, 0, h / 2.0), mats["stone_dark"], parent)
    n = 8
    bw = (length + 0.05) / n
    for i in range(n):
        m = mats["stone"] if i % 2 == 0 else mats["stone_light"]
        box("fb", (bw - 0.012, 0.03, h - 0.02), (-length / 2 - 0.025 + bw * (i + 0.5), -depth / 2 - 0.03, h / 2), m, parent)
    m_n = 5
    bd = (depth + 0.05) / m_n
    for i in range(m_n):
        m = mats["stone_light"] if i % 2 == 0 else mats["stone"]
        box("fb", (0.03, bd - 0.012, h - 0.02), (-length / 2 - 0.03, -depth / 2 - 0.025 + bd * (i + 0.5), h / 2), m, parent)


def corner_posts(length, depth, h, mats, parent, t=0.075):
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("post", (t, t, h), (sx * length / 2.0, sy * depth / 2.0, h / 2.0), mats["wood_dark"], parent)


def beam(name, length, y, z, mats, parent, t=(0.04, 0.07)):
    """Yatay kiris, x boyunca."""
    return box(name, (length + 0.02, t[0], t[1]), (0, y, z), mats["wood_dark"], parent)


def beam_end(name, depth, x, z, mats, parent, t=(0.04, 0.07)):
    """Yatay kiris, y boyunca (sol uc duvari)."""
    return box(name, (t[0], depth + 0.02, t[1]), (x, 0, z), mats["wood_dark"], parent)


def planks_front(length, y, z0, z1, mats, parent, step=0.11):
    z = z0
    while z < z1:
        box("plank", (length - 0.08, 0.012, 0.012), (0, y, z), mats["wood_dark"], parent, bevel=False)
        z += step


def planks_end(depth, x, z0, z1, mats, parent, step=0.11):
    z = z0
    while z < z1:
        box("plank", (0.012, depth - 0.08, 0.012), (x, 0, z), mats["wood_dark"], parent, bevel=False)
        z += step


def brace_front(x0, x1, z0, z1, y, mats, parent, t=0.035):
    ang = -math.atan2(z1 - z0, x1 - x0)
    ln = math.hypot(x1 - x0, z1 - z0)
    box("brace", (ln, 0.03, t), ((x0 + x1) / 2, y, (z0 + z1) / 2), mats["wood_dark"], parent, rot=(0, ang, 0), bevel=False)


def brace_end(y0, y1, z0, z1, x, mats, parent, t=0.035):
    ang = math.atan2(z1 - z0, y1 - y0)
    ln = math.hypot(y1 - y0, z1 - z0)
    box("brace", (0.03, ln, t), (x, (y0 + y1) / 2, (z0 + z1) / 2), mats["wood_dark"], parent, rot=(ang, 0, 0), bevel=False)


def window(name, loc, size, mats, parent, face="front", shutters=True, flowers=True):
    """Pencere: cerceve + cam + orta kayit + pervaz; panjur ve cicek sandigi."""
    w, h = size
    sgn_dx = 1
    if face == "front":
        box(name + "_f", (w + 0.07, 0.03, h + 0.07), loc, mats["wood_dark"], parent)
        box(name + "_g", (w, 0.04, h), (loc[0], loc[1] - 0.004, loc[2]), mats["window"], parent, bevel=False)
        box(name + "_m", (0.025, 0.045, h), (loc[0], loc[1] - 0.006, loc[2]), mats["wood_dark"], parent, bevel=False)
        box(name + "_m2", (w, 0.045, 0.02), (loc[0], loc[1] - 0.006, loc[2]), mats["wood_dark"], parent, bevel=False)
        box(name + "_sill", (w + 0.12, 0.07, 0.03), (loc[0], loc[1] - 0.03, loc[2] - h / 2 - 0.05), mats["wood_light"], parent)
        if shutters:
            for sx in (-1, 1):
                box(name + "_sh", (0.07, 0.02, h + 0.03), (loc[0] + sx * (w / 2 + 0.07), loc[1] - 0.012, loc[2]), mats["leaf"], parent)
        if flowers:
            box(name + "_box", (w + 0.06, 0.07, 0.06), (loc[0], loc[1] - 0.06, loc[2] - h / 2 - 0.1), mats["wood_dark"], parent)
            for i in range(4):
                fx = loc[0] - w / 2 + 0.03 + i * (w - 0.06) / 3
                box("fl_leaf", (0.05, 0.05, 0.035), (fx, loc[1] - 0.06, loc[2] - h / 2 - 0.05), mats["leaf"], parent, bevel=False)
                box("fl", (0.035, 0.035, 0.03), (fx, loc[1] - 0.06, loc[2] - h / 2 - 0.025), mats["flower_red" if i % 2 else "flower_white"], parent, bevel=False)
    else:
        box(name + "_f", (0.03, w + 0.07, h + 0.07), loc, mats["wood_dark"], parent)
        box(name + "_g", (0.04, w, h), (loc[0] - 0.004, loc[1], loc[2]), mats["window"], parent, bevel=False)
        box(name + "_m", (0.045, 0.025, h), (loc[0] - 0.006, loc[1], loc[2]), mats["wood_dark"], parent, bevel=False)
        box(name + "_m2", (0.045, w, 0.02), (loc[0] - 0.006, loc[1], loc[2]), mats["wood_dark"], parent, bevel=False)
        box(name + "_sill", (0.07, w + 0.12, 0.03), (loc[0] - 0.03, loc[1], loc[2] - h / 2 - 0.05), mats["wood_light"], parent)
        if shutters:
            for sy in (-1, 1):
                box(name + "_sh", (0.02, 0.07, h + 0.03), (loc[0] - 0.012, loc[1] + sy * (w / 2 + 0.07), loc[2]), mats["leaf"], parent)


def door(name, x, y_front, size, mats, parent):
    """Kapi: cerceve + dikey tahtalar + mentese + esik tasi + kemer ustu."""
    w, h = size
    box(name + "_f", (w + 0.09, 0.04, h + 0.06), (x, y_front, (h + 0.06) / 2.0), mats["wood_dark"], parent)
    box(name + "_d", (w, 0.05, h), (x, y_front - 0.008, h / 2.0), mats["door"], parent, bevel=False)
    for i in (-1, 0, 1):
        box(name + "_p", (0.012, 0.056, h - 0.04), (x + i * w / 3.5, y_front - 0.012, h / 2.0), mats["wood_dark"], parent, bevel=False)
    for z in (h * 0.25, h * 0.75):
        box(name + "_h", (w * 0.7, 0.058, 0.025), (x - w * 0.12, y_front - 0.014, z), mats["stone_dark"], parent, bevel=False)
    box(name + "_k", (0.035, 0.06, 0.035), (x + w * 0.3, y_front - 0.02, h * 0.5), mats["hay"], parent)
    box(name + "_step", (w + 0.16, 0.14, 0.045), (x, y_front - 0.09, 0.022), mats["stone_light"], parent)
    box(name + "_lintel", (w + 0.16, 0.055, 0.06), (x, y_front - 0.01, h + 0.08), mats["stone"], parent)


def lantern(x, y, z, mats, parent):
    box("lan_arm", (0.03, 0.09, 0.03), (x, y - 0.045, z + 0.06), mats["wood_dark"], parent)
    box("lan_body", (0.07, 0.07, 0.09), (x, y - 0.09, z), mats["hay"], parent)
    box("lan_top", (0.09, 0.09, 0.02), (x, y - 0.09, z + 0.055), mats["wood_dark"], parent)


def gable_roof(length, depth, wall_h, rise, overhang, mats, parent, thick=0.08, shingles=True, roof_key="roof_tile"):
    """Besik cati: iki egimli plaka + alinlik ucgenleri + sirt + sira sira kiremit seritleri."""
    dh = depth / 2.0
    hyp = math.hypot(dh, rise)
    a = math.atan2(rise, dh)
    bm = bmesh.new()
    verts = {}
    for sx, key in ((-1, "L"), (1, "R")):
        x = sx * length / 2.0
        verts[key] = [bm.verts.new((x, -dh, wall_h)), bm.verts.new((x, dh, wall_h)), bm.verts.new((x, 0.0, wall_h + rise))]
    L, Rr = verts["L"], verts["R"]
    bm.faces.new((L[0], L[2], L[1]))
    bm.faces.new((Rr[0], Rr[1], Rr[2]))
    bm.faces.new((L[0], Rr[0], Rr[2], L[2]))
    bm.faces.new((L[1], L[2], Rr[2], Rr[1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    _mesh_obj("gable_fill", bm, [mats["wood_wall"]], parent)
    for sgn in (1, -1):
        u = (sgn * dh / hyp, -rise / hyp)
        n = (sgn * rise / hyp, dh / hyp)
        s0, s1 = -0.03, hyp + overhang
        sc = (s0 + s1) / 2.0
        cy = u[0] * sc + n[0] * thick / 2.0
        cz = wall_h + rise + u[1] * sc + n[1] * thick / 2.0
        box("roof_slab", (length + 2 * overhang, s1 - s0, thick), (0, cy, cz), mats[roof_key], parent, rot=(-sgn * a, 0, 0))
        if shingles:    # saçak boyunca kiremit sirasi cizgileri (koyu serit) + ust yuzde hafif kabartma
            s = 0.10
            i = 0
            while s < s1 - 0.04:
                py = u[0] * s + n[0] * (thick + 0.006)
                pz = wall_h + rise + u[1] * s + n[1] * (thick + 0.006)
                box("shingle", (length + 2 * overhang - 0.02, 0.022, 0.012), (0, py, pz), mats["roof_dark"], parent,
                    rot=(-sgn * a, 0, 0), bevel=False)
                s += 0.115
                i += 1
    box("ridge", (length + 2 * overhang + 0.02, 0.1, 0.07), (0, 0, wall_h + rise + thick * 0.9), mats["roof_dark"], parent)


def dormer(x, y_front, z_base, mats, parent, w=0.36, d=0.30, h=0.30, rise=0.14):
    """Cati penceresi: sirti ana siriti dik kesen kucuk besik. Ana cati egimine gomulur."""
    root = empty("dormer", (x, y_front + d / 2.0, z_base), (0, 0, 0), parent)
    box("dormer_body", (w, d, h), (0, 0, h / 2.0), mats["wood_wall"], root)
    box("dormer_win_f", (0.21, 0.03, 0.22), (0, -d / 2.0 - 0.012, h / 2.0), mats["wood_dark"], root)
    box("dormer_win_g", (0.17, 0.04, 0.18), (0, -d / 2.0 - 0.016, h / 2.0), mats["window"], root, bevel=False)
    box("dormer_win_m", (0.015, 0.045, 0.18), (0, -d / 2.0 - 0.018, h / 2.0), mats["wood_dark"], root, bevel=False)
    pivot = empty("dormer_roof", (0, 0, h), (0, 0, math.radians(90)), root)
    gable_roof(d, w, 0.0, rise, 0.05, mats, pivot, thick=0.05, shingles=False)


def chimney(loc, mats, parent, w=0.17, h=0.5):
    box("chimney", (w, w, h), (loc[0], loc[1], loc[2] + h / 2.0), mats["stone"], parent)
    for z in (0.12, 0.30):
        box("chimney_band", (w + 0.02, w + 0.02, 0.04), (loc[0], loc[1], loc[2] + z), mats["stone_light"], parent)
    box("chimney_cap", (w + 0.06, w + 0.06, 0.06), (loc[0], loc[1], loc[2] + h + 0.03), mats["stone_dark"], parent)
    box("chimney_hole", (w - 0.04, w - 0.04, 0.02), (loc[0], loc[1], loc[2] + h + 0.065), mats["door"], parent, bevel=False)


def smoke(loc, mats, parent, n=3):
    for i in range(n):
        r = 0.065 + 0.03 * i
        blob("smoke", (loc[0] + 0.03 * i, loc[1] + 0.02 * i, loc[2] + 0.17 * i), r, mats["smoke"], parent, subdiv=1)


def barrel(name, loc, mats, parent, r=0.115, h=0.24):
    prism(name, r, 0.0, h, mats["wood_light"], mats["wood_wall"], (loc[0], loc[1]), sides=8, parent=parent)
    for f0, f1 in ((0.18, 0.30), (0.68, 0.80)):
        prism(name + "_band", r * 1.07, h * f0, h * f1, mats["wood_dark"], mats["wood_dark"], (loc[0], loc[1]), sides=8, parent=parent)


def crate(name, loc, size, mats, parent, rot=0.0):
    s = size
    box(name, (s, s, s), (loc[0], loc[1], s / 2.0), mats["wood_light"], parent, rot=(0, 0, rot))
    for k in (-1, 1):
        box(name + "_slat", (s + 0.012, 0.02, s - 0.03), (loc[0], loc[1] + k * (s / 2 - 0.0), s / 2.0), mats["wood_dark"], parent, rot=(0, 0, rot), bevel=False)
        box(name + "_slat2", (0.02, s + 0.012, s - 0.03), (loc[0] + k * (s / 2 - 0.0), loc[1], s / 2.0), mats["wood_dark"], parent, rot=(0, 0, rot), bevel=False)


def sack(loc, mats, parent, r=0.09):
    blob("sack", (loc[0], loc[1], r * 0.8), r, mats["hay"], parent, squash=1.1)
    blob("sack_top", (loc[0], loc[1], r * 1.65), r * 0.4, mats["hay"], parent, squash=0.7)


def hanging_sign(x, y, z, mats, parent, arm=0.24):
    """Kol -y yonune (kameraya dogru); levha -x yuzu (sol uc, isik alan yuz) okunur. Kupa amblemi."""
    box("sign_arm", (0.045, arm, 0.045), (x, y - arm / 2.0, z), mats["wood_dark"], parent)
    box("sign_brace", (0.03, 0.14, 0.03), (x, y - 0.07, z - 0.07), mats["wood_dark"], parent, rot=(math.radians(-45), 0, 0), bevel=False)
    by = y - arm + 0.03
    for dy in (-0.07, 0.07):
        box("sign_chain", (0.012, 0.012, 0.07), (x, by + dy, z - 0.035), mats["stone_dark"], parent, bevel=False)
    box("sign_board", (0.035, 0.22, 0.20), (x, by, z - 0.17), mats["wood_light"], parent)
    box("sign_frame", (0.04, 0.24, 0.022), (x - 0.002, by, z - 0.075), mats["wood_dark"], parent, bevel=False)
    box("sign_mug", (0.04, 0.085, 0.10), (x - 0.02, by - 0.01, z - 0.18), mats["hay"], parent, bevel=False)
    box("sign_foam", (0.045, 0.095, 0.035), (x - 0.02, by - 0.01, z - 0.115), mats["flower_white"], parent, bevel=False)
    box("sign_handle", (0.04, 0.03, 0.07), (x - 0.02, by + 0.055, z - 0.18), mats["hay"], parent, bevel=False)


def stone_path(x, y_front, mats, parent, n=4):
    for i in range(n):
        box("path%d" % i, (0.22 - 0.015 * i, 0.15, 0.022), (x + (0.035 if i % 2 else -0.03), y_front - 0.20 - 0.165 * i, 0.011),
            mats["stone_light"] if i % 2 else mats["stone"], parent)


# ---------------------------------------------------------------- toprak zemin
def dirt_base(mats, center=(0.0, 0.0), seed=1, decor=True):
    """Toprak hex zemin: ayni blok olculeri, ust yuz toprak. Leke, catlak, cakil, kuru ot. Kenar tam hex."""
    T = S.SLAB_T
    cap = 0.10
    bands = [(-T, -T + 0.05, "dirt_dark", "dirt_dark"), (-T + 0.05, -T + 0.13, "dirt_side", "dirt_side"),
             (-T + 0.13, -T + 0.17, "dirt_dark", "dirt_dark"), (-T + 0.17, -cap, "dirt_side", "dirt_side")]
    for i, (a, b, m, _) in enumerate(bands):
        prism("hex_dirt%d" % i, S.R, a, b, mats[m], mats[m], center)
    prism("hex_cap", S.R, -cap, 0.0, mats["dirt_top"], mats["dirt_side"], center)
    if not decor:
        return
    rng = random.Random(seed)
    tones = ["dirt_light", "dirt_side", "dirt_light", "dirt_side", "dirt_light"]
    for i in range(5):          # buyuk renk lekeleri, kademeli yukseklik
        a, d = rng.uniform(0, 6.283), rng.uniform(0.15, 0.55)
        r = rng.uniform(0.16, 0.28)
        prism("dpad%d" % i, r, 0.0, 0.005 + 0.004 * (i + 1), mats[tones[i]], mats[tones[i]],
              (center[0] + d * math.cos(a), center[1] + d * math.sin(a)), start_deg=rng.uniform(0, 60))
    for i in range(5):          # catlaklar: ince, koyu, rastgele aciyla
        a, d = rng.uniform(0, 6.283), rng.uniform(0.1, 0.55)
        ln = rng.uniform(0.22, 0.38)
        box("crack", (ln, 0.018, 0.008), (center[0] + d * math.cos(a), center[1] + d * math.sin(a), 0.004),
            mats["dirt_dark"], None, rot=(0, 0, rng.uniform(0, 3.14)), bevel=False)
    for i in range(7):          # cakil/tas
        a, d = rng.uniform(0, 6.283), rng.uniform(0.1, 0.62)
        r = rng.uniform(0.035, 0.06)
        blob("pebble", (center[0] + d * math.cos(a), center[1] + d * math.sin(a), r * 0.3), r,
             mats["stone"] if i % 2 else mats["stone_light"], None, squash=0.55)
    for i in range(3):          # kuru ot demetleri (saman rengi)
        a, d = rng.uniform(0, 6.283), rng.uniform(0.25, 0.62)
        x, y = center[0] + d * math.cos(a), center[1] + d * math.sin(a)
        for dx, dy in ((0.0, 0.0), (0.04, 0.02), (-0.03, 0.035)):
            cone("dry", (x + dx, y + dy, 0.0), 0.024, rng.uniform(0.07, 0.13), mats["hay"], None, segments=3)


# ---------------------------------------------------------------- kaynak / bina rekvizitleri (Asama 2.3)
def tree(loc, mats, parent=None, seed=1, scale=1.0):
    """Yuvarlak tacli agac: gövde + 4-5 icosphere (acik/koyu yesil) + elmalar + calı."""
    rng = random.Random(seed)
    x, y = loc
    s = scale
    prism("trunk_root", 0.14 * s, 0.0, 0.07, mats["wood_dark"], mats["wood_dark"], (x, y), sides=6, parent=parent)
    prism("trunk", 0.09 * s, 0.0, 0.62 * s, mats["wood_wall"], mats["wood_dark"], (x, y), sides=6, parent=parent)
    blobs = [((0.0, 0.0, 0.85), 0.44, "leaf"), ((-0.26, 0.10, 1.00), 0.31, "grass_dark"), ((0.25, 0.02, 1.05), 0.33, "leaf"),
             ((0.02, 0.12, 1.30), 0.36, "grass_mid"), ((-0.10, -0.18, 1.12), 0.26, "grass_mid")]
    for i, (p, r, m) in enumerate(blobs):
        blob("canopy%d" % i, (x + p[0] * s, y + p[1] * s, p[2] * s), r * s, mats[m], parent, squash=0.92)
    blob("canopy_hi", (x + 0.04 * s, y - 0.02 * s, 1.52 * s), 0.17 * s, mats["grass_light"], parent, squash=0.8)
    for (dx, dy, dz) in ((0.12, -0.36, 0.88), (-0.24, -0.26, 1.02), (0.30, -0.22, 1.0)):
        blob("apple", (x + dx * s, y + dy * s, dz * s), 0.04 * s, mats["flower_red"], parent, subdiv=1)
    blob("bush", (x + 0.42, y - 0.34, 0.09), 0.14, mats["leaf"], parent, squash=0.8)
    blob("bush2", (x + 0.52, y - 0.30, 0.06), 0.09, mats["grass_mid"], parent, squash=0.8)


def crystal(loc, mats, parent=None, h=0.30, r=0.07, tilt=0.0):
    cone("crystal", (loc[0], loc[1], 0.0), r, h, mats["crystal"], parent, segments=5)
    cone("crystal_hi", (loc[0] + 0.015, loc[1] - 0.02, 0.0), r * 0.55, h * 0.8, mats["crystal_light"], parent, segments=4)


def fence(p0, p1, mats, parent=None, h=0.22, step=0.26):
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    ln = math.hypot(dx, dy)
    ang = math.atan2(dy, dx)
    n = max(2, int(ln / step) + 1)
    for i in range(n + 1):
        t = i / n
        box("fpost", (0.045, 0.045, h), (p0[0] + dx * t, p0[1] + dy * t, h / 2), mats["wood_dark"], parent)
    for z in (h * 0.45, h * 0.85):
        box("frail", (ln, 0.025, 0.03), (p0[0] + dx / 2, p0[1] + dy / 2, z), mats["wood_wall"], parent, rot=(0, 0, ang), bevel=False)


def wheat_row(x0, x1, y, mats, rng, parent=None, step=0.075):
    box("furrow", (abs(x1 - x0), 0.07, 0.008), ((x0 + x1) / 2, y, 0.004), mats["dirt_dark"], parent, bevel=False)
    x = min(x0, x1)
    while x < max(x0, x1):
        h = rng.uniform(0.15, 0.22)
        xx, yy = x + rng.uniform(-0.01, 0.01), y + rng.uniform(-0.015, 0.015)
        box("stalk", (0.014, 0.014, h), (xx, yy, h / 2), mats["leaf"], parent, bevel=False)
        cone("ear", (xx, yy, h - 0.02), 0.032, 0.13, mats["hay"], parent, segments=4)
        x += step


def hay_bale(loc, mats, parent=None, rot=0.0):
    box("bale", (0.24, 0.15, 0.15), (loc[0], loc[1], 0.075), mats["hay"], parent, rot=(0, 0, rot))
    for dx in (-0.06, 0.06):
        box("strap", (0.02, 0.16, 0.16), (loc[0] + dx * math.cos(rot), loc[1] + dx * math.sin(rot), 0.075), mats["wood_dark"], parent, rot=(0, 0, rot), bevel=False)


def scarecrow(loc, mats, parent=None):
    x, y = loc
    box("sc_pole", (0.03, 0.03, 0.45), (x, y, 0.225), mats["wood_dark"], parent, bevel=False)
    box("sc_arms", (0.34, 0.03, 0.03), (x, y, 0.34), mats["wood_dark"], parent, bevel=False)
    box("sc_shirt", (0.13, 0.07, 0.15), (x, y, 0.30), mats["flower_red"], parent)
    blob("sc_head", (x, y, 0.50), 0.06, mats["hay"], parent)
    prism("sc_hat", 0.09, 0.545, 0.57, mats["wood_wall"], mats["wood_dark"], (x, y), sides=8, parent=parent)
    prism("sc_hat_top", 0.05, 0.57, 0.62, mats["wood_wall"], mats["wood_dark"], (x, y), sides=8, parent=parent)


def anvil(loc, mats, parent=None, rot=0.0):
    x, y = loc
    prism("anvil_stump", 0.13, 0.0, 0.18, mats["wood_light"], mats["wood_wall"], (x, y), sides=8, parent=parent)
    box("anvil_base", (0.10, 0.17, 0.05), (x, y, 0.205), mats["stone_dark"], parent, rot=(0, 0, rot))
    box("anvil_top", (0.15, 0.26, 0.06), (x, y, 0.26), mats["stone"], parent, rot=(0, 0, rot))
    box("anvil_hammer", (0.03, 0.14, 0.03), (x + 0.04, y - 0.03, 0.31), mats["wood_wall"], parent, rot=(0, 0, 0.4), bevel=False)
    box("anvil_hhead", (0.07, 0.04, 0.05), (x + 0.07, y + 0.03, 0.31), mats["stone_dark"], parent, bevel=False)


def merlons(radius, z, n, mats, parent=None, size=0.11, h=0.10):
    for i in range(n):
        a = 2 * math.pi * i / n + math.pi / n
        box("merlon", (size, size * 0.8, h), (radius * math.cos(a), radius * math.sin(a), z + h / 2), mats["stone_light"], parent,
            rot=(0, 0, a + math.pi / 2))


def die(loc, size, mats, parent=None, rot=0.0):
    """Zar: beyaz kup + 3 gorunur yuzde zar noktalari (on, sag-on, ust)."""
    x, y, z = loc
    box("die", (size, size, size), (x, y, z + size / 2), mats["flower_white"], parent, rot=(0, 0, rot))
    p = size * 0.17
    c, s_ = math.cos(rot), math.sin(rot)

    def L(lx, ly):   # yerel (kup) -> dunya donusumu (rot z)
        return (x + lx * c - ly * s_, y + lx * s_ + ly * c)
    zt = z + size + 0.004
    for (lx, ly) in ((-size * 0.25, -size * 0.25), (size * 0.25, size * 0.25), (0.0, 0.0), (-size * 0.25, size * 0.25), (size * 0.25, -size * 0.25)):
        wx, wy = L(lx, ly)
        box("pip", (p, p, 0.01), (wx, wy, zt), mats["door"], parent, rot=(0, 0, rot), bevel=False)
    fx, fy = L(0.0, -size / 2 - 0.004)
    for (lx, lz) in ((-size * 0.22, size * 0.28), (size * 0.22, size * 0.72), (0.0, size * 0.5)):
        wx, wy = L(lx, -size / 2 - 0.004)
        box("pip", (p, 0.01, p), (wx, wy, z + lz), mats["door"], parent, rot=(0, 0, rot), bevel=False)

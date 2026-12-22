"""Stil kilidi: tum Blender scriptlerinin ortak sabitleri, paleti, kamerasi ve isigi.
Sabitlerin insan-okunur karsiligi: art/CONVENTIONS.md. Renkler: art/palette.json.
Kullanim (Blender icinden):  import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import stylelock as S
"""
import json
import math
import os

import bpy

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PALETTE_PATH = os.path.join(ROOT, "art", "palette.json")

# ---- Oyundaki hex (Godot TileSet: tile_size 131x110, hexagon, sivri ust) ----
TILE_W_PX = 131.0
TILE_H_PX = 110.0
ROW_STEP_PX = TILE_H_PX * 0.75          # 82.5: sivri-ust hex'te satir adimi

R = 1.0                                  # hex yaricapi (Blender birimi, merkezden koseye)
HEX_W = math.sqrt(3.0) * R               # duz-kenardan duz-kenara genislik
PPU = TILE_W_PX / HEX_W                  # piksel / birim (zemin duzleminde x)  ~75.63
TILT = math.acos(TILE_H_PX / (2.0 * R * PPU))   # kamerayi dikeyden yatma acisi ~43.35 derece
ELEVATION_DEG = 90.0 - math.degrees(TILT)       # ufuktan yukseklik ~46.65 derece
Z_PX_PER_UNIT = PPU * math.sin(TILT)     # dikey 1 birim kac piksel ~51.9

SLAB_T = 0.35                            # zemin blogu kalinligi (z=0 ust yuz, alt z=-SLAB_T)

# ---- Cikti ----
HI = int(os.environ.get("HI", "1"))                # >1: supersample (HI=2 -> 640px, ayni kadraj)
ASSET_RES = 320                          # tek asset: 320x320, pivot (160,160) = hex merkezi, z=0
SAMPLES = 64


def _srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_to_linear(h):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    return (_srgb_to_linear(r), _srgb_to_linear(g), _srgb_to_linear(b), 1.0)


def load_palette():
    with open(PALETTE_PATH, "r", encoding="utf-8") as f:
        return json.load(f)["colors"]


def make_materials():
    """Palettenin her rengi icin 'pal_<ad>' materyali. Dondurur: {ad: material}"""
    mats = {}
    for name, hexcol in load_palette().items():
        mname = "pal_" + name
        m = bpy.data.materials.get(mname) or bpy.data.materials.new(mname)
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = hex_to_linear(hexcol)
        bsdf.inputs["Roughness"].default_value = 1.0
        for key in ("Specular IOR Level", "Specular"):
            if key in bsdf.inputs:
                bsdf.inputs[key].default_value = 0.0
        m.diffuse_color = hex_to_linear(hexcol)
        mats[name] = m
    return mats


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    return bpy.context.scene


def setup_camera(scene, width_px, height_px, center=(0.0, 0.0, 0.0)):
    """Ortografik sabit izometrik kamera. 1 birim zemin x = PPU piksel. 'center' goruntu merkezine duser."""
    cam_data = bpy.data.cameras.new("GameCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = max(width_px, height_px) / (PPU * HI)
    cam_data.clip_start = 0.1
    cam_data.clip_end = 200.0
    cam = bpy.data.objects.new("GameCam", cam_data)
    scene.collection.objects.link(cam)
    cam.rotation_euler = (TILT, 0.0, 0.0)
    d = 50.0
    cam.location = (center[0], center[1] - d * math.sin(TILT), center[2] + d * math.cos(TILT))
    scene.camera = cam
    scene.render.resolution_x = width_px
    scene.render.resolution_y = height_px
    scene.render.resolution_percentage = 100
    return cam


# ---- Isik: tek yon, sabit, yumusak golge ----
SUN_ROT = (math.radians(50.0), 0.0, math.radians(-35.0))   # sol-on-ustten gelir
SUN_ANGLE = math.radians(10.0)           # yumusak golge
SUN_STRENGTH = 2.6
AMBIENT_COLOR = (1.0, 1.0, 1.0, 1.0)
AMBIENT_STRENGTH = 0.49


def setup_light(scene):
    sun_data = bpy.data.lights.new("GameSun", "SUN")
    sun_data.energy = SUN_STRENGTH
    sun_data.angle = SUN_ANGLE
    sun = bpy.data.objects.new("GameSun", sun_data)
    scene.collection.objects.link(sun)
    sun.rotation_euler = SUN_ROT
    world = bpy.data.worlds.new("GameWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = AMBIENT_COLOR
    bg.inputs["Strength"].default_value = AMBIENT_STRENGTH
    scene.world = world
    return sun


def setup_render(scene, out_path=None):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_denoising = True
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    if out_path:
        scene.render.filepath = out_path


def project(scene, cam, world_xyz):
    """Dunya noktasinin piksel koordinati (sol ust orijin)."""
    from bpy_extras.object_utils import world_to_camera_view
    from mathutils import Vector
    co = world_to_camera_view(scene, cam, Vector(world_xyz))
    return co.x * scene.render.resolution_x, (1.0 - co.y) * scene.render.resolution_y


def hex_center(col, row):
    """Godot offset layout (tek satirlar saga kayik), sivri ust. Dunya koordinati (x, y)."""
    x = HEX_W * (col + (0.5 if row % 2 else 0.0))
    y = -1.5 * R * row     # ekranda satir asagi = dunyada -y
    return x, y


def hex_slab(name, center_xy, top_mat, side_mat, thickness=SLAB_T):
    """Sivri ustlu hex prizma: ust yuz z=0, alt z=-thickness. Yan yuzler side_mat."""
    import bmesh
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    top = [bm.verts.new((R * math.cos(math.radians(90 + 60 * k)), R * math.sin(math.radians(90 + 60 * k)), 0.0)) for k in range(6)]
    bot = [bm.verts.new((v.co.x, v.co.y, -thickness)) for v in top]
    ftop = bm.faces.new(top)
    fbot = bm.faces.new(list(reversed(bot)))
    sides = [bm.faces.new((top[k], bot[k], bot[(k + 1) % 6], top[(k + 1) % 6])) for k in range(6)]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me.materials.append(top_mat)
    me.materials.append(side_mat)
    for f in bm.faces:
        f.material_index = 0 if f is ftop else 1
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    (CUR or bpy.context.scene).collection.objects.link(ob)
    ob.location = (center_xy[0], center_xy[1], 0.0)
    return ob


# ---- Sahne yasam dongusu: CLI (arka plan) ya da canli Blender ----
CUR = None   # su an uretilen sahne


def begin(live=False, name="HexTavern_Asset"):
    """live=False: bos sahne (factory reset, sadece CLI). live=True: acik Blender'i bozmadan yeni sahne."""
    global CUR
    if live:
        old = bpy.data.scenes.get(name)
        if old is not None:
            for ob in list(old.objects):
                bpy.data.objects.remove(ob, do_unlink=True)
            if len(bpy.data.scenes) > 1:
                bpy.data.scenes.remove(old)
        CUR = bpy.data.scenes.new(name)
        try:
            bpy.context.window.scene = CUR
        except Exception:
            pass
    else:
        CUR = reset_scene()
    return CUR


def link(ob, parent=None):
    CUR.collection.objects.link(ob)
    if parent is not None:
        ob.parent = parent
    return ob


def render_to(path, width=None, height=None, center=(0.0, 0.0, 0.0)):
    """Kamera+isik+render ayarini kurup PNG'ye yazar (tek asset: 256x256)."""
    w = (width or ASSET_RES) * HI
    h = (height or ASSET_RES) * HI
    for ob in [o for o in CUR.objects if o.type in ("CAMERA", "LIGHT")]:
        bpy.data.objects.remove(ob, do_unlink=True)
    cam = setup_camera(CUR, w, h, center=center)
    setup_light(CUR)
    setup_render(CUR, path)
    bpy.context.view_layer.update()
    bpy.ops.render.render(write_still=True, scene=CUR.name)
    return cam

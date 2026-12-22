"""Inceleme sahnesi: oyun kamerasi + isigiyla 3x3 hex izgarasi. Tum degerlendirmeler buradan.
Calistir:  blender -b -P art-src/review_scene.py
Cikti: art/review_scene.blend, onizleme/review_grid.png, konsolda dogrulama olcumleri.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stylelock as S  # noqa: E402
import bpy  # noqa: E402

W, H = 640, 480
scene = S.reset_scene()
mats = S.make_materials()
cam = S.setup_camera(scene, W, H, center=(0.0, 0.0, 0.0))
S.setup_light(scene)
S.setup_render(scene, os.path.join(S.ROOT, "onizleme", "review_grid.png"))

# 3x3 izgara, merkez hucre (1,1) dunya origininde olacak sekilde kaydir
c0 = S.hex_center(1, 1)
variants = [("grass_top", "dirt_side"), ("dirt_top", "dirt_side"), ("grass_top", "dirt_side")]
for row in range(3):
    for col in range(3):
        x, y = S.hex_center(col, row)
        top, side = variants[(col + row) % 3]
        S.hex_slab("hex_%d_%d" % (col, row), (x - c0[0], y - c0[1]), mats[top], mats[side])

# ---- Dogrulama: komsu merkezlerin piksel aralari oyundaki izgarayla ayni mi ----
bpy.context.view_layer.update()


def px(c, r):
    x, y = S.hex_center(c, r)
    return S.project(scene, cam, (x - c0[0], y - c0[1], 0.0))

p11, p21, p01 = px(1, 1), px(2, 1), px(0, 1)
p12, p10 = px(1, 2), px(1, 0)
print("STYLELOCK PPU=%.3f TILT=%.3f deg ELEV=%.3f deg Zpx/unit=%.3f" % (S.PPU, __import__('math').degrees(S.TILT), S.ELEVATION_DEG, S.Z_PX_PER_UNIT))
print("CHECK merkez piksel (beklenen 320,240):", p11)
print("CHECK sag komsu dx px (beklenen %.1f):" % S.TILE_W_PX, p21[0] - p11[0])
print("CHECK alt satir dy px (beklenen %.1f):" % S.ROW_STEP_PX, p12[1] - p11[1])
print("CHECK ust satir dy px (beklenen %.1f):" % -S.ROW_STEP_PX, p10[1] - p11[1])


bpy.ops.wm.save_as_mainfile(filepath=os.path.join(S.ROOT, "art", "review_scene.blend"))
bpy.ops.render.render(write_still=True)
print("RENDER OK")

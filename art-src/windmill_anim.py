"""Degirmen kanat donus kareleri. HI=2 blender -b -P art-src/windmill_anim.py -> art/out/windmill_f00..f11_hi.png
Kanat 4 parcali (90 derece simetri): 12 kare, kare basi 7.5 derece."""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kaykit as K  # noqa: E402
import stylelock as S  # noqa: E402

FRAMES = 12
AXIS = int(os.environ.get("FAN_AXIS", "1"))   # 0=x 1=y 2=z (gltf->blender sonrasi yerel eksen)

S.begin(False, "kk_windmill")
K.compose([(r, dict(k)) for r, k in K.ASSETS["windmill"]])
fan = next(o for o in bpy.data.objects if "top_fan" in o.name)
fan.rotation_mode = "XYZ"
base = list(fan.rotation_euler)
print("FAN", fan.name, base, fan.rotation_mode)
suffix = "_hi" if S.HI > 1 else ""
only = os.environ.get("ONLY")
for k in range(FRAMES):
    if only and str(k) not in only.split(","):
        continue
    e = list(base)
    e[AXIS] = base[AXIS] + math.radians(90.0 / FRAMES * k)
    fan.rotation_euler = e
    bpy.context.view_layer.update()
    out = os.path.join(S.ROOT, "art", "out", "windmill_f%02d%s.png" % (k, suffix))
    S.render_to(out)

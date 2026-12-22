"""Onaylı 6 modeli biçimini değiştirmeden Assets/Models'a taşır; yalnız ters bakan yüzeyleri düzeltir.
blender -b -P art-src/kit/fix_approved.py"""
import bpy, bmesh, os
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SRC, OUT = os.path.join(ROOT, "hextavern_test_set"), os.path.join(ROOT, "Assets", "Models")
for f in sorted(os.listdir(SRC)):
    if not f.endswith(".glb") or f in ("tile_wheat.glb", "building_tavern.glb"): continue  # bu ikisi stüdyoda yenilendi
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, f))
    for o in [o for o in bpy.data.objects if o.type == "MESH"]:
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for p in bm.faces: p.smooth = False
        bm.to_mesh(o.data); bm.free()
        if o.data.has_custom_normals:
            bpy.context.view_layer.objects.active = o; bpy.ops.mesh.customdata_custom_splitnormals_clear()
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f), export_format="GLB", export_yup=True, export_animations=False)

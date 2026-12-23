"""Reduce Poly Haven nature scans to game-sized GLB models.

Run: blender -b -P tools/models/decimate_nature.py -- <source.gltf> <out_base.glb> <total_target_triangles>
Writes <out_base>_0.glb, _1.glb ... one per variant.

The scans are 75k to 840k triangles; each file holds a few variants. A collapse decimation keeps the shape;
the scans' own normal and color maps keep the surface detail. Origin is moved
to the bottom center, so the model sits on the ground where it is placed.
"""
import bpy, sys
from mathutils import Vector

src, out, target = sys.argv[sys.argv.index("--") + 1:][:3]
target = int(target)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
total = sum(len(o.data.polygons) for o in meshes)
for o in meshes:
    tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
    ratio = min(1.0, target * (tris / max(total, 1)) / max(tris, 1))
    if ratio < 1.0:
        m = o.modifiers.new("dec", "DECIMATE")
        m.ratio = ratio
        m.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=m.name)
# Each scan file holds several variants side by side: save each as its own model,
# origin at its bottom center, so they can be scattered separately.
import mathutils
base = out[:-4]
for k, o in enumerate(meshes):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    pts = [v.co for v in o.data.vertices]
    lo = mathutils.Vector((sum(p.x for p in pts) / len(pts), sum(p.y for p in pts) / len(pts), min(p.z for p in pts)))
    o.data.transform(mathutils.Matrix.Translation(-lo))
    size = max((max(p[i] for p in pts) - min(p[i] for p in pts)) for i in range(3))
    path = f"{base}_{k}.glb"
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True,
                              use_selection=True, export_image_format="JPEG", export_jpeg_quality=85)
    print(f"variant {k}: {len(o.data.polygons)} faces, size {size:.2f} m -> {path}")
print(f"{src}: {total} faces in, {len(meshes)} variants")

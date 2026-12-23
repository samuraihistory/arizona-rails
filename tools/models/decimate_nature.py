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
import bmesh, random
random.seed(1)


def thin_leaves(o, keep):
    """Leaves are many small alpha cards: collapsing them destroys them. Instead
    delete whole cards at random, keeping `keep` of them, and enlarge the rest
    about their own centers so the plant still looks full."""
    leaf_slots = [i for i, m in enumerate(o.data.materials) if m and "leaves" in m.name.lower()]
    if not leaf_slots:
        return False
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.faces.ensure_lookup_table()
    seen, kill = set(), []
    grow = 1.0 / max(keep, 0.05) ** 0.5
    for f in bm.faces:
        if f.material_index not in leaf_slots or f.index in seen:
            continue
        island, stack = [], [f]           # one card = faces linked by edges
        while stack:
            g = stack.pop()
            if g.index in seen:
                continue
            seen.add(g.index)
            island.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen and h.material_index == g.material_index:
                        stack.append(h)
        if random.random() > keep:
            kill += island
        else:
            verts = {v for g in island for v in g.verts}
            c = sum((v.co for v in verts), __import__("mathutils").Vector()) / len(verts)
            for v in verts:
                v.co = c + (v.co - c) * grow
    bmesh.ops.delete(bm, geom=list(set(kill)), context="FACES")
    bm.to_mesh(o.data)
    bm.free()
    return True


for o in meshes:
    tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
    budget = target * (tris / max(total, 1))
    leaves_mi = [i for i, m in enumerate(o.data.materials) if m and "leaves" in m.name.lower()]
    if leaves_mi:
        leaf_tris = sum(len(p.vertices) - 2 for p in o.data.polygons if p.material_index in leaves_mi)
        thin_leaves(o, min(1.0, budget * 0.75 / max(leaf_tris, 1)))
        tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
        # Simplify only the branches (collapse would wreck the leaf cards).
        branch_tris = tris - sum(len(p.vertices) - 2 for p in o.data.polygons if p.material_index in leaves_mi)
        if branch_tris > budget * 0.25:
            bpy.ops.object.select_all(action="DESELECT")
            o.select_set(True)
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="DESELECT")
            for i, m in enumerate(o.data.materials):
                if i not in leaves_mi:
                    o.active_material_index = i
                    bpy.ops.object.material_slot_select()
            bpy.ops.mesh.decimate(ratio=max(0.02, budget * 0.25 / branch_tris))
            bpy.ops.object.mode_set(mode="OBJECT")
        continue
    ratio = min(1.0, budget / max(tris, 1))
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

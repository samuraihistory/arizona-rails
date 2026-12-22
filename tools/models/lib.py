"""Small modeling helpers for Blender (bpy), used by the locomotive scripts.

Blender axes here: +Y = front of the vehicle, +X = right side, +Z = up,
origin at mid-length on the rail tops. The glTF exporter turns +Y into -Z,
which is Godot's forward. Units are meters.
"""
import bpy, bmesh, math
from mathutils import Vector, Matrix

MATS = {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()


def mat(name):
    """Materials are placeholders named for their role; the game replaces them by name."""
    if name not in MATS:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        MATS[name] = m
    return MATS[name]


def _finish(o, m, bevel=0.0, segs=2, smooth=False):
    o.data.materials.clear()
    o.data.materials.append(mat(m))
    if bevel > 0:
        b = o.modifiers.new("bevel", "BEVEL")
        b.width = bevel
        b.segments = segs
        b.limit_method = "ANGLE"
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=b.name)
    if smooth:
        for p in o.data.polygons:
            p.use_smooth = True
    return o


def _apply_xform(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def box(c, s, m, bevel=0.0, segs=2):
    bpy.ops.mesh.primitive_cube_add(size=1, location=c)
    o = bpy.context.active_object
    o.scale = s
    _apply_xform(o)
    return _finish(o, m, bevel, segs)


def cyl(c, r, depth, m, axis="Y", verts=24, bevel=0.0, r2=None, smooth=True):
    """Cylinder (or cone when r2 is given) along an axis."""
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=c)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=c)
    o = bpy.context.active_object
    if axis == "X":
        o.rotation_euler = (0, math.pi / 2, 0)
    elif axis == "Y":
        o.rotation_euler = (math.pi / 2, 0, 0)
    _apply_xform(o)
    return _finish(o, m, bevel, 2, smooth)


def sphere(c, r, m, scale=(1, 1, 1), segs=20):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=segs // 2, radius=r, location=c)
    o = bpy.context.active_object
    o.scale = scale
    _apply_xform(o)
    return _finish(o, m, 0, 2, True)


def tube(points, r, m, res=6):
    """A bent pipe or handrail through a list of points."""
    cu = bpy.data.curves.new("tube", "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = r
    cu.bevel_resolution = 1
    cu.use_fill_caps = True
    sp = cu.splines.new("POLY")
    sp.points.add(len(points) - 1)
    for i, p in enumerate(points):
        sp.points[i].co = (p[0], p[1], p[2], 1)
    o = bpy.data.objects.new("tube", cu)
    bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.active_object
    return _finish(o, m, 0, 2, True)


def wheel(c, r, width, m_tread, m_center, spokes=0, flange=0.025):
    """One wheel facing along X: tread, flange, and either a disc or spokes with a hub."""
    parts = [cyl(c, r, width, m_tread, "X", 32)]
    fx = c[0] - math.copysign(width * 0.35, c[0]) if c[0] != 0 else c[0]
    parts.append(cyl((fx, c[1], c[2]), r + flange, width * 0.3, m_tread, "X", 32))
    face_x = c[0] + math.copysign(width * 0.52, c[0] if c[0] != 0 else 1)
    if spokes:
        bpy.ops.mesh.primitive_torus_add(major_radius=r * 0.86, minor_radius=0.03, major_segments=32,
                                          minor_segments=6, location=(face_x, c[1], c[2]))
        ring = bpy.context.active_object                                     # open rim, spokes show through
        ring.rotation_euler = (0, math.pi / 2, 0)
        _apply_xform(ring)
        parts.append(_finish(ring, m_center, 0, 2, True))
        parts.append(cyl((face_x, c[1], c[2]), r * 0.22, 0.08, m_center, "X", 16))  # hub
        for i in range(spokes):
            a = 2 * math.pi * i / spokes
            d = Vector((0, math.cos(a), math.sin(a)))
            mid = Vector(c) + d * r * 0.5
            mid.x = face_x
            s = box(tuple(mid), (0.05, r * 0.62, 0.05), m_center)
            s.rotation_euler = (a, 0, 0)
            _apply_xform(s)
            parts.append(s)
    else:
        parts.append(cyl((face_x, c[1], c[2]), r * 0.85, 0.04, m_center, "X", 32))
        parts.append(cyl((face_x, c[1], c[2]), r * 0.25, 0.1, m_center, "X", 16))
    return parts


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = name
    return o


def set_origin(o, p):
    """Move an object's origin (pivot) to point p, keeping the geometry in place."""
    off = Vector(p) - o.location
    o.data.transform(Matrix.Translation(-off))
    o.location = Vector(p)


def join_static_by_material(keep):
    """Join everything not in `keep` into one object per material, named for it."""
    groups = {}
    for o in list(bpy.context.scene.objects):
        if o in keep or o.type != "MESH":
            continue
        groups.setdefault(o.data.materials[0].name, []).append(o)
    for name, objs in groups.items():
        join(objs, "Body_" + name)


def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True,
                              export_apply=True, export_materials="EXPORT")


def wheelset(y, z_axle, r, gauge, name_id, keep, spokes=0, width=0.12):
    """Two wheels on an axle as one object, pivot on the axle, named for the game's animator."""
    parts = []
    for sx in (1, -1):
        parts += wheel((sx * gauge / 2, y, z_axle), r, width, "Steel", "Black", spokes)
    parts.append(cyl((0, y, z_axle), r * 0.18, gauge + 0.1, "Steel", "X", 12))
    o = join(parts, "Wheel_r%04d_%s" % (round(r * 1000), name_id))
    set_origin(o, (0, y, z_axle))
    keep.append(o)
    return o


def coupler(y_end, z, s):
    """Knuckle coupler at one end (s = +1 front, -1 rear)."""
    box((0, y_end - s * 0.15, z), (0.2, 0.5, 0.15), "Black", 0.02)
    box((0, y_end + s * 0.12, z), (0.3, 0.18, 0.26), "Black", 0.03)
    tube([(-0.25, y_end - s * 0.05, z - 0.1), (-0.25, y_end + s * 0.15, z - 0.35)], 0.025, "Rubber")   # air hose


def rock(c, r, m, scale=(1, 1, 1), seed=0):
    """An angular rock: a low-subdivision icosphere, squashed and turned."""
    import random as _r
    rng = _r.Random(seed)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=r, location=c)
    o = bpy.context.active_object
    for v in o.data.vertices:
        v.co *= rng.uniform(0.75, 1.2)
    o.scale = scale
    o.rotation_euler = (rng.uniform(0, 6.3), rng.uniform(0, 6.3), rng.uniform(0, 6.3))
    _apply_xform(o)
    return _finish(o, m)

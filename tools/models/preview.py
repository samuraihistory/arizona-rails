"""Render quick preview images of a GLB model with Cycles (CPU), for checking shapes.

Run: blender -b -P tools/models/preview.py -- model.glb out_prefix
Writes out_prefix_front.png, _side.png, _cab.png (if --cab x,y,z is given, Blender coordinates).
"""
import bpy, sys, math
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
path, prefix = args[0], args[1]
cab = None
if "--cab" in args:
    cab = Vector([float(v) for v in args[args.index("--cab") + 1].split(",")])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=path)
# simple colors per material role
colors = {"Paint": (0.32, 0.36, 0.34), "Accent": (0.85, 0.45, 0.15), "Black": (0.04, 0.04, 0.04), "Steel": (0.5, 0.5, 0.5),
          "Glass": (0.6, 0.75, 0.85), "Lamp": (1, 0.9, 0.6), "Interior": (0.45, 0.55, 0.45), "Seat": (0.1, 0.1, 0.12),
          "Brass": (0.7, 0.55, 0.2), "Grille": (0.08, 0.08, 0.08), "Seam": (0.15, 0.17, 0.16), "Wood": (0.4, 0.27, 0.15),
          "Coal": (0.02, 0.02, 0.02), "Rubber": (0.03, 0.03, 0.03), "Soot": (0.02, 0.02, 0.02), "Floor": (0.2, 0.2, 0.2),
          "NumberBoard": (0.9, 0.9, 0.85), "Gauge": (0.95, 0.95, 0.9), "Smokebox": (0.12, 0.12, 0.12), "Red": (0.5, 0.1, 0.06)}
for m in bpy.data.materials:
    if m.use_nodes and "Principled BSDF" in m.node_tree.nodes:
        b = m.node_tree.nodes["Principled BSDF"]
        c = colors.get(m.name.split(".")[0], (0.6, 0.2, 0.6))
        b.inputs["Base Color"].default_value = (*c, 1)
        b.inputs["Roughness"].default_value = 0.5
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 24
sc.cycles.device = "CPU"
sc.cycles.use_denoising = False
sc.render.resolution_x, sc.render.resolution_y = 960, 540
world = bpy.data.worlds.new("w"); sc.world = world; world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.8, 0.75, 0.68, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); sc.collection.objects.link(sun)
sun.rotation_euler = (math.radians(50), 0, math.radians(35)); sun.data.energy = 3
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
# objects come in glTF orientation converted back to Blender (+Y forward)
mins = Vector((1e9,) * 3); maxs = Vector((-1e9,) * 3)
for o in sc.objects:
    if o.type == "MESH":
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            mins = Vector(map(min, mins, w)); maxs = Vector(map(max, maxs, w))
ctr = (mins + maxs) / 2
size = (maxs - mins).length

def shot(loc, target, name, lens=35):
    cam.location = loc
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    sc.render.filepath = f"{prefix}_{name}.png"
    bpy.ops.render.render(write_still=True)

shot(ctr + Vector((size * 0.45, size * 0.55, size * 0.18)), ctr, "front")
shot(ctr + Vector((size * 0.7, -size * 0.1, size * 0.05)), ctr, "side")
if cab:
    shot(cab, cab + Vector((0, 10, -0.6)), "cab", 20)
print("previews done")

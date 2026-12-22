"""Wooden narrow-gauge (3 ft) ore car, loaded, for The Loops era (8 m).

Run: blender -b -P tools/models/ore_car.py -- assets/models/ore_car.glb

Generic placeholder in the style of early-1900s wooden narrow-gauge
gondolas; the Morenci Southern's real cars are not researched yet.
Arch-bar trucks, plank sides held by iron-strapped stakes, heaped ore.
Truck centers match the game's placement (1.44 m in from each end).
"""
import sys, os, math, random
sys.path.append(os.path.dirname(__file__))
from lib import *
from lib import _apply_xform

out = sys.argv[sys.argv.index("--") + 1]
reset()
random.seed(11)
L = 8.0
H = L / 2
GAUGE = 0.914
WR = 0.3
TC = H - 1.44
WB = 0.5
keep = []
# arch-bar trucks
for k, s in enumerate((1, -1)):
    yc = s * TC
    box((0, yc, 0.68), (GAUGE + 0.55, 0.28, 0.16), "Black", 0.02)              # bolster
    for sx in (1, -1):
        x = sx * (GAUGE / 2 + 0.2)
        top = tube([(x, yc - WB - 0.25, 0.42), (x, yc - 0.3, 0.62), (x, yc + 0.3, 0.62), (x, yc + WB + 0.25, 0.42)], 0.035, "Black")
        box((x, yc, 0.27), (0.07, 2 * WB + 0.5, 0.05), "Black")               # bottom bar
        for a in (-1, 1):
            box((x, yc + a * WB, WR), (0.13, 0.18, 0.2), "Black", 0.02)       # journal boxes
            tube([(x, yc + a * 0.2, 0.27), (x, yc + a * 0.2, 0.6)], 0.02, "Steel")  # column bolts
        cyl((x, yc, 0.47), 0.05, 0.25, "Steel", "Z", 10)                       # spring
    for a in (-1, 1):
        wheelset(yc + a * WB, WR, WR, GAUGE, "%d%d" % (k, a + 1), keep, spokes=0, width=0.1)
# underframe and floor
for x in (-0.55, 0.0, 0.55):
    box((x, 0, 0.88), (0.14, L - 0.2, 0.24), "Wood")                           # sills
for s in (1, -1):
    box((0, s * (H - 0.08), 0.88), (1.95, 0.16, 0.3), "Wood", 0.01)            # end sills
    coupler(s * H, 0.75, s)
    cyl((0.65, s * (H - 0.05), 1.55), 0.22, 0.03, "Black", "Y", 20)            # brake wheel
    tube([(0.65, s * (H - 0.05), 1.55), (0.65, s * (H - 0.05), 0.95)], 0.018, "Black")
tube([(-0.6, 0, 0.7), (0.6, 0, 0.7)], 0.03, "Black")                           # truss rod crossing
for x in (-0.6, 0.6):
    tube([(x, H - 0.3, 0.95), (x, 1.2, 0.6), (x, -1.2, 0.6), (x, -H + 0.3, 0.95)], 0.02, "Black")  # truss rods
box((0, 0, 1.03), (2.0, L - 0.1, 0.06), "Wood")                                # floor
# sides and ends: planks with gaps, stakes with iron straps
SH = 0.75
for sx in (1, -1):
    for i in range(4):
        box((sx * 0.98, 0, 1.12 + i * 0.19), (0.06, L - 0.1, 0.17), "Wood", 0.005)
    for i in range(7):
        y = -H + 0.45 + i * (L - 0.9) / 6
        box((sx * 1.04, y, 1.1 + SH / 2 - 0.05), (0.08, 0.12, SH + 0.15), "Wood", 0.01)
        box((sx * 1.085, y, 1.1 + SH / 2 - 0.05), (0.012, 0.08, SH + 0.1), "Black")
for s in (1, -1):
    for i in range(4):
        box((0, s * (H - 0.05), 1.12 + i * 0.19), (2.0, 0.06, 0.17), "Wood", 0.005)
    for sx in (1, -1):
        box((sx * 0.98, s * (H - 0.05), 1.45), (0.1, 0.1, 0.8), "Black")       # corner irons
# heaped ore load
for i in range(160):
    x = random.uniform(-0.85, 0.85)
    y = random.uniform(-H + 0.25, H - 0.25)
    hump = (1 - (x / 0.95) ** 2) * (1 - (y / H) ** 4)
    z = 1.75 + 0.35 * hump + random.uniform(-0.05, 0.05)
    r = random.uniform(0.1, 0.2)
    o = sphere((x, y, z), r, "Ore", (random.uniform(0.8, 1.3), random.uniform(0.8, 1.3), random.uniform(0.6, 0.9)), 8)
box((0, 0, 1.55), (1.9, L - 0.25, 0.5), "Ore")                                 # load below the heap

join_static_by_material(keep)
export(out)
print("exported", out)

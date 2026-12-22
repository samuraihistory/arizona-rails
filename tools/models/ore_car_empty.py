"""Small four-wheel wooden mine car on 20 in gauge, empty, for the Baby Gauge era (3.5 m).

Run: blender -b -P tools/models/ore_car_empty.py -- assets/models/ore_car_empty.glb

Generic placeholder: the Coronado line's real cars are not researched yet.
Two axles in pedestals (no trucks), a tapered wooden box with iron corner
straps, empty with a little ore dust on the floor. Axles match the game's
placement (0.63 m in from each end).
"""
import sys, os, math, random
sys.path.append(os.path.dirname(__file__))
from lib import *
from lib import _apply_xform

out = sys.argv[sys.argv.index("--") + 1]
reset()
random.seed(7)
L = 3.5
H = L / 2
GAUGE = 0.508
WR = 0.2
AX = H - 0.63
keep = []
for k, s in enumerate((1, -1)):
    wheelset(s * AX, WR, WR, GAUGE, "%d" % k, keep, spokes=0, width=0.07)
    for sx in (1, -1):
        box((sx * (GAUGE / 2 + 0.12), s * AX, WR + 0.05), (0.08, 0.3, 0.3), "Black", 0.02)   # pedestals
# frame
for sx in (1, -1):
    box((sx * (GAUGE / 2 + 0.12), 0, 0.42), (0.1, L - 0.1, 0.16), "Wood")
for s in (1, -1):
    box((0, s * (H - 0.06), 0.42), (1.1, 0.12, 0.2), "Wood", 0.01)
    box((0, s * (H + 0.05), 0.42), (0.12, 0.15, 0.1), "Black", 0.01)           # drawbar / link socket
    tube([(0, s * (H + 0.12), 0.42), (0, s * (H + 0.28), 0.42)], 0.02, "Steel")    # link
box((0, 0, 0.53), (1.0, L - 0.25, 0.05), "Wood")                               # floor
# tapered box: sides lean out
for sx in (1, -1):
    for i in range(3):
        b = box((sx * (0.5 + i * 0.03), 0, 0.64 + i * 0.16), (0.05, L - 0.3, 0.15), "Wood", 0.005)
    for y in (-H + 0.2, -0.4, 0.4, H - 0.2):
        box((sx * 0.6, y, 0.8), (0.015, 0.07, 0.5), "Black")                   # iron straps
for s in (1, -1):
    for i in range(3):
        box((0, s * (H - 0.15), 0.64 + i * 0.16), (1.0 + i * 0.06, 0.05, 0.15), "Wood", 0.005)
    for sx in (1, -1):
        box((sx * (0.5 + 0.05), s * (H - 0.15), 0.8), (0.06, 0.06, 0.5), "Black")
tube([(-0.55, H - 0.15, 1.08), (0.55, H - 0.15, 1.08)], 0.015, "Black")       # top rim irons
tube([(-0.55, -H + 0.15, 1.08), (0.55, -H + 0.15, 1.08)], 0.015, "Black")
for i in range(25):                                                            # ore dust and a few lumps
    sphere((random.uniform(-0.4, 0.4), random.uniform(-H + 0.35, H - 0.35), 0.58),
           random.uniform(0.03, 0.07), "Ore", (1, 1, 0.5), 6)

join_static_by_material(keep)
export(out)
print("exported", out)

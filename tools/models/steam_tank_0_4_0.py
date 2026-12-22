"""Small 20-inch-gauge 0-4-0 saddle-tank engine, for the Baby Gauge era.

Run: blender -b -P tools/models/steam_tank_0_4_0.py -- assets/models/steam_tank_0_4_0.glb

A generic placeholder in the style of small 19th-century industrial tank
engines, not a model of a particular engine (the Coronado line's engines are
not researched yet). Fits the game's 5 m length. Moving parts are separate
objects, named as in steam_2_8_0.py.
"""
import sys, os, math, random
sys.path.append(os.path.dirname(__file__))
from lib import *
from lib import _apply_xform

out = sys.argv[sys.argv.index("--") + 1]
reset()
random.seed(5)

L = 5.0
F = L / 2
GAUGE = 0.508
G2 = GAUGE / 2
DR = 0.3
AXLES = [1.05, -0.05]
CRANK = 0.12
MAIN_AXLE = 1
CROSSHEAD_Y = 1.42
LM = CROSSHEAD_Y - AXLES[MAIN_AXLE]
keep = []

# frame, buffer beams, couplers
box((0, 0.2, 0.42), (GAUGE + 0.05, 4.2, 0.18), "Black")
for s in (1, -1):
    box((0, s * (F - 0.12), 0.5), (1.2, 0.2, 0.32), "Red", 0.02)
    box((0, s * (F + 0.02), 0.48), (0.16, 0.3, 0.14), "Black", 0.02)
box((0, 0.6, 0.6), (1.2, 3.6, 0.04), "Black")                                # footplate
# cylinders outside the frame
for sx in (1, -1):
    x = sx * (G2 + 0.36)
    cyl((x, 1.85, 0.42), 0.16, 0.55, "Black", "Y", 20, 0.01)
    box((x, 1.85, 0.66), (0.26, 0.45, 0.18), "Black", 0.02)
    for dz in (0.06, -0.06):
        box((sx * (G2 + 0.14), 1.42, 0.3 + dz), (0.04, 0.4, 0.025), "Steel")
# wheels and rods
for i, y in enumerate(AXLES):
    parts = []
    for sx in (1, -1):
        parts += wheel((sx * G2, y, DR), DR, 0.08, "Steel", "Black", 10)
        ph = 0.0 if sx > 0 else 90.0
        a = math.radians(ph)
        parts.append(cyl((sx * (G2 + 0.08), y + CRANK * math.sin(a), DR + CRANK * math.cos(a)), 0.035, 0.08, "Steel", "X", 10))
    parts.append(cyl((0, y, DR), 0.05, GAUGE, "Steel", "X", 10))
    o = join(parts, "Wheel_r%04d_%d" % (round(DR * 1000), i))
    set_origin(o, (0, y, DR))
    keep.append(o)
for sx, side, ph in ((1, "R", 0.0), (-1, "L", 90.0)):
    a = math.radians(ph)
    pz = DR + CRANK * math.cos(a)
    pdy = CRANK * math.sin(a)
    x = sx * (G2 + 0.12)
    rod = box((x, (AXLES[0] + AXLES[1]) / 2 + pdy, pz), (0.035, AXLES[0] - AXLES[1] + 0.12, 0.06), "Steel", 0.005)
    rod.name = "SideRod_%s_c%04d_p%03d_w0" % (side, round(CRANK * 1000), round(ph))
    set_origin(rod, (x, AXLES[0] + pdy, pz))
    keep.append(rod)
    mx = sx * (G2 + 0.17)
    mr = box((mx, LM / 2, 0), (0.035, LM, 0.07), "Steel", 0.005)
    mr.name = "MainRod_%s_c%04d_p%03d_w%d_m%04d" % (side, round(CRANK * 1000), round(ph), MAIN_AXLE, round(LM * 1000))
    set_origin(mr, (mx, 0, 0))
    mr.location = (mx, AXLES[MAIN_AXLE] + pdy, pz)
    keep.append(mr)
    ch = box((sx * (G2 + 0.14), CROSSHEAD_Y, DR), (0.09, 0.16, 0.1), "Steel", 0.005)
    ch.name = "Crosshead_%s" % side
    keep.append(ch)
# boiler, smokebox, saddle tank
BZ = 1.0
cyl((0, 1.95, BZ), 0.4, 0.55, "Smokebox", "Y", 28)
cyl((0, 2.24, BZ), 0.36, 0.04, "Smokebox", "Y", 28)
cyl((0, 2.27, BZ), 0.04, 0.05, "Steel", "Y", 10)
cyl((0, 0.7, BZ), 0.36, 2.0, "Paint", "Y", 28)
box((0, 0.65, 1.18), (0.95, 2.3, 0.75), "Paint", 0.3, 5)                    # saddle tank
cyl((0, 0.65, 1.62), 0.09, 0.08, "Brass", "Z", 12)                          # filler cap
box((0, -0.25, 0.85), (0.8, 0.6, 0.6), "Paint", 0.06)                       # firebox
# stack, dome, headlight, bell, whistle
cyl((0, 2.0, 1.75), 0.09, 0.75, "Black", "Z", 16)
cyl((0, 2.0, 2.15), 0.09, 0.14, "Black", "Z", 16, r2=0.15)
cyl((0, 2.0, 2.23), 0.15, 0.03, "Black", "Z", 16)
cyl((0, 0.15, 1.65), 0.15, 0.22, "Brass", "Z", 18)
sphere((0, 0.15, 1.76), 0.15, "Brass", (1, 1, 0.5))
box((0, 2.2, 1.55), (0.28, 0.3, 0.3), "Black", 0.02)
cyl((0, 2.36, 1.55), 0.09, 0.03, "Lamp", "Y", 20)
cyl((0.0, 1.35, 1.6), 0.07, 0.12, "Brass", "Z", 12, r2=0.1)
cyl((0.08, -0.4, 1.7), 0.025, 0.18, "Brass", "Z", 10)
# cab: low sides, four posts, roof (open, as on many small mine engines)
CF = -0.65
CR = -2.3
CW = 1.3
cyc = (CF + CR) / 2
box((0, CF - 0.02, 0.95), (CW, 0.04, 0.75), "Paint")
for sx in (1, -1):
    box((sx * (CW / 2 - 0.02), cyc, 0.9), (0.04, CF - CR, 0.6), "Paint")
    for y in (CF - 0.03, CR + 0.03):
        box((sx * (CW / 2 - 0.03), y, 1.6), (0.05, 0.05, 1.5), "Black")
box((0, cyc, 2.38), (CW + 0.2, CF - CR + 0.25, 0.06), "Black", 0.03)
box((0, cyc, 0.62), (CW, CF - CR, 0.04), "Wood")
# backhead and coal box
box((0, CF - 0.07, 1.15), (0.6, 0.06, 0.65), "Black")
cyl((0, CF - 0.11, 0.95), 0.11, 0.03, "Steel", "Y", 16)
cyl((0.18, CF - 0.11, 1.32), 0.05, 0.03, "Gauge", "Y", 16)
tube([(0.05, CF - 0.12, 1.45), (0.3, CF - 0.35, 1.4)], 0.014, "Steel")
box((0, CR + 0.25, 0.85), (CW - 0.1, 0.45, 0.45), "Black", 0.02)
for i in range(30):
    sphere((random.uniform(-0.5, 0.5), CR + random.uniform(0.1, 0.4), 1.1 + random.uniform(0, 0.08)),
           random.uniform(0.05, 0.09), "Coal", (1, 1, 0.7), 8)
for sx in (1, -1):
    tube([(sx * 0.5, 1.7, 1.3), (sx * 0.5, -0.4, 1.3)], 0.012, "Brass")      # handrails on the tank sides

join_static_by_material(keep)
export(out)
print("exported", out)

"""Narrow-gauge (3 ft) 2-8-0 steam locomotive with tender, for The Loops era.

Run: blender -b -P tools/models/steam_2_8_0.py -- assets/models/steam_2_8_0.glb

A generic placeholder, not a model of a particular engine: the Morenci
Southern's real locomotives are not researched yet. Sizes are typical of
American 3 ft gauge 2-8-0s (37 in drivers) and fit the game's 17 m length
for engine and tender. Wheels, side rods, main rods and crossheads are
separate objects so the game can animate them; their names carry the
numbers it needs (see src/world/vehicle_models.gd).
"""
import sys, os, math, random
sys.path.append(os.path.dirname(__file__))
from lib import *
from lib import _apply_xform

out = sys.argv[sys.argv.index("--") + 1]
reset()
random.seed(3)

L = 17.0
F = L / 2                  # front at +Y
GAUGE = 0.914
G2 = GAUGE / 2
DR = 0.47                  # driver radius
AXLES = [5.2, 4.0, 2.8, 1.6]
CRANK = 0.18
MAIN_AXLE = 2              # main rod drives the third axle
CROSSHEAD_Y = 5.92         # crosshead center at mid-stroke
LM = CROSSHEAD_Y - AXLES[MAIN_AXLE]
ROD_X = G2 + 0.2           # rods run outside the wheels
keep = []

# ---------------------------------------------------------------- frame, pilot, couplers
box((0, 4.3, 0.78), (GAUGE - 0.16, 8.0, 0.22), "Black")                   # bar frame
box((0, F - 0.3, 0.92), (1.95, 0.25, 0.34), "Red", 0.02)                    # pilot beam
for i in range(9):                                                          # slatted pilot (cowcatcher)
    x = -0.85 + i * 0.2125
    s = box((x, F - 0.05, 0.42), (0.05, 0.75, 0.05), "Black")
    s.rotation_euler = (math.radians(38), 0, math.atan2(-x, 1.4))
    _apply_xform(s)
box((0, F + 0.05, 0.85), (0.24, 0.5, 0.2), "Black", 0.03)                   # coupler
box((0, F + 0.3, 0.85), (0.32, 0.16, 0.28), "Black", 0.04)
# running boards and their supports
for sx in (1, -1):
    box((sx * 0.85, 4.1, 1.4), (0.36, 7.6, 0.04), "Black")
    box((sx * 0.85, 4.1, 1.36), (0.38, 7.6, 0.03), "Steel")
# ---------------------------------------------------------------- cylinders, guides
CYL_Y = 6.85
for sx in (1, -1):
    x = sx * (G2 + 0.52)
    cyl((x, CYL_Y, 0.78), 0.27, 0.9, "Black", "Y", 24, 0.02)
    cyl((x, CYL_Y + 0.46, 0.78), 0.29, 0.05, "Steel", "Y", 24)
    cyl((x, CYL_Y - 0.46, 0.78), 0.29, 0.05, "Steel", "Y", 24)
    box((x, CYL_Y, 1.17), (0.42, 0.8, 0.3), "Black", 0.03)                  # steam chest
    box((sx * (G2 + 0.27), CYL_Y + 0.2, 1.05), (0.3, 0.45, 0.45), "Black")  # saddle to smokebox
    for dz in (0.1, -0.1):                                                  # crosshead guides
        box((sx * ROD_X, 5.95, 0.78 + dz), (0.06, 0.75, 0.035), "Steel")
    # piston rod (fixed part from cylinder to guides)
    cyl((sx * ROD_X, 6.25, 0.78), 0.035, 0.6, "Steel", "Y", 10)
# ---------------------------------------------------------------- wheels
def wheelset(y, r, name_i, spokes, crank_phase=None):
    parts = []
    for sx in (1, -1):
        parts += wheel((sx * G2, y, r), r, 0.11, "Steel", "Black", spokes)
        if crank_phase is not None:
            ph = crank_phase if sx > 0 else crank_phase + 90.0
            a = math.radians(ph)
            cyl((sx * (G2 + 0.12), y + CRANK * math.sin(a), r + CRANK * math.cos(a)), 0.05, 0.12, "Steel", "X", 12)
            parts.append(bpy.context.active_object)
            if spokes:   # counterweight opposite the crank pin
                cw = box((sx * (G2 + 0.06), y - r * 0.5 * math.sin(a), r - r * 0.5 * math.cos(a)), (0.05, r * 0.7, r * 0.35), "Black")
                cw.rotation_euler = (-a, 0, 0)
                _apply_xform(cw)
                parts.append(cw)
    parts.append(cyl((0, y, r), 0.07, GAUGE, "Steel", "X", 12))
    o = join(parts, "Wheel_r%04d_%s" % (round(r * 1000), name_i))
    set_origin(o, (0, y, r))
    keep.append(o)

for i, y in enumerate(AXLES):
    wheelset(y, DR, str(i), 12, 0.0)
wheelset(7.55, 0.3, "p", 0)                                                  # pony truck
box((0, 7.55, 0.42), (GAUGE + 0.3, 0.3, 0.14), "Black")
# side rods (one per side, pins at phase 0 right / 90 left) and main rods, crossheads
for sx, side, ph in ((1, "R", 0.0), (-1, "L", 90.0)):
    a = math.radians(ph)
    pz = DR + CRANK * math.cos(a)
    pdy = CRANK * math.sin(a)
    x = sx * (G2 + 0.2)
    rod = box((x, (AXLES[0] + AXLES[-1]) / 2 + pdy, pz), (0.05, AXLES[0] - AXLES[-1] + 0.2, 0.09), "Steel", 0.01)
    rod.name = "SideRod_%s_c%04d_p%03d_w0" % (side, round(CRANK * 1000), round(ph))
    set_origin(rod, (x, AXLES[0] + pdy, pz))
    keep.append(rod)
    mx = sx * (G2 + 0.27)
    mr = box((mx, LM / 2, 0), (0.05, LM, 0.1), "Steel", 0.01)              # along +Y from its origin
    mr.name = "MainRod_%s_c%04d_p%03d_w%d_m%04d" % (side, round(CRANK * 1000), round(ph), MAIN_AXLE, round(LM * 1000))
    set_origin(mr, (mx, 0, 0))
    mr.location = (mx, AXLES[MAIN_AXLE] + pdy, pz)
    keep.append(mr)
    ch = box((sx * ROD_X, CROSSHEAD_Y, DR), (0.14, 0.25, 0.16), "Steel", 0.01)
    ch.name = "Crosshead_%s" % side
    keep.append(ch)
# ---------------------------------------------------------------- boiler
BZ = 2.02
cyl((0, 7.45, BZ), 0.66, 1.3, "Smokebox", "Y", 32)                          # smokebox
cyl((0, 8.12, BZ), 0.6, 0.06, "Smokebox", "Y", 32)                          # door
for a in range(0, 360, 30):                                                 # door bolts ring
    r = math.radians(a)
    cyl((0.55 * math.cos(r), 8.15, BZ + 0.55 * math.sin(r)), 0.02, 0.03, "Steel", "Y", 6)
cyl((0, 8.18, BZ), 0.06, 0.08, "Steel", "Y", 12)                            # door dart
tube([(0.25, 8.17, BZ), (0.0, 8.17, BZ)], 0.018, "Steel")
cyl((0, 3.85, BZ), 0.6, 6.0, "Paint", "Y", 32)                              # boiler barrel
for y in (6.0, 4.6, 3.2, 1.8):                                              # boiler bands
    cyl((0, y, BZ), 0.612, 0.05, "Brass", "Y", 32)
box((0, 1.05, 1.75), (1.25, 1.5, 1.2), "Paint", 0.12, 3)                    # firebox
for sx in (1, -1):
    tube([(sx * 0.66, 7.7, BZ + 0.2), (sx * 0.66, 0.8, BZ + 0.2)], 0.015, "Brass")   # boiler handrails
# stack, headlight, domes, bell, sand pipes, whistle
cyl((0, 7.45, 2.95), 0.17, 0.75, "Black", "Z", 20)
cyl((0, 7.45, 3.42), 0.17, 0.25, "Black", "Z", 20, r2=0.27)
cyl((0, 7.45, 3.56), 0.27, 0.04, "Black", "Z", 20)
box((0, 7.95, 2.98), (0.42, 0.5, 0.48), "Black", 0.03)
cyl((0, 8.21, 2.98), 0.15, 0.04, "Lamp", "Y", 24)
for y, name in ((5.2, "Paint"), (3.5, "Paint")):
    cyl((0, y, BZ + 0.7), 0.3, 0.4, name, "Z", 24)
    sphere((0, y, BZ + 0.92), 0.3, name, (1, 1, 0.45))
    cyl((0, y, BZ + 0.6), 0.34, 0.06, "Brass", "Z", 24)
cyl((0, 6.3, BZ + 0.75), 0.13, 0.2, "Brass", "Z", 16, r2=0.18)              # bell
tube([(0, 6.3, BZ + 0.6), (0, 6.3, BZ + 0.9)], 0.02, "Black")
for sx in (1, -1):
    tube([(sx * 0.2, 5.2, BZ + 0.85), (sx * 0.55, 5.0, BZ + 0.3), (sx * 0.62, 4.6, 0.95)], 0.015, "Black")
cyl((0.12, 3.5, BZ + 1.18), 0.04, 0.25, "Brass", "Z", 12)                   # whistle
# ---------------------------------------------------------------- cab
CF = 0.3
CR = -2.0
CW = 2.2
cyc = (CF + CR) / 2
box((0, CF - 0.03, 1.85), (CW, 0.06, 1.0), "Paint")                         # front wall, low
box((0, CF - 0.03, 3.2), (CW, 0.06, 0.3), "Paint")                          # front wall, above windows
for x in (-1.08, -0.56, 0.56, 1.08):
    box((x, CF - 0.03, 2.73), (0.08 if abs(x) > 1 else 0.06, 0.06, 0.66), "Paint")
box((0, CF - 0.03, 2.73), (1.05, 0.06, 0.66), "Paint")                      # boiler sits behind this
for sx in (1, -1):                                                          # front windows beside the boiler
    box((sx * 0.83, CF - 0.035, 2.75), (0.44, 0.015, 0.6), "Glass")
    box((sx * (CW / 2 - 0.03), cyc, 1.9), (0.06, CF - CR, 1.1), "Paint")    # side wall, low
    for y in (CF - 0.05, cyc, CR + 0.05):
        box((sx * (CW / 2 - 0.03), y, 2.85), (0.06, 0.1, 0.9), "Paint")    # window posts
    box((sx * (CW / 2 - 0.03), cyc, 3.25), (0.06, CF - CR, 0.12), "Paint")
    for y in ((CF + cyc) / 2, (cyc + CR) / 2):
        box((sx * (CW / 2 - 0.035), y, 2.9), (0.012, 0.95, 0.7), "Glass")
    box((sx * (CW / 2 + 0.03), cyc, 2.0), (0.03, CF - CR - 0.2, 0.12), "Brass")   # number plate strip
roof = box((0, cyc, 3.38), (CW + 0.3, CF - CR + 0.35, 0.1), "Black", 0.05)
box((0, cyc, 3.48), (CW - 0.6, CF - CR, 0.1), "Black", 0.04)               # roof vent
box((0, cyc, 1.32), (CW, CF - CR, 0.06), "Wood")                            # floor
# backhead: firebox door, gauges, water glass, throttle, reverser, seat boxes
box((0, CF - 0.08, 1.95), (1.15, 0.1, 1.2), "Black")
cyl((0, CF - 0.14, 1.6), 0.18, 0.05, "Steel", "Y", 20)                      # firebox door
for gx in (-0.25, 0.25):
    cyl((gx, CF - 0.15, 2.45), 0.075, 0.04, "Gauge", "Y", 20)
    cyl((gx, CF - 0.12, 2.45), 0.085, 0.03, "Brass", "Y", 20)
cyl((0.42, CF - 0.15, 2.15), 0.02, 0.35, "Glass", "Z", 10)                  # water glass
tube([(0.15, CF - 0.15, 2.75), (0.5, CF - 0.5, 2.6)], 0.02, "Steel")        # throttle lever
tube([(0.7, CF - 0.6, 1.35), (0.72, CF - 0.75, 2.2)], 0.022, "Steel")       # reverser (Johnson bar)
for sx in (1, -1):
    box((sx * 0.75, cyc - 0.3, 1.6), (0.45, 0.9, 0.5), "Wood", 0.02)        # seat boxes
# ---------------------------------------------------------------- tender
TF = -2.6
TR = -F + 0.15
tc = (TF + TR) / 2
box((0, tc, 0.85), (1.9, TF - TR, 0.2), "Black")                            # frame
box((0, tc, 1.65), (2.1, TF - TR - 0.1, 1.4), "Paint", 0.05)                # tank
box((0, TF - 0.95, 2.5), (2.1, 1.9, 0.3), "Paint", 0.03)                    # coal boards
for i in range(80):                                                         # coal heap
    x = random.uniform(-0.85, 0.85)
    y = random.uniform(TF - 1.8, TF - 0.15)
    z = 2.38 + 0.25 * (1 - abs(x) / 0.9) * random.uniform(0.6, 1.0)
    sphere((x, y, z), random.uniform(0.08, 0.16), "Coal", (1, 1, 0.7), 8)
cyl((0, TR + 1.2, 2.4), 0.3, 0.12, "Black", "Z", 20)                        # water hatch
cyl((0, TR + 0.05, 2.0), 0.13, 0.05, "Lamp", "Y", 20)                       # back-up light
box((0, TR + 0.05, 2.0), (0.32, 0.12, 0.32), "Black", 0.02)
for sx in (1, -1):
    tube([(sx * 1.08, TF - 0.1, 1.2), (sx * 1.08, TF - 0.1, 2.3)], 0.016, "Steel")
    tube([(sx * 1.08, TR + 0.2, 1.2), (sx * 1.08, TR + 0.2, 2.3)], 0.016, "Steel")
box((0, TR - 0.05, 0.85), (1.6, 0.2, 0.3), "Red", 0.02)
box((0, TR - 0.3, 0.85), (0.3, 0.25, 0.26), "Black", 0.03)
for k, ty in enumerate((TF - 1.2, TR + 1.2)):                               # arch-bar trucks
    for sx in (1, -1):
        box((sx * (G2 + 0.22), ty, 0.55), (0.08, 1.7, 0.08), "Black")
        box((sx * (G2 + 0.22), ty, 0.32), (0.08, 1.3, 0.06), "Black")
        cyl((sx * (G2 + 0.22), ty, 0.45), 0.05, 0.25, "Steel", "Z", 10)
    box((0, ty, 0.65), (GAUGE + 0.4, 0.3, 0.14), "Black")
    for a, dy in enumerate((0.55, -0.55)):
        wheelset(ty + dy, 0.3, "t%d%d" % (k, a), 0)

join_static_by_material(keep)
export(out)
print("exported", out)

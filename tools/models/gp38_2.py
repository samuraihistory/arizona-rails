"""EMD GP38-2 four-axle road switcher, built in Blender and exported as GLB.

Run: blender -b -P tools/models/gp38_2.py -- assets/models/gp38_2.glb

Overall dimensions follow published specifications (Wikipedia, "EMD GP38-2";
needs checking against an EMD drawing): length over couplers 59 ft 2 in
(18.03 m), width 10 ft 3 in (3.12 m), truck centers 34 ft (10.36 m), truck
wheelbase 9 ft (2.74 m), 40 in (1.016 m) wheels. Hood, cab and detail sizes
are estimated from photos. Short hood forward (the game's cab view).
Livery is a neutral placeholder: Freeport-McMoRan's paint scheme is not checked.
"""
import sys, os, math
sys.path.append(os.path.dirname(__file__))
from lib import *
from lib import _apply_xform

out = sys.argv[sys.argv.index("--") + 1]
reset()

L = 18.03
HALF = L / 2
W = 3.12
DECK = 1.42          # top of the walkway
GAUGE = 1.435
TRUCK_C = 10.36 / 2
WB = 2.74 / 2
WR = 0.508
keep = []

# ---------------------------------------------------------------- frame and deck
box((0, 0, DECK - 0.17), (W, L - 1.0, 0.34), "Paint", 0.02)                 # side sills / deck
box((0, 0, DECK - 0.45), (1.2, L - 2.0, 0.3), "Black")                       # center sill
for s in (1, -1):
    y = s * (HALF - 0.42)
    box((0, y, 0.95), (W - 0.1, 0.5, 0.9), "Accent", 0.03)                   # pilot / end plate
    plow = box((0, s * (HALF - 0.15), 0.35), (2.6, 0.12, 0.45), "Black", 0.02)
    plow.rotation_euler = (s * math.radians(25), 0, 0)
    # coupler: shank, knuckle head, uncoupling lever
    box((0, s * (HALF - 0.05), 0.88), (0.22, 0.6, 0.16), "Black", 0.02)
    box((0, s * (HALF + 0.22), 0.88), (0.34, 0.2, 0.28), "Black", 0.04)
    tube([(-1.0, s * (HALF - 0.12), 1.2), (0.0, s * (HALF - 0.12), 1.2)], 0.015, "Steel")
    # air and MU hoses
    for x in (-0.55, 0.45):
        tube([(x, s * (HALF - 0.12), 1.05), (x, s * (HALF + 0.05), 0.8), (x, s * (HALF + 0.05), 0.55)], 0.03, "Rubber")
    # end steps (three treads) at each corner
    for sx in (1, -1):
        x = sx * (W / 2 - 0.25)
        box((x, s * (HALF - 0.75), 0.75), (0.5, 0.04, 1.3), "Accent")
        for z in (0.42, 0.8, 1.12):
            box((x, s * (HALF - 0.55), z), (0.46, 0.35, 0.04), "Steel")
# fuel tank with rounded ends, air reservoirs
box((0, -0.8, 0.82), (2.5, 4.8, 0.95), "Black", 0.3, 4)
for sx in (1, -1):
    cyl((sx * 1.1, 2.3, 1.05), 0.17, 2.6, "Black", "Y")
    box((sx * 1.3, -0.8, 1.15), (0.03, 4.2, 0.08), "Steel")                  # fuel gauge strap
# ---------------------------------------------------------------- trucks
for s in (1, -1):
    yc = s * TRUCK_C
    box((0, yc, 0.95), (2.0, 0.5, 0.3), "Black", 0.03)                       # bolster
    for sx in (1, -1):
        x = sx * 1.0
        box((x, yc, 0.62), (0.16, 3.6, 0.22), "Black", 0.03)                 # side frame bottom
        box((x, yc, 0.9), (0.16, 3.2, 0.16), "Black", 0.03)                  # side frame top
        for dy in (-0.25, 0.0, 0.25):
            cyl((x, yc + dy, 0.78), 0.07, 0.3, "Steel", "Z", 12)             # coil springs
        for a in (-1, 1):
            cyl((x + sx * 0.06, yc + a * WB, WR), 0.13, 0.22, "Black", "X", 16)  # journal box
            box((x, yc + a * (WB + 0.62), 0.55), (0.12, 0.25, 0.28), "Black")    # brake cylinder
# wheelsets: separate objects so the game can turn them
for i, y in enumerate([TRUCK_C + WB, TRUCK_C - WB, -TRUCK_C + WB, -TRUCK_C - WB]):
    parts = []
    for sx in (1, -1):
        parts += wheel((sx * GAUGE / 2, y, WR), WR, 0.14, "Steel", "Black")
    parts.append(cyl((0, y, WR), 0.09, GAUGE, "Steel", "X", 12))
    o = join(parts, "Wheel_r%04d_%d" % (round(WR * 1000), i))
    set_origin(o, (0, y, WR))
    keep.append(o)

# ---------------------------------------------------------------- short hood
SH_FRONT = HALF - 0.75
CAB_F = HALF - 3.15          # front face of the cab
CAB_R = CAB_F - 2.55
box((0, (SH_FRONT + CAB_F) / 2, DECK + 0.85), (1.8, SH_FRONT - CAB_F, 1.7), "Paint", 0.07, 3)
box((0, SH_FRONT - 0.1, DECK + 1.72), (1.6, 0.3, 0.08), "Paint", 0.03)       # nose cap
for sx in (1, -1):                                                           # headlights
    cyl((sx * 0.13, SH_FRONT + 0.02, DECK + 1.45), 0.1, 0.08, "Lamp", "Y", 20)
    box((sx * 0.55, SH_FRONT, DECK + 1.45), (0.4, 0.06, 0.18), "NumberBoard", 0.01)
box((0, SH_FRONT, DECK + 1.45), (0.55, 0.06, 0.28), "Black", 0.02)          # headlight housing
cyl((0.5, SH_FRONT - 0.8, DECK + 1.83), 0.11, 0.2, "Brass", "Z", 16, r2=0.16)   # bell
box((0, SH_FRONT - 1.2, DECK + 1.72), (0.6, 0.4, 0.05), "Paint", 0.02)      # sand hatch
# ---------------------------------------------------------------- cab (frame with window openings)
CW = 3.04
C_TOP = 4.25
WIN_LO = 3.25
WIN_HI = 3.98
cy = (CAB_F + CAB_R) / 2
box((0, CAB_F - 0.03, (DECK + WIN_LO) / 2), (CW, 0.06, WIN_LO - DECK), "Paint")   # front wall below windows
box((0, CAB_F - 0.03, (WIN_HI + C_TOP) / 2), (CW, 0.06, C_TOP - WIN_HI), "Paint") # header
for x in (-CW / 2 + 0.06, 0.0, CW / 2 - 0.06):
    box((x, CAB_F - 0.03, (WIN_LO + WIN_HI) / 2), (0.12 if x else 0.2, 0.06, WIN_HI - WIN_LO), "Paint")
for sx in (1, -1):
    xw = sx * (CW / 2 - 0.03)
    box((xw, cy, (DECK + WIN_LO) / 2), (0.06, CAB_F - CAB_R, WIN_LO - DECK), "Paint")
    box((xw, cy, (WIN_HI + C_TOP) / 2), (0.06, CAB_F - CAB_R, C_TOP - WIN_HI), "Paint")
    for y in (CAB_F - 0.06, cy, CAB_R + 0.06):
        box((xw, y, (WIN_LO + WIN_HI) / 2), (0.06, 0.12, WIN_HI - WIN_LO), "Paint")
    for y in ((CAB_F + cy) / 2, (cy + CAB_R) / 2):                          # side glass, sliding sash frames
        box((xw, y, (WIN_LO + WIN_HI) / 2), (0.015, 1.0, WIN_HI - WIN_LO - 0.04), "Glass")
        box((xw + sx * 0.02, y, WIN_LO + 0.03), (0.03, 1.05, 0.04), "Black")
    box((sx * 0.75, CAB_F - 0.035, (WIN_LO + WIN_HI) / 2), (1.3, 0.012, WIN_HI - WIN_LO - 0.04), "Glass")
    tube([(sx * 0.3, CAB_F + 0.01, WIN_LO + 0.05), (sx * 0.95, CAB_F + 0.01, WIN_LO + 0.07)], 0.008, "Black")  # wipers, parked
box((0, CAB_R + 0.03, (DECK + C_TOP) / 2), (CW, 0.06, C_TOP - DECK), "Paint")       # rear wall
box((0, cy, C_TOP + 0.04), (CW + 0.08, CAB_F - CAB_R + 0.12, 0.1), "Paint", 0.06, 3)  # roof
box((0, cy, C_TOP + 0.1), (CW - 0.3, CAB_F - CAB_R - 0.3, 0.04), "Paint", 0.05)
for sx in (1, -1):                                                           # sun visors, grab irons
    box((sx * 0.75, CAB_F + 0.12, WIN_HI + 0.04), (1.2, 0.25, 0.02), "Black")
    tube([(sx * (CW / 2 + 0.04), CAB_F - 0.3, DECK + 0.3), (sx * (CW / 2 + 0.04), CAB_F - 0.3, DECK + 1.6)], 0.016, "Accent")
# horn (three trumpets) and antenna on the roof
for i, (dx, l) in enumerate([(-0.15, 0.45), (0.0, 0.38), (0.15, 0.3)]):
    cyl((dx, cy - 0.3 + l / 2, C_TOP + 0.28), 0.025, l, "Steel", "Y", 10)
    cyl((dx, cy - 0.3 + l + 0.04, C_TOP + 0.28), 0.025, 0.09, "Steel", "Y", 12, r2=0.07)
cyl((0, cy - 0.3, C_TOP + 0.2), 0.05, 0.16, "Steel", "Z", 10)
tube([(-1.0, cy + 0.4, C_TOP + 0.12), (-1.0, cy + 0.4, C_TOP + 0.6)], 0.012, "Black")
# ---------------------------------------------------------------- cab interior
box((0, cy, DECK + 0.06), (CW - 0.12, CAB_F - CAB_R - 0.12, 0.04), "Floor")
# control stand on the engineer's (right) side
box((0.95, CAB_F - 0.55, DECK + 0.65), (0.55, 0.55, 1.3), "Interior", 0.03)
box((0.95, CAB_F - 0.45, DECK + 1.36), (0.6, 0.5, 0.12), "Interior", 0.03)
tube([(0.8, CAB_F - 0.55, DECK + 1.3), (0.8, CAB_F - 0.75, DECK + 1.45)], 0.018, "Black")      # throttle
tube([(1.05, CAB_F - 0.55, DECK + 1.3), (1.05, CAB_F - 0.72, DECK + 1.4)], 0.015, "Black")     # reverser
box((0.7, CAB_F - 0.75, DECK + 1.05), (0.2, 0.25, 0.3), "Black", 0.02)                         # brake valve stand
tube([(0.62, CAB_F - 0.8, DECK + 1.22), (0.5, CAB_F - 0.95, DECK + 1.25)], 0.015, "Brass")     # brake handle
for gx in (0.82, 0.98, 1.14):                                                                    # gauges, below the window line
    cyl((gx, CAB_F - 0.13, WIN_LO - 0.28), 0.045, 0.03, "Gauge", "Y", 20)
    cyl((gx, CAB_F - 0.115, WIN_LO - 0.28), 0.052, 0.02, "Black", "Y", 20)
box((0.98, CAB_F - 0.1, WIN_LO - 0.28), (0.5, 0.04, 0.16), "Interior", 0.02)                    # gauge panel
# seats
for sx, y in ((1, CAB_R + 1.0), (-1, CAB_R + 1.0)):
    cyl((sx * 0.95, y, DECK + 0.45), 0.05, 0.9, "Steel", "Z", 12)           # raised pedestal seats
    box((sx * 0.95, y, DECK + 0.95), (0.5, 0.48, 0.1), "Seat", 0.04)
    box((sx * 0.95, y - 0.26, DECK + 1.28), (0.48, 0.08, 0.55), "Seat", 0.04)
box((-0.6, CAB_R + 0.12, DECK + 0.95), (1.2, 0.18, 1.6), "Interior", 0.02)  # electrical cabinet
box((0, CAB_F - 0.3, DECK + 0.25), (0.9, 0.5, 0.4), "Interior", 0.03)       # heater / step to nose door
# ---------------------------------------------------------------- long hood
LH_F = CAB_R
LH_R = -HALF + 0.75
LH_TOP = 4.02
lh_c = (LH_F + LH_R) / 2
box((0, lh_c, (DECK + LH_TOP) / 2), (1.98, LH_F - LH_R, LH_TOP - DECK), "Paint", 0.07, 3)
# hood doors: seams and handles along both sides
y = LH_F - 0.6
n = 0
while y > LH_R + 3.4:
    for sx in (1, -1):
        box((sx * 1.0, y, (DECK + LH_TOP) / 2 - 0.1), (0.02, 0.025, LH_TOP - DECK - 0.5), "Seam")
        box((sx * 1.0, y - 0.45, DECK + 1.3), (0.03, 0.12, 0.03), "Steel")
    y -= 0.92
    n += 1
# radiator section at the rear: side grilles and two roof fans
for sx in (1, -1):
    for k in range(14):
        box((sx * 1.0, LH_R + 1.6, DECK + 0.95 + k * 0.1), (0.03, 2.6, 0.035), "Grille")
for fy in (LH_R + 2.4, LH_R + 1.0):
    cyl((0, fy, LH_TOP + 0.03), 0.66, 0.1, "Black", "Z", 32)
    cyl((0, fy, LH_TOP + 0.09), 0.62, 0.02, "Grille", "Z", 32)
    for i in range(8):
        a = i * math.pi / 8
        b = box((0, fy, LH_TOP + 0.1), (1.24, 0.03, 0.03), "Black")
        b.rotation_euler = (0, 0, a)
        _apply_xform(b)
# exhaust stack, air filter box, roof hatches
box((0, lh_c + 2.2, LH_TOP + 0.12), (0.45, 0.9, 0.24), "Black", 0.04)
box((0, lh_c + 2.2, LH_TOP + 0.25), (0.3, 0.7, 0.04), "Soot")
box((0, LH_F - 1.0, LH_TOP + 0.08), (1.6, 1.2, 0.16), "Paint", 0.04)
for hy in (lh_c - 1.0, lh_c + 0.5):
    box((0, hy, LH_TOP + 0.02), (1.5, 1.3, 0.04), "Seam")
# rear end: headlight and number boards
for sx in (1, -1):
    cyl((sx * 0.13, LH_R - 0.02, LH_TOP - 0.3), 0.1, 0.08, "Lamp", "Y", 20)
    box((sx * 0.6, LH_R, LH_TOP - 0.3), (0.4, 0.06, 0.18), "NumberBoard", 0.01)
# ---------------------------------------------------------------- handrails (safety colored)
STAN_H = 1.0
for sx in (1, -1):
    x = sx * (W / 2 - 0.05)
    ys = [HALF - 0.95 - i * 1.6 for i in range(int((L - 1.9) / 1.6) + 1)]
    for yy in ys:
        tube([(x, yy, DECK), (x, yy, DECK + STAN_H)], 0.022, "Accent")
    tube([(x, ys[0], DECK + STAN_H), (x, ys[-1], DECK + STAN_H)], 0.02, "Accent")
    tube([(x, ys[0], DECK + STAN_H * 0.5), (x, ys[-1], DECK + STAN_H * 0.5)], 0.016, "Accent")
for s in (1, -1):
    ye = s * (HALF - 0.9)
    tube([(-W / 2 + 0.05, ye, DECK + STAN_H), (-0.55, ye, DECK + STAN_H)], 0.02, "Accent")
    tube([(0.55, ye, DECK + STAN_H), (W / 2 - 0.05, ye, DECK + STAN_H)], 0.02, "Accent")
# walkway tread plate texture is done in the shader; add the deck edge stripe
for sx in (1, -1):
    box((sx * (W / 2 - 0.01), 0, DECK - 0.22), (0.02, L - 1.1, 0.12), "Accent")

join_static_by_material(keep)
export(out)
print("exported", out)

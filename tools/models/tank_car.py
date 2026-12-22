"""Modern general-service tank car for sulfuric acid, for the Today era (15 m).

Run: blender -b -P tools/models/tank_car.py -- assets/models/tank_car.glb

Generic, not a specific car: the cars used at Morenci are not checked. Acid
is dense, so acid cars carry a small-diameter heavy tank; sizes here are
estimates. Three-piece freight trucks with 36 in wheels, 5 ft 10 in wheelbase.
Truck centers match the game's placement (2.7 m in from each end).
"""
import sys, os, math
sys.path.append(os.path.dirname(__file__))
from lib import *
from lib import _apply_xform

out = sys.argv[sys.argv.index("--") + 1]
reset()
L = 15.0
H = L / 2
GAUGE = 1.435
WR = 0.457
TC = H - 2.7
WB = 1.78 / 2
keep = []

# trucks: side frames, bolster, springs, brake beams
for k, s in enumerate((1, -1)):
    yc = s * TC
    box((0, yc, 0.78), (2.3, 0.42, 0.3), "Black", 0.03)
    for sx in (1, -1):
        x = sx * 0.98
        f = box((x, yc, 0.62), (0.14, 2.5, 0.16), "Black", 0.03)
        box((x, yc, 0.82), (0.14, 1.6, 0.12), "Black", 0.03)
        for dy in (-0.16, 0.0, 0.16):
            cyl((x, yc + dy, 0.62), 0.06, 0.22, "Steel", "Z", 10)
        for a in (-1, 1):
            box((x + sx * 0.04, yc + a * WB, WR), (0.14, 0.3, 0.26), "Black", 0.03)   # bearing adapters
    for a in (-1, 1):
        box((0, yc + a * (WB - 0.55), 0.45), (1.9, 0.08, 0.1), "Black")            # brake beams
        wheelset(yc + a * WB, WR, WR, GAUGE, "%d%d" % (k, a + 1), keep)
# underframe: stub sills, end platforms, couplers
for s in (1, -1):
    y = s * (H - 1.3)
    box((0, y, 1.05), (0.6, 2.6, 0.35), "Black", 0.02)
    box((0, s * (H - 0.35), 1.12), (3.0, 0.7, 0.06), "Grille")                 # end platform grating
    box((0, s * (H - 0.05), 1.0), (3.0, 0.12, 0.3), "Black", 0.02)             # end sill
    coupler(s * H, 0.88, s)
    for sx in (1, -1):                                                         # end ladders and handrails
        x = sx * 1.3
        for z in (0.45, 0.85):
            box((x, s * (H - 0.08), z), (0.4, 0.05, 0.04), "Steel")
        tube([(x, s * (H - 0.05), 0.4), (x, s * (H - 0.05), 2.4)], 0.018, "Steel")
        tube([(sx * 0.6, s * (H - 0.05), 1.15), (sx * 0.6, s * (H - 0.05), 2.4)], 0.018, "Steel")
        tube([(x, s * (H - 0.05), 1.9), (sx * 0.6, s * (H - 0.05), 1.9)], 0.018, "Steel")
# hand brake at the B end
cyl((0.0, -(H - 0.12), 2.35), 0.3, 0.04, "Black", "Y", 24)
tube([(0, -(H - 0.12), 2.35), (0, -(H - 0.2), 1.3)], 0.025, "Black")
box((0, -(H - 0.2), 1.5), (0.35, 0.12, 0.4), "Black", 0.02)
# air brake: control valve, reservoir, cylinder
cyl((0.5, -1.2, 0.95), 0.18, 1.0, "Black", "Y")
box((-0.5, -1.5, 0.95), (0.3, 0.35, 0.3), "Black", 0.02)
cyl((-0.4, 0.6, 0.95), 0.15, 0.45, "Black", "Y")
# tank: barrel with dished heads, saddles, bands
TZ = 2.25
TR_ = 1.2
TL = L - 3.2
cyl((0, 0, TZ), TR_, TL, "Paint", "Y", 48)
for s in (1, -1):
    sphere((0, s * TL / 2, TZ), TR_, "Paint", (1, 0.35 / TR_ * 1.0, 1), 32)
    box((0, s * (TL / 2 - 0.4), TZ - TR_ + 0.1), (1.6, 0.6, 0.45), "Black", 0.04)     # saddle
for y in (-TL / 2 + 1.5, -TL / 4, TL / 4, TL / 2 - 1.5):
    cyl((0, y, TZ), TR_ + 0.012, 0.06, "Paint", "Y", 48)                        # jacket seams
cyl((0, 0, TZ), TR_ + 0.015, 0.12, "Paint", "Y", 48)
# top fittings: protective housing, platform with railings, ladders on both sides
box((0, 0, TZ + TR_ + 0.22), (0.95, 0.95, 0.45), "Paint", 0.06)
cyl((0, 0, TZ + TR_ + 0.48), 0.4, 0.08, "Paint", "Z", 24)
box((0, 0, TZ + TR_ - 0.02), (1.9, 1.6, 0.05), "Grille")
for sx in (1, -1):
    for sy in (1, -1):
        tube([(sx * 0.92, sy * 0.78, TZ + TR_), (sx * 0.92, sy * 0.78, TZ + TR_ + 0.95)], 0.02, "Steel")
    tube([(sx * 0.92, 0.78, TZ + TR_ + 0.95), (sx * 0.92, -0.78, TZ + TR_ + 0.95)], 0.02, "Steel")
    tube([(sx * 0.92, 0.78, TZ + TR_ + 0.5), (sx * 0.92, -0.78, TZ + TR_ + 0.5)], 0.016, "Steel")
    # side ladder from the walkway up to the platform
    x = sx * (TR_ + 0.12)
    tube([(x, 0.25, 1.2), (x, 0.25, TZ + TR_ - 0.05)], 0.018, "Steel")
    tube([(x, -0.25, 1.2), (x, -0.25, TZ + TR_ - 0.05)], 0.018, "Steel")
    for i in range(8):
        z = 1.35 + i * (TZ + TR_ - 1.45) / 7
        tube([(x, 0.25, z), (x, -0.25, z)], 0.014, "Steel")
    box((sx * 1.21, 4.2, TZ + 0.1), (0.02, 0.5, 0.5), "Placard")               # placard holders
    box((sx * 1.21, -4.2, TZ + 0.1), (0.02, 0.5, 0.5), "Placard")
for sx in (1, -1):                                                             # reflective stripes (FRA)
    for y in (-5.0, -2.5, 2.5, 5.0):
        box((sx * 1.205, y, TZ - 0.6), (0.01, 0.45, 0.1), "Reflector")

join_static_by_material(keep)
export(out)
print("exported", out)

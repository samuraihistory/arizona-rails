#!/usr/bin/env python3
"""Suggest curve speed limits for a route from its track geometry.

Rule (a gameplay rule, not a historical record): the speed that keeps sideways
acceleration in a curve under LATERAL m/s^2, v = sqrt(LATERAL * radius), rounded
down to 5 mph, between MIN_MPH and the default limit. Each zone starts LEAD_M
before the curve and ends a train length after it; zones closer than
MERGE_GAP_M are merged at the lower limit. Prints JSON for the
"speed_limits" list of a data/timetables/*.json file.

Usage: python3 tools/curve_speed_limits.py <route_id> [default_mph]
"""
import json, math, os, sys
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LATERAL = 0.5
MIN_MPH = 10
LEAD_M = 50.0
TRAIN_M = 60.0
MERGE_GAP_M = 150.0
MPS_PER_MPH = 0.44704


def radius(a, b, c):
    cross = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    if abs(cross) < 1e-9:
        return math.inf
    return np.linalg.norm(b - a) * np.linalg.norm(c - b) * np.linalg.norm(c - a) / (2 * abs(cross))


def main(route_id, default_mph=25):
    pts = np.array(json.load(open(os.path.join(ROOT, "data", "routes", route_id + ".json")))["points"])
    xz = pts[:, [0, 2]]
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(xz, axis=0).T))]
    n = len(xz)
    mph = np.full(n, default_mph)
    for i in range(n):
        r = radius(xz[max(i - 2, 0)], xz[i], xz[min(i + 2, n - 1)])
        v = math.sqrt(LATERAL * r) / MPS_PER_MPH if math.isfinite(r) else default_mph
        mph[i] = int(max(MIN_MPH, min(default_mph, 5 * math.floor(v / 5))))
    zones = []
    for i in range(n):
        if mph[i] < default_mph:
            zones.append([max(0.0, s[i] - LEAD_M), min(s[-1], s[i] + TRAIN_M), int(mph[i])])
    zones.sort()
    # Zones that overlap or sit within MERGE_GAP_M of each other become one zone
    # at the lower limit, so the driver is not shown a sign every few seconds.
    merged = []
    for z in zones:
        if merged and z[0] <= merged[-1][1] + MERGE_GAP_M:
            merged[-1][1] = max(merged[-1][1], z[1])
            merged[-1][2] = min(merged[-1][2], z[2])
        else:
            merged.append(z)
    out = [{"from_s": round(a, 0), "to_s": round(b, 0), "mph": m} for a, b, m in merged]
    print(json.dumps(out, indent=1))


if __name__ == "__main__":
    main(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 25)

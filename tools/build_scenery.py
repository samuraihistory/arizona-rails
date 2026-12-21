#!/usr/bin/env python3
"""Build scenery (buildings) for a route's terrain from OpenStreetMap footprints.

Output: data/scenery/<scenery_id>.json with building footprints in the route's
local frame (x east, z south, meters) and an estimated height for each.
OSM rarely records heights here, so heights are estimated from footprint area
(see estimate_height); every building is marked "height_estimated".

Usage: python3 tools/build_scenery.py <route_id> <scenery_id>
Run tools/build_route.py first (it downloads the OSM data into build/cache/).
"""
import glob, json, math, os, sys
import xml.etree.ElementTree as ET
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TRACK_CLEARANCE_M = 8.0


def estimate_height(kind, area):
    if kind == "storage_tank":
        return 10.0
    if kind in ("roof", "grandstand"):
        return 4.0
    if area < 350:
        return 4.0          # one-story house
    if area < 1500:
        return 6.0
    if area < 6000:
        return 9.0
    return 14.0             # large industrial building


def main(route_id, scenery_id):
    route = json.load(open(os.path.join(ROOT, "data", "routes", route_id + ".json")))
    terrain = json.load(open(os.path.join(ROOT, "data", "terrain", route["terrain"] + ".json")))
    lon0, lat0 = terrain["center_lonlat"]
    R = 6378137.0
    kx, ky = math.radians(1) * R * math.cos(math.radians(lat0)), math.radians(1) * R
    half = terrain["size_m"] / 2.0
    track = np.array([[p[0], p[2]] for p in route["points"]])

    nodes, ways, seen = {}, [], set()
    for f in glob.glob(os.path.join(ROOT, "build", "cache", "osm_*.osm")):
        r = ET.parse(f).getroot()
        for n in r.iter("node"):
            nodes[n.get("id")] = (float(n.get("lon")), float(n.get("lat")))
        for w in r.iter("way"):
            t = {x.get("k"): x.get("v") for x in w.findall("tag")}
            if "building" in t and w.get("id") not in seen and t["building"] != "collapsed":
                seen.add(w.get("id"))
                ways.append((w.get("id"), t, [x.get("ref") for x in w.findall("nd")]))

    out, skipped_track, skipped_bad = [], 0, 0
    for wid, t, refs in ways:
        if len(refs) < 4 or refs[0] != refs[-1] or not all(r in nodes for r in refs):
            skipped_bad += 1
            continue
        ll = np.array([nodes[r] for r in refs[:-1]])
        xz = np.c_[(ll[:, 0] - lon0) * kx, -(ll[:, 1] - lat0) * ky]
        if np.any(np.abs(xz) > half - 5):
            continue
        d = np.min(np.hypot(track[:, None, 0] - xz[None, :, 0], track[:, None, 1] - xz[None, :, 1]))
        c = xz.mean(axis=0)
        dc = np.min(np.hypot(track[:, 0] - c[0], track[:, 1] - c[1]))
        if d < TRACK_CLEARANCE_M or dc < TRACK_CLEARANCE_M:
            skipped_track += 1
            continue
        x, z = xz[:, 0], xz[:, 1]
        area = 0.5 * abs(np.dot(x, np.roll(z, 1)) - np.dot(z, np.roll(x, 1)))
        if area < 6:
            skipped_bad += 1
            continue
        h = t.get("height")
        if h and h.replace(".", "", 1).isdigit():
            height, est = float(h), False
        elif t.get("building:levels", "").isdigit():
            height, est = 3.2 * int(t["building:levels"]) + 1.0, False
        else:
            height, est = estimate_height(t["building"], area), True
        out.append({"osm_id": int(wid), "kind": t["building"], "height_m": height, "height_estimated": est,
                    "pts": [[round(float(a), 1), round(float(b), 1)] for a, b in xz]})
    scen = {
        "id": scenery_id,
        "route": route_id,
        "placeholder": False,
        "verified": False,
        "needs_check": "Footprints from OpenStreetMap as currently mapped (today's buildings). Most heights are estimated "
                       "from footprint area, not measured. Buildings within %d m of the track are left out." % TRACK_CLEARANCE_M,
        "sources": [{"what": "building footprints", "source": "OpenStreetMap contributors", "license": "ODbL 1.0",
                     "url": "https://www.openstreetmap.org/copyright"}],
        "units": "meters; pts are [x, z] in the route's local frame (x east, z south)",
        "buildings": out,
    }
    os.makedirs(os.path.join(ROOT, "data", "scenery"), exist_ok=True)
    path = os.path.join(ROOT, "data", "scenery", scenery_id + ".json")
    json.dump(scen, open(path, "w"), separators=(",", ":"))
    print(f"{len(out)} buildings written; skipped {skipped_track} near the track, {skipped_bad} unusable; "
          f"{os.path.getsize(path) // 1024} KB")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])

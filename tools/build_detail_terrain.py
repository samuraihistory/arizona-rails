#!/usr/bin/env python3
"""Rebuild a route's heightmap at about 2.5 m from USGS 3DEP (lidar where it
exists), keeping the track exactly where it is.

    python3 tools/build_detail_terrain.py <route_id> [samples]

Reads data/terrain/<route>.json (its square, datum and extent) and
data/routes/<route>.json (the track's control points and rail heights).
Fetches the same square at `samples` x `samples` (default: about 2.5 m per
sample, at most 4096), then carves a roadbed bench under the track at the
new resolution: the ground is held 0.6 m under the rail within CORE_M of
the centerline and blends back to the lidar ground by EDGE_M, except inside
tunnels tagged in OpenStreetMap, where the hill is left whole (the game
builds the tunnel lining and portals). The track
curve is sampled the way the game builds it (Catmull-Rom through the route
points, RouteBuilder.build_curve), so the bench sits under the rails.
Writes assets/terrain/<route>_height.bin and updates the terrain JSON.
"""
import json, math, os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import build_route as br

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CORE_M = 5.0
EDGE_M = 25.0
TILE_PX = 512          # small requests: the 3DEP server returns 502 for big ones


def track_samples(points, step=2.0):
    """Points along the game's curve: cubic Bezier segments with handles
    (next - prev) / 6, i.e. uniform Catmull-Rom; ends have zero handles."""
    p = np.array(points, dtype=float)
    n = len(p)
    tan = np.zeros_like(p)
    tan[1:-1] = (p[2:] - p[:-2]) / 6.0
    out = []
    for i in range(n - 1):
        a, b = p[i], p[i + 1]
        c1, c2 = a + tan[i], b - tan[i + 1]
        k = max(2, int(math.ceil(np.linalg.norm(b - a) / step)))
        t = np.linspace(0, 1, k, endpoint=False)[:, None]
        out.append((1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * c1 + 3 * (1 - t) * t ** 2 * c2 + t ** 3 * b)
    out.append(p[-1:])
    return np.vstack(out)    # columns: x, rail height above datum, z


def tunnel_mask(pts, structures, keep_portal_m=6.0):
    """True for track segments inside OpenStreetMap-tagged tunnels (less a
    short stretch at each end, so the portal approach cut is still carved)."""
    s = np.r_[0.0, np.cumsum(np.hypot(np.diff(pts[:, 0]), np.diff(pts[:, 2])))]
    mid = (s[:-1] + s[1:]) / 2
    mask = np.zeros(len(mid), bool)
    for st in structures:
        if st["type"] == "tunnel":
            mask |= (mid > st["from_s"] + keep_portal_m) & (mid < st["to_s"] - keep_portal_m)
    return mask


def carve(hm, half, cell, pts, skip=None):
    size = hm.shape[0]
    best_d = np.full(hm.shape, np.inf)
    best_h = np.zeros(hm.shape)
    for i, ((ax, ah, az), (bx, bh, bz)) in enumerate(zip(pts[:-1], pts[1:])):
        if skip is not None and skip[i]:
            continue          # inside a tunnel: leave the hill alone
        x0 = int((min(ax, bx) - EDGE_M + half) / cell - 0.5)
        x1 = int((max(ax, bx) + EDGE_M + half) / cell - 0.5) + 2
        y0 = int((min(az, bz) - EDGE_M + half) / cell - 0.5)
        y1 = int((max(az, bz) + EDGE_M + half) / cell - 0.5) + 2
        xs = np.arange(max(x0, 0), min(x1, size))
        ys = np.arange(max(y0, 0), min(y1, size))
        if len(xs) == 0 or len(ys) == 0:
            continue
        PX, PY = np.meshgrid((xs + 0.5) * cell - half, (ys + 0.5) * cell - half)
        vx, vz = bx - ax, bz - az
        t = np.clip(((PX - ax) * vx + (PY - az) * vz) / max(vx * vx + vz * vz, 1e-9), 0, 1)
        d = np.hypot(PX - (ax + t * vx), PY - (az + t * vz))
        h = ah + t * (bh - ah)
        sub_d = best_d[np.ix_(ys, xs)]
        sub_h = best_h[np.ix_(ys, xs)]
        m = d < sub_d
        sub_d[m] = d[m]
        sub_h[m] = h[m]
        best_d[np.ix_(ys, xs)] = sub_d
        best_h[np.ix_(ys, xs)] = sub_h
    w = np.clip((EDGE_M - best_d) / (EDGE_M - CORE_M), 0, 1)
    w = w * w * (3 - 2 * w)
    return hm * (1 - w) + (best_h - 0.6) * w


def main(route_id, samples=None):
    tpath = os.path.join(ROOT, "data", "terrain", route_id + ".json")
    terr = json.load(open(tpath))
    route = json.load(open(os.path.join(ROOT, "data", "routes", route_id + ".json")))
    size_m = float(terr["size_m"])
    half = size_m / 2
    if samples is None:
        samples = min(4096, int(2 ** math.ceil(math.log2(size_m / 2.5))))
    tiles = max(1, samples // TILE_PX)
    samples = tiles * TILE_PX
    cell = size_m / samples
    datum = float(terr["datum_m"])
    bbox = tuple(terr["bbox_lonlat"])
    print(f"{route_id}: {size_m / 1000:.1f} km square, {samples} samples, {cell:.2f} m per sample ({tiles}x{tiles} tiles)")
    dem = br.load_fine_dem(route_id, bbox, tiles, TILE_PX)
    if (dem < -1000).any():
        raise SystemExit("DEM has no-data holes")
    hm = dem - datum
    pts = track_samples(route["points"])
    skip = tunnel_mask(pts, route.get("structures", []))
    if skip.any():
        print(f"  tunnels (OpenStreetMap): not carving {skip.sum() * 2:.0f} m of track")
    hm = carve(hm, half, cell, pts, skip)
    # How much the new ground differs from the old 10 m heightmap (for the log).
    old = np.fromfile(os.path.join(ROOT, terr["heightmap"].replace("res://", "")), dtype=">u2").astype(float)
    on = int(round(math.sqrt(old.size)))
    old = old.reshape(on, on) / 65535 * (terr["height_max_m"] - terr["height_min_m"]) + terr["height_min_m"]
    gy, gx = np.mgrid[0:samples, 0:samples]
    olds = br.bilinear(old, (gx + 0.5) * on / samples - 0.5, (gy + 0.5) * on / samples - 0.5)
    diff = np.abs(hm - olds)
    print(f"  change from the old heightmap: median {np.median(diff):.2f} m, 99th percentile {np.percentile(diff, 99):.1f} m")
    hmin, hmax = float(hm.min()), float(hm.max())
    q = np.round((hm - hmin) / (hmax - hmin) * 65535).astype(">u2")
    q.tofile(os.path.join(ROOT, "assets", "terrain", route_id + "_height.bin"))
    terr["samples"] = samples
    terr["height_min_m"] = round(hmin, 3)
    terr["height_max_m"] = round(hmax, 3)
    terr["resolution_note"] = (f"{cell:.2f} m per sample from 3DEP (best available, lidar where it exists), "
                               f"rebuilt by tools/build_detail_terrain.py with a roadbed bench under the track "
                               f"({CORE_M:.0f} m core, {EDGE_M:.0f} m blend).")
    json.dump(terr, open(tpath, "w"), indent=1)
    print("  wrote", terr["heightmap"])


if __name__ == "__main__":
    main(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else None)

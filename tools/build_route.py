#!/usr/bin/env python3
"""Build a playable route and its terrain from real data.

Inputs:  tools/route_sources/<id>.json  (which OSM ways, bbox, sizes)
Outputs: data/routes/<id>.json          (track control points, metadata)
         data/terrain/<id>.json         (terrain extent, sources)
         assets/terrain/<id>_height.bin (uint16 big-endian heightmap)
         assets/terrain/<id>_aerial.jpg (USGS NAIP aerial imagery)

Data sources (downloaded into build/cache/, not committed):
  - Track alignment: OpenStreetMap API (ODbL, (c) OpenStreetMap contributors)
  - Elevation: USGS 3DEP ImageServer (public domain)
  - Imagery: USGS NAIP ImageServer (public domain)

Usage: python3 tools/build_route.py morenci_mine_railroad
Needs: numpy, pillow, tifffile
"""
import io, json, math, os, sys, time, urllib.parse, urllib.request
import xml.etree.ElementTree as ET
import numpy as np
import tifffile
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.path.join(ROOT, "build", "cache")
UA = {"User-Agent": "arizona-rails-route-builder/0.1"}
DEM_URL = "https://elevation.nationalmap.gov/arcgis/rest/services/3DEPElevation/ImageServer/exportImage"
NAIP_URL = "https://imagery.nationalmap.gov/arcgis/rest/services/USGSNAIPImagery/ImageServer/exportImage"
OSM_URL = "https://api.openstreetmap.org/api/0.6/map"


def fetch(url, params, cache_name):
    path = os.path.join(CACHE, cache_name)
    if os.path.exists(path):
        return open(path, "rb").read()
    os.makedirs(CACHE, exist_ok=True)
    full = url + "?" + urllib.parse.urlencode(params)
    for attempt in range(4):
        try:
            with urllib.request.urlopen(urllib.request.Request(full, headers=UA), timeout=300) as r:
                data = r.read()
            open(path, "wb").write(data)
            return data
        except Exception as e:
            print(f"  retry {attempt + 1}: {e}")
            time.sleep(2 ** attempt)
    raise RuntimeError("download failed: " + url)


class LocalFrame:
    """Lon/lat <-> local meters. x east, z south (Godot), origin at a center point."""
    R = 6378137.0

    def __init__(self, lon0, lat0):
        self.lon0, self.lat0 = lon0, lat0
        self.kx = math.radians(1) * self.R * math.cos(math.radians(lat0))
        self.ky = math.radians(1) * self.R

    def to_xz(self, lon, lat):
        return (np.asarray(lon) - self.lon0) * self.kx, -(np.asarray(lat) - self.lat0) * self.ky

    def to_lonlat(self, x, z):
        return self.lon0 + np.asarray(x) / self.kx, self.lat0 - np.asarray(z) / self.ky


# ---------- track alignment from OSM ----------

def load_osm_ways(cfg):
    w, s, e, n = cfg["osm_bbox"]
    nodes, ways = {}, {}
    step = 0.05
    lon = w
    while lon < e:
        lat = s
        while lat < n:
            bb = (lon, lat, min(lon + step, e), min(lat + step, n))
            data = fetch(OSM_URL, {"bbox": ",".join(f"{v:.4f}" for v in bb)}, "osm_%.4f_%.4f.osm" % bb[:2])
            root = ET.fromstring(data)
            for nd in root.iter("node"):
                nodes[nd.get("id")] = (float(nd.get("lon")), float(nd.get("lat")))
            for wy in root.iter("way"):
                tags = {t.get("k"): t.get("v") for t in wy.findall("tag")}
                excluded = any(tags.get(k) in vals for k, vals in cfg.get("osm_way_exclude", {}).items())
                if all(tags.get(k) == v for k, v in cfg["osm_way_filter"].items()) and not excluded:
                    ways[wy.get("id")] = [x.get("ref") for x in wy.findall("nd")]
            lat += step
        lon += step
    return nodes, ways


def chain_ways(nodes, ways, start_lonlat):
    """Join ways end to end into the longest path, starting near start_lonlat."""
    segs = [refs for refs in ways.values() if len(refs) > 1]
    adj = {}
    for i, refs in enumerate(segs):
        adj.setdefault(refs[0], []).append((i, False))
        adj.setdefault(refs[-1], []).append((i, True))
    sx, sy = start_lonlat
    ends = [r for r in adj if len(adj[r]) == 1]
    start = min(ends, key=lambda r: (nodes[r][0] - sx) ** 2 + (nodes[r][1] - sy) ** 2)
    best = []

    def walk(node, used, path):
        nonlocal best
        extended = False
        for i, rev in adj.get(node, []):
            if i in used:
                continue
            refs = segs[i][::-1] if rev else segs[i]
            extended = True
            walk(refs[-1], used | {i}, path + refs[1:])
        if not extended and len(path) > len(best):
            best = path

    walk(start, frozenset(), [start])
    return [nodes[r] for r in best if r in nodes]


def resample(xz, spacing):
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(xz, axis=0).T))]
    t = np.arange(0, d[-1], spacing)
    t = np.r_[t, d[-1]]
    return np.c_[np.interp(t, d, xz[:, 0]), np.interp(t, d, xz[:, 1])], t


def fit_profile(dist, ground, seg_len, max_grade, change_weight=0.0):
    """Least-squares fit of constant-grade segments to the ground, each grade
    limited to +/- max_grade (an assumption to check against track charts).
    change_weight penalizes grade changes between segments, so the fit prefers
    long steady grades over following every bump in the sampled ground."""
    from scipy.optimize import lsq_linear
    n_seg = max(1, int(round(dist[-1] / seg_len)))
    knots = np.linspace(0, dist[-1], n_seg + 1)
    # height(d) = h0 + sum_k g_k * overlap(d, segment k)
    A = np.zeros((len(dist), n_seg + 1))
    A[:, 0] = 1.0
    for k in range(n_seg):
        A[:, k + 1] = np.clip(dist - knots[k], 0, knots[k + 1] - knots[k])
    lo = np.r_[-np.inf, np.full(n_seg, -max_grade)]
    hi = np.r_[np.inf, np.full(n_seg, max_grade)]
    rows, rhs = [A], [ground]
    if change_weight > 0 and n_seg > 1:
        D = np.zeros((n_seg - 1, n_seg + 1))
        for k in range(n_seg - 1):
            D[k, k + 1], D[k, k + 2] = -1.0, 1.0
        rows.append(D * change_weight * seg_len)
        rhs.append(np.zeros(n_seg - 1))
    sol = lsq_linear(np.vstack(rows), np.concatenate(rhs), bounds=(lo, hi))
    return A @ sol.x


def median(a, n):
    pad = np.pad(a, (n // 2, n // 2), mode="edge")
    return np.median(np.lib.stride_tricks.sliding_window_view(pad, n), axis=1)


def smooth(a, n):
    if n < 2:
        return a
    k = np.ones(n) / n
    pad = np.pad(a, (n // 2, n - 1 - n // 2), mode="edge")
    return np.convolve(pad, k, mode="valid")


# ---------- raster helpers ----------

def export_image(url, bbox, size, fmt, cache_name, extra=None):
    w, s, e, n = bbox
    params = {"bbox": f"{w},{s},{e},{n}", "bboxSR": 4326, "imageSR": 4326,
              "size": f"{size},{size}", "format": fmt, "f": "image"}
    params.update(extra or {})
    return fetch(url, params, cache_name)


def bilinear(grid, gx, gy):
    h, w = grid.shape
    gx = np.clip(gx, 0, w - 1.001)
    gy = np.clip(gy, 0, h - 1.001)
    x0, y0 = gx.astype(int), gy.astype(int)
    fx, fy = gx - x0, gy - y0
    a = grid[y0, x0] * (1 - fx) + grid[y0, x0 + 1] * fx
    b = grid[y0 + 1, x0] * (1 - fx) + grid[y0 + 1, x0 + 1] * fx
    return a * (1 - fy) + b * fy


def load_fine_dem(route_id, bbox, tiles, tile_px):
    """Higher-resolution DEM for the tools only (snapping the line onto its roadbed)."""
    w, s, e, n = bbox
    rows = []
    for j in range(tiles):          # j = 0 is the north row
        row = []
        for i in range(tiles):
            tb = (w + (e - w) * i / tiles, n - (n - s) * (j + 1) / tiles,
                  w + (e - w) * (i + 1) / tiles, n - (n - s) * j / tiles)
            data = export_image(DEM_URL, tb, tile_px, "tiff", f"{route_id}_fine_{tiles}_{tile_px}_{j}_{i}.tif",
                                {"pixelType": "F32", "interpolation": "RSP_BilinearInterpolation", "noData": "-9999"})
            a = tifffile.imread(io.BytesIO(data)).astype(np.float64)
            row.append(a[..., 0] if a.ndim == 3 else a)
        rows.append(np.hstack(row))
    return np.vstack(rows)


def normals(xz):
    t = np.gradient(xz, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    return np.c_[-t[:, 1], t[:, 0]]


def snap_to_bench(xz, rail, sample, search_m, weight_slope, weight_offset, smooth_m):
    """Sideways offset (m) for each station of xz that puts it on the flattest
    ground near the fitted rail height. Offsets are measured from xz itself."""
    nrm = normals(xz)
    offs = np.arange(-search_m, search_m + 0.1, 1.0)
    P = xz[:, None, :] + offs[None, :, None] * nrm[:, None, :]
    h = sample(P[..., 0], P[..., 1])
    hl = sample(P[..., 0] - 2 * nrm[:, None, 0], P[..., 1] - 2 * nrm[:, None, 1])
    hr = sample(P[..., 0] + 2 * nrm[:, None, 0], P[..., 1] + 2 * nrm[:, None, 1])
    cross = np.abs(hr - hl) / 4.0
    cost = np.abs(h - rail[:, None]) + weight_slope * cross * 10 + weight_offset * np.abs(offs)[None, :]
    o = offs[np.argmin(cost, axis=1)]
    win = max(1, int(smooth_m / 5))
    return smooth(smooth(median(o, 2 * win + 1), win), win)


def main(route_id):
    cfg = json.load(open(os.path.join(ROOT, "tools", "route_sources", route_id + ".json")))
    print("OSM ways ...")
    nodes, ways = load_osm_ways(cfg)
    lonlat = np.array(chain_ways(nodes, ways, cfg["start_near_lonlat"]))
    print(f"  {len(ways)} ways, chained {len(lonlat)} nodes")

    # Terrain extent: track bounds plus margin, square, centered.
    lon0, lat0 = lonlat[:, 0].mean(), lonlat[:, 1].mean()
    frame = LocalFrame(lon0, lat0)
    x, z = frame.to_xz(lonlat[:, 0], lonlat[:, 1])
    cx, cz = (x.min() + x.max()) / 2, (z.min() + z.max()) / 2
    half = max(x.max() - x.min(), z.max() - z.min()) / 2 + cfg["terrain_margin_m"]
    frame = LocalFrame(*frame.to_lonlat(cx, cz))   # recenter origin on the terrain center
    x, z = frame.to_xz(lonlat[:, 0], lonlat[:, 1])
    (lw, le), (ln_, ls) = frame.to_lonlat(np.array([-half, half]), np.array([-half, half]))
    bbox = (float(lw), float(ls), float(le), float(ln_))   # w, s, e, n
    size = cfg["heightmap_size"]
    print(f"  terrain {2 * half / 1000:.1f} km square, {2 * half / size:.1f} m per height sample")

    print("3DEP elevation ...")
    tif = export_image(DEM_URL, bbox, size, "tiff", f"{route_id}_dem_{size}.tif",
                       {"pixelType": "F32", "interpolation": "RSP_BilinearInterpolation", "noData": "-9999"})
    dem = tifffile.imread(io.BytesIO(tif)).astype(np.float64)
    if dem.ndim == 3:
        dem = dem[..., 0]
    if (dem < -1000).any():
        raise SystemExit("DEM has no-data holes; widen or move the bbox")

    # Pixel i covers [-half + i*cell, -half + (i+1)*cell]; its center is at +0.5 cell.
    # The game's terrain shader uses the same convention.
    cell = 2 * half / size

    def grid_coords(px, pz):
        return (px + half) / cell - 0.5, (pz + half) / cell - 0.5

    # Track: resample, smooth plan and profile, sample DEM.
    xz, _ = resample(np.c_[x, z], 5.0)
    xz = np.c_[smooth(xz[:, 0], 5), smooth(xz[:, 1], 5)]
    xz, dist = resample(xz, 5.0)
    if cfg.get("skip_start_m"):
        k = int(np.searchsorted(dist, cfg["skip_start_m"]))
        xz, dist = xz[k:], dist[k:] - dist[k]
    if cfg.get("max_length_m"):
        keep_n = int(np.searchsorted(dist, cfg["max_length_m"])) + 1
        xz, dist = xz[:keep_n], dist[:keep_n]
    gx, gy = grid_coords(xz[:, 0], xz[:, 1])
    ground = bilinear(dem, gx, gy)
    # The mapped line sits a few meters off the real roadbed in steep terrain, and
    # crosses gullies on fills and bridges. A median filter drops those spikes,
    # then two box passes give a railroad-like smooth profile.
    win = max(1, int(cfg["smooth_window_m"] / 5))
    rail = fit_profile(dist, median(ground, 2 * win + 1), cfg["grade_segment_m"], cfg["max_grade"],
                       cfg.get("grade_change_weight", 0.0))
    snap = cfg.get("snap")
    if snap:
        fine = load_fine_dem(route_id, bbox, snap["tiles"], snap["tile_px"])
        fsize = fine.shape[0]
        fcell = 2 * half / fsize

        def fine_sample(px, pz):
            return bilinear(fine, (px + half) / fcell - 0.5, (pz + half) / fcell - 0.5)

        print(f"  snapping to roadbed with {fcell:.1f} m elevation samples ...")
        base, base_n = xz.copy(), normals(xz)
        for it in range(snap["iterations"]):
            offs = snap_to_bench(base, rail, fine_sample, snap["search_m"], snap["slope_weight"],
                                 snap["offset_weight"], snap["smooth_m"])
            xz = base + offs[:, None] * base_n
            dist = np.r_[0, np.cumsum(np.hypot(*np.diff(xz, axis=0).T))]
            ground = fine_sample(xz[:, 0], xz[:, 1])
            rail = fit_profile(dist, median(ground, 2 * win + 1), cfg["grade_segment_m"], cfg["max_grade"],
                               cfg.get("grade_change_weight", 0.0))
            near = np.mean(np.abs(rail - ground) < 5)
            print(f"   pass {it + 1}: mean shift {np.mean(np.abs(offs)):.1f} m, max {np.max(np.abs(offs)):.1f} m, "
                  f"rail within 5 m of ground {near * 100:.0f}%")
        new_xz, new_dist = resample(xz, 5.0)
        rail = np.interp(new_dist, dist, rail)
        xz, dist = new_xz, new_dist
        gx, gy = grid_coords(xz[:, 0], xz[:, 1])
        ground = bilinear(dem, gx, gy)
    rail = smooth(rail, max(1, int(100 / 5)))   # round the grade changes (vertical curves)
    grade = np.gradient(rail, dist)
    datum = float(math.floor(dem.min() / 10) * 10)
    print(f"  track {dist[-1] / 1609.34:.2f} mi, elevation {rail.min():.0f}-{rail.max():.0f} m, "
          f"steepest grade {np.abs(grade).max() * 100:.1f}%, rail vs ground max diff {np.abs(rail - ground).max():.1f} m")

    # Carve a level bench for the track into the heightmap (cut and fill).
    hm = dem.copy()
    core, edge = 7.0, 40.0
    pts = np.c_[xz, rail]
    best_d = np.full(hm.shape, np.inf)
    best_h = np.zeros(hm.shape)
    for (ax, az, ah), (bx, bz, bh) in zip(pts[:-1], pts[1:]):
        x0, y0 = grid_coords(min(ax, bx) - edge, min(az, bz) - edge)
        x1, y1 = grid_coords(max(ax, bx) + edge, max(az, bz) + edge)
        xs = np.arange(max(int(x0), 0), min(int(x1) + 2, size))
        ys = np.arange(max(int(y0), 0), min(int(y1) + 2, size))
        if len(xs) == 0 or len(ys) == 0:
            continue
        PX, PY = np.meshgrid((xs + 0.5) * cell - half, (ys + 0.5) * cell - half)
        vx, vz = bx - ax, bz - az
        t = np.clip(((PX - ax) * vx + (PY - az) * vz) / max(vx * vx + vz * vz, 1e-9), 0, 1)
        d = np.hypot(PX - (ax + t * vx), PY - (az + t * vz))
        h = ah + t * (bh - ah)
        sub_d = best_d[np.ix_(ys, xs)]
        mask = d < sub_d
        sub_d[mask] = d[mask]
        best_d[np.ix_(ys, xs)] = sub_d
        sub_h = best_h[np.ix_(ys, xs)]
        sub_h[mask] = h[mask]
        best_h[np.ix_(ys, xs)] = sub_h
    w = np.clip((edge - best_d) / (edge - core), 0, 1)
    w = w * w * (3 - 2 * w)
    hm = hm * (1 - w) + (best_h - 0.6) * w

    hmin, hmax = float(hm.min()), float(hm.max())
    q = np.round((hm - hmin) / (hmax - hmin) * 65535).astype(">u2")
    os.makedirs(os.path.join(ROOT, "assets", "terrain"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, "data", "terrain"), exist_ok=True)
    q.tofile(os.path.join(ROOT, "assets", "terrain", route_id + "_height.bin"))

    print("NAIP imagery ...")
    isize = cfg["imagery_size"]
    img = export_image(NAIP_URL, bbox, isize, "jpgpng", f"{route_id}_naip_{isize}.img")
    Image.open(io.BytesIO(img)).convert("RGB").save(
        os.path.join(ROOT, "assets", "terrain", route_id + "_aerial.jpg"), quality=85)

    # Control points every 25 m: [x, elevation above datum, z].
    keep = np.r_[np.arange(0, len(xz) - 1, 5), len(xz) - 1]
    points = [[round(float(xz[i, 0]), 2), round(float(rail[i] - datum), 2), round(float(xz[i, 1]), 2)] for i in keep]
    route = {
        "id": route_id,
        "name": cfg["name"],
        "placeholder": False,
        "verified": False,
        "needs_check": "Alignment traced from OpenStreetMap and grades derived from USGS terrain; "
                       "check against railroad track charts or historic maps. Direction and station names not yet set.",
        "sources": [
            {"what": "track alignment", "source": "OpenStreetMap contributors", "license": "ODbL 1.0",
             "url": "https://www.openstreetmap.org/copyright"},
            {"what": "elevation", "source": "USGS 3D Elevation Program (3DEP)", "license": "public domain",
             "url": "https://www.usgs.gov/3d-elevation-program"},
        ],
        "terrain": route_id,
        "locomotive": cfg["locomotive"],
        "units": "meters; points are [x, elevation above terrain datum, z], x east, z south",
        "points": points,
    }
    json.dump(route, open(os.path.join(ROOT, "data", "routes", route_id + ".json"), "w"), indent=1)
    terrain = {
        "id": route_id,
        "size_m": round(2 * half, 2),
        "samples": size,
        "datum_m": datum,
        "height_min_m": round(hmin - datum, 3),
        "height_max_m": round(hmax - datum, 3),
        "heightmap": f"res://assets/terrain/{route_id}_height.bin",
        "heightmap_format": "uint16 big-endian, row 0 = north edge, scaled between height_min_m and height_max_m; "
                            "sample i is centered at -size_m/2 + (i + 0.5) * size_m / samples",
        "aerial": f"res://assets/terrain/{route_id}_aerial.jpg",
        "center_lonlat": [round(frame.lon0, 6), round(frame.lat0, 6)],
        "bbox_lonlat": [round(v, 6) for v in bbox],
        "sources": [
            {"what": "elevation", "source": "USGS 3D Elevation Program (3DEP)", "license": "public domain",
             "url": "https://www.usgs.gov/3d-elevation-program"},
            {"what": "aerial imagery", "source": "USDA NAIP via USGS The National Map", "license": "public domain",
             "url": "https://www.usgs.gov/centers/eros/science/usgs-eros-archive-aerial-photography-national-agriculture-imagery-program-naip"},
        ],
    }
    json.dump(terrain, open(os.path.join(ROOT, "data", "terrain", route_id + ".json"), "w"), indent=1)
    print("done")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "morenci_mine_railroad")

#!/usr/bin/env python3
"""Draw a route over a USGS historical topographic map, for checking by eye.

Usage: python3 tools/check_route_topo.py <route_id> <topo GeoTIFF URL or path> [spacing_m]
Writes build/checks/<route_id>_<map name>.png: crops along the route with the
route in magenta and distance markers (meters) in blue. The map's railroad
symbol is a black line with cross ticks.

Maps: https://ngmdb.usgs.gov/topoview/ (public domain). Example, Clifton 1997:
https://prd-tnm.s3.amazonaws.com/StagedProducts/Maps/HistoricalTopo/GeoTIFF/AZ/AZ_Clifton_310923_1997_24000_geo.tif
Needs: numpy, pillow, tifffile, imagecodecs, pyproj
"""
import json, math, os, sys, urllib.request
import numpy as np
import pyproj
import tifffile
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
Image.MAX_IMAGE_PIXELS = None


def main(route_id, src, spacing=1000.0):
    route = json.load(open(os.path.join(ROOT, "data", "routes", route_id + ".json")))
    terrain = json.load(open(os.path.join(ROOT, "data", "terrain", route["terrain"] + ".json")))
    lon0, lat0 = terrain["center_lonlat"]
    R = 6378137.0
    kx, ky = math.radians(1) * R * math.cos(math.radians(lat0)), math.radians(1) * R
    pts = np.array(route["points"])
    lon, lat = lon0 + pts[:, 0] / kx, lat0 - pts[:, 2] / ky
    dist = np.r_[0, np.cumsum(np.hypot(np.diff(pts[:, 0]), np.diff(pts[:, 2])))]

    path = src
    if src.startswith("http"):
        path = os.path.join(ROOT, "build", "cache", "topo", os.path.basename(src))
        if not os.path.exists(path):
            os.makedirs(os.path.dirname(path), exist_ok=True)
            urllib.request.urlretrieve(src, path)
    page = tifffile.TiffFile(path).pages[0]
    sx, sy, _ = page.tags["ModelPixelScaleTag"].value
    tie = page.tags["ModelTiepointTag"].value
    dp = page.tags["GeoDoubleParamsTag"].value       # USGS HTMC: [origin latitude, central meridian, scale, .., .., 1/f, a]
    datum = page.tags["GeoAsciiParamsTag"].value
    # NAD27 to WGS84 by the CONUS mean shift (good to roughly 5-10 m; fine for checking by eye).
    towgs = "+towgs84=-8,160,176,0,0,0,0" if "NAD27" in datum else ""
    ell = "+ellps=clrk66" if "NAD27" in datum else "+ellps=GRS80"
    tm = pyproj.Transformer.from_crs(
        "EPSG:4326", f"+proj=tmerc +lat_0={dp[0]} +lon_0={dp[1]} +k={dp[2]} +x_0=0 +y_0=0 {ell} {towgs} +units=m +no_defs",
        always_xy=True)
    E, N = tm.transform(lon, lat)
    col, row = (np.array(E) - tie[3]) / sx, (tie[4] - np.array(N)) / sy
    img = Image.fromarray(page.asarray())
    dr = ImageDraw.Draw(img)
    dr.line(list(zip(col, row)), fill=(255, 0, 180), width=2)
    for s in np.arange(0, dist[-1], 250):
        k = int(np.argmin(abs(dist - s)))
        dr.ellipse((col[k] - 6, row[k] - 6, col[k] + 6, row[k] + 6), outline=(0, 120, 255), width=3)
        dr.text((col[k] + 9, row[k] - 6), f"{int(s)}", fill=(0, 0, 255))
    half = 450 / sx
    crops = []
    for s in np.arange(0, dist[-1], spacing):
        k = int(np.argmin(abs(dist - s)))
        crops.append(img.crop((int(col[k] - half), int(row[k] - half), int(col[k] + half), int(row[k] + half))).resize((450, 450)))
    cols = 4
    sheet = Image.new("RGB", (450 * cols, 450 * ((len(crops) + cols - 1) // cols)), (255, 255, 255))
    for i, c in enumerate(crops):
        sheet.paste(c, (450 * (i % cols), 450 * (i // cols)))
    out = os.path.join(ROOT, "build", "checks", f"{route_id}_{os.path.splitext(os.path.basename(path))[0]}.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.save(out)
    print("wrote", out)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], float(sys.argv[3]) if len(sys.argv) > 3 else 1000.0)

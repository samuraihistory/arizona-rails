# Third-party assets, data and tools

| Item | Where | Source | License |
|---|---|---|---|
| GUT (Godot Unit Test) 9.7.1 | `addons/gut/` (tests only, not in exports) | https://github.com/bitwes/Gut | MIT (`addons/gut/LICENSE.md`) |
| Track alignment, Morenci Mine Railroad | `data/routes/morenci_mine_railroad.json` (control points derived from OSM ways, then adjusted) | © OpenStreetMap contributors, https://www.openstreetmap.org/copyright | ODbL 1.0. The route file is a derived database and must stay available under ODbL, with this attribution shown in the game's credits. |
| Elevation, Clifton–Morenci | `assets/terrain/morenci_mine_railroad_height.bin`, and track elevations | USGS 3D Elevation Program (3DEP), via The National Map ImageServer | Public domain (U.S. Government) |
| Aerial imagery, Clifton–Morenci | `assets/terrain/morenci_mine_railroad_aerial.jpg` | USDA National Agriculture Imagery Program (NAIP), via USGS The National Map | Public domain (U.S. Government) |

Checked against (not shipped): USGS 1:24,000 Clifton, AZ quadrangle, 1997, Historical Topographic Map Collection (public domain), via `tools/check_route_topo.py`.

Regenerate the route and terrain with `python3 tools/build_route.py morenci_mine_railroad` (needs `tools/requirements.txt`).

No models, audio, fonts, photos or documents yet.

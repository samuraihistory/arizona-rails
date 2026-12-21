# Arizona Rails: Copper Country

A Godot 4 game about driving trains on Arizona's copper-mining railroads through different eras, and learning the history along the way. Made for classroom and public play in a browser.

**Status:** Milestone 3 done: drive the Morenci Mine Railroad (Clifton up to the Morenci plant, about 6.3 miles) over real USGS terrain draped with aerial imagery. The alignment matches the railroad on the 1997 USGS Clifton map; grades come from lidar ground along the line, not from railroad records. See `DESIGN.md` for the plan and `CLAUDE.md` for project rules.

**Controls:** Up/W more power (or less brake), Down/S more brake, Space emergency brake, N neutral, E/Q reverser forward/back (only when stopped), C cab/chase camera.

## Run

Needs Godot 4.8 (GL Compatibility renderer) and, for the browser build, its single-threaded web export templates.

```
godot --headless --path . --import       # first time, builds the class cache
godot --path .                            # play
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
godot --headless --path . -s tools/validate_data.gd
godot --headless --path . --export-release "Web" build/web/index.html
```

To rebuild the route and terrain from source data: `pip install -r tools/requirements.txt`, then `python3 tools/build_route.py morenci_mine_railroad`.

To try the web build locally, serve `build/web/` with any static server (e.g. `python3 -m http.server`).

Track alignment © OpenStreetMap contributors (ODbL). Elevation and imagery: USGS / USDA, public domain. See `assets/ATTRIBUTION.md`.

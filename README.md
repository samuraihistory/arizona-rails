# Arizona Rails: Copper Country

A Godot 4 game about driving trains on Arizona's copper-mining railroads through different eras, and learning the history along the way. Made for classroom and public play in a browser.

**Status:** Milestone 5 (first era, "Today") playable, with gaps listed below. Drive a modern train (five GP38-2-type diesels, ten loaded sulfuric acid tank cars) up the Morenci Mine Railroad from Clifton to the Morenci plant over real USGS terrain, to a timetable, with stop scoring. Eight history stops along the line (company, workers, community, environment, Indigenous perspectives) are collected in a field journal with their sources. **All history text is an unverified draft** and shows a DRAFT label in the game until checked.

Library of Congress photos on six history cards, CC0 engine/rail sounds, an original horn, CC0 music and the OFL fonts are in (see `assets/ATTRIBUTION.md`). Buildings come from OpenStreetMap footprints (`tools/build_scenery.py`), with heights estimated from footprint size. The game opens on a route select screen (Esc returns to it).

**Controls:** Up/W more power (or less brake), Down/S more brake, Space emergency brake, N neutral, E/Q reverser forward/back (only when stopped), C cab/chase camera, P autopilot (any handle key takes back control), H horn, X close history card, J field journal, M music on/off.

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

To try the web build locally, serve `build/web/` with any static server (e.g. `python3 -m http.server`). For testing, `index.html?era=modern&start_s=3700` skips the menu and starts the train 3,700 m along the line (desktop: `godot --path . -- --era=modern --start_s=3700`).

Timetables: `tools/curve_speed_limits.py <route>` suggests curve speed limits; `godot --headless --path . -s tools/time_run.gd -- <era>` drives an era's timetable on autopilot and prints arrival times.

Track alignment © OpenStreetMap contributors (ODbL). Elevation and imagery: USGS / USDA, public domain. See `assets/ATTRIBUTION.md`.

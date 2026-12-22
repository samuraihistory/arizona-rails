# Arizona Rails: Copper Country

A Godot 4 game about driving trains on Arizona's copper-mining railroads through different eras, and learning the history along the way. Made for classroom and public play in a browser.

**Status:** Milestone 6 done: three eras playable from the route select screen. **Baby Gauge** (about 1880–1900): a tiny tank engine and empty ore cars up Chase Creek on 20-inch track. **Today**: the Morenci Mine Railroad with five diesels and acid tank cars. **The Loops** (about 1901–1922): a narrow-gauge 2-8-0 steam engine and ore cars on the lower Morenci Southern, with a water stop. Each run has a timetable with scored stops, an approach gauge for stopping on the mark, and eight history stops per era collected in a field journal. **All history text is an unverified draft** and shows a DRAFT label in the game until checked. Milestone 6 notes: `docs/milestone-6-plan.md`. Milestone 7 (polish and classroom pass) in progress: settings (graphics quality, text size, captions, volumes, frame rate), faster track and building rendering, contrast and colorblind checks, and a student playtest kit in `docs/playtest-kit.md`.

**Controls:** Up/W more power (or less brake), Down/S more brake, Space emergency brake, N neutral, E/Q reverser forward/back (only when stopped), C cab/chase camera, P autopilot (any handle key takes back control), H horn or whistle, X close history card, J field journal, M music on/off, O settings, Esc back to the menu. Every screen works with the keyboard alone. Steam: [ and ] cutoff, F fireman auto/manual, T/G firing and I injector when manual.

## Run

Needs Godot 4.8. The desktop game uses the Forward+ renderer (a graphics card with Vulkan); the browser build uses the Compatibility renderer and needs the single-threaded web export templates. For screenshots: `godot --path . -- --era=baby_gauge --start_s=900 --view=chase --shot=out.png`.

```
godot --headless --path . --import       # first time, builds the class cache
godot --path .                            # play
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
godot --headless --path . -s tools/validate_data.gd
godot --headless --path . --export-release "Web" build/web/index.html
```

Windows build (one .exe with the game packed inside; needs Godot's Windows export templates): `godot --headless --path . --export-release "Windows Desktop" build/windows/ArizonaRails.exe`.

Locomotive models are built in Blender from scripts (needs Blender 4 with numpy): `blender -b -P tools/models/gp38_2.py -- assets/models/gp38_2.glb` (also `steam_2_8_0.py`, `steam_tank_0_4_0.py`, `tank_car.py`, `ore_car.py`, `ore_car_empty.py`). `tools/models/preview.py` renders quick check images. After rebuilding a model, run `godot --headless --path . --import` so the game picks it up.

To rebuild the route and terrain from source data: `pip install -r tools/requirements.txt`, then `python3 tools/build_route.py morenci_mine_railroad`. Then `python3 tools/build_detail_terrain.py <route>` refetches the terrain at about 2.5 m (1.4 m for Coronado) without moving the track.

To try the web build locally, serve `build/web/` with any static server (e.g. `python3 -m http.server`). For testing, `index.html?era=modern&start_s=3700` skips the menu and starts the train 3,700 m along the line (desktop: `godot --path . -- --era=modern --start_s=3700`). Add `&debug=1` to show the frame rate and draw calls.

History fact-check: pre-check reports in `docs/precheck-baby-gauge.md`, `docs/precheck-loops.md` and `docs/precheck-today.md`; `docs/fact-check-sheet.md` lists every claim with its sources (regenerate with `python3 tools/fact_check_sheet.py`); `python3 tools/mark_verified.py <entry_id>` marks a checked entry and removes its DRAFT label.

Film mode: record a cab ride with `godot --path . --rendering-method gl_compatibility -- --era=baby_gauge --record=<dir> --record_from=500 --record_to=1036 --record_mph=10 --record_fps=12` (PNG frames plus `ride.json`), restyle it with an AI video tool (`docs/video-restyle-guide.md`), then `python3 tools/import_ride_video.py <video> <ride.json> <out_dir>`. An era plays a ride named in its `film` field from `assets/rides/<name>/` or a `rides/<name>/` folder next to the executable.

Timetables: `tools/curve_speed_limits.py <route>` suggests curve speed limits; `godot --headless --path . -s tools/time_run.gd -- <era>` drives an era's timetable on autopilot and prints arrival times.

Track alignment © OpenStreetMap contributors (ODbL). Elevation and imagery: USGS / USDA, public domain. See `assets/ATTRIBUTION.md`.

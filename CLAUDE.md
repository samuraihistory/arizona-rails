# CLAUDE.md — Arizona Rails: Copper Country

Godot 4 game where players drive trains on Arizona's copper-mining lines through different eras and learn the history along the way. Built by Steven Baumann, a high school history teacher, for classroom and public play. Read `DESIGN.md` before making structural decisions. A visual mockup of the four core screens exists: route select, cab HUD, history stop card, field journal.

## Stack

* Godot 4.x (latest stable), GDScript only. No C#.
* Tests: GUT (Godot Unit Test) for the pure simulation code.
* Export targets: desktop first, with the Forward+ renderer and the full look (decided by Steven, Dec 2026: "forget all the Chromebook stuff, go all out"). The Web build still exports, on the Compatibility renderer, which skips the effects it can't draw.
* Performance target: 60 fps on a gaming PC at the Ultra preset; High and Low presets for weaker machines. Chromebooks are no longer a target.

## Commands

* First run after clone: `godot --headless --path . --import` (builds the class_name cache that tests need)
* Run game: `godot --path .`
* Headless tests: `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`
* Validate data: `godot --headless --path . -s tools/validate_data.gd`
* Web export: `godot --headless --path . --export-release "Web" build/web/index.html`
* Windows export: `godot --headless --path . --export-release "Windows Desktop" build/windows/ArizonaRails.exe`

## Architecture rules

1. All content lives in JSON under `data/`: routes, terrain, timetables, eras, locomotives, history entries, missions. No history text in scripts or scenes.
2. Era-as-data. An era is one JSON file referencing a route, a locomotive, consist, scenery set, palette, UI skin, music, and history entry ids. Adding an era must need no engine changes.
3. Track is a curve. The train has a 1D position `s` (meters along a `Curve3D` / `Path3D`). No free-form 3D physics.
4. Simulation is pure. `src/sim/` contains plain GDScript classes (`RefCounted`), no Node or scene dependencies, so GUT can test them: tractive effort, grade resistance, braking, stopping distance, determinism at a fixed timestep.
5. Scene tree (see mockup note): `Main` → `RouteSelect`, `World` (`Track`, `Train`, `Terrain`, `HistoryZones`), `Cab` (CanvasLayer HUD), `HistoryCard`, `Journal`.
6. History triggers are `Area3D` zones (or `s` ranges) that emit a signal with an entry id. The HistoryCard looks the id up in data.
7. Use signals and an autoload `Game` (state, loaded data, save) rather than node-path hardcoding. Keep scripts small. Add a GUT test for any sim logic you add.
8. Text-based scenes only (`.tscn`, `.tres`). Do not hand-edit binary resources. Prefer building scenes in code or small `.tscn` files Claude can read and diff.

## History content rules (important)

* Every entry in `data/history/` has `sources` (array, at least one), `verified` (bool, default `false`), and `needs_check` (free-text note).
* Never invent dates, names, quotes, or statistics. If unsure, write the entry with `verified: false` and say what needs checking. Steven fact-checks before anything is marked verified. All dates currently in the mockup are placeholders.
* Never fabricate quotations or attribute invented dialogue to real people.
* Include perspectives beyond the company: workers and their communities (Mexican, European, and other immigrant miners and rail crews; Indigenous peoples of the region), and the environmental effects of mining and smelting. Tag each entry with `perspective`: `company`, `workers`, `community`, `environment`, `indigenous`, or `traveler`.
* Treat labor conflict and deportation history, and Indigenous history, with care and primary sources. Flag these entries for Steven's review.
* Photos and documents only from public-domain or properly licensed collections. Record each in `assets/ATTRIBUTION.md`.

## Art and assets

* Plays in the style of Japanese driving sims (driver's-eye cab view, notched controls, precision stops to a timetable). Take the genre's mechanics only: never copy a specific game's UI art, sounds, music, models or name.
* Realistic-looking scenery, not low-poly. Surfaces use CC0 photo-scanned PBR textures (Poly Haven, in `assets/textures/`), projected triplanar so meshes built in code need no UVs. UI palette: dark umber, copper accent `#e08a4a`, verdigris `#4fa391`, parchment `#efe3cc`.
* Models as glTF/GLB, kept small (budget per model set in Milestone 3). CC0 sources preferred (Poly Haven, ambientCG; Kenney/Quaternius for placeholders). Log every third-party asset in `assets/ATTRIBUTION.md`.
* Terrain from USGS 3DEP elevation data, processed by scripts in `tools/`. Do not hand-sculpt terrain.
* Fonts: Alegreya SC / Alegreya / Barlow Condensed (OFL), matching the mockup.

## Working style

* Follow the milestone order in `DESIGN.md`. Do not start the next milestone until the current one runs, tests pass, and it is committed.
* Commit after each working milestone with a clear message.
* When something needs art, a source, or a decision from Steven, stop and list exactly what is needed instead of guessing.
* Keep `README.md` short and current.

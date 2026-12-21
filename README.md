# Arizona Rails: Copper Country

A Godot 4 game about driving trains on Arizona's copper-mining railroads through different eras, and learning the history along the way. Made for classroom and public play in a browser.

**Status:** Milestone 1 done: a placeholder train runs along a made-up test track in the browser, seen from the cab. See `DESIGN.md` for the plan and `CLAUDE.md` for project rules.

## Run

Needs Godot 4.8 (GL Compatibility renderer) and, for the browser build, its single-threaded web export templates.

```
godot --headless --path . --import       # first time, builds the class cache
godot --path .                            # play (C switches cab/chase camera)
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
godot --headless --path . -s tools/validate_data.gd
godot --headless --path . --export-release "Web" build/web/index.html
```

To try the web build locally, serve `build/web/` with any static server (e.g. `python3 -m http.server`).

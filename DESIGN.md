# Arizona Rails: Copper Country — Design Document (v0.3)

## 1. Concept
Drive trains across Arizona through different eras of its history. Driving is the hook; the history is the point. Each era changes the locomotive, the landscape, the people you meet, and the story you learn. The player earns understanding, not just points.

**Audience:** high school students (primary), curious adults. Playable in a browser in a 45-minute class period.

**Design pillars**
1. Driving feels good and is easy to learn in two minutes.
2. History is discovered through play, not dumped in text walls.
3. Many perspectives, with sources shown.
4. Era-as-data: adding content never requires rewriting the engine.

## 2. Vertical slice (v1 scope)
**Route:** an Arizona copper-mining railroad. **Which line is not yet decided** (see section 10, question 1). Other routes can follow later (e.g. Williams to Grand Canyon, Southern Pacific through Tucson, Santa Fe through Flagstaff and Winslow).

**Three eras:** to be defined once the line is chosen. Each era should change the locomotive, the landscape, the people the player meets and the history themes, and should cover company, worker, community, environmental and Indigenous perspectives (see `CLAUDE.md`).

Milestones 1 and 2 use a placeholder test track and do not depend on the route. The route must be chosen before Milestone 3.

The v0.1 draft used the Grand Canyon Railway (Williams to South Rim) as the slice, with eras 1901 / 1920s–1960s / 1989–today. None of its dates were verified.

## 3. Gameplay
**Play style:** in the tradition of Japanese driving sims (cab view, notched controls, precision stops to a timetable). The game takes the genre's mechanics, not any one game's look, UI art, sounds or name.

- **View:** driver's-eye cab view is the main camera, looking out the front window. An outside chase camera is optional.
- **Cab dashboard:** speed, current notch, speed limit, next stop, distance to the stop mark, clock and timetable time.
- **Controls:** notched, not sliders. Throttle notches (e.g. P1–P5 for diesel; steam uses notched regulator and cutoff steps), brake notches (e.g. B1–B8) and emergency (EB), plus whistle and reverser. Keyboard first, simple touch layout later. The exact notch counts per locomotive live in `data/locomotives/`.
- **Goals per run:** reach stations on time to the second, stop on the platform mark, obey speed limits, manage fuel/water (steam era) or fuel (diesel).
- **Scoring:** each stop is graded by distance from the stop mark (in feet) and seconds off the timetable, plus smoothness (no hard brake jerks) and safety (no overspeed, no EB). Shown on a short stop-result card. Kept light; the learning loop matters more.
- **History triggers:** zones along the route reveal a card (photo, short text, source). Some are optional "look around" points; some are story beats tied to missions.
- **Missions:** short goals tied to the era, such as "Deliver supplies to the construction camp" or "Bring the tour group to the El Tovar stop before sunset."
- **Codex:** a journal of everything discovered, with sources. Doubles as a study tool for class.
- **Teacher mode (later):** list of discovered entries, a printable summary, and an optional short quiz.

## 4. Systems

### 4.1 Track
Route stored as control points (x, elevation, z) in `data/routes/`. Built into a spline at load time. The train position is `s` meters along the spline. Grade and curvature derived from the spline.

### 4.2 Train physics (1D, pure functions)
State: `s`, `v`, throttle notch, brake notch. Each notch maps to a fraction of tractive effort or brake force, set per locomotive. Forces: tractive effort curve (per locomotive), rolling resistance, grade resistance (mass × g × grade), curve resistance (simple), braking. Integrate at fixed timestep. Per-locomotive data: mass, power or tractive effort curve, max speed, brake strength, consist weight. Needs unit tests (hill climbing, stopping distance, determinism).

### 4.3 Steam vs diesel
Same sim, different locomotive definitions. Steam adds simple boiler pressure, water, and coal. Diesel is simpler. Keep the steam model approachable, not a full simulation.

### 4.4 Eras
`data/eras/<id>.json` references: locomotive id, rolling stock, cargo, scenery set, structures present, UI skin, music, history entry ids, mission ids, and lighting/palette. Loader validates against a schema.

### 4.5 History layer
`data/history/<id>.json` entries: id, title, text, era(s), trigger (`s` range or station), image reference, `perspective` (one of `company`, `workers`, `community`, `environment`, `indigenous`, `traveler`), `sources[]` (at least one), `verified` (default `false`), `needs_check`. Field names are snake_case.

### 4.6 Rendering
Godot 4. Web export uses the Compatibility renderer (WebGL 2), which limits lighting effects, so the realistic look leans on good textures, baked or simple lighting, fog and sky rather than heavy post-processing. Track as `Path3D` / `Curve3D`. Terrain from USGS 3DEP heightmaps with realistic textures (CC0 PBR sets such as ambientCG or Poly Haven, or public-domain aerial imagery such as USDA NAIP). Realistic, not low-poly, scenery and props placed from data. Per-era palette and lighting. Two quality presets (Chromebook and desktop). Sky/lighting changes with time of day. LOD and instancing for scenery.

### 4.7 Audio
Looped engine/rail sounds modulated by speed and throttle, whistle, bell, station ambience. CC0 or licensed only.

### 4.8 UI
Cab dashboard (speed, notch, limit, next stop, distance to stop mark, clock), stop-result card, history card overlay, codex screen, era-select menu.

## 5. Tech stack
Godot 4.x, GDScript only, GUT for tests. Web export (single-threaded) first, desktop later. Data in JSON with a validation script (`tools/validate_data.gd`). Details in `CLAUDE.md`.

## 6. Folder layout
```
/data        eras/ routes/ locomotives/ history/ missions/
/src         sim/ (pure RefCounted classes)  world/  ui/  autoload/ (Game)
/scenes      main.tscn and small text scenes
/tools       validate_data.gd, terrain and asset processing scripts
/assets      models/ textures/ audio/ fonts/ ATTRIBUTION.md
/tests       GUT tests
/addons/gut
project.godot  export_presets.cfg  DESIGN.md  CLAUDE.md  README.md
```

## 7. Milestones
1. **Moving train:** a box on a `Path3D` with a driver's-eye camera, running in the browser (web export).
2. **Driving:** notched throttle and brake, grade, cab dashboard, with unit-tested physics.
3. **Real terrain:** USGS-based heightmap along the chosen copper line's corridor, simple track mesh.
4. **Stations and goals:** stop marks, timetable, stop-result scoring (feet off the mark, seconds off time), speed limits.
5. **One era complete:** locomotive model, scenery, music, history triggers, codex.
6. **Second and third eras** added purely through data plus new assets.
7. **Polish and classroom pass:** playtest with students, performance on Chromebooks, accessibility (colorblind-safe HUD, captions, keyboard-only).
8. **Release:** itch.io HTML5 build, short teacher guide.

## 8. Content and accuracy plan
- Steven writes or approves every history entry; Claude drafts with `verified: false`.
- Primary sources: Arizona Historical Society, Sharlot Hall Museum, Library of Congress (HAER photos, Sanborn maps), Arizona Memory Project, NAU Cline Library, National Park Service.
- Seek review of Indigenous-related content from tribal cultural resources offices or knowledgeable community sources before release.
- Log every date and claim in `needs_check` until verified.
- Flag labor conflict, deportation and Indigenous entries for Steven's review.

## 9. Risks
- **3D art is the bottleneck, more so with a realistic look.** Mitigation: CC0 PBR textures and models, real elevation and aerial imagery, cab view (the player mostly sees track, terrain and the cab interior), Blender scripts for locomotives.
- **Realistic look vs. school hardware.** Mitigation: Compatibility renderer, quality presets, texture and draw-call budgets measured from Milestone 3 on.
- **Scope creep.** Mitigation: vertical slice first, era-as-data.
- **Preachy history.** Mitigation: short cards, discovery-driven, missions that make the history matter to the player.
- **Performance on school hardware.** Mitigation: budget early, test on a real Chromebook.

## 10. Open questions for Steven
1. **Decided:** a copper-mining line. **Still open:** which one, and its three eras.
2. Which eras matter most for your curriculum (Modern World, Latin American, or Arizona-focused)?
3. Do you want a quiz or worksheet export for classroom use in v1?
4. Name: "Arizona Rails" is a placeholder.

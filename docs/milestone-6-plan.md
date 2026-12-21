# Milestone 6 plan: second and third eras

Status: in progress.

Decided (Steven): **terrain option 2, shorter routes first** (stop each historic route where the mine has reshaped the ground; tell the rest in history cards).
Working defaults until Steven says otherwise: automatic fireman with an optional manage-the-fire mode; inclines as history cards only.
Confirmed (Steven): the two eras; keep the 1917 deportations (as regional context); no preferred sources yet, so Claude found sources and everything stays unverified. Steven shared a screenshot of a Japanese steam driving game as a reference for how the cab display should work (time left, distance-to-mark gauge, short instruction); built in this project's own style, not that game's look.

Done: step 1 (route select screen); step 2 for the Morenci Southern (route and terrain built, see below); step 3 (steam); step 4 (The Loops era); step 5 (Baby Gauge era). Milestone 6 is complete.

### Step 3 result: steam
`SteamModel` (pure, tested): regulator on the power notches (R1-R5), cutoff in six steps ([ and ]), boiler pressure, water glass, tender water and fuel. Automatic fireman by default; F switches to manual (T/G firing, I injector). Long cutoff pulls harder and uses more steam; pressure falls on a hard climb without firing; no water, no pulling. Procedural 2-8-0 with tender, narrow-gauge ore cars, open-cab view along the boiler. Synthesized exhaust chuffs (four per driver turn), whistle and blower hiss. Historic eras can turn off the aerial photo (`"ground": "period"`). A hidden preview era (`?era=loops_preview`) runs the placeholder 2-8-0 with four ore cars on the lower Morenci Southern; with eight cars it stalls on the 4.2% grade in the loops, a real tonnage limit worth a history card.

### Step 2 result: lower Morenci Southern
`data/routes/morenci_southern_lower.json`, 9.6 miles of 3-ft gauge, from the junction with today's Arizona Eastern line to just below the tailings. OpenStreetMap maps it as abandoned with tunnels and bridges tagged; the 1997 USGS map shows it as an abandoned line with "Tunnel(s)" at the loops. Profile from lidar along the old grade (83% within 2 m): about 3,430 ft at the junction, a summit near 3,705 ft at 9.3 km, down to a river bridge near 3,460 ft at 12.4 km, then up through the loops and a tunnel to about 3,740 ft where the mapped line ends. Not yet playable: it needs the steam locomotive (step 3) and an era (step 4).

## Proposed eras

| | Era A: "Baby Gauge" | Era B: "The Loops" | Era C: "Today" (done) |
|---|---|---|---|
| Years (working) | about 1880–1900 | about 1901–1920s | present |
| Line | Coronado Railroad: Clifton up Chase Creek toward Metcalf | Morenci Southern: from the Arizona & New Mexico junction (Guthrie) up through the loops to Morenci | Morenci Mine Railroad |
| Gauge | 20-inch, later 3-ft | 3-ft | standard |
| Train | small tank locomotive, ore cars | narrow-gauge steam, ore and passenger cars | 5 GP38-2s, acid tanks |
| Driving feel | short, steep, slow; inclines shown, not driven | long climb, loops, timetable with a passenger stop | heavy train, steep grade |

All dates and details above are unverified; sources disagree (see the Milestone 3 notes). Each needs research before it is written into data.

## What the maps show

The USGS 1902 Clifton quadrangle (1:62,500, surveyed 1900–1901, public domain) shows both lines:
- Coronado line along Chase Creek to Metcalf, with the Coronado, King and Longfellow inclines labeled.
- Morenci Southern coming up Morenci Gulch with loops drawn as circles.
- Spot elevations (benchmarks) along both lines.

OpenStreetMap also has about 9.6 miles of the abandoned Morenci Southern mapped (south of Morenci, toward the junction).

## The big problem: the mine has reshaped the ground

1902 benchmark elevations compared with today's USGS lidar at the same spots
(positions read from the map by eye, roughly ±100 m, so single values are rough):

| Benchmark (1902 map) | 1902 | Today | Change |
|---|---|---|---|
| Chase Creek BM 3702 (lower creek) | 3702 ft | 3712 ft | +10 ft |
| BM 4315 (lower Morenci Southern) | 4315 ft | 4308 ft | −7 ft |
| Metcalf BM 4431 | 4431 ft | 4513 ft | +82 ft |
| Morenci BM 5140 | 5140 ft | 5083 ft | −57 ft |
| Morenci BM 4838 (old town) | 4838 ft | 5084 ft | +246 ft |
| Morenci Gulch BM 4540 | 4540 ft | 4886 ft | +346 ft |
| Chase Creek BM 3988 (Longfellow incline) | 3988 ft | 4536 ft | +548 ft |

Lower Chase Creek and the lower Morenci Southern are close to their old ground. Upper Chase Creek, Morenci Gulch and the old town are buried under waste rock (hundreds of feet in places) or dug away. Today's aerial photos also show the modern pit and dumps.

Options for the historic eras (decision needed):
1. **Rebuild historic ground near the mine** from the 1902 map's contours (100 ft interval), only inside the disturbed area, blended into lidar outside it. Most faithful; the most work (a contour-tracing tool, then checking).
2. **Stop the historic routes where the disturbance starts** (lower Chase Creek; Morenci Southern up to about BM 4315) and tell the rest in history cards. Least work; shorter routes.
3. **Keep today's ground** and let the track ride over or cut through the dumps. Cheapest, but wrong, and misleading for a history game. Not recommended.

Recommendation: option 2 first (playable soon, honest), option 1 later if time allows. In all cases historic eras drop the modern aerial photo for a period ground texture (desert colors by slope), so the pit does not appear in 1900.

## Work, in order

Each step ends running, tested and committed.

1. **Route select screen** (needed with more than one era): era cards, route length, short description, keyboard and touch.
2. **Historic route tooling**: trace a line from a georeferenced USGS historic map (control points in map pixels, stored in `tools/route_sources/`), profile from map benchmarks plus lidar where undisturbed, overlay check with `tools/check_route_topo.py`. Per-route terrain extents (Metcalf and the junction lie outside today's terrain square). Track gauge from route data.
3. **Steam** (`DESIGN.md` 4.3): steam handles (regulator and reverser/cutoff notches), simple boiler pressure, water and fuel with an automatic fireman by default; tests for steaming rate, pressure drop on a long climb, running out of water. Procedural steam locomotive and narrow-gauge car meshes. Synthesized chuff tied to wheel speed, synthesized whistle.
4. **Era B content**: Morenci Southern route, timetable (ore train and a passenger stop), about 8 history entries, Library of Congress photos (the 1903 "last loop" stereograph and others), period buildings from the 1902 map, CC0 music.
5. **Era A content**: Coronado line, baby-gauge locomotive, about 8 history entries, photos, period buildings.

## History topics to research (all drafts, verified: false)

- Era A: the Lesinsky brothers and the Longfellow mine; the Arizona Copper Company (Scottish-financed); Apache resistance and the U.S. Army in the 1870s–1880s (flag); early smelting, wood cutting and smoke (environment); Chase Creek community; the inclines.
- Era B: the Detroit Copper Company and Phelps Dodge; the 1903 strike led by Mexican miners, the Arizona Rangers and the flood (flag); the 1915–16 strike (flag); the dual-wage system (flag); passenger travel and town life; smelter smoke and water (environment); Apache communities in this period (flag, community review).
- "Deportation-era history": the 1917 deportations were at Bisbee and Jerome, not Clifton–Morenci. Decide whether to mention them as regional context, and how. Needs Steven's sources and review.

## Decisions needed from Steven

1. Confirm the two eras, their years and names.
2. Choose the terrain option (recommended: 2, then maybe 1).
3. Steam difficulty: automatic fireman by default, with an optional "manage the fire" mode? (recommended)
4. Inclines: history cards only (recommended), or a short playable incline scene later?
5. How to treat the 1917 deportations (regional context card, or leave out).
6. Preferred sources for the labor history (for example the scholarship you use in class).
7. The four-screen mockup, ideally before the route select screen is built.

### Step 4 result: The Loops
`data/eras/loops.json` (visible on the route select screen): placeholder 2-8-0 with four loaded ore cars on the lower Morenci Southern, period ground, timetable with a water stop that refills the tender, CC0 music ("Un désert" by Komiku). Eight history entries, all `verified: false`: the Morenci Southern and Detroit Copper Company; the loops; the 1903 eight-hour strike (review); the 1904 orphan abduction (review); smelter smoke; Apache lands and wage work (review, tribal review before release); the 1915 strike (review); the 1917 Jerome and Bisbee deportations as regional context (review). Five Library of Congress photos. New approach panel: time left, distance to the mark, a gauge that zooms in for the last 100 ft.


### Step 5 result: Baby Gauge
`data/eras/baby_gauge.json`: placeholder 20-inch 0-4-0 tank engine with eight empty ore cars, uphill from the Clifton smelter along Chase Creek (2.0 miles), the way empty cars went back to the mines. Route `coronado_lower`: a first trace from the 1902 map ran 100-200 m up the hillsides (that map's positions are off by that much against modern maps), so the line follows Chase Creek as mapped in OpenStreetMap, 12 m onto the southwest bank where a 1903 stereograph shows the track; rail within 2 m of lidar ground on 98% of it. `tools/build_route.py` gained map tracing (points on a georeferenced USGS historic map, snapped to the railroad ink) and a sideways offset; raster cache names now include the area (a stale cache was caught by the extent check). Eight history entries (all unverified; workers and Apache entries flagged), two new Library of Congress photos, CC0 music ("Desert Loop" by iamoneabe).

# Third-party assets, data and tools

| Item | Where | Source | License |
|---|---|---|---|
| GUT (Godot Unit Test) 9.7.1 | `addons/gut/` (tests only, not in exports) | https://github.com/bitwes/Gut | MIT (`addons/gut/LICENSE.md`) |
| Track alignment, Morenci Mine Railroad | `data/routes/morenci_mine_railroad.json` (control points derived from OSM ways, then adjusted) | © OpenStreetMap contributors, https://www.openstreetmap.org/copyright | ODbL 1.0. The route file is a derived database and must stay available under ODbL, with this attribution shown in the game's credits. |
| Building footprints, Clifton–Morenci | `data/scenery/morenci_modern.json` (footprints from OSM; heights mostly estimated) | © OpenStreetMap contributors, https://www.openstreetmap.org/copyright | ODbL 1.0, as above. |
| Elevation, Clifton–Morenci | `assets/terrain/morenci_mine_railroad_height.bin`, and track elevations | USGS 3D Elevation Program (3DEP), via The National Map ImageServer | Public domain (U.S. Government) |
| Aerial imagery, Clifton–Morenci | `assets/terrain/morenci_mine_railroad_aerial.jpg` | USDA National Agriculture Imagery Program (NAIP), via USGS The National Map | Public domain (U.S. Government) |

Checked against (not shipped): USGS 1:24,000 Clifton, AZ quadrangle, 1997, Historical Topographic Map Collection (public domain), via `tools/check_route_topo.py`.

Regenerate the route and terrain with `python3 tools/build_route.py morenci_mine_railroad` (needs `tools/requirements.txt`).


## Photos (history cards)

All from the Library of Congress; resized, cropped and converted to grayscale for the game.

| Photo | File | Creator and source | Rights |
|---|---|---|---|
| Climbing the last loop | `assets/history/loc_2014649287_last_loop.jpg` | Stereograph, Underwood & Underwood. Library of Congress Prints and Photographs Division, https://www.loc.gov/item/2014649287/ | No known restrictions on publication (Library of Congress rights advisory). |
| Clifton townsite at the confluence of Chase Creek and the San Francisco River (date of photograph not checked) | `assets/history/loc_habs_az0313_clifton_townsite.jpg` | Historic American Buildings Survey, HABS AZ-165. Library of Congress Prints and Photographs Division, https://www.loc.gov/item/az0313/ | No known restrictions on publication (Library of Congress rights advisory). |
| Tailings of copper near Morenci in Greenlee County | `assets/history/loc_2017786572_tailings_1940.jpg` | Photograph by Russell Lee, U.S. Farm Security Administration. Library of Congress Prints and Photographs Division, https://www.loc.gov/item/2017786572/ | No known restrictions on publication (Library of Congress rights advisory). |
| A Street in the Mining Camp of Morenci | `assets/history/loc_2017652845_morenci_street_1903.jpg` | Stereograph, Underwood & Underwood. Library of Congress Prints and Photographs Division, https://www.loc.gov/item/2017652845/ | No known restrictions on publication (Library of Congress rights advisory). |
| Panorama of Morenci | `assets/history/loc_2007661447_morenci_panorama_1909.jpg` | West Coast Art Co. Library of Congress Prints and Photographs Division, Panoramic Photographs, https://www.loc.gov/item/2007661447/ | No known restrictions on publication (Library of Congress rights advisory). |
| Open pit copper mine at Morenci | `assets/history/loc_2017786628_open_pit_1940.jpg` | Photograph by Russell Lee, U.S. Farm Security Administration. Library of Congress Prints and Photographs Division, https://www.loc.gov/item/2017786628/ | No known restrictions on publication (Library of Congress rights advisory). |

| The Detroit Copper Company's Concentrator in the Copper Hills | `assets/history/loc_2017652846_concentrator_1903.jpg` | Stereograph, Underwood & Underwood (publisher not checked). Library of Congress Prints and Photographs Division, https://www.loc.gov/item/2017652846/ | No known restrictions on publication (Library of Congress rights advisory). |
| Panorama of Clifton | `assets/history/loc_2007661452_clifton_panorama_1909.jpg` | West Coast Art Co. Library of Congress Prints and Photographs Division, Panoramic Photographs, https://www.loc.gov/item/2007661452/ | No known restrictions on publication (Library of Congress rights advisory). |
| Panorama of South Clifton | `assets/history/loc_2007661401_south_clifton_panorama_1909.jpg` | West Coast Art Co. Library of Congress Prints and Photographs Division, Panoramic Photographs, https://www.loc.gov/item/2007661401/ | No known restrictions on publication (Library of Congress rights advisory). |

| Looking up Chase Creek between Clifton and Metcalf (1903) | `assets/history/loc_2017652838_chase_creek_1903.jpg` | American Stereoscopic Company; copyright 1903 by R. Y. Young. Library of Congress Prints and Photographs Division, https://www.loc.gov/item/2017652838/ | No known restrictions on publication (Library of Congress rights advisory). |
| Arizona Copper Company office, Clifton | `assets/history/loc_habs_az0326_arizona_copper_office.jpg` | Historic American Buildings Survey. Library of Congress Prints and Photographs Division, https://www.loc.gov/item/az0326/ | No known restrictions on publication (Library of Congress rights advisory). U.S. Government work (HABS). |

## Textures (3D surfaces)

All from [Poly Haven](https://polyhaven.com), released under **CC0** (public domain). Downloaded December 2026 as JPG color, OpenGL normal and roughness maps (2K for terrain, 1K otherwise) into `assets/textures/<id>/`.

| Texture | Authors | Used for | Page |
|---|---|---|---|
| Beige Wall 001 | Dimitrios Savva, Rico Cilliers | building stucco | https://polyhaven.com/a/beige_wall_001 |
| Cliff Side | James Ray Cock, Jenelle van Heerden, Dario Barresi | terrain cliffs | https://polyhaven.com/a/cliff_side |
| Corrugated Iron 02 | Jenelle van Heerden, Sergej Majboroda | roofs, industrial walls | https://polyhaven.com/a/corrugated_iron_02 |
| Dry Ground Rocks | Rob Tuytel | terrain flats | https://polyhaven.com/a/dry_ground_rocks |
| Gravel Stones | Amal Kumar | track ballast | https://polyhaven.com/a/gravel_stones |
| Gravelly Sand | Dario Barresi | terrain sand, platforms | https://polyhaven.com/a/gravelly_sand |
| Red Laterite Soil Stones | Amal Kumar | terrain red soil | https://polyhaven.com/a/red_laterite_soil_stones |
| Rock Face | Greg Zaal, Dario Barresi | terrain cliffs | https://polyhaven.com/a/rock_face |
| Rusty Corrugated Iron | Charlotte Baglioni | industrial roofs | https://polyhaven.com/a/rusty_corrugated_iron |
| Rusty Metal 02 | Rob Tuytel | rails, rust on vehicles | https://polyhaven.com/a/rusty_metal_02 |
| Rusty Painted Metal | Amal Kumar | wear on locomotives and cars | https://polyhaven.com/a/rusty_painted_metal |
| Weathered Brown Planks | Dimitrios Savva, Rico Cilliers | sleepers (ties) | https://polyhaven.com/a/weathered_brown_planks |

## 3D models

**Scattered rocks and plants** in `assets/models/scatter/` are CC0 photo scans from [Poly Haven](https://polyhaven.com)'s Namaqualand collection (South Africa), reduced to game size by `tools/models/decimate_nature.py` (full scans not kept in the repository). They are South African species and rocks standing in for Arizona's creosote, mesquite and rock at game distance; not botanically accurate.

| Model | Authors | Used for | Page |
|---|---|---|---|
| Namaqualand Boulder 02 | Greg Zaal, Rico Cilliers | boulders | https://polyhaven.com/a/namaqualand_boulder_02 |
| Namaqualand Boulder 04 | Jenelle van Heerden | boulders | https://polyhaven.com/a/namaqualand_boulder_04 |
| Namaqualand Boulder 06 | Greg Zaal, Jenelle van Heerden | boulders | https://polyhaven.com/a/namaqualand_boulder_06 |
| Namaqualand Rocks 01 | Greg Zaal, Jenelle van Heerden | rubble beside the track | https://polyhaven.com/a/namaqualand_rocks_01 |
| Wild Rooibos Bush | James Ray Cock, Jenelle van Heerden | low brush | https://polyhaven.com/a/wild_rooibos_bush |
| Searsia Lucida | James Ray Cock, Jenelle van Heerden | desert shrubs | https://polyhaven.com/a/searsia_lucida |

Locomotive and car models in `assets/models/` are original work, generated by the Blender scripts in `tools/models/` for this project (no third-party meshes). Their surfaces use the CC0 textures above.

## Audio

| Item | File | Source | License |
|---|---|---|---|
| Diesel locomotive idle (loop cut from "Diesel locomotive stopped", #0369) | `assets/audio/diesel_idle_loop.ogg` | BigSoundBank, https://bigsoundbank.com/diesel-locomotive-stopped-s0369.html | CC0 |
| Wheel and rail noise (loop cut from "Freight train crossing", #3341) | `assets/audio/rolling_loop.ogg` | BigSoundBank, https://bigsoundbank.com/freight-train-crossing-s3341.html | CC0 |
| Horn chord | `assets/audio/horn_chord.ogg` | Synthesized for this project (no recording used) | Project's own |
| Steam chuff, whistle, blower hiss | `assets/audio/steam_*.ogg` | Synthesized for this project (no recording used) | Project's own |
| "Sunset Plains" by Yoiyami (music, modern era) | `assets/music/sunset_plains.ogg` | OpenGameArt, https://opengameart.org/content/sunset-plains | CC0 |
| "Un désert" by Komiku (music, The Loops era) | `assets/music/un_desert.ogg` | OpenGameArt, https://opengameart.org/node/82247 | CC0 |
| "Desert Loop" by iamoneabe (music, Baby Gauge era) | `assets/music/desert_loop.ogg` | OpenGameArt, https://opengameart.org/content/desert-loop | CC0 |

## Fonts

| Font | Files | Source | License |
|---|---|---|---|
| Alegreya, Alegreya SC (Huerta Tipográfica) | `assets/fonts/Alegreya-Variable.ttf`, `assets/fonts/AlegreyaSC-Bold.ttf` | Google Fonts repository (github.com/google/fonts) | SIL Open Font License 1.1 (`assets/fonts/OFL-Alegreya*.txt`) |
| Barlow Condensed (Jeremy Tribby) | `assets/fonts/BarlowCondensed-*.ttf` | Google Fonts repository | SIL Open Font License 1.1 (`assets/fonts/OFL-BarlowCondensed.txt`) |

No 3D models from outside the project: the locomotives and cars are generated by our own Blender scripts.

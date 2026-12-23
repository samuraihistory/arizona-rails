class_name Vegetation
extends Node3D
## Desert ground cover scattered along the line, from CC0 photo scans
## (Poly Haven's Namaqualand set, reduced by tools/models/decimate_nature.py):
## dry shrubs, low brush, boulders and loose rubble. Dense near the track,
## sparse farther out, none on cliffs or on the roadbed. In eras with an
## aerial photo, shrubs grow where the photo is darker and greener (real
## vegetation). Instanced with MultiMesh in patches with view distances,
## one draw per kind per patch. The scans are South African species and rocks:
## they stand in for Arizona's creosote, mesquite and rock at game distance.

const CORRIDOR_M := 900.0       ## how far from the track things are placed
const CLEAR_M := 4.5            ## keep the roadbed clear
const DIR := "res://assets/models/scatter/"

## Each set: models, spacing (m between items), view range, scale range,
## how far from the track it reaches, whether it follows the photo's vegetation,
## how much it sinks into the ground (fraction of its size), shadows.
## Each set: models, spacing (m between items), patch size (smaller near the
## camera so distant patches use simpler LODs and off-screen ones are skipped),
## view range, scale range, how far from the track it reaches, whether it
## follows the photo's vegetation, how much it sinks into the ground, shadows.
## Budget: the scans are 200-6,000 triangles, so densities are kept low.
const SETS := [
	{"models": ["searsia_lucida_0", "searsia_lucida_1", "searsia_lucida_2", "searsia_lucida_3"], "spacing": 7.5,
		"cell": 125.0, "view": [0.0, 650.0], "scale": [0.7, 1.3], "reach": 650.0, "photo": true, "sink": 0.05, "shadow": true},
	{"models": ["searsia_lucida_5", "searsia_lucida_6"], "spacing": 15.0, "cell": 500.0,
		"view": [600.0, 2200.0], "scale": [2.0, 3.2], "reach": 900.0, "photo": true, "sink": 0.05, "shadow": false},
	{"models": ["searsia_lucida_4", "searsia_lucida_5", "searsia_lucida_6"], "spacing": 8.0, "cell": 125.0,
		"view": [0.0, 300.0], "scale": [0.8, 1.6], "reach": 300.0, "photo": true, "sink": 0.05, "shadow": false},
	{"models": ["namaqualand_boulder_04_0", "namaqualand_boulder_06_0", "namaqualand_boulder_02_0"], "spacing": 20.0,
		"cell": 250.0, "view": [0.0, 1200.0], "scale": [0.4, 1.8], "reach": 700.0, "photo": false, "sink": 0.2, "shadow": true},
	{"models": ["namaqualand_rocks_01_0", "namaqualand_rocks_01_1", "namaqualand_rocks_01_2", "namaqualand_rocks_01_3"],
		"spacing": 3.2, "cell": 125.0, "view": [0.0, 150.0], "scale": [1.5, 6.0], "reach": 70.0, "photo": false, "sink": 0.3, "shadow": false},
]

var _rng := RandomNumberGenerator.new()


static func _mesh(name: String) -> Mesh:
	var scene: Node = load(DIR + name + ".glb").instantiate()
	var found: Mesh = null
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		found = n.mesh
		break
	# Leaf cards: alpha scissor is much cheaper to draw than the imported depth pre-pass.
	if found:
		for i in found.get_surface_count():
			var mat = found.surface_get_material(i)
			if mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.45
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	scene.free()
	return found


## near_grid_m: vertex spacing of the terrain mesh drawn at mid distance;
## distant items sit on that mesh, not on the full-detail heights, so they don't float.
func build(ground: HeightField, track: Track, aerial: Texture2D, size_m: float, near_grid_m := 0.0) -> void:
	for c in get_children():
		c.queue_free()
	_rng.seed = 7
	var hash := {}
	var s := 0.0
	while s < track.length():
		var p := track.frame_at(s).origin
		var k := Vector2i(floori(p.x / 20.0), floori(p.z / 20.0))
		if not hash.has(k):
			hash[k] = []
		hash[k].append(Vector2(p.x, p.z))
		s += 2.0
	var coarse := _coarse_dist(hash, CORRIDOR_M)
	var img: Image = null
	if aerial:
		img = aerial.get_image()
		if img and img.is_compressed():
			img.decompress()
	for set in SETS:
		# Patches of this set's size that come within its reach of the track.
		var cs: float = set["cell"]
		var cells := {}
		for k in coarse:
			if coarse[k] <= set["reach"] + 20.0:
				cells[Vector2i(floori(k.x * 20.0 / cs), floori(k.y * 20.0 / cs))] = true
		var meshes := []
		for m in set["models"]:
			meshes.append(_mesh(m))
		for cell in cells:
			var per := []
			for m in meshes:
				per.append([])
			var count := int(cs * cs / (set["spacing"] * set["spacing"]))
			for i in count:
				var x: float = (cell.x + _rng.randf()) * cs
				var z: float = (cell.y + _rng.randf()) * cs
				if absf(x) > size_m * 0.5 - 10.0 or absf(z) > size_m * 0.5 - 10.0:
					continue
				var d := _track_dist(hash, coarse, x, z)
				if d < CLEAR_M or d > set["reach"]:
					continue
				var keep := 1.0 - 0.6 * d / CORRIDOR_M
				var slope := Vector2(ground.height_at(x + 3.0, z) - ground.height_at(x - 3.0, z),
					ground.height_at(x, z + 3.0) - ground.height_at(x, z - 3.0)).length() / 6.0
				if set["photo"]:
					if slope > 0.75:
						continue
					keep *= 1.0 - smoothstep(0.35, 0.75, slope)
					if img:
						var u := clampi(int((x / size_m + 0.5) * img.get_width()), 0, img.get_width() - 1)
						var v := clampi(int((z / size_m + 0.5) * img.get_height()), 0, img.get_height() - 1)
						var c: Color = img.get_pixel(u, v)
						# Today's photo nudges where plants grow, but scrub covers most of the ground.
						keep *= clampf(0.6 + (c.g - (c.r + c.b) * 0.5) * 6.0 + (0.5 - c.v) * 0.8, 0.0, 1.0)
				else:
					keep *= 0.5 + smoothstep(0.2, 0.6, slope)        # rock gathers on slopes and at their feet
				if _rng.randf() > keep:
					continue
				var kind := _rng.randi_range(0, meshes.size() - 1)
				var sc := _rng.randf_range(set["scale"][0], set["scale"][1])
				if d < CLEAR_M + 1.6 * sc * (2.0 if set["photo"] else 0.6):
					continue
				var h := ground.height_at(x, z)
				if set["view"][0] > 0.0 and near_grid_m > 0.0:
					h = ground.height_on_grid(x, z, near_grid_m)
				var aabb: AABB = meshes[kind].get_aabb()
				var basis := Basis(Vector3.UP, _rng.randf() * TAU)
				if not set["photo"]:
					basis = basis * Basis(Vector3.RIGHT, _rng.randf_range(-0.3, 0.3))
				basis = basis.scaled(Vector3(sc, sc * _rng.randf_range(0.85, 1.15), sc))
				per[kind].append(Transform3D(basis, Vector3(x, h - aabb.size.y * sc * set["sink"], z)))
			var center := Vector3((cell.x + 0.5) * cs, 0, (cell.y + 0.5) * cs)
			for kind in meshes.size():
				if per[kind].is_empty() or meshes[kind] == null:
					continue
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = meshes[kind]
				mm.instance_count = per[kind].size()
				for i in mm.instance_count:
					var t: Transform3D = per[kind][i]
					t.origin -= center
					mm.set_instance_transform(i, t)
				var mmi := MultiMeshInstance3D.new()
				mmi.multimesh = mm
				mmi.position = center
				mmi.visibility_range_begin = set["view"][0] * 0.95
				mmi.visibility_range_end = set["view"][1]
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if set["shadow"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(mmi)


## Distance to the track: exact within the 3x3 hash cells around the point,
## otherwise the coarse distance from a breadth-first fill of 20 m cells.
static func _track_dist(hash: Dictionary, coarse: Dictionary, x: float, z: float) -> float:
	var k := Vector2i(floori(x / 20.0), floori(z / 20.0))
	var best := INF
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var pts = hash.get(k + Vector2i(dx, dy))
			if pts != null:
				for p in pts:
					best = minf(best, Vector2(x, z).distance_to(p))
	if best < INF:
		return best
	return coarse.get(k, INF)


## Coarse distance (meters) from every 20 m cell to the nearest track cell, out to max_m.
static func _coarse_dist(hash: Dictionary, max_m: float) -> Dictionary:
	var dist := {}
	var frontier: Array = hash.keys()
	for k in frontier:
		dist[k] = 0.0
	var steps := ceili(max_m / 20.0)
	for step in steps:
		var next := []
		for k in frontier:
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = k + o
				if not dist.has(n):
					dist[n] = (step + 1) * 20.0
					next.append(n)
		frontier = next
	return dist



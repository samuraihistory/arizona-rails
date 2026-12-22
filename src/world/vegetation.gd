class_name Vegetation
extends Node3D
## Desert shrubs (mesquite, creosote, scrub) scattered along the line.
## Dense near the track, sparse farther out, none on cliffs or on the
## roadbed. In eras with an aerial photo, plants grow where the photo is
## darker and greener (real vegetation) and not on bare mine ground.
## Instanced with MultiMesh in 250 m cells with view distances.

const CELL_M := 250.0
const CORRIDOR_M := 900.0       ## how far from the track plants are placed
const CLEAR_M := 4.5            ## keep the roadbed clear
const NEAR_SPACING_M := 6.0     ## average spacing in the dense set
const FAR_SPACING_M := 13.0
const NEAR_VIEW_M := 900.0
const FAR_VIEW_M := 2400.0     ## stop before the coarsest terrain mesh begins

var _rng := RandomNumberGenerator.new()


## near_grid_m: vertex spacing of the terrain mesh drawn at mid distance;
## distant plants sit on that mesh, not on the full-detail heights, so they don't float.
func build(ground: HeightField, track: Track, aerial: Texture2D, size_m: float, near_grid_m := 0.0) -> void:
	for c in get_children():
		c.queue_free()
	_rng.seed = 7
	# Track samples in a coarse hash for distance checks.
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
	# Cells within the corridor.
	var cells := {}
	for k in coarse:
		cells[Vector2i(floori(k.x * 20.0 / CELL_M), floori(k.y * 20.0 / CELL_M))] = true
	var meshes := [_bush_mesh(0), _bush_mesh(1), _bush_mesh(2)]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.backlight_enabled = true
	mat.backlight = Color(0.12, 0.14, 0.06)
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	for cell in cells:
		for layer in [[NEAR_SPACING_M, NEAR_VIEW_M, 0.0], [FAR_SPACING_M, FAR_VIEW_M, NEAR_VIEW_M]]:
			var per_kind := [[], [], []]
			var count := int(CELL_M * CELL_M / (layer[0] * layer[0]))
			for i in count:
				var x: float = (cell.x + _rng.randf()) * CELL_M
				var z: float = (cell.y + _rng.randf()) * CELL_M
				if absf(x) > size_m * 0.5 - 10.0 or absf(z) > size_m * 0.5 - 10.0:
					continue
				var d := _track_dist(hash, coarse, x, z)
				if d < CLEAR_M or d > CORRIDOR_M:
					continue
				# Fewer plants far from the track, more in damp-looking places.
				var keep := 1.0 - 0.6 * d / CORRIDOR_M
				var h := ground.height_at(x, z)
				var slope := Vector2(ground.height_at(x + 3.0, z) - ground.height_at(x - 3.0, z),
					ground.height_at(x, z + 3.0) - ground.height_at(x, z - 3.0)).length() / 6.0
				if slope > 0.75:
					continue
				keep *= 1.0 - smoothstep(0.35, 0.75, slope)
				if img:
					var u := clampi(int((x / size_m + 0.5) * img.get_width()), 0, img.get_width() - 1)
					var v := clampi(int((z / size_m + 0.5) * img.get_height()), 0, img.get_height() - 1)
					var c: Color = img.get_pixel(u, v)
					var green := c.g - (c.r + c.b) * 0.5
					keep *= clampf(0.35 + green * 9.0 + (0.5 - c.v) * 1.2, 0.0, 1.0)
				if _rng.randf() > keep:
					continue
				var kind := _rng.randi_range(0, 2)
				var sc := _rng.randf_range(0.7, 1.6) * (2.0 if kind == 0 else 1.15)
				if d < CLEAR_M + 1.6 * sc:          # big shrubs stand farther back from the rails
					continue
				var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(sc, sc * _rng.randf_range(0.8, 1.2), sc))
				if layer[2] > 0.0 and near_grid_m > 0.0:
					h = ground.height_on_grid(x, z, near_grid_m)
				per_kind[kind].append(Transform3D(basis, Vector3(x, h - 0.25, z)))
			for kind in 3:
				if per_kind[kind].is_empty():
					continue
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = meshes[kind]
				mm.instance_count = per_kind[kind].size()
				var center := Vector3((cell.x + 0.5) * CELL_M, 0, (cell.y + 0.5) * CELL_M)
				for i in mm.instance_count:
					var t: Transform3D = per_kind[kind][i]
					t.origin -= center
					mm.set_instance_transform(i, t)
				var mmi := MultiMeshInstance3D.new()
				mmi.multimesh = mm
				mmi.material_override = mat
				mmi.position = center
				mmi.visibility_range_begin = layer[2] * 0.9
				mmi.visibility_range_end = layer[1]
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if layer[2] == 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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


## Low-poly shrub: a cluster of lumpy, flattened domes, colored per vertex.
## kind 0 = mesquite (bigger, olive green), 1 = creosote (small, dark green),
## 2 = dry scrub (grey-tan).
static func _bush_mesh(kind: int) -> ArrayMesh:
	var cols := [[Color("414a2b"), Color("5a6236")], [Color("343e25"), Color("4a5531")], [Color("6e6850"), Color("837b5f")]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + kind
	var blobs := 4 if kind == 0 else 3
	for bi in blobs:
		var c := Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.3, 0.7), rng.randf_range(-0.6, 0.6))
		var r := rng.randf_range(0.55, 0.9)
		var rings := 4
		var segs := 7
		for j in rings:
			for i in segs:
				var pts := []
				for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var a: float = TAU * q[0] / segs
					var e: float = PI * 0.5 * q[1] / rings          # dome: equator to top
					var wob := 1.0 + 0.18 * sin(a * 3.0 + bi) * cos(e * 2.0)
					pts.append(c + Vector3(cos(a) * cos(e), sin(e) * 0.75, sin(a) * cos(e)) * r * wob)
				var n: Vector3 = (pts[1] - pts[0]).cross(pts[3] - pts[0]).normalized() * -1.0
				var col: Color = cols[kind][0].lerp(cols[kind][1], float(j) / rings + rng.randf_range(-0.1, 0.1))
				for v in [pts[0], pts[1], pts[2], pts[0], pts[2], pts[3]]:
					# Ragged normals and speckled color read as leaves, not a smooth blob.
					var jitter := Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.3, 0.6), rng.randf_range(-0.6, 0.6))
					st.set_color(col.darkened(rng.randf_range(0.0, 0.25)))
					st.set_normal(((v - c) / r + jitter).normalized())
					st.add_vertex(v)
	return st.commit()

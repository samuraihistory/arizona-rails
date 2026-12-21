class_name PlaceholderTerrain
extends MeshInstance3D
## Stand-in ground that follows the track's elevation so grades look right.
## Replaced by USGS 3DEP terrain in Milestone 3.

@export var size := 7000.0
@export var cell := 80.0
@export var below_rail := 0.4
@export var color := Color(0.55, 0.4, 0.28)


func build(track: Track) -> void:
	# Track samples every 20 m; each ground vertex takes the height of the
	# nearest one. Coarse, but cheap enough to run in the browser at load.
	var samples := PackedVector3Array()
	var d := 0.0
	while d <= track.length():
		samples.append(track.curve.sample_baked(d))
		d += 20.0
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in samples:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	var center := (lo + hi) * 0.5
	var n := int(size / cell) + 1
	var origin := center - Vector2(size, size) * 0.5
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for j in n:
		for i in n:
			var x := origin.x + i * cell
			var z := origin.y + j * cell
			var best := INF
			var h := 0.0
			for p in samples:
				var dd := (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z)
				if dd < best:
					best = dd
					h = p.y
			heights[j * n + i] = h - below_rail
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n - 1:
		for i in n - 1:
			var v := func(ii: int, jj: int) -> Vector3:
				return Vector3(origin.x + ii * cell, heights[jj * n + ii], origin.y + jj * cell)
			var a: Vector3 = v.call(i, j)
			var b: Vector3 = v.call(i + 1, j)
			var c: Vector3 = v.call(i, j + 1)
			var e: Vector3 = v.call(i + 1, j + 1)
			st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
			st.add_vertex(b); st.add_vertex(e); st.add_vertex(c)
	st.generate_normals()
	mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = m

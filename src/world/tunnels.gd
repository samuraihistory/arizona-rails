class_name Tunnels
extends Node3D
## Tunnels wherever the terrain rises over the track (e.g. where a line loops
## under itself). Finds runs where the ground is more than CLEARANCE_M above
## the rail, then builds a dark rock lining along the run and a stone portal
## at each end. The heightmap can't have overhangs, so the hill is solid over
## the rails; the lining is what you see from inside.

const CLEARANCE_M := 2.5
const PAD_M := 4.0            ## lining runs this far past the covered part
const HALF_W := 2.6           ## inside half-width at the springline
const WALL_H := 3.4           ## springline height above the rail
const STEP := 1.0

var runs: Array = []          ## [[from_s, to_s]], for tests and the log


static func find_runs(track: Track, ground: HeightField) -> Array:
	var out := []
	var start := -1.0
	var s := 0.0
	var len := track.length()
	while s <= len:
		var p := track.frame_at(s).origin
		var covered := ground.height_at(p.x, p.z) - p.y > CLEARANCE_M
		if covered and start < 0.0:
			start = s
		elif not covered and start >= 0.0:
			out.append([maxf(start - PAD_M, 0.0), minf(s + PAD_M, len)])
			start = -1.0
		s += STEP
	if start >= 0.0:
		out.append([maxf(start - PAD_M, 0.0), len])
	# Merge runs that nearly touch.
	var merged := []
	for r in out:
		if not merged.is_empty() and r[0] - merged[-1][1] < 10.0:
			merged[-1][1] = r[1]
		else:
			merged.append(r)
	return merged


func build(track: Track, ground: HeightField) -> void:
	for c in get_children():
		c.queue_free()
	runs = find_runs(track, ground)
	if runs.is_empty():
		return
	var lining := SurfaceTextures.triplanar("rock_face", 2.5, Color("5a5048"))
	var stone := SurfaceTextures.triplanar("cliff_side", 1.6, Color("b8a898"))
	for r in runs:
		_lining(track, r[0], r[1], lining)
		_portal(track, r[0], 1.0, stone)
		_portal(track, r[1], -1.0, stone)
	print("tunnels: ", runs)


## Arch profile across the track (x lateral, y up): walls, then a half circle.
func _profile() -> Array:
	var pts := [Vector2(HALF_W, -0.3), Vector2(HALF_W, WALL_H)]
	for i in range(1, 12):
		var a := PI * i / 12.0
		pts.append(Vector2(HALF_W * cos(a), WALL_H + HALF_W * 0.9 * sin(a)))
	pts.append(Vector2(-HALF_W, WALL_H))
	pts.append(Vector2(-HALF_W, -0.3))
	return pts


func _lining(track: Track, a: float, b: float, mat: Material) -> void:
	var prof := _profile()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := a
	var frames := []
	while s < b:
		frames.append(track.frame_at(s))
		s += 2.0
	frames.append(track.frame_at(b))
	for i in frames.size() - 1:
		var f0: Transform3D = frames[i]
		var f1: Transform3D = frames[i + 1]
		for k in prof.size() - 1:
			var p0: Vector2 = prof[k]
			var p1: Vector2 = prof[k + 1]
			var v00 := f0 * Vector3(p0.x, p0.y, 0)
			var v01 := f0 * Vector3(p1.x, p1.y, 0)
			var v10 := f1 * Vector3(p0.x, p0.y, 0)
			var v11 := f1 * Vector3(p1.x, p1.y, 0)
			for v in [v00, v10, v01, v01, v10, v11]:     # faces point inward
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)


## Stone facade with an arched opening; dir = +1 at the entrance (facing back
## along the line), -1 at the exit.
func _portal(track: Track, s: float, dir: float, mat: Material) -> void:
	var f := track.frame_at(s)
	var prof := _profile()
	var W := HALF_W + 3.5
	var H := WALL_H + HALF_W + 3.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Fan from the outer frame to the arch: pair each arch point with a point on the outer rectangle.
	var outer := []
	for p in prof:
		var q: Vector2 = p
		var o := Vector2(signf(q.x) * W if absf(q.x) > 0.01 else 0.0, q.y)
		if q.y > WALL_H:
			o = Vector2(q.x / HALF_W * W, H)
		outer.append(o)
	for depth in [0.0, -0.8 * dir]:
		for k in prof.size() - 1:
			var a0: Vector2 = prof[k]
			var a1: Vector2 = prof[k + 1]
			var o0: Vector2 = outer[k]
			var o1: Vector2 = outer[k + 1]
			for v in [a0, o0, a1, a1, o0, o1]:
				st.add_vertex(f * Vector3(v.x, v.y, depth))
	# Coping stone along the top.
	for v in [Vector2(-W - 0.3, H), Vector2(W + 0.3, H), Vector2(-W - 0.3, H + 0.5),
			Vector2(-W - 0.3, H + 0.5), Vector2(W + 0.3, H), Vector2(W + 0.3, H + 0.5)]:
		st.add_vertex(f * Vector3(v.x, v.y, 0.15 * dir))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)

class_name Track
extends Path3D
## Builds the track curve from route data and draws ballast, sleepers and rails.

const STANDARD_GAUGE := 1.435   ## meters
const RAIL_W := 0.07
const RAIL_H := 0.16
const BALLAST_W := 3.4
const SLEEPER_SPACING := 0.6
const SAMPLE_STEP := 2.0

var gauge := STANDARD_GAUGE      ## from the route data (0.914 for 3-ft narrow gauge)

@export var ballast_color := Color("e3c9b0")   ## multiplies the gravel texture
@export var rail_tint := Color("8a7466")
@export var sleeper_tint := Color("b49a86")


## The track is built in pieces with a view distance, so far-off track costs
## nothing to draw: 1 km pieces for ballast and rails, 250 m for sleepers.
const PIECE_M := 1000.0
const SLEEPER_PIECE_M := 250.0
const BED_VIEW_M := 6000.0
const RAIL_VIEW_M := 2500.0
const SLEEPER_VIEW_M := 700.0


func build(route: Dictionary) -> void:
	gauge = float(route.get("gauge_m", STANDARD_GAUGE))
	curve = RouteBuilder.build_curve(route["points"])
	for c in get_children():
		c.queue_free()
	var bw := BALLAST_W * clampf(gauge / STANDARD_GAUGE, 0.6, 1.0)
	var half := gauge * 0.5
	# Ballast: gravel texture tinted warm by the vertex colors (shoulders darker).
	var bed_mat := SurfaceTextures.triplanar("gravel_stones", 1.1, Color.WHITE, 0.0, true, 0.55)
	var rail_mat := SurfaceTextures.triplanar("rusty_metal_02", 0.6, rail_tint, 0.55)
	var a := 0.0
	while a < length():
		var b := minf(a + PIECE_M, length())
		# Each piece sits at its own center so view distances measure from the right place.
		var center := frame_at((a + b) * 0.5).origin
		var frames: Array[Transform3D] = []
		for f in _samples(a, b):
			frames.append(f.translated(-center))
		var bed := SurfaceTool.new()
		bed.begin(Mesh.PRIMITIVE_TRIANGLES)
		_ribbon(bed, frames, -bw * 0.5, bw * 0.5, 0.02, 0.02, ballast_color)
		_ribbon(bed, frames, -bw * 0.5 - 1.2, -bw * 0.5, -0.6, 0.02, ballast_color.darkened(0.15))
		_ribbon(bed, frames, bw * 0.5, bw * 0.5 + 1.2, 0.02, -0.6, ballast_color.darkened(0.15))
		_piece("Bed", bed, bed_mat, BED_VIEW_M, center)
		var rails := SurfaceTool.new()
		rails.begin(Mesh.PRIMITIVE_TRIANGLES)
		_strip(rails, frames, -half, RAIL_W, RAIL_H, 0.2)
		_strip(rails, frames, half, RAIL_W, RAIL_H, 0.2)
		_piece("Rails", rails, rail_mat, RAIL_VIEW_M, center)
		a = b
	_add_sleepers()


func _piece(node_name: String, st: SurfaceTool, mat: Material, view_m: float, center: Vector3) -> void:
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.visibility_range_end = view_m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = center
	add_child(mi)


func length() -> float:
	return curve.get_baked_length()


func frame_at(s: float) -> Transform3D:
	return curve.sample_baked_with_rotation(clampf(s, 0.0, length()), false, true)


func _samples(from_s: float, to_s: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var s := from_s
	while s < to_s:
		out.append(frame_at(s))
		s += SAMPLE_STEP
	out.append(frame_at(to_s))
	return out


func _mat(color: Color, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = 0.9 if metallic == 0.0 else 0.4
	return m


## Strip between two lateral offsets, each edge at its own height.
func _ribbon(st: SurfaceTool, frames: Array[Transform3D], left: float, right: float, y_left: float, y_right: float, color: Color) -> void:
	for i in frames.size() - 1:
		var a := frames[i]
		var b := frames[i + 1]
		for v in [a * Vector3(left, y_left, 0), b * Vector3(left, y_left, 0), a * Vector3(right, y_right, 0),
				a * Vector3(right, y_right, 0), b * Vector3(left, y_left, 0), b * Vector3(right, y_right, 0)]:
			st.set_color(color)
			st.add_vertex(v)


## Rectangular bar following the curve at a lateral offset.
func _strip(st: SurfaceTool, frames: Array[Transform3D], offset: float, w: float, h: float, base_y: float) -> void:
	var corners := [Vector3(offset - w / 2, base_y, 0), Vector3(offset - w / 2, base_y + h, 0),
		Vector3(offset + w / 2, base_y + h, 0), Vector3(offset + w / 2, base_y, 0)]
	for i in frames.size() - 1:
		for k in 3:
			var p0: Vector3 = frames[i] * corners[k]
			var p1: Vector3 = frames[i] * corners[k + 1]
			var q0: Vector3 = frames[i + 1] * corners[k]
			var q1: Vector3 = frames[i + 1] * corners[k + 1]
			for v in [p0, q0, p1, p1, q0, q1]:
				st.add_vertex(v)


func _add_sleepers() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(gauge + 1.15, 0.18, 0.25)
	box.material = SurfaceTextures.triplanar("weathered_brown_planks", 1.2, sleeper_tint)
	var a := 0.0
	while a < length():
		var b := minf(a + SLEEPER_PIECE_M, length())
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = box
		var center := frame_at((a + b) * 0.5).origin
		var first := ceili(a / SLEEPER_SPACING)
		var last := floori(b / SLEEPER_SPACING)
		mm.instance_count = maxi(last - first, 0)
		for i in mm.instance_count:
			var t := frame_at((first + i) * SLEEPER_SPACING)
			t.origin += t.basis.y * 0.1 - center
			mm.set_instance_transform(i, t)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Sleepers"
		mmi.multimesh = mm
		mmi.visibility_range_end = SLEEPER_VIEW_M
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.position = center
		add_child(mmi)
		a = b

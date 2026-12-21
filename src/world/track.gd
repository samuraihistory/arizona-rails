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

@export var ballast_color := Color("6b5a4a")
@export var rail_color := Color("5a5550")
@export var sleeper_color := Color("3b2a1e")


func build(route: Dictionary) -> void:
	gauge = float(route.get("gauge_m", STANDARD_GAUGE))
	curve = RouteBuilder.build_curve(route["points"])
	for c in get_children():
		c.queue_free()
	var bw := BALLAST_W * clampf(gauge / STANDARD_GAUGE, 0.6, 1.0)
	_add_ribbon("Ballast", -bw * 0.5, bw * 0.5, 0.02, 0.02, ballast_color)
	_add_ribbon("ShoulderLeft", -bw * 0.5 - 1.2, -bw * 0.5, -0.6, 0.02, ballast_color.darkened(0.15))
	_add_ribbon("ShoulderRight", bw * 0.5, bw * 0.5 + 1.2, 0.02, -0.6, ballast_color.darkened(0.15))
	var half := gauge * 0.5
	_add_box_strip("RailLeft", -half, RAIL_W, RAIL_H, 0.2, rail_color, 0.6)
	_add_box_strip("RailRight", half, RAIL_W, RAIL_H, 0.2, rail_color, 0.6)
	_add_sleepers()


func length() -> float:
	return curve.get_baked_length()


func frame_at(s: float) -> Transform3D:
	return curve.sample_baked_with_rotation(clampf(s, 0.0, length()), false, true)


func _samples() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var total := length()
	var d := 0.0
	while d < total:
		out.append(frame_at(d))
		d += SAMPLE_STEP
	out.append(frame_at(total))
	return out


func _mat(color: Color, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = 0.9 if metallic == 0.0 else 0.4
	return m


## Strip between two lateral offsets, each edge at its own height.
func _add_ribbon(node_name: String, left: float, right: float, y_left: float, y_right: float, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frames := _samples()
	for i in frames.size() - 1:
		var a := frames[i]
		var b := frames[i + 1]
		var a_l := a * Vector3(left, y_left, 0)
		var a_r := a * Vector3(right, y_right, 0)
		var b_l := b * Vector3(left, y_left, 0)
		var b_r := b * Vector3(right, y_right, 0)
		st.add_vertex(a_l); st.add_vertex(b_l); st.add_vertex(a_r)
		st.add_vertex(a_r); st.add_vertex(b_l); st.add_vertex(b_r)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	var mat := _mat(color)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	add_child(mi)


## Rectangular bar following the curve at a lateral offset.
func _add_box_strip(node_name: String, offset: float, w: float, h: float, base_y: float, color: Color, metallic: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frames := _samples()
	var corners := [Vector3(offset - w / 2, base_y, 0), Vector3(offset - w / 2, base_y + h, 0),
		Vector3(offset + w / 2, base_y + h, 0), Vector3(offset + w / 2, base_y, 0)]
	for i in frames.size() - 1:
		for k in 3:
			var p0: Vector3 = frames[i] * corners[k]
			var p1: Vector3 = frames[i] * corners[k + 1]
			var q0: Vector3 = frames[i + 1] * corners[k]
			var q1: Vector3 = frames[i + 1] * corners[k + 1]
			st.add_vertex(p0); st.add_vertex(q0); st.add_vertex(p1)
			st.add_vertex(p1); st.add_vertex(q0); st.add_vertex(q1)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.material_override = _mat(color, metallic)
	add_child(mi)


func _add_sleepers() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(gauge + 1.15, 0.18, 0.25)
	box.material = _mat(sleeper_color)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
	var count := int(length() / SLEEPER_SPACING)
	mm.instance_count = count
	for i in count:
		var t := frame_at(i * SLEEPER_SPACING)
		t.origin += t.basis.y * 0.1
		mm.set_instance_transform(i, t)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Sleepers"
	mmi.multimesh = mm
	add_child(mmi)

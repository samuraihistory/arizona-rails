class_name VehicleMeshes
extends RefCounted
## Builds simple rolling-stock meshes in code, one mesh per vehicle (vertex
## colors, one draw call each). Generic shapes and an unbranded paint scheme:
## placeholders until real models are made.
## Local axes: origin at the vehicle's center at rail height, front toward -Z.

const BODY := Color("4a524d")
const ACCENT := Color("e08a4a")
const FRAME := Color("1e1d1c")
const TRUCK := Color("2c2a28")
const WINDOW := Color("10161a")
const RAIL_Y := 0.0


static func material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.75
	m.metallic = 0.15
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Four-axle road-switcher hood unit, short hood (and cab) toward the front.
## open_cab builds the cab as a frame with window openings, for the lead unit
## the cab camera sits in.
static func hood_unit(length := 18.0, open_cab := false) -> ArrayMesh:
	var st := _begin()
	var half := length / 2.0
	_trucks(st, length, 2.8)
	_box(st, Vector3(0, 1.25, 0), Vector3(3.05, 0.35, length - 0.3), FRAME)                 # underframe/walkway
	_box(st, Vector3(0, 0.85, 0.6), Vector3(1.6, 0.6, 5.0), FRAME)                          # fuel tank
	_box(st, Vector3(0, 1.08, -half + 0.12), Vector3(3.0, 0.5, 0.25), ACCENT)                # front pilot
	_box(st, Vector3(0, 1.08, half - 0.12), Vector3(3.0, 0.5, 0.25), ACCENT)                 # rear pilot
	var cab_front := -half + 2.6
	_box(st, Vector3(0, 2.1, -half + 1.4), Vector3(2.0, 1.35, 2.4), BODY)                    # short hood
	if open_cab:
		var interior := Color("3a3f3c")
		var cz := cab_front + 1.25
		_box(st, Vector3(0, 2.17, cab_front + 0.05), Vector3(3.0, 1.45, 0.1), BODY)          # front wall below windows
		for side in [-1.0, 1.0]:
			_box(st, Vector3(side * 1.45, 2.17, cz), Vector3(0.1, 1.45, 2.5), BODY)            # side walls below windows
			_box(st, Vector3(side * 1.42, 3.5, cab_front + 0.08), Vector3(0.16, 1.2, 0.16), FRAME)  # front corner posts
			_box(st, Vector3(side * 1.42, 3.5, cab_front + 2.42), Vector3(0.16, 1.2, 0.16), FRAME)  # rear corner posts
		_box(st, Vector3(0, 3.5, cab_front + 0.08), Vector3(0.12, 1.2, 0.12), FRAME)          # center window post
		_box(st, Vector3(0, 2.75, cab_front + 2.45), Vector3(3.0, 2.65, 0.1), interior)       # rear wall
		_box(st, Vector3(0, 4.12, cz), Vector3(3.05, 0.12, 2.6), interior)                    # roof
		_box(st, Vector3(0.65, 2.75, cab_front + 0.45), Vector3(1.1, 0.25, 0.5), FRAME)       # control stand
	else:
		_box(st, Vector3(0, 2.75, cab_front + 1.25), Vector3(3.0, 2.65, 2.5), BODY)              # cab
		_box(st, Vector3(0, 4.12, cab_front + 1.25), Vector3(3.05, 0.1, 2.6), BODY.darkened(0.2))  # cab roof
		_box(st, Vector3(0, 3.35, cab_front - 0.01), Vector3(2.6, 0.75, 0.04), WINDOW)           # front windows
		for side in [-1.0, 1.0]:
			_box(st, Vector3(side * 1.51, 3.35, cab_front + 1.25), Vector3(0.04, 0.75, 1.6), WINDOW)   # side windows
	var long_start := cab_front + 2.5
	var long_len := half - 0.4 - long_start
	_box(st, Vector3(0, 2.35, long_start + long_len / 2.0), Vector3(2.1, 1.85, long_len), BODY)  # long hood
	_box(st, Vector3(0, 1.48, 0), Vector3(3.07, 0.06, length - 0.4), ACCENT.darkened(0.3))    # stripe
	for side in [-1.0, 1.0]:                                                                   # handrails
		_box(st, Vector3(side * 1.48, 2.3, long_start + long_len / 2.0), Vector3(0.04, 0.04, long_len), FRAME)
	_box(st, Vector3(0, 3.4, long_start + 1.8), Vector3(0.5, 0.25, 0.5), FRAME)               # exhaust stack
	return st.commit()


## Pressure tank car.
static func tank_car(length := 15.0) -> ArrayMesh:
	var st := _begin()
	_trucks(st, length, 2.0)
	_box(st, Vector3(0, 1.15, 0), Vector3(1.0, 0.3, length - 0.6), FRAME)                    # center sill
	_box(st, Vector3(0, 1.15, -length / 2 + 0.6), Vector3(3.0, 0.3, 1.0), FRAME)             # end platforms
	_box(st, Vector3(0, 1.15, length / 2 - 0.6), Vector3(3.0, 0.3, 1.0), FRAME)
	_cylinder_z(st, Vector3(0, 2.6, 0), 1.45, length - 1.8, Color("202224"), 20)             # tank
	_box(st, Vector3(0, 4.15, 0), Vector3(1.2, 0.3, 1.2), Color("2a2c2e"))                    # top fittings
	_box(st, Vector3(0, 2.6, 0), Vector3(2.94, 0.35, 0.8), ACCENT.darkened(0.35))             # placard band
	return st.commit()


static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _trucks(st: SurfaceTool, length: float, from_end: float) -> void:
	for z in [-length / 2 + from_end, length / 2 - from_end]:
		_box(st, Vector3(0, 0.62, z), Vector3(2.5, 0.45, 2.9), TRUCK)
		for dz in [-0.95, 0.95]:
			for side in [-0.72, 0.72]:
				_cylinder_x(st, Vector3(side, 0.48, z + dz), 0.48, 0.14, Color("3a3633"), 12)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(v)


static func _box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var h := size / 2.0
	var p := func(x, y, z) -> Vector3: return center + Vector3(x * h.x, y * h.y, z * h.z)
	_quad(st, p.call(-1, 1, -1), p.call(1, 1, -1), p.call(1, 1, 1), p.call(-1, 1, 1), Vector3.UP, col)
	_quad(st, p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, -1, -1), p.call(-1, -1, -1), Vector3.DOWN, col)
	_quad(st, p.call(-1, -1, -1), p.call(1, -1, -1), p.call(1, 1, -1), p.call(-1, 1, -1), Vector3.FORWARD, col)
	_quad(st, p.call(1, -1, 1), p.call(-1, -1, 1), p.call(-1, 1, 1), p.call(1, 1, 1), Vector3.BACK, col)
	_quad(st, p.call(-1, -1, 1), p.call(-1, -1, -1), p.call(-1, 1, -1), p.call(-1, 1, 1), Vector3.LEFT, col)
	_quad(st, p.call(1, -1, -1), p.call(1, -1, 1), p.call(1, 1, 1), p.call(1, 1, -1), Vector3.RIGHT, col)


static func _cylinder_z(st: SurfaceTool, center: Vector3, r: float, length: float, col: Color, seg: int) -> void:
	var z0 := center.z - length / 2.0
	var z1 := center.z + length / 2.0
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var d0 := Vector3(cos(a0), sin(a0), 0)
		var d1 := Vector3(cos(a1), sin(a1), 0)
		var c := Vector3(center.x, center.y, 0)
		_quad(st, c + d0 * r + Vector3(0, 0, z1), c + d1 * r + Vector3(0, 0, z1),
			c + d1 * r + Vector3(0, 0, z0), c + d0 * r + Vector3(0, 0, z0), ((d0 + d1) / 2.0).normalized(), col)
		for end in [[z0, Vector3.FORWARD], [z1, Vector3.BACK]]:       # rounded-ish ends
			var cap := Vector3(center.x, center.y, end[0] - 0.5 * signf(end[1].z) * -1.0)
			for v in [c + Vector3(0, 0, end[0]) + d0 * r, c + Vector3(0, 0, end[0]) + d1 * r, cap]:
				st.set_color(col)
				st.set_normal(end[1])
				st.add_vertex(v)


static func _cylinder_x(st: SurfaceTool, center: Vector3, r: float, width: float, col: Color, seg: int) -> void:
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var d0 := Vector3(0, cos(a0), sin(a0)) * r
		var d1 := Vector3(0, cos(a1), sin(a1)) * r
		var w := Vector3(width / 2.0, 0, 0)
		_quad(st, center + d0 - w, center + d1 - w, center + d1 + w, center + d0 + w, (d0 + d1).normalized(), col)
		for side in [-1.0, 1.0]:
			for v in [center + w * side, center + d0 + w * side, center + d1 + w * side]:
				st.set_color(col)
				st.set_normal(Vector3(side, 0, 0))
				st.add_vertex(v)

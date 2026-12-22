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
## Cab interior, seen from the driver's seat: weathered iron with worn, lighter edges.
const IRON := Color("3d3530")
const IRON_EDGE := Color("7a6656")
const RAIL_Y := 0.0


## Painted metal with wear and rust from CC0 scans (see vehicle.gdshader).
static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/world/shaders/vehicle.gdshader")
	m.set_shader_parameter("wear_alb", SurfaceTextures.tex("rusty_painted_metal", "diff"))
	m.set_shader_parameter("wear_nrm", SurfaceTextures.tex("rusty_painted_metal", "nor"))
	m.set_shader_parameter("rust_alb", SurfaceTextures.tex("rusty_metal_02", "diff"))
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
	if open_cab:
		# The lead unit as the driver sees it: short hood and cab frame in weathered iron.
		_iron(st, Vector3(0, 2.1, -half + 1.4), Vector3(2.0, 1.35, 2.4))                    # short hood
		var cz := cab_front + 1.25
		_iron(st, Vector3(0, 2.17, cab_front + 0.05), Vector3(3.0, 1.45, 0.1))              # front wall below windows
		for side in [-1.0, 1.0]:
			_iron(st, Vector3(side * 1.45, 2.17, cz), Vector3(0.1, 1.45, 2.5))                # side walls below windows
			_iron(st, Vector3(side * 1.42, 3.5, cab_front + 0.08), Vector3(0.16, 1.2, 0.16))  # front corner posts
			_iron(st, Vector3(side * 1.42, 3.5, cab_front + 2.42), Vector3(0.16, 1.2, 0.16))  # rear corner posts
		_iron(st, Vector3(0, 3.5, cab_front + 0.08), Vector3(0.12, 1.2, 0.12))              # center window post
		_box(st, Vector3(0, 2.75, cab_front + 2.45), Vector3(3.0, 2.65, 0.1), IRON.darkened(0.2))  # rear wall
		_box(st, Vector3(0, 4.12, cz), Vector3(3.05, 0.12, 2.6), IRON.darkened(0.25))       # roof
		_iron(st, Vector3(0.65, 2.75, cab_front + 0.45), Vector3(1.1, 0.25, 0.5))           # control stand
	else:
		_box(st, Vector3(0, 2.1, -half + 1.4), Vector3(2.0, 1.35, 2.4), BODY)                    # short hood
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


## Iron cab part with thin highlight strips on its long edges (worn paint catching light).
static func _iron(st: SurfaceTool, center: Vector3, size: Vector3) -> void:
	_box(st, center, size, IRON)
	var e := 0.018
	var h := size / 2.0
	if size.y >= size.x and size.y >= size.z:          # vertical post: highlight vertical edges
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_box(st, center + Vector3(sx * (h.x - e * 0.4), 0, sz * (h.z - e * 0.4)), Vector3(e, size.y, e), IRON_EDGE)
	else:                                               # panel: highlight the top edges
		for sz in [-1.0, 1.0]:
			_box(st, center + Vector3(0, h.y - e * 0.4, sz * (h.z - e * 0.4)), Vector3(size.x, e, e), IRON_EDGE)
		for sx in [-1.0, 1.0]:
			_box(st, center + Vector3(sx * (h.x - e * 0.4), h.y - e * 0.4, 0), Vector3(e, e, size.z), IRON_EDGE)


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

## Small narrow-gauge 2-8-0 with its tender, as one vehicle. Front toward -Z.
## open_cab builds the cab as a frame for the cab camera.
static func steam_2_8_0(length := 17.0, gauge := 0.914, open_cab := false) -> ArrayMesh:
	var st := _begin()
	var black := Color("1d1d1c")
	var smoke := Color("2b2b2a")
	var half := length / 2.0
	var wx := gauge / 2.0 + 0.06
	var front := -half
	# engine frame, pilot and cylinders
	_box(st, Vector3(0, 0.95, front + 5.0), Vector3(1.7, 0.3, 9.6), FRAME)
	_box(st, Vector3(0, 0.75, front + 0.25), Vector3(1.9, 0.5, 0.5), ACCENT.darkened(0.4))
	for side in [-1.0, 1.0]:
		_box(st, Vector3(side * 0.95, 1.0, front + 1.9), Vector3(0.45, 0.55, 0.95), smoke)
	# pilot wheels and four pairs of drivers
	for side in [-1.0, 1.0]:
		_cylinder_x(st, Vector3(side * wx, 0.32, front + 1.6), 0.32, 0.12, Color("333130"), 12)
		for z in [front + 3.4, front + 4.6, front + 5.8, front + 7.0]:
			_cylinder_x(st, Vector3(side * wx, 0.47, z), 0.47, 0.12, Color("3a2a22"), 16)
		_box(st, Vector3(side * (wx + 0.1), 0.5, front + 5.2), Vector3(0.05, 0.08, 3.8), Color("6a6560"))   # side rods
	# boiler, smokebox, stack, domes
	_cylinder_z(st, Vector3(0, 1.85, front + 5.0), 0.62, 6.4, black, 18)
	_cylinder_z(st, Vector3(0, 1.85, front + 1.35), 0.66, 0.9, smoke, 18)
	_cylinder_y(st, Vector3(0, 2.4, front + 1.4), 0.2, 0.95, smoke, 12)
	_cylinder_y(st, Vector3(0, 2.4, front + 1.4), 0.3, 0.2, smoke, 12)          # stack lip at the top
	_cylinder_y(st, Vector3(0, 2.4, front + 4.2), 0.3, 0.4, black, 12)          # steam dome
	_cylinder_y(st, Vector3(0, 2.4, front + 5.6), 0.27, 0.3, black, 12)         # sand dome
	_box(st, Vector3(0, 2.62, front + 1.05), Vector3(0.28, 0.24, 0.2), Color("d8c9a0"))   # headlight
	# cab
	var cab_front := front + 8.2
	var cab_len := 2.3
	if open_cab:
		_iron(st, Vector3(0, 1.75, cab_front + 0.05), Vector3(2.3, 1.3, 0.1))               # front wall, low
		for side in [-1.0, 1.0]:
			_iron(st, Vector3(side * 1.12, 1.75, cab_front + cab_len / 2.0), Vector3(0.08, 1.3, cab_len))
			_iron(st, Vector3(side * 1.1, 2.85, cab_front + 0.06), Vector3(0.12, 0.95, 0.12))
			_iron(st, Vector3(side * 1.1, 2.85, cab_front + cab_len - 0.06), Vector3(0.12, 0.95, 0.12))
		_box(st, Vector3(0, 3.38, cab_front + cab_len / 2.0), Vector3(2.5, 0.1, cab_len + 0.3), IRON.darkened(0.25))
		_iron(st, Vector3(0, 2.0, cab_front + 0.35), Vector3(1.3, 0.9, 0.5))                 # backhead
		_box(st, Vector3(0.45, 2.55, cab_front + 0.2), Vector3(0.22, 0.22, 0.08), Color("c8b27a"))  # gauge
	else:
		_box(st, Vector3(0, 2.25, cab_front + cab_len / 2.0), Vector3(2.3, 2.3, cab_len), black)
		_box(st, Vector3(0, 3.42, cab_front + cab_len / 2.0), Vector3(2.5, 0.1, cab_len + 0.3), Color("2a2622"))
		for side in [-1.0, 1.0]:
			_box(st, Vector3(side * 1.16, 2.75, cab_front + cab_len / 2.0), Vector3(0.03, 0.6, 0.9), WINDOW)
	# tender
	var tz := cab_front + cab_len + 0.6
	var tlen := (front + length - 0.2) - tz
	_box(st, Vector3(0, 0.95, tz + tlen / 2.0), Vector3(1.9, 0.3, tlen), FRAME)
	_box(st, Vector3(0, 1.8, tz + tlen / 2.0), Vector3(2.1, 1.4, tlen), black)
	_box(st, Vector3(0, 2.6, tz + 1.0), Vector3(1.8, 0.35, 1.6), Color("101010"))   # coal
	for z in [tz + 1.0, tz + tlen - 1.0]:
		_box(st, Vector3(0, 0.55, z), Vector3(1.6, 0.4, 1.6), TRUCK)
		for dz in [-0.5, 0.5]:
			for side in [-1.0, 1.0]:
				_cylinder_x(st, Vector3(side * wx, 0.3, z + dz), 0.3, 0.1, Color("333130"), 10)
	_box(st, Vector3(0, 1.3, tz + tlen / 2.0), Vector3(2.12, 0.08, tlen), ACCENT.darkened(0.45))
	return st.commit()


## Narrow-gauge ore car (gondola) with a heaped load.
static func ore_car(length := 8.0, gauge := 0.914) -> ArrayMesh:
	var st := _begin()
	var wood := Color("5a4632")
	var wx := gauge / 2.0 + 0.05
	_box(st, Vector3(0, 0.85, 0), Vector3(1.9, 0.25, length - 0.3), FRAME)
	_box(st, Vector3(0, 1.0, 0), Vector3(2.1, 0.1, length - 0.4), wood)
	for side in [-1.0, 1.0]:
		_box(st, Vector3(side * 1.03, 1.45, 0), Vector3(0.08, 0.9, length - 0.4), wood)
	for e in [-1.0, 1.0]:
		_box(st, Vector3(0, 1.45, e * (length / 2.0 - 0.24)), Vector3(2.1, 0.9, 0.08), wood)
	_box(st, Vector3(0, 1.75, 0), Vector3(1.9, 0.4, length - 0.8), Color("6e5a48"))     # ore
	for z in [-length / 2 + 1.3, length / 2 - 1.3]:
		_box(st, Vector3(0, 0.5, z), Vector3(1.4, 0.35, 1.4), TRUCK)
		for dz in [-0.45, 0.45]:
			for side in [-1.0, 1.0]:
				_cylinder_x(st, Vector3(side * wx, 0.28, z + dz), 0.28, 0.1, Color("333130"), 10)
	return st.commit()


static func _cylinder_y(st: SurfaceTool, base: Vector3, r: float, h: float, col: Color, seg: int) -> void:
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var d0 := Vector3(cos(a0), 0, sin(a0)) * r
		var d1 := Vector3(cos(a1), 0, sin(a1)) * r
		var up := Vector3(0, h, 0)
		_quad(st, base + d0, base + d1, base + d1 + up, base + d0 + up, (d0 + d1).normalized(), col)
		for v in [base + up, base + d1 + up, base + d0 + up]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(v)


## Tiny 0-4-0 tank engine for 20-inch "baby gauge": boiler, saddle tank, open cab.
static func steam_tank_0_4_0(length := 5.0, gauge := 0.508, open_cab := false) -> ArrayMesh:
	var st := _begin()
	var black := Color("1d1d1c")
	var wx := gauge / 2.0 + 0.05
	var front := -length / 2.0
	_box(st, Vector3(0, 0.55, 0), Vector3(1.05, 0.22, length - 0.2), FRAME)
	_box(st, Vector3(0, 0.5, front + 0.15), Vector3(1.15, 0.3, 0.25), ACCENT.darkened(0.4))
	for side in [-1.0, 1.0]:
		for z in [front + 1.4, front + 2.6]:
			_cylinder_x(st, Vector3(side * wx, 0.3, z), 0.3, 0.08, Color("3a2a22"), 14)
		_box(st, Vector3(side * 0.55, 0.62, front + 0.75), Vector3(0.22, 0.3, 0.55), Color("2b2b2a"))
	_cylinder_z(st, Vector3(0, 1.05, front + 1.75), 0.36, 2.6, black, 14)
	_cylinder_z(st, Vector3(0, 1.05, front + 0.4), 0.38, 0.4, Color("2b2b2a"), 14)
	if open_cab:
		_iron(st, Vector3(0, 1.3, front + 1.9), Vector3(0.95, 0.45, 1.9))                    # saddle tank, seen from the cab
	else:
		_box(st, Vector3(0, 1.3, front + 1.9), Vector3(0.95, 0.45, 1.9), Color("2a2f2a"))   # saddle tank
	_cylinder_y(st, Vector3(0, 1.4, front + 0.45), 0.12, 0.75, Color("2b2b2a"), 10)       # stack
	_cylinder_y(st, Vector3(0, 1.55, front + 2.3), 0.15, 0.2, black, 10)                  # dome
	var cab_front := front + 3.15
	var cab_len := length - 3.35
	if open_cab:
		_iron(st, Vector3(0, 0.95, cab_front + 0.03), Vector3(1.2, 0.6, 0.06))
		for side in [-1.0, 1.0]:
			_iron(st, Vector3(side * 0.58, 0.95, cab_front + cab_len / 2.0), Vector3(0.05, 0.6, cab_len))
			for z in [cab_front + 0.04, cab_front + cab_len - 0.04]:
				_iron(st, Vector3(side * 0.57, 1.8, z), Vector3(0.07, 1.1, 0.07))
		_box(st, Vector3(0, 2.38, cab_front + cab_len / 2.0), Vector3(1.35, 0.06, cab_len + 0.2), IRON.darkened(0.25))
		_iron(st, Vector3(0, 1.0, cab_front + 0.2), Vector3(0.6, 0.5, 0.3))
	else:
		_box(st, Vector3(0, 1.5, cab_front + cab_len / 2.0), Vector3(1.2, 1.7, cab_len), black)
		_box(st, Vector3(0, 2.38, cab_front + cab_len / 2.0), Vector3(1.35, 0.06, cab_len + 0.2), Color("2a2622"))
	_box(st, Vector3(0, 0.75, 0), Vector3(1.07, 0.05, length - 0.4), ACCENT.darkened(0.45))
	return st.commit()


## Small empty ore car for the baby gauge.
static func ore_car_empty(length := 3.5, gauge := 0.508) -> ArrayMesh:
	var st := _begin()
	var wood := Color("5a4632")
	var wx := gauge / 2.0 + 0.04
	_box(st, Vector3(0, 0.45, 0), Vector3(0.9, 0.12, length - 0.2), FRAME)
	_box(st, Vector3(0, 0.55, 0), Vector3(1.1, 0.06, length - 0.3), wood)
	for side in [-1.0, 1.0]:
		_box(st, Vector3(side * 0.53, 0.8, 0), Vector3(0.05, 0.5, length - 0.3), wood)
	for e in [-1.0, 1.0]:
		_box(st, Vector3(0, 0.8, e * (length / 2.0 - 0.17)), Vector3(1.1, 0.5, 0.05), wood)
	for z in [-length / 2 + 0.6, length / 2 - 0.6]:
		for side in [-1.0, 1.0]:
			_cylinder_x(st, Vector3(side * wx, 0.2, z), 0.2, 0.07, Color("333130"), 10)
	return st.commit()

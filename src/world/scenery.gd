class_name Scenery
extends Node3D
## Buildings from data/scenery/<id>.json, extruded from their footprints and set
## on the terrain. Merged into one mesh per grid cell to keep draw calls low.

const CELL_M := 1250.0
## Southwestern poster palette, kept mid-value so warm sun and haze don't wash it out.
## Walls: stucco and adobe in terracotta, sand, tan and dusty sage.
const WALLS := [Color("b37658"), Color("c39a70"), Color("a5876b"), Color("94654f"), Color("b59d80"), Color("8c8771")]
## Roofs: rust red, weathered iron, dark slate, sage-green metal.
const ROOFS := [Color("6e3b2a"), Color("4a4441"), Color("3f4447"), Color("66694f"), Color("7d4a33")]
## Mine and plant buildings: rusted corrugated metal.
const METALS := [Color("7d6250"), Color("6f5a4c"), Color("86705c")]
const METAL_ROOFS := [Color("4a4441"), Color("5e3a2c")]
const BASE_SHADE := 0.38      ## walls darken toward the ground, so buildings sit on the land


static func validate(d: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	for key in ["id", "route", "sources", "needs_check", "buildings"]:
		if not d.has(key):
			errors.append("missing '%s'" % key)
	if d.has("buildings"):
		for b in d["buildings"]:
			if not (b.has("pts") and b.has("height_m")) or b["pts"].size() < 3 or float(b["height_m"]) <= 0.0:
				errors.append("building %s needs 3+ points and a positive height" % b.get("osm_id", "?"))
				break
	return errors


func build(data: Dictionary, ground: HeightField) -> void:
	for c in get_children():
		c.queue_free()
	var cells := {}
	for b in data["buildings"]:
		var poly := PackedVector2Array()
		for p in b["pts"]:
			poly.append(Vector2(p[0], p[1]))
		var key := Vector2i(floori(poly[0].x / CELL_M), floori(poly[0].y / CELL_M))
		if not cells.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			cells[key] = st
		_add_building(cells[key], poly, float(b["height_m"]), str(b.get("kind", "yes")), int(b.get("osm_id", 0)), ground, _cell_origin(key))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/world/shaders/building.gdshader")
	for slot in [["stucco", "beige_wall_001"], ["metal", "corrugated_iron_02"], ["rust", "rusty_corrugated_iron"]]:
		mat.set_shader_parameter(slot[0] + "_alb", SurfaceTextures.tex(slot[1], "diff"))
		mat.set_shader_parameter(slot[0] + "_nrm", SurfaceTextures.tex(slot[1], "nor"))
	for key in cells:
		var mi := MeshInstance3D.new()
		mi.mesh = cells[key].commit()
		mi.material_override = mat
		mi.visibility_range_end = 4500.0
		mi.position = _cell_origin(key)     # view distance is measured from here
		add_child(mi)


static func _cell_origin(key: Vector2i) -> Vector3:
	return Vector3((key.x + 0.5) * CELL_M, 0.0, (key.y + 0.5) * CELL_M)


static func _add_building(st: SurfaceTool, poly: PackedVector2Array, height: float, kind: String, seed: int, ground: HeightField, origin: Vector3) -> void:
	var lo := INF
	var hi := -INF
	for p in poly:
		var g := ground.height_at(p.x, p.y)
		lo = minf(lo, g)
		hi = maxf(hi, g)
	var base := lo - 0.5                    # sink slightly so sloped ground doesn't show a gap
	var top := hi + height
	var industrial := kind in ["industrial", "storage_tank"] or _area(poly) > 1500.0
	var wall: Color = METALS[seed % METALS.size()] if industrial else WALLS[seed % WALLS.size()]
	var roof: Color = METAL_ROOFS[(seed / 7) % METAL_ROOFS.size()] if industrial else ROOFS[(seed / 7) % ROOFS.size()]
	# Alpha tells the shader which texture to use: stucco (1) or corrugated iron (0.5).
	wall.a = 0.5 if industrial else 1.0
	roof.a = wall.a
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var n := Vector3(b.y - a.y, 0, -(b.x - a.x)).normalized()
		var shade := wall.darkened(0.08 * absf(n.x))       # slight variation by facing
		var foot := shade.darkened(BASE_SHADE)
		for v in [Vector3(a.x, base, a.y), Vector3(b.x, base, b.y), Vector3(b.x, top, b.y),
				Vector3(a.x, base, a.y), Vector3(b.x, top, b.y), Vector3(a.x, top, a.y)]:
			st.set_color(foot if v.y == base else shade)
			st.set_normal(n)
			st.add_vertex(v - origin)
	var tris := Geometry2D.triangulate_polygon(poly)
	for i in tris:
		st.set_color(roof)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(poly[i].x, top, poly[i].y) - origin)


static func _area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		s += a.x * b.y - b.x * a.y
	return absf(s) * 0.5

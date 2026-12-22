class_name Terrain
extends Node3D
## Real terrain from data/terrain/<id>.json: a USGS heightmap displaced in a
## shader, draped with aerial imagery. Built from a grid of chunks; each chunk
## swaps between three meshes by distance: one vertex per height sample close
## to the camera (detail), about 10 m spacing (near), and coarse (far).

@export var chunks_per_side := 16
@export var near_subdiv := 63
@export var far_subdiv := 15
@export var lod_distance := 1600.0
@export var detail_distance := 900.0
const MAX_DETAIL_SUBDIV := 255

var info: Dictionary = {}
var _near: Array = []
var _far: Array = []
var _detail: Array = []
var ground: HeightField          ## CPU heights, for placing scenery


func build(p_info: Dictionary, use_aerial := true) -> void:
	info = p_info
	for c in get_children():
		c.queue_free()
	var size_m := float(info["size_m"])
	var samples := int(info["samples"])
	ground = HeightField.from_info(info)
	var bytes := ground.bytes()
	if bytes.size() != samples * samples * 2:
		push_error("Heightmap %s has %d bytes, expected %d" % [info["heightmap"], bytes.size(), samples * samples * 2])
		return
	var himg := Image.create_from_data(samples, samples, false, Image.FORMAT_RG8, bytes)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/world/shaders/terrain.gdshader")
	mat.set_shader_parameter("heightmap", ImageTexture.create_from_image(himg))
	mat.set_shader_parameter("aerial", load(info["aerial"]))
	mat.set_shader_parameter("detail", _detail_texture())
	SurfaceTextures.apply_terrain(mat)
	mat.set_shader_parameter("use_aerial", use_aerial)
	mat.set_shader_parameter("size_m", size_m)
	mat.set_shader_parameter("samples", float(samples))
	mat.set_shader_parameter("h_min", float(info["height_min_m"]))
	mat.set_shader_parameter("h_max", float(info["height_max_m"]))

	var chunk := size_m / chunks_per_side
	var near := _grid(chunk, near_subdiv)
	# Close up, one vertex per height sample (2.5 m or finer on rebuilt routes).
	var detail_subdiv := clampi(roundi(chunk / (size_m / samples)) - 1, near_subdiv, MAX_DETAIL_SUBDIV)
	var detail: PlaneMesh = _grid(chunk, detail_subdiv) if detail_subdiv > near_subdiv * 1.5 else null
	var far := _grid(chunk, far_subdiv)
	var h0 := float(info["height_min_m"])
	var h1 := float(info["height_max_m"])
	var aabb := AABB(Vector3(-chunk / 2, h0 - 1.0, -chunk / 2), Vector3(chunk, h1 - h0 + 2.0, chunk))
	for j in chunks_per_side:
		for i in chunks_per_side:
			var pos := Vector3(-size_m / 2 + (i + 0.5) * chunk, 0, -size_m / 2 + (j + 0.5) * chunk)
			if detail:
				_detail.append(_add_chunk(detail, mat, pos, aabb, 0.0, detail_distance))
			_near.append(_add_chunk(near, mat, pos, aabb, detail_distance if detail else 0.0, lod_distance))
			_far.append(_add_chunk(far, mat, pos, aabb, lod_distance, 0.0))


## Distance at which chunks switch to the coarse mesh (quality presets).
## Distance at which chunks switch from the per-sample mesh to the near mesh; 0 turns it off.
func set_detail_distance(m: float) -> void:
	detail_distance = m
	for mi in _detail:
		mi.visibility_range_end = m
		mi.visible = m > 0.0
	for mi in _near:
		mi.visibility_range_begin = m if not _detail.is_empty() else 0.0


func set_lod_distance(m: float) -> void:
	lod_distance = m
	for mi in _near:
		mi.visibility_range_end = m
	for mi in _far:
		mi.visibility_range_begin = m


func _add_chunk(mesh: Mesh, mat: Material, pos: Vector3, aabb: AABB, begin: float, end: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.custom_aabb = aabb
	mi.visibility_range_begin = begin
	mi.visibility_range_end = end
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Cliffs and ridges cast shadows on the Ultra preset.
func set_cast_shadows(on: bool) -> void:
	for mi in _detail + _near + _far:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _grid(size: float, subdiv: int) -> PlaneMesh:
	var m := PlaneMesh.new()
	m.size = Vector2(size, size)
	m.subdivide_width = subdiv
	m.subdivide_depth = subdiv
	return m


func _detail_texture() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = noise
	return tex

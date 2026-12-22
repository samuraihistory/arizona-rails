class_name SurfaceTextures
extends RefCounted
## CC0 photo-scanned textures (Poly Haven, see assets/ATTRIBUTION.md) and the
## materials built from them. Loaded once and shared.

const DIR := "res://assets/textures"

static var _cache := {}


static func tex(id: String, kind: String) -> Texture2D:
	var key := id + kind
	if not _cache.has(key):
		var res := "2k" if id in ["cliff_side", "rock_face", "dry_ground_rocks", "red_laterite_soil_stones", "gravelly_sand"] else "1k"
		_cache[key] = load("%s/%s/%s_%s_%s.jpg" % [DIR, id, id, kind, res])
	return _cache[key]


## Terrain shader texture slots.
static func apply_terrain(mat: ShaderMaterial) -> void:
	for slot in [["rock_a", "cliff_side"], ["rock_b", "rock_face"], ["ground", "dry_ground_rocks"],
			["soil", "red_laterite_soil_stones"], ["sand", "gravelly_sand"]]:
		mat.set_shader_parameter(slot[0] + "_alb", tex(slot[1], "diff"))
		mat.set_shader_parameter(slot[0] + "_nrm", tex(slot[1], "nor"))


## A triplanar PBR material (no UVs or tangents needed). Vertex colors, if
## used, multiply the texture; desaturate keeps only its light and dark.
static func triplanar(id: String, tile_m: float, tint := Color.WHITE, metallic := 0.0,
		use_vertex_color := false, desaturate := 0.0, object_space := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/world/shaders/surface_triplanar.gdshader")
	m.set_shader_parameter("alb", tex(id, "diff"))
	m.set_shader_parameter("nrm", tex(id, "nor"))
	m.set_shader_parameter("rough", tex(id, "rough"))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("tile_m", tile_m)
	m.set_shader_parameter("metallic", metallic)
	m.set_shader_parameter("use_vertex_color", use_vertex_color)
	m.set_shader_parameter("desaturate", desaturate)
	m.set_shader_parameter("object_space", object_space)
	return m

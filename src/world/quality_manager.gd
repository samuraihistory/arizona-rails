class_name QualityManager
extends Node
## Applies a graphics preset. "ultra" is the full look: long-range soft
## shadows (terrain included), ambient occlusion and indirect light, bloom,
## volumetric haze. "high" keeps shadows and drops the screen-space effects;
## "low" is for older computers. The browser build runs the Compatibility
## renderer, which ignores the effects it can't draw.

const PRESETS := {
	"ultra": {"render_scale": 1.0, "msaa": Viewport.MSAA_4X, "shadows": true, "shadow_m": 1500.0,
		"terrain_shadows": true, "terrain_detail_m": 1100.0, "terrain_lod_m": 2500.0, "far_m": 15000.0, "scenery_m": 9000.0,
		"ssao": true, "ssil": true, "glow": true, "volumetric": true},
	"high": {"render_scale": 1.0, "msaa": Viewport.MSAA_2X, "shadows": true, "shadow_m": 600.0,
		"terrain_shadows": true, "terrain_detail_m": 600.0, "terrain_lod_m": 1800.0, "far_m": 11000.0, "scenery_m": 6000.0,
		"ssao": true, "ssil": false, "glow": true, "volumetric": false},
	"low": {"render_scale": 0.75, "msaa": Viewport.MSAA_DISABLED, "shadows": false, "shadow_m": 200.0,
		"terrain_shadows": false, "terrain_detail_m": 0.0, "terrain_lod_m": 900.0, "far_m": 5000.0, "scenery_m": 2000.0,
		"ssao": false, "ssil": false, "glow": false, "volumetric": false},
}

signal applied(preset: String)

var main: Node
var current := ""


func start(setting: String) -> void:
	apply(setting if PRESETS.has(setting) else "ultra")


func apply(preset: String) -> void:
	var p: Dictionary = PRESETS[preset]
	current = preset
	var vp := get_viewport()
	vp.scaling_3d_scale = p["render_scale"]
	vp.msaa_3d = p["msaa"]
	var sun: DirectionalLight3D = main.get_node("World/Sun")
	sun.shadow_enabled = p["shadows"]
	sun.directional_shadow_max_distance = p["shadow_m"]
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.light_angular_distance = 0.6          # soft shadow edges, like a real sun
	for cam in main.get_tree().get_nodes_in_group("game_cameras"):
		cam.far = p["far_m"]
	var env: Environment = main.get_node("World/Environment").environment
	# Haze thickens toward the far plane, so the edge of the world fades out.
	env.fog_depth_end = p["far_m"] * 0.92
	env.fog_depth_begin = p["far_m"] * 0.08
	env.ssao_enabled = p["ssao"]
	env.ssao_radius = 2.0
	env.ssao_intensity = 1.6
	env.ssil_enabled = p["ssil"]
	env.ssil_radius = 6.0
	env.glow_enabled = p["glow"]
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.2
	env.volumetric_fog_enabled = p["volumetric"]
	env.volumetric_fog_density = 0.0025
	env.volumetric_fog_albedo = Color(0.95, 0.82, 0.68)
	env.volumetric_fog_anisotropy = 0.6        # forward scattering: glow around the sun
	env.volumetric_fog_length = 400.0
	env.volumetric_fog_sky_affect = 0.0
	var terrain: Terrain = main.get_node("World/Terrain")
	terrain.set_lod_distance(p["terrain_lod_m"])
	terrain.set_detail_distance(p["terrain_detail_m"])
	terrain.set_cast_shadows(p["terrain_shadows"])
	var scenery: Node3D = main.get_node("World/Scenery")
	for mi in scenery.get_children():
		if mi is GeometryInstance3D:
			mi.visibility_range_end = p["scenery_m"]
	applied.emit(preset)

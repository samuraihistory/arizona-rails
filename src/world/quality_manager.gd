class_name QualityManager
extends Node
## Applies a graphics preset. "auto" (the default) starts on High, measures
## the frame rate once the world has settled, and moves to Low below 30 fps or
## to Ultra above 55. Ultra: soft long-range shadows, terrain shadows, SSAO,
## bloom, close-range lidar terrain. High: shorter shadows, no SSAO. Low: no
## shadows, lower render scale, shorter view and scatter distances. The
## browser build runs the Compatibility renderer, which skips what it can't draw.

const PRESETS := {
	"ultra": {"render_scale": 1.0, "msaa": Viewport.MSAA_2X, "fxaa": false, "shadows": true, "shadow_m": 900.0,
		"splits": 4, "terrain_shadows": true, "terrain_detail_m": 900.0, "terrain_lod_m": 2400.0, "far_m": 12000.0,
		"scenery_m": 7000.0, "scatter": 1.0, "ssao": true, "glow": true},
	"high": {"render_scale": 1.0, "msaa": Viewport.MSAA_DISABLED, "fxaa": true, "shadows": true, "shadow_m": 350.0,
		"splits": 2, "terrain_shadows": false, "terrain_detail_m": 450.0, "terrain_lod_m": 1800.0, "far_m": 9000.0,
		"scenery_m": 5000.0, "scatter": 0.7, "ssao": false, "glow": true},
	"low": {"render_scale": 0.7, "msaa": Viewport.MSAA_DISABLED, "fxaa": true, "shadows": false, "shadow_m": 150.0,
		"splits": 1, "terrain_shadows": false, "terrain_detail_m": 0.0, "terrain_lod_m": 1000.0, "far_m": 5000.0,
		"scenery_m": 2500.0, "scatter": 0.4, "ssao": false, "glow": false},
}
const AUTO_SETTLE_S := 4.0
const AUTO_SAMPLE_S := 5.0
const AUTO_LOW_FPS := 30.0
const AUTO_HIGH_FPS := 55.0

signal applied(preset: String)

var main: Node
var current := ""
var _auto := false
var _t := 0.0
var _frames := 0
var _scatter_ranges := {}     ## original view ranges of scattered items


## What Auto should switch to after measuring avg_fps on `from`.
static func auto_choice(from: String, avg_fps: float) -> String:
	if avg_fps < AUTO_LOW_FPS:
		return "high" if from == "ultra" else "low"
	if avg_fps > AUTO_HIGH_FPS and from == "high":
		return "ultra"
	return from


func start(setting: String) -> void:
	_auto = setting == "auto" or not PRESETS.has(setting)
	apply("high" if _auto else setting)


func apply(preset: String) -> void:
	var p: Dictionary = PRESETS[preset]
	current = preset
	var vp := get_viewport()
	vp.scaling_3d_scale = p["render_scale"]
	vp.msaa_3d = p["msaa"]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if p["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED
	var sun: DirectionalLight3D = main.get_node("World/Sun")
	sun.shadow_enabled = p["shadows"]
	sun.directional_shadow_max_distance = p["shadow_m"]
	sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][p["splits"] - 1]
	sun.light_angular_distance = 0.6          # soft shadow edges, like a real sun
	for cam in main.get_tree().get_nodes_in_group("game_cameras"):
		cam.far = p["far_m"]
	var env: Environment = main.get_node("World/Environment").environment
	# Haze thickens toward the far plane, so the edge of the world fades out.
	env.fog_depth_end = p["far_m"] * 0.92
	env.fog_depth_begin = p["far_m"] * 0.06
	env.ssao_enabled = p["ssao"]
	env.ssao_radius = 2.0
	env.ssao_intensity = 1.4
	env.ssil_enabled = false
	env.volumetric_fog_enabled = false
	env.glow_enabled = p["glow"]
	env.glow_intensity = 0.45
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.1
	var terrain: Terrain = main.get_node("World/Terrain")
	terrain.set_lod_distance(p["terrain_lod_m"])
	terrain.set_detail_distance(p["terrain_detail_m"])
	terrain.set_cast_shadows(p["terrain_shadows"])
	var scenery: Node3D = main.get_node("World/Scenery")
	for mi in scenery.get_children():
		if mi is GeometryInstance3D:
			mi.visibility_range_end = p["scenery_m"]
	var veg = main.get_node_or_null("World/Vegetation")
	if veg:
		for mi in veg.get_children():
			if mi is GeometryInstance3D:
				if not _scatter_ranges.has(mi):
					_scatter_ranges[mi] = [mi.visibility_range_begin, mi.visibility_range_end]
				var r: Array = _scatter_ranges[mi]
				mi.visibility_range_begin = r[0] * p["scatter"]
				mi.visibility_range_end = r[1] * p["scatter"]
				if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if p["shadows"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	print("graphics preset: ", preset)
	applied.emit(preset)


func _process(delta: float) -> void:
	if not _auto:
		return
	_t += delta
	if _t < AUTO_SETTLE_S:
		return
	_frames += 1
	if _t >= AUTO_SETTLE_S + AUTO_SAMPLE_S:
		var fps := _frames / (_t - AUTO_SETTLE_S)
		var next := auto_choice(current, fps)
		print("auto graphics: %.0f fps on %s -> %s" % [fps, current, next])
		_t = 0.0
		_frames = 0
		if next != current:
			apply(next)
			# One more check after stepping up, in case Ultra is too much.
			_auto = next == "ultra"
			if next == "ultra":
				return
		_auto = false

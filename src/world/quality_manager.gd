class_name QualityManager
extends Node
## Applies a graphics preset. "chromebook" trades sharpness and distance for
## speed on integrated graphics; "desktop" turns on shadows and antialiasing.
## "auto" starts at desktop and drops to chromebook if the frame rate stays low.

const PRESETS := {
	"chromebook": {"render_scale": 0.75, "msaa": Viewport.MSAA_DISABLED, "shadows": false,
		"terrain_lod_m": 900.0, "far_m": 5000.0, "scenery_m": 2000.0},
	"desktop": {"render_scale": 1.0, "msaa": Viewport.MSAA_2X, "shadows": true,
		"terrain_lod_m": 1600.0, "far_m": 9000.0, "scenery_m": 4500.0},
}
const AUTO_SAMPLE_S := 4.0
const AUTO_MIN_FPS := 45.0

signal applied(preset: String)

var main: Node
var current := ""
var _auto := false
var _sample_t := 0.0
var _frames := 0


## Preset that "auto" should settle on, given a measured average frame rate.
static func auto_choice(avg_fps: float) -> String:
	return "chromebook" if avg_fps < AUTO_MIN_FPS else "desktop"


func start(setting: String) -> void:
	_auto = setting == "auto"
	apply("desktop" if _auto else setting)


func apply(preset: String) -> void:
	var p: Dictionary = PRESETS[preset]
	current = preset
	var vp := get_viewport()
	vp.scaling_3d_scale = p["render_scale"]
	vp.msaa_3d = p["msaa"]
	var sun: DirectionalLight3D = main.get_node("World/Sun")
	sun.shadow_enabled = p["shadows"]
	for cam in main.get_tree().get_nodes_in_group("game_cameras"):
		cam.far = p["far_m"]
	# Haze thickens toward the far plane, so the edge of the world fades out.
	var env: Environment = main.get_node("World/Environment").environment
	env.fog_depth_end = p["far_m"] * 0.92
	env.fog_depth_begin = p["far_m"] * 0.08
	var terrain: Terrain = main.get_node("World/Terrain")
	terrain.set_lod_distance(p["terrain_lod_m"])
	var scenery: Node3D = main.get_node("World/Scenery")
	for mi in scenery.get_children():
		if mi is GeometryInstance3D:
			mi.visibility_range_end = p["scenery_m"]
	applied.emit(preset)


func _process(delta: float) -> void:
	if not _auto:
		return
	_sample_t += delta
	_frames += 1
	if _sample_t >= AUTO_SAMPLE_S:
		var avg := _frames / _sample_t
		_auto = false
		var choice := auto_choice(avg)
		if choice != current:
			apply(choice)

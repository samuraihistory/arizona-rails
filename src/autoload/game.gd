extends Node
## Global state and loaded content. Content is read from JSON under res://data/.

signal route_loaded(route: Dictionary)

const DATA_DIR := "res://data"

## Keyboard controls. Arrow keys or W/S move the one-handle controller.
const KEYS := {
	"handle_up": [KEY_UP, KEY_W],        # toward power (B8 → … → N → P5)
	"handle_down": [KEY_DOWN, KEY_S],    # toward brake
	"emergency": [KEY_SPACE],
	"neutral": [KEY_N],
	"reverser_forward": [KEY_E],
	"reverser_back": [KEY_Q],
	"toggle_camera": [KEY_C],
	"autopilot": [KEY_P],
}

var current_route: Dictionary = {}
var current_terrain: Dictionary = {}


func _ready() -> void:
	for action in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)


func load_json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Cannot open %s" % path)
		return null
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed == null:
		push_error("Invalid JSON in %s" % path)
	return parsed


func load_route(id: String) -> Dictionary:
	var route = load_json("%s/routes/%s.json" % [DATA_DIR, id])
	if typeof(route) != TYPE_DICTIONARY:
		return {}
	var errors := RouteBuilder.validate(route)
	if not errors.is_empty():
		push_error("Route %s: %s" % [id, ", ".join(errors)])
		return {}
	current_route = route
	route_loaded.emit(route)
	return route


func load_terrain(id: String) -> Dictionary:
	var d = load_json("%s/terrain/%s.json" % [DATA_DIR, id])
	if typeof(d) != TYPE_DICTIONARY:
		return {}
	var errors := TerrainInfo.validate(d)
	if not errors.is_empty():
		push_error("Terrain %s: %s" % [id, ", ".join(errors)])
		return {}
	current_terrain = d
	return d


func load_timetable(id: String) -> Timetable:
	var d = load_json("%s/timetables/%s.json" % [DATA_DIR, id])
	if typeof(d) != TYPE_DICTIONARY:
		return null
	var errors := Timetable.validate(d)
	if not errors.is_empty():
		push_error("Timetable %s: %s" % [id, ", ".join(errors)])
		return null
	return Timetable.from_dict(d)


func load_locomotive(id: String) -> LocoSpec:
	var d = load_json("%s/locomotives/%s.json" % [DATA_DIR, id])
	if typeof(d) != TYPE_DICTIONARY:
		return null
	var errors := LocoSpec.validate(d)
	if not errors.is_empty():
		push_error("Locomotive %s: %s" % [id, ", ".join(errors)])
		return null
	return LocoSpec.from_dict(d)

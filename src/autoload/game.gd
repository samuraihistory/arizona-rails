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
	"history_close": [KEY_X],
	"horn": [KEY_H],
	"music": [KEY_M],
	"menu": [KEY_ESCAPE],
	"cutoff_longer": [KEY_BRACKETLEFT],
	"cutoff_shorter": [KEY_BRACKETRIGHT],
	"fireman_toggle": [KEY_F],
	"fire_more": [KEY_T],
	"fire_less": [KEY_G],
	"injector": [KEY_I],
	"journal": [KEY_J],
	"settings": [KEY_O],
}

var current_route: Dictionary = {}
var current_terrain: Dictionary = {}
var selected_era := ""                   ## era picked on the route select screen
var discovered: Dictionary = {}          ## history entry id -> true, saved between sessions

const SAVE_PATH := "user://journal.json"
const SETTINGS_PATH := "user://settings.json"

var settings := Settings.new()


func _ready() -> void:
	for action in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	_load_journal()
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	if FileAccess.file_exists(SETTINGS_PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
		if typeof(d) == TYPE_DICTIONARY:
			settings = Settings.from_dict(d)
	apply_settings()


## Apply settings that take effect at once: volumes. (Text size is read when screens are built.)
func apply_settings() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), Settings.volume_db(settings.music_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), Settings.volume_db(settings.sfx_volume))


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings.to_dict()))


func is_discovered(id: String) -> bool:
	return discovered.has(id)


func discover(id: String) -> void:
	if discovered.has(id):
		return
	discovered[id] = true
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"discovered": discovered.keys()}))


func _load_journal() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) == TYPE_DICTIONARY:
		for id in d.get("discovered", []):
			discovered[id] = true


func load_history(ids: Array) -> Array:
	var out := []
	for id in ids:
		var d = load_json("%s/history/%s.json" % [DATA_DIR, id])
		if typeof(d) != TYPE_DICTIONARY:
			continue
		var errors := HistoryEntry.validate(d)
		if not errors.is_empty():
			push_error("History %s: %s" % [id, ", ".join(errors)])
			continue
		out.append(d)
	out.sort_custom(func(a, b): return a["trigger"]["from_s"] < b["trigger"]["from_s"])
	return out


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


## All eras as raw dictionaries, in their "order".
func list_eras() -> Array:
	var out := []
	for f in DirAccess.get_files_at("%s/eras" % DATA_DIR):
		if f.ends_with(".json"):
			var d = load_json("%s/eras/%s" % [DATA_DIR, f])
			if typeof(d) == TYPE_DICTIONARY and Era.validate(d).is_empty() and not d.get("hidden", false):
				out.append(d)
	out.sort_custom(func(a, b): return a.get("order", 0) < b.get("order", 0))
	return out


func load_era(id: String) -> Era:
	var d = load_json("%s/eras/%s.json" % [DATA_DIR, id])
	if typeof(d) != TYPE_DICTIONARY:
		return null
	var errors := Era.validate(d)
	if not errors.is_empty():
		push_error("Era %s: %s" % [id, ", ".join(errors)])
		return null
	return Era.from_dict(d)


## The era's whole train as one physics spec.
func load_train(era: Era) -> LocoSpec:
	var loco = load_json("%s/locomotives/%s.json" % [DATA_DIR, era.locomotive])
	var car = load_json("%s/rolling_stock/%s.json" % [DATA_DIR, era.car]) if era.cars > 0 else {}
	if typeof(loco) != TYPE_DICTIONARY or typeof(car) != TYPE_DICTIONARY:
		return null
	var errors := LocoSpec.validate(loco)
	if era.cars > 0:
		errors.append_array(LocoSpec.validate_car(car))
	if not errors.is_empty():
		push_error("Train for era %s: %s" % [era.id, ", ".join(errors)])
		return null
	return LocoSpec.from_consist(loco, era.units, car, era.cars)


func load_scenery(id: String) -> Dictionary:
	var d = load_json("%s/scenery/%s.json" % [DATA_DIR, id])
	if typeof(d) != TYPE_DICTIONARY:
		return {}
	var errors := Scenery.validate(d)
	if not errors.is_empty():
		push_error("Scenery %s: %s" % [id, ", ".join(errors)])
		return {}
	return d


func load_locomotive(id: String) -> LocoSpec:
	var d = load_json("%s/locomotives/%s.json" % [DATA_DIR, id])
	if typeof(d) != TYPE_DICTIONARY:
		return null
	var errors := LocoSpec.validate(d)
	if not errors.is_empty():
		push_error("Locomotive %s: %s" % [id, ", ".join(errors)])
		return null
	return LocoSpec.from_dict(d)

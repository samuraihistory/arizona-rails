extends SceneTree
## Validates every JSON file under res://data. Exit code 1 on any error.
## Usage: godot --headless --path . -s tools/validate_data.gd

var _errors := 0


func _init() -> void:
	var locos := _check_dir("res://data/locomotives", func(d): return LocoSpec.validate(d))
	var terrains := _check_dir("res://data/terrain", func(d): return TerrainInfo.validate(d))
	var routes := _check_dir("res://data/routes", func(d): return RouteBuilder.validate(d))
	var timetables := _check_dir("res://data/timetables", func(d): return Timetable.validate(d))
	var cars := _check_dir("res://data/rolling_stock", func(d): return LocoSpec.validate_car(d))
	var history := _check_dir("res://data/history", func(d): return HistoryEntry.validate(d))
	var eras := _check_dir("res://data/eras", func(d): return Era.validate(d))
	var sceneries := _check_dir("res://data/scenery", func(d): return Scenery.validate(d))
	var ids := func(dict: Dictionary) -> Array: return dict.values().map(func(x): return x.get("id"))
	for path in eras:
		var e: Dictionary = eras[path]
		for pair in [[e.get("route"), routes, "route"], [e.get("timetable"), timetables, "timetable"],
				[e.get("train", {}).get("locomotive"), locos, "locomotive"], [e.get("train", {}).get("car"), cars, "car"]]:
			if not ids.call(pair[1]).has(pair[0]):
				_fail(path, "%s '%s' not found" % [pair[2], pair[0]])
		if e.get("scenery_set", "") != "" and not ids.call(sceneries).has(e["scenery_set"]):
			_fail(path, "scenery '%s' not found" % e["scenery_set"])
		for h in e.get("history", []):
			if not ids.call(history).has(h):
				_fail(path, "history entry '%s' not found" % h)
	for path in timetables:
		var r: String = timetables[path].get("route", "")
		if not routes.values().any(func(x): return x.get("id") == r):
			_fail(path, "route '%s' not found in data/routes" % r)
	for path in routes:
		var loco: String = routes[path].get("locomotive", "")
		if loco != "" and not locos.values().any(func(l): return l.get("id") == loco):
			_fail(path, "locomotive '%s' not found in data/locomotives" % loco)
		var ter: String = routes[path].get("terrain", "")
		if ter != "" and not terrains.values().any(func(t): return t.get("id") == ter):
			_fail(path, "terrain '%s' not found in data/terrain" % ter)
	print("validate_data: %s" % ("OK" if _errors == 0 else "%d error(s)" % _errors))
	quit(1 if _errors > 0 else 0)


func _fail(path: String, msg: String) -> void:
	printerr("%s: %s" % [path, msg])
	_errors += 1


## Returns {path: parsed dict} for every valid-JSON object in the folder.
func _check_dir(dir_path: String, validator: Callable) -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at(dir_path):
		if not f.ends_with(".json"):
			continue
		var path := dir_path.path_join(f)
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(data) != TYPE_DICTIONARY:
			_fail(path, "not a JSON object")
			continue
		out[path] = data
		if data.get("id", "") != f.get_basename():
			_fail(path, "id '%s' does not match file name" % data.get("id", ""))
		for e in validator.call(data):
			_fail(path, e)
	return out

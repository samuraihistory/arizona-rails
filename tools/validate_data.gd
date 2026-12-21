extends SceneTree
## Validates every JSON file under res://data. Exit code 1 on any error.
## Usage: godot --headless --path . -s tools/validate_data.gd

var _errors := 0


func _init() -> void:
	var locos := _check_dir("res://data/locomotives", func(d): return LocoSpec.validate(d))
	var terrains := _check_dir("res://data/terrain", func(d): return TerrainInfo.validate(d))
	var routes := _check_dir("res://data/routes", func(d): return RouteBuilder.validate(d))
	var timetables := _check_dir("res://data/timetables", func(d): return Timetable.validate(d))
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

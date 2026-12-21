extends SceneTree
## Validates every JSON file under res://data. Exit code 1 on any error.
## Usage: godot --headless --path . -s tools/validate_data.gd


func _init() -> void:
	var errors := 0
	errors += _check_dir("res://data/routes", func(d): return RouteBuilder.validate(d))
	print("validate_data: %s" % ("OK" if errors == 0 else "%d error(s)" % errors))
	quit(1 if errors > 0 else 0)


func _check_dir(dir_path: String, validator: Callable) -> int:
	var errors := 0
	for f in DirAccess.get_files_at(dir_path):
		if not f.ends_with(".json"):
			continue
		var path := dir_path.path_join(f)
		var text := FileAccess.get_file_as_string(path)
		var data = JSON.parse_string(text)
		if typeof(data) != TYPE_DICTIONARY:
			printerr("%s: not a JSON object" % path)
			errors += 1
			continue
		for e in validator.call(data):
			printerr("%s: %s" % [path, e])
			errors += 1
	return errors

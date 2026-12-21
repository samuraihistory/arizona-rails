extends Node
## Global state and loaded content. Content is read from JSON under res://data/.

signal route_loaded(route: Dictionary)

const DATA_DIR := "res://data"

var current_route: Dictionary = {}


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

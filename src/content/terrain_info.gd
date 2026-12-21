class_name TerrainInfo
extends RefCounted
## Checks data/terrain/*.json, which describes a heightmap and aerial image.


static func validate(d: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	for key in ["id", "size_m", "samples", "datum_m", "height_min_m", "height_max_m", "heightmap", "aerial", "sources"]:
		if not d.has(key):
			errors.append("missing '%s'" % key)
	if not errors.is_empty():
		return errors
	if float(d["size_m"]) <= 0.0 or int(d["samples"]) < 2:
		errors.append("'size_m' and 'samples' must be positive")
	if float(d["height_max_m"]) <= float(d["height_min_m"]):
		errors.append("'height_max_m' must be above 'height_min_m'")
	if typeof(d["sources"]) != TYPE_ARRAY or d["sources"].is_empty():
		errors.append("'sources' must list at least one source")
	var n := int(d["samples"])
	if FileAccess.file_exists(d["heightmap"]):
		var f := FileAccess.open(d["heightmap"], FileAccess.READ)
		if f.get_length() != n * n * 2:
			errors.append("heightmap is %d bytes, expected %d" % [f.get_length(), n * n * 2])
	else:
		errors.append("heightmap file not found: %s" % d["heightmap"])
	if not ResourceLoader.exists(d["aerial"]):
		errors.append("aerial image not found: %s" % d["aerial"])
	return errors

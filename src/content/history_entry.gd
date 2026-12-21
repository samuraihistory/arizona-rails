class_name HistoryEntry
extends RefCounted
## Checks data/history/*.json against the project's history content rules.

const PERSPECTIVES := ["company", "workers", "community", "environment", "indigenous", "traveler"]


static func validate(d: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	for key in ["id", "title", "era", "perspective", "trigger", "text", "sources", "verified", "needs_check"]:
		if not d.has(key):
			errors.append("missing '%s'" % key)
	if not errors.is_empty():
		return errors
	if not PERSPECTIVES.has(d["perspective"]):
		errors.append("perspective must be one of %s" % ", ".join(PERSPECTIVES))
	if typeof(d["sources"]) != TYPE_ARRAY or d["sources"].is_empty():
		errors.append("needs at least one source")
	else:
		for s in d["sources"]:
			if typeof(s) != TYPE_DICTIONARY or not s.has("source"):
				errors.append("each source needs a 'source' description")
	if typeof(d["verified"]) != TYPE_BOOL:
		errors.append("'verified' must be true or false")
	if not d["verified"] and str(d["needs_check"]).strip_edges() == "":
		errors.append("unverified entries must say what needs checking")
	var t = d["trigger"]
	if typeof(t) != TYPE_DICTIONARY or not (t.has("from_s") and t.has("to_s")) or float(t["to_s"]) <= float(t["from_s"]):
		errors.append("trigger needs from_s < to_s")
	var img = d.get("image")
	if img != null:
		if typeof(img) != TYPE_DICTIONARY:
			errors.append("'image' must be null or an object")
		else:
			for key in ["path", "caption", "credit", "source_url", "rights"]:
				if not img.has(key):
					errors.append("image missing '%s'" % key)
			if img.has("path") and not ResourceLoader.exists(img["path"]):
				errors.append("image file not found: %s" % img["path"])
	if d["perspective"] in ["workers", "indigenous"] and not d.get("review_flag", false):
		errors.append("labor and Indigenous entries must set review_flag for Steven's review")
	return errors

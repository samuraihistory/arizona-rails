class_name Timetable
extends RefCounted
## Stops (with stop marks and scheduled times) and speed limits for one run.
## Read from data/timetables/*.json. Times are seconds since midnight.

const MPH_TO_MPS := 0.44704

var id := ""
var route := ""
var start_clock := 0        ## clock time when the run starts (sim time 0)
var stops: Array = []       ## [{name, s, arrive, depart}] arrive/depart may be -1
var limits: Array = []      ## [{from_s, to_s, mps}] sorted by from_s
var default_limit_mps := 0.0


static func parse_time(t: String) -> int:
	var parts := t.split(":")
	if parts.size() < 2 or parts.size() > 3:
		return -1
	for p in parts:
		if not p.is_valid_int():
			return -1
	var sec := int(parts[0]) * 3600 + int(parts[1]) * 60
	if parts.size() == 3:
		sec += int(parts[2])
	return sec


static func format_time(sec: float) -> String:
	var t := int(floor(sec))
	return "%02d:%02d:%02d" % [(t / 3600) % 24, (t / 60) % 60, t % 60]


static func validate(d: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	for key in ["id", "route", "start_clock", "default_limit_mph", "stops", "speed_limits", "placeholder", "needs_check"]:
		if not d.has(key):
			errors.append("missing '%s'" % key)
	if not errors.is_empty():
		return errors
	if parse_time(str(d["start_clock"])) < 0:
		errors.append("'start_clock' must be HH:MM or HH:MM:SS")
	var stops_in = d["stops"]
	if typeof(stops_in) != TYPE_ARRAY or stops_in.size() < 2:
		errors.append("need at least 2 stops")
		return errors
	var last_s := -1.0
	var last_t := -1
	for i in stops_in.size():
		var st: Dictionary = stops_in[i]
		for key in ["name", "s"]:
			if not st.has(key):
				errors.append("stop %d missing '%s'" % [i, key])
		if st.has("s"):
			if float(st["s"]) <= last_s:
				errors.append("stop %d is not after the previous stop" % i)
			last_s = float(st["s"])
		for key in ["arrive", "depart"]:
			if st.has(key):
				var t := parse_time(str(st[key]))
				if t < 0:
					errors.append("stop %d has a bad '%s' time" % [i, key])
				elif t < last_t:
					errors.append("stop %d '%s' is earlier than the time before it" % [i, key])
				else:
					last_t = t
		if i == 0 and not st.has("depart"):
			errors.append("first stop needs 'depart'")
		if i > 0 and not st.has("arrive"):
			errors.append("stop %d needs 'arrive'" % i)
	for i in d["speed_limits"].size():
		var l: Dictionary = d["speed_limits"][i]
		if not (l.has("from_s") and l.has("to_s") and l.has("mph")) or float(l["to_s"]) <= float(l["from_s"]):
			errors.append("speed limit %d needs from_s < to_s and mph" % i)
	return errors


static func from_dict(d: Dictionary) -> Timetable:
	var t := Timetable.new()
	t.id = d["id"]
	t.route = d["route"]
	t.start_clock = parse_time(str(d["start_clock"]))
	t.default_limit_mps = float(d["default_limit_mph"]) * MPH_TO_MPS
	for st in d["stops"]:
		t.stops.append({
			"name": st["name"],
			"s": float(st["s"]),
			"arrive": parse_time(str(st["arrive"])) if st.has("arrive") else -1,
			"depart": parse_time(str(st["depart"])) if st.has("depart") else -1,
			"water": bool(st.get("water", false)),
		})
	for l in d["speed_limits"]:
		t.limits.append({"from_s": float(l["from_s"]), "to_s": float(l["to_s"]), "mps": float(l["mph"]) * MPH_TO_MPS})
	t.limits.sort_custom(func(a, b): return a["from_s"] < b["from_s"])
	return t


## Speed limit (m/s) at s: the lowest of any zones covering s, else the default.
func limit_at(s: float) -> float:
	var lim := default_limit_mps
	for l in limits:
		if s >= l["from_s"] and s <= l["to_s"]:
			lim = minf(lim, l["mps"])
	return lim


## Limits lower than the current one that start within `ahead_m` beyond s:
## [{mps, dist}], nearest first.
func lower_limits_ahead(s: float, ahead_m: float) -> Array:
	var here := limit_at(s)
	var out := []
	for l in limits:
		var d: float = l["from_s"] - s
		if d > 0.0 and d <= ahead_m and l["mps"] < here:
			out.append({"mps": l["mps"], "dist": d})
	return out


func clock(sim_time: float) -> float:
	return start_clock + sim_time

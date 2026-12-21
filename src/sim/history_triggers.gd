class_name HistoryTriggers
extends RefCounted
## Fires each history entry once, the first time the train's front enters its
## stretch of track [from_s, to_s].

signal entered(entry_id: String)

var _zones: Array = []          ## [{id, from_s, to_s}]
var fired: Dictionary = {}      ## id -> true


func add(id: String, from_s: float, to_s: float) -> void:
	_zones.append({"id": id, "from_s": from_s, "to_s": to_s})


func observe(sim: TrainSim) -> void:
	check(sim.s)


func check(s: float) -> void:
	for z in _zones:
		if not fired.has(z["id"]) and s >= z["from_s"] and s <= z["to_s"]:
			fired[z["id"]] = true
			entered.emit(z["id"])

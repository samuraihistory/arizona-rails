class_name HistoryZones
extends Node3D
## Turns an era's history entries into stretches of track. When the train's
## front first enters one, `entered` fires with the entry.

signal entered(entry: Dictionary)

var triggers := HistoryTriggers.new()
var _entries: Dictionary = {}


func build(entries: Array, sim: TrainSim) -> void:
	triggers = HistoryTriggers.new()
	_entries.clear()
	for e in entries:
		_entries[e["id"]] = e
		triggers.add(e["id"], float(e["trigger"]["from_s"]), float(e["trigger"]["to_s"]))
	triggers.entered.connect(func(id): entered.emit(_entries[id]))
	sim.stepped.connect(triggers.observe)

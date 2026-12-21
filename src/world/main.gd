extends Node3D
## Main scene: loads the route, its terrain, locomotive and timetable, and wires
## World, Train, Cab and the stop card together.

@export var route_id := "morenci_mine_railroad"
@export var timetable_id := "morenci_mine_railroad_placeholder"

@onready var track: Track = $World/Track
@onready var terrain: Terrain = $World/Terrain
@onready var placeholder_terrain: PlaceholderTerrain = $World/PlaceholderTerrain
@onready var lineside: Lineside = $World/Lineside
@onready var train: Train = $World/Train
@onready var cab: CanvasLayer = $Cab
@onready var stop_card: StopCard = $StopCard


func _ready() -> void:
	var route := Game.load_route(route_id)
	if route.is_empty():
		return
	var spec := Game.load_locomotive(route.get("locomotive", ""))
	if spec == null:
		return
	var timetable: Timetable = null
	if timetable_id != "":
		timetable = Game.load_timetable(timetable_id)
		if timetable and timetable.route != route_id:
			push_error("Timetable %s is for route %s" % [timetable_id, timetable.route])
			timetable = null
	track.build(route)
	if route.has("terrain"):
		var info := Game.load_terrain(route["terrain"])
		if info.is_empty():
			return
		terrain.build(info)
		cab.datum_m = float(info["datum_m"])
		placeholder_terrain.queue_free()
	else:
		placeholder_terrain.build(track)
	train.state_changed.connect(cab.show_state)
	train.setup(track, spec, timetable, _dev_start_s())
	if timetable:
		lineside.build(track, timetable)
		cab.timetable = timetable
		cab.monitor = train.monitor
		train.monitor.stop_scored.connect(stop_card.show_stop)
		train.monitor.run_finished.connect(stop_card.show_summary)


## Developer option: start partway along the line, for testing and screenshots.
## Desktop: godot --path . -- --start_s=3500   Web: index.html?start_s=3500
func _dev_start_s() -> float:
	var args := OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("window.location.search", true)
		if typeof(q) == TYPE_STRING:
			args.append_array(q.trim_prefix("?").split("&"))
	for a in args:
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2 and kv[0] == "start_s" and kv[1].is_valid_float():
			return float(kv[1])
	return -1.0

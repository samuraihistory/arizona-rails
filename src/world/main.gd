extends Node3D
## Main scene: loads an era (route, terrain, train, timetable, history) and wires
## World, Train, Cab, the stop card, the history card and the journal together.

@export var era_id := "modern"

@onready var track: Track = $World/Track
@onready var terrain: Terrain = $World/Terrain
@onready var placeholder_terrain: PlaceholderTerrain = $World/PlaceholderTerrain
@onready var lineside: Lineside = $World/Lineside
@onready var history_zones: HistoryZones = $World/HistoryZones
@onready var scenery: Scenery = $World/Scenery
@onready var train: Train = $World/Train
@onready var environment: WorldEnvironment = $World/Environment
@onready var cab: CanvasLayer = $Cab
@onready var stop_card: StopCard = $StopCard
@onready var history_card: HistoryCard = $HistoryCard
@onready var journal: Journal = $Journal


func _ready() -> void:
	var era := Game.load_era(era_id)
	if era == null:
		return
	var route := Game.load_route(era.route)
	var spec := Game.load_train(era)
	var timetable := Game.load_timetable(era.timetable)
	if route.is_empty() or spec == null or timetable == null:
		return
	if timetable.route != era.route:
		push_error("Timetable %s is for route %s, not %s" % [era.timetable, timetable.route, era.route])
		return
	_apply_palette(era.palette)
	track.build(route)
	if route.has("terrain"):
		var info := Game.load_terrain(route["terrain"])
		if info.is_empty():
			return
		terrain.build(info)
		cab.datum_m = float(info["datum_m"])
		if era.scenery_set != "":
			var sc := Game.load_scenery(era.scenery_set)
			if not sc.is_empty() and sc["route"] == era.route:
				scenery.build(sc, terrain.ground)
		placeholder_terrain.queue_free()
	else:
		placeholder_terrain.build(track)
	train.state_changed.connect(cab.show_state)
	train.setup(track, spec, timetable, _dev_start_s())
	lineside.build(track, timetable)
	cab.timetable = timetable
	cab.monitor = train.monitor
	train.monitor.stop_scored.connect(stop_card.show_stop)
	train.monitor.run_finished.connect(stop_card.show_summary)
	var entries := Game.load_history(era.history)
	journal.entries = entries
	history_zones.build(entries, train.sim)
	history_zones.entered.connect(func(e):
		Game.discover(e["id"])
		history_card.show_entry(e))
	_start_music(era.music)


var _music: AudioStreamPlayer


func _start_music(m: Dictionary) -> void:
	if m.is_empty():
		return
	_music = AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load(m["path"]).duplicate()
	s.loop = true
	_music.stream = s
	_music.volume_db = -16.0
	add_child(_music)
	_music.play()


func _unhandled_input(event: InputEvent) -> void:
	if _music and event.is_action_pressed("music"):
		_music.stream_paused = not _music.stream_paused


func _apply_palette(p: Dictionary) -> void:
	var env := environment.environment
	if p.has("fog"):
		env.fog_light_color = Color(p["fog"])
	if p.has("sky_top") and env.sky and env.sky.sky_material is ProceduralSkyMaterial:
		env.sky.sky_material.sky_top_color = Color(p["sky_top"])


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

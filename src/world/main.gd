extends Node3D
## Main scene: loads an era (route, terrain, train, timetable, history) and wires
## World, Train, Cab, the stop card, the history card and the journal together.

@export var default_era := "modern"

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
@onready var approach: ApproachPanel = $ApproachPanel

var quality := QualityManager.new()
var captions := Captions.new()
var perf := PerfOverlay.new()
var vignette := CabVignette.new()
var vegetation := Vegetation.new()
var film_grade := FilmGrade.new()


func _ready() -> void:
	quality.main = self
	add_child(quality)
	add_child(captions)
	add_child(vignette)
	add_child(film_grade)
	perf.quality = quality
	add_child(perf)
	var dev := _dev_args()
	if dev.has("debug"):
		Game.settings.show_fps = true
	if dev.has("era"):
		Game.selected_era = dev["era"]
	elif dev.has("start_s") and Game.selected_era == "":
		Game.selected_era = default_era
	if Game.selected_era == "":
		_show_route_select()
		return
	if dev.has("quality"):
		Game.settings.quality = dev["quality"]
	_load_era(Game.selected_era, float(dev.get("start_s", -1.0)))
	if dev.get("view", "") in ["chase", "side"]:
		train.toggle_camera()
	if dev.get("view", "") == "cars":
		# Three-quarter view of the first cars behind the locomotives, for screenshots.
		train.toggle_camera()
		var z0 := (train.sim.spec.unit_length_m + 0.6) * train.sim.spec.units
		var cpos := Vector3(7.0, 4.0, z0 + 14.0)
		train.chase_camera.transform = Transform3D(Basis.looking_at(Vector3(0, 1.8, z0 + 4.0) - cpos, Vector3.UP), cpos)
	if dev.get("view", "") == "side":
		# Close three-quarter view of the locomotive, for model screenshots.
		var l := train.sim.spec.unit_length_m
		var pos := Vector3(maxf(l * 0.32, 3.5), maxf(l * 0.15, 1.8), l * 0.18)
		var target := Vector3(0, maxf(l * 0.08, 0.9), l * 0.45)
		train.chase_camera.transform = Transform3D(Basis.looking_at(target - pos, Vector3.UP), pos)
	if dev.has("clean"):
		history_card.layer = -100       # screenshots: keep history cards out of the picture
		history_card.visible = false
	if dev.has("ride"):
		_start_film(dev["ride"])
	if dev.has("autopilot") and train.monitor:
		# Dev: let the demo driver run the timetable (test drives, frame-rate checks).
		train.autopilot = AutoDriver.new(train.sim, train.timetable, train.monitor)
	if dev.has("record"):
		var rec := RideRecorder.new()
		rec.main = self
		rec.out_dir = dev["record"]
		rec.s_from = float(dev.get("record_from", "0"))
		rec.s_to = float(dev.get("record_to", "500"))
		rec.mph = float(dev.get("record_mph", "10"))
		rec.fps = float(dev.get("record_fps", "24"))
		add_child(rec)
		rec.start.call_deferred()
	if dev.has("shot"):
		_screenshot.call_deferred(dev["shot"], float(dev.get("shot_after", "8")))


var film: VideoRide


## Film mode for a ride folder (see VideoRide); the cab camera is used, as the film is a cab view.
func _start_film(name: String) -> void:
	var path := VideoRide.find_dir(name)
	if path == "":
		push_warning("ride not found: " + name)
		return
	film = VideoRide.new()
	film.world = $World
	add_child(film)
	if not film.load_ride(path):
		film.queue_free()
		film = null
		return
	train.state_changed.connect(func(sim): film.show_at(sim.s))
	film.show_at(train.sim.s)


## Developer screenshots: --shot=<file.png> [--shot_after=<seconds>] saves the
## screen after the world has settled and quits. --view=chase starts in chase view.
func _screenshot(path: String, after_s: float) -> void:
	await get_tree().create_timer(after_s).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("screenshot saved: ", path)
	get_tree().quit()


func _show_route_select() -> void:
	cab.visible = false
	var rs := RouteSelect.new()
	add_child(rs)
	rs.settings_requested.connect(open_settings)
	rs.chosen.connect(func(id):
		Game.selected_era = id
		get_tree().reload_current_scene())


func _load_era(era_id: String, start_s: float) -> void:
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
		terrain.build(info, era.ground != "period")
		vegetation.name = "Vegetation"
		$World.add_child(vegetation)
		var t0 := Time.get_ticks_msec()
		vegetation.build(terrain.ground, track, load(info["aerial"]), float(info["size_m"]),
			float(info["size_m"]) / terrain.chunks_per_side / (terrain.near_subdiv + 1))   # PlaneMesh: subdivisions + 1 segments
		var tunnels := Tunnels.new()
		tunnels.name = "Tunnels"
		$World.add_child(tunnels)
		tunnels.build(track, terrain.ground)
		print("vegetation: %d cells in %d ms" % [vegetation.get_child_count(), Time.get_ticks_msec() - t0])
		cab.datum_m = float(info["datum_m"])
		if era.scenery_set != "":
			var sc := Game.load_scenery(era.scenery_set)
			if not sc.is_empty() and sc["route"] == era.route:
				scenery.build(sc, terrain.ground)
		placeholder_terrain.queue_free()
	else:
		placeholder_terrain.build(track)
	train.state_changed.connect(cab.show_state)
	train.setup(track, spec, timetable, start_s)
	if era.film != "" and Game.settings.film and not _dev_args().has("record"):
		_start_film(era.film)
	train.audio.caption.connect(captions.say)
	vignette.camera = train.cab_camera
	quality.start(Game.settings.quality)
	lineside.build(track, timetable)
	cab.timetable = timetable
	cab.monitor = train.monitor
	train.state_changed.connect(func(s): approach.update(s, timetable, train.monitor))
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
	_music.bus = "Music"
	add_child(_music)
	_music.play()
	captions.say("[Music: \"%s\" by %s]" % [m.get("title", ""), m.get("author", "")])


var _settings_menu: SettingsMenu


func open_settings() -> void:
	if _settings_menu:
		return
	_settings_menu = SettingsMenu.new()
	get_tree().paused = true
	_settings_menu.closed.connect(func():
		_settings_menu = null
		get_tree().paused = false)
	add_child(_settings_menu)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("settings"):
		open_settings()
	elif _music and event.is_action_pressed("music"):
		_music.stream_paused = not _music.stream_paused
	elif event.is_action_pressed("menu") and Game.selected_era != "":
		Game.selected_era = ""
		get_tree().paused = false
		get_tree().reload_current_scene()


func _apply_palette(p: Dictionary) -> void:
	var env := environment.environment
	if p.has("fog"):
		env.fog_light_color = Color(p["fog"])
	if env.sky and env.sky.sky_material is ShaderMaterial:
		var sky: ShaderMaterial = env.sky.sky_material
		for key in ["sky_top:top_color", "sky_mid:mid_color", "sky_horizon:horizon_color", "ground_bounce:ground_color"]:
			var kv: PackedStringArray = key.split(":")
			if p.has(kv[0]):
				sky.set_shader_parameter(kv[1], Color(p[kv[0]]))


## Developer options, for testing and screenshots:
##   era=<id> skips the route select screen; start_s=<m> starts partway along the line.
## Desktop: godot --path . -- --era=modern --start_s=3500   Web: index.html?era=modern&start_s=3500
func _dev_args() -> Dictionary:
	var args := OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("window.location.search", true)
		if typeof(q) == TYPE_STRING:
			args.append_array(q.trim_prefix("?").split("&"))
	var out := {}
	for a in args:
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2 and kv[0] in ["era", "start_s", "debug", "shot", "shot_after", "view", "quality", "clean",
				"record", "record_from", "record_to", "record_mph", "record_fps", "ride", "autopilot"]:
			if kv[0] == "start_s" and not kv[1].is_valid_float():
				continue
			out[kv[0]] = kv[1]
	return out

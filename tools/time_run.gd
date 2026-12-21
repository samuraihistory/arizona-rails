extends SceneTree
## Drives an era's timetable with the AutoDriver and prints when it reaches each stop.
## Use it to set realistic times. Usage:
##   godot --headless --path . -s tools/time_run.gd -- <era_id>


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var era_id: String = args[0] if args.size() > 0 else "modern"
	var game = load("res://src/autoload/game.gd").new()
	var era: Era = game.load_era(era_id)
	var tt: Timetable = game.load_timetable(era.timetable)
	var route = game.load_json("res://data/routes/%s.json" % tt.route)
	var spec: LocoSpec = game.load_train(era)
	var profile := TrackProfile.from_curve(RouteBuilder.build_curve(route["points"]))
	var sim := TrainSim.new(spec, profile, tt.stops[0]["s"])
	var mon := RunMonitor.new(tt)
	var drv := AutoDriver.new(sim, tt, mon)
	mon.stop_scored.connect(func(r):
		print("%-32s arrived %s (due %s, %+.0f s)  %+.1f ft  score %d" % [r["stop"],
			Timetable.format_time(tt.stops[r["index"]]["arrive"] + r["seconds_off"]),
			Timetable.format_time(tt.stops[r["index"]]["arrive"]), r["seconds_off"], r["offset_ft"], r["score"]["total"]]))
	var max_v := 0.0
	for i in 60 * 60 * 90:
		drv.drive()
		sim.step()
		mon.observe(sim)
		max_v = maxf(max_v, sim.v)
		if mon.finished:
			break
	print("finished: %s  total %d / %d  top speed %.1f mph" % [mon.finished, mon.summary()["total"], mon.summary()["possible"], max_v * 2.236936])
	game.free()
	quit()

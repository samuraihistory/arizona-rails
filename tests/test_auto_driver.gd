extends GutTest
## The placeholder timetable must be possible to keep while obeying every limit.


func test_auto_driver_keeps_the_morenci_timetable():
	_keeps_timetable("modern")


func test_auto_driver_gets_the_steam_preview_over_the_loops():
	_keeps_timetable("loops")


func test_auto_driver_runs_the_baby_gauge():
	_keeps_timetable("baby_gauge")


func _keeps_timetable(era_id: String) -> void:
	var era := Game.load_era(era_id)
	var tt := Game.load_timetable(era.timetable)
	var route := Game.load_route(tt.route)
	var spec := Game.load_train(era)
	var profile := TrackProfile.from_curve(RouteBuilder.build_curve(route["points"]))
	var sim := TrainSim.new(spec, profile, tt.stops[0]["s"])
	var mon := RunMonitor.new(tt)
	var drv := AutoDriver.new(sim, tt, mon)
	var over := 0.0
	for i in 60 * 60 * 75:
		drv.drive()
		sim.step()
		mon.observe(sim)
		over = maxf(over, sim.v - tt.limit_at(sim.s))
		if mon.finished:
			break
	assert_true(mon.finished, "reached the end")
	assert_lt(over, 0.45, "never more than 1 mph over a limit")
	for r in mon.results:
		assert_false(r["missed"], r["stop"])
		assert_lt(absf(r["offset_ft"]), 3.0, "%s: stopped near the mark" % r["stop"])
		assert_lt(r["seconds_off"], 0.0, "%s: on time or early" % r["stop"])
		assert_gt(r["seconds_off"], -90.0, "%s: but not absurdly early" % r["stop"])

extends GutTest

var tt: Timetable
var sim: TrainSim
var mon: RunMonitor
var scored: Array


func before_each():
	tt = Timetable.from_dict(load("res://tests/test_timetable.gd").TT)
	var spec := LocoSpec.from_dict(Game.load_json("res://data/locomotives/placeholder_diesel.json"))
	sim = TrainSim.new(spec, TrackProfile.flat(3000), 40)
	mon = RunMonitor.new(tt)
	scored = []
	mon.stop_scored.connect(func(r): scored.append(r))


## Arrive at `s` (moving, then stopped) at clock time `clock_s`, and let the monitor watch for 2 s.
func _stop_at(s: float, clock_s: int) -> void:
	sim.s = s - 5.0
	sim.v = 2.0
	mon.observe(sim)
	sim.s = s
	sim.v = 0.0
	sim.time = clock_s - tt.start_clock
	for i in 120:
		sim.time += TrainSim.FIXED_DT
		mon.observe(sim)


func test_perfect_stop_scores_100():
	var r := RunMonitor.score_stop(0.0, 0.0, 0.0, 0)
	assert_eq(r["total"], 100)


func test_score_falls_with_distance_and_time():
	assert_eq(RunMonitor.score_stop(0.0, 0.0, 0.0, 0)["position"], 50)
	assert_lt(RunMonitor.score_stop(3.0, 0.0, 0.0, 0)["position"], 50)
	assert_eq(RunMonitor.score_stop(30.0, 0.0, 0.0, 0)["position"], 0)
	assert_eq(RunMonitor.score_stop(0.0, 45.0, 0.0, 0)["time"], 15)
	assert_eq(RunMonitor.score_stop(0.0, -200.0, 0.0, 0)["time"], 0)
	assert_eq(RunMonitor.score_stop(0.0, 0.0, 0.0, 1)["driving"], 10)


func test_stopping_on_the_mark_on_time_is_scored():
	_stop_at(1000.0, Timetable.parse_time("08:02:00"))
	assert_eq(scored.size(), 1)
	assert_almost_eq(scored[0]["offset_ft"], 0.0, 0.01)
	assert_almost_eq(scored[0]["seconds_off"], 0.0, 0.05)
	assert_eq(scored[0]["score"]["total"], 100)
	assert_eq(mon.next_index, 2)


func test_short_stop_reports_negative_feet():
	_stop_at(997.0, Timetable.parse_time("08:02:30"))
	assert_lt(scored[0]["offset_ft"], -9.0)
	assert_almost_eq(scored[0]["seconds_off"], 30.0, 0.05)


func test_running_past_the_stop_is_a_miss():
	sim.v = 10.0
	sim.s = 1000.0 + RunMonitor.STOP_ZONE_M + 1.0
	mon.observe(sim)
	assert_eq(scored.size(), 1)
	assert_true(scored[0]["missed"])
	assert_eq(scored[0]["score"]["total"], 0)


func test_counts_overspeed_and_emergency_toward_next_stop():
	sim.s = 600.0                      # 10 mph zone
	sim.v = 10.0                       # about 22 mph
	for i in 60:
		mon.observe(sim)
	sim.set_handle(sim.min_handle())
	mon.observe(sim)
	_stop_at(1000.0, Timetable.parse_time("08:02:00"))
	assert_almost_eq(scored[0]["overspeed_s"], 1.0, 0.05)
	assert_eq(scored[0]["eb_uses"], 1)
	assert_eq(scored[0]["score"]["driving"], 8, "20 - 2 per second over - 10 per EB")


func test_run_finishes_after_last_stop():
	var done := []
	mon.run_finished.connect(func(s): done.append(s))
	_stop_at(1000.0, Timetable.parse_time("08:02:00"))
	_stop_at(2000.0, Timetable.parse_time("08:05:00"))
	assert_true(mon.finished)
	assert_eq(done.size(), 1)
	assert_eq(done[0]["total"], 200)
	assert_eq(done[0]["possible"], 200)


func test_stop_card_text():
	var r := {"stop": "B", "missed": false, "offset_ft": -3.4, "seconds_off": 12.0,
		"overspeed_s": 0.0, "eb_uses": 0, "score": RunMonitor.score_stop(-3.4 / 3.28084, 12.0, 0.0, 0)}
	var text := StopCard.describe(r)
	assert_string_contains(text, "3.4 ft short")
	assert_string_contains(text, "12 s late")
	assert_string_contains(StopCard.describe({"missed": true}), "Missed")


func test_standing_in_a_stop_zone_without_moving_does_not_count():
	sim.s = 980.0
	sim.v = 0.0
	sim.time = 100.0
	for i in 300:
		mon.observe(sim)
	assert_eq(scored.size(), 0)


func test_starting_partway_skips_stops_behind():
	mon.skip_behind(1500.0)
	assert_eq(mon.next_stop()["name"], "C")
	mon.skip_behind(5000.0)
	assert_eq(mon.next_stop()["name"], "C", "never skips the last stop")


func test_approach_gauge_zooms_in_near_the_mark():
	assert_eq(ApproachPanel.gauge_scale(1500.0), ApproachPanel.SHOW_FT)
	assert_eq(ApproachPanel.gauge_scale(400.0), 600.0)
	assert_eq(ApproachPanel.gauge_scale(40.0), 100.0)
	assert_eq(ApproachPanel.time_text(62.0), "Time left  1:02")
	assert_eq(ApproachPanel.time_text(-12.2), "Late  +13 s")

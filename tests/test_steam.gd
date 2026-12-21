extends GutTest

var loco: Dictionary
var car: Dictionary


func before_each():
	loco = Game.load_json("res://data/locomotives/placeholder_ng_2_8_0.json")
	car = Game.load_json("res://data/rolling_stock/ng_ore_car_loaded.json")


func _sim(grade: float, cars := 8) -> TrainSim:
	var spec := LocoSpec.from_consist(loco, 1, car, cars)
	return TrainSim.new(spec, TrackProfile.constant_grade(30000, grade), 100)


func _run(sim: TrainSim, seconds: float) -> void:
	for i in int(seconds * 60):
		sim.step()


func test_steam_locomotive_data_is_valid():
	assert_eq(LocoSpec.validate(loco).size(), 0)


func test_steam_train_starts_on_a_grade():
	var sim := _sim(0.025)
	assert_not_null(sim.steam)
	sim.set_handle(5)
	_run(sim, 30)
	assert_gt(sim.v, 1.0, "a 2-8-0 with eight loaded cars starts on 2.5%")


func test_long_cutoff_pulls_harder_at_low_speed():
	var m := SteamModel.from_dict(loco)
	m.set_cutoff_index(0)
	var long_te := m.tractive_effort(1.0, 1.0)
	m.set_cutoff_index(SteamModel.CUTOFFS.size() - 1)
	assert_gt(long_te, m.tractive_effort(1.0, 1.0))


func test_long_cutoff_uses_more_steam_for_the_same_work():
	var a := SteamModel.from_dict(loco)
	var b := SteamModel.from_dict(loco)
	a.set_cutoff_index(0)
	b.set_cutoff_index(SteamModel.CUTOFFS.size() - 1)
	a.step(1.0 / 60.0, 200000.0, 1.0)
	b.step(1.0 / 60.0, 200000.0, 1.0)
	assert_gt(a.steam_used, b.steam_used)


func test_hard_climb_without_firing_drops_pressure():
	var sim := _sim(0.03)
	sim.steam.auto_fireman = false
	sim.steam.firing = 0.0
	sim.set_handle(5)
	_run(sim, 120)
	assert_lt(sim.steam.pressure_fraction(), 0.8)


func test_automatic_fireman_holds_pressure_on_a_steady_climb():
	var sim := _sim(0.02)
	sim.set_handle(5)
	sim.steam.set_cutoff_index(3)
	_run(sim, 600)
	assert_gt(sim.steam.pressure_fraction(), 0.8)
	assert_gt(sim.steam.water, 0.4)
	assert_lt(sim.steam.fuel_kg, sim.steam.fuel_max, "firing burns fuel")


func test_no_water_means_no_pulling():
	var m := SteamModel.from_dict(loco)
	m.water = 0.0
	assert_eq(m.tractive_effort(1.0, 2.0), 0.0)


func test_injector_refills_from_tender():
	var m := SteamModel.from_dict(loco)
	m.auto_fireman = false
	m.water = 0.3
	m.injector_on = true
	var before := m.tender_water_kg
	for i in 600:
		m.step(1.0 / 60.0, 0.0, 0.0)
	assert_gt(m.water, 0.3)
	assert_lt(m.tender_water_kg, before)


func test_regulator_label():
	var sim := _sim(0.0)
	sim.set_handle(3)
	assert_eq(sim.handle_label(), "R3")


func test_steam_run_is_deterministic():
	var a := _sim(0.02)
	var b := _sim(0.02)
	a.set_handle(4)
	b.set_handle(4)
	for i in 1200:
		a.advance(1.0 / 60.0)
	for i in 600:
		b.advance(1.0 / 30.0)
	assert_eq(a.s, b.s)
	assert_eq(a.steam.pressure, b.steam.pressure)


func test_water_stop_refills_the_tender():
	var tt := Game.load_timetable("morenci_southern_loops")
	var has_water := false
	for st in tt.stops:
		has_water = has_water or st["water"]
	assert_true(has_water, "the Loops timetable has a water stop")
	var m := SteamModel.from_dict(loco)
	m.tender_water_kg = 100.0
	m.refill_tender()
	assert_eq(m.tender_water_kg, m.tender_water_max)

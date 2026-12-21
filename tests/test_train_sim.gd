extends GutTest
## Physics checks for TrainSim. Uses a fixed spec so results don't change when
## the placeholder locomotive data is tuned.

var spec: LocoSpec


func before_each():
	spec = LocoSpec.from_dict({
		"id": "test", "mass_t": 100, "consist_mass_t": 100,
		"max_tractive_effort_kn": 200, "power_kw": 1000, "max_speed_mph": 50,
		"power_notches": 5, "brake_notches": 8,
		"max_service_brake_mps2": 1.0, "emergency_brake_mps2": 1.3,
		"rolling_resistance": 0.002, "aero_drag_n_per_mps2": 8.0,
	})


func _run(sim: TrainSim, seconds: float) -> void:
	for i in int(seconds * 60):
		sim.step()


func test_stays_still_in_neutral_on_flat():
	var sim := TrainSim.new(spec, TrackProfile.flat(5000))
	_run(sim, 10)
	assert_eq(sim.v, 0.0)
	assert_eq(sim.s, 0.0)


func test_accelerates_forward_under_power():
	var sim := TrainSim.new(spec, TrackProfile.flat(5000))
	sim.set_handle(5)
	_run(sim, 10)
	assert_gt(sim.v, 3.0)
	assert_gt(sim.s, 10.0)


func test_higher_notch_accelerates_faster():
	var low := TrainSim.new(spec, TrackProfile.flat(5000))
	var high := TrainSim.new(spec, TrackProfile.flat(5000))
	low.set_handle(1)
	high.set_handle(5)
	_run(low, 20)
	_run(high, 20)
	assert_gt(high.v, low.v)


func test_never_exceeds_max_speed_on_flat():
	var sim := TrainSim.new(spec, TrackProfile.flat(50000))
	sim.set_handle(5)
	_run(sim, 300)
	assert_lt(sim.v, spec.max_speed_mps + 0.5)


func test_reverse_moves_backward():
	var sim := TrainSim.new(spec, TrackProfile.flat(5000), 2000)
	sim.set_reverser(-1)
	sim.set_handle(3)
	_run(sim, 10)
	assert_lt(sim.v, 0.0)
	assert_lt(sim.s, 2000.0)


func test_neutral_reverser_gives_no_traction():
	var sim := TrainSim.new(spec, TrackProfile.flat(5000))
	sim.set_reverser(0)
	sim.set_handle(5)
	_run(sim, 10)
	assert_eq(sim.v, 0.0)


func test_reverser_locked_while_moving():
	var sim := TrainSim.new(spec, TrackProfile.flat(5000))
	sim.set_handle(5)
	_run(sim, 5)
	assert_false(sim.set_reverser(-1))
	assert_eq(sim.reverser, 1)


func test_rolls_back_downhill_with_no_brake():
	var sim := TrainSim.new(spec, TrackProfile.constant_grade(5000, 0.02), 1000)
	_run(sim, 10)
	assert_lt(sim.v, 0.0, "2% grade beats 0.2% rolling resistance")


func test_brake_holds_on_grade():
	var sim := TrainSim.new(spec, TrackProfile.constant_grade(5000, 0.02), 1000)
	sim.set_handle(-4)
	_run(sim, 10)
	assert_eq(sim.v, 0.0)
	assert_eq(sim.s, 1000.0)


func test_low_notch_cannot_start_on_steep_grade_but_high_can():
	# 3% grade on 200 t: about 59 kN downhill. P1 gives 40 kN, P5 gives 200 kN.
	var p1 := TrainSim.new(spec, TrackProfile.constant_grade(5000, 0.03), 1000)
	var p5 := TrainSim.new(spec, TrackProfile.constant_grade(5000, 0.03), 1000)
	p1.set_handle(1)
	p5.set_handle(5)
	_run(p1, 10)
	_run(p5, 10)
	assert_lt(p1.v, 0.0, "P1 slides back")
	assert_gt(p5.v, 0.0, "P5 climbs")


func test_climbs_slower_than_on_flat():
	var flat := TrainSim.new(spec, TrackProfile.flat(5000))
	var hill := TrainSim.new(spec, TrackProfile.constant_grade(5000, 0.015))
	flat.set_handle(5)
	hill.set_handle(5)
	_run(flat, 30)
	_run(hill, 30)
	assert_gt(flat.v, hill.v)


func test_full_service_stopping_distance_matches_physics():
	var sim := TrainSim.new(spec, TrackProfile.flat(5000))
	sim.v = 20.0
	sim.set_handle(-8)
	_run(sim, 60)
	assert_eq(sim.v, 0.0, "stopped")
	var ideal := 20.0 * 20.0 / (2.0 * spec.service_brake_mps2)   # 200 m, brakes only
	assert_between(sim.s, ideal * 0.9, ideal * 1.01, "resistance shortens it slightly")


func test_emergency_stops_shorter_than_full_service():
	var service := TrainSim.new(spec, TrackProfile.flat(5000))
	var emergency := TrainSim.new(spec, TrackProfile.flat(5000))
	service.v = 20.0
	emergency.v = 20.0
	service.set_handle(-8)
	emergency.set_handle(emergency.min_handle())
	_run(service, 60)
	_run(emergency, 60)
	assert_lt(emergency.s, service.s)


func test_brake_never_reverses_motion():
	var sim := TrainSim.new(spec, TrackProfile.flat(5000), 100)
	sim.v = 1.0
	sim.set_handle(sim.min_handle())
	_run(sim, 5)
	assert_eq(sim.v, 0.0)
	assert_gt(sim.s, 100.0)


func test_stops_at_end_of_track():
	var sim := TrainSim.new(spec, TrackProfile.flat(200))
	sim.set_handle(5)
	_run(sim, 120)
	assert_eq(sim.s, 200.0)
	assert_eq(sim.v, 0.0)


func test_handle_clamps_and_labels():
	var sim := TrainSim.new(spec, TrackProfile.flat(100))
	sim.set_handle(99)
	assert_eq(sim.handle_label(), "P5")
	sim.set_handle(-99)
	assert_eq(sim.handle_label(), "EB")
	sim.set_handle(-3)
	assert_eq(sim.handle_label(), "B3")
	sim.set_handle(0)
	assert_eq(sim.handle_label(), "N")


func test_deterministic_regardless_of_frame_chunking():
	var a := TrainSim.new(spec, TrackProfile.constant_grade(5000, 0.01))
	var b := TrainSim.new(spec, TrackProfile.constant_grade(5000, 0.01))
	a.set_handle(4)
	b.set_handle(4)
	for i in 600:
		a.advance(1.0 / 60.0)
	for i in 300:
		b.advance(1.0 / 30.0)
	assert_eq(a.s, b.s)
	assert_eq(a.v, b.v)


func test_curve_adds_resistance():
	var sim := TrainSim.new(spec, TrackProfile.flat(1000))
	var straight := sim.resistance()
	sim.profile.radii[0] = 200.0
	assert_gt(sim.resistance(), straight)

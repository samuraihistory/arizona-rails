extends GutTest


func test_moves_at_constant_speed():
	var m := TrainMotion.new(1000.0, 0.0, 10.0)
	for i in 60:
		m.step()
	assert_almost_eq(m.s, 10.0, 0.0001, "10 m/s for 1 s should cover 10 m")


func test_stops_at_end_of_track():
	var m := TrainMotion.new(5.0, 0.0, 10.0)
	for i in 120:
		m.step()
	assert_eq(m.s, 5.0)
	assert_eq(m.v, 0.0)
	assert_true(m.at_end())


func test_start_position_is_clamped():
	var m := TrainMotion.new(100.0, 250.0, 0.0)
	assert_eq(m.s, 100.0)


func test_deterministic_regardless_of_frame_chunking():
	var a := TrainMotion.new(5000.0, 0.0, 12.5)
	var b := TrainMotion.new(5000.0, 0.0, 12.5)
	for i in 300:
		a.advance(1.0 / 60.0)
	for i in 150:
		b.advance(1.0 / 30.0)
	assert_eq(a.s, b.s, "same steps → identical position")


func test_advance_reports_steps_run():
	var m := TrainMotion.new(1000.0, 0.0, 1.0)
	assert_eq(m.advance(0.5), 30)

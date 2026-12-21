extends GutTest


func test_constant_grade_reports_grade():
	var p := TrackProfile.constant_grade(1000, 0.015)
	assert_almost_eq(p.grade(500), 0.015, 1e-6)
	assert_almost_eq(p.elevation(1000), 15.0, 1e-6)


func test_flat_is_straight_and_level():
	var p := TrackProfile.flat(1000)
	assert_eq(p.grade(300), 0.0)
	assert_eq(p.curve_radius(300), TrackProfile.STRAIGHT)


func test_from_curve_reads_elevation_and_grade():
	var c := Curve3D.new()
	c.add_point(Vector3(0, 0, 0))
	c.add_point(Vector3(0, 10, -1000))
	var p := TrackProfile.from_curve(c)
	assert_almost_eq(p.length, c.get_baked_length(), 0.01)
	assert_almost_eq(p.grade(500), 0.01, 0.0005)
	assert_eq(p.curve_radius(500), TrackProfile.STRAIGHT)


func test_from_curve_measures_circle_radius():
	var pts := []
	for i in 19:
		var a := deg_to_rad(i * 10.0)
		pts.append([cos(a) * 300.0, 0, sin(a) * 300.0])
	var p := TrackProfile.from_curve(RouteBuilder.build_curve(pts))
	for frac in [0.3, 0.5, 0.7]:
		assert_almost_eq(p.curve_radius(p.length * frac), 300.0, 30.0)


func test_test_track_grades_are_gentle():
	var route = Game.load_json("res://data/routes/test_track.json")
	var p := TrackProfile.from_curve(RouteBuilder.build_curve(route["points"]))
	var steepest := 0.0
	var s := 0.0
	while s < p.length:
		steepest = maxf(steepest, absf(p.grade(s)))
		s += 10.0
	assert_lt(steepest, 0.025, "placeholder grades stay under 2.5%")
	assert_gt(steepest, 0.005, "but there are some grades")

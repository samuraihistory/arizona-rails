extends GutTest


func test_valid_route_has_no_errors():
	var r := {"id": "t", "name": "T", "points": [[0, 0, 0], [0, 0, -100]]}
	assert_eq(RouteBuilder.validate(r).size(), 0)


func test_missing_fields_reported():
	var errors := RouteBuilder.validate({})
	assert_eq(errors.size(), 3)


func test_bad_point_reported():
	var r := {"id": "t", "name": "T", "points": [[0, 0, 0], [1, 2]]}
	assert_eq(RouteBuilder.validate(r).size(), 1)


func test_straight_curve_length():
	var c := RouteBuilder.build_curve([[0, 0, 0], [0, 0, -500], [0, 0, -1000]])
	assert_almost_eq(c.get_baked_length(), 1000.0, 1.0)


func test_curve_passes_through_points():
	var pts := [[0, 0, 0], [100, 0, -300], [400, 5, -500]]
	var c := RouteBuilder.build_curve(pts)
	for i in pts.size():
		assert_eq(c.get_point_position(i), Vector3(pts[i][0], pts[i][1], pts[i][2]))


func test_test_track_data_is_valid():
	var route = Game.load_json("res://data/routes/test_track.json")
	assert_eq(RouteBuilder.validate(route).size(), 0)

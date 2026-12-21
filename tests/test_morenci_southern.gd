extends GutTest
## The lower Morenci Southern route (junction to the loops), built from OSM and lidar.

const ID := "morenci_southern_lower"


func test_route_and_terrain_validate():
	var route := Game.load_route(ID)
	assert_false(route.is_empty())
	assert_false(Game.load_terrain(route["terrain"]).is_empty())
	assert_false(route["verified"])


func test_narrow_gauge():
	assert_almost_eq(float(Game.load_route(ID)["gauge_m"]), 0.914, 0.001)


func test_grades_and_length():
	var route := Game.load_route(ID)
	var p := TrackProfile.from_curve(RouteBuilder.build_curve(route["points"]))
	var steepest := 0.0
	var s := 0.0
	while s < p.length:
		steepest = maxf(steepest, absf(p.grade(s)))
		s += 10.0
	assert_lt(steepest, 0.061)
	assert_between(p.length, 14000.0, 17000.0, "about 9.6 miles")


func test_mapped_structures_are_on_the_route():
	var route := Game.load_route(ID)
	var kinds := {}
	for st in route["structures"]:
		assert_lt(st["from_s"], st["to_s"])
		assert_false(st["verified"])
		kinds[st["type"]] = true
	assert_true(kinds.has("tunnel"), "OSM tags tunnels at the loops")
	assert_true(kinds.has("bridge"), "and bridges")


func test_gauge_rule():
	var r := {"id": "x", "name": "X", "points": [[0, 0, 0], [0, 0, -10]], "gauge_m": 5}
	assert_eq(RouteBuilder.validate(r).size(), 1)

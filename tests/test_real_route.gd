extends GutTest
## Checks on the real Morenci Mine Railroad route and terrain built by tools/build_route.py.

const ID := "morenci_mine_railroad"


func test_route_and_terrain_load_and_validate():
	var route := Game.load_route(ID)
	assert_false(route.is_empty())
	assert_eq(route.get("terrain"), ID)
	var info := Game.load_terrain(ID)
	assert_false(info.is_empty())
	assert_eq(TerrainInfo.validate(info).size(), 0)


func test_route_cites_sources_and_is_unverified():
	var route := Game.load_route(ID)
	assert_true(route["sources"].size() >= 1)
	assert_false(route["verified"], "stays unverified until Steven checks it")


func test_grades_are_railroad_like():
	var route := Game.load_route(ID)
	var p := TrackProfile.from_curve(RouteBuilder.build_curve(route["points"]))
	var steepest := 0.0
	var s := 0.0
	while s < p.length:
		steepest = maxf(steepest, absf(p.grade(s)))
		s += 10.0
	assert_lt(steepest, 0.045, "fitted grades are capped at 4%")
	assert_between(p.length, 9500.0, 11000.0, "about 6.3 miles")


func test_track_stays_inside_terrain():
	var route := Game.load_route(ID)
	var half := float(Game.load_terrain(ID)["size_m"]) / 2.0
	for pt in route["points"]:
		assert_true(absf(pt[0]) < half and absf(pt[2]) < half)


func test_placeholder_diesel_can_climb_the_line():
	# Full power should get the train from Clifton to the top in under 30 minutes.
	var route := Game.load_route(ID)
	var p := TrackProfile.from_curve(RouteBuilder.build_curve(route["points"]))
	var sim := TrainSim.new(Game.load_locomotive("placeholder_diesel"), p)
	sim.set_handle(5)
	for i in 30 * 60 * 60:
		sim.step()
		if sim.s >= p.length:
			break
	assert_eq(sim.s, p.length)

extends GutTest


func test_heightfield_matches_track_bench():
	# The terrain has a bench carved 0.6 m under the rail; the CPU height there
	# should sit just below the track.
	var route := Game.load_route("morenci_mine_railroad")
	var ground := HeightField.from_info(Game.load_terrain("morenci_mine_railroad"))
	var worst := 0.0
	for i in range(0, route["points"].size(), 10):
		var p = route["points"][i]
		worst = maxf(worst, absf(ground.height_at(p[0], p[2]) - (p[1] - 0.6)))
	assert_lt(worst, 1.5, "ground under the track is within 1.5 m of the bench")


func test_heightfield_bilinear_between_samples():
	var f := HeightField.new()
	f.size_m = 2.0
	f.samples = 2
	f.h_min = 0.0
	f.h_max = 10.0
	f._data = PackedByteArray([0, 0, 255, 255, 0, 0, 255, 255])   # west 0 m, east 10 m
	assert_almost_eq(f.height_at(0.0, 0.0), 5.0, 0.01)
	assert_almost_eq(f.height_at(-0.5, 0.0), 0.0, 0.01)


func test_scenery_is_valid_and_clear_of_the_track():
	var sc := Game.load_scenery("morenci_modern")
	assert_false(sc.is_empty())
	assert_gt(sc["buildings"].size(), 1000)
	var route := Game.load_route(sc["route"])
	var track := PackedVector2Array()
	for p in route["points"]:
		track.append(Vector2(p[0], p[2]))
	for b in sc["buildings"]:
		var c := Vector2.ZERO
		for p in b["pts"]:
			c += Vector2(p[0], p[1])
		c /= b["pts"].size()
		var near := INF
		for t in track:
			near = minf(near, t.distance_to(c))
		if near < 8.0:
			fail_test("building %s is on the track" % b["osm_id"])
			return
	pass_test("all buildings clear of the track")

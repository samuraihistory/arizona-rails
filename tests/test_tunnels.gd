extends GutTest


func _setup_route(id: String) -> Array:
	var route := Game.load_route(id)
	var track := Track.new()
	add_child_autofree(track)
	track.build(route)
	var ground := HeightField.from_info(Game.load_terrain(route["terrain"]))
	return [track, ground]


func test_tagged_tunnels_on_the_loops_line_get_linings():
	var route := Game.load_route("morenci_southern_lower")
	var tg := _setup_route("morenci_southern_lower")
	var runs := Tunnels.find_runs(tg[0], tg[1])
	var tagged := 0
	for st in route["structures"]:
		if st["type"] != "tunnel":
			continue
		tagged += 1
		var found := false
		for r in runs:
			found = found or (r[0] < st["to_s"] and r[1] > st["from_s"])
		assert_true(found, "no lining for the tunnel at %s-%s m" % [st["from_s"], st["to_s"]])
	assert_eq(tagged, 3)


func test_every_covered_point_is_inside_a_tunnel():
	for id in ["morenci_southern_lower", "morenci_mine_railroad", "coronado_lower"]:
		var tg := _setup_route(id)
		var track: Track = tg[0]
		var ground: HeightField = tg[1]
		var runs := Tunnels.find_runs(track, ground)
		var s := 0.0
		while s < track.length():
			var p := track.frame_at(s).origin
			if ground.height_at(p.x, p.z) - p.y > Tunnels.CLEARANCE_M:
				var inside := false
				for r in runs:
					inside = inside or (s >= r[0] and s <= r[1])
				assert_true(inside, "%s: ground over the rail at s=%.0f outside any tunnel" % [id, s])
			s += 5.0

extends GutTest


func test_triggers_fire_once_when_entered():
	var h := HistoryTriggers.new()
	h.add("a", 100, 200)
	h.add("b", 300, 400)
	var got := []
	h.entered.connect(func(id): got.append(id))
	for s in [0, 50, 150, 160, 250, 350, 150, 360]:
		h.check(s)
	assert_eq(got, ["a", "b"])


func test_all_history_entries_follow_the_content_rules():
	var dir := "res://data/history"
	var n := 0
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".json"):
			continue
		var d = Game.load_json(dir.path_join(f))
		assert_eq(HistoryEntry.validate(d), PackedStringArray(), f)
		assert_eq(d["id"], f.get_basename(), "%s: id matches file name" % f)
		n += 1
	assert_gt(n, 0)


func test_rules_catch_missing_sources_and_review_flag():
	var d := {"id": "x", "title": "X", "era": ["modern"], "perspective": "workers",
		"trigger": {"from_s": 0, "to_s": 10}, "text": "t", "sources": [], "verified": false, "needs_check": ""}
	var errors := HistoryEntry.validate(d)
	assert_true(errors.size() >= 3)


func test_every_era_covers_several_perspectives():
	for e in Game.list_eras():
		var seen := {}
		for id in e["history"]:
			seen[Game.load_json("res://data/history/%s.json" % id)["perspective"]] = true
		for p in ["company", "workers", "community", "environment", "indigenous"]:
			assert_true(seen.has(p), "%s has a %s entry" % [e["id"], p])


func test_triggers_lie_on_the_route_and_do_not_overlap():
	for e in Game.list_eras():
		_triggers_ok(e["id"])


func _triggers_ok(era_id: String) -> void:
	var era := Game.load_era(era_id)
	var route := Game.load_route(era.route)
	var length := TrackProfile.from_curve(RouteBuilder.build_curve(route["points"])).length
	var spans := []
	for id in era.history:
		var t: Dictionary = Game.load_json("res://data/history/%s.json" % id)["trigger"]
		assert_true(t["from_s"] >= 0.0 and t["to_s"] <= length, id)
		spans.append([t["from_s"], t["to_s"]])
	spans.sort()
	for i in spans.size() - 1:
		assert_lt(spans[i][1], spans[i + 1][0], "zones do not overlap")


func test_consist_adds_up():
	var loco = Game.load_json("res://data/locomotives/emd_gp38_2.json")
	var car = Game.load_json("res://data/rolling_stock/sulfuric_acid_tank_car.json")
	var s := LocoSpec.from_consist(loco, 5, car, 10)
	assert_almost_eq(s.mass_kg, (5 * 113.4 + 10 * 119.3) * 1000.0, 1.0)
	assert_almost_eq(s.max_tractive_n, 5 * 271000.0, 1.0)
	assert_almost_eq(s.train_length_m(), 5 * 18.0 + 10 * 15.0, 0.01)


func test_long_train_feels_average_grade():
	var loco = Game.load_json("res://data/locomotives/emd_gp38_2.json")
	var spec := LocoSpec.from_consist(loco, 1, {}, 0)
	spec.units = 1
	spec.unit_length_m = 200.0
	var p := TrackProfile.flat(2000)
	for i in p.elevations.size():          # flat to 1000 m, then 2% up
		var s := i * p.spacing
		p.elevations[i] = maxf(0.0, (s - 1000.0) * 0.02)
	var sim := TrainSim.new(spec, p, 1100)  # front 100 m onto the grade, rear on the flat
	assert_almost_eq(sim.train_grade(), 0.01, 0.001)


func test_heavy_train_can_climb_the_line():
	var era := Game.load_era("modern")
	var spec := Game.load_train(era)
	var route := Game.load_route(era.route)
	var p := TrackProfile.from_curve(RouteBuilder.build_curve(route["points"]))
	var sim := TrainSim.new(spec, p, 40)
	sim.set_handle(spec.power_notches)
	for i in 60 * 60 * 40:
		sim.step()
		if sim.s >= p.length:
			break
	assert_eq(sim.s, p.length, "five GP38-2s lift ten loaded cars to the top")


func test_card_and_journal_text_show_draft_and_sources():
	var e = Game.load_json("res://data/history/modern_flood_1983.json")
	assert_string_contains(HistoryCard.sources_line(e), "U.S. Geological Survey")
	var bb := Journal.detail_bbcode(e)
	assert_string_contains(bb, "DRAFT")
	assert_string_contains(bb, "[url=https://pubs.usgs.gov/")
	e["verified"] = true
	assert_false(Journal.detail_bbcode(e).contains("DRAFT"))


func test_engine_sound_level_follows_throttle():
	assert_eq(TrainAudio.engine_level(0, 5), 0.0)
	assert_eq(TrainAudio.engine_level(-3, 5), 0.0)
	assert_almost_eq(TrainAudio.engine_level(5, 5), 1.0, 1e-6)
	assert_almost_eq(TrainAudio.engine_level(2, 5), 0.4, 1e-6)


func test_every_photo_is_credited_with_rights():
	for f in DirAccess.get_files_at("res://data/history"):
		var d = Game.load_json("res://data/history/" + f)
		if d.get("image") != null:
			assert_true(d["image"]["source_url"].begins_with("https://www.loc.gov/"), f)
			assert_string_contains(d["image"]["rights"], "No known restrictions")
	var att := FileAccess.get_file_as_string("res://assets/ATTRIBUTION.md")
	for f in DirAccess.get_files_at("res://assets/history"):
		if f.ends_with(".jpg"):
			assert_string_contains(att, f, "%s is listed in ATTRIBUTION.md" % f)


func test_route_select_lists_valid_eras():
	var eras := Game.list_eras()
	assert_gt(eras.size(), 0)
	for e in eras:
		assert_eq(Era.validate(e).size(), 0, e["id"])
		assert_true(e.has("description") and e["description"] != "", "%s has a description for its card" % e["id"])
	var lines := RouteSelect.card_lines(eras[0], {"name": "Test line"}, "1 × Test", 6.3)
	assert_string_contains(lines[1], "Test line, 6.3 miles")

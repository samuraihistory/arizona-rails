extends GutTest

const TT := {
	"id": "t", "route": "r", "start_clock": "07:59:00", "default_limit_mph": 25,
	"placeholder": true, "needs_check": "test",
	"stops": [
		{"name": "A", "s": 40, "depart": "08:00:00"},
		{"name": "B", "s": 1000, "arrive": "08:02:00", "depart": "08:03:00"},
		{"name": "C", "s": 2000, "arrive": "08:05:00"},
	],
	"speed_limits": [{"from_s": 500, "to_s": 700, "mph": 15}, {"from_s": 600, "to_s": 800, "mph": 10}],
}


func test_parse_and_format_time():
	assert_eq(Timetable.parse_time("08:05:30"), 8 * 3600 + 5 * 60 + 30)
	assert_eq(Timetable.parse_time("08:05"), 8 * 3600 + 5 * 60)
	assert_eq(Timetable.parse_time("8h05"), -1)
	assert_eq(Timetable.format_time(8 * 3600 + 5 * 60 + 30.7), "08:05:30")


func test_valid_timetable_has_no_errors():
	assert_eq(Timetable.validate(TT).size(), 0)


func test_catches_out_of_order_stops_and_times():
	var bad := TT.duplicate(true)
	bad["stops"][2]["s"] = 900
	bad["stops"][2]["arrive"] = "07:00:00"
	var errors := Timetable.validate(bad)
	assert_true(errors.size() >= 2)


func test_limit_at_takes_lowest_overlapping_zone():
	var t := Timetable.from_dict(TT)
	assert_almost_eq(t.limit_at(100), 25 * Timetable.MPH_TO_MPS, 1e-6)
	assert_almost_eq(t.limit_at(550), 15 * Timetable.MPH_TO_MPS, 1e-6)
	assert_almost_eq(t.limit_at(650), 10 * Timetable.MPH_TO_MPS, 1e-6)
	assert_almost_eq(t.limit_at(750), 10 * Timetable.MPH_TO_MPS, 1e-6)


func test_lower_limits_ahead_lists_each_zone():
	var t := Timetable.from_dict(TT)
	var ahead := t.lower_limits_ahead(300, 400)
	assert_eq(ahead.size(), 2)
	assert_almost_eq(ahead[0]["dist"], 200.0, 1e-6)
	assert_almost_eq(ahead[1]["dist"], 300.0, 1e-6)
	assert_true(t.lower_limits_ahead(0, 100).is_empty())


func test_clock_starts_at_start_clock():
	var t := Timetable.from_dict(TT)
	assert_eq(Timetable.format_time(t.clock(90)), "08:00:30")


func test_game_timetable_is_valid():
	var d = Game.load_json("res://data/timetables/morenci_mine_railroad_placeholder.json")
	assert_eq(Timetable.validate(d).size(), 0)
	assert_true(d["placeholder"], "stays marked as a placeholder until real operations are chosen")

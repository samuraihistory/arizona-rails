extends GutTest


func test_placeholder_diesel_is_valid():
	var d = Game.load_json("res://data/locomotives/placeholder_diesel.json")
	assert_eq(LocoSpec.validate(d).size(), 0)


func test_converts_units():
	var s := LocoSpec.from_dict({
		"id": "x", "mass_t": 100, "consist_mass_t": 50, "max_tractive_effort_kn": 200,
		"power_kw": 1000, "max_speed_mph": 50, "power_notches": 5, "brake_notches": 8,
		"max_service_brake_mps2": 1.0, "emergency_brake_mps2": 1.3,
	})
	assert_eq(s.mass_kg, 150000.0)
	assert_eq(s.max_tractive_n, 200000.0)
	assert_eq(s.power_w, 1000000.0)
	assert_almost_eq(s.max_speed_mps, 22.352, 0.001)


func test_missing_and_bad_fields_reported():
	var errors := LocoSpec.validate({"id": "x", "mass_t": -5})
	assert_true(errors.size() > 5)
	assert_true(Array(errors).has("'mass_t' must be a positive number"))

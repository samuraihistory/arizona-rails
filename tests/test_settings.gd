extends GutTest


func test_defaults_and_round_trip():
	var s := Settings.new()
	assert_eq(s.quality, "auto")
	var t := Settings.from_dict(s.to_dict())
	assert_eq(t.to_dict(), s.to_dict())


func test_bad_values_are_clamped():
	var s := Settings.from_dict({"quality": "ultra", "ui_scale": 3.0, "music_volume": 7, "sfx_volume": -1})
	assert_eq(s.quality, "auto")
	assert_eq(s.ui_scale, 1.0)
	assert_eq(s.music_volume, 1.0)
	assert_eq(s.sfx_volume, 0.0)


func test_volume_db():
	assert_eq(Settings.volume_db(0.0), -80.0)
	assert_almost_eq(Settings.volume_db(1.0), 0.0, 0.001)


func test_auto_quality_choice():
	assert_eq(QualityManager.auto_choice(30.0), "chromebook")
	assert_eq(QualityManager.auto_choice(58.0), "desktop")


func test_every_preset_has_the_same_settings():
	var keys = QualityManager.PRESETS["desktop"].keys()
	for p in QualityManager.PRESETS:
		assert_eq(QualityManager.PRESETS[p].keys(), keys, p)

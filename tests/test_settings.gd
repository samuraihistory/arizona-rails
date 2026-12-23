extends GutTest


func test_defaults_and_round_trip():
	var s := Settings.new()
	assert_eq(s.quality, "auto")
	var t := Settings.from_dict(s.to_dict())
	assert_eq(t.to_dict(), s.to_dict())


func test_bad_values_are_clamped():
	var s := Settings.from_dict({"quality": "max", "ui_scale": 3.0, "music_volume": 7, "sfx_volume": -1, "version": 2})
	assert_eq(s.quality, "auto")
	assert_eq(s.ui_scale, 1.0)
	assert_eq(s.music_volume, 1.0)
	assert_eq(s.sfx_volume, 0.0)


func test_volume_db():
	assert_eq(Settings.volume_db(0.0), -80.0)
	assert_almost_eq(Settings.volume_db(1.0), 0.0, 0.001)


func test_old_quality_names_are_migrated():
	assert_eq(Settings.from_dict({"quality": "chromebook", "version": 2}).quality, "low")
	assert_eq(Settings.from_dict({"quality": "desktop", "version": 2}).quality, "high")


func test_saves_from_before_auto_go_back_to_auto():
	assert_eq(Settings.from_dict({"quality": "ultra"}).quality, "auto")
	assert_eq(Settings.from_dict({"quality": "ultra", "version": 2}).quality, "ultra")


func test_auto_steps_down_when_slow_and_up_when_fast():
	assert_eq(QualityManager.auto_choice("high", 6.0), "low")
	assert_eq(QualityManager.auto_choice("high", 45.0), "high")
	assert_eq(QualityManager.auto_choice("high", 70.0), "ultra")
	assert_eq(QualityManager.auto_choice("ultra", 20.0), "high")


func test_every_preset_has_the_same_settings():
	var keys = QualityManager.PRESETS["ultra"].keys()
	for p in QualityManager.PRESETS:
		assert_eq(QualityManager.PRESETS[p].keys(), keys, p)

extends GutTest


func test_defaults_and_round_trip():
	var s := Settings.new()
	assert_eq(s.quality, "ultra")
	var t := Settings.from_dict(s.to_dict())
	assert_eq(t.to_dict(), s.to_dict())


func test_bad_values_are_clamped():
	var s := Settings.from_dict({"quality": "max", "ui_scale": 3.0, "music_volume": 7, "sfx_volume": -1})
	assert_eq(s.quality, "ultra")
	assert_eq(s.ui_scale, 1.0)
	assert_eq(s.music_volume, 1.0)
	assert_eq(s.sfx_volume, 0.0)


func test_volume_db():
	assert_eq(Settings.volume_db(0.0), -80.0)
	assert_almost_eq(Settings.volume_db(1.0), 0.0, 0.001)


func test_old_quality_names_are_migrated():
	assert_eq(Settings.from_dict({"quality": "chromebook"}).quality, "low")
	assert_eq(Settings.from_dict({"quality": "desktop"}).quality, "high")
	assert_eq(Settings.from_dict({"quality": "auto"}).quality, "ultra")


func test_every_preset_has_the_same_settings():
	var keys = QualityManager.PRESETS["ultra"].keys()
	for p in QualityManager.PRESETS:
		assert_eq(QualityManager.PRESETS[p].keys(), keys, p)

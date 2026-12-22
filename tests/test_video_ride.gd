extends GutTest


func test_frame_for_picks_the_nearest_frame_inside_the_filmed_stretch():
	var s := PackedFloat64Array([100.0, 100.5, 101.0, 101.5])
	assert_eq(VideoRide.frame_for(s, 99.9), -1)
	assert_eq(VideoRide.frame_for(s, 101.6), -1)
	assert_eq(VideoRide.frame_for(s, 100.0), 0)
	assert_eq(VideoRide.frame_for(s, 100.2), 0)
	assert_eq(VideoRide.frame_for(s, 100.3), 1)
	assert_eq(VideoRide.frame_for(s, 101.5), 3)

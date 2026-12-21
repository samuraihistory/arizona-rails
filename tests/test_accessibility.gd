extends GutTest
## Text contrast for the HUD and cards (WCAG AA: 4.5:1 for normal text).

func _lum(c: Color) -> float:
	var ch := func(v: float) -> float: return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * ch.call(c.r) + 0.7152 * ch.call(c.g) + 0.0722 * ch.call(c.b)


func _ratio(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func test_dashboard_text_contrast():
	var bg := Color("2b1f17")
	for fg in [Color("efe3cc"), Color("e08a4a"), Color("4fa391"), Color("e86a58")]:
		assert_gt(_ratio(fg, bg), 4.5, fg.to_html())


func test_card_text_contrast():
	var bg := Color("efe3cc")
	for fg in [Color("2b1f17"), Color("b03a2e")]:
		assert_gt(_ratio(fg, bg), 4.5, fg.to_html())


func test_late_and_overshoot_have_text_not_just_color():
	assert_string_contains(ApproachPanel.time_text(-12.0), "Late")
	assert_string_contains(ApproachPanel.time_text(30.0), "Time left")

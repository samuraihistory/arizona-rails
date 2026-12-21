class_name RouteSelect
extends CanvasLayer
## Era and route picker shown at start. One card per data/eras/*.json.

signal chosen(era_id: String)
signal settings_requested

const BG := Color("1d1611")
const CARD := Color("2b1f17")
const PAPER := Color("efe3cc")
const COPPER := Color("e08a4a")
const VERDIGRIS := Color("4fa391")


static func card_lines(era: Dictionary, route: Dictionary, train_line: String, length_mi: float) -> PackedStringArray:
	return PackedStringArray([
		"%s  ·  %s" % [era["name"], era.get("years", "")],
		"%s, %.1f miles" % [route.get("name", era["route"]), length_mi],
		train_line,
		era.get("description", ""),
	])


func _ready() -> void:
	layer = 20
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	margin.add_child(col)
	var title := Label.new()
	title.text = "Arizona Rails: Copper Country"
	title.add_theme_font_override("font", UiFonts.title())
	title.add_theme_font_size_override("font_size", UiFonts.px(44))
	title.add_theme_color_override("font_color", COPPER)
	col.add_child(title)
	var sub := Label.new()
	sub.text = "Choose an era. Drive the line, stop on the marks, and collect history along the way."
	sub.add_theme_font_override("font", UiFonts.body())
	sub.add_theme_font_size_override("font_size", UiFonts.px(20))
	sub.add_theme_color_override("font_color", PAPER)
	col.add_child(sub)
	# Cards scroll if they don't fit (large text sizes, more eras).
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	var cards := VBoxContainer.new()
	cards.add_theme_constant_override("separation", 12)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cards)
	var first: Button = null
	for era in Game.list_eras():
		var b := _card(era)
		cards.add_child(b)
		if first == null:
			first = b
	var sb := Button.new()
	sb.text = "Settings (O): graphics, text size, captions, volume"
	sb.alignment = HORIZONTAL_ALIGNMENT_LEFT
	sb.pressed.connect(func(): settings_requested.emit())
	col.add_child(sb)
	var note := Label.new()
	note.text = "History text in this version is a draft and has not been fact-checked yet.   Esc returns here from a run."
	note.add_theme_color_override("font_color", PAPER.darkened(0.4))
	note.add_theme_font_size_override("font_size", UiFonts.px(15))
	col.add_child(note)
	if first:
		first.call_deferred("grab_focus")


func _text(t: String, font: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", UiFonts.px(size))
	l.add_theme_color_override("font_color", color)
	return l


func _card(era: Dictionary) -> Button:
	var route = Game.load_json("res://data/routes/%s.json" % era["route"])
	var t: Dictionary = era["train"]
	var loco = Game.load_json("res://data/locomotives/%s.json" % t["locomotive"])
	var train_line := "%d × %s%s" % [t["units"], loco.get("name", t["locomotive"]) if typeof(loco) == TYPE_DICTIONARY else t["locomotive"],
		(", %d cars" % t["cars"]) if t["cars"] > 0 else ""]
	var length_mi := 0.0
	if typeof(route) == TYPE_DICTIONARY:
		length_mi = TrackProfile.from_curve(RouteBuilder.build_curve(route["points"])).length * 0.000621371
	var lines := card_lines(era, route if typeof(route) == TYPE_DICTIONARY else {}, train_line, length_mi)
	var found := 0
	for id in era["history"]:
		if Game.is_discovered(id):
			found += 1
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 140 * Game.settings.ui_scale)
	for state in ["normal", "hover", "focus", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = CARD if state == "normal" else CARD.lightened(0.08)
		s.border_color = COPPER if state in ["focus", "hover"] else CARD.lightened(0.2)
		s.set_border_width_all(3 if state in ["focus", "hover"] else 1)
		s.set_corner_radius_all(4)
		b.add_theme_stylebox_override(state, s)
	# Card content: serif title with a date badge, details, and a journal progress bar.
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 22)
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 12)
	b.add_child(m)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	m.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	var title := _text(era["name"], UiFonts.title(), 30, COPPER)
	head.add_child(title)
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color("3a2b20")
	bs.set_corner_radius_all(10)
	bs.content_margin_left = 10
	bs.content_margin_right = 10
	bs.content_margin_top = 1
	bs.content_margin_bottom = 2
	badge.add_theme_stylebox_override("panel", bs)
	badge.add_child(_text(era.get("years", ""), UiFonts.hud(), 15, Color("b9a991")))
	head.add_child(badge)
	v.add_child(_text("%s  ·  %s" % [lines[1], lines[2]], UiFonts.hud(), 18, PAPER.darkened(0.1)))
	var desc := _text(lines[3], UiFonts.body(), 18, PAPER)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)
	var prog := HBoxContainer.new()
	prog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prog.add_theme_constant_override("separation", 12)
	v.add_child(prog)
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.max_value = maxi(era["history"].size(), 1)
	bar.value = found
	bar.custom_minimum_size = Vector2(220, 6)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track_s := StyleBoxFlat.new()
	track_s.bg_color = Color("3a2b20")
	track_s.set_corner_radius_all(3)
	var fill_s := StyleBoxFlat.new()
	fill_s.bg_color = VERDIGRIS
	fill_s.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", track_s)
	bar.add_theme_stylebox_override("fill", fill_s)
	prog.add_child(bar)
	prog.add_child(_text("Field journal  %d of %d" % [found, era["history"].size()], UiFonts.hud(), 15, Color("b9a991")))
	b.tooltip_text = "\n".join(lines)
	b.pressed.connect(func(): chosen.emit(era["id"]))
	return b

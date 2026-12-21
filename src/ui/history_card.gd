class_name HistoryCard
extends CanvasLayer
## History stop card: slides in when the train reaches a history zone.
## Shows title, perspective, short text and sources. Unverified entries carry a
## visible DRAFT label so nobody mistakes them for checked history.

const PANEL := Color(0.937, 0.89, 0.8, 0.97)     # parchment
const INK := Color("2b1f17")
const COPPER := Color("e08a4a")
const SHOW_SECONDS := 40.0
const PERSPECTIVE_LABEL := {
	"company": "Company", "workers": "Workers", "community": "Community",
	"environment": "Environment", "indigenous": "Indigenous peoples", "traveler": "Travelers",
}
const PERSPECTIVE_COLOR := {
	"company": Color("6b5a4a"), "workers": Color("a0522d"), "community": Color("4f7a91"),
	"environment": Color("4fa391"), "indigenous": Color("8a5a8c"), "traveler": Color("7a7a3a"),
}

const DASHBOARD_TOP := 175.0      ## px from the bottom the card must stay above

var _panel: PanelContainer
var _scroll: ScrollContainer
var _box: VBoxContainer
var _chip: Label
var _draft: Label
var _title: Label
var _image: TextureRect
var _caption: Label
var _text: Label
var _sources: Label
var _hint: Label
var _timer: Timer
var _queue: Array = []


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	var w := 400.0 * Game.settings.ui_scale
	_panel.offset_left = -(w + 50.0)
	_panel.offset_right = -20
	_panel.offset_top = 20
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = COPPER
	style.border_width_left = 6
	style.set_corner_radius_all(4)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	# Long cards (large text) scroll rather than cover the dashboard.
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(_scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(box)
	_box = box
	var top := HBoxContainer.new()
	box.add_child(top)
	_chip = _label(13, Color.WHITE)
	top.add_child(_chip)
	_draft = _label(13, Color("b03a2e"))
	_draft.text = "  DRAFT: not yet fact-checked"
	top.add_child(_draft)
	_title = _label(26, COPPER.darkened(0.25))
	_title.add_theme_font_override("font", UiFonts.title())
	box.add_child(_title)
	_image = TextureRect.new()
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.custom_minimum_size = Vector2(w, 140)
	box.add_child(_image)
	_caption = _label(11, INK.lightened(0.35))
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.custom_minimum_size = Vector2(w, 0)
	box.add_child(_caption)
	_text = _label(17, INK)
	_text.add_theme_font_override("font", UiFonts.body())
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(w, 0)
	box.add_child(_text)
	_sources = _label(12, INK.lightened(0.3))
	_sources.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sources.custom_minimum_size = Vector2(w, 0)
	box.add_child(_sources)
	_hint = _label(12, INK.lightened(0.45))
	_hint.text = "X to close · J to open the field journal"
	box.add_child(_hint)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_next)
	add_child(_timer)
	_panel.hide()


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", UiFonts.px(size))
	l.add_theme_color_override("font_color", color)
	return l


static func image_credit(img: Dictionary) -> String:
	return "%s. %s" % [img.get("caption", ""), img.get("credit", "")]


static func sources_line(entry: Dictionary) -> String:
	var names := []
	for s in entry.get("sources", []):
		names.append(s["source"])
	return "Sources: " + "; ".join(names)


func show_entry(entry: Dictionary) -> void:
	if _panel.visible:
		_queue.append(entry)
		return
	var p: String = entry.get("perspective", "")
	_chip.text = " %s " % PERSPECTIVE_LABEL.get(p, p).to_upper()
	var chip := StyleBoxFlat.new()
	chip.bg_color = PERSPECTIVE_COLOR.get(p, INK)
	chip.set_corner_radius_all(3)
	_chip.add_theme_stylebox_override("normal", chip)
	_draft.visible = not entry.get("verified", false)
	_title.text = entry["title"]
	_text.text = entry["text"]
	_sources.text = sources_line(entry)
	var img = entry.get("image")
	if typeof(img) == TYPE_DICTIONARY and ResourceLoader.exists(img["path"]):
		_image.texture = load(img["path"])
		# Keep the whole card above the dashboard: less room for the photo at larger text sizes.
		var max_h := 150.0 / Game.settings.ui_scale
		_image.custom_minimum_size.y = clampf(_image.custom_minimum_size.x * _image.texture.get_height() / _image.texture.get_width(), 70.0, max_h)
		_caption.text = image_credit(img)
		_image.show()
		_caption.show()
	else:
		_image.hide()
		_caption.hide()
	_panel.show()
	_fit_height.call_deferred()
	_timer.start(SHOW_SECONDS)


func _fit_height() -> void:
	var avail := get_viewport().get_visible_rect().size.y - DASHBOARD_TOP - 20.0 - 28.0 - 10.0
	_scroll.custom_minimum_size.y = minf(_box.get_combined_minimum_size().y, avail)
	_scroll.scroll_vertical = 0
	_panel.reset_size()


func _next() -> void:
	_panel.hide()
	if not _queue.is_empty():
		show_entry(_queue.pop_front())


func _unhandled_input(event: InputEvent) -> void:
	if _panel.visible and event.is_action_pressed("history_close"):
		_timer.stop()
		_next()
		get_viewport().set_input_as_handled()

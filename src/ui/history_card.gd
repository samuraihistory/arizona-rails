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

var _panel: PanelContainer
var _chip: Label
var _draft: Label
var _title: Label
var _text: Label
var _sources: Label
var _hint: Label
var _timer: Timer
var _queue: Array = []


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.offset_left = -450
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
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	_chip = _label(13, Color.WHITE)
	top.add_child(_chip)
	_draft = _label(13, Color("b03a2e"))
	_draft.text = "  DRAFT: not yet fact-checked"
	top.add_child(_draft)
	_title = _label(24, COPPER.darkened(0.25))
	box.add_child(_title)
	_text = _label(16, INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(400, 0)
	box.add_child(_text)
	_sources = _label(12, INK.lightened(0.3))
	_sources.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sources.custom_minimum_size = Vector2(400, 0)
	box.add_child(_sources)
	_hint = _label(12, INK.lightened(0.45))
	_hint.text = "H to close · J to open the field journal"
	box.add_child(_hint)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_next)
	add_child(_timer)
	_panel.hide()


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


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
	_panel.show()
	_timer.start(SHOW_SECONDS)


func _next() -> void:
	_panel.hide()
	if not _queue.is_empty():
		show_entry(_queue.pop_front())


func _unhandled_input(event: InputEvent) -> void:
	if _panel.visible and event.is_action_pressed("history_close"):
		_timer.stop()
		_next()
		get_viewport().set_input_as_handled()

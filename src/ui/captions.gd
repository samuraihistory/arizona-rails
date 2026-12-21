class_name Captions
extends CanvasLayer
## Text captions for sounds, for players who can't hear them. Lines fade after a few seconds.

const SHOW_S := 3.5
const MAX_LINES := 3

var _box: VBoxContainer
var _lines: Array = []   # [{label, t}]


func _ready() -> void:
	layer = 9      # above the cab, below the journal (10) and menus
	_box = VBoxContainer.new()
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_left = -300
	_box.offset_right = 300
	_box.offset_top = -280
	_box.offset_bottom = -190
	_box.alignment = BoxContainer.ALIGNMENT_END
	add_child(_box)


func say(text: String) -> void:
	if not Game.settings.captions:
		return
	for l in _lines:
		if l["label"].text == text:
			l["t"] = SHOW_S
			return
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", UiFonts.px(20))
	label.add_theme_color_override("font_color", Color.WHITE)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.7)
	bg.content_margin_left = 10
	bg.content_margin_right = 10
	label.add_theme_stylebox_override("normal", bg)
	_box.add_child(label)
	_lines.append({"label": label, "t": SHOW_S})
	while _lines.size() > MAX_LINES:
		_lines.pop_front()["label"].queue_free()


func _process(delta: float) -> void:
	for l in _lines.duplicate():
		l["t"] -= delta
		if l["t"] <= 0.0:
			l["label"].queue_free()
			_lines.erase(l)

class_name Journal
extends CanvasLayer
## Field journal: every history entry found so far, with full sources.
## J opens and closes it; the game pauses while it is open.

const BG := Color(0.11, 0.08, 0.06, 1.0)   # opaque: nothing from the cab shows through
const PAPER := Color("efe3cc")
const INK := Color("2b1f17")
const COPPER := Color("e08a4a")

var entries: Array = []          ## all entries of the era, in route order
var _root: Control
var _list: VBoxContainer
var _count: Label
var _detail: RichTextLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_root = PanelContainer.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := StyleBoxFlat.new()
	bg.bg_color = BG
	bg.content_margin_left = 40
	bg.content_margin_right = 40
	bg.content_margin_top = 30
	bg.content_margin_bottom = 30
	_root.add_theme_stylebox_override("panel", bg)
	add_child(_root)
	var outer := VBoxContainer.new()
	_root.add_child(outer)
	var head := HBoxContainer.new()
	outer.add_child(head)
	var title := Label.new()
	title.text = "FIELD JOURNAL"
	title.add_theme_font_size_override("font_size", UiFonts.px(30))
	title.add_theme_color_override("font_color", COPPER)
	title.add_theme_font_override("font", UiFonts.title())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_count = Label.new()
	_count.add_theme_color_override("font_color", PAPER)
	_count.add_theme_font_size_override("font_size", UiFonts.px(18))
	head.add_child(_count)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 24)
	outer.add_child(row)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 0)
	row.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var paper := PanelContainer.new()
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ps := StyleBoxFlat.new()
	ps.bg_color = PAPER
	ps.set_corner_radius_all(4)
	ps.content_margin_left = 24
	ps.content_margin_right = 24
	ps.content_margin_top = 20
	ps.content_margin_bottom = 20
	paper.add_theme_stylebox_override("panel", ps)
	row.add_child(paper)
	_detail = RichTextLabel.new()
	_detail.bbcode_enabled = true
	_detail.add_theme_color_override("default_color", INK)
	_detail.add_theme_font_size_override("normal_font_size", UiFonts.px(18))
	_detail.add_theme_font_override("normal_font", UiFonts.body())
	_detail.add_theme_font_override("bold_font", UiFonts.title())
	_detail.meta_clicked.connect(func(meta): OS.shell_open(str(meta)))
	paper.add_child(_detail)
	var hint := Label.new()
	hint.text = "J to close"
	hint.add_theme_color_override("font_color", PAPER.darkened(0.4))
	outer.add_child(hint)
	_root.hide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("journal") or (_root.visible and event.is_action_pressed("menu")):
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if _root.visible:
		_root.hide()
		get_tree().paused = false
	else:
		refresh()
		_root.show()
		get_tree().paused = true


func refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	var found := 0
	var first: Dictionary = {}
	for e in entries:
		var known := Game.is_discovered(e["id"])
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = e["title"] if known else "? ? ?   (not yet found)"
		b.disabled = not known
		if known:
			found += 1
			if first.is_empty():
				first = e
			b.pressed.connect(show_detail.bind(e))
		_list.add_child(b)
	_count.text = "%d of %d found" % [found, entries.size()]
	if first.is_empty():
		_detail.text = "Drive the line to discover history along the way."
	else:
		show_detail(first)
	# Keyboard: Up/Down move through found entries, Enter shows one.
	for b in _list.get_children():
		if b is Button and not b.disabled:
			b.call_deferred("grab_focus")
			break


static func detail_bbcode(e: Dictionary) -> String:
	var t := "[font_size=26][b]%s[/b][/font_size]\n" % e["title"]
	t += "[i]Perspective: %s[/i]\n" % HistoryCard.PERSPECTIVE_LABEL.get(e["perspective"], e["perspective"])
	if not e.get("verified", false):
		t += "[color=#b03a2e][b]DRAFT: not yet fact-checked.[/b][/color] To check: %s\n" % e.get("needs_check", "")
	var img = e.get("image")
	if typeof(img) == TYPE_DICTIONARY:
		t += "\n[img=420]%s[/img]\n[font_size=13]%s[/font_size]\n" % [img["path"], HistoryCard.image_credit(img)]
	t += "\n%s\n\n[b]Sources[/b]\n" % e["text"]
	for s in e["sources"]:
		var line: String = s["source"]
		if s.has("url"):
			line = "[url=%s]%s[/url]" % [s["url"], line]
		if s.has("what"):
			line += " (%s)" % s["what"]
		t += "• %s\n" % line
	return t


func show_detail(e: Dictionary) -> void:
	_detail.text = detail_bbcode(e)

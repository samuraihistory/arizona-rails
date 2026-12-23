class_name SettingsMenu
extends CanvasLayer
## Settings screen (O from anywhere, or the button on the route select screen).
## Every control works with the keyboard: arrows move, Enter or Space changes.

signal closed

const PAPER := Color("efe3cc")
const COPPER := Color("e08a4a")

var _panel: PanelContainer
var _first: Control
var _return_focus: Control


func _ready() -> void:
	_return_focus = get_viewport().gui_get_focus_owner()
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Heavy scrim so the screen behind doesn't compete with the controls.
	var scrim := ColorRect.new()
	scrim.color = Color(0.04, 0.025, 0.02, 0.86)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(560 * Game.settings.ui_scale, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.08, 0.06, 0.97)
	style.border_color = COPPER
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(24)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_panel.add_child(col)
	var title := Label.new()
	title.text = "Settings"
	title.add_theme_font_override("font", UiFonts.title())
	title.add_theme_font_size_override("font_size", UiFonts.px(32))
	title.add_theme_color_override("font_color", COPPER)
	col.add_child(title)
	var s: Settings = Game.settings
	_first = _choice(col, "Graphics", ["Auto (picks for this computer)", "Ultra (gaming PC)", "High", "Low (older computers)"],
		Settings.QUALITIES.find(s.quality), func(i): s.quality = Settings.QUALITIES[i])
	_choice(col, "Text size (cards, journal, menus)", ["100%", "125%", "150%"], Settings.UI_SCALES.find(s.ui_scale),
		func(i): s.ui_scale = Settings.UI_SCALES[i])
	_toggle(col, "Captions for sounds", s.captions, func(v): s.captions = v)
	_slider(col, "Music volume", s.music_volume, func(v): s.music_volume = v)
	_slider(col, "Sound effects volume", s.sfx_volume, func(v): s.sfx_volume = v)
	_toggle(col, "Show frame rate", s.show_fps, func(v): s.show_fps = v)
	_toggle(col, "Film mode (where filmed)", s.film, func(v): s.film = v)
	_toggle(col, "Film look (grade and grain)", s.film_look, func(v): s.film_look = v)
	var note := Label.new()
	note.text = "Graphics and text size apply from the next screen or run. Esc or O closes."
	note.add_theme_color_override("font_color", PAPER.darkened(0.35))
	note.add_theme_font_size_override("font_size", UiFonts.px(15))
	col.add_child(note)
	var done := Button.new()
	done.text = "Done"
	done.custom_minimum_size = Vector2(0, 44)
	done.add_theme_font_size_override("font_size", UiFonts.px(20))
	for state in ["normal", "hover", "focus", "pressed"]:
		var bs := StyleBoxFlat.new()
		bs.bg_color = Color("c86428") if state == "normal" else Color("e07a3a")
		bs.border_color = PAPER
		bs.set_border_width_all(2 if state == "focus" else 0)
		bs.set_corner_radius_all(4)
		done.add_theme_stylebox_override(state, bs)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		done.add_theme_color_override(c, Color("1a120d"))
	done.pressed.connect(close)
	col.add_child(done)
	_first.call_deferred("grab_focus")


func _row(col: Control, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(240, 0)
	l.add_theme_color_override("font_color", PAPER)
	l.add_theme_font_size_override("font_size", UiFonts.px(19))
	row.add_child(l)
	col.add_child(row)
	return row


func _choice(col: Control, text: String, items: Array, selected: int, on_change: Callable) -> Control:
	var ob := OptionButton.new()
	for it in items:
		ob.add_item(it)
	ob.select(maxi(selected, 0))
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.item_selected.connect(func(i): on_change.call(i); Game.apply_settings())
	_row(col, text).add_child(ob)
	return ob


func _toggle(col: Control, text: String, value: bool, on_change: Callable) -> void:
	var cb := CheckButton.new()
	cb.button_pressed = value
	cb.toggled.connect(func(v): on_change.call(v); Game.apply_settings())
	_row(col, text).add_child(cb)


func _slider(col: Control, text: String, value: float, on_change: Callable) -> void:
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = value
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(func(v): on_change.call(v); Game.apply_settings())
	_row(col, text).add_child(sl)


func close() -> void:
	Game.save_settings()
	closed.emit()
	if is_instance_valid(_return_focus):
		_return_focus.grab_focus()      # keyboard players land back where they were
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu") or event.is_action_pressed("settings"):
		get_viewport().set_input_as_handled()
		close()

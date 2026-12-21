class_name ApproachPanel
extends CanvasLayer
## Shown while closing in on a stop: time to the due arrival, distance to the
## stop mark, and a vertical gauge that fills toward the mark. The gauge zooms
## in for the last 100 ft so the final creep can be judged precisely.

const SHOW_FT := 2000.0
const UMBER := Color(0.17, 0.12, 0.09, 0.92)
const PARCHMENT := Color("efe3cc")
const COPPER := Color("e08a4a")
const VERDIGRIS := Color("4fa391")
const LATE := Color("c8473a")

var _panel: PanelContainer
var _time: Label
var _dist: Label
var _hint: Label
var _gauge: _Gauge


class _Gauge extends Control:
	var ft := 0.0
	var scale_ft := 600.0

	func _draw() -> void:
		var r := Rect2(Vector2(18, 4), Vector2(size.x - 36, size.y - 8))
		draw_rect(r, Color("2b1f17"))
		draw_rect(r, Color("e08a4a"), false, 2.0)
		var frac := clampf(1.0 - ft / scale_ft, 0.0, 1.0) if ft >= 0.0 else 1.0
		var fill := Rect2(r.position + Vector2(3, r.size.y * (1.0 - frac)), Vector2(r.size.x - 6, r.size.y * frac))
		draw_rect(fill, Color("4fa391") if ft >= 0.0 else Color("c8473a"))
		var font := ThemeDB.fallback_font
		for k in 5:
			var y := r.position.y + r.size.y * k / 4.0
			draw_line(Vector2(r.position.x - 6, y), Vector2(r.position.x, y), Color("efe3cc"), 1.0)
			var label := str(roundi(scale_ft * (1.0 - k / 4.0)))
			draw_string(font, Vector2(r.end.x + 4, y + 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("efe3cc"))
		draw_line(Vector2(r.position.x - 10, r.position.y + 1), Vector2(r.end.x + 2, r.position.y + 1), Color("c8473a"), 3.0)


## Gauge range: the whole approach, then the last 100 ft.
static func gauge_scale(ft: float) -> float:
	return 100.0 if ft < 100.0 else 600.0 if ft < 600.0 else SHOW_FT


static func time_text(seconds_left: float) -> String:
	if seconds_left >= 0.0:
		return "Time left  %d:%02d" % [int(seconds_left) / 60, int(seconds_left) % 60]
	return "Late  +%d s" % ceili(-seconds_left)


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.0
	_panel.anchor_right = 0.0
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 16
	_panel.offset_right = 200
	_panel.offset_top = -560
	_panel.offset_bottom = -186
	var style := StyleBoxFlat.new()
	style.bg_color = UMBER
	style.border_color = COPPER
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var box := VBoxContainer.new()
	_panel.add_child(box)
	_time = _label(20)
	box.add_child(_time)
	_dist = _label(26)
	_dist.add_theme_font_override("font", UiFonts.hud_bold())
	box.add_child(_dist)
	_gauge = _Gauge.new()
	_gauge.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_gauge)
	_hint = _label(15)
	_hint.text = "Stop at the mark"
	box.add_child(_hint)
	_panel.hide()


func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", PARCHMENT)
	return l


func update(sim: TrainSim, timetable: Timetable, monitor: RunMonitor) -> void:
	var stop := monitor.next_stop() if monitor else {}
	if stop.is_empty():
		_panel.hide()
		return
	var ft: float = (stop["s"] - sim.s) * 3.28084
	if ft > SHOW_FT or ft < -RunMonitor.STOP_ZONE_M * 3.28084:
		_panel.hide()
		return
	_panel.show()
	var left: float = stop["arrive"] - timetable.clock(sim.time)
	_time.text = time_text(left)
	_time.add_theme_color_override("font_color", PARCHMENT if left >= 0.0 else LATE)
	_dist.text = ("%d ft" % roundi(ft)) if ft >= 0.0 else ("%d ft past" % roundi(-ft))
	_gauge.ft = ft
	_gauge.scale_ft = gauge_scale(maxf(ft, 0.0))
	_gauge.queue_redraw()
	_hint.text = "Stop at the mark" if ft > 0.5 or absf(sim.v) > 0.05 else "Stopped"

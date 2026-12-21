class_name StopCard
extends CanvasLayer
## Short result card after each stop, and a summary at the end of the run.

const UMBER := Color(0.17, 0.12, 0.09, 0.94)
const PARCHMENT := Color("efe3cc")
const COPPER := Color("e08a4a")
const SHOW_SECONDS := 7.0

var _panel: PanelContainer
var _title: Label
var _body: Label
var _timer: Timer


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.offset_left = -230
	_panel.offset_right = 230
	_panel.offset_top = 24
	var style := StyleBoxFlat.new()
	style.bg_color = UMBER
	style.border_color = COPPER
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 12
	style.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var box := VBoxContainer.new()
	_panel.add_child(box)
	_title = Label.new()
	_title.add_theme_color_override("font_color", COPPER)
	_title.add_theme_font_size_override("font_size", UiFonts.px(24))
	box.add_child(_title)
	_body = Label.new()
	_body.add_theme_color_override("font_color", PARCHMENT)
	_body.add_theme_font_size_override("font_size", UiFonts.px(18))
	box.add_child(_body)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(func(): _panel.hide())
	add_child(_timer)
	_panel.hide()


static func describe(r: Dictionary) -> String:
	if r["missed"]:
		return "Missed the stop.\nScore 0"
	var ft: float = r["offset_ft"]
	var where := "On the mark" if absf(ft) < 0.5 else ("%.1f ft %s" % [absf(ft), "past the mark" if ft > 0 else "short"])
	var sec: float = r["seconds_off"]
	var when := "On time" if absf(sec) < 1.0 else ("%d s %s" % [roundi(absf(sec)), "late" if sec > 0 else "early"])
	var sc: Dictionary = r["score"]
	var notes := ""
	if r["overspeed_s"] > 0.0:
		notes += "\nOver the limit for %d s" % ceili(r["overspeed_s"])
	if r["eb_uses"] > 0:
		notes += "\nEmergency brake used"
	return "%s\n%s%s\nStop %d · Time %d · Driving %d  =  %d / 100" % [
		where, when, notes, sc["position"], sc["time"], sc["driving"], sc["total"]]


func show_stop(r: Dictionary) -> void:
	_title.text = r["stop"]
	_body.text = describe(r)
	_panel.show()
	_timer.start(SHOW_SECONDS)


func show_summary(summary: Dictionary) -> void:
	await get_tree().create_timer(SHOW_SECONDS).timeout
	_title.text = "Run complete"
	_body.text = "Score %d / %d" % [summary["total"], summary["possible"]]
	_timer.stop()
	_panel.show()

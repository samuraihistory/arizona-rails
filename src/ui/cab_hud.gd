extends CanvasLayer
## Cab dashboard: analog speedometer, one-handle notch strip, and readouts.
## Built in code so it stays easy to read and diff.

const MPS_TO_MPH := 2.236936
const M_TO_MI := 0.000621371

const UMBER := Color("2b1f17")
const PANEL := Color(0.17, 0.12, 0.09, 0.92)
const PARCHMENT := Color("efe3cc")
const COPPER := Color("e08a4a")
const VERDIGRIS := Color("4fa391")
const EMERGENCY := Color("e86a58")

var _speedo: Speedometer
var _notch_labels: Dictionary = {}   # handle int -> Label
var _readouts: Dictionary = {}       # key -> Label
var datum_m := 0.0                   # added to track heights to give real elevation
var timetable: Timetable
var _steam_line: Label
var _help: Label
var monitor: RunMonitor
var _built_for := ""
var _shown_handle := 999


func _ready() -> void:
	var bar := PanelContainer.new()
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -170
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_width_top = 3
	style.border_color = COPPER
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	bar.add_theme_stylebox_override("panel", style)
	add_child(bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	bar.add_child(row)

	_speedo = Speedometer.new()
	_speedo.custom_minimum_size = Vector2(150, 150)
	row.add_child(_speedo)

	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 10)
	row.add_child(mid)
	mid.add_child(_caption("CONTROLLER"))
	var strip := HBoxContainer.new()
	strip.name = "NotchStrip"
	strip.add_theme_constant_override("separation", 4)
	mid.add_child(strip)
	_steam_line = _caption("", 16)
	_steam_line.add_theme_color_override("font_color", PARCHMENT)
	_steam_line.visible = false
	mid.add_child(_steam_line)
	_help = _caption("Up/W power   Down/S brake   Space EB   N neutral   E/Q reverser   H horn   C camera   P autopilot   J journal   M music   Esc menu", 13)
	mid.add_child(_help)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 2)
	row.add_child(grid)
	for key in ["LIMIT", "NEXT", "REVERSER", "TO STOP", "GRADE", "DUE", "ELEVATION", "TIME"]:
		grid.add_child(_caption(key))
		var value := _value("--")
		grid.add_child(value)
		_readouts[key] = value


func _caption(text: String, size := 14) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", PARCHMENT.darkened(0.35))
	l.add_theme_font_size_override("font_size", size)
	return l


func _value(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", PARCHMENT)
	l.add_theme_font_size_override("font_size", 20)
	return l


func _build_strip(sim: TrainSim) -> void:
	var strip: HBoxContainer = find_child("NotchStrip", true, false)
	for c in strip.get_children():
		c.queue_free()
	_notch_labels.clear()
	for n in range(sim.min_handle(), sim.spec.power_notches + 1):
		var l := Label.new()
		l.text = sim.label_for(n)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(38, 40)
		l.add_theme_font_size_override("font_size", 16)
		strip.add_child(l)
		_notch_labels[n] = l
	_built_for = sim.spec.id
	_shown_handle = 999


func _notch_color(sim: TrainSim, n: int) -> Color:
	if n == sim.min_handle():
		return EMERGENCY
	if n < 0:
		return COPPER
	if n == 0:
		return PARCHMENT
	return VERDIGRIS


func show_state(sim: TrainSim) -> void:
	if _built_for != sim.spec.id:
		_build_strip(sim)
	_speedo.mph = absf(sim.v) * MPS_TO_MPH
	if sim.steam:
		if not _steam_line.visible:
			_steam_line.visible = true
			_help.text = "Up/W regulator   Down/S brake   Space EB   [ ] cutoff   F fireman auto/manual (T/G fire, I injector)   H whistle   C camera   J journal   Esc menu"
		_steam_line.text = steam_text(sim.steam)
	if sim.handle != _shown_handle:
		_style_strip(sim)
	_readouts["REVERSER"].text = ["R", "N", "F"][sim.reverser + 1]
	# Grade as the driver sees it: + is uphill in the direction the reverser points.
	var facing := -1.0 if sim.reverser < 0 else 1.0
	_readouts["GRADE"].text = "%+.1f%%" % (sim.profile.grade(sim.s) * 100.0 * facing)
	_readouts["ELEVATION"].text = "%d ft" % roundi((sim.profile.elevation(sim.s) + datum_m) * 3.28084)
	if timetable == null:
		_readouts["LIMIT"].text = "—"
		_readouts["TIME"].text = Timetable.format_time(sim.time)
		return
	var limit := timetable.limit_at(sim.s)
	var over := absf(sim.v) > limit + 0.45
	# Text as well as color, so overspeed is clear without seeing red.
	_readouts["LIMIT"].text = ("%d mph  OVER" if over else "%d mph") % roundi(limit * MPS_TO_MPH)
	_readouts["LIMIT"].add_theme_color_override("font_color", EMERGENCY if over else PARCHMENT)
	_speedo.limit_mph = limit * MPS_TO_MPH
	_readouts["TIME"].text = Timetable.format_time(timetable.clock(sim.time))
	var stop := monitor.next_stop() if monitor else {}
	if stop.is_empty():
		_readouts["NEXT"].text = "End of run"
		_readouts["TO STOP"].text = "—"
		_readouts["DUE"].text = "—"
		return
	_readouts["NEXT"].text = _short(stop["name"])
	var d: float = stop["s"] - sim.s
	var ft := d * 3.28084
	_readouts["TO STOP"].text = ("%d ft" % roundi(ft)) if absf(ft) < 2000.0 else ("%.2f mi" % (d * M_TO_MI))
	_readouts["DUE"].text = Timetable.format_time(stop["arrive"])


func _short(name: String) -> String:
	var i := name.find(" (")
	return name.substr(0, i) if i > 0 else name


func _style_strip(sim: TrainSim) -> void:
	_shown_handle = sim.handle
	for n in _notch_labels:
		var l: Label = _notch_labels[n]
		var col := _notch_color(sim, n)
		var on: bool = n == sim.handle
		var box := StyleBoxFlat.new()
		box.bg_color = col if on else UMBER
		box.border_color = col
		box.set_border_width_all(2 if on else 1)
		box.set_corner_radius_all(3)
		l.add_theme_stylebox_override("normal", box)
		l.add_theme_color_override("font_color", UMBER if on else col.darkened(0.15))


static func steam_text(m: SteamModel) -> String:
	var t := "Boiler %d psi · Glass %d%% · Cutoff %d%% · " % [
		roundi(m.pressure * 0.145038), roundi(m.water * 100.0), roundi(m.cutoff() * 100.0)]
	if m.auto_fireman:
		t += "Fireman auto"
	else:
		t += "Fire %d%% · Injector %s" % [roundi(m.firing * 100.0), "on" if m.injector_on else "off"]
	t += " · Coal %d%% · Water %d%%" % [roundi(100.0 * m.fuel_kg / m.fuel_max), roundi(100.0 * m.tender_water_kg / m.tender_water_max)]
	if m.water < 0.2:
		t += " · LOW WATER"
	return t

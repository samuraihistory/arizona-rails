class_name Speedometer
extends Control
## Round analog speed gauge drawn in code (0 to max_mph).

const START_DEG := 135.0
const SWEEP_DEG := 270.0

@export var max_mph := 70.0
@export var face := Color("2b1f17")
@export var ink := Color("efe3cc")
@export var accent := Color("e08a4a")

var mph := 0.0:
	set(value):
		mph = value
		queue_redraw()
var limit_mph := -1.0:      ## draws a red mark at the current speed limit; < 0 hides it
	set(value):
		if absf(value - limit_mph) > 0.01:
			limit_mph = value
			queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 2.0
	var font := ThemeDB.fallback_font
	draw_circle(c, r, face)
	draw_arc(c, r, 0, TAU, 64, accent, 2.0, true)
	var step := 10
	for mark in range(0, int(max_mph) + 1, 5):
		var ang := deg_to_rad(START_DEG + SWEEP_DEG * mark / max_mph)
		var dir := Vector2(cos(ang), sin(ang))
		var major := mark % step == 0
		draw_line(c + dir * (r - (12.0 if major else 6.0)), c + dir * (r - 2.0), ink, 2.0 if major else 1.0, true)
		if major:
			var label := str(mark)
			var fs := int(r * 0.16)
			var tsize := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
			draw_string(font, c + dir * (r - 26.0) - Vector2(tsize.x * 0.5, -fs * 0.35), label,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	if limit_mph >= 0.0:
		var la := deg_to_rad(START_DEG + SWEEP_DEG * clampf(limit_mph, 0.0, max_mph) / max_mph)
		var ld := Vector2(cos(la), sin(la))
		draw_line(c + ld * (r - 16.0), c + ld * (r - 1.0), Color("c8473a"), 5.0, true)
	var a := deg_to_rad(START_DEG + SWEEP_DEG * clampf(mph, 0.0, max_mph) / max_mph)
	draw_line(c, c + Vector2(cos(a), sin(a)) * (r - 14.0), accent, 3.0, true)
	draw_circle(c, 5.0, accent)
	var big := str(roundi(mph))
	var bfs := int(r * 0.32)
	var bsize := font.get_string_size(big, HORIZONTAL_ALIGNMENT_CENTER, -1, bfs)
	draw_string(font, c + Vector2(-bsize.x * 0.5, r * 0.55), big, HORIZONTAL_ALIGNMENT_LEFT, -1, bfs, ink)
	var unit := "mph"
	var ufs := int(r * 0.13)
	var usize := font.get_string_size(unit, HORIZONTAL_ALIGNMENT_CENTER, -1, ufs)
	draw_string(font, c + Vector2(-usize.x * 0.5, r * 0.75), unit, HORIZONTAL_ALIGNMENT_LEFT, -1, ufs, ink.darkened(0.3))

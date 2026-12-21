class_name Settings
extends RefCounted
## Player settings, saved to user://settings.json. Values are clamped on load so
## a hand-edited or old file can't break the game.

const QUALITIES := ["auto", "chromebook", "desktop"]
const UI_SCALES := [1.0, 1.25, 1.5]

var quality := "auto"
var ui_scale := 1.0
var captions := false
var music_volume := 0.6
var sfx_volume := 0.9
var show_fps := false


static func from_dict(d: Dictionary) -> Settings:
	var s := Settings.new()
	if QUALITIES.has(d.get("quality")):
		s.quality = d["quality"]
	var u := float(d.get("ui_scale", 1.0))
	s.ui_scale = UI_SCALES[0]
	for v in UI_SCALES:
		if absf(v - u) < 0.01:
			s.ui_scale = v
	s.captions = bool(d.get("captions", false))
	s.music_volume = clampf(float(d.get("music_volume", 0.6)), 0.0, 1.0)
	s.sfx_volume = clampf(float(d.get("sfx_volume", 0.9)), 0.0, 1.0)
	s.show_fps = bool(d.get("show_fps", false))
	return s


func to_dict() -> Dictionary:
	return {"quality": quality, "ui_scale": ui_scale, "captions": captions,
		"music_volume": music_volume, "sfx_volume": sfx_volume, "show_fps": show_fps}


## Linear 0..1 volume to decibels for an audio bus (0 = silent).
static func volume_db(v: float) -> float:
	return -80.0 if v <= 0.001 else linear_to_db(v)

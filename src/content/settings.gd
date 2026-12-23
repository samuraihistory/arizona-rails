class_name Settings
extends RefCounted
## Player settings, saved to user://settings.json. Values are clamped on load so
## a hand-edited or old file can't break the game.

const QUALITIES := ["auto", "ultra", "high", "low"]
## Names saved by earlier versions.
const OLD_QUALITIES := {"desktop": "high", "chromebook": "low"}
## Bumped when a change should reset the saved graphics choice (2: Auto became the default).
const VERSION := 2
const UI_SCALES := [1.0, 1.25, 1.5]

var quality := "auto"
var ui_scale := 1.0
var captions := false
var music_volume := 0.6
var sfx_volume := 0.9
var show_fps := false
var film := true             ## use an era's filmed ride where it has one
var film_look := true        ## film grade, grain and vignette over the 3D view


static func from_dict(d: Dictionary) -> Settings:
	var s := Settings.new()
	var q = d.get("quality")
	if int(d.get("version", 1)) < VERSION:
		q = "auto"                   # older saves: let Auto pick, after the Ultra default proved too heavy
	if QUALITIES.has(q):
		s.quality = q
	elif OLD_QUALITIES.has(q):
		s.quality = OLD_QUALITIES[q]
	var u := float(d.get("ui_scale", 1.0))
	s.ui_scale = UI_SCALES[0]
	for v in UI_SCALES:
		if absf(v - u) < 0.01:
			s.ui_scale = v
	s.captions = bool(d.get("captions", false))
	s.music_volume = clampf(float(d.get("music_volume", 0.6)), 0.0, 1.0)
	s.sfx_volume = clampf(float(d.get("sfx_volume", 0.9)), 0.0, 1.0)
	s.show_fps = bool(d.get("show_fps", false))
	s.film = bool(d.get("film", true))
	s.film_look = bool(d.get("film_look", true))
	return s


func to_dict() -> Dictionary:
	return {"quality": quality, "ui_scale": ui_scale, "captions": captions,
		"music_volume": music_volume, "sfx_volume": sfx_volume, "show_fps": show_fps, "film": film, "film_look": film_look,
		"version": VERSION}


## Linear 0..1 volume to decibels for an audio bus (0 = silent).
static func volume_db(v: float) -> float:
	return -80.0 if v <= 0.001 else linear_to_db(v)

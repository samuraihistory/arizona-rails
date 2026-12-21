class_name Era
extends RefCounted
## One era: which route, timetable, train, history entries, palette and music.
## Read from data/eras/<id>.json. Adding an era needs no engine changes.

var id := ""
var name := ""
var route := ""
var timetable := ""
var locomotive := ""
var units := 1
var car := ""
var cars := 0
var history: Array = []
var palette: Dictionary = {}
var music := ""
var scenery_set := ""


static func validate(d: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	for key in ["id", "name", "route", "timetable", "train", "history", "palette", "scenery_set", "ui_skin", "music", "needs_check"]:
		if not d.has(key):
			errors.append("missing '%s'" % key)
	if d.has("train"):
		var t: Dictionary = d["train"]
		for key in ["locomotive", "units", "car", "cars"]:
			if not t.has(key):
				errors.append("train missing '%s'" % key)
		if int(t.get("units", 0)) < 1:
			errors.append("train needs at least one locomotive")
	return errors


static func from_dict(d: Dictionary) -> Era:
	var e := Era.new()
	e.id = d["id"]
	e.name = d["name"]
	e.route = d["route"]
	e.timetable = d["timetable"]
	e.locomotive = d["train"]["locomotive"]
	e.units = int(d["train"]["units"])
	e.car = d["train"]["car"]
	e.cars = int(d["train"]["cars"])
	e.history = d["history"]
	e.palette = d["palette"]
	e.music = d["music"] if d["music"] != null else ""
	e.scenery_set = d["scenery_set"]
	return e

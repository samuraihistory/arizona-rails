class_name RunMonitor
extends RefCounted
## Watches a TrainSim against a Timetable: detects station stops, scores them
## (feet off the stop mark, seconds off the timetable, overspeed, emergency
## braking), and reports missed stops and the end of the run.

signal stop_scored(result: Dictionary)
signal run_finished(summary: Dictionary)

const M_TO_FT := 3.28084
const STOP_ZONE_M := 60.0       ## stopping within this of the mark counts as a stop
const SETTLE_S := 1.0           ## stopped this long before the stop is scored
const PERFECT_FT := 1.0         ## full position points within this
const ZERO_FT := 30.0           ## no position points beyond this
const ZERO_LATE_S := 90.0       ## no time points beyond this many seconds off
const MOVING_MPS := 0.5         ## the train must reach this speed before a stop counts

var timetable: Timetable
var next_index := 1             ## index of the next stop to serve (0 is the origin)
var results: Array = []
var finished := false
var _stopped_for := 0.0
var _overspeed_s := 0.0
var _eb_uses := 0
var _was_eb := false
var _moved := false             ## moved since the last scored stop (or the start)


func _init(p_timetable: Timetable) -> void:
	timetable = p_timetable


## Score one stop out of 100: position 50, time 30, driving 20.
static func score_stop(offset_m: float, seconds_off: float, overspeed_s: float, eb_uses: int) -> Dictionary:
	var ft := absf(offset_m) * M_TO_FT
	var pos := 50.0
	if ft > PERFECT_FT:
		pos = maxf(0.0, 50.0 * (1.0 - (ft - PERFECT_FT) / (ZERO_FT - PERFECT_FT)))
	var tm := maxf(0.0, 30.0 * (1.0 - absf(seconds_off) / ZERO_LATE_S))
	var drive := maxf(0.0, 20.0 - 2.0 * overspeed_s - 10.0 * eb_uses)
	return {"position": roundi(pos), "time": roundi(tm), "driving": roundi(drive),
		"total": roundi(pos) + roundi(tm) + roundi(drive)}


## For runs that start partway along the line: stops behind `s` are skipped, unscored.
func skip_behind(s: float) -> void:
	while next_index < timetable.stops.size() - 1 and timetable.stops[next_index]["s"] < s - STOP_ZONE_M:
		next_index += 1


func next_stop() -> Dictionary:
	return timetable.stops[next_index] if next_index < timetable.stops.size() else {}


## Call once per fixed sim step.
func observe(sim: TrainSim) -> void:
	if finished:
		return
	var speed := absf(sim.v)
	if speed >= MOVING_MPS:
		_moved = true
	if speed > timetable.limit_at(sim.s) + 0.45:      # 1 mph grace
		_overspeed_s += TrainSim.FIXED_DT
	if sim.is_emergency() and not _was_eb:
		_eb_uses += 1
	_was_eb = sim.is_emergency()

	var stop := next_stop()
	var offset: float = sim.s - stop["s"]           # + means past the mark
	if _moved and speed < TrainSim.STOP_EPS and absf(offset) <= STOP_ZONE_M:
		_stopped_for += TrainSim.FIXED_DT
		if _stopped_for >= SETTLE_S:
			_record(stop, offset, timetable.clock(sim.time - SETTLE_S), false)
	else:
		_stopped_for = 0.0
		if offset > STOP_ZONE_M or (sim.s >= sim.profile.length and next_index < timetable.stops.size()):
			_record(stop, offset, timetable.clock(sim.time), true)


func _record(stop: Dictionary, offset: float, arrived_clock: float, missed: bool) -> void:
	var seconds_off := arrived_clock - float(stop["arrive"])
	var r := {"stop": stop["name"], "index": next_index, "missed": missed,
		"offset_ft": offset * M_TO_FT, "seconds_off": seconds_off,
		"overspeed_s": _overspeed_s, "eb_uses": _eb_uses}
	if missed:
		r["score"] = {"position": 0, "time": 0, "driving": 0, "total": 0}
	else:
		r["score"] = score_stop(offset, seconds_off, _overspeed_s, _eb_uses)
	results.append(r)
	_overspeed_s = 0.0
	_eb_uses = 0
	_stopped_for = 0.0
	_moved = false
	next_index += 1
	stop_scored.emit(r)
	if next_index >= timetable.stops.size():
		finished = true
		run_finished.emit(summary())


func summary() -> Dictionary:
	var total := 0
	for r in results:
		total += r["score"]["total"]
	var possible := 100 * (timetable.stops.size() - 1)
	return {"total": total, "possible": possible, "stops": results.duplicate()}

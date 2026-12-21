class_name AutoDriver
extends RefCounted
## A simple automatic driver: keeps under speed limits, brakes for lower limits
## ahead and for the next stop mark, and waits for departure time. Used by tests
## to prove a timetable can be kept, and later for a demo mode.

const PLAN_DECEL := 0.35     ## m/s^2 it plans to brake at (well under full service)
const LOOKAHEAD_M := 800.0
const MARGIN := 0.9          ## aim this far under the limit (m/s)

var sim: TrainSim
var timetable: Timetable
var monitor: RunMonitor


func _init(p_sim: TrainSim, p_timetable: Timetable, p_monitor: RunMonitor) -> void:
	sim = p_sim
	timetable = p_timetable
	monitor = p_monitor


## Speed it wants right now (m/s).
func target_speed() -> float:
	var t := timetable.limit_at(sim.s) - MARGIN
	for ahead in timetable.lower_limits_ahead(sim.s, LOOKAHEAD_M):
		t = minf(t, sqrt(pow(ahead["mps"] - MARGIN, 2) + 2.0 * PLAN_DECEL * ahead["dist"]))
	var stop := monitor.next_stop()
	if not stop.is_empty():
		var d: float = stop["s"] - sim.s
		if d >= 0.0:
			t = minf(t, sqrt(2.0 * PLAN_DECEL * maxf(d - 0.3, 0.0)))
		elif d > -RunMonitor.STOP_ZONE_M:
			t = 0.0                                      # crept past the mark: stop here
	return t


func _waiting_to_depart() -> bool:
	# Sits at the origin, or at the last served stop, until its departure time.
	var last := monitor.next_index - 1
	if last < 0 or monitor.finished:
		return monitor.finished
	var st: Dictionary = timetable.stops[last]
	return st["depart"] >= 0 and timetable.clock(sim.time) < st["depart"] and absf(sim.s - st["s"]) < RunMonitor.STOP_ZONE_M


## Pick a handle position for this step.
func drive() -> void:
	if _waiting_to_depart():
		sim.set_handle(-sim.spec.brake_notches)
		return
	var target := target_speed()
	var err := sim.v - target
	if target < 0.3 and absf(sim.v) < 0.3:
		sim.set_handle(-sim.spec.brake_notches)          # hold at the stop
	elif err > 0.1:
		# Ask for the planned deceleration plus a correction for being over the curve,
		# and pick the brake notch that gives it on this train.
		var per_notch := sim.spec.service_brake_mps2 / sim.spec.brake_notches
		var needed := 0.8 * PLAN_DECEL + err * (2.0 if sim.v > 3.0 else 1.0)
		sim.set_handle(-clampi(ceili(needed / per_notch), 1, sim.spec.brake_notches))
	elif err < -1.0:
		sim.set_handle(sim.spec.power_notches)
	elif err < -0.3:
		sim.set_handle(mini(holding_notch() + 1, sim.spec.power_notches))
	elif target < 1.0:
		sim.set_handle(0)     # crawling into a stop: drift, let the grade and brakes finish it
	else:
		sim.set_handle(holding_notch() if sim.train_grade() > 0.0 else 0)


## Lowest power notch that holds the train's speed against grade and resistance.
func holding_notch() -> int:
	var needed := -sim.grade_force() + sim.resistance()
	if needed <= 0.0:
		return 0
	var per_notch := sim.spec.max_tractive_n / sim.spec.power_notches
	return clampi(ceili(needed / per_notch), 1, sim.spec.power_notches)

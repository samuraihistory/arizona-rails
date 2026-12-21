class_name Train
extends Node3D
## Places the placeholder locomotive body on the track at the sim's position `s`,
## reads the driver's controls, and holds the cab and chase cameras.

signal state_changed(sim: TrainSim)

var track: Track
var sim: TrainSim
var timetable: Timetable
var monitor: RunMonitor
var autopilot: AutoDriver   ## set while the demo driver is on (P)

@onready var cab_camera: Camera3D = $CabCamera
@onready var chase_camera: Camera3D = $ChaseCamera


func setup(p_track: Track, spec: LocoSpec, p_timetable: Timetable = null, start_override := -1.0) -> void:
	track = p_track
	timetable = p_timetable
	var start_s := 20.0
	if timetable:
		start_s = timetable.stops[0]["s"]
	if start_override >= 0.0:
		start_s = start_override
	sim = TrainSim.new(spec, TrackProfile.from_curve(track.curve), start_s)
	sim.set_handle(-spec.brake_notches)   # start stopped with full service brake, like a real cab
	if timetable:
		monitor = RunMonitor.new(timetable)
		sim.stepped.connect(monitor.observe)
	_place()


func _physics_process(delta: float) -> void:
	if sim == null:
		return
	if autopilot:
		autopilot.drive()
	if sim.advance(delta) > 0:
		_place()


func _unhandled_input(event: InputEvent) -> void:
	if sim == null or event.is_echo():
		return
	if autopilot and (event.is_action_pressed("handle_up") or event.is_action_pressed("handle_down")
			or event.is_action_pressed("emergency") or event.is_action_pressed("neutral")):
		autopilot = null                      # any handle input takes back control
	if event.is_action_pressed("handle_up"):
		sim.set_handle(sim.handle + 1)
	elif event.is_action_pressed("handle_down"):
		sim.set_handle(sim.handle - 1)
	elif event.is_action_pressed("emergency"):
		sim.set_handle(sim.min_handle())
	elif event.is_action_pressed("neutral"):
		sim.set_handle(0)
	elif event.is_action_pressed("reverser_forward"):
		sim.set_reverser(sim.reverser + 1)
	elif event.is_action_pressed("reverser_back"):
		sim.set_reverser(sim.reverser - 1)
	elif event.is_action_pressed("toggle_camera"):
		toggle_camera()
	elif event.is_action_pressed("autopilot") and monitor:
		autopilot = null if autopilot else AutoDriver.new(sim, timetable, monitor)
	else:
		return
	state_changed.emit(sim)


func _place() -> void:
	global_transform = track.global_transform * track.frame_at(sim.s)
	state_changed.emit(sim)


func toggle_camera() -> void:
	if cab_camera.current:
		chase_camera.make_current()
	else:
		cab_camera.make_current()

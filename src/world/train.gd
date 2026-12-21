class_name Train
extends Node3D
## Places the train on the track at the sim's position `s` (the front of the
## lead locomotive), reads the driver's controls, and holds the cab and chase
## cameras. Each vehicle sits on the curve by its two truck positions.

signal state_changed(sim: TrainSim)

var track: Track
var sim: TrainSim
var timetable: Timetable
var monitor: RunMonitor
var autopilot: AutoDriver   ## set while the demo driver is on (P)

const CAB_EYE := Vector3(0.65, 3.55, 3.9)     ## engineer's seat (right side), behind the short hood
const TRUCK_FROM_END := 2.8

var _vehicles: Array = []   ## [{node, offset (m from train front to vehicle front), length}]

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
	_build_consist(spec)
	var audio := TrainAudio.new()
	audio.sim = sim
	add_child(audio)
	cab_camera.position = CAB_EYE
	cab_camera.rotation = Vector3(deg_to_rad(-4.0), 0, 0)
	if timetable:
		monitor = RunMonitor.new(timetable)
		monitor.skip_behind(start_s)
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


func _build_consist(spec: LocoSpec) -> void:
	for v in _vehicles:
		v["node"].queue_free()
	_vehicles.clear()
	var mat := VehicleMeshes.material()
	var lead_mesh := VehicleMeshes.hood_unit(spec.unit_length_m, true)
	var loco_mesh := VehicleMeshes.hood_unit(spec.unit_length_m)
	var car_mesh := VehicleMeshes.tank_car(spec.car_length_m) if spec.cars > 0 else null
	var offset := 0.0
	for i in spec.units + spec.cars:
		var is_loco := i < spec.units
		var mi := MeshInstance3D.new()
		mi.mesh = (lead_mesh if i == 0 else loco_mesh) if is_loco else car_mesh
		mi.material_override = mat
		mi.top_level = true
		add_child(mi)
		var length := spec.unit_length_m if is_loco else spec.car_length_m
		_vehicles.append({"node": mi, "offset": offset, "length": length})
		offset += length + 0.6   # coupler gap


func _place() -> void:
	global_transform = track.global_transform * track.frame_at(sim.s)
	for v in _vehicles:
		var front: float = sim.s - v["offset"]
		var len: float = v["length"]
		var pf := track.frame_at(front - TRUCK_FROM_END)
		var pr := track.frame_at(front - len + TRUCK_FROM_END)
		var mid := track.frame_at(front - len / 2.0)
		var dir := pf.origin - pr.origin
		var t := mid
		if dir.length() > 0.5:
			t.basis = Basis.looking_at(dir, mid.basis.y)
		t.origin = (pf.origin + pr.origin) / 2.0
		v["node"].global_transform = track.global_transform * t
	state_changed.emit(sim)


func toggle_camera() -> void:
	if cab_camera.current:
		chase_camera.make_current()
	else:
		cab_camera.make_current()

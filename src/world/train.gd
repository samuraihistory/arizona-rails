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
var audio: TrainAudio

## Engineer's seat (right side) per locomotive model, in train coordinates (front at z = 0).
const CAB_EYES := {
	"hood_unit": Vector3(0.95, 3.5, 4.5),       # engineer's seat, behind the short hood
	"steam_2_8_0": Vector3(0.82, 2.8, 8.75),    # right front window, beside the boiler
	"steam_tank_0_4_0": Vector3(0.32, 1.95, 3.7),   # looking along the saddle tank
}
const TRUCK_FROM_END := 2.8

var _vehicles: Array = []
var _smokes: Array = []      ## StackSmoke on steam engines   ## [{node, offset (m from train front to vehicle front), length}]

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
	cab_camera.add_to_group("game_cameras")
	chase_camera.add_to_group("game_cameras")
	audio = TrainAudio.new()
	audio.sim = sim
	add_child(audio)
	cab_camera.position = CAB_EYES.get(spec.loco_model, CAB_EYES["hood_unit"])
	# Chase camera distance scales with the locomotive (tiny baby-gauge engines up to big diesels).
	var k := clampf(spec.unit_length_m / 18.0, 0.35, 1.0)
	chase_camera.position = Vector3(6.0, 14.0, 45.0) * k
	cab_camera.rotation = Vector3(deg_to_rad(-4.0), 0, 0)
	if timetable:
		monitor = RunMonitor.new(timetable)
		monitor.skip_behind(start_s)
		monitor.stop_scored.connect(func(r):
			if sim.steam and not r["missed"] and timetable.stops[r["index"]].get("water", false):
				sim.steam.refill_tender())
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
	elif sim.steam and event.is_action_pressed("cutoff_longer"):
		sim.steam.set_cutoff_index(sim.steam.cutoff_index - 1)
	elif sim.steam and event.is_action_pressed("cutoff_shorter"):
		sim.steam.set_cutoff_index(sim.steam.cutoff_index + 1)
	elif sim.steam and event.is_action_pressed("fireman_toggle"):
		sim.steam.auto_fireman = not sim.steam.auto_fireman
	elif sim.steam and not sim.steam.auto_fireman and event.is_action_pressed("fire_more"):
		sim.steam.firing = minf(1.0, snappedf(sim.steam.firing + 0.25, 0.25))
	elif sim.steam and not sim.steam.auto_fireman and event.is_action_pressed("fire_less"):
		sim.steam.firing = maxf(0.0, snappedf(sim.steam.firing - 0.25, 0.25))
	elif sim.steam and not sim.steam.auto_fireman and event.is_action_pressed("injector"):
		sim.steam.injector_on = not sim.steam.injector_on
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
	_smokes.clear()
	var mat := VehicleMeshes.material()
	var gauge := track.gauge
	var lead_mesh: Mesh
	var loco_mesh: Mesh
	if spec.loco_model == "steam_tank_0_4_0":
		lead_mesh = VehicleMeshes.steam_tank_0_4_0(spec.unit_length_m, gauge, true)
		loco_mesh = VehicleMeshes.steam_tank_0_4_0(spec.unit_length_m, gauge)
	elif spec.loco_model == "steam_2_8_0":
		lead_mesh = VehicleMeshes.steam_2_8_0(spec.unit_length_m, gauge, true)
		loco_mesh = VehicleMeshes.steam_2_8_0(spec.unit_length_m, gauge)
	else:
		lead_mesh = VehicleMeshes.hood_unit(spec.unit_length_m, true)
		loco_mesh = VehicleMeshes.hood_unit(spec.unit_length_m)
	var car_mesh: Mesh = null
	if spec.cars > 0:
		match spec.car_model:
			"ore_car": car_mesh = VehicleMeshes.ore_car(spec.car_length_m, gauge)
			"ore_car_empty": car_mesh = VehicleMeshes.ore_car_empty(spec.car_length_m, gauge)
			_: car_mesh = VehicleMeshes.tank_car(spec.car_length_m)
	var offset := 0.0
	var use_model := VehicleModels.has_model(spec.loco_model)
	for i in spec.units + spec.cars:
		var is_loco := i < spec.units
		var node: Node3D
		var anim: VehicleAnimator = null
		if is_loco and use_model:
			node = VehicleModels.instantiate(spec.loco_model)
			anim = VehicleAnimator.new(node)
			var stack = VehicleModels.MODELS[spec.loco_model].get("stack")
			if stack != null:
				var smoke := StackSmoke.new()
				smoke.position = stack
				node.add_child(smoke)
				_smokes.append(smoke)
		elif not is_loco and VehicleModels.has_model(spec.car_model):
			node = VehicleModels.instantiate(spec.car_model)
			anim = VehicleAnimator.new(node)
		else:
			var mi := MeshInstance3D.new()
			mi.mesh = (lead_mesh if i == 0 else loco_mesh) if is_loco else car_mesh
			mi.material_override = mat
			node = mi
		node.top_level = true
		add_child(node)
		var length := spec.unit_length_m if is_loco else spec.car_length_m
		_vehicles.append({"node": node, "offset": offset, "length": length, "anim": anim})
		offset += length + 0.6   # coupler gap


func _place() -> void:
	global_transform = track.global_transform * track.frame_at(sim.s)
	for v in _vehicles:
		var front: float = sim.s - v["offset"]
		var len: float = v["length"]
		var truck := minf(TRUCK_FROM_END, len * 0.18)
		var pf := track.frame_at(front - truck)
		var pr := track.frame_at(front - len + truck)
		var mid := track.frame_at(front - len / 2.0)
		var dir := pf.origin - pr.origin
		var t := mid
		if dir.length() > 0.5:
			t.basis = Basis.looking_at(dir, mid.basis.y)
		t.origin = (pf.origin + pr.origin) / 2.0
		v["node"].global_transform = track.global_transform * t
		if v["anim"]:
			v["anim"].update(sim.s)
	for sm in _smokes:
		sm.set_work(float(maxi(sim.handle, 0)) / maxf(sim.spec.power_notches, 1.0))
	state_changed.emit(sim)


func toggle_camera() -> void:
	if cab_camera.current:
		chase_camera.make_current()
	else:
		cab_camera.make_current()

class_name Train
extends Node3D
## Places a placeholder locomotive body on the track at the sim's position `s`.
## Holds the cab camera (driver's eye) and a chase camera.

signal position_changed(s: float, v: float)

const CAB_EYE := Vector3(-0.6, 3.3, -7.2)   ## left-hand driver seat, near the front
const CRUISE_MPS := 40.0 / 3.6

var track: Track
var motion: TrainMotion

@onready var cab_camera: Camera3D = $CabCamera
@onready var chase_camera: Camera3D = $ChaseCamera


func setup(p_track: Track) -> void:
	track = p_track
	motion = TrainMotion.new(track.length(), 0.0, CRUISE_MPS)
	_place()


func _physics_process(delta: float) -> void:
	if motion == null:
		return
	if motion.advance(delta) > 0:
		_place()


func _place() -> void:
	global_transform = track.global_transform * track.frame_at(motion.s)
	position_changed.emit(motion.s, motion.v)


func toggle_camera() -> void:
	if cab_camera.current:
		chase_camera.make_current()
	else:
		cab_camera.make_current()

class_name TrainMotion
extends RefCounted
## Pure 1D train motion along a track of known length.
## Milestone 1: constant cruise speed. Forces (tractive effort, grade, braking)
## arrive in Milestone 2. Advances only in fixed steps so runs are deterministic.

const FIXED_DT := 1.0 / 60.0

var s := 0.0            ## meters along the track
var v := 0.0            ## meters per second
var track_length := 0.0 ## meters
var _accumulator := 0.0


func _init(length_m: float, start_s := 0.0, speed_mps := 0.0) -> void:
	track_length = maxf(length_m, 0.0)
	s = clampf(start_s, 0.0, track_length)
	v = maxf(speed_mps, 0.0)


## Advance by one fixed step.
func step() -> void:
	s += v * FIXED_DT
	if s >= track_length:
		s = track_length
		v = 0.0


## Feed real frame time; runs as many fixed steps as fit. Returns steps run.
func advance(delta: float) -> int:
	_accumulator += delta
	var n := 0
	while _accumulator >= FIXED_DT:
		_accumulator -= FIXED_DT
		step()
		n += 1
	return n


func at_end() -> bool:
	return s >= track_length

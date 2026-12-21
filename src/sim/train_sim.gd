class_name TrainSim
extends RefCounted
## Pure 1D train physics along a TrackProfile, stepped at a fixed rate.
##
## One master handle in the Japanese-sim style:
##   handle > 0  power notch P1..Pn
##   handle = 0  neutral
##   handle < 0  brake notch B1..Bn
##   handle = -(brake_notches + 1)  emergency (EB)
## Reverser: 1 forward, 0 neutral, -1 reverse.

const FIXED_DT := 1.0 / 60.0
const G := 9.81
const CURVE_K := 0.6        ## curve resistance = m g K / radius (simple, rough)
const STOP_EPS := 0.01      ## m/s treated as stopped

signal stepped(sim: TrainSim)   ## after every fixed step (for RunMonitor and the like)

var spec: LocoSpec
var profile: TrackProfile
var s := 0.0
var v := 0.0                ## signed m/s, + toward increasing s
var handle := 0
var reverser := 1
var time := 0.0
var steam: SteamModel = null    ## set for steam locomotives
var _accumulator := 0.0


func _init(p_spec: LocoSpec, p_profile: TrackProfile, start_s := 0.0) -> void:
	spec = p_spec
	profile = p_profile
	s = clampf(start_s, 0.0, profile.length)
	if spec.kind == "steam":
		steam = SteamModel.from_dict(spec.raw)
		steam.scale(spec.units)


func min_handle() -> int:
	return -(spec.brake_notches + 1)


func set_handle(n: int) -> void:
	handle = clampi(n, min_handle(), spec.power_notches)


## Change direction only when stopped, as on a real locomotive. Returns true if changed.
func set_reverser(r: int) -> bool:
	if absf(v) >= STOP_EPS:
		return false
	reverser = clampi(r, -1, 1)
	return true


func is_emergency() -> bool:
	return handle == min_handle()


## Tractive force along +s (N).
func tractive_force() -> float:
	if handle <= 0 or reverser == 0:
		return 0.0
	if v * reverser >= spec.max_speed_mps:
		return 0.0
	var f := float(handle) / spec.power_notches
	if steam:
		return reverser * steam.tractive_effort(f, absf(v))
	var speed := maxf(absf(v), 0.5)
	return reverser * f * minf(spec.max_tractive_n, spec.power_w / speed)


## Grade force along +s (N). Negative when going uphill in +s.
## A long train feels the average grade under its whole length, not just at the front.
func grade_force() -> float:
	return -spec.mass_kg * G * train_grade()


func train_grade() -> float:
	var length := spec.train_length_m()
	if length <= 1.0:
		return profile.grade(s)
	var tail := s - length * reverser if reverser != 0 else s - length
	var a := clampf(minf(s, tail), 0.0, profile.length)
	var b := clampf(maxf(s, tail), 0.0, profile.length)
	if b - a < 1.0:
		return profile.grade(s)
	return (profile.elevation(b) - profile.elevation(a)) / (b - a)


## Magnitude of rolling, air and curve resistance (N).
func resistance() -> float:
	var r := spec.mass_kg * G * spec.rolling_resistance + spec.aero_drag * v * v
	var radius := profile.curve_radius(s)
	if radius < TrackProfile.STRAIGHT:
		r += spec.mass_kg * G * CURVE_K / radius
	return r


## Magnitude of brake force (N).
func brake_force() -> float:
	if handle >= 0:
		return 0.0
	if is_emergency():
		return spec.mass_kg * spec.emergency_brake_mps2
	return spec.mass_kg * spec.service_brake_mps2 * float(-handle) / spec.brake_notches


func step() -> void:
	var pull := tractive_force()
	if steam:
		steam.step(FIXED_DT, pull * v, maxf(float(handle) / spec.power_notches, 0.0))
	var drive := pull + grade_force()
	var hold := resistance() + brake_force()
	if absf(v) < STOP_EPS:
		if absf(drive) <= hold:
			v = 0.0
		else:
			v += (drive - signf(drive) * hold) / spec.mass_kg * FIXED_DT
	else:
		var v_new := v + (drive - signf(v) * hold) / spec.mass_kg * FIXED_DT
		# Brakes and friction can stop the train but never push it backwards.
		if signf(v_new) != signf(v) and absf(drive) <= hold:
			v_new = 0.0
		v = v_new
	s += v * FIXED_DT
	if s <= 0.0 or s >= profile.length:
		s = clampf(s, 0.0, profile.length)
		v = 0.0
	time += FIXED_DT
	stepped.emit(self)


## Feed real frame time; runs as many fixed steps as fit. Returns steps run.
func advance(delta: float) -> int:
	_accumulator += delta
	var n := 0
	while _accumulator >= FIXED_DT:
		_accumulator -= FIXED_DT
		step()
		n += 1
	return n


## Label for the current handle position: EB, B8..B1, N, P1..P5.
func handle_label() -> String:
	return label_for(handle)


func label_for(n: int) -> String:
	if n == min_handle():
		return "EB"
	if n < 0:
		return "B%d" % -n
	if n == 0:
		return "N"
	return ("R%d" if steam else "P%d") % n

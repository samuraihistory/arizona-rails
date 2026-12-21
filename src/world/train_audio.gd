class_name TrainAudio
extends Node
## Cab sounds driven by the sim.
## Diesel: engine loop (pitch and volume follow the throttle notch) and horn.
## Steam: exhaust chuffs timed to the driving wheels (four per turn), blower
## hiss, and whistle. Both: wheel and rail noise that follows speed.

const CHUFFS_PER_TURN := 4.0
const DRIVER_DIAMETER_M := 0.94

signal caption(text: String)

var sim: TrainSim
var _engine := AudioStreamPlayer.new()
var _rolling := AudioStreamPlayer.new()
var _horn := AudioStreamPlayer.new()
var _chuff := AudioStreamPlayer.new()
var _hiss := AudioStreamPlayer.new()
var _engine_level := 0.0
var _chuff_phase := 0.0
var _horn_db := -6.0
var _working := false
var _low_water_said := false


func _ready() -> void:
	var steam := sim != null and sim.steam != null
	_rolling.stream = _looped("res://assets/audio/rolling_loop.ogg")
	if steam:
		_horn.stream = load("res://assets/audio/steam_whistle.ogg")
		_chuff.stream = load("res://assets/audio/steam_chuff.ogg")
		_chuff.max_polyphony = 4
		_hiss.stream = _looped("res://assets/audio/steam_hiss_loop.ogg")
		_hiss.volume_db = -30.0
		_horn_db = -9.0
	else:
		_engine.stream = _looped("res://assets/audio/diesel_idle_loop.ogg")
		_engine.volume_db = -14.0
		_horn.stream = load("res://assets/audio/horn_chord.ogg")
	for p in [_engine, _rolling, _horn, _chuff, _hiss]:
		p.bus = "SFX"
		add_child(p)
	_horn.volume_db = _horn_db
	_rolling.volume_db = -60.0
	_rolling.play()
	if steam:
		_hiss.play()
	else:
		_engine.play()


static func _looped(path: String) -> AudioStream:
	var s: AudioStreamOggVorbis = load(path).duplicate()
	s.loop = true
	return s


## Engine level 0..1 from the handle: idle in neutral or braking, rising with power.
static func engine_level(handle: int, power_notches: int) -> float:
	return clampf(float(handle) / power_notches, 0.0, 1.0) if handle > 0 else 0.0


## Exhaust beats per second at a speed (m/s): four per turn of the driving wheels.
static func chuffs_per_second(speed: float) -> float:
	return absf(speed) / (PI * DRIVER_DIAMETER_M) * CHUFFS_PER_TURN


func _process(delta: float) -> void:
	if sim == null:
		return
	var speed := absf(sim.v)
	_rolling.pitch_scale = clampf(0.6 + speed / 18.0, 0.6, 1.6)
	_rolling.volume_db = -60.0 if speed < 0.2 else lerpf(-28.0, -8.0, clampf(speed / 12.0, 0.0, 1.0))
	if sim.steam:
		_steam_sounds(delta, speed)
		return
	var target := engine_level(sim.handle, sim.spec.power_notches)
	if target > _engine_level + 0.15:
		caption.emit("[Diesel engines rev up]")
	elif target < _engine_level - 0.3:
		caption.emit("[Engines drop to idle]")
	_engine_level = move_toward(_engine_level, target, delta * 0.35)      # diesels spool up slowly
	_engine.pitch_scale = 0.85 + 0.55 * _engine_level
	_engine.volume_db = lerpf(-16.0, -5.0, _engine_level)


func _steam_sounds(delta: float, speed: float) -> void:
	var regulator := engine_level(sim.handle, sim.spec.power_notches)
	_chuff_phase += chuffs_per_second(speed) * delta
	if _chuff_phase >= 1.0:
		_chuff_phase = fmod(_chuff_phase, 1.0)
		if speed > 0.05 and regulator > 0.0 and not _working:
			caption.emit("[Steam exhaust beats]")
		_working = speed > 0.05 and regulator > 0.0
		if not _low_water_said and sim.steam.water < 0.2:
			_low_water_said = true
			caption.emit("[Water glass low!]")
		if speed > 0.05:
			# Working hard: loud, sharp beats. Drifting (regulator shut): soft.
			_chuff.volume_db = lerpf(-30.0, -4.0, regulator * sim.steam.pressure_fraction())
			_chuff.pitch_scale = randf_range(0.92, 1.08)
			_chuff.play()
	_hiss.volume_db = lerpf(-34.0, -18.0, sim.steam.pressure_fraction() * (1.0 - regulator * 0.5))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("horn") and not event.is_echo():
		caption.emit("[Whistle]" if sim and sim.steam else "[Horn]")
		_horn.volume_db = _horn_db
		_horn.play()
	elif event.is_action_released("horn"):
		var tw := create_tween()
		tw.tween_property(_horn, "volume_db", -40.0, 0.25)
		tw.tween_callback(func(): _horn.stop(); _horn.volume_db = _horn_db)

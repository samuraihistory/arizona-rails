class_name TrainAudio
extends Node
## Cab sounds driven by the sim: diesel engine (pitch and volume follow the
## throttle notch), wheel/rail noise (follows speed), and the horn while held.

var sim: TrainSim
var _engine := AudioStreamPlayer.new()
var _rolling := AudioStreamPlayer.new()
var _horn := AudioStreamPlayer.new()
var _engine_level := 0.0


func _ready() -> void:
	_engine.stream = _looped("res://assets/audio/diesel_idle_loop.ogg")
	_rolling.stream = _looped("res://assets/audio/rolling_loop.ogg")
	_horn.stream = load("res://assets/audio/horn_chord.ogg")
	for p in [_engine, _rolling, _horn]:
		p.bus = "Master"
		add_child(p)
	_engine.volume_db = -14.0
	_rolling.volume_db = -60.0
	_horn.volume_db = -6.0
	_engine.play()
	_rolling.play()


static func _looped(path: String) -> AudioStream:
	var s: AudioStreamOggVorbis = load(path).duplicate()
	s.loop = true
	return s


## Engine level 0..1 from the handle: idle in neutral or braking, rising with power.
static func engine_level(handle: int, power_notches: int) -> float:
	return clampf(float(handle) / power_notches, 0.0, 1.0) if handle > 0 else 0.0


func _process(delta: float) -> void:
	if sim == null:
		return
	var target := engine_level(sim.handle, sim.spec.power_notches)
	_engine_level = move_toward(_engine_level, target, delta * 0.35)      # diesels spool up slowly
	_engine.pitch_scale = 0.85 + 0.55 * _engine_level
	_engine.volume_db = lerpf(-16.0, -5.0, _engine_level)
	var speed := absf(sim.v)
	_rolling.pitch_scale = clampf(0.6 + speed / 18.0, 0.6, 1.6)
	_rolling.volume_db = -60.0 if speed < 0.2 else lerpf(-28.0, -8.0, clampf(speed / 12.0, 0.0, 1.0))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("horn") and not event.is_echo():
		_horn.play()
	elif event.is_action_released("horn"):
		var tw := create_tween()
		tw.tween_property(_horn, "volume_db", -40.0, 0.25)
		tw.tween_callback(func(): _horn.stop(); _horn.volume_db = -6.0)

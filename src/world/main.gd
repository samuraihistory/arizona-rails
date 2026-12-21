extends Node3D
## Main scene: loads the route and wires World, Train and Cab together.

@export var route_id := "test_track"

@onready var track: Track = $World/Track
@onready var train: Train = $World/Train
@onready var cab: CanvasLayer = $Cab


func _ready() -> void:
	var route := Game.load_route(route_id)
	if route.is_empty():
		return
	track.build(route)
	train.position_changed.connect(func(s, v): cab.show_state(s, v, track.length()))
	train.setup(track)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		train.toggle_camera()

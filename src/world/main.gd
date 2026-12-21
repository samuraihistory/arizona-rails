extends Node3D
## Main scene: loads the route and locomotive, and wires World, Train and Cab together.

@export var route_id := "test_track"

@onready var track: Track = $World/Track
@onready var terrain: PlaceholderTerrain = $World/Terrain
@onready var train: Train = $World/Train
@onready var cab: CanvasLayer = $Cab


func _ready() -> void:
	var route := Game.load_route(route_id)
	if route.is_empty():
		return
	var spec := Game.load_locomotive(route.get("locomotive", ""))
	if spec == null:
		return
	track.build(route)
	terrain.build(track)
	train.state_changed.connect(cab.show_state)
	train.setup(track, spec)

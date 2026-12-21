extends Node3D
## Main scene: loads the route, its terrain and locomotive, and wires World, Train and Cab together.

@export var route_id := "morenci_mine_railroad"

@onready var track: Track = $World/Track
@onready var terrain: Terrain = $World/Terrain
@onready var placeholder_terrain: PlaceholderTerrain = $World/PlaceholderTerrain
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
	if route.has("terrain"):
		var info := Game.load_terrain(route["terrain"])
		if info.is_empty():
			return
		terrain.build(info)
		cab.datum_m = float(info["datum_m"])
		placeholder_terrain.queue_free()
	else:
		placeholder_terrain.build(track)
	train.state_changed.connect(cab.show_state)
	train.setup(track, spec)

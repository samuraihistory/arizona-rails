class_name VehicleModels
extends RefCounted
## Locomotive models built in Blender by tools/models/*.py (GLB in
## assets/models). Each model's materials are named for their role (Paint,
## Steel, Glass ...); here they are swapped for the game's materials, with the
## paint color per model. Moving parts are animated by VehicleAnimator.

const MODELS := {
	"hood_unit": {"path": "res://assets/models/gp38_2.glb", "paint": Color("4a524d")},
	# stack: top of the smokestack in model coordinates (forward is -Z)
	"steam_2_8_0": {"path": "res://assets/models/steam_2_8_0.glb", "paint": Color("1f1e1c"), "stack": Vector3(0, 3.6, -7.45)},
	"steam_tank_0_4_0": {"path": "res://assets/models/steam_tank_0_4_0.glb", "paint": Color("2a2f2a"), "stack": Vector3(0, 2.27, -2.0)},
	# cars, keyed by the rolling-stock "model" field
	"tank_car": {"path": "res://assets/models/tank_car.glb", "paint": Color("202224")},
	"ore_car": {"path": "res://assets/models/ore_car.glb", "paint": Color("5a3a28")},
	"ore_car_empty": {"path": "res://assets/models/ore_car_empty.glb", "paint": Color("4a3a2c")},
}

static var _mats := {}


static func has_model(id: String) -> bool:
	return MODELS.has(id) and ResourceLoader.exists(MODELS[id]["path"])


static func instantiate(id: String) -> Node3D:
	var info: Dictionary = MODELS[id]
	var root: Node3D = load(info["path"]).instantiate()
	_apply_materials(root, info["paint"])
	return root


static func _apply_materials(n: Node, paint: Color) -> void:
	if n is MeshInstance3D:
		var mesh: Mesh = n.mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i)
			var role := m.resource_name.get_slice(".", 0) if m else ""
			n.set_surface_override_material(i, material(role, paint))
	for c in n.get_children():
		_apply_materials(c, paint)


static func _painted(color: Color, rust := 0.35) -> ShaderMaterial:
	var m := VehicleMeshes.material()
	m.set_shader_parameter("use_paint", true)
	m.set_shader_parameter("paint", color)
	m.set_shader_parameter("rust_amount", rust)
	return m


static func _std(color: Color, rough: float, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	return m


## The game's material for a model material role.
static func material(role: String, paint: Color) -> Material:
	var key := role + paint.to_html()
	if _mats.has(key):
		return _mats[key]
	var m: Material
	match role:
		"Paint": m = _painted(paint, 0.12)
		"Seam": m = _painted(paint.darkened(0.5), 0.2)
		"Accent": m = _painted(Color("e08a4a"), 0.25)
		"Black": m = _painted(Color("1b1a19"), 0.3)
		"Smokebox": m = _painted(Color("262626"), 0.25)
		"Red": m = _painted(Color("6e2018"), 0.25)
		"Interior": m = _painted(Color("6f8772"), 0.12)
		"Floor": m = _painted(Color("3a3836"), 0.5)
		"Steel": m = _std(Color("7a756f"), 0.35, 0.85)
		"Brass": m = _std(Color("8c6f34"), 0.45, 0.85)       # aged brass, not polished gold
		"Grille": m = _std(Color("141414"), 0.5, 0.4)
		"Soot": m = _std(Color("0d0d0d"), 0.9)
		"Rubber": m = _std(Color("111111"), 0.9)
		"Seat": m = _std(Color("1c1c20"), 0.8)
		"Gauge": m = _std(Color("f0ece0"), 0.4)
		"Coal": m = _std(Color("0b0b0b"), 0.45, 0.2)
		"Ore": m = SurfaceTextures.triplanar("rock_face", 0.7, Color("b59a86"), 0.0, false, 0.0, true)
		"Placard": m = _std(Color("d8d4c8"), 0.6)
		"Reflector": m = _std(Color("e8e0c0"), 0.25, 0.3, 0.3)
		"Lamp": m = _std(Color("ffe2b0"), 0.2, 0.0, 2.5)
		"NumberBoard": m = _std(Color("e8e4d8"), 0.5, 0.0, 0.4)
		"Wood": m = SurfaceTextures.triplanar("weathered_brown_planks", 0.8, Color("b09a88"), 0.0, false, 0.0, true)
		"Glass":
			var g := _std(Color(0.62, 0.7, 0.75, 0.16), 0.04, 0.3)
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = g
		_: m = _painted(paint)
	_mats[key] = m
	return m

extends GutTest


func _find(n: Node, prefix: String, out: Array) -> Array:
	if String(n.name).begins_with(prefix):
		out.append(n)
	for c in n.get_children():
		_find(c, prefix, out)
	return out


func test_models_load_with_moving_parts():
	for id in ["hood_unit", "steam_2_8_0", "steam_tank_0_4_0", "tank_car", "ore_car", "ore_car_empty"]:
		assert_true(VehicleModels.has_model(id), id)
		var root := VehicleModels.instantiate(id)
		assert_gt(_find(root, "Wheel_r", []).size(), 1, id + " wheels")
		root.free()
	var steam := VehicleModels.instantiate("steam_2_8_0")
	assert_eq(_find(steam, "SideRod_", []).size(), 2)
	assert_eq(_find(steam, "MainRod_", []).size(), 2)
	assert_eq(_find(steam, "Crosshead_", []).size(), 2)
	steam.free()


func test_every_material_role_is_known():
	var known := ["Paint", "Seam", "Accent", "Black", "Smokebox", "Red", "Interior", "Floor", "Steel", "Brass", "Grille",
		"Soot", "Rubber", "Seat", "Gauge", "Coal", "Lamp", "NumberBoard", "Wood", "Glass", "Ore", "Placard", "Reflector"]
	for id in ["hood_unit", "steam_2_8_0", "steam_tank_0_4_0", "tank_car", "ore_car", "ore_car_empty"]:
		var root := VehicleModels.instantiate(id)
		for mi in _find(root, "", []):
			if mi is MeshInstance3D:
				for i in mi.mesh.get_surface_count():
					var role: String = mi.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
					assert_true(known.has(role), "%s uses unknown material %s" % [id, role])
		root.free()


func test_main_rod_keeps_its_length_and_crosshead_stays_level():
	var root := VehicleModels.instantiate("steam_2_8_0")
	var anim := VehicleAnimator.new(root)
	var rod: Node3D = _find(root, "MainRod_R", [])[0]
	var ch: Node3D = _find(root, "Crosshead_R", [])[0]
	var m := float(String(rod.name).get_slice("_m", 1)) / 1000.0
	var y0 := -1.0
	for d in [0.0, 0.3, 0.9, 1.7, 2.4]:
		anim.update(d)
		var tip := rod.transform * Vector3(0, 0, -m)
		assert_almost_eq(tip.distance_to(Vector3(rod.position.x, ch.position.y, ch.position.z)), 0.0, 0.02, "rod end at crosshead, d=%s" % d)
		if y0 < 0.0:
			y0 = ch.position.y
		assert_almost_eq(ch.position.y, y0, 0.001)
	root.free()

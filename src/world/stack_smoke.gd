class_name StackSmoke
extends GPUParticles3D
## Smoke from a steam engine's stack. Particles live in world space, so they
## trail behind as the train moves; more smoke when the regulator is open.

func _init() -> void:
	amount = 60
	lifetime = 6.0
	local_coords = false
	fixed_fps = 30
	visibility_aabb = AABB(Vector3(-30, -5, -60), Vector3(60, 40, 120))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 2.5
	pm.initial_velocity_max = 4.0
	pm.gravity = Vector3(0.3, 0.5, 0)            # buoyant, with a light breeze
	pm.damping_min = 0.6
	pm.damping_max = 1.0
	pm.scale_min = 0.6
	pm.scale_max = 1.1
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 3.2))
	var gt := CurveTexture.new()
	gt.curve = grow
	pm.scale_curve = gt
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.16, 0.15, 0.14, 0.75))
	ramp.set_color(1, Color(0.55, 0.53, 0.5, 0.0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(1.4, 1.4)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	puff.gradient = g
	mat.albedo_texture = puff
	quad.material = mat
	draw_pass_1 = quad


## work: 0 (drifting) .. 1 (regulator wide open).
func set_work(work: float) -> void:
	amount_ratio = 0.3 + 0.7 * clampf(work, 0.0, 1.0)

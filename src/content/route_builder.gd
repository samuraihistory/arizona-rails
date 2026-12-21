class_name RouteBuilder
extends RefCounted
## Validates route JSON and turns its control points into a Curve3D.
## No Node dependencies, so GUT can test it.


static func validate(route: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	for key in ["id", "name", "points"]:
		if not route.has(key):
			errors.append("missing '%s'" % key)
	if route.has("gauge_m") and (typeof(route["gauge_m"]) not in [TYPE_INT, TYPE_FLOAT] or float(route["gauge_m"]) < 0.4 or float(route["gauge_m"]) > 1.7):
		errors.append("'gauge_m' must be a track gauge in meters (0.4 to 1.7)")
	if not route.has("points"):
		return errors
	var points = route["points"]
	if typeof(points) != TYPE_ARRAY or points.size() < 2:
		errors.append("'points' must be an array of at least 2 points")
		return errors
	for i in points.size():
		var p = points[i]
		if typeof(p) != TYPE_ARRAY or p.size() != 3:
			errors.append("point %d must be [x, elevation, z]" % i)
			continue
		for c in p:
			if typeof(c) != TYPE_FLOAT and typeof(c) != TYPE_INT:
				errors.append("point %d has a non-number" % i)
				break
	return errors


## Smooth curve through the control points (Catmull-Rom style handles).
static func build_curve(points: Array, bake_interval := 1.0) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = bake_interval
	var pts: Array[Vector3] = []
	for p in points:
		pts.append(Vector3(p[0], p[1], p[2]))
	for i in pts.size():
		var prev := pts[maxi(i - 1, 0)]
		var next := pts[mini(i + 1, pts.size() - 1)]
		var tangent := (next - prev) / 6.0
		if i == 0 or i == pts.size() - 1:
			tangent = Vector3.ZERO
		curve.add_point(pts[i], -tangent, tangent)
	return curve

class_name TrackProfile
extends RefCounted
## Elevation and curvature sampled along the track at a fixed spacing.
## Answers grade(s) and curve_radius(s) without touching any Node.

const STRAIGHT := INF

var length := 0.0
var spacing := 5.0
var elevations := PackedFloat64Array()
var radii := PackedFloat64Array()   ## meters; INF on straight track


static func flat(p_length: float, p_spacing := 5.0) -> TrackProfile:
	return constant_grade(p_length, 0.0, p_spacing)


static func constant_grade(p_length: float, p_grade: float, p_spacing := 5.0) -> TrackProfile:
	var p := TrackProfile.new()
	p.length = p_length
	p.spacing = p_spacing
	var n := int(ceil(p_length / p_spacing)) + 1
	for i in n:
		p.elevations.append(i * p_spacing * p_grade)
		p.radii.append(STRAIGHT)
	return p


static func from_curve(curve: Curve3D, p_spacing := 5.0) -> TrackProfile:
	var p := TrackProfile.new()
	p.length = curve.get_baked_length()
	p.spacing = p_spacing
	var n := int(ceil(p.length / p_spacing)) + 1
	var pts: Array[Vector3] = []
	for i in n:
		pts.append(curve.sample_baked(minf(i * p_spacing, p.length)))
	for i in n:
		p.elevations.append(pts[i].y)
		p.radii.append(_radius(pts[maxi(i - 2, 0)], pts[i], pts[mini(i + 2, n - 1)]))
	return p


## Horizontal radius of the circle through three points (INF if nearly straight).
static func _radius(a: Vector3, b: Vector3, c: Vector3) -> float:
	var a2 := Vector2(a.x, a.z)
	var b2 := Vector2(b.x, b.z)
	var c2 := Vector2(c.x, c.z)
	var cross := (b2 - a2).cross(c2 - a2)
	if absf(cross) < 1e-3:
		return STRAIGHT
	var r := (a2.distance_to(b2) * b2.distance_to(c2) * c2.distance_to(a2)) / (2.0 * absf(cross))
	return STRAIGHT if r > 10000.0 else r


func elevation(s: float) -> float:
	var x := clampf(s, 0.0, length) / spacing
	var i := mini(int(x), elevations.size() - 2)
	return lerpf(elevations[i], elevations[i + 1], x - i)


## Rise over run (0.01 = 1% uphill in the direction of increasing s).
func grade(s: float) -> float:
	var a := clampf(s - spacing, 0.0, length)
	var b := clampf(s + spacing, 0.0, length)
	if b - a <= 0.0:
		return 0.0
	return (elevation(b) - elevation(a)) / (b - a)


func curve_radius(s: float) -> float:
	var i := clampi(roundi(clampf(s, 0.0, length) / spacing), 0, radii.size() - 1)
	return radii[i]

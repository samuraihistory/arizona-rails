class_name VehicleAnimator
extends RefCounted
## Turns a model's wheels and moves steam engines' rods as the train rolls.
## Part names come from tools/models/*.py:
##   Wheel_r<radius mm>_<id>
##   SideRod_<side>_c<crank mm>_p<phase deg>_w<wheel id>
##   MainRod_<side>_c<crank mm>_p<phase deg>_w<wheel id>_m<length mm>
##   Crosshead_<side>
## Geometry is in Godot axes: forward is -Z, up is +Y.

var _wheels: Array = []      ## [{node, r, basis}]
var _side_rods: Array = []   ## [{node, rest, c, phi, r}]
var _main_rods: Array = []   ## [{node, x, center, c, phi, r, m, crosshead}]


static func _num(part: String) -> float:
	return float(part.substr(1)) / 1000.0


func _init(root: Node3D) -> void:
	var by_name := {}
	_collect(root, by_name)
	var wheel_by_id := {}
	for nm in by_name:
		if nm.begins_with("Wheel_r"):
			var p: PackedStringArray = nm.split("_")
			var w = {"node": by_name[nm], "r": _num(p[1]), "basis": by_name[nm].transform.basis}
			_wheels.append(w)
			wheel_by_id[p[2]] = w
	for nm in by_name:
		var p: PackedStringArray = nm.split("_")
		if nm.begins_with("SideRod_") and p.size() >= 5:
			var w = wheel_by_id.get(p[4].substr(1))
			_side_rods.append({"node": by_name[nm], "rest": by_name[nm].position, "c": _num(p[2]),
				"phi": deg_to_rad(float(p[3].substr(1))), "r": w["r"] if w else 0.5})
		elif nm.begins_with("MainRod_") and p.size() >= 6:
			var w = wheel_by_id.get(p[4].substr(1))
			if w == null:
				continue
			_main_rods.append({"node": by_name[nm], "x": by_name[nm].position.x, "center": w["node"].position,
				"c": _num(p[2]), "phi": deg_to_rad(float(p[3].substr(1))), "r": w["r"], "m": _num(p[5]),
				"crosshead": by_name.get("Crosshead_" + p[1])})


func _collect(n: Node, out: Dictionary) -> void:
	if n is Node3D:
		out[String(n.name)] = n
	for c in n.get_children():
		_collect(c, out)


func is_empty() -> bool:
	return _wheels.is_empty()


## distance_m: how far this vehicle has rolled (the sim's s works).
func update(distance_m: float) -> void:
	for w in _wheels:
		w["node"].transform.basis = w["basis"] * Basis(Vector3.RIGHT, -distance_m / w["r"])
	for sr in _side_rods:
		var th: float = distance_m / sr["r"]
		var c: float = sr["c"]
		var phi: float = sr["phi"]
		sr["node"].position = sr["rest"] + Vector3(0, c * (cos(th + phi) - cos(phi)), -c * (sin(th + phi) - sin(phi)))
	for mr in _main_rods:
		var th: float = distance_m / mr["r"]
		var c: float = mr["c"]
		var ctr: Vector3 = mr["center"]
		var pin := Vector3(mr["x"], ctr.y + c * cos(th + mr["phi"]), ctr.z - c * sin(th + mr["phi"]))
		var dy := pin.y - ctr.y
		var m: float = mr["m"]
		var cross_z := pin.z - sqrt(maxf(m * m - dy * dy, 0.0))
		var dir := Vector3(0, ctr.y - pin.y, cross_z - pin.z)
		mr["node"].position = pin
		mr["node"].rotation = Vector3(atan2(dir.y, -dir.z), 0, 0)
		if mr["crosshead"]:
			var ch: Node3D = mr["crosshead"]
			ch.position = Vector3(ch.position.x, ctr.y, cross_z)

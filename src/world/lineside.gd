class_name Lineside
extends Node3D
## Trackside objects built from the timetable: platforms with a stop board at
## each stop mark, and speed-limit signs at the start and end of each zone.
## Placeholder shapes; real models come with the era art.

const SIDE := -3.4                ## meters left of the track centerline
const PLATFORM_LEN := 80.0
const MPS_TO_MPH := 2.236936

var _post_mat := _mat(Color("5a5550"))
var _board_mat := _mat(Color("efe3cc"))
var _platform_mat: Material = SurfaceTextures.triplanar("gravelly_sand", 2.0, Color("c8b8a8"))


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	m.metallic_specular = 0.0    # no glare at low viewing angles
	return m


func build(track: Track, timetable: Timetable) -> void:
	for c in get_children():
		c.queue_free()
	for st in timetable.stops:
		_platform(track, st["s"])
		_sign(track, st["s"], "STOP", Color("e86a58"), 1.2)
	for l in timetable.limits:
		_sign(track, l["from_s"], str(roundi(l["mps"] * MPS_TO_MPH)), Color("2b1f17"), 0.9)
		var resume := timetable.limit_at(l["to_s"] + 1.0)
		if resume > l["mps"]:
			_sign(track, l["to_s"], str(roundi(resume * MPS_TO_MPH)), Color("4fa391"), 0.9)


func _platform(track: Track, mark_s: float) -> void:
	# The train's cab stops at the mark, so the platform runs back along the train.
	var box := BoxMesh.new()
	box.size = Vector3(3.0, 0.9, 10.2)
	box.material = _platform_mat
	var s := mark_s - PLATFORM_LEN
	while s < mark_s + 5.0:
		var mi := MeshInstance3D.new()
		mi.mesh = box
		var t := track.frame_at(s + 5.0)
		t.origin += t.basis * Vector3(SIDE - 1.0, 0.45, 0)
		mi.transform = t
		add_child(mi)
		s += 10.0


func _sign(track: Track, s: float, text: String, color: Color, size: float) -> void:
	var t := track.frame_at(s)
	var root := Node3D.new()
	t.origin += t.basis * Vector3(SIDE, 0, 0)
	root.transform = t
	add_child(root)
	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.05
	pm.bottom_radius = 0.05
	pm.height = 2.6
	pm.material = _post_mat
	post.mesh = pm
	post.position = Vector3(0, 1.3, 0)
	root.add_child(post)
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size, size * 0.8, 0.05)
	bm.material = _board_mat
	board.mesh = bm
	board.position = Vector3(0, 2.6, 0)
	root.add_child(board)
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.outline_size = 0
	label.font_size = 96
	label.pixel_size = size / 300.0
	label.position = Vector3(0, 2.6, 0.04)     # +Z faces the approaching train
	root.add_child(label)

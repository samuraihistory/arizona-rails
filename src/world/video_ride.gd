class_name VideoRide
extends CanvasLayer
## Film mode: shows a pre-rendered (and AI-restyled) cab ride, picking the
## frame by the train's position s, like the real-video rail games. Speed up
## and the scenery moves faster; stop and the picture holds. Outside the
## filmed stretch the game falls back to the 3D world.
##
## A ride is a folder with ride.json ({"s": [s of each frame], "frame_pattern":
## "frame_%05d.jpg", ...}) and the frames. Folders are looked up in res://
## and next to the game's executable, so big rides can ship beside the .exe.

const CACHE_FRAMES := 48

var s_list := PackedFloat64Array()
var dir := ""
var pattern := "frame_%05d.png"
var _rect := TextureRect.new()
var _label := Label.new()
var _cache := {}          ## frame index -> ImageTexture
var _order: Array = []
var _shown := -1
var world: Node3D         ## hidden while the film covers the screen


static func find_dir(name: String) -> String:
	for base in ["res://assets/rides/", OS.get_executable_path().get_base_dir() + "/rides/", ""]:
		var d: String = base + name if base != "" else name
		if FileAccess.file_exists(d + "/ride.json"):
			return d
	return ""


func load_ride(path: String) -> bool:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path + "/ride.json"))
	if typeof(d) != TYPE_DICTIONARY or not d.has("s"):
		return false
	dir = path
	s_list = PackedFloat64Array(d["s"])
	pattern = d.get("frame_pattern", "frame_%05d.png")
	_label.text = d.get("label", "Film mode: rendered from real terrain and track")
	return s_list.size() > 1


func _ready() -> void:
	layer = -10                       # over the 3D world, under every HUD layer
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	# Always say what this is: a reconstruction, not historical footage.
	_label.position = Vector2(12, 8)
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)
	visible = false


## Index of the frame filmed nearest to s, or -1 outside the filmed stretch.
static func frame_for(s_values: PackedFloat64Array, s: float) -> int:
	var n := s_values.size()
	if n < 2 or s < s_values[0] or s > s_values[n - 1]:
		return -1
	var i := s_values.bsearch(s)
	if i <= 0:
		return 0
	if i >= n:
		return n - 1
	return i if s_values[i] - s < s - s_values[i - 1] else i - 1


func show_at(s: float) -> void:
	var i := frame_for(s_list, s)
	var on := i >= 0
	visible = on
	if world:
		world.visible = not on
	if not on or i == _shown:
		return
	_shown = i
	_rect.texture = _frame(i)
	# Read a few frames ahead so playback doesn't wait on the disk.
	for k in [1, 2, 3]:
		if i + k < s_list.size():
			_frame(i + k)


func _frame(i: int) -> Texture2D:
	if _cache.has(i):
		return _cache[i]
	var img := Image.load_from_file(dir + "/" + pattern % i)
	var tex: Texture2D = ImageTexture.create_from_image(img) if img else null
	_cache[i] = tex
	_order.append(i)
	while _order.size() > CACHE_FRAMES:
		_cache.erase(_order.pop_front())
	return tex

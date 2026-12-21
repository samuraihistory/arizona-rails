class_name PerfOverlay
extends CanvasLayer
## Frame rate and rendering counts, for checking performance on school machines.

var quality: QualityManager
var _label := Label.new()
var _t := 0.0


func _ready() -> void:
	layer = 30
	_label.position = Vector2(8, 4)
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)


func _process(delta: float) -> void:
	_t += delta
	visible = Game.settings.show_fps
	if not visible or _t < 0.5:
		return
	_t = 0.0
	_label.text = "%d fps · %d draw calls · %dk triangles · %s" % [
		Engine.get_frames_per_second(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
		quality.current if quality else "-"]

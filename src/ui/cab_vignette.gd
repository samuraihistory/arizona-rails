class_name CabVignette
extends CanvasLayer
## Soft dark frame around the top and sides of the view while in the cab,
## so the window reads as a physical opening. Hidden in the chase view.

const SHADER := """
shader_type canvas_item;
uniform float strength = 0.6;
void fragment() {
	// Distance outside an inset rectangle (top and sides only), so the frame is rounded and soft.
	float dx = max(0.0, abs(UV.x - 0.5) - 0.30) / 0.20;
	float dy = max(0.0, 0.26 - UV.y) / 0.26;
	float v = clamp(length(vec2(dx, dy)), 0.0, 1.0);
	COLOR = vec4(0.07, 0.045, 0.03, smoothstep(0.0, 1.0, v) * strength);
}
"""

var camera: Camera3D
var _rect := ColorRect.new()


func _ready() -> void:
	layer = 0          # under the HUD (Cab is layer 1) and cards
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	mat.shader = sh
	_rect.material = mat
	add_child(_rect)


func _process(_delta: float) -> void:
	visible = camera != null and camera.current

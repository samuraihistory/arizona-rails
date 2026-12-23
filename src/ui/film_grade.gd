class_name FilmGrade
extends CanvasLayer
## Full-screen film look over the 3D view (under every HUD layer), matched to
## the AI-restyled Chase Creek sample: faded warm-gray color, lifted shadows,
## a little haze, a soft vignette and moving film grain. Settings: "Film look".

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float desaturate = 0.22;
uniform float lift = 0.05;          // raises the blacks, like old film stock
uniform float fade = 0.92;          // compresses the highlights
uniform vec3 tint = vec3(1.02, 1.0, 0.95);  // gray-tan, not sepia
uniform float haze = 0.18;          // soft glow from a blurred copy
uniform float grain = 0.035;
uniform float vignette = 0.18;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec3 soft = textureLod(screen, SCREEN_UV, 2.5).rgb;
	c = mix(c, max(c, soft), haze);
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(c, vec3(l), desaturate) * tint;
	c = lift + c * (fade - lift);
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - vignette * dot(q, q) * 1.6;
	float g = hash(floor(FRAGCOORD.xy / 1.5) + fract(TIME * 23.0) * 91.7) - 0.5;
	c += g * grain;
	COLOR = vec4(c, 1.0);
}
"""

var _rect := ColorRect.new()


func _ready() -> void:
	layer = -5
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	mat.shader = sh
	_rect.material = mat
	add_child(_rect)


func _process(_delta: float) -> void:
	visible = Game.settings.film_look

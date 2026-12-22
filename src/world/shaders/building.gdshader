shader_type spatial;
// Buildings from map footprints, merged per cell. Vertex color = paint color;
// vertex alpha marks the kind: 1 = stucco house or shop, < 0.75 = mine or
// plant building in corrugated iron. Roofs (faces pointing up) are corrugated
// metal. Textures are CC0 scans projected triplanar in world space; their
// light and dark is kept and the color comes from the vertex color.
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

uniform sampler2D stucco_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stucco_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float stucco_tile_m = 2.5;
uniform float metal_tile_m = 2.0;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float lum(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

vec3 whiteout(vec3 t, vec3 n, int axis) {
	t = t * 2.0 - 1.0;
	if (axis == 0) { t = vec3(t.xy + n.zy, abs(t.z) * n.x); return t.zyx; }
	if (axis == 1) { t = vec3(t.xy + n.xz, abs(t.z) * n.y); return t.xzy; }
	t = vec3(t.xy + n.xy, abs(t.z) * n.z); return t;
}

void fragment() {
	vec3 n = normalize(wn);
	bool roof = n.y > 0.7;
	bool industrial = COLOR.a < 0.75;
	// Walls face along x or z: project onto the wall plane; roofs onto xz.
	int axis = roof ? 1 : (abs(n.x) > abs(n.z) ? 0 : 2);
	vec2 uv = axis == 0 ? wp.zy : (axis == 1 ? wp.xz : wp.xy);
	vec3 a;
	vec3 t;
	float r;
	if (roof) {
		vec2 u = uv / metal_tile_m;
		a = industrial ? texture(rust_alb, u).rgb : texture(metal_alb, u).rgb;
		t = industrial ? texture(rust_nrm, u).rgb : texture(metal_nrm, u).rgb;
		r = industrial ? 0.75 : 0.55;
	} else if (industrial) {
		vec2 u = uv / metal_tile_m;
		a = texture(metal_alb, u).rgb;
		t = texture(metal_nrm, u).rgb;
		r = 0.6;
	} else {
		vec2 u = uv / stucco_tile_m;
		a = texture(stucco_alb, u).rgb;
		t = texture(stucco_nrm, u).rgb;
		r = 0.92;
	}
	vec3 shade = vec3(clamp(lum(a) / 0.4, 0.35, 1.6));
	// Rust on industrial roofs keeps its own color.
	vec3 paint = pow(COLOR.rgb, vec3(2.2));      // vertex colors are written as sRGB
	vec3 col = (roof && industrial) ? a * 0.9 : paint * shade;
	ALBEDO = col;
	ROUGHNESS = r;
	METALLIC = (roof || industrial) ? 0.35 : 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(whiteout(t, n, axis)), 0.0)).xyz);
}

shader_type spatial;
// One CC0 PBR texture set, projected triplanar in world (or object) space with
// whiteout-blended normal maps, so meshes built in code need no UVs or tangents.
// Albedo is the texture times the tint, times the vertex color if enabled.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough : hint_roughness_gray, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tile_m = 1.0;
uniform float metallic = 0.0;
uniform float roughness_scale = 1.0;
uniform float normal_strength = 1.0;
uniform bool use_vertex_color = false;
uniform bool object_space = false;
uniform float desaturate = 0.0;    // 1 = use only the texture's light and dark, colored by tint/vertex color

varying vec3 tp;
varying vec3 tn;

void vertex() {
	if (object_space) {
		tp = VERTEX;
		tn = NORMAL;
	} else {
		tp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		tn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	}
}

void fragment() {
	vec3 n = normalize(tn);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	float s = 1.0 / tile_m;
	vec2 ux = tp.zy * s, uy = tp.xz * s, uz = tp.xy * s;
	vec3 c = texture(alb, ux).rgb * w.x + texture(alb, uy).rgb * w.y + texture(alb, uz).rgb * w.z;
	float r = texture(rough, ux).r * w.x + texture(rough, uy).r * w.y + texture(rough, uz).r * w.z;
	vec3 tx = texture(nrm, ux).rgb * 2.0 - 1.0;
	vec3 ty = texture(nrm, uy).rgb * 2.0 - 1.0;
	vec3 tz = texture(nrm, uz).rgb * 2.0 - 1.0;
	tx.xy *= normal_strength; ty.xy *= normal_strength; tz.xy *= normal_strength;
	tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
	vec3 nw = normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
	if (object_space) {
		nw = normalize((MODEL_MATRIX * vec4(nw, 0.0)).xyz);
	}
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(c, vec3(l) / 0.35, desaturate);
	vec3 col = c * tint.rgb;
	if (use_vertex_color) {
		col *= pow(COLOR.rgb, vec3(2.2));     // vertex colors are written as sRGB
	}
	ALBEDO = col;
	ROUGHNESS = clamp(r * roughness_scale, 0.05, 1.0);
	METALLIC = metallic;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}

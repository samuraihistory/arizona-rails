shader_type spatial;
// Locomotives and cars built in code. Vertex color = paint. A CC0 scan of
// weathered painted metal (object-space triplanar) adds wear and streaks,
// and rust shows through toward the bottom and on edges.
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

uniform sampler2D wear_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_m = 1.6;
uniform float rust_amount = 0.35;
uniform bool use_paint = false;              // models: paint color from here, not vertex colors
uniform vec4 paint : source_color = vec4(0.3, 0.3, 0.3, 1.0);

varying vec3 op;
varying vec3 on;

void vertex() {
	op = VERTEX;
	on = NORMAL;
}

float lum(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

void fragment() {
	vec3 n = normalize(on);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	float s = 1.0 / tile_m;
	vec2 ux = op.zy * s, uy = op.xz * s, uz = op.xy * s;
	vec3 wear = texture(wear_alb, ux).rgb * w.x + texture(wear_alb, uy).rgb * w.y + texture(wear_alb, uz).rgb * w.z;
	vec3 rust = texture(rust_alb, ux * 1.3).rgb * w.x + texture(rust_alb, uy * 1.3).rgb * w.y + texture(rust_alb, uz * 1.3).rgb * w.z;
	vec3 tx = texture(wear_nrm, ux).rgb * 2.0 - 1.0;
	vec3 ty = texture(wear_nrm, uy).rgb * 2.0 - 1.0;
	vec3 tz = texture(wear_nrm, uz).rgb * 2.0 - 1.0;
	tx = vec3(tx.xy * 0.6 + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy * 0.6 + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy * 0.6 + n.xy, abs(tz.z) * n.z);
	vec3 nw = normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);

	vec3 base = use_paint ? paint.rgb : pow(COLOR.rgb, vec3(2.2));
	// Keep the scan's light and dark (streaks, chips), not its red color.
	float grime = clamp(lum(wear) / 0.22, 0.45, 1.35);
	vec3 col = base * grime;
	// Rust: where the scan is darkest (chipped paint), more toward the bottom.
	float low = 1.0 - smoothstep(0.3, 1.8, op.y);
	float chip = smoothstep(0.12, 0.05, lum(wear));
	float r = clamp((chip + low * 0.5) * rust_amount, 0.0, 0.8);
	col = mix(col, rust * 0.6, r);
	ALBEDO = col;
	ROUGHNESS = mix(0.55, 0.9, r + (1.0 - grime) * 0.3);
	METALLIC = mix(0.25, 0.05, r);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(nw, 0.0)).xyz);
}

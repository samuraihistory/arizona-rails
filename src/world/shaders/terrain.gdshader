shader_type spatial;
// Real-terrain shader. Heights come from a 16-bit heightmap stored as RG8
// (R = high byte, G = low byte), decoded and bilinearly filtered by hand so it
// also works on WebGL 2 without float-texture filtering.
//
// Surface: CC0 photo-scanned PBR textures (Poly Haven). Cliffs use triplanar
// rock with normal maps; flats use dry ground, gravelly sand and red soil,
// mixed by large-scale noise. Rock strata are tinted in the poster palette
// (terracotta, sand, slate) banded by height. Eras with an aerial photo use
// it as the large-scale color, with the textures adding close-up detail.
// Uses 13 texture slots, under the 16 that WebGL 2 allows.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D heightmap : filter_nearest, repeat_disable;
uniform sampler2D aerial : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;

uniform sampler2D rock_a_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_a_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_b_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_b_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float size_m = 10000.0;
uniform float samples = 1024.0;
uniform float h_min = 0.0;
uniform float h_max = 1.0;
uniform bool use_aerial = true;     // false: textures only (historic eras; today's photo shows the modern mine)

uniform float rock_tile_m = 9.0;    // one rock texture repeat, meters
uniform float ground_tile_m = 4.0;
uniform float macro_tile_m = 37.0;  // second, larger sample that breaks up repetition
uniform float detail_fade_m = 1400.0;
uniform float normal_strength = 1.0;
uniform float photo_light = 0.25;   // aerial eras: how much of the photo's own shading is kept

// Poster palette for rock strata (sRGB hex given; source_color makes them linear).
uniform vec3 terracotta : source_color = vec3(0.651, 0.306, 0.196);   // #A64E32
uniform vec3 sand_tint : source_color = vec3(0.835, 0.620, 0.408);    // #D59E68
uniform vec3 slate : source_color = vec3(0.247, 0.267, 0.278);        // #3F4447
uniform float band_m = 22.0;
uniform float band_strength = 0.15;   // poster strata, kept faint (film look)
uniform float film_desaturate = 0.35; // gray-tan rock like the film reference
uniform float rubble = 0.7;           // broken rock on the flats

varying vec3 world_pos;
varying vec3 world_n;

float texel_h(ivec2 p) {
	int last = int(samples) - 1;
	p = clamp(p, ivec2(0), ivec2(last));
	vec2 rg = texelFetch(heightmap, p, 0).rg;
	float v = (floor(rg.r * 255.0 + 0.5) * 256.0 + floor(rg.g * 255.0 + 0.5)) / 65535.0;
	return mix(h_min, h_max, v);
}

float height_at(vec2 xz) {
	vec2 g = (xz + size_m * 0.5) / size_m * samples - 0.5;
	vec2 i = floor(g);
	vec2 f = g - i;
	ivec2 ii = ivec2(i);
	float a = texel_h(ii);
	float b = texel_h(ii + ivec2(1, 0));
	float c = texel_h(ii + ivec2(0, 1));
	float d = texel_h(ii + ivec2(1, 1));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = height_at(world.xz);
	float e = size_m / samples;
	float hx = height_at(world.xz + vec2(e, 0.0)) - height_at(world.xz - vec2(e, 0.0));
	float hz = height_at(world.xz + vec2(0.0, e)) - height_at(world.xz - vec2(0.0, e));
	NORMAL = normalize(vec3(-hx, 2.0 * e, -hz));
	world_pos = vec3(world.x, VERTEX.y, world.z);
	world_n = NORMAL;
}

// Triplanar weights, sharpened so faces take mostly one projection.
vec3 tri_w(vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	return w / (w.x + w.y + w.z);
}

vec3 tri_alb(sampler2D t, vec3 p, vec3 w, float s) {
	return texture(t, p.zy * s).rgb * w.x + texture(t, p.xz * s).rgb * w.y + texture(t, p.xy * s).rgb * w.z;
}

// Whiteout-blended triplanar normal mapping (world space).
vec3 tri_nrm(sampler2D t, vec3 p, vec3 n, vec3 w, float s) {
	vec3 tx = texture(t, p.zy * s).rgb * 2.0 - 1.0;
	vec3 ty = texture(t, p.xz * s).rgb * 2.0 - 1.0;
	vec3 tz = texture(t, p.xy * s).rgb * 2.0 - 1.0;
	tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
	return normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
}

// Top-down projection with normal map (flat ground).
vec3 top_nrm(sampler2D t, vec3 p, vec3 n, float s) {
	vec3 ty = texture(t, p.xz * s).rgb * 2.0 - 1.0;
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	return normalize(ty.xzy);
}

float lum(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

void fragment() {
	vec3 p = world_pos;
	vec3 n = normalize(world_n);
	float dist = length(p - CAMERA_POSITION_WORLD);
	float near = 1.0 - smoothstep(detail_fade_m * 0.4, detail_fade_m, dist);
	float up = n.y;
	float steep = smoothstep(0.97, 0.80, up);     // rock shows on gentler slopes too (film reference)

	float n2 = texture(detail, p.xz * 0.008).r;     // ~125 m blobs
	float n3 = texture(detail, p.xz * 0.0013).r;    // ~750 m regions

	// --- Rock (cliffs): two scans, triplanar, two scales.
	vec3 w = tri_w(n);
	float rs = 1.0 / rock_tile_m;
	float ms = 1.0 / macro_tile_m;
	float rock_pick = smoothstep(0.4, 0.6, n3);
	vec3 rock = mix(tri_alb(rock_a_alb, p, w, rs), tri_alb(rock_b_alb, p, w, rs), rock_pick);
	vec3 rock_macro = mix(tri_alb(rock_a_alb, p, w, ms), tri_alb(rock_b_alb, p, w, ms), rock_pick);
	rock = mix(rock, rock * rock_macro / max(vec3(lum(rock_macro)), vec3(0.05)) * 0.35, 0.5);
	vec3 rock_n = rock_pick < 0.5 ? tri_nrm(rock_a_nrm, p, n, w, rs) : tri_nrm(rock_b_nrm, p, n, w, rs);

	// Strata: tint the rock by bands that follow height, warped by noise.
	float b = (p.y + (n3 - 0.5) * 60.0 + (n2 - 0.5) * 8.0) / band_m;
	float bi = mod(floor(b), 4.0);
	float bt = smoothstep(0.82, 1.0, fract(b));
	vec3 bands[4] = vec3[4](terracotta, sand_tint, terracotta * 0.8, mix(slate, terracotta, 0.35));
	vec3 band = mix(bands[int(bi)], bands[int(mod(bi + 1.0, 4.0))], bt);
	float hf = clamp((p.y - h_min) / max(h_max - h_min, 1.0), 0.0, 1.0);
	band = mix(band, slate, smoothstep(0.55, 1.0, hf) * 0.5);
	rock = mix(rock, rock * band / max(lum(band), 0.05) * 0.45, band_strength);

	// --- Flats: dry rocky ground, gravelly sand and red soil.
	float gs = 1.0 / ground_tile_m;
	vec3 ground = texture(ground_alb, p.xz * gs).rgb;
	vec3 sand = texture(sand_alb, p.xz * gs * 0.8).rgb;
	vec3 soil = texture(soil_alb, p.xz * gs * 0.9).rgb;
	float w_sand = smoothstep(0.45, 0.7, n2) * (1.0 - smoothstep(0.6, 0.8, n3));
	float w_soil = smoothstep(0.55, 0.75, n3);
	vec3 flat_col = mix(mix(ground, sand, w_sand), soil, w_soil * 0.4) * 0.78;
	// Broken rock and rubble on the open ground, as in the film reference.
	vec3 rubble_col = texture(rock_b_alb, p.xz * gs * 0.7).rgb;
	float w_rubble = rubble * smoothstep(0.35, 0.65, texture(detail, p.xz * 0.05).r);
	flat_col = mix(flat_col, rubble_col * 0.95, w_rubble);
	// Darker, rockier patches break up the open ground.
	flat_col *= mix(0.82, 1.08, smoothstep(0.3, 0.7, texture(detail, p.xz * 0.03).r));
	vec3 flat_macro = texture(ground_alb, p.xz * ms).rgb;
	flat_col *= mix(1.0, lum(flat_macro) / 0.3, 0.35);
	vec3 flat_n = top_nrm(ground_nrm, p, n, gs);
	flat_n = normalize(mix(flat_n, top_nrm(sand_nrm, p, n, gs * 0.8), w_sand));
	flat_n = normalize(mix(flat_n, top_nrm(soil_nrm, p, n, gs * 0.9), w_soil));

	vec3 col = mix(flat_col, rock, steep);
	vec3 nw = normalize(mix(flat_n, rock_n, steep));

	// Far away, fade texture detail toward its average so it doesn't shimmer.
	vec3 far_col = mix(mix(vec3(0.33, 0.24, 0.16), vec3(0.42, 0.28, 0.2), w_soil), band * 0.55, steep);
	col = mix(far_col, col, near * 0.85 + 0.15);

	float baked = 0.0;
	if (use_aerial) {
		// The photo gives the true large-scale color; textures add close detail.
		vec3 photo = texture(aerial, (p.xz + size_m * 0.5) / size_m).rgb;
		photo = mix(photo, photo * vec3(1.1, 0.98, 0.86), 0.5);
		vec3 detail_ratio = col / max(vec3(lum(col)), vec3(0.04)) * (lum(col) / 0.28);
		vec3 photo_detail = photo * mix(vec3(1.0), clamp(detail_ratio, 0.3, 2.2), near * 0.6);
		col = mix(photo_detail, col, steep * 0.45);
		baked = photo_light * (1.0 - steep * 0.5);
	}

	// Film grade on the ground itself: less saturated, toward warm gray.
	col = mix(col, vec3(lum(col)) * vec3(1.02, 1.0, 0.95), film_desaturate);
	nw = normalize(mix(n, nw, normal_strength * (0.25 + 0.75 * near)));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ALBEDO = col * (1.0 - baked);
	EMISSION = col * baked * 0.4;
	ROUGHNESS = mix(0.95, 0.85, steep);
	SPECULAR = 0.3;
}

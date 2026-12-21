shader_type spatial;
// Real-terrain shader. Heights come from a 16-bit heightmap stored as RG8
// (R = high byte, G = low byte), decoded and bilinearly filtered by hand so it
// works on WebGL 2 without float-texture filtering. Albedo is aerial imagery.
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D heightmap : filter_nearest, repeat_disable;
uniform sampler2D aerial : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform float size_m = 10000.0;
uniform float samples = 1024.0;
uniform float h_min = 0.0;
uniform float h_max = 1.0;
uniform float detail_scale = 0.06;
uniform float detail_strength = 0.35;
uniform float photo_light = 0.55;   // how much the photo's own shading replaces scene lighting
uniform bool use_aerial = true;     // false: period ground colors (historic eras; today's photo shows the modern mine)
uniform vec3 soil = vec3(0.30, 0.22, 0.15);   // linear color values
uniform vec3 rock = vec3(0.25, 0.20, 0.17);
uniform vec3 scrub = vec3(0.14, 0.16, 0.09);
// Railway-poster palette for canyon walls: banded by height, warped by noise.
uniform vec3 terracotta : source_color = vec3(0.651, 0.306, 0.196);   // #A64E32
uniform vec3 sand : source_color = vec3(0.835, 0.620, 0.408);         // #D59E68
uniform vec3 sage : source_color = vec3(0.557, 0.604, 0.455);         // #8E9A74
uniform vec3 slate : source_color = vec3(0.247, 0.267, 0.278);        // #3F4447
uniform float band_m = 22.0;          // thickness of one rock band
uniform float poster_mix = 0.6;       // aerial eras: how much cliffs take the poster colors
uniform float poster_albedo = 0.55;   // the palette is poster-bright; real ground reflects less light

varying vec2 world_xz;
varying float up;
varying float height;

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
	world_xz = world.xz;
	VERTEX.y = height_at(world.xz);
	float e = size_m / samples;
	float hx = height_at(world.xz + vec2(e, 0.0)) - height_at(world.xz - vec2(e, 0.0));
	float hz = height_at(world.xz + vec2(0.0, e)) - height_at(world.xz - vec2(0.0, e));
	NORMAL = normalize(vec3(-hx, 2.0 * e, -hz));
	up = NORMAL.y;
	height = VERTEX.y;
}

void fragment() {
	vec2 uv = (world_xz + size_m * 0.5) / size_m;
	float n = texture(detail, world_xz * detail_scale).r;
	float steep = smoothstep(0.94, 0.72, up);
	float n2 = texture(detail, world_xz * detail_scale * 0.13).r;
	float n3 = texture(detail, world_xz * detail_scale * 0.021).r;
	// Strata: bands follow height, wobbling with large-scale noise.
	float b = (height + (n3 - 0.5) * 60.0 + (n2 - 0.5) * 8.0) / band_m;
	float i = mod(floor(b), 4.0);
	float t = smoothstep(0.82, 1.0, fract(b));
	vec3 bands[4] = vec3[4](terracotta, sand, terracotta * 0.8, mix(slate, terracotta, 0.35));
	vec3 c0 = bands[int(i)];
	vec3 c1 = bands[int(mod(i + 1.0, 4.0))];
	vec3 cliff = mix(c0, c1, t);
	// Higher walls darken toward slate.
	float hf = clamp((height - h_min) / max(h_max - h_min, 1.0), 0.0, 1.0);
	cliff = mix(cliff, slate, smoothstep(0.55, 1.0, hf) * 0.6);
	// Flats and gentle slopes: sand with sage scrub.
	vec3 flat_col = mix(sand, terracotta, 0.05 + 0.3 * n3);
	flat_col = mix(flat_col, sage, smoothstep(0.5, 0.72, n2) * 0.75);
	vec3 poster = mix(flat_col, cliff, steep) * poster_albedo;
	vec3 col;
	if (use_aerial) {
		vec3 photo = texture(aerial, uv).rgb;
		// Warm the photo a little everywhere; cliffs take the poster colors.
		photo = mix(photo, photo * vec3(1.12, 0.98, 0.84), 0.6);
		col = mix(photo, poster, steep * poster_mix);
	} else {
		col = poster;
	}
	col *= mix(1.0, 0.7 + 0.6 * n, detail_strength);
	float baked = use_aerial ? photo_light : 0.0;
	ALBEDO = col * (1.0 - baked);
	EMISSION = col * baked * 0.55;
	ROUGHNESS = 1.0;
}

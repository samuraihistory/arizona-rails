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

varying vec2 world_xz;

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
}

void fragment() {
	vec2 uv = (world_xz + size_m * 0.5) / size_m;
	vec3 col = texture(aerial, uv).rgb;
	float n = texture(detail, world_xz * detail_scale).r;
	col *= mix(1.0, 0.7 + 0.6 * n, detail_strength);
	ALBEDO = col * (1.0 - photo_light);
	EMISSION = col * photo_light * 0.55;
	ROUGHNESS = 1.0;
}

shader_type sky;
// Warm desert sky: pale dusty blue overhead, hazy ochre to pale peach at the
// horizon. Below the horizon a terracotta "ground" color, which the scene's
// ambient light picks up, so surfaces facing down get warm bounce light
// (a hemisphere light).

uniform vec3 top_color : source_color = vec3(0.56, 0.68, 0.78);
uniform vec3 mid_color : source_color = vec3(0.85, 0.72, 0.54);       // hazy ochre
uniform vec3 horizon_color : source_color = vec3(0.95, 0.83, 0.70);   // pale peach
uniform vec3 ground_color : source_color = vec3(0.62, 0.32, 0.20);    // terracotta bounce
uniform float energy = 1.0;
uniform float sun_size = 0.9995;

void sky() {
	float y = EYEDIR.y;
	vec3 col;
	if (y >= 0.0) {
		col = mix(horizon_color, mid_color, smoothstep(0.0, 0.08, y));
		col = mix(col, top_color, smoothstep(0.05, 0.38, y));
	} else {
		col = mix(horizon_color * 0.85, ground_color, smoothstep(0.0, 0.25, -y));
	}
	// Soft sun glow and disk.
	float d = dot(EYEDIR, LIGHT0_DIRECTION);
	col += LIGHT0_COLOR * (pow(max(d, 0.0), 64.0) * 0.25 + smoothstep(sun_size - 0.0004, sun_size, d) * 4.0) * float(LIGHT0_ENABLED);
	COLOR = col * energy;
}

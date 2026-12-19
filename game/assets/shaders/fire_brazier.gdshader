shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 core_color : source_color = vec4(1.0, 0.92, 0.55, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.46, 0.08, 1.0);
uniform vec4 tip_color : source_color = vec4(0.85, 0.12, 0.02, 1.0);
uniform float time_offset = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.2);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.08;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	// QuadMesh UV.y = 0 at top, 1 at bottom -> h = 1 at tip, 0 at base
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	float sway = sin(TIME * 7.5 + time_offset + h * 4.5) * 0.08 * h;
	VERTEX.x += sway;
	VERTEX.z += cos(TIME * 6.2 + time_offset + h * 3.8) * 0.06 * h;
}

void fragment() {
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	float side = abs(UV.x - 0.5) * 2.0;

	// Tapered flame silhouette: wide at base, flickering tongues upward
	float n = fbm(vec2(UV.x * 3.6 + sin(TIME * 2.1 + time_offset) * 0.25, UV.y * 2.8 + (TIME * 2.4 + time_offset)));
	float width_lim = mix(0.88, 0.14, pow(h, 0.9));
	float mask = smoothstep(width_lim, width_lim * 0.28, side) * smoothstep(0.0, 0.14, h) * (1.0 - smoothstep(0.55, 1.0, h));
	float tongue = smoothstep(0.26, 0.68, n + (1.0 - h) * 0.36) * mask;

	vec3 col = mix(tip_color.rgb, mid_color.rgb, smoothstep(0.15, 0.58, tongue));
	col = mix(col, core_color.rgb, smoothstep(0.62, 0.95, tongue) * (1.0 - h * 0.65));

	ALBEDO = col * 3.4;
	ALPHA = clamp(tongue * 1.15, 0.0, 1.0);
}

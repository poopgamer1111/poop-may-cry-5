shader_type canvas_item;

uniform float fire_intensity : hint_range(0.0, 2.0) = 1.15;
uniform vec4 inner_color : source_color = vec4(1.0, 0.92, 0.45, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.40, 0.06, 1.0);
uniform vec4 outer_color : source_color = vec4(0.85, 0.08, 0.04, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float edge_x = smoothstep(0.0, 0.14, uv.x) * smoothstep(1.0, 0.86, uv.x);
	float base_h = smoothstep(0.0, 0.72, uv.y);

	vec2 q1 = vec2(uv.x * 7.5, uv.y * 2.8 + TIME * 3.4);
	vec2 q2 = vec2(uv.x * 13.0 - 1.7, uv.y * 4.2 + TIME * 5.1);
	float n = noise(q1) * 0.62 + noise(q2) * 0.38;

	// Rising turbulent flame tongues fading cleanly at top edge
	float tongues = n * (0.45 + 0.75 * uv.y);
	float mask = smoothstep(0.28, 0.78, base_h + tongues - (1.0 - uv.y) * 0.82) * edge_x;
	float top_fade = smoothstep(0.0, 0.25, uv.y);
	float pulse = 0.88 + 0.18 * sin(TIME * 9.5 + uv.x * 6.0);

	float core = smoothstep(0.55, 0.96, uv.y * 0.95 + n * 0.32);
	vec3 col = mix(outer_color.rgb, mid_color.rgb, smoothstep(0.18, 0.65, mask * 0.9 + uv.y * 0.35));
	col = mix(col, inner_color.rgb, core * 0.85);
	col *= pulse * fire_intensity;

	COLOR = vec4(col, clamp(mask * top_fade * 0.96, 0.0, 1.0));
}

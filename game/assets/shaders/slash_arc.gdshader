shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 core_color : source_color = vec4(1.0, 0.92, 0.62, 1.0);
uniform vec4 edge_color : source_color = vec4(0.95, 0.34, 0.06, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.5;
uniform float emission_strength = 3.6;

void fragment() {
	// Sweeping crescent mask with crisp fast-moving head and tapering tail
	float head = progress * 1.32;
	float tail = head - 0.76;
	float lead_cut = 1.0 - smoothstep(head - 0.04, head + 0.025, UV.x);
	float trail_fade = pow(smoothstep(tail, head - 0.05, UV.x), 1.35);
	float arc_mask = trail_fade * lead_cut;

	// Tapered crescent blade width profile (sharp ends, fuller center)
	float u_span = clamp(smoothstep(tail, head, UV.x), 0.0, 1.0);
	float crescent_w = pow(sin(u_span * 3.1415926), 0.62);
	float y_centered = clamp(UV.y, 0.0, 1.0);
	float blade_profile = pow(sin(y_centered * 3.1415926), 0.78) * (0.45 + 0.55 * crescent_w);
	float hot_edge = smoothstep(0.66, 0.96, y_centered) * (1.0 - smoothstep(0.96, 1.0, y_centered) * 0.45);
	float streaks = 0.84 + 0.16 * sin(UV.x * 46.0 + UV.y * 24.0 - TIME * 20.0);
	float fade_out = 1.0 - smoothstep(0.62, 1.0, progress);

	float alpha = arc_mask * blade_profile * fade_out;
	vec3 hot_white = vec3(1.0, 0.98, 0.92);
	vec3 col = mix(edge_color.rgb, core_color.rgb, smoothstep(0.42, 0.86, y_centered));
	col = mix(col, hot_white, hot_edge * 0.62) * emission_strength * streaks;
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}

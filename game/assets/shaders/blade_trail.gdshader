shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 core_color : source_color = vec4(1.0, 0.94, 0.72, 1.0);
uniform vec4 tail_color : source_color = vec4(0.95, 0.34, 0.06, 1.0);
uniform float intensity = 3.1;

void fragment() {
	// UV.x: 0.0 newest leading edge -> 1.0 oldest fading tail
	// UV.y: 0.0 hilt -> 1.0 razor tip
	float age_fade = pow(clamp(1.0 - UV.x, 0.0, 1.0), 1.85);
	float tail_taper = smoothstep(0.0, 0.22 + UV.x * 0.26, UV.y);
	float tip_feather = 1.0 - smoothstep(0.92, 1.0, UV.y);
	float razor_edge = smoothstep(0.76, 0.95, UV.y) * (1.0 - smoothstep(0.95, 1.0, UV.y) * 0.35);
	float head_flash = smoothstep(0.14, 0.0, UV.x) * smoothstep(0.25, 0.95, UV.y);
	float streaks = 0.80 + 0.20 * sin(UV.x * 32.0 + UV.y * 22.0 - TIME * 26.0);
	float fine_fiber = 0.88 + 0.12 * sin(UV.y * 58.0 - UV.x * 14.0);

	vec3 base_col = mix(tail_color.rgb, core_color.rgb, smoothstep(0.22, 0.92, UV.y) * (1.0 - UV.x * 0.55));
	vec3 hot_white = vec3(1.0, 0.98, 0.92);
	vec3 col = mix(base_col, hot_white, clamp(razor_edge * 0.65 + head_flash * 0.70, 0.0, 1.0)) * intensity * streaks * fine_fiber;

	ALBEDO = col;
	ALPHA = clamp(age_fade * tail_taper * tip_feather * 0.94, 0.0, 1.0);
}

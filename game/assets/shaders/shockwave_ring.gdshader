shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 wave_color : source_color = vec4(1.0, 0.58, 0.16, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.25;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);

	float head = progress * 0.92;
	float ring = exp(-pow((r - head) * 24.0, 2.0));
	float inner_wake = exp(-pow((r - max(0.0, head - 0.12)) * 14.0, 2.0)) * 0.25;
	float streaks = 0.72 + 0.28 * sin(a * 16.0 + r * 14.0 - TIME * 12.0);
	float edge_fade = (1.0 - smoothstep(0.75, 1.0, r)) * smoothstep(0.04, 0.16, r);
	float life_fade = 1.0 - smoothstep(0.45, 1.0, progress);

	float intensity = (ring * 1.05 + inner_wake) * streaks * edge_fade * life_fade;
	vec3 col = mix(wave_color.rgb, vec3(1.0, 0.95, 0.80), clamp(ring * 0.65, 0.0, 1.0));
	ALBEDO = col * 1.55;
	ALPHA = clamp(intensity, 0.0, 0.78);
}

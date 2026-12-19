shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 crack_color : source_color = vec4(1.0, 0.52, 0.14, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.2;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);

	float j1 = abs(sin(a * 7.0 + sin(r * 14.0) * 1.4));
	float j2 = abs(sin(a * 11.0 - r * 9.0));
	float cracks = smoothstep(0.90, 0.99, j1) + smoothstep(0.92, 0.995, j2) * 0.75;
	float rad_mask = smoothstep(0.04, 0.15, r) * (1.0 - smoothstep(0.56, 0.98, r));

	// Fast initial shock ring (0..0.28), then persistent cooling magma scar fading gently (0.58..1.0)
	float burst_p = clamp(progress / 0.28, 0.0, 1.0);
	float ring = exp(-pow((r - burst_p * 0.92) * 14.0, 2.0)) * (1.0 - smoothstep(0.20, 0.36, progress));
	float cool = 1.0 - smoothstep(0.58, 1.0, progress);
	float heat = mix(0.35, 1.0, 1.0 - smoothstep(0.08, 0.65, progress));

	float alpha = clamp((cracks * rad_mask * 0.90 * cool) + ring * 0.70, 0.0, 0.92);
	vec3 cooled_col = mix(crack_color.rgb * 0.45, crack_color.rgb, heat);
	ALBEDO = cooled_col * (2.2 * heat + ring * 1.2);
	ALPHA = alpha;
}
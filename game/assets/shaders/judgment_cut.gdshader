shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec4 slash_color : source_color = vec4(0.55, 0.82, 1.0, 1.0);
uniform vec4 rift_color : source_color = vec4(0.14, 0.06, 0.34, 1.0);
uniform float life_ratio : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	float fresnel = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	float b1 = abs(sin((UV.x * 6.0 + UV.y * 5.0 + TIME * 14.0) * 3.14159));
	float b2 = abs(sin((UV.x * -7.0 + UV.y * 6.0 - TIME * 18.0) * 3.14159));
	float cuts = smoothstep(0.982, 0.999, b1) + smoothstep(0.982, 0.999, b2);
	float env = sin(clamp(life_ratio, 0.0, 1.0) * 3.14159);
	float alpha = clamp((fresnel * 0.24 + cuts * 0.36 + 0.03) * env, 0.0, 0.45);
	ALBEDO = mix(rift_color.rgb, slash_color.rgb * 2.2, clamp(fresnel * 0.5 + cuts, 0.0, 1.0));
	ALPHA = alpha;
}

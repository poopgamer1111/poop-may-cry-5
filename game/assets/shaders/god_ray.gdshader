shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 ray_color : source_color = vec4(1.0, 0.78, 0.46, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 0.16;

void fragment() {
	float v_fade = smoothstep(0.0, 0.18, UV.y) * (1.0 - smoothstep(0.35, 1.0, UV.y));
	float h_fade = sin(UV.x * 3.14159);
	h_fade = pow(clamp(h_fade, 0.0, 1.0), 1.6);
	float fres = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.3);
	float shimmer = 0.85 + 0.15 * sin(TIME * 1.6 + UV.x * 12.0);
	ALBEDO = ray_color.rgb * 1.35;
	ALPHA = clamp(v_fade * h_fade * fres * intensity * shimmer, 0.0, 0.22);
}
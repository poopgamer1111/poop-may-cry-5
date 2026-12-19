shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec4 base_color : source_color = vec4(0.12, 0.022, 0.022, 1.0);
uniform vec4 vein_color : source_color = vec4(1.0, 0.38, 0.08, 1.0);
uniform float pulse_speed = 2.8;

void fragment() {
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.3);
	float edge_fade = smoothstep(0.45, 0.98, UV.y);
	float pulse = 0.78 + 0.22 * sin(TIME * pulse_speed - UV.y * 3.5);
	float glow = clamp((fres * 0.85 + edge_fade * 0.32) * pulse, 0.0, 1.4);

	ALBEDO = mix(base_color.rgb, vec3(0.42, 0.08, 0.03), fres * 0.65);
	ROUGHNESS = 0.42;
	METALLIC = 0.14;
	EMISSION = vein_color.rgb * glow * 1.55;
}

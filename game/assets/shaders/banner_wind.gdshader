shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float wind_strength = 0.16;

void vertex() {
	float v = clamp(UV.y, 0.0, 1.0);
	float phase = TIME * 2.8 + NODE_POSITION_WORLD.x * 0.7 + NODE_POSITION_WORLD.z * 0.5;
	float wave = sin(phase - v * 4.5) * 0.65 + cos(phase * 1.7 - v * 7.0) * 0.35;
	VERTEX.z += wave * wind_strength * pow(v, 1.35);
	VERTEX.x += cos(phase * 1.3 - v * 3.0) * wind_strength * 0.25 * pow(v, 1.5);
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	ALBEDO = t.rgb;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = 0.84;
	METALLIC = 0.12;
}

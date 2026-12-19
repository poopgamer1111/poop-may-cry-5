shader_type fog;

uniform vec4 fog_color : source_color = vec4(0.14, 0.18, 0.28, 1.0);
uniform float density_scale : hint_range(0.0, 0.6) = 0.14;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fog() {
	float h_fade = clamp(1.0 - smoothstep(0.18, 0.95, UVW.y), 0.0, 1.0);
	float edge_x = 1.0 - smoothstep(0.70, 1.0, abs(UVW.x * 2.0 - 1.0));
	float edge_z = 1.0 - smoothstep(0.70, 1.0, abs(UVW.z * 2.0 - 1.0));
	vec3 drift = WORLD_POSITION * 0.18 + vec3(TIME * 0.24, 0.0, TIME * 0.14);
	float wisps = 0.60 + 0.40 * sin(drift.x * 2.1 + sin(drift.z * 1.7)) * cos(drift.z * 1.9);
	float d = density_scale * h_fade * edge_x * edge_z * wisps;
	DENSITY = clamp(d, 0.0, 0.28);
	ALBEDO = fog_color.rgb;
	EMISSION = fog_color.rgb * 0.08;
}
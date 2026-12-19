shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 albedo_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float metallic_val : hint_range(0.0, 1.0) = 0.12;
uniform float rough_mult : hint_range(0.05, 1.5) = 0.55;
uniform float clearcoat_val : hint_range(0.0, 1.0) = 0.45;
uniform vec4 rim_color : source_color = vec4(0.55, 0.72, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.35;
instance uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
instance uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
instance uniform float phase_glow : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	float ember_edge = 0.0;
	if (dissolve_amount > 0.004) {
		float dn = vnoise(UV * 16.0) * 0.65 + vnoise(UV * 36.0 + vec2(2.7, 9.1)) * 0.35;
		if (dn < dissolve_amount) {
			discard;
		}
		ember_edge = smoothstep(dissolve_amount + 0.14, dissolve_amount, dn);
	}

	vec3 alb = texture(albedo_tex, UV).rgb * albedo_tint.rgb;
	vec3 nrm = texture(normal_tex, UV).rgb;
	float rgh = texture(rough_tex, UV).r * rough_mult;

	// Crevice Ambient Occlusion & crack darkening for worn porcelain/armor
	float crevice_ao = 1.0 - smoothstep(0.45, 0.95, rgh) * 0.24;
	alb *= crevice_ao;

	// Animated raindrop wet-streaks running down armor, leather & porcelain
	float streak = pow(max(sin(UV.x * 48.0 + sin(UV.y * 12.0) * 1.4), 0.0), 8.0);
	float drip = sin(UV.y * 18.0 + TIME * 4.2 + UV.x * 20.0) * 0.5 + 0.5;
	float wet_mask = streak * drip * 0.48;

	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);

	// Boss Phase II/III molten crevice glow along high-roughness cracks
	float crack_mask = smoothstep(0.42, 0.85, rgh) * phase_glow;
	float pulse = 0.78 + 0.22 * sin(TIME * 7.5 + UV.y * 10.0);
	vec3 phase_emit = vec3(1.0, 0.32, 0.08) * crack_mask * 2.4 * pulse;

	ALBEDO = alb * mix(1.0, 0.84, wet_mask);
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.32;
	METALLIC = metallic_val;
	ROUGHNESS = clamp(rgh - wet_mask * 0.36, 0.06, 1.0);
	SPECULAR = 0.68;
	CLEARCOAT = clamp(clearcoat_val + wet_mask * 0.4, 0.0, 1.0);
	CLEARCOAT_ROUGHNESS = 0.14;
	EMISSION = rim_color.rgb * fres * rim_strength
		+ vec3(1.0, 0.58, 0.24) * hit_flash * 1.85
		+ phase_emit
		+ vec3(1.0, 0.44, 0.10) * ember_edge * 4.2;
}
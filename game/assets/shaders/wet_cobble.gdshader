shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_scale = vec2(18.0, 18.0);
uniform vec4 ripple_0 = vec4(0.0, 0.0, 0.0, -1.0);
uniform vec4 ripple_1 = vec4(0.0, 0.0, 0.0, -1.0);
uniform vec4 ripple_2 = vec4(0.0, 0.0, 0.0, -1.0);
uniform vec4 ripple_3 = vec4(0.0, 0.0, 0.0, -1.0);

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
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

vec2 step_ripple(vec4 rip, vec2 wp_xz) {
	if (rip.w < 0.0 || rip.w > 1.0) {
		return vec2(0.0);
	}
	vec2 dv = wp_xz - rip.xz;
	float d = length(dv);
	float front = rip.w * 2.8 + 0.15;
	if (d > front + 0.55 || d < 0.04) {
		return vec2(0.0);
	}
	float band = exp(-pow((d - front) * 5.2, 2.0)) * (1.0 - rip.w);
	float wave = sin((d - front) * 24.0) * band;
	return normalize(dv + vec2(0.0001)) * wave * 0.28;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 base_uv = UV * uv_scale;

	// 4-step Parallax Occlusion Mapping for tactile cobblestone relief
	vec3 view_dir = normalize(VIEW);
	vec2 p_dir = vec2(dot(view_dir, TANGENT), -dot(view_dir, BINORMAL));
	float p_len = clamp(length(p_dir), 0.0, 0.85);
	vec2 delta_uv = normalize(p_dir + vec2(0.0001)) * p_len * 0.0055;
	vec2 uv = base_uv;
	for (int i = 0; i < 4; i++) {
		float h_mort = texture(rough_tex, uv).r;
		uv -= delta_uv * h_mort;
	}

	vec3 alb = texture(albedo_tex, uv).rgb;
	vec3 nrm = texture(normal_tex, uv).rgb;
	float rgh = texture(rough_tex, uv).r;

	// Deepen mortar shadows (crevice AO)
	alb *= 1.0 - smoothstep(0.55, 0.95, rgh) * 0.22;

	// World-space organic macro puddles + crevice water collection
	float macro_p = vnoise(world_pos.xz * 0.14) * 0.65 + vnoise(world_pos.xz * 0.42 + vec2(5.3, 2.1)) * 0.35;
	float crevice = smoothstep(0.62, 0.90, rgh) * 0.14;
	float puddle_mask = smoothstep(0.50, 0.62, macro_p + crevice);

	// Ambient rain ripples + dynamic footstep/stomp ripples in puddles!
	if (puddle_mask > 0.02) {
		vec2 rp = world_pos.xz * 1.45;
		vec2 cell_id = floor(rp);
		vec2 cell_uv = fract(rp) - 0.5;
		float rnd = hash21(cell_id);
		float phase = fract(TIME * 1.55 + rnd * 5.7);
		float d = length(cell_uv);
		float ripple = sin((d - phase * 0.46) * 44.0) * exp(-d * 6.5) * (1.0 - phase) * step(d, 0.48);

		vec2 rp2 = world_pos.xz * 2.1 + vec2(7.4, 3.1);
		vec2 cid2 = floor(rp2);
		vec2 cuv2 = fract(rp2) - 0.5;
		float ph2 = fract(TIME * 1.85 + hash21(cid2) * 6.3);
		float d2 = length(cuv2);
		float rip2 = sin((d2 - ph2 * 0.44) * 48.0) * exp(-d2 * 7.0) * (1.0 - ph2) * step(d2, 0.48);

		vec2 dyn = step_ripple(ripple_0, world_pos.xz) + step_ripple(ripple_1, world_pos.xz)
			+ step_ripple(ripple_2, world_pos.xz) + step_ripple(ripple_3, world_pos.xz);

		vec2 ripple_grad = (normalize(cell_uv + vec2(0.0001)) * ripple + normalize(cuv2 + vec2(0.0001)) * rip2 * 0.8) * 0.22 * puddle_mask + dyn;
		vec3 flat_nrm = vec3(0.5 + ripple_grad.x, 0.5 + ripple_grad.y, 1.0);
		nrm = mix(nrm, clamp(flat_nrm, 0.0, 1.0), puddle_mask * 0.92);
	}

	ALBEDO = alb * mix(1.0, 0.62, puddle_mask);
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = mix(1.55, 0.28, puddle_mask);
	ROUGHNESS = mix(rgh * 0.78, 0.042, puddle_mask);
	METALLIC = mix(0.04, 0.12, puddle_mask);
	SPECULAR = mix(0.56, 0.96, puddle_mask);
}
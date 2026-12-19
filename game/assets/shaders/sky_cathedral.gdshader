shader_type sky;

uniform float lightning_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 moon_dir = vec3(-0.36, 0.34, -0.87);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	for (int i = 0; i < 4; i++) {
		v += a * noise2(p);
		p = p * 2.05 + vec2(13.1, 7.7);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = clamp(dir.y, 0.0, 1.0);

	// Cohesive Dark Gothic Fantasy Dusk/Eclipse: deep obsidian zenith to brooding charcoal-slate & burnt crimson horizon
	vec3 col_zenith = vec3(0.014, 0.015, 0.025);
	vec3 col_mid = vec3(0.038, 0.034, 0.048);
	vec3 col_horizon = vec3(0.11, 0.062, 0.052);
	vec3 sky_col = mix(col_horizon, col_mid, smoothstep(0.0, 0.28, up));
	sky_col = mix(sky_col, col_zenith, smoothstep(0.24, 0.85, up));

	// Crisp circular pinpoint stars in upper hemisphere (never square blocks!)
	vec2 star_uv = dir.xz / (max(dir.y, 0.08) + 0.35) * 34.0;
	vec2 st_id = floor(star_uv);
	vec2 st_loc = fract(star_uv) - 0.5;
	float st_rnd = hash21(st_id);
	float star_spark = smoothstep(0.14, 0.02, length(st_loc)) * step(0.986, st_rnd) * smoothstep(0.14, 0.48, up);
	sky_col += vec3(0.76, 0.78, 0.82) * star_spark * 0.75;

	// Pale bone-silver Full Moon + subtle warm mist halo
	vec3 md = normalize(moon_dir);
	float m_dot = dot(dir, md);
	float moon_disc = smoothstep(0.9968, 0.9978, m_dot);
	float moon_craters = fbm(dir.xy * 26.0 + vec2(4.2, 1.7));
	vec3 moon_surf = mix(vec3(0.68, 0.66, 0.62), vec3(0.96, 0.92, 0.86), moon_craters);
	float moon_halo = pow(max(m_dot, 0.0), 14.0) * 0.32 + pow(max(m_dot, 0.0), 140.0) * 0.75;
	sky_col += vec3(0.58, 0.52, 0.48) * moon_halo;
	sky_col = mix(sky_col, moon_surf * 1.32, moon_disc);

	// Dark stormy ash clouds above horizon
	if (dir.y > 0.01) {
		vec2 cloud_uv = dir.xz / (dir.y + 0.22) * 1.45 + vec2(TIME * 0.014, TIME * 0.007);
		float c1 = fbm(cloud_uv);
		float c2 = fbm(cloud_uv * 2.1 - vec2(TIME * 0.022, 0.0));
		float clouds = smoothstep(0.42, 0.80, c1 * 0.72 + c2 * 0.35) * smoothstep(0.01, 0.22, dir.y);
		float silver_lining = smoothstep(0.40, 0.62, c1) * (0.20 + 0.80 * pow(max(m_dot, 0.0), 4.0));
		vec3 cloud_col = mix(vec3(0.020, 0.018, 0.024), vec3(0.24, 0.21, 0.22), silver_lining);
		cloud_col += vec3(0.46, 0.48, 0.58) * lightning_flash * (0.6 + c2 * 0.8);
		sky_col = mix(sky_col, cloud_col, clamp(clouds * 0.88, 0.0, 0.94));
	}

	sky_col += vec3(0.24, 0.30, 0.48) * lightning_flash * smoothstep(0.0, 0.6, up);
	COLOR = sky_col;
}

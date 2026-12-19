shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float scanline_strength : hint_range(0.0, 0.3) = 0.055;
uniform float aberration_amount : hint_range(0.0, 0.02) = 0.0008;
uniform float glitch_tear : hint_range(0.0, 1.0) = 0.0;
uniform float vignette_strength : hint_range(0.0, 0.6) = 0.22;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	// Occasional thin horizontal glitch tear bands
	if (glitch_tear > 0.001) {
		float band = floor(uv.y * 42.0);
		float n = hash11(band + floor(TIME * 24.0) * 13.7);
		if (n > 0.78) {
			uv.x += (n - 0.89) * 0.08 * glitch_tear;
		}
	}

	// Horizontal chromatic aberration (red right / cyan left)
	float ab = aberration_amount;
	float r = texture(screen_tex, clamp(uv + vec2(ab, 0.0), vec2(0.0), vec2(1.0))).r;
	float g = texture(screen_tex, clamp(uv, vec2(0.0), vec2(1.0))).g;
	float b = texture(screen_tex, clamp(uv - vec2(ab, 0.0), vec2(0.0), vec2(1.0))).b;
	vec3 col = vec3(r, g, b);

	// Gentle CRT horizontal scanlines
	float scan = sin(SCREEN_UV.y * 900.0 * 3.14159265) * 0.5 + 0.5;
	col *= (1.0 - scan * scanline_strength);

	// Subtle slow-rolling VHS tracking bar sheen
	float sweep_y = fract(TIME * 0.09);
	float sweep = exp(-pow((SCREEN_UV.y - sweep_y) * 28.0, 2.0));
	col += vec3(0.024, 0.008, 0.014) * sweep;

	// Soft edge vignette keeping center crystal clear
	vec2 centered = SCREEN_UV - vec2(0.5);
	float vig = smoothstep(0.32, 0.92, length(centered * vec2(1.1, 1.3)));
	col *= (1.0 - vig * vignette_strength);

	COLOR = vec4(col, 1.0);
}

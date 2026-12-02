shader_type canvas_item;
render_mode unshaded;

// Smooth flowing Budokai anime Ki flame aura (no blocky grid artifacts).
uniform float clock = 0.0;
uniform vec4 outer_color : source_color = vec4(0.95, 0.42, 0.08, 0.55);
uniform vec4 mid_color : source_color = vec4(1.0, 0.72, 0.18, 0.85);
uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.82, 0.95);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.23);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.54;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.08;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 p = UV - vec2(0.5, 0.54);
	float taper = mix(0.85, 1.55, clamp(1.0 - UV.y, 0.0, 1.0));
	float dist = length(vec2(p.x * taper * 2.1, p.y * 1.4));

	float t = clock * 2.4;
	float n1 = fbm(vec2(UV.x * 7.5, UV.y * 4.5 + t));
	float n2 = fbm(vec2(UV.x * 13.0 - 2.3, UV.y * 8.0 + t * 1.65));
	float wave = n1 * 0.62 + n2 * 0.38;

	float field = dist - (wave - 0.45) * 0.58;
	float outer_m = smoothstep(0.76, 0.32, field);
	float mid_m = smoothstep(0.48, 0.20, field);
	float core_m = smoothstep(0.28, 0.06, dist - (n2 - 0.5) * 0.16);

	float bounds = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x)
		* smoothstep(0.0, 0.20, UV.y) * smoothstep(1.0, 0.86, UV.y);

	vec3 col = mix(outer_color.rgb, mid_color.rgb, mid_m);
	col = mix(col, core_color.rgb, core_m);
	float alpha = (outer_m * outer_color.a + mid_m * mid_color.a * 0.5 + core_m * core_color.a * 0.4) * bounds;
	COLOR = vec4(col, clamp(alpha, 0.0, 1.0));
}

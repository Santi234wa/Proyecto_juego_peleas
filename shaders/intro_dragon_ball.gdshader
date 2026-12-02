shader_type canvas_item;
render_mode unshaded;

// Crisp pixel-art 4-Star Dragon Ball with dormant-to-ignited animation.
uniform float clock = 0.0;
uniform float ignition : hint_range(0.0, 1.0) = 0.0;
uniform float pixel_res : hint_range(24.0, 160.0) = 104.0;

float star5(vec2 p, float r) {
	// Upright 5-pointed Dragon Ball star SDF (y-down screen coords flipped to y-up).
	p.y = -p.y;
	const vec2 k1 = vec2(0.80901699, -0.58778525);
	const vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = vec2(0.224514, -0.309017) * r - vec2(0.0, r);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

void fragment() {
	vec2 q = (floor(UV * pixel_res) + 0.5) / pixel_res;
	vec2 p = (q - 0.5) * 2.0;
	float r = length(p);

	if (r > 0.96) {
		COLOR = vec4(0.0);
	} else {
		float sphere_r = r / 0.58;
		if (sphere_r > 1.0) {
			float pulse = 0.8 + 0.2 * sin(clock * 11.0 - r * 14.0 + sin(atan(p.y, p.x) * 6.0));
			float glow = exp(-(sphere_r - 1.0) * 4.5) * (0.20 + 0.65 * ignition) * pulse;
			vec3 gcol = mix(vec3(0.95, 0.45, 0.05), vec3(1.0, 0.82, 0.22), ignition * 0.6);
			COLOR = vec4(gcol, clamp(glow, 0.0, 0.88));
		} else if (sphere_r > 0.935) {
			vec3 edge_col = mix(vec3(0.18, 0.08, 0.02), vec3(0.16, 0.04, 0.01), ignition);
			COLOR = vec4(edge_col, 1.0);
		} else {
			vec2 sp = p / 0.58;
			float nz = sqrt(max(0.0, 1.0 - dot(sp, sp)));
			vec3 normal = normalize(vec3(sp.x, sp.y, nz));
			vec3 light_dir = normalize(vec3(-0.45, -0.52, 0.72));
			float ndotl = dot(normal, light_dir);

			vec3 col_dark = vec3(0.09, 0.05, 0.03);
			vec3 col_mid_off = vec3(0.22, 0.11, 0.04);
			vec3 col_rim_off = vec3(0.55, 0.28, 0.06);

			vec3 col_lit_shadow = vec3(0.76, 0.26, 0.02);
			vec3 col_lit_mid = vec3(0.98, 0.56, 0.05);
			vec3 col_lit_bright = vec3(1.0, 0.84, 0.22);

			vec3 off_col = ndotl > 0.32 ? col_rim_off : (ndotl > -0.25 ? col_mid_off : col_dark);
			vec3 on_col = ndotl > 0.48 ? col_lit_bright : (ndotl > -0.08 ? col_lit_mid : col_lit_shadow);
			vec3 col = mix(off_col, on_col, ignition);

			float fresnel = pow(1.0 - nz, 2.6);
			col += vec3(0.88, 0.44, 0.06) * fresnel * (0.28 + 0.42 * ignition);

			// 4 clear 5-pointed crimson stars in balanced diamond-square inside sphere
			float drift = sin(clock * 2.2) * 0.012;
			vec2 s1 = sp - vec2(-0.22, -0.20 + drift);
			vec2 s2 = sp - vec2(0.24, -0.18 - drift);
			vec2 s3 = sp - vec2(-0.20, 0.22 + drift);
			vec2 s4 = sp - vec2(0.22, 0.24 - drift);
			float d = min(min(star5(s1, 0.165), star5(s2, 0.165)), min(star5(s3, 0.165), star5(s4, 0.165)));
			if (d < 0.0) {
				vec3 star_off = vec3(0.28, 0.05, 0.02);
				vec3 star_on = vec3(0.88, 0.08, 0.05);
				vec3 star_hot = vec3(1.0, 0.24, 0.08);
				col = mix(star_off, mix(star_on, star_hot, clamp((ignition - 0.65) * 2.5, 0.0, 1.0)), ignition);
			}

			// Crisp glossy specular crescent upper-left
			float spec_arc = smoothstep(0.05, 0.01, abs(length(sp - vec2(-0.04, -0.04)) - 0.62)) * step(sp.x, -0.15) * step(sp.y, -0.15);
			float spec_dot = 1.0 - step(0.11, length(sp - vec2(-0.42, -0.34)));
			col = mix(col, vec3(1.0, 0.98, 0.90), max(spec_dot, spec_arc) * (0.42 + 0.54 * ignition));

			COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
		}
	}
}

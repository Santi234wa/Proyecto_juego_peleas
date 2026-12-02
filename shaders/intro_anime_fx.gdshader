shader_type canvas_item;
render_mode unshaded;

// Full-frame anime opening post-effect:
// razor-sharp radial Budokai speed needles, impact shockwave + subtle RGB split,
// manga halftone vignette, and ultra-brief ink-negative hit-stop frames.
uniform float clock = 0.0;
uniform float speed_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec2 action_center = vec2(0.5, 0.5);
uniform vec4 energy_color : source_color = vec4(1.0, 0.82, 0.25, 1.0);
uniform float impact_age : hint_range(0.0, 1.0) = 1.0;
uniform float impact_power : hint_range(0.0, 2.0) = 0.0;
uniform float halftone_strength : hint_range(0.0, 0.5) = 0.12;
uniform float invert_flash : hint_range(0.0, 1.0) = 0.0;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.34;
uniform float white_flash : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	vec2 screen_uv = SCREEN_UV;
	vec2 to_uv = uv - action_center;
	vec2 aspect_uv = vec2(to_uv.x * 1.777777, to_uv.y);
	float dist = length(aspect_uv);
	vec2 dir = dist > 0.0001 ? aspect_uv / dist : vec2(1.0, 0.0);

	// Expanding radial shockwave distortion on major clashes.
	float ring_r = impact_age * 0.92;
	float ring_band = exp(-pow((dist - ring_r) * 15.0, 2.0)) * (1.0 - impact_age) * impact_power;
	vec2 warp_uv = clamp(screen_uv - dir * ring_band * 0.015, vec2(0.002), vec2(0.998));

	// Subtle impact chromatic separation during clashes only.
	float split = (ring_band * 0.006 + impact_power * max(0.0, 1.0 - impact_age * 4.5) * 0.0042);
	float r = texture(screen_tex, clamp(warp_uv + dir * split, vec2(0.002), vec2(0.998))).r;
	float g = texture(screen_tex, warp_uv).g;
	float b = texture(screen_tex, clamp(warp_uv - dir * split, vec2(0.002), vec2(0.998))).b;
	vec3 col = vec3(r, g, b);

	// Razor-sharp high-frequency radial anime speed needles (tapered inward).
	if (speed_strength > 0.001) {
		float angle = atan(aspect_uv.y, aspect_uv.x);
		float spoke_coord = (angle + 3.14159265) * (150.0 / 6.2831853);
		float spoke_id = floor(spoke_coord);
		float spoke_f = abs(fract(spoke_coord) - 0.5) * 2.0;
		float frame_step = floor(clock * 24.0);
		float rnd = hash12(vec2(spoke_id, frame_step * 0.37));
		float radius_gate = 0.28 + rnd * 0.34;
		float outer_fade = smoothstep(radius_gate, radius_gate + 0.24, dist);
		// Needles thin smoothly toward the inner focus point
		float width_tol = mix(0.06, 0.42, outer_fade) * step(0.42, rnd);
		float needle = 1.0 - smoothstep(width_tol * 0.2, width_tol, spoke_f);
		float bright_needle = needle * outer_fade * speed_strength;
		vec3 streak_col = mix(energy_color.rgb, vec3(1.0), step(0.72, rnd) * 0.7);
		col = mix(col, streak_col, clamp(bright_needle * 0.58, 0.0, 0.78));
	}

	// Shockwave bright rim glow.
	col += mix(energy_color.rgb, vec3(1.0), 0.68) * ring_band * 0.52;

	// Manga halftone print texture softly framing edges.
	vec2 grid = fract(uv * vec2(1152.0, 648.0) / 5.0) - 0.5;
	float dot_val = smoothstep(0.30, 0.12, length(grid));
	float edge_mask = smoothstep(0.42, 0.92, dist);
	col = mix(col, col * (1.0 - dot_val * 0.32), halftone_strength * edge_mask);

	// Cinematic vignette.
	float vig = smoothstep(0.48, 1.12, dist);
	col *= 1.0 - vig * vignette_strength;

	// Signature 1-2 frame anime ink-negative hit-stop flash.
	if (invert_flash > 0.001) {
		float lum = dot(col, vec3(0.299, 0.587, 0.114));
		vec3 ink = lum > 0.42 ? vec3(0.04, 0.02, 0.07) : vec3(0.99, 0.96, 1.0);
		col = mix(col, ink, invert_flash);
	}

	col = mix(col, vec3(1.0, 0.98, 0.94), white_flash);
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}

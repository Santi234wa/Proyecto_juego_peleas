shader_type canvas_item;
render_mode unshaded;

// Animates the pixel-art Goku SSJ vs Madara beam struggle with live plasma waves,
// crackling SSJ gold/cyan aura, dark crimson chakra flicker, and clash surge.
uniform float clock = 0.0;
uniform float surge : hint_range(0.0, 1.0) = 0.4;

void fragment() {
	vec2 uv = UV;
	float clash_x = 0.50 + sin(clock * 14.0) * 0.018;
	float beam_band = exp(-pow((uv.y - 0.57) * 9.5, 2.0));

	// Subtle horizontal energy heat shimmer inside the beam corridor
	float wave_offset = sin(uv.y * 45.0 + clock * 24.0) * 0.0022 * beam_band * (0.4 + surge * 0.8);
	vec2 sample_uv = clamp(uv + vec2(0.0, wave_offset), vec2(0.001), vec2(0.999));
	vec4 tex = texture(TEXTURE, sample_uv);
	vec3 col = tex.rgb;

	// Travelling plasma surges rushing inward from both fighters toward clash_x
	float left_zone = smoothstep(clash_x + 0.06, 0.24, uv.x);
	float right_zone = smoothstep(clash_x - 0.06, 0.76, uv.x);
	float flow_l = 0.5 + 0.5 * sin(uv.x * 36.0 - clock * 28.0);
	float flow_r = 0.5 + 0.5 * sin(uv.x * 36.0 + clock * 28.0);

	float cyan_beam = smoothstep(0.15, 0.45, tex.b - tex.r * 0.5) * left_zone * beam_band;
	float mag_beam = smoothstep(0.15, 0.45, (tex.r + tex.b) * 0.5 - tex.g) * right_zone * beam_band;
	col += vec3(0.25, 0.78, 1.0) * cyan_beam * flow_l * (0.35 + surge * 0.45);
	col += vec3(0.95, 0.22, 0.85) * mag_beam * flow_r * (0.35 + surge * 0.45);

	// Flickering Super Saiyan gold aura + lightning on Goku side (left)
	float gold_aura = smoothstep(0.25, 0.55, tex.r + tex.g - tex.b * 1.4) * smoothstep(0.36, 0.08, uv.x);
	float flicker_g = 0.5 + 0.5 * sin(clock * 22.0 + uv.y * 18.0);
	col += vec3(1.0, 0.85, 0.25) * gold_aura * flicker_g * (0.28 + surge * 0.35);

	// Flickering dark red embers on Madara side (right)
	float crimson_aura = smoothstep(0.20, 0.50, tex.r - tex.g * 0.8) * smoothstep(0.66, 0.94, uv.x);
	float flicker_m = 0.5 + 0.5 * cos(clock * 19.0 - uv.y * 16.0);
	col += vec3(1.0, 0.22, 0.28) * crimson_aura * flicker_m * (0.24 + surge * 0.30);

	// Expanding center core flare intensity
	float d_core = length(vec2((uv.x - clash_x) * 1.75, uv.y - 0.57));
	float core_pulse = exp(-d_core * 5.2) * (0.22 + 0.55 * surge + 0.14 * sin(clock * 32.0));
	col += vec3(1.0, 0.96, 0.85) * core_pulse;

	COLOR = vec4(clamp(col, 0.0, 1.0), tex.a);
}

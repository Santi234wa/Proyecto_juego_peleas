shader_type canvas_item;

uniform float instability : hint_range(0.0, 1.0) = 0.35;
uniform float hit_glitch : hint_range(0.0, 1.0) = 0.0;
uniform float energy_pulse : hint_range(0.5, 2.5) = 1.0;

void fragment() {
	vec2 uv = UV;
	float jitter_strength = hit_glitch * 0.035 + instability * 0.004;
	float row = floor(uv.y * 40.0);
	float glitch_wave = sin(TIME * 38.0 + row * 7.3);
	float slice_mask = step(0.76 - hit_glitch * 0.5, fract(sin(row * 19.7 + floor(TIME * 16.0)) * 43758.5453));
	uv.x += glitch_wave * jitter_strength * slice_mask;

	vec4 tex = texture(TEXTURE, uv);
	if (tex.a < 0.01) {
		discard;
	}

	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float pulse = 0.88 + 0.16 * sin(TIME * 5.2) * energy_pulse;

	vec3 col = tex.rgb;
	// Boost radiant violet/white core regions slightly
	float core_mask = smoothstep(0.45, 0.92, luma);
	col = mix(col, col * vec3(1.12, 0.96, 1.28) * pulse, core_mask * 0.75);

	// Flash bright magenta-white during hit recoil
	col = mix(col, vec3(1.0, 0.78, 1.0), hit_glitch * 0.65);

	COLOR = vec4(col, tex.a);
}

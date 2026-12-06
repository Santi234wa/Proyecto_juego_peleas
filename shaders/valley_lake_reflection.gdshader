shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scenery : hint_screen_texture, repeat_disable, filter_linear;
uniform float clock;
uniform float rain_intensity;
uniform float reflection_amount;
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float bank = mix(630.0, 602.0, smoothstep(846.0, 864.0, p.x));
	float depth = max(0.0, p.y - bank);
	float mask = smoothstep(0.0, 7.0, depth) * (1.0 - smoothstep(674.0, 682.0, p.y));
	mask *= smoothstep(410.0, 430.0, p.x) * (1.0 - smoothstep(1216.0, 1233.0, p.x));
	vec2 cell = p / vec2(26.0, 8.0);
	vec2 id = floor(cell);
	float seed = fract(sin(dot(id, vec2(12.7, 47.1))) * 4375.5);
	float age = fract(clock * 1.35 + seed);
	float ring = (1.0 - smoothstep(0.015, 0.09, abs(length(fract(cell) - 0.5) - age * 0.48))) * (1.0 - age) * rain_intensity;
	float wave = sin(p.y * 0.57 + clock * 2.2 + p.x * 0.025);
	vec2 offset = vec2(wave * (1.8 + rain_intensity * 3.0), -depth * 5.8 + wave + ring * 4.0);
	vec2 screen_delta = offset * SCREEN_PIXEL_SIZE / max(fwidth(p), vec2(0.001));
	vec3 reflected = texture(scenery, clamp(SCREEN_UV + screen_delta, vec2(0.002), vec2(0.998))).rgb;
	COLOR = vec4(reflected * vec3(0.82, 0.90, 1.0) + ring * 0.40, mask * reflection_amount);
}

shader_type canvas_item;
render_mode unshaded;

// Subtle spatial distortion, violet ambient glow, and electric micro-arcs around the dimensional rift.
uniform float clock = 0.0;
uniform vec2 rift_center = vec2(0.50, 0.44);
uniform float intensity : hint_range(0.0, 1.5) = 0.7;
uniform float distortion : hint_range(0.0, 0.03) = 0.008;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	vec2 to_c = uv - rift_center;
	vec2 aspect_c = vec2(to_c.x * 1.777777, to_c.y);
	float dist = length(aspect_c);
	vec2 dir = dist > 0.0001 ? aspect_c / dist : vec2(0.0, 1.0);

	// Subtle spatial refraction ring rippling outward from the dimensional rift.
	float wave = sin(dist * 26.0 - clock * 4.5);
	float falloff = exp(-dist * 3.4);
	vec2 warp = clamp(SCREEN_UV + dir * wave * falloff * distortion * intensity, vec2(0.002), vec2(0.998));
	vec3 col = texture(screen_tex, warp).rgb;

	// Violet environmental bounce lighting softly tinting pillars/clouds around the crack.
	float pulse = 0.78 + 0.22 * sin(clock * 3.2);
	float amb_glow = exp(-dist * 2.15) * 0.28 * intensity * pulse;
	col += vec3(0.56, 0.24, 0.96) * amb_glow;

	// Delicate high-frequency electric micro-arcs flickering cleanly along jagged radial vectors.
	float ang = atan(aspect_c.y, aspect_c.x);
	float arc_id = floor((ang + 3.14159265) * 14.0 / 6.2831853);
	float time_slice = floor(clock * 14.0);
	float rnd = hash21(vec2(arc_id, time_slice));
	float jagged = sin(dist * 48.0 + clock * 18.0 + rnd * 12.0) * 0.045;
	float sector_d = abs(fract((ang + 3.14159265) * 14.0 / 6.2831853) - 0.5 + jagged);
	float arc_gate = step(0.74, rnd) * smoothstep(0.04, 0.14, dist) * smoothstep(0.46, 0.16, dist);
	float arc = smoothstep(0.022, 0.004, sector_d) * arc_gate * intensity;
	col += vec3(0.76, 0.58, 1.0) * arc * 0.75;

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}

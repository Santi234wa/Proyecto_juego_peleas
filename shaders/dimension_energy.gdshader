shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;
uniform float strength = 0.7;
uniform float pulse_frequency = 0.16;
uniform float phase = 0.0;
uniform int kind = 0;
varying float mask_weight;

void vertex() {
	mask_weight = COLOR.a;
}

void fragment() {
	vec4 source = texture(TEXTURE, UV);
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	// Seleccionar sólo los violetas emisivos; conservar piedra, cielos azules
	// y arquitectura. Ningún desplazamiento de UV ni de vértices.
	float violet = smoothstep(0.10, 0.27, source.b - source.g)
		* smoothstep(0.05, 0.23, source.r - source.g)
		* smoothstep(0.58, 0.88, source.b);
	float pulse = sin(clock * 6.283185 * pulse_frequency + phase);
	float gain;
	if (kind == 0) {
		float radius = length(p - vec2(910.0, 215.0));
		float flow = sin(radius * 0.055 + clock * 2.0);
		float core = 1.0 - smoothstep(12.0, 80.0, radius);
		float discharge = pow(max(sin(clock * 0.73), 0.0), 48.0);
		gain = (pulse * 0.12 + flow * 0.07 + discharge * 0.08) * violet;
		gain += core * pulse * 0.018;
		vec2 radial = p - vec2(910.0, 215.0);
		float twist = atan(radial.y, radial.x + 0.001) * 3.0 + radius * 0.067;
		float filament = pow(0.5 + 0.5 * cos(twist + clock * 1.9), 5.0);
		float envelope = smoothstep(8.0, 28.0, radius) * (1.0 - smoothstep(68.0, 100.0, radius));
		source.rgb += vec3(0.24, 0.11, 0.34) * filament * envelope * strength;
	} else if (kind == 1) {
		float travelling = sin(p.x * 0.035 + p.y * 0.028 - clock * 1.2 + phase);
		gain = (pulse * 0.09 + travelling * 0.07) * violet;
	} else {
		float ripple = pow(0.5 + 0.5 * cos(length(p - vec2(910.0, 215.0)) * 0.075 - clock * 2.9), 4.0);
		gain = (pulse * 0.08 + ripple * 0.38) * violet;
	}
	COLOR = vec4(clamp(source.rgb + vec3(0.82, 0.42, 1.0) * gain * strength * mask_weight, 0.0, 1.0), source.a);
}

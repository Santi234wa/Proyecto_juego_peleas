shader_type canvas_item;
render_mode unshaded;

// Specular manga shine sweep & subtle Ki edge shimmer for the DRAGON BALL: ECOS logo reveal.
uniform float sweep_progress : hint_range(-0.5, 1.8) = -0.5;
uniform float pulse_clock = 0.0;
uniform float glow_strength : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.01) {
		COLOR = vec4(0.0);
	} else {
		float diag = UV.x * 0.78 + UV.y * 0.32;
		float band = exp(-pow((diag - sweep_progress) * 14.0, 2.0));
		float secondary = exp(-pow((diag - (sweep_progress - 0.14)) * 22.0, 2.0)) * 0.45;
		float shimmer = (0.5 + 0.5 * sin(pulse_clock * 4.5 + UV.x * 5.0)) * glow_strength * 0.12;
		vec3 highlight = vec3(1.0, 0.95, 0.78) * (band * 0.65 + secondary * 0.35 + shimmer);
		COLOR = vec4(clamp(tex.rgb + highlight, 0.0, 1.0), tex.a);
	}
}

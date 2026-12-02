shader_type canvas_item;
render_mode unshaded;

// Emerges Shenlong from cosmic smoke while making his crimson eyes glow intensely.
uniform float clock = 0.0;
uniform float visibility : hint_range(0.0, 1.0) = 1.0;
uniform float eye_glow : hint_range(0.0, 2.0) = 1.25;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.02) {
		COLOR = vec4(0.0);
	} else {
		float max_c = max(tex.r, max(tex.g, tex.b));
		float red_eye = smoothstep(0.18, 0.42, tex.r - max(tex.g, tex.b));

		// Subtle purple cosmic ambient shading on Shenlong's scales, while keeping eyes blazing crimson.
		vec3 scale_col = mix(tex.rgb, tex.rgb * vec3(0.76, 0.72, 0.96), 0.35);
		float pulse = 0.85 + 0.15 * sin(clock * 9.0);
		vec3 eye_col = vec3(1.0, 0.14, 0.16) * eye_glow * pulse;

		// Soft smoke dissolve toward the bottom coils
		float mist_fade = smoothstep(0.98, 0.62, UV.y);
		float alpha = tex.a * visibility * mix(mist_fade, 1.0, red_eye);
		vec3 final_col = mix(scale_col, eye_col, red_eye);
		COLOR = vec4(clamp(final_col, 0.0, 1.0), clamp(alpha, 0.0, 1.0));
	}
}

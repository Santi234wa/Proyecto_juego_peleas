shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float green_excess = pixel.g - max(pixel.r, pixel.b);
	float opacity = 1.0 - smoothstep(0.06, 0.40, green_excess);
	// Remove green spill at the compressed WebP edges; preserve cyan sword light.
	pixel.g = min(pixel.g, max(pixel.r, pixel.b) + 0.04);
	COLOR *= vec4(pixel.rgb, pixel.a * opacity);
}

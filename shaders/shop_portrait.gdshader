shader_type canvas_item;
render_mode unshaded;

// =============================================================================
// shop_portrait.gdshader
// Extrae el retrato manga de banner_goku / banner_vegetto eliminando el fondo
// naranja y conservando tanto las líneas de tinta como las luces del rostro.
// =============================================================================

uniform vec4 tint_color : source_color = vec4(0.84, 0.80, 1.0, 0.36);
uniform vec4 fill_color : source_color = vec4(0.62, 0.56, 0.90, 0.16);
uniform vec4 uv_crop = vec4(0.11, 0.09, 0.78, 0.46); // x_min, y_min, x_max, y_max
uniform float ink_threshold : hint_range(0.30, 0.70) = 0.50;
uniform float pixel_steps : hint_range(32.0, 512.0) = 240.0;

void fragment() {
	vec2 mapped_uv = mix(uv_crop.xy, uv_crop.zw, UV);
	vec4 src = texture(TEXTURE, mapped_uv);

	float lum = dot(src.rgb, vec3(0.299, 0.587, 0.114));

	// Tinta oscura (contornos, cabello, ojos, sombras)
	float ink = smoothstep(ink_threshold, 0.12, lum);
	// Puntos claros / brillos del cabello o rostro respecto al fondo naranja
	float highlight = smoothstep(0.64, 0.84, lum) * 0.45;
	// Sutil relleno interior del busto para darle volumen sin mostrar el fondo
	float bust_fill = smoothstep(0.58, 0.44, lum) * 0.30;

	// Desvanecimiento suave hacia los bordes para evitar cortes rectos
	float edge_x = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.80, UV.x);
	float edge_y = smoothstep(0.0, 0.14, UV.y) * smoothstep(1.0, 0.65, UV.y);
	float vignette = edge_x * edge_y;

	// Sutil trama manga
	float scan = 0.90 + 0.10 * step(0.5, fract(UV.y * pixel_steps * 0.5));

	float strength = clamp(ink * 0.95 + highlight + bust_fill, 0.0, 1.0);
	float final_alpha = clamp(strength * tint_color.a * src.a * vignette, 0.0, 1.0);
	vec3 final_rgb = mix(fill_color.rgb, tint_color.rgb, clamp(ink + highlight, 0.0, 1.0)) * scan;

	COLOR = vec4(final_rgb, final_alpha);
}

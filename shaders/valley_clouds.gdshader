shader_type canvas_item;
render_mode unshaded;

// =============================================================================
// valley_clouds.gdshader
// Animación ambiental de las nubes crepusculares pintadas en el cielo del Valle del Fin
// DRAGON BALL: ECOS — Pixel Art HD (1672 x 941)
// =============================================================================

uniform float clock = 0.0;
uniform float speed : hint_range(0.1, 3.0) = 0.75;
uniform float sway_x : hint_range(0.0, 6.0) = 2.5;
uniform float sway_y : hint_range(0.0, 3.0) = 0.8;
uniform bool enable_pixel_snap = true;
uniform vec2 tex_pixel_size = vec2(0.000598, 0.001063); // 1.0 / 1672.0, 1.0 / 941.0

// Comprueba si el píxel está en la bóveda celeste (por encima de montañas y sol)
bool is_sky_zone(vec2 p) {
	// Limitar a la franja superior del cielo (los picos montañosos más altos comienzan en Y = 265)
	if (p.y > 235.0 || p.y < 0.0) return false;
	// Proteger el sol poniente en la izquierda (X: 180 a 420, Y: 135 a 235)
	if (p.x >= 180.0 && p.x <= 420.0 && p.y >= 135.0) return false;
	// Proteger el extremo de la estatua de Madara en la esquina izquierda
	if (p.x <= 80.0 && p.y >= 180.0) return false;
	return true;
}

// Identifica los píxeles de nubes crepusculares (tonos melocotón, rosa y lila)
// diferenciándolos del degradado azul/morado del cielo limpio.
bool is_cloud_pixel(vec4 c) {
	// A. Cúmulos cálidos iluminados (tonos melocotón / rosa pálido)
	bool is_warm_cloud = (c.r > 0.44 && c.r > c.b * 0.68 && (c.r + c.g + c.b) > 1.18);
	// B. Tonos medios violáceos de nube
	bool is_mid_cloud = (c.r > 0.38 && c.r > c.g * 0.90 && (c.r + c.g) > 0.82 && c.b > 0.45);
	// C. Excluir el cielo azul puro (donde B es dominante y R es bajo)
	bool is_clear_sky = (c.b > 0.72 && c.r < 0.48);

	return (is_warm_cloud || is_mid_cloud) && !is_clear_sky;
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec4 original = texture(TEXTURE, UV);

	if (is_sky_zone(p) && is_cloud_pixel(original)) {
		float t = clock * speed;
		float phase = p.y * 0.045 + p.x * 0.015;

		// Desplazamiento horizontal ondulante suave
		float wave_x = sin(t * 1.2 + phase) * sway_x + sin(t * 2.4 + phase * 1.5) * (sway_x * 0.3);
		// Respiración vertical sutil
		float wave_y = cos(t * 0.8 + phase * 0.8) * sway_y;

		vec2 offset = vec2(wave_x, wave_y);
		if (enable_pixel_snap) {
			offset = floor(offset + vec2(0.5));
		}

		vec2 displaced_uv = UV + offset * TEXTURE_PIXEL_SIZE;
		COLOR = texture(TEXTURE, displaced_uv);
	} else {
		COLOR = original;
	}
}

shader_type canvas_item;
render_mode unshaded;

// =============================================================================
// valley_trees.gdshader
// Animación ambiental de vegetación y árboles para el Valle del Fin
// DRAGON BALL: ECOS — Pixel Art HD (1672 x 941)
// =============================================================================

uniform float clock = 0.0;
uniform float wind_speed : hint_range(0.1, 4.0) = 1.25;
uniform float sway_strength : hint_range(0.0, 4.0) = 1.6;
uniform bool enable_pixel_snap = true;
uniform vec2 tex_pixel_size = vec2(0.000598, 0.001063); // 1.0 / 1672.0, 1.0 / 941.0

// Comprueba si el píxel cae dentro de alguna de las zonas de arboledas del valle
bool is_in_tree_zone(vec2 p, out float base_y, out float canopy_h) {
	// 1. Arboleda de la isla central (entre las dos estatuas)
	if (p.x >= 400.0 && p.x <= 775.0 && p.y >= 460.0 && p.y <= 585.0) {
		base_y = 575.0;
		canopy_h = 105.0;
		return true;
	}
	// 2. Orilla boscosa derecha (junto a la mano de Hashirama)
	if (p.x >= 1035.0 && p.x <= 1280.0 && p.y >= 510.0 && p.y <= 595.0) {
		base_y = 590.0;
		canopy_h = 75.0;
		return true;
	}
	// 3. Orilla izquierda (bajo el acantilado de Madara)
	if (p.x >= 200.0 && p.x <= 400.0 && p.y >= 500.0 && p.y <= 585.0) {
		base_y = 580.0;
		canopy_h = 70.0;
		return true;
	}
	base_y = 0.0;
	canopy_h = 1.0;
	return false;
}

// Identifica exclusivamente el follaje vegetal (copas de árboles y arbustos)
// diferenciándolo de la roca púrpura de las montañas, el agua del lago y las estatuas.
bool is_foliage_color(vec4 c) {
	// A. Cúmulos iluminados por el atardecer (ocre / verde-amarillento dorado)
	bool is_warm_highlight = (c.r > 0.32 && c.g > 0.38 && c.g >= c.r * 0.90 && c.b < c.g * 0.85);
	// B. Tonos medios del follaje (verde oliva / bosque)
	bool is_green_mid = (c.g > 0.18 && c.g >= c.r * 0.98 && c.g > c.b * 1.06);
	// C. Sombras de vegetación (verde oscuro profundo)
	bool is_dark_shadow = (c.g > 0.12 && c.g > c.r && c.g > c.b && c.b < 0.32);

	return (is_warm_highlight || is_green_mid || is_dark_shadow);
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec4 original = texture(TEXTURE, UV);

	float base_y = 0.0;
	float canopy_h = 1.0;

	if (is_in_tree_zone(p, base_y, canopy_h) && is_foliage_color(original)) {
		// Factor de altura: 1.0 en la copa superior, 0.0 en la base del tronco
		float h_factor = clamp((base_y - p.y) / canopy_h, 0.0, 1.0);
		h_factor = h_factor * h_factor; // Anclaje cuadrático para mantener fijos troncos y rocas

		float t = clock * wind_speed;
		float phase = p.x * 0.035 + p.y * 0.02;

		// Doble onda sinusoidal para oscilación natural y desincronizada entre ramas
		float wave1 = sin(t * 1.6 + phase);
		float wave2 = sin(t * 3.4 + phase * 1.8) * 0.4;
		float sway_x = (wave1 + wave2) * sway_strength * h_factor;
		float sway_y = sin(t * 2.1 + phase) * (sway_strength * 0.22) * h_factor;

		vec2 offset = vec2(sway_x, sway_y);
		if (enable_pixel_snap) {
			offset = floor(offset + vec2(0.5));
		}

		vec2 displaced_uv = UV + offset * TEXTURE_PIXEL_SIZE;
		COLOR = texture(TEXTURE, displaced_uv);
	} else {
		COLOR = original;
	}
}

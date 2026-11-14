shader_type canvas_item;
render_mode blend_mix;

// =============================================================================
// torneo_wind_sway.gdshader
// Animación ambiental de vegetación y banderas para el Torneo de Artes Marciales
// Pixel Art HD — DRAGON BALL: ECOS
// =============================================================================

uniform float wind_speed : hint_range(0.1, 4.0) = 1.35;
uniform float tree_sway_strength : hint_range(0.0, 0.008) = 0.0016;
uniform float banner_wave_strength : hint_range(0.0, 0.008) = 0.0022;
uniform bool enable_pixel_snap = true;
uniform vec2 tex_pixel_size = vec2(0.000598, 0.001063); // 1.0 / 1672.0, 1.0 / 941.0

// Bounding boxes de copas de árboles en coordenadas UV (1672 x 941)
// Tree 1: Lejano Izquierda [0.0419, 0.1700] a [0.1854, 0.6461]
// Tree 2: Cercano Izquierda [0.2273, 0.0935] a [0.3768, 0.6440]
// Tree 3: Cercano Derecha [0.6459, 0.0128] a [0.8014, 0.6440]
// Tree 4: Lejano Derecha [0.8373, 0.2800] a [0.9569, 0.6440]

bool is_in_tree_region(vec2 uv) {
	if (uv.y > 0.6440) return false; // Por debajo del muro (troncos y suelo inmóviles)
	if (uv.x >= 0.040 && uv.x <= 0.186 && uv.y >= 0.160) return true;
	if (uv.x >= 0.225 && uv.x <= 0.380 && uv.y >= 0.090) return true;
	if (uv.x >= 0.644 && uv.x <= 0.805 && uv.y >= 0.010) return true;
	if (uv.x >= 0.835 && uv.x <= 0.958 && uv.y >= 0.275) return true;
	return false;
}

// Bounding boxes de Banderas en coordenadas UV
// Izquierda: [0.0, 0.130] x [0.250, 0.590]
// Derecha:   [0.870, 1.000] x [0.250, 0.590]
bool is_in_banner_region(vec2 uv, out float is_right_side) {
	if (uv.y >= 0.250 && uv.y <= 0.590) {
		if (uv.x >= 0.0 && uv.x <= 0.130) {
			is_right_side = 0.0;
			return true;
		}
		if (uv.x >= 0.870 && uv.x <= 1.0) {
			is_right_side = 1.0;
			return true;
		}
	}
	is_right_side = 0.0;
	return false;
}

void fragment() {
	vec4 base_col = texture(TEXTURE, UV);
	vec2 uv_offset = vec2(0.0);
	float t = TIME * wind_speed;

	// -------------------------------------------------------------------------
	// 1. Árboles y Vegetación (Cielo despejado, troncos y muros inmóviles)
	// -------------------------------------------------------------------------
	if (is_in_tree_region(UV)) {
		// Detección estricta de follaje verde (R < G y B < G)
		bool is_leaf = (base_col.g > 0.20 && base_col.g > base_col.r * 1.12 && base_col.g > base_col.b * 1.12);
		if (is_leaf) {
			// Altura relativa dentro de la copa: mayor en la punta superior, 0 en la base
			float h_factor = clamp((0.640 - UV.y) / 0.450, 0.0, 1.0);
			h_factor = h_factor * h_factor; // Curva suave cuadrática para anclar la base

			// Ondulación asincrónica por árbol
			float phase = UV.x * 28.0 + UV.y * 14.0;
			float main_wave = sin(t * 1.7 + phase);
			float micro_flutter = sin(t * 3.8 + phase * 2.2) * 0.45;
			float sway_x = (main_wave + micro_flutter) * tree_sway_strength * h_factor;
			float sway_y = sin(t * 2.3 + phase) * (tree_sway_strength * 0.25) * h_factor;

			uv_offset = vec2(sway_x, sway_y);
		}
	}
	// -------------------------------------------------------------------------
	// 2. Banderas laterales del festival
	// -------------------------------------------------------------------------
	else {
		float is_right = 0.0;
		if (is_in_banner_region(UV, is_right)) {
			// Colores de la tela (rojo festival o dorado/ocre)
			bool is_banner_fabric = (base_col.r > 0.42 && (base_col.r > base_col.b * 1.35));
			if (is_banner_fabric) {
				// El mástil exterior está fijo; la tela ondea hacia el interior
				float anchor_factor = (is_right > 0.5) ?
					clamp((0.995 - UV.x) / 0.110, 0.0, 1.0) :
					clamp((UV.x - 0.005) / 0.110, 0.0, 1.0);

				float phase_banner = (is_right > 0.5) ? 1.57 : 0.0;
				float b_wave = sin(t * 2.6 + UV.y * 22.0 + phase_banner) * banner_wave_strength * anchor_factor;
				float b_wave_y = cos(t * 1.9 + UV.y * 16.0 + phase_banner) * (banner_wave_strength * 0.35) * anchor_factor;

				uv_offset = vec2(b_wave, b_wave_y);
			}
		}
	}

	// -------------------------------------------------------------------------
	// 3. Ajuste al Grid Pixel Art (Nearest purity)
	// -------------------------------------------------------------------------
	if (enable_pixel_snap && length(uv_offset) > 0.0) {
		uv_offset = floor(uv_offset / tex_pixel_size + vec2(0.5)) * tex_pixel_size;
	}

	// Muestreo con desplazamiento protegido
	vec2 final_uv = UV + uv_offset;
	vec4 final_col = texture(TEXTURE, final_uv);

	COLOR = final_col;
}

